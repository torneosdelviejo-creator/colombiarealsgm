--[[ Mesero IC: cr_target en cocina (2219) y mesas 12842 ]]

local meseroCfg = ConfigJobs.Mesero or {}
local PROFILE_PICKUP = "prison_food_pickup"
local PROFILE_TABLE = "prison_table"

local tableRegistry = {}
local tablePlates = {}
local pickupStation = nil

local function getAjailMinutes(player)
    if not isElement(player) then
        return 0
    end
    local n = tonumber(getElementData(player, "ajail"))
    if not n or n <= 0 then
        return 0
    end
    return n
end

function Jobs_HasIcSentence(player)
    return getAjailMinutes(player) > 0
end

function Jobs_CanDoPrisonWork(player)
    local minWork = tonumber(ConfigJobs.minAjailMinutesForWork) or 5
    return getAjailMinutes(player) > minWork
end

local function isInScanZone(x, y, z, interior, dimension)
    local zc = meseroCfg.scanZone or {}
    return (tonumber(interior) or 0) == (tonumber(zc.interior) or 0)
        and (tonumber(dimension) or 0) == (tonumber(zc.dimension) or 0)
        and x >= (tonumber(zc.minX) or -math.huge)
        and x <= (tonumber(zc.maxX) or math.huge)
        and y >= (tonumber(zc.minY) or -math.huge)
        and y <= (tonumber(zc.maxY) or math.huge)
        and z >= (tonumber(zc.minZ) or -math.huge)
        and z <= (tonumber(zc.maxZ) or math.huge)
end

local function worldPosFromTableSlot(tx, ty, tz, trz, slot)
    local rz = math.rad(tonumber(trz) or 0)
    local c, s = math.cos(rz), math.sin(rz)
    local dx, dy, dz = slot.dx or 0, slot.dy or 0, slot.dz or 0
    return tx + dx * c - dy * s, ty + dx * s + dy * c, tz + dz
end

local function worldRotFromTableSlot(trx, try, trz, slot)
    return (tonumber(trx) or 0) + (tonumber(slot.drx) or 0),
        (tonumber(try) or 0) + (tonumber(slot.dry) or 0),
        (tonumber(trz) or 0) + (tonumber(slot.drz) or 0)
end

local function countPlatesOnTable(tableElement)
    local list = tablePlates[tableElement]
    if type(list) ~= "table" then
        return 0
    end
    local n = 0
    for _, entry in pairs(list) do
        if entry and isElement(entry.object) then
            n = n + 1
        end
    end
    return n
end

