--[[
    Skins de AK-47: comandos /ak1 /ak2 /ak3 /akskin /akskins
    Solo se cambia con el AK en la mano. Se guarda por personaje.
]]

addEvent("AKSkin.panelRequest", true)
addEvent("AKSkin.panelEquip", true)
addEvent("AKSkin.helpPanelRequest", false)
addEvent("AKSkin.helpPanelEquip", false)
addEvent("AKSkin.helpPanelBuy", false)

db = nil
local cache = {} -- [key] = skinKey
local cacheM4 = {}

local function dbReady()
    return db and true or false
end

function playerKey(player)
    if not isElement(player) then
        return nil
    end
    if exports.players and exports.players.getCharacterID then
        local cid = tonumber(exports.players:getCharacterID(player))
        if cid and cid > 0 then
            return "c:" .. cid
        end
    end
    return "s:" .. tostring(getPlayerSerial(player))
end

local function openDb()
    db = dbConnect("sqlite", "ak_skins.db")
    if not db then
        outputDebugString("[ak_skins] No se pudo abrir ak_skins.db", 1)
        return false
    end
    dbExec(db, [[
        CREATE TABLE IF NOT EXISTS player_ak_skins (
            player_key TEXT PRIMARY KEY,
            skin_key TEXT NOT NULL
        )
    ]])
    dbExec(db, [[
        CREATE TABLE IF NOT EXISTS player_m4_skins (
            player_key TEXT PRIMARY KEY,
            skin_key TEXT NOT NULL
        )
    ]])
    return true
end

local function loadSkin(key)
    if cache[key] ~= nil then
        return cache[key]
    end
    if not dbReady() then
        return "default"
    end
    local qh = dbQuery(db, "SELECT skin_key FROM player_ak_skins WHERE player_key = ? LIMIT 1", key)
    local rows = qh and dbPoll(qh, -1) or nil
    local skin = (rows and rows[1] and rows[1].skin_key) or "default"
    cache[key] = skin
    return skin
end

function saveSkin(key, skinKey)
    cache[key] = skinKey
    if not dbReady() then
        return
    end
    if not skinKey or skinKey == "default" then
        dbExec(db, "DELETE FROM player_ak_skins WHERE player_key = ?", key)
        return
    end
    dbExec(db, "INSERT OR REPLACE INTO player_ak_skins (player_key, skin_key) VALUES (?, ?)", key, skinKey)
end

local function loadM4Skin(key)
    if cacheM4[key] ~= nil then
        return cacheM4[key]
    end
    if not dbReady() then
        return "default"
    end
    local qh = dbQuery(db, "SELECT skin_key FROM player_m4_skins WHERE player_key = ? LIMIT 1", key)
    local rows = qh and dbPoll(qh, -1) or nil
    local skin = (rows and rows[1] and rows[1].skin_key) or "default"
    cacheM4[key] = skin
    return skin
end

function saveM4Skin(key, skinKey)
    cacheM4[key] = skinKey
    if not dbReady() then
        return
    end
    if not skinKey or skinKey == "default" then
        dbExec(db, "DELETE FROM player_m4_skins WHERE player_key = ?", key)
        return
    end
    dbExec(db, "INSERT OR REPLACE INTO player_m4_skins (player_key, skin_key) VALUES (?, ?)", key, skinKey)
end

function applyToPlayer(player, skinKey, silent)
    if not isElement(player) then
        return false
    end
    skinKey = skinKey or "default"
    if skinKey == "default" then
        setElementData(player, AKSKIN.DATA_KEY, false)
        removeElementData(player, AKSKIN.DATA_KEY)
    else
        setElementData(player, AKSKIN.DATA_KEY, skinKey, true)
    end
    if not silent then
        if skinKey == "default" then
            outputChatBox("#AAAAAA[AK] Skin original restaurada.", player, 255, 255, 255, true)
        else
            local info = AKSkin_byKey(skinKey)
            outputChatBox("#55FF55[AK] Skin #" .. tostring(info and info.id or "?") .. " — " .. (info and info.label or skinKey), player, 255, 255, 255, true)
        end
    end
    return true
