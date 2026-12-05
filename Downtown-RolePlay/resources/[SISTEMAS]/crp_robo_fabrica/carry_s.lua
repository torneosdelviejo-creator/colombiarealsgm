local C = RoboFabricaConfig
local CRATE = C.crate
local CARRY_KEY = "crp_robo_fabrica:caja"
local CARGO_KEY = "crp_robo_fabrica:cajas"
local PROFILE_ID = "caja_armas"
local DROP_PROFILE_ID = "descarga_cajas"

local sourceCrate = nil
local dropCrate = nil
local carried = {}
local modelReady = false

local function notify(player, msg)
    if exports and exports.crp_notify and exports.crp_notify.AddInfo then
        exports.crp_notify:AddInfo(player, "Fábrica", msg)
        return
    end
    outputChatBox(msg, player, 255, 214, 140)
end

local function newmodelsReady()
    local res = getResourceFromName("newmodels_red")
    return res and getResourceState(res) == "running" and exports.newmodels_red and exports.newmodels_red.addExternalModels
end

local function attachReady()
    local res = getResourceFromName("crp_attach")
    return res and getResourceState(res) == "running" and exports.crp_attach and exports.crp_attach.attach
end

local function registerModel()
    if not newmodelsReady() then
        return false
    end
    if exports.newmodels_red.removeExternalModels then
        exports.newmodels_red:removeExternalModels({ CRATE.customModelId })
    end
    local ok, err = exports.newmodels_red:addExternalModels({
        {
            id = CRATE.customModelId,
            base_id = CRATE.baseModelId,
            type = "object",
            name = "Caja de armas",
            disableAutoFree = true,
            lodDistance = 300,
            path = {
                dff = ":crp_robo_fabrica/models/caja_armas.dff",
                txd = ":crp_robo_fabrica/models/caja_armas.txd",
            },
        },
    }, false)
    if not ok then
        local msg = tostring(err or "")
        if not msg:find("duplicate", 1, true) then
            outputDebugString("[crp_robo_fabrica] No se registró caja_armas: " .. msg, 1)
            modelReady = false
            return false
        end
    end
    modelReady = true
    return true
end

local function registerProfile()
    local res = getResourceFromName("cr_target")
    if not res or getResourceState(res) ~= "running" or not exports.cr_target or not exports.cr_target.registerTargetProfile then
        return false
    end
    local takeOk = exports.cr_target:registerTargetProfile(PROFILE_ID, {
        label = "Caja de armas",
        subtitle = "Recoge la caja para cargarla",
        headerIcon = "icon_info",
        maxDistance = tonumber(CRATE.takeDistance) or 4,
        options = {
            {
                id = "tomar_caja",
                label = "Tomar caja de armas",
                description = "La cargas con las dos manos. No puedes correr.",
                icon = "icon_chevron",
                clientEvent = "crp_robo_fabrica:takeCrate",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menú",
                icon = "icon_close_action",
                danger = true,
            },
        },
    }) == true
    local DROP = C.drop or {}
    local dropOk = exports.cr_target:registerTargetProfile(DROP_PROFILE_ID, {
        label = "Descarga",
        subtitle = "Entrega las cajas de la Huntley",
        headerIcon = "icon_info",
        maxDistance = tonumber(DROP.takeDistance) or 4,
        options = {
            {
                id = "descargar_cajas",
                label = "Bajar caja de armas",
                description = "Deja aquí la caja que traes caminando desde la Huntley.",
                icon = "icon_chevron",
                clientEvent = "crp_robo_fabrica:dropCrates",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menú",
                icon = "icon_close_action",
                danger = true,
            },
        },
    }) == true
    return takeOk and dropOk
end

