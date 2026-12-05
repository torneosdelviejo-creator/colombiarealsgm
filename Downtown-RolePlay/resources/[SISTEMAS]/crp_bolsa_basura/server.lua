local CMD = "bolsa"
local DATA_KEY = "crp_bolsa_basura:active"
local THROWING_KEY = "crp_bolsa_basura:throwing"
local PASAJERO_KEY = "crp_basurero_pasajero:vehicle"
local TRUCK_MODEL = 408

local BAG_MODEL = 1265
local BAG_SCALE = 0.9
local BAG_OBJ_KEY = "crp_bolsa_basura:bagObj"

local CFG = BOLSA_BASURA or {}
local THROW_VIEW_RADIUS = tonumber(BASURERO_JOB and BASURERO_JOB.ThrowViewRadius) or 50

local bagsByPlayer = {}
local throwing = {}
local throwVehicle = {}

local function lic(player)
    if type(licenseGuard) ~= "function" then
        return true
    end
    return licenseGuard(player or client)
end

local function notify(player, msg, nType)
    nType = tostring(nType or "info"):lower()
    local res = getResourceFromName("crp_notify")
    if res and getResourceState(res) == "running" and exports.crp_notify and exports.crp_notify.AddDefault then
        exports.crp_notify:AddDefault(player, nType, "Basura", msg)
        return
    end
    outputChatBox(msg, player, 200, 220, 255)
end

local function isNearTruckRear(player, vehicle)
    if not isElement(player) or not isElement(vehicle) then
        return false
    end

    local px, py, pz = getElementPosition(player)
    local vx, vy, vz = getElementPosition(vehicle)
    local _, _, rz = getElementRotation(vehicle)
    local rad = math.rad(rz)
    local fx, fy = -math.sin(rad), math.cos(rad)

    local frontX, frontY, frontZ = vx + fx * 2.2, vy + fy * 2.2, vz + 0.35
    local rearX, rearY, rearZ = vx - fx * 4.8, vy - fy * 4.8, vz + 0.55

    local distFront = getDistanceBetweenPoints3D(px, py, pz, frontX, frontY, frontZ)
    local distRear = getDistanceBetweenPoints3D(px, py, pz, rearX, rearY, rearZ)
    return distRear <= 6.0 and distRear <= distFront
end

local function hasBagActive(player)
    local v = getElementData(player, DATA_KEY)
    return v == true or v == 1 or v == "true"
end

local function isPasajeroMounted(player)
    local veh = getElementData(player, PASAJERO_KEY)
    return veh and veh ~= false and isElement(veh)
end

local function setThrowingState(player, state)
    if isElement(player) then
        setElementData(player, THROWING_KEY, state == true, true)
    end
end

local function isJobTruckForPlayer(player, vehicle)
    if not isElement(player) or not isElement(vehicle) then
        return false
    end
    if getElementData(vehicle, "crp_bolsa_basura:jobTruck") ~= true then
        return false
    end
    if getElementData(vehicle, "crp_basurero:truckOwner") == player then
        return true
    end
    if type(isDuoJobTruck) == "function" and isDuoJobTruck(player, vehicle) then
        return true
    end
    return false
end

local function isPlayerNearPoint(player, x, y, z)
    local maxD = tonumber(CFG.PickupDistance) or 3.5
    local px, py, pz = getElementPosition(player)
    return getDistanceBetweenPoints3D(px, py, pz, x, y, z) <= maxD
end

local function getThrowSpectators(thrower, vehicle)
    local list = {}
    if not isElement(thrower) then
        return list
    end
    local seen = { [thrower] = true }
    local function add(player)
        if isElement(player) and not seen[player] then
            seen[player] = true
            list[#list + 1] = player
        end
    end

    if isElement(vehicle) then
        local vx, vy, vz = getElementPosition(vehicle)
        local interior = getElementInterior(vehicle)
        local dimension = getElementDimension(vehicle)
        for _, other in ipairs(getElementsByType("player")) do
            if getElementInterior(other) == interior and getElementDimension(other) == dimension then
                local px, py, pz = getElementPosition(other)
                if getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz) <= THROW_VIEW_RADIUS then
                    add(other)
                end
            end
        end
    end
    return list
end