end

function applyToPlayerM4(player, skinKey, silent)
    if not isElement(player) then
        return false
    end
    skinKey = skinKey or "default"
    if skinKey == "default" then
        setElementData(player, AKSKIN.DATA_M4, false)
        removeElementData(player, AKSKIN.DATA_M4)
    else
        setElementData(player, AKSKIN.DATA_M4, skinKey, true)
    end
    if not silent then
        if skinKey == "default" then
            outputChatBox("#AAAAAA[M4] Skin original restaurada.", player, 255, 255, 255, true)
        else
            local info = AKSkin_byKey(skinKey)
            outputChatBox("#55FF55[M4] Skin #" .. tostring(info and info.id or "?") .. " — " .. (info and info.label or skinKey), player, 255, 255, 255, true)
        end
    end
    return true
end

local function playerHasAk(player)
    return isElement(player) and getPedWeapon(player) == AKSKIN.WEAPON_ID
end

local function setSkinFromArg(player, arg)
    if not playerHasAk(player) then
        outputChatBox("#FF5555[AK] Tienes que tener el AK-47 en la mano.", player, 255, 255, 255, true)
        return
    end
    local skin = AKSkin_resolve(arg)
    if not skin then
        outputChatBox("#FF5555[AK] Skin inválida. Usa /akskins", player, 255, 255, 255, true)
        return
    end
    if skin.id ~= 0 and AKSkin_playerOwns and not AKSkin_playerOwns(player, skin.key) then
        outputChatBox("#FFAA00[AK] Esa skin se compra en el taller (Beacon Hill).", player, 255, 255, 255, true)
        return
    end
    local key = playerKey(player)
    if key then
        saveSkin(key, skin.key)
    end
    applyToPlayer(player, skin.key, false)
end

local function restorePlayer(player)
    local key = playerKey(player)
    if not key then
        return
    end
    local skinKey = loadSkin(key)
    if skinKey and skinKey ~= "default" and AKSkin_byKey(skinKey) and AKSkin_byKey(skinKey).id ~= 0 then
        applyToPlayer(player, skinKey, true)
    end
    local m4Key = loadM4Skin(key)
    if m4Key and m4Key ~= "default" and AKSkin_byKey(m4Key) and AKSkin_byKey(m4Key).id ~= 0 then
        applyToPlayerM4(player, m4Key, true)
    end
end

addEventHandler("onResourceStart", resourceRoot, function()
    openDb()
    local function restoreAll()
        for _, player in ipairs(getElementsByType("player")) do
            restorePlayer(player)
        end
    end
    setTimer(restoreAll, 400, 1)
    setTimer(restoreAll, 1400, 1)
    setTimer(restoreAll, 2800, 1)
end)

addEventHandler("onPlayerJoin", root, function()
    setTimer(restorePlayer, 1500, 1, source)
end)

addEventHandler("onPlayerSpawn", root, function()
    restorePlayer(source)
end)

addEvent("onCharacterLogin", true)
addEventHandler("onCharacterLogin", root, function()
    restorePlayer(source)
end)

local revertingSkin = {}
addEventHandler("onElementDataChange", root, function(dataName, oldValue)
    if (dataName ~= AKSKIN.DATA_KEY and dataName ~= AKSKIN.DATA_M4) or getElementType(source) ~= "player" then
        return
    end
    if revertingSkin[source] or not client then
        return
    end
    revertingSkin[source] = true
    if oldValue == nil or oldValue == false then
        removeElementData(source, dataName)
    else
        setElementData(source, dataName, oldValue, true)
    end
    revertingSkin[source] = nil
end)