local function tagSourceCrate()
    if isElement(sourceCrate) then
        return true
    end
    local best, bestDist = nil, tonumber(CRATE.radius) or 2.5
    for _, obj in ipairs(getElementsByType("object")) do
        if getElementModel(obj) == (tonumber(CRATE.model) or 3761) then
            local x, y, z = getElementPosition(obj)
            local dist = getDistanceBetweenPoints3D(x, y, z, CRATE.x, CRATE.y, CRATE.z)
            if dist <= bestDist then
                best = obj
                bestDist = dist
            end
        end
    end
    if not best then
        return false
    end
    sourceCrate = best
    local res = getResourceFromName("cr_target")
    if res and getResourceState(res) == "running" and exports.cr_target and exports.cr_target.setElementTargetProfile then
        exports.cr_target:setElementTargetProfile(best, PROFILE_ID)
    else
        setElementData(best, "crp_target:profile", PROFILE_ID, true)
    end
    return true
end

local function tagDropCrate()
    if isElement(dropCrate) then
        return true
    end
    local DROP = C.drop
    if type(DROP) ~= "table" then
        return false
    end
    local best, bestDist = nil, tonumber(DROP.radius) or 2.5
    for _, obj in ipairs(getElementsByType("object")) do
        if obj ~= sourceCrate and getElementModel(obj) == (tonumber(DROP.model) or 3761) then
            local x, y, z = getElementPosition(obj)
            local dist = getDistanceBetweenPoints3D(x, y, z, DROP.x, DROP.y, DROP.z)
            if dist <= bestDist then
                best = obj
                bestDist = dist
            end
        end
    end
    if not best then
        return false
    end
    dropCrate = best
    local res = getResourceFromName("cr_target")
    if res and getResourceState(res) == "running" and exports.cr_target and exports.cr_target.setElementTargetProfile then
        exports.cr_target:setElementTargetProfile(best, DROP_PROFILE_ID)
    else
        setElementData(best, "crp_target:profile", DROP_PROFILE_ID, true)
    end
    return true
end

local function dropCrate(player)
    local obj = carried[player]
    carried[player] = nil
    if isElement(player) then
        removeElementData(player, CARRY_KEY)
    end
    if isElement(obj) then
        if attachReady() then
            pcall(function()
                exports.crp_attach:detach(obj)
            end)
        end
        destroyElement(obj)
    end
end

local function giveCrate(player)
    if not isElement(player) then
        return false
    end
    if carried[player] or getElementData(player, CARRY_KEY) then
        notify(player, "Ya llevas una caja de armas.")
        return false
    end
    if not modelReady and not registerModel() then
        notify(player, "El modelo de la caja todavía no está listo.")
        return false
    end
    if not attachReady() then
        notify(player, "No se pudo poner la caja en las manos.")
        return false
    end
    local x, y, z = getElementPosition(player)
    local obj = exports.newmodels_red:createObject(CRATE.customModelId, x, y, z)
    if not isElement(obj) then
        notify(player, "No se pudo crear la caja.")
        return false
    end
    setElementInterior(obj, getElementInterior(player))
    setElementDimension(obj, getElementDimension(player))
    setElementCollisionsEnabled(obj, false)
    setElementDoubleSided(obj, true)
    setElementParent(obj, player)
    setObjectScale(obj, tonumber(CRATE.scale) or 0.5)
    local off = CRATE.offset or {}
    local ok = exports.crp_attach:attach(obj, player, CRATE.bone or 3, off[1] or 0, off[2] or 0, off[3] or 0, off[4] or 0, off[5] or 0, off[6] or 0)
    if not ok then
        destroyElement(obj)
        notify(player, "No se pudo poner la caja en las manos.")
        return false
    end
    carried[player] = obj
    setElementData(player, CARRY_KEY, true, true)
    return true
end

local function attachCrate(player, obj)
    if not isElement(player) or not isElement(obj) or not attachReady() then
        return false
    end
    local off = CRATE.offset or {}
    if exports.crp_attach:isAttached(obj) then
        exports.crp_attach:detach(obj)
    end
    return exports.crp_attach:attach(obj, player, CRATE.bone or 3, off[1] or 0, off[2] or 0, off[3] or 0, off[4] or 0, off[5] or 0, off[6] or 0) and true or false