local function broadcastThrowStart(thrower, vehicle)
    triggerClientEvent(thrower, "crp_bolsa_basura:playThrow", resourceRoot, vehicle)
    for _, viewer in ipairs(getThrowSpectators(thrower, vehicle)) do
        triggerClientEvent(viewer, "crp_bolsa_basura:playThrowRemote", resourceRoot, thrower, vehicle)
    end
end

local function broadcastThrowStop(thrower)
    local vehicle = throwVehicle[thrower]
    for _, viewer in ipairs(getThrowSpectators(thrower, vehicle)) do
        triggerClientEvent(viewer, "crp_bolsa_basura:stopThrowRemote", resourceRoot, thrower)
    end
end

local function destroyBag(player)
    local obj = bagsByPlayer[player]
    if isElement(obj) then
        destroyElement(obj)
    end
    bagsByPlayer[player] = nil
    if isElement(player) then
        removeElementData(player, BAG_OBJ_KEY)
    end
end

local function createBag(player)
    destroyBag(player)

    local obj = createObject(BAG_MODEL, 0, 0, 0)
    if not isElement(obj) then
        return false
    end

    setObjectScale(obj, BAG_SCALE)
    setElementCollisionsEnabled(obj, false)
    setElementDoubleSided(obj, true)
    setElementInterior(obj, getElementInterior(player))
    setElementDimension(obj, getElementDimension(player))

    bagsByPlayer[player] = obj
    setElementData(player, BAG_OBJ_KEY, obj, true)

    return true
end

local function setActive(player, enabled)
    if not isElement(player) then
        return false
    end

    enabled = not not enabled
    setElementData(player, DATA_KEY, enabled, true)

    if enabled then
        return createBag(player)
    end

    destroyBag(player)
    return true
end

function setBagActive(player, enabled)
    if not lic(player) then
        return false
    end
    return setActive(player, enabled)
end

function clearPlayerBagState(player)
    if not isElement(player) then
        return false
    end
    throwing[player] = nil
    throwVehicle[player] = nil
    setThrowingState(player, false)
    setActive(player, false)
    return true
end

addCommandHandler(CMD, function(player)
    if not isElement(player) or not lic(player) then
        return
    end
    if throwing[player] then
        notify(player, "Espera a terminar de tirar la basura.", "warning")
        return
    end
    local enabled = not (getElementData(player, DATA_KEY) == true)
    setActive(player, enabled)
    if enabled then
        notify(player, "Llevas una bolsa de basura. Ve al camion 408 y usa ALT + ojo: Tirar basura.", "success")
    else
        notify(player, "Ya no llevas la bolsa de basura.", "info")
    end
end)

-- Recoger bolsa: elemento del trabajo o posicion de bolsa del mapa
addEvent("crp_bolsa_basura:recoger", true)
addEventHandler("crp_bolsa_basura:recoger", root, function(arg1, arg2, arg3, arg4, arg5)
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" or not lic(player) then
        return
    end
    if throwing[player] then
        notify(player, "Espera a terminar de tirar la basura.", "warning")
        return
    end
    if hasBagActive(player) then
        notify(player, "Ya llevas una bolsa. Tirala en el camion 408 primero.", "warning")
        return
    end
    if isPasajeroMounted(player) then
        notify(player, "Baja de la parte trasera del camion para recoger basura.", "warning")
        return
    end
    if isPedInVehicle(player) then
        notify(player, "Baja del vehiculo para recoger basura.", "warning")
        return
    end

    local bagObj, x, y, z, interior, dimension
    if isElement(arg1) and getElementType(arg1) == "object" then
        bagObj = arg1
        x, y, z = getElementPosition(bagObj)
        interior = getElementInterior(bagObj)
        dimension = getElementDimension(bagObj)
    else
        x, y, z = tonumber(arg1), tonumber(arg2), tonumber(arg3)
        interior = tonumber(arg4) or 0
        dimension = tonumber(arg5) or 0
    end

    if not x or not y or not z then
        return
    end

    interior = tonumber(interior) or 0
    dimension = tonumber(dimension) or 0

    if getElementInterior(player) ~= interior or getElementDimension(player) ~= dimension then
        notify(player, "No puedes recoger esa basura desde aqui.", "error")
        return
    end

    if not isPlayerNearPoint(player, x, y, z) then
        notify(player, "Acercate mas a la bolsa.", "warning")
        return
    end

    if isElement(bagObj) and getElementData(bagObj, "crp_bolsa_basura:spawned") == true then
        if type(onJobBagPicked) == "function" and not onJobBagPicked(player, bagObj) then
            return
        end
    end

    setActive(player, true)
    if isElement(bagObj) and getElementData(bagObj, "crp_bolsa_basura:spawned") == true then
        -- Turno de ruta: sin notificacion al recoger (el radar marca el objetivo).
    elseif isElement(bagObj) then
        triggerClientEvent(player, "crp_bolsa_basura:hideBagAt", resourceRoot, bagObj)
        notify(player, "Recogiste la basura. Ve a la parte trasera del camion (Alt + Click Izquierdo).", "success")
    else
        triggerClientEvent(player, "crp_bolsa_basura:hideBagAt", resourceRoot, x, y, z, interior, dimension, nil)
        notify(player, "Recogiste la basura. Ve a la parte trasera del camion (Alt + Click Izquierdo).", "success")
    end
end)