local function findFreeSlot(tableElement)
    local reg = tableRegistry[tableElement]
    if not reg then
        return nil
    end
    local used = {}
    local list = tablePlates[tableElement]
    if type(list) == "table" then
        for _, entry in pairs(list) do
            if entry and entry.slotIndex then
                used[entry.slotIndex] = true
            end
        end
    end
    for i = 1, math.min(#reg.slots, meseroCfg.maxPlatesPerTable or 8) do
        if not used[i] then
            return i, reg.slots[i]
        end
    end
    return nil
end

local function removePlateEntry(tableElement, plateObj)
    local list = tablePlates[tableElement]
    if type(list) ~= "table" then
        return
    end
    for i, entry in pairs(list) do
        if entry and (entry.object == plateObj or not isElement(entry.object)) then
            if entry.timer and isTimer(entry.timer) then
                killTimer(entry.timer)
            end
            if isElement(entry.object) then
                destroyElement(entry.object)
            end
            list[i] = nil
        end
    end
end

local function spawnPlateOnTable(tableElement, slotIndex, slot)
    local reg = tableRegistry[tableElement]
    if not reg or not slot then
        return false
    end
    local wx, wy, wz = worldPosFromTableSlot(reg.x, reg.y, reg.z, reg.rz, slot)
    local wrx, wry, wrz = worldRotFromTableSlot(reg.rx, reg.ry, reg.rz, slot)
    local model = tonumber(meseroCfg.foodModel) or 2219
    local plate = createObject(model, wx, wy, wz, wrx, wry, wrz)
    if not isElement(plate) then
        return false
    end
    setElementInterior(plate, reg.interior or 0)
    setElementDimension(plate, reg.dimension or 0)
    setObjectScale(plate, 1)
    setElementFrozen(plate, true)

    tablePlates[tableElement] = tablePlates[tableElement] or {}
    local lifetime = tonumber(meseroCfg.plateLifetimeMs) or 60000
    local timerRef = setTimer(function()
        if isElement(plate) then
            destroyElement(plate)
        end
        removePlateEntry(tableElement, plate)
    end, lifetime, 1)

    tablePlates[tableElement][slotIndex] = {
        object = plate,
        slotIndex = slotIndex,
        timer = timerRef,
    }
    return true
end

local function rebindTableTarget(element)
    if not isElement(element) then
        return
    end
    setElementData(element, "crp_target:profile", PROFILE_TABLE, true)
    if exports.cr_target and exports.cr_target.setElementTargetProfile then
        exports.cr_target:setElementTargetProfile(element, PROFILE_TABLE)
    end
end

local function bindTable(element)
    if not isElement(element) or tableRegistry[element] then
        return
    end
    local x, y, z = getElementPosition(element)
    local rx, ry, rz = getElementRotation(element)
    tableRegistry[element] = {
        element = element,
        x = x, y = y, z = z,
        rx = rx, ry = ry, rz = rz,
        interior = getElementInterior(element),
        dimension = getElementDimension(element),
        slots = meseroCfg.plateSlots or {},
    }
    setElementData(element, "crp_target:profile", PROFILE_TABLE, true)
    if exports.cr_target and exports.cr_target.setElementTargetProfile then
        exports.cr_target:setElementTargetProfile(element, PROFILE_TABLE)
    end
end

local function rebindAllTableTargets()
    for element in pairs(tableRegistry) do
        rebindTableTarget(element)
    end
end

local function scanTables()
    local model = tonumber(meseroCfg.tableModel) or 12842
    for _, obj in ipairs(getElementsByType("object", root)) do
        if isElement(obj) and getElementModel(obj) == model then
            local x, y, z = getElementPosition(obj)
            if isInScanZone(x, y, z, getElementInterior(obj), getElementDimension(obj)) then
                bindTable(obj)
            end
        end
    end
end

local function createPickupStation()
    if isElement(pickupStation) then
        destroyElement(pickupStation)
        pickupStation = nil
    end
    local ps = meseroCfg.pickupStation or {}
    local model = tonumber(meseroCfg.foodModel) or 2219
    pickupStation = createObject(model, ps.x or 3127.35, ps.y or -2046.55, ps.z or 11.35)
    if not isElement(pickupStation) then
        return
    end
    setElementInterior(pickupStation, tonumber(ps.interior) or 0)
    setElementDimension(pickupStation, tonumber(ps.dimension) or 0)
    setElementFrozen(pickupStation, true)
    setObjectScale(pickupStation, 1.05)
    setElementData(pickupStation, "prisonJobs:pickup", true, true)
    setElementData(pickupStation, "crp_target:profile", PROFILE_PICKUP, true)
    if exports.cr_target and exports.cr_target.setElementTargetProfile then
        exports.cr_target:setElementTargetProfile(pickupStation, PROFILE_PICKUP)
    end
end

local function registerTargetProfiles()
    local targetRes = getResourceFromName("cr_target")
    if not targetRes or getResourceState(targetRes) ~= "running" then
        return false
    end
    if not exports.cr_target or not exports.cr_target.registerTargetProfile then
        return false
    end
    for profileId, def in pairs(ConfigJobs.TargetProfiles or {}) do
        exports.cr_target:registerTargetProfile(profileId, def)
    end
    return true
end

local function reduceIcSentence(player)
    local current = getAjailMinutes(player)
    if current <= 0 then
        return false
    end
    local minus = tonumber(meseroCfg.sentenceReductionMinutes) or 1
    local newTime = math.max(0, current - minus)
    if newTime <= 0 then
        removeElementData(player, "ajail")
    else
        setElementData(player, "ajail", newTime)
    end
    if exports.sql and exports.players then
        local charID = exports.players:getCharacterID(player)
        if charID then
            exports.sql:query_free(
                "UPDATE characters SET ajail = " .. tonumber(newTime) .. " WHERE characterID = " .. tonumber(charID)
            )
        end
    end
    return true
end

function Jobs_HandlePickupFood(player)
    if not isElement(player) then
        return
    end
    if getElementData(player, "Job:Running") ~= "comida" then
        exports["crp_notify"]:AddDefault(player, "error", "Trabajos Prision", "Debes estar en turno de mesero.")
        return
    end
    if not Jobs_CanDoPrisonWork(player) then
        local left = getAjailMinutes(player)
        if left > 0 then
            exports["crp_notify"]:AddDefault(player, "error", "Trabajos Prision",
                "Con " .. tostring(left) .. " min o menos de condena IC no puedes seguir trabajando.")
        else
            exports["crp_notify"]:AddDefault(player, "error", "Trabajos Prision", "No tienes condena IC activa.")
        end
        return
    end
    if getElementData(player, "Job:HasPlate") then
        exports["crp_notify"]:AddDefault(player, "warning", "Trabajos Prision", "Ya llevas un plato. Entrégalo en una mesa.")
        return
    end
    triggerEvent("Samuelito:DarBandeja", player, player)
    exports["crp_notify"]:AddDefault(player, "success", "Trabajos Prision", "Has recogido un plato. Llévalo a una mesa y usa el ojo: Entregar pedido.")
end

function Jobs_HandleTableDelivery(player, tableElement)
    if not isElement(player) or not isElement(tableElement) then
        return
    end
    if getElementData(player, "Job:Running") ~= "comida" then
        exports["crp_notify"]:AddDefault(player, "error", "Trabajos Prision", "Debes estar en turno de mesero.")
        return
    end
    if not Jobs_CanDoPrisonWork(player) then
        exports["crp_notify"]:AddDefault(player, "error", "Trabajos Prision",
            "Con 5 minutos o menos de condena IC no puedes entregar pedidos.")
        return
    end
    if not getElementData(player, "Job:HasPlate") then
        exports["crp_notify"]:AddDefault(player, "error", "Trabajos Prision", "No llevas comida. Recógela en la cocina.")
        return
    end
    if not tableRegistry[tableElement] then
        bindTable(tableElement)
    end
    if not tableRegistry[tableElement] then
        exports["crp_notify"]:AddDefault(player, "error", "Trabajos Prision", "Mesa no válida.")
        return
    end
    local maxP = tonumber(meseroCfg.maxPlatesPerTable) or 8
    if countPlatesOnTable(tableElement) >= maxP then
        exports["crp_notify"]:AddDefault(player, "error", "Trabajos Prision", "Esta mesa está llena (" .. maxP .. "/" .. maxP .. " platos). Busca otra mesa.")
        return
    end
    local slotIndex, slot = findFreeSlot(tableElement)
    if not slotIndex then
        exports["crp_notify"]:AddDefault(player, "error", "Trabajos Prision", "No hay espacio libre en esta mesa.")
        return
    end

    local px, py, pz = getElementPosition(player)
    local tx, ty, tz = getElementPosition(tableElement)
    if getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz) > (tonumber(meseroCfg.targetDistance) or 4) + 1.5 then
        exports["crp_notify"]:AddDefault(player, "error", "Trabajos Prision", "Acércate más a la mesa.")
        return
    end

    setPedAnimation(player, "BOMBER", "BOM_Plant", 2500, false, false, false, false)
    setTimer(function()
        if not isElement(player) then
            return
        end
        if not getElementData(player, "Job:HasPlate") then
            return
        end
        if not spawnPlateOnTable(tableElement, slotIndex, slot) then
            exports["crp_notify"]:AddDefault(player, "error", "Trabajos Prision", "No se pudo colocar el plato.")
            return
        end
        triggerEvent("Samuelito:QuitarBandeja", player, player)
        if reduceIcSentence(player) then
            exports["crp_notify"]:AddDefault(
                player, "success", "Trabajos Prision",
                "Pedido entregado. -" .. tostring(meseroCfg.sentenceReductionMinutes or 1) .. " min de condena IC."
            )
            if not Jobs_CanDoPrisonWork(player) then
                if getElementData(player, "Job:Running") then
                    triggerEvent("Samuelito:DejarLaburo", player, player)
                end
                exports["crp_notify"]:AddDefault(player, "warning", "Trabajos Prision",
                    "Te quedan 5 minutos o menos: no puedes seguir trabajando.")
            end
        end
        setPedAnimation(player, false)
        triggerClientEvent(player, "Samuelito:EntregaMesaOk", player)
    end, 2500, 1)