end

-- La posición del servidor es la que streamea el objeto. Si se queda en el punto
-- donde la tomó, los demás dejan de verla al alejarse.
local function followCarriers()
    for player, obj in pairs(carried) do
        if not isElement(player) or not isElement(obj) then
            carried[player] = nil
            if isElement(player) then
                removeElementData(player, CARRY_KEY)
            end
        else
            local interior = getElementInterior(player)
            local dimension = getElementDimension(player)
            if getElementInterior(obj) ~= interior then
                setElementInterior(obj, interior)
            end
            if getElementDimension(obj) ~= dimension then
                setElementDimension(obj, dimension)
            end
            local x, y, z = getElementPosition(player)
            local ox, oy, oz = getElementPosition(obj)
            local dx, dy, dz = x - ox, y - oy, z - oz
            if (dx * dx + dy * dy + dz * dz) > 4 then
                setElementPosition(obj, x, y, z)
            end
            if attachReady() and not exports.crp_attach:isAttached(obj) then
                attachCrate(player, obj)
            end
        end
    end
end

addEvent("crp_robo_fabrica:takeCrate", true)
addEventHandler("crp_robo_fabrica:takeCrate", resourceRoot, function(element)
    local player = client
    if not isElement(player) then
        return
    end
    if not isElement(sourceCrate) then
        tagSourceCrate()
    end
    if not isElement(element) or element ~= sourceCrate then
        return
    end
    if getElementData(element, "crp_target:profile") ~= PROFILE_ID then
        return
    end
    local px, py, pz = getElementPosition(player)
    local ox, oy, oz = getElementPosition(element)
    if getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz) > ((tonumber(CRATE.takeDistance) or 4) + 1) then
        return
    end
    if isPedInVehicle(player) or isPedDead(player) then
        return
    end
    giveCrate(player)
end)

local function vehicleReadyToLoad(vehicle)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" or not RoboFabrica_isHuntley(vehicle) then
        return false
    end
    local x, y, z = getElementPosition(vehicle)
    if not RoboFabrica_isInside(x, y, z) then
        return false
    end
    if getVehicleEngineState(vehicle) or not isElementFrozen(vehicle) then
        return false
    end
    local vx, vy, vz = getElementVelocity(vehicle)
    local speed = math.sqrt(vx * vx + vy * vy + vz * vz) * 180
    return speed <= (tonumber(C.stopSpeed) or 3)
end

function puedeCargarCaja(player, vehicle)
    if not isElement(player) or not carried[player] then
        return false
    end
    if not vehicleReadyToLoad(vehicle) then
        return false
    end
    local count = tonumber(getElementData(vehicle, CARGO_KEY)) or 0
    if count >= RoboFabrica_crateLimit() then
        return false
    end
    local px, py, pz = getElementPosition(player)
    local vx, vy, vz = getElementPosition(vehicle)
    return getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz) <= ((tonumber(CRATE.loadDistance) or 8) + 1)
end

local function loadCrate(player, vehicle)
    if not puedeCargarCaja(player, vehicle) then
        if isElement(player) and carried[player] and isElement(vehicle) and RoboFabrica_isHuntley(vehicle) then
            local count = tonumber(getElementData(vehicle, CARGO_KEY)) or 0
            if count >= RoboFabrica_crateLimit() then
                notify(player, "La camioneta ya va llena (" .. count .. "/" .. RoboFabrica_crateLimit() .. ").")
            else
                notify(player, "Deja la Huntley en la zona, con el motor apagado y el freno de mano.")
            end
        end
        return false
    end
    local count = tonumber(getElementData(vehicle, CARGO_KEY)) or 0
    local nextCount = count + 1
    setElementData(vehicle, CARGO_KEY, nextCount, true)
    dropCrate(player)
    notify(player, "Caja cargada (" .. nextCount .. "/" .. RoboFabrica_crateLimit() .. ").")
    return true
