--[[ CCN — mesas de fabricación (facción 68, AK + cargador, gratis) ]]

local cfg = CcnFabricCfg or {}
local PROFILE = tostring(cfg.targetProfile or "fabrica_ccn")
local FACTION_ID = tonumber(cfg.factionId) or 68
local MAX_DIST = tonumber(cfg.maxDistance) or 4.0
local OBJECT_IDS = cfg.objectIds or {
    ["ccn_fabric_1"] = true,
    ["ccn_fabric_2"] = true,
}

-- Posiciones del mapa (fallback si el ID del objeto no llegó bien)
local TABLE_POSITIONS = {
    { x = 204.7, y = 246.3, z = 2.6 },
    { x = 201.0, y = 246.4, z = 2.6 },
}

local function notify(player, kind, title, msg)
    if exports.crp_notify then
        if kind == "success" and exports.crp_notify.AddSuccess then
            exports.crp_notify:AddSuccess(title, msg, player)
            return
        end
        if kind == "warning" and exports.crp_notify.AddWarning then
            exports.crp_notify:AddWarning(title, msg, player)
            return
        end
        if exports.crp_notify.AddInfo then
            exports.crp_notify:AddInfo(title, msg, player)
            return
        end
    end
    outputChatBox("[" .. title .. "] " .. msg, player, 255, 200, 120)
end

local function isNearConfiguredPosition(element)
    if not isElement(element) then
        return false
    end
    local x, y, z = getElementPosition(element)
    for _, pos in ipairs(TABLE_POSITIONS) do
        if getDistanceBetweenPoints3D(x, y, z, pos.x, pos.y, pos.z) <= 1.5 then
            return true
        end
    end
    return false
end

local function isFabricTable(element)
    if not isElement(element) or getElementType(element) ~= "object" then
        return false
    end
    if getElementData(element, "ccn:fabricTable") == true then
        return true
    end
    if getElementData(element, "crp_target:profile") == PROFILE then
        return true
    end
    local id = tostring(getElementID(element) or "")
    if OBJECT_IDS[id] then
        return true
    end
    if tonumber(getElementModel(element)) == 3383 and isNearConfiguredPosition(element) then
        return true
    end
    return false
end

local function isFactionMember(player)
    if not isElement(player) then
        return false
    end
    if not exports.factions or not exports.factions.isPlayerInFaction then
        return false
    end
    local ok, inFac = pcall(function()
        return exports.factions:isPlayerInFaction(player, FACTION_ID) == true
    end)
    return ok and inFac == true
end

function isCcnFabricMember(player)
    return isFactionMember(player)
end

local function bindFabricTable(obj)
    if not isElement(obj) or getElementType(obj) ~= "object" then
        return
    end
    local id = tostring(getElementID(obj) or "")
    local isOurs = OBJECT_IDS[id] == true
        or (tonumber(getElementModel(obj)) == 3383 and isNearConfiguredPosition(obj))
    if not isOurs then
        return
    end
    local profile = getElementData(obj, "crp_target:profile")
    if profile and profile ~= "" and profile ~= PROFILE then
        return
    end
    setElementData(obj, "ccn:fabricTable", true, true)
    setElementData(obj, "crp_target:profile", PROFILE, true)
end

local function scanFabricTables()
    for id in pairs(OBJECT_IDS) do
        local byId = getElementByID(id)
        if isElement(byId) then
            bindFabricTable(byId)
        end
    end
    for _, obj in ipairs(getElementsByType("object")) do
        bindFabricTable(obj)
    end
end

local function isNearTable(player, element)
    if not isElement(player) or not isElement(element) then
        return false
    end
    if getElementInterior(player) ~= getElementInterior(element)
        or getElementDimension(player) ~= getElementDimension(element) then
        return false
    end
    local px, py, pz = getElementPosition(player)
    local tx, ty, tz = getElementPosition(element)
    return getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz) <= MAX_DIST
end

local function syncMemberFlag(player)
    if not isElement(player) then
        return
    end
    setElementData(player, "ccn:canFabric", isFactionMember(player), true)
end

function openCcnFabricFromTarget(player, element)
    if not isElement(player) then
        return false
    end
    if element and isElement(element) then
        if not isFabricTable(element) then
            -- Re-bind por si el mapa cargó sin IDs
            bindFabricTable(element)
        end
        if not isFabricTable(element) then
            notify(player, "warning", "Fabricación", "Esta mesa no está registrada como mesa CCN.")
            outputDebugString("[CCN] openFabric: mesa no reconocida id=" .. tostring(getElementID(element)) .. " model=" .. tostring(getElementModel(element)), 2)
            return false
        end
        if not isNearTable(player, element) then
            notify(player, "warning", "Fabricación", "Estás demasiado lejos de la mesa.")
            return false
        end
    end
    if not isFactionMember(player) then
        notify(player, "warning", "Fabricación", "Solo miembros de la facción CCN (68) pueden usar esta mesa.")
        return false
    end
    syncMemberFlag(player)
    local fabricRes = getResourceFromName("crp_fabricV2")
    if not fabricRes or getResourceState(fabricRes) ~= "running" then
        notify(player, "warning", "Fabricación", "El sistema de fabricación no está disponible.")
        return false
    end
    triggerClientEvent(player, "crp_fabricV2:abrirPanelCcn", player)
    return true
end

addEventHandler("onResourceStart", resourceRoot, function()
    setTimer(scanFabricTables, 1000, 1)
    setTimer(scanFabricTables, 5000, 1)
    for _, player in ipairs(getElementsByType("player")) do
        syncMemberFlag(player)
    end
    setTimer(function()
        for _, player in ipairs(getElementsByType("player")) do
            syncMemberFlag(player)
        end
    end, 15000, 0)
end)

addEventHandler("onResourceStart", root, function(startedResource)
    if not startedResource then
        return
    end
    local name = getResourceName(startedResource)
    if name == "cr_target" or name == "crp_fabricV2" or name == "crp_gummy" then
        setTimer(scanFabricTables, 500, 1)
    end
end)

-- El mapa CCN lo carga mapeosBloques en cola, puede llegar después de los escaneos iniciales
addEvent("mapsPack:onMapLoaded")
addEventHandler("mapsPack:onMapLoaded", root, function(mapId)
    if mapId == "CCN" then
        scanFabricTables()
    end
end)

addEventHandler("onElementCreate", root, function()
    if getElementType(source) == "object" then
        bindFabricTable(source)
    end
end)

addEventHandler("onCharacterLogin", root, function()
    syncMemberFlag(source)
end)

addEventHandler("onElementDataChange", root, function(dataName)
    if dataName == "faction" or dataName == "factions" then
        if getElementType(source) == "player" then
            syncMemberFlag(source)
        end
    end
end)

addEvent("crp_target:action", true)
addEventHandler("crp_target:action", root, function(profileId, optionId, element)
    if tostring(profileId or "") ~= PROFILE then
        return
    end
    if tostring(optionId or "") ~= tostring(cfg.targetOption or "abrir_fabrica") then
        return
    end
    openCcnFabricFromTarget(client, element)
end)