addEvent("crp_bolsa_basura:tirar", true)
addEventHandler("crp_bolsa_basura:tirar", root, function(player, vehicle)
    if client and client ~= player then
        return
    end
    player = client or player
    if not isElement(player) or getElementType(player) ~= "player" or not lic(player) then
        return
    end
    if throwing[player] then
        return
    end
    if not hasBagActive(player) then
        notify(player, "No llevas basura. Recoge una bolsa del mapa o usa /bolsa.", "error")
        return
    end
    if isPedInVehicle(player) then
        notify(player, "Baja del vehiculo para tirar la basura.", "error")
        return
    end
    if isPasajeroMounted(player) then
        notify(player, "Baja de la parte trasera del camion para tirar la basura.", "error")
        return
    end
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
        notify(player, "Camion no valido.", "error")
        return
    end
    if getElementModel(vehicle) ~= TRUCK_MODEL then
        notify(player, "Solo puedes tirar basura en el camion basurero (408).", "error")
        return
    end
    if getElementData(player, "crp_basurero:onShift") == true then
        if getElementData(vehicle, "crp_bolsa_basura:jobTruck") ~= true then
            notify(player, "En turno solo puedes usar tu camion de basurero.", "error")
            return
        end
        if not isJobTruckForPlayer(player, vehicle) then
            notify(player, "Este no es tu camion de trabajo.", "error")
            return
        end
    end
    if not isNearTruckRear(player, vehicle) then
        notify(player, "Acercate a la parte trasera del camion.", "warning")
        return
    end

    local px, py = getElementPosition(player)
    local vx, vy = getElementPosition(vehicle)
    if getDistanceBetweenPoints2D(px, py, vx, vy) > 9 then
        notify(player, "Estas muy lejos del camion.", "warning")
        return
    end

    throwing[player] = true
    throwVehicle[player] = vehicle
    setThrowingState(player, true)
    broadcastThrowStart(player, vehicle)
end)

addEvent("crp_bolsa_basura:finishThrow", true)
addEventHandler("crp_bolsa_basura:finishThrow", root, function()
    local player = client
    if not isElement(player) or not lic(player) then
        return
    end
    if not throwing[player] then
        return
    end

    broadcastThrowStop(player)
    throwing[player] = nil
    setThrowingState(player, false)
    setActive(player, false)

    if type(onJobBagThrown) == "function" then
        onJobBagThrown(player, throwVehicle[player])
    end
    throwVehicle[player] = nil

    if getElementData(player, "crp_basurero:onShift") ~= true then
        notify(player, "Basura depositada en el camion.", "success")
    end
end)

addEvent("crp_bolsa_basura:cancelThrow", true)
addEventHandler("crp_bolsa_basura:cancelThrow", root, function()
    local player = client
    if not isElement(player) or not lic(player) then
        return
    end
    broadcastThrowStop(player)
    throwing[player] = nil
    throwVehicle[player] = nil
    setThrowingState(player, false)
    if type(onJobBagCancel) == "function" then
        onJobBagCancel(player)
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for player, _ in pairs(bagsByPlayer) do
        destroyBag(player)
        if isElement(player) then
            setElementData(player, DATA_KEY, false, true)
        end
    end
end)

addEventHandler("onPlayerQuit", root, function()
    destroyBag(source)
    throwing[source] = nil
    throwVehicle[source] = nil
    setThrowingState(source, false)
end)