end

local function toggleCarpa(player, vehicle)
    if not isElement(player) or not isElement(vehicle) or not RoboFabrica_isHuntley(vehicle) then
        if isElement(player) then
            notify(player, "Esa camioneta no es una Huntley.")
        end
        return false
    end
    local px, py, pz = getElementPosition(player)
    local vx, vy, vz = getElementPosition(vehicle)
    if getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz) > ((tonumber(CRATE.loadDistance) or 8) + 1) then
        return false
    end
    if getElementInterior(player) ~= getElementInterior(vehicle) or getElementDimension(player) ~= getElementDimension(vehicle) then
        return false
    end
    local on = getElementData(vehicle, "crp_robo_fabrica:carpa") == true
        or getElementData(vehicle, "crp_robo_fabrica:carpa") == 1
        or getElementData(vehicle, "crp_robo_fabrica:carpa") == "true"
    setElementData(vehicle, "crp_robo_fabrica:carpa", not on, true)
    notify(player, on and "Quitaste la carpa." or "Pusiste la carpa.")
    return true
end

local function vehicleStopped(vehicle)
    if getVehicleEngineState(vehicle) or not isElementFrozen(vehicle) then
        return false
    end
    local vx, vy, vz = getElementVelocity(vehicle)
    local speed = math.sqrt(vx * vx + vy * vy + vz * vz) * 180
    return speed <= (tonumber(C.stopSpeed) or 3)
end

local function vehicleReadyToUnload(vehicle)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" or not RoboFabrica_isHuntley(vehicle) then
        return false
    end
    if not vehicleStopped(vehicle) then
        return false
    end
    local x, y, z = getElementPosition(vehicle)
    return RoboFabrica_isInsideUnload(x, y, z)
end

local function isDropObject(element)
    if not isElement(element) then
        return false
    end
    if element == dropCrate then
        return true
    end
    local DROP = C.drop or {}
    if getElementModel(element) ~= (tonumber(DROP.model) or 3761) then
        return false
    end
    local x, y, z = getElementPosition(element)
    return getDistanceBetweenPoints3D(x, y, z, DROP.x, DROP.y, DROP.z) <= ((tonumber(DROP.radius) or 2.5) + 1.5)
end

local function canTakeFromVehicle(player, vehicle)
    if not isElement(player) or not isElement(vehicle) then
        return false
    end
    if carried[player] or getElementData(player, CARRY_KEY) then
        return false
    end
    if isPedInVehicle(player) or isPedDead(player) then
        return false
    end
    if not vehicleReadyToUnload(vehicle) then
        return false
    end
    if (tonumber(getElementData(vehicle, CARGO_KEY)) or 0) < 1 then
        return false
    end
    local px, py, pz = getElementPosition(player)
    local vx, vy, vz = getElementPosition(vehicle)
    return getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz) <= ((tonumber(CRATE.loadDistance) or 8) + 1)
end

function puedeBajarCaja(player, vehicle)
    return canTakeFromVehicle(player, vehicle)
end

local function giveCrateFromVehicle(player, vehicle)
    if not canTakeFromVehicle(player, vehicle) then
        if isElement(player) then
            if carried[player] or getElementData(player, CARRY_KEY) then
                notify(player, "Ya llevas una caja de armas.")
            else
                notify(player, "Deja la Huntley en la zona de descarga, con el motor apagado y el freno de mano.")
            end
        end
        return false
    end
    if not giveCrate(player) then
        return false
    end
    local count = tonumber(getElementData(vehicle, CARGO_KEY)) or 0
    local nextCount = math.max(0, count - 1)
    setElementData(vehicle, CARGO_KEY, nextCount, true)
    notify(player, "Caja en las manos. Quedan " .. nextCount .. "/" .. RoboFabrica_crateLimit() .. ".")
    return true