local function listSkins(player)
    outputChatBox("#66CCFF[AK] Taller en Beacon Hill. Skins (AK en mano):", player, 255, 255, 255, true)
    outputChatBox("#AAAAAA  /ak0  → Original", player, 255, 255, 255, true)
    for i = 1, #AKSKIN.SKINS do
        local s = AKSKIN.SKINS[i]
        outputChatBox("#CCCCCC  /ak" .. s.id .. "  → " .. s.label, player, 255, 255, 255, true)
    end
    outputChatBox("#888888También: /akskin brasil | colombia | juguete | oro | rojo ...", player, 255, 255, 255, true)
end

addCommandHandler("akskins", listSkins, false, false)
addCommandHandler("akskin", function(player, _, arg)
    if not arg then
        listSkins(player)
        return
    end
    setSkinFromArg(player, arg)
end, false, false)

local function onAkNumberCommand(player, cmd)
    local n = tonumber(string.match(tostring(cmd or ""), "^ak(%d+)$"))
    if not n then
        return
    end
    setSkinFromArg(player, tostring(n))
end

addCommandHandler("ak0", onAkNumberCommand, false, false)
for i = 1, #AKSKIN.SKINS do
    addCommandHandler("ak" .. AKSKIN.SKINS[i].id, onAkNumberCommand, false, false)
end

function setPlayerAkSkin(player, arg)
    local skin = AKSkin_resolve(arg)
    if not isElement(player) or not skin then
        return false
    end
    local key = playerKey(player)
    if key then
        saveSkin(key, skin.key)
    end
    return applyToPlayer(player, skin.key, true)
end

function getPlayerAkSkin(player)
    if not isElement(player) then
        return "default"
    end
    return tostring(getElementData(player, AKSKIN.DATA_KEY) or "default")
end

function setPlayerM4Skin(player, arg)
    local skin = AKSkin_resolve(arg)
    if not isElement(player) or not skin then
        return false
    end
    local key = playerKey(player)
    if key then
        saveM4Skin(key, skin.key)
    end
    return applyToPlayerM4(player, skin.key, true)
end

function getPlayerM4Skin(player)
    if not isElement(player) then
        return "default"
    end
    return tostring(getElementData(player, AKSKIN.DATA_M4) or "default")
end

addEventHandler("AKSkin.panelRequest", root, function()
    local player = client
    if not isElement(player) then
        return
    end
    if type(AKSkin_getPanelData) ~= "function" then
        return
    end
    local ok, data = pcall(AKSkin_getPanelData, player)
    triggerClientEvent(player, "AKSkin.panelData", player, (ok and data) or false)
    triggerClientEvent(player, "PanelAyuda:camuflajeData", player, (ok and data) or false)
end)

addEventHandler("AKSkin.panelEquip", root, function(weap, skinArg)
    local player = client
    if not isElement(player) then
        return
    end
    if type(AKSkin_equipFromPanel) == "function" then
        pcall(AKSkin_equipFromPanel, player, weap, skinArg)
    end
end)

addEventHandler("AKSkin.helpPanelRequest", root, function()
    local player = source
    if not isElement(player) then
        return
    end
    if type(AKSkin_getPanelData) ~= "function" then
        triggerClientEvent(player, "PanelAyuda:camuflajeData", player, false)
        return
    end
    local ok, data = pcall(AKSkin_getPanelData, player)
    triggerClientEvent(player, "PanelAyuda:camuflajeData", player, (ok and data) or false)
end)

addEventHandler("AKSkin.helpPanelEquip", root, function(weap, key)
    local player = source
    if not isElement(player) then
        return
    end
    if type(AKSkin_equipFromPanel) == "function" then
        pcall(AKSkin_equipFromPanel, player, weap, key)
    end
end)

addEventHandler("AKSkin.helpPanelBuy", root, function(weap, key)
    local player = source
    if not isElement(player) then
        return
    end
    if type(AKSkin_buyFromPanel) == "function" then
        pcall(AKSkin_buyFromPanel, player, weap, key)
    end
end)
