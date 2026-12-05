--[[ Servidor — persistencia + sincronización de ajustes por personaje. ]]

local LOAD_STAGGER_MS = 180

local function getPlayerCharacterId(player)
    if not isElement(player) then
        return 0
    end

    local cid = false
    local playersRes = getResourceFromName("players")
    if playersRes and getResourceState(playersRes) == "running" then
        cid = exports.players:getCharacterID(player)
    end
    if not cid then
        cid = tonumber(getElementData(player, "characterID"))
    end
    return tonumber(cid) or 0
end

local function sendSettingsToPlayer(player)
    if not isElement(player) then
        return
    end

    local characterId = getPlayerCharacterId(player)
    if characterId <= 0 then
        triggerClientEvent(player, "sistema-radarT:receiveSettings", player, false)
        return
    end

    local raw = RadarPersistence.load(characterId)
    local data = CRPUserSettings.sanitize(raw)
    triggerClientEvent(player, "sistema-radarT:receiveSettings", player, data)
end

local function pushSettingsToOnlinePlayers()
    local players = getElementsByType("player")
    for i, player in ipairs(players) do
        setTimer(sendSettingsToPlayer, LOAD_STAGGER_MS * i, 1, player)
    end
end

local function loadConfigZones()
    if type(Config.zones) ~= "table" then
        return
    end
    for _, zone in ipairs(Config.zones) do
        RadarZones.create(zone)
    end
end

addEvent("sistema-radarT:requestSettings", true)
addEvent("crp_radar:requestSettings", true)
addEventHandler("sistema-radarT:requestSettings", root, function()
    sendSettingsToPlayer(client or source)
end)
addEventHandler("crp_radar:requestSettings", root, function()
    sendSettingsToPlayer(client or source)
end)

addEvent("sistema-radarT:saveSettings", true)
addEvent("crp_radar:saveSettings", true)
local function onSaveSettings(payload)
    local player = client or source
    if not isElement(player) or type(payload) ~= "table" then
        return
    end
    local characterId = getPlayerCharacterId(player)
    if characterId <= 0 then
        return
    end
    RadarPersistence.save(characterId, CRPUserSettings.sanitize(payload))
end
addEventHandler("sistema-radarT:saveSettings", root, onSaveSettings)
addEventHandler("crp_radar:saveSettings", root, onSaveSettings)

addEventHandler("onResourceStart", resourceRoot, function()
    RadarPersistence.ensureTable()
    loadConfigZones()
    setTimer(pushSettingsToOnlinePlayers, 400, 1)
    outputDebugString("[sistema-radarT] Recurso iniciado (servidor).", 3)
end)

addEventHandler("onElementDataChange", root, function(key)
    if key ~= "characterID" or getElementType(source) ~= "player" then
        return
    end
    if getPlayerCharacterId(source) > 0 then
        setTimer(sendSettingsToPlayer, 300, 1, source)
    end
end)