end

local function unloadAllCrates(player, element)
    if not isElement(player) then
        return false
    end
    if not isElement(dropCrate) then
        tagDropCrate()
    end
    if not isDropObject(element) then
        notify(player, "Ese no es el punto de descarga.")
        return false
    end
    local DROP = C.drop or {}
    local px, py, pz = getElementPosition(player)
    local ox, oy, oz = getElementPosition(element)
    if getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz) > ((tonumber(DROP.takeDistance) or 4) + 1.5) then
        notify(player, "Acércate al punto de descarga.")
        return false
    end
    if isPedDead(player) then
        return false
    end
    if not carried[player] and not getElementData(player, CARRY_KEY) then
        notify(player, "Trae la caja caminando desde la Huntley.")
        return false
    end
    dropCrate(player)
    notify(player, "Caja descargada.")
    return true
end

function bajarCajaHuntley(player, vehicle)
    return giveCrateFromVehicle(player, vehicle)
end

function cargarCajaHuntley(player, vehicle)
    return loadCrate(player, vehicle)
end

function toggleCarpaHuntley(player, vehicle)
    return toggleCarpa(player, vehicle)
end

addEvent("crp_robo_fabrica:loadCrate", true)
addEventHandler("crp_robo_fabrica:loadCrate", root, function(vehicle)
    local player = client
    if not isElement(player) or not isElement(vehicle) then
        return
    end
    loadCrate(player, vehicle)
end)

addEvent("crp_robo_fabrica:dropCrates", true)
addEventHandler("crp_robo_fabrica:dropCrates", resourceRoot, function(element)
    local player = client
    if not isElement(player) then
        return
    end
    unloadAllCrates(player, element)
end)

addEvent("crp_robo_fabrica:toggleCarpa", true)
addEventHandler("crp_robo_fabrica:toggleCarpa", root, function(vehicle)
    local player = client
    if not isElement(player) or not isElement(vehicle) then
        return
    end
    toggleCarpa(player, vehicle)
end)

addEventHandler("onPlayerQuit", root, function()
    dropCrate(source)
end)

addEventHandler("onPlayerWasted", root, function()
    dropCrate(source)
end)

addEventHandler("onElementDestroy", root, function()
    for player, obj in pairs(carried) do
        if obj == source then
            carried[player] = nil
            if isElement(player) then
                removeElementData(player, CARRY_KEY)
            end
        end
    end
end)

addEventHandler("onResourceStart", root, function(started)
    local name = getResourceName(started)
    if name == "newmodels_red" or name == "crp_attach" or started == resource then
        registerModel()
        followCarriers()
    end
    if name == "cr_target" or started == resource then
        registerProfile()
        if isElement(sourceCrate) and exports.cr_target and exports.cr_target.setElementTargetProfile then
            exports.cr_target:setElementTargetProfile(sourceCrate, PROFILE_ID)
        end
        if isElement(dropCrate) and exports.cr_target and exports.cr_target.setElementTargetProfile then
            exports.cr_target:setElementTargetProfile(dropCrate, DROP_PROFILE_ID)
        end
    end
    tagSourceCrate()
    tagDropCrate()
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for player in pairs(carried) do
        dropCrate(player)
    end
    if newmodelsReady() and exports.newmodels_red.removeExternalModels then
        exports.newmodels_red:removeExternalModels({ CRATE.customModelId })
    end
end)

setTimer(followCarriers, 500, 0)

local bootTimer
bootTimer = setTimer(function()
    if not modelReady then
        registerModel()
    end
    registerProfile()
    local sourceOk = tagSourceCrate()
    local dropOk = tagDropCrate()
    if sourceOk and dropOk and modelReady and isTimer(bootTimer) then
        killTimer(bootTimer)
    end
end, 2000, 0)
