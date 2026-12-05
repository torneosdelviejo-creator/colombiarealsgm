--[[ Mansión Guette — mesa de fabricación privada (guette_204) ]]

local cfg = GuetteFabricCfg or {}
local OBJECT_ID = tostring(cfg.objectId or "guette_204")
local PROFILE = tostring(cfg.targetProfile or "fabrica_guette")
local MAX_DIST = tonumber(cfg.maxDistance) or 4.0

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

local function isFabricTable(element)
    if not isElement(element) or getElementType(element) ~= "object" then
        return false
    end
    return tostring(getElementID(element)) == OBJECT_ID
end

local function bindFabricTable(obj)
    if not isFabricTable(obj) then
        return
    end
    local profile = getElementData(obj, "crp_target:profile")
    if profile and profile ~= "" and profile ~= PROFILE then
        return
    end
    setElementData(obj, "mansionGuette:fabricTable", true, true)
    setElementData(obj, "crp_target:profile", PROFILE, true)
end

local function scanFabricTables()
    local byId = getElementByID(OBJECT_ID)
    if isElement(byId) then
        bindFabricTable(byId)
    end
    for _, obj in ipairs(getElementsByType("object")) do
        bindFabricTable(obj)
    end
end

local function canUseFabric(player)
    if not isElement(player) then
        return false
    end
    if type(canUseGuetteFabric) == "function" then
        return canUseGuetteFabric(player) == true
    end
    if isGuetteWhitelistAdmin and isGuetteWhitelistAdmin(player) == true then
        return true
    end
    if isGuetteGuest and isGuetteGuest(player) == true then
        return true
    end
    return getElementData(player, "mansionGuette:canFabric") == true
        or getElementData(player, "mansionGuette:hasKey") == true
end

local function isNearTable(player, element)
    if not isElement(player) or not isFabricTable(element) then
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

local function syncOwnerFlag(player)
    if not isElement(player) then
        return
    end
    local isOwner = isGuetteWhitelistAdmin and isGuetteWhitelistAdmin(player) == true
    local isGuest = isGuetteGuest and isGuetteGuest(player) == true
    setElementData(player, "mansionGuette:isOwner", isOwner, true)
    setElementData(player, "mansionGuette:canFabric", isOwner or isGuest, true)
end

addEventHandler("onResourceStart", resourceRoot, function()
    scanFabricTables()
    for _, player in ipairs(getElementsByType("player")) do
        syncOwnerFlag(player)
    end
end)

addEventHandler("onResourceStart", root, function(startedResource)
    if not startedResource then
        return
    end
    local name = getResourceName(startedResource)
    if name == "cr_target" or name == "crp_gummy" then
        setTimer(scanFabricTables, 500, 1)
    end
end)

addEventHandler("onElementCreate", root, function()
    if getElementType(source) == "object" then
        bindFabricTable(source)
    end
end)

addEventHandler("onCharacterLogin", root, function()
    syncOwnerFlag(source)
end)

addEvent("crp_target:action", true)
addEventHandler("crp_target:action", root, function(profileId, optionId, element)
    if tostring(profileId or "") ~= PROFILE or tostring(optionId or "") ~= tostring(cfg.targetOption or "abrir_fabrica") then
        return
    end
    local player = client
    if not isElement(player) then
        return
    end
    if not isFabricTable(element) or not isNearTable(player, element) then
        notify(player, "warning", "Fabricación", "Estás demasiado lejos de la mesa.")
        return
    end
    if not canUseFabric(player) then
        notify(player, "warning", "Fabricación", "Solo el dueño o invitados con llave pueden usar esta mesa.")
        return
    end
    triggerClientEvent(player, "crp_fabricV2:abrirPanelGuette", player)
end)
