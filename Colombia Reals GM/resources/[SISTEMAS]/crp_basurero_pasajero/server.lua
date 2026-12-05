local CFG = PASAJERO_CFG or {}
local MODEL = tonumber(CFG.vehicleModel) or 408
local MOUNT_MODEL = tonumber(CFG.mountObjectModel) or 1271
local DATA_KEY = "crp_basurero_pasajero:vehicle"
local OFFSET_KEY = "crp_basurero_pasajero:offset"
local SEAT_KEY = "crp_basurero_pasajero:seat"
local BAG_KEY = "crp_bolsa_basura:active"
local THROWING_KEY = "crp_bolsa_basura:throwing"

local attached = {}
local attachedMount = {}
local vehicleSeats = {}

local function getPassengerSeats()
    if type(CFG.passengerSeats) == "table" and #CFG.passengerSeats > 0 then
        return CFG.passengerSeats
    end

    local seats = {}
    if type(CFG.manualOffset) == "table" then
        seats[#seats + 1] = CFG.manualOffset
    end
    if type(CFG.manualOffset2) == "table" then
        seats[#seats + 1] = CFG.manualOffset2
    end
    if #seats == 0 then
        seats[1] = { x = 0, y = 0, z = 0 }
    end
    return seats
end

local function getMaxPassengers()
    local max = tonumber(CFG.maxPassengers)
    if max and max > 0 then
        return math.min(max, #getPassengerSeats())
    end
    return #getPassengerSeats()
end

local function sanitizeVehicleSeats(vehicle)
    if not isElement(vehicle) then
        return
    end
    local map = vehicleSeats[vehicle]
    if not map then
        return
    end
    for seatIndex, occupant in pairs(map) do
        if not isElement(occupant) or attached[occupant] ~= vehicle then
            map[seatIndex] = nil
        end
    end
end

local function findFreeSeat(vehicle)
    if not isElement(vehicle) then
        return nil, nil
    end

    sanitizeVehicleSeats(vehicle)
    vehicleSeats[vehicle] = vehicleSeats[vehicle] or {}

    local seats = getPassengerSeats()
    local limit = getMaxPassengers()
    for seatIndex = 1, math.min(limit, #seats) do
        if not vehicleSeats[vehicle][seatIndex] then
            return seatIndex, seats[seatIndex]
        end
    end
    return nil, nil
end

local function occupySeat(vehicle, seatIndex, player)
    if not isElement(vehicle) or not seatIndex or not isElement(player) then
        return
    end
    vehicleSeats[vehicle] = vehicleSeats[vehicle] or {}
    vehicleSeats[vehicle][seatIndex] = player
end

local function releaseSeat(player)
    for vehicle, map in pairs(vehicleSeats) do
        for seatIndex, occupant in pairs(map) do
            if occupant == player then
                map[seatIndex] = nil
            end
        end
        if not isElement(vehicle) then
            vehicleSeats[vehicle] = nil
        end
    end
end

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
        exports.crp_notify:AddDefault(player, nType, "Basurero", msg)
        return
    end
    outputChatBox(msg, player, 200, 220, 255)
end

local function isCarryingOrThrowingBag(player)
    if not isElement(player) then
        return false
    end
    if getElementData(player, BAG_KEY) == true then
        return true
    end
    if getElementData(player, THROWING_KEY) == true then
        return true
    end
    return false
end

local function getNearestTruck(player, maxDist)
    local px, py, pz = getElementPosition(player)
    local pint = getElementInterior(player)
    local pdim = getElementDimension(player)

    local nearest, best = nil, maxDist
    for _, veh in ipairs(getElementsByType("vehicle")) do
        if getElementModel(veh) == MODEL
            and getElementInterior(veh) == pint
            and getElementDimension(veh) == pdim then
            local vx, vy, vz = getElementPosition(veh)
            local dist = getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz)
            if dist <= best then
                best = dist
                nearest = veh
            end
        end
    end
    return nearest, best
end

local function isNearTruckRear(player, vehicle)
    if CFG.requireRearSide == false then
        return true
    end

    local px, py, pz = getElementPosition(player)
    local vx, vy, vz = getElementPosition(vehicle)
    local _, _, rz = getElementRotation(vehicle)
    local rad = math.rad(rz)
    local fx, fy = -math.sin(rad), math.cos(rad)

    local frontX, frontY, frontZ = vx + fx * 2.2, vy + fy * 2.2, vz + 0.35
    local rearX, rearY, rearZ = vx - fx * 4.8, vy - fy * 4.8, vz + 0.55

    local rearDist = getDistanceBetweenPoints3D(px, py, pz, rearX, rearY, rearZ)
    local frontDist = getDistanceBetweenPoints3D(px, py, pz, frontX, frontY, frontZ)
    local limit = tonumber(CFG.rearDistance) or 7
    return rearDist <= limit and rearDist <= frontDist
end

local function destroyMount(player)
    local mount = attachedMount[player]
    if isElement(mount) then
        if isElement(player) and getElementAttachedTo(player) == mount then
            detachElements(player, mount)
        end
        destroyElement(mount)
    end
    attachedMount[player] = nil
end

local function getDetachPosition(player, veh)
    local mountOff = getElementData(player, OFFSET_KEY)
    if type(mountOff) ~= "table" then
        mountOff = CFG.manualOffset or {}
    end

    local ox = tonumber(mountOff.x) or 0
    local oy = tonumber(mountOff.y) or 0
    local oz = tonumber(mountOff.z) or 0

    local d = CFG.detachOffsetFromMount or { x = 0, y = 0, z = 0 }
    local wx = tonumber(d.x) or 0
    local wy = tonumber(d.y) or 0
    local wz = tonumber(d.z) or 0

    local lx, ly, lz = pasajeroWorldDeltaToLocal(veh, wx, wy, wz)
    return pasajeroGetOffsetPosition(veh, ox + lx, oy + ly, oz + lz)
end

local function detachPlayer(player, silent)
    local veh = attached[player]
    if not veh and isElement(player) then
        veh = getElementData(player, DATA_KEY)
    end

    local tx, ty, tz
    if isElement(player) and isElement(veh) then
        tx, ty, tz = getDetachPosition(player, veh)
    end

    destroyMount(player)

    if isElement(player) then
        setPedAnimation(player)
        setElementFrozen(player, false)
        setElementCollisionsEnabled(player, true)
        removeElementData(player, OFFSET_KEY)
        removeElementData(player, SEAT_KEY)
        setElementData(player, DATA_KEY, false, true)

        if tx then
            setElementPosition(player, tx, ty, tz)
        end
    end

    attached[player] = nil
    releaseSeat(player)
end

-- attachElements en servidor: la posicion sigue al camion en todos los clientes sin
-- spamear paquetes. La rotacion es solo visual en cliente (client_rotation.lua).
local function attachPlayer(player, vehicle, off, seatIndex)
    off = off or CFG.manualOffset or {}

    if not seatIndex then
        seatIndex, off = findFreeSeat(vehicle)
    end
    if not seatIndex then
        notify(player, "La parte trasera esta llena (" .. tostring(getMaxPassengers()) .. " personas max.).", "warning")
        return false
    end

    sanitizeVehicleSeats(vehicle)
    if vehicleSeats[vehicle] and vehicleSeats[vehicle][seatIndex] then
        seatIndex, off = findFreeSeat(vehicle)
        if not seatIndex then
            notify(player, "La parte trasera esta llena (" .. tostring(getMaxPassengers()) .. " personas max.).", "warning")
            return false
        end
    end

    detachPlayer(player, true)

    local ox = tonumber(off.x) or 0
    local oy = tonumber(off.y) or 0
    local oz = tonumber(off.z) or 0
    local mrx = tonumber(off.rx) or 0
    local mry = tonumber(off.ry) or 0
    local mrz = tonumber(off.rz) or 0

    local vx, vy, vz = getElementPosition(vehicle)
    local mount = createObject(MOUNT_MODEL, vx, vy, vz)
    if not isElement(mount) then
        notify(player, "No se pudo crear el punto de montaje.", "error")
        return false
    end

    setElementCollisionsEnabled(mount, false)
    setElementAlpha(mount, 0)
    if type(setObjectScale) == "function" then
        setObjectScale(mount, 0.01)
    end
    setElementInterior(mount, getElementInterior(vehicle))
    setElementDimension(mount, getElementDimension(vehicle))

    attachElements(mount, vehicle, ox, oy, oz, mrx, mry, mrz)
    attachElements(player, mount, 0, 0, 0, 0, 0, 0)

    setElementCollisionsEnabled(player, false)
    setPedAnimation(player)

    attachedMount[player] = mount
    attached[player] = vehicle
    occupySeat(vehicle, seatIndex, player)
    setElementData(player, OFFSET_KEY, {
        x = ox,
        y = oy,
        z = oz,
        seat = seatIndex,
        rotationOffset = off.rotationOffset,
    }, true)
    setElementData(player, SEAT_KEY, seatIndex, true)
    setElementData(player, DATA_KEY, vehicle, true)

    return true
end

function forceAttachPasajero(player, vehicle)
    if not lic(player) then
        return false
    end
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
        return false
    end
    local seatIndex, off = findFreeSeat(vehicle)
    if not seatIndex then
        return false
    end
    return attachPlayer(player, vehicle, off, seatIndex) == true
end

function forceDetachPasajero(player)
    if not lic(player) then
        return false
    end
    if not isElement(player) then
        return false
    end
    detachPlayer(player, true)
    return true
end

addEvent("crp_basurero_pasajero:attach", true)
addEventHandler("crp_basurero_pasajero:attach", root, function(vehicle, _)
    local player = client or source
    if not lic(player) then
        return
    end
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    if not isElement(vehicle) or getElementModel(vehicle) ~= MODEL then
        notify(player, "Vehiculo invalido.", "error")
        return
    end

    local seatIndex, off = findFreeSeat(vehicle)
    if not seatIndex then
        notify(player, "La parte trasera esta llena (" .. tostring(getMaxPassengers()) .. " personas max.).", "warning")
        return
    end

    attachPlayer(player, vehicle, off, seatIndex)
end)

addEvent("crp_basurero_pasajero:toggle", true)
addEventHandler("crp_basurero_pasajero:toggle", root, function()
    local player = client or source
    if not lic(player) then
        return
    end
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end

    if attached[player] or isElement(getElementData(player, DATA_KEY)) then
        detachPlayer(player)
        return
    end

    if isCarryingOrThrowingBag(player) then
        notify(player, "No puedes subir mientras llevas basura o la estas depositando.", "warning")
        return
    end

    if isPedInVehicle(player) then
        notify(player, "Baja del vehiculo primero.", "warning")
        return
    end

    if getElementHealth(player) < 20 then
        notify(player, "No puedes subir en ese estado.", "error")
        return
    end

    local maxDist = tonumber(CFG.maxDistance) or 10
    local vehicle = getNearestTruck(player, maxDist)
    if not isElement(vehicle) then
        notify(player, "No hay un camion basurero (408) cerca.", "warning")
        return
    end

    if not isNearTruckRear(player, vehicle) then
        notify(player, "Acercate a la parte trasera del camion.", "warning")
        return
    end

    local seatIndex, off = findFreeSeat(vehicle)
    if not seatIndex then
        notify(player, "La parte trasera esta llena (" .. tostring(getMaxPassengers()) .. " personas max.).", "warning")
        return
    end

    attachPlayer(player, vehicle, off, seatIndex)
end)

addEventHandler("onPlayerQuit", root, function()
    destroyMount(source)
    attached[source] = nil
    releaseSeat(source)
end)

addEventHandler("onPlayerWasted", root, function()
    detachPlayer(source, true)
end)

addEventHandler("onElementDestroy", root, function()
    if getElementType(source) ~= "vehicle" then
        return
    end
    for player, veh in pairs(attached) do
        if veh == source then
            detachPlayer(player, true)
        end
    end
    vehicleSeats[source] = nil
end)

addEventHandler("onPlayerVehicleEnter", root, function()
    detachPlayer(source, true)
end)