end

addEventHandler("crp_target:action", root, function(profileId, optionId, element)
    local player = client
    if not isElement(player) then
        return
    end
    profileId = tostring(profileId or ""):lower()
    optionId = tostring(optionId or ""):lower()
    if optionId == "cerrar" then
        return
    end
    if profileId == PROFILE_PICKUP and optionId == "recoger_comida" then
        Jobs_HandlePickupFood(player)
    elseif profileId == PROFILE_TABLE and optionId == "entregar_pedido" then
        Jobs_HandleTableDelivery(player, element)
    end
end)

addEventHandler("onResourceStart", resourceRoot, function()
    registerTargetProfiles()
    createPickupStation()
    setTimer(function()
        scanTables()
    end, 1500, 1)
    setTimer(scanTables, 30000, 0)
end)

addEventHandler("onResourceStart", root, function(res)
    if getResourceName(res) == "cr_target" then
        registerTargetProfiles()
        rebindAllTableTargets()
        if isElement(pickupStation) then
            setElementData(pickupStation, "crp_target:profile", PROFILE_PICKUP, true)
            if exports.cr_target and exports.cr_target.setElementTargetProfile then
                exports.cr_target:setElementTargetProfile(pickupStation, PROFILE_PICKUP)
            end
        end
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    if isElement(pickupStation) then
        destroyElement(pickupStation)
    end
    for tableElement, list in pairs(tablePlates) do
        if type(list) == "table" then
            for _, entry in pairs(list) do
                if entry and entry.timer and isTimer(entry.timer) then
                    killTimer(entry.timer)
                end
                if entry and isElement(entry.object) then
                    destroyElement(entry.object)
                end
            end
        end
    end
    tablePlates = {}
    tableRegistry = {}
end)

addEventHandler("onElementDestroy", root, function()
    if tableRegistry[source] then
        tableRegistry[source] = nil
        tablePlates[source] = nil
    end
end)
