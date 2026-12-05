--[[
  MapsPack loader
  - Carga solo maps con enabled = true
  - Carga escalonada (loadDelayMs) para no tumbar red/CPU al restart
  - Los .map se leen solo en server (xmlLoadFile), NO se descargan al cliente
]]

addEvent("mapsPack:onMapLoaded")

local loadedSections = {}
local loadQueueTimer = nil
local loading = false

local function applyRemoves(parent, doRemove)
    local removeObjects = getElementsByType("removeWorldObject", parent)
    for i = 1, #removeObjects do
        local el = removeObjects[i]
        local model = tonumber(getElementData(el, "model"))
        local lodModel = tonumber(getElementData(el, "lodModel")) or 0
        local posX = tonumber(getElementData(el, "posX")) or 0
        local posY = tonumber(getElementData(el, "posY")) or 0
        local posZ = tonumber(getElementData(el, "posZ")) or 0
        local interior = tonumber(getElementData(el, "interior")) or 0
        local radius = tonumber(getElementData(el, "radius")) or 0

        if model then
            if doRemove then
                removeWorldModel(model, radius, posX, posY, posZ, interior)
                if lodModel ~= 0 then
                    removeWorldModel(lodModel, radius, posX, posY, posZ, interior)
                end
            else
                restoreWorldModel(model, radius, posX, posY, posZ, interior)
                if lodModel ~= 0 then
                    restoreWorldModel(lodModel, radius, posX, posY, posZ, interior)
                end
            end
        end
    end
end

local function forceDimension(parent, dimension)
    dimension = tonumber(dimension) or 0
    if dimension == 0 then
        return
    end
    for _, etype in ipairs({ "object", "vehicle", "ped", "marker", "colshape", "pickup", "radararea" }) do
        local list = getElementsByType(etype, parent)
        for i = 1, #list do
            setElementDimension(list[i], dimension)
        end
    end
end

local function forceInterior(parent, interior)
    interior = tonumber(interior)
    if interior == nil then
        return
    end
    for _, etype in ipairs({ "object", "vehicle", "ped", "marker", "colshape", "pickup" }) do
        local list = getElementsByType(etype, parent)
        for i = 1, #list do
            setElementInterior(list[i], interior)
        end
    end
end

local function loadOneMap(mapId, row)
    if not row or not row.file then
        return false, "sin file"
    end

    local xml = xmlLoadFile(row.file)
    if not xml then
        return false, "no se pudo abrir " .. tostring(row.file)
    end

    local parent = createElement("mapSection", mapId)
    setElementParent(parent, resourceRoot)

    local ok = loadMapData(xml, parent)
    xmlUnloadFile(xml)

    if not ok then
        if isElement(parent) then
            destroyElement(parent)
        end
        return false, "loadMapData fallo"
    end

    forceDimension(parent, row.dimension)
    forceInterior(parent, row.interior)
    applyRemoves(parent, true)

    loadedSections[mapId] = { parent = parent }
    triggerEvent("mapsPack:onMapLoaded", resourceRoot, mapId)
    return true
end

local function unloadOneMap(mapId)
    local data = loadedSections[mapId]
    if not data then
        return
    end
    if isElement(data.parent) then
        applyRemoves(data.parent, false)
        destroyElement(data.parent)
    end
    loadedSections[mapId] = nil
end

local function stopQueue()
    if isTimer(loadQueueTimer) then
        killTimer(loadQueueTimer)
    end
    loadQueueTimer = nil
    loading = false
end

local function unloadAll()
    stopQueue()
    local ids = {}
    for mapId in pairs(loadedSections) do
        ids[#ids + 1] = mapId
    end
    for i = 1, #ids do
        unloadOneMap(ids[i])
    end
end

--- Carga escalonada: 1 mapa cada loadDelayMs
function MapsPack_reload()
    unloadAll()

    local cfg = MapsConfig and MapsConfig.maps or {}
    local queue = {}
    local skipped = 0

    local keys = {}
    for mapId in pairs(cfg) do
        keys[#keys + 1] = mapId
    end
    table.sort(keys)

    for _, mapId in ipairs(keys) do
        local row = cfg[mapId]
        if row and row.enabled == true then
            queue[#queue + 1] = { id = mapId, row = row }
        else
            skipped = skipped + 1
        end
    end

    local delay = tonumber(MapsConfig and MapsConfig.loadDelayMs) or 350
    local startDelay = tonumber(MapsConfig and MapsConfig.startDelayMs) or 1000
    local index = 1
    local loaded, failed = 0, 0
    loading = true

    outputDebugString(string.format("[MapsPack] Cola: %d mapas (delay %dms). Desactivados=%d", #queue, delay, skipped), 3)

    local function step()
        if not loading then
            return
        end
        if index > #queue then
            loading = false
            loadQueueTimer = nil
            outputDebugString(string.format("[MapsPack] Listo. Cargados=%d | Fallos=%d | Off=%d", loaded, failed, skipped), 3)
            return
        end

        local item = queue[index]
        index = index + 1
        local ok, err = loadOneMap(item.id, item.row)
        if ok then
            loaded = loaded + 1
        else
            failed = failed + 1
            outputDebugString("[MapsPack] FAIL " .. tostring(item.id) .. ": " .. tostring(err), 1)
        end

        loadQueueTimer = setTimer(step, delay, 1)
    end

    loadQueueTimer = setTimer(step, startDelay, 1)
    return #queue, skipped, 0
end

addEventHandler("onResourceStart", resourceRoot, function()
    MapsPack_reload()
end)

addEventHandler("onResourceStop", resourceRoot, function()
    -- Solo restaurar world models; MTA destruye elementos del resource solo
    stopQueue()
    for mapId, data in pairs(loadedSections) do
        if data and isElement(data.parent) then
            applyRemoves(data.parent, false)
        end
    end
    loadedSections = {}
end)

local function isStaff(player)
    if not isElement(player) then
        return true
    end
    local acc = getPlayerAccount(player)
    if not acc or isGuestAccount(acc) then
        return false
    end
    local name = getAccountName(acc)
    return isObjectInACLGroup("user." .. name, aclGetGroup("Admin"))
        or isObjectInACLGroup("user." .. name, aclGetGroup("Console"))
        or isObjectInACLGroup("user." .. name, aclGetGroup("Desarrollador"))
end

addCommandHandler("mapspackreload", function(player)
    if not isStaff(player) then
        return
    end
    local queued, skipped = MapsPack_reload()
    if isElement(player) then
        outputChatBox(string.format("[MapsPack] Recargando %d mapas (off=%d). Espera unos segundos...", queued, skipped), player, 0, 200, 100)
    end
end)

addCommandHandler("mapspacklist", function(player)
    if not isElement(player) or not isStaff(player) then
        return
    end
    outputChatBox("=== MapsPack ===", player, 255, 200, 0)
    local cfg = MapsConfig and MapsConfig.maps or {}
    local keys = {}
    for id in pairs(cfg) do
        keys[#keys + 1] = id
    end
    table.sort(keys)
    for _, id in ipairs(keys) do
        local on = cfg[id].enabled == true
        local live = loadedSections[id] ~= nil
        outputChatBox(string.format("%s | config=%s | loaded=%s", id, on and "ON" or "OFF", live and "SI" or "NO"), player, on and 100 or 180, on and 255 or 180, 100)
    end
end)
