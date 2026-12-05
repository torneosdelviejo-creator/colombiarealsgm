local cfg = GuetteWhitelistCfg or {}

local guests = {}
local guestLabels = {}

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

local function getStoragePath()
    return tostring(cfg.storageFile or "data/guette_whitelist.json")
end

function getGuetteCharacterId(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return nil
    end
    if not exports.players or not exports.players.getCharacterID then
        return nil
    end
    local cid = tonumber(exports.players:getCharacterID(player))
    if not cid or cid <= 0 then
        return nil
    end
    return cid
end

local function isAdminCharacterId(cid)
    cid = tonumber(cid)
    if not cid then
        return false
    end
    for _, adminId in ipairs(cfg.adminCharacterIds or {}) do
        if cid == tonumber(adminId) then
            return true
        end
    end
    return false
end

function isGuetteWhitelistAdmin(player)
    return isAdminCharacterId(getGuetteCharacterId(player))
end

function isGuetteGuest(player)
    local cid = getGuetteCharacterId(player)
    if not cid then
        return false
    end
    return guests[cid] == true or guests[tostring(cid)] == true
end

function isGuetteGuestId(characterId)
    local cid = tonumber(characterId)
    if not cid then
        return false
    end
    return guests[cid] == true or guests[tostring(cid)] == true
end

function canUseGuetteFabric(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    if isGuetteWhitelistAdmin(player) == true then
        return true
    end
    if isGuetteGuest(player) == true then
        return true
    end
    if getElementData(player, "mansionGuette:canFabric") == true then
        return true
    end
    if getElementData(player, "mansionGuette:hasKey") == true then
        return true
    end
    return false
end

local function syncPlayerKey(player)
    if not isElement(player) then
        return
    end
    local isOwner = isGuetteWhitelistAdmin(player) == true
    local hasKey = isGuetteGuest(player) == true
    setElementData(player, "mansionGuette:hasKey", hasKey, true)
    setElementData(player, "mansionGuette:isOwner", isOwner, true)
    setElementData(player, "mansionGuette:canFabric", isOwner or hasKey, true)
end

local function syncAllPlayersKeys()
    for _, player in ipairs(getElementsByType("player")) do
        syncPlayerKey(player)
    end
end

local function findPlayerByCharacterId(cid)
    cid = tonumber(cid)
    if not cid then
        return nil
    end
    for _, player in ipairs(getElementsByType("player")) do
        if getGuetteCharacterId(player) == cid then
            return player
        end
    end
    return nil
end

local function findPlayerByGameId(gameId)
    gameId = tonumber(gameId)
    if not gameId then
        return nil
    end
    for _, player in ipairs(getElementsByType("player")) do
        if tonumber(getElementData(player, "playerid")) == gameId then
            return player
        end
    end
    return nil
end

local function resolveGuestFromGameId(gameId, label)
    local target = findPlayerByGameId(gameId)
    if not target then
        return false, "No hay nadie conectado con ese ID."
    end
    local cid = getGuetteCharacterId(target)
    if not cid then
        return false, "Ese jugador no tiene personaje iniciado."
    end
    local name = tostring(label or "")
    if name == "" then
        name = getPlayerName(target):gsub("_", " ")
    end
    return true, nil, cid, name, target
end

local function saveWhitelist()
    local list = {}
    for cid, enabled in pairs(guests) do
        if enabled then
            list[#list + 1] = {
                characterId = cid,
                label = guestLabels[cid] or "",
            }
        end
    end
    table.sort(list, function(a, b)
        return tonumber(a.characterId) < tonumber(b.characterId)
    end)

    local path = getStoragePath()
    if fileExists(path) then
        fileDelete(path)
    end
    local file = fileCreate(path)
    if not file then
        outputDebugString("[mansion_guette] No se pudo guardar whitelist: " .. path, 1)
        return false
    end
    fileWrite(file, toJSON(list, true))
    fileClose(file)
    return true
end

local function loadWhitelist()
    guests = {}
    guestLabels = {}

    local path = getStoragePath()
    if not fileExists(path) then
        return
    end

    local file = fileOpen(path)
    if not file then
        return
    end
    local raw = fileRead(file, fileGetSize(file))
    fileClose(file)

    local data = fromJSON(raw)
    if type(data) ~= "table" then
        return
    end

    for _, row in ipairs(data) do
        local cid = tonumber(row.characterId or row.id)
        if cid and cid > 0 then
            guests[cid] = true
            local label = tostring(row.label or "")
            if label ~= "" then
                guestLabels[cid] = label
            end
        end
    end
end

local function addGuest(cid, label)
    cid = tonumber(cid)
    if not cid or cid <= 0 then
        return false, "CharacterID inválido."
    end
    guests[cid] = true
    if label and tostring(label) ~= "" then
        guestLabels[cid] = tostring(label)
    end
    saveWhitelist()
    syncAllPlayersKeys()
    return true
end

local function removeGuest(cid)
    cid = tonumber(cid)
    if not cid or not guests[cid] then
        return false, "Ese invitado no está en la lista."
    end
    guests[cid] = nil
    guestLabels[cid] = nil
    saveWhitelist()
    syncAllPlayersKeys()
    return true
end

local function buildGuestListForPlayer(requester)
    local rows = {}
    for cid, enabled in pairs(guests) do
        if enabled then
            local onlinePlayer = findPlayerByCharacterId(cid)
            local row = {
                characterId = cid,
                label = guestLabels[cid] or "",
                online = onlinePlayer ~= nil,
                playerId = onlinePlayer and tonumber(getElementData(onlinePlayer, "playerid")) or nil,
            }
            if onlinePlayer and (row.label == "" or row.label == nil) then
                row.label = getPlayerName(onlinePlayer):gsub("_", " ")
            end
            rows[#rows + 1] = row
        end
    end
    table.sort(rows, function(a, b)
        return tonumber(a.characterId) < tonumber(b.characterId)
    end)
    return rows
end

local function listGuests(player)
    local rows = buildGuestListForPlayer(player)
    if #rows == 0 then
        notify(player, "info", "Guette", "No hay invitados con llave.")
        return
    end

    outputChatBox("— Invitados Mansión Guette —", player, 255, 220, 120)
    for i = 1, #rows do
        local row = rows[i]
        local line = "#" .. i
        if row.label ~= "" then
            line = line .. " · " .. row.label
        end
        if row.playerId then
            line = line .. " · ID " .. row.playerId
        end
        if row.online then
            line = line .. " (conectado)"
        end
        outputChatBox(line, player, 220, 230, 245)
    end
end

local function openWhitelistPanel(player)
    if not isGuetteWhitelistAdmin(player) then
        notify(player, "warning", "Guette", "No tienes permiso para este panel.")
        return
    end
    triggerClientEvent(player, "mansion_guette:whitelistOpenPanel", resourceRoot, buildGuestListForPlayer(player))
end

local function handleWhitelistCommand(player, _cmd, arg1, arg2, arg3)
    if not isGuetteWhitelistAdmin(player) then
        notify(player, "warning", "Guette", "No tienes permiso para este comando.")
        return
    end

    local action = tostring(arg1 or ""):lower()
    if action == "" or action == "panel" or action == "list" or action == "lista" then
        openWhitelistPanel(player)
        return
    end

    if action == "add" or action == "agregar" then
        local gameId = tonumber(arg2)
        if not gameId then
            notify(player, "warning", "Guette", "Uso: /" .. (cfg.command or "whitelistguette") .. " add [ID] [nombre]")
            return
        end
        local resolved, err, cid, name = resolveGuestFromGameId(gameId, arg3)
        if not resolved then
            notify(player, "warning", "Guette", err or "No se pudo agregar.")
            return
        end
        local ok, addErr = addGuest(cid, name)
        if not ok then
            notify(player, "warning", "Guette", addErr or "No se pudo agregar.")
            return
        end
        notify(player, "success", "Guette", "Invitado agregado: " .. name .. " (ID " .. gameId .. ").")
        return
    end

    if action == "remove" or action == "quitar" or action == "del" then
        local gameId = tonumber(arg2)
        if not gameId then
            notify(player, "warning", "Guette", "Uso: /" .. (cfg.command or "whitelistguette") .. " remove [ID]")
            return
        end
        local target = findPlayerByGameId(gameId)
        local cid = target and getGuetteCharacterId(target) or nil
        if not cid then
            notify(player, "warning", "Guette", "Ese ID no está conectado. Quita desde el panel (selección).")
            return
        end
        local ok, err = removeGuest(cid)
        if not ok then
            notify(player, "warning", "Guette", err or "No se pudo quitar.")
            return
        end
        notify(player, "success", "Guette", "Invitado eliminado (ID " .. gameId .. ").")
        return
    end

    openWhitelistPanel(player)
end

addEvent("mansion_guette:whitelistRequestOpen", true)
addEventHandler("mansion_guette:whitelistRequestOpen", root, function()
    if client ~= source then
        return
    end
    openWhitelistPanel(client)
end)

addEvent("mansion_guette:whitelistAdd", true)
addEventHandler("mansion_guette:whitelistAdd", root, function(gameId, label)
    if client ~= source then
        return
    end
    if not isGuetteWhitelistAdmin(client) then
        return
    end
    local resolved, err, cid, name = resolveGuestFromGameId(gameId, label)
    local ok, addErr = false, err
    if resolved then
        ok, addErr = addGuest(cid, name)
    end
    triggerClientEvent(client, "mansion_guette:whitelistPanelUpdate", resourceRoot,
        buildGuestListForPlayer(client),
        ok,
        ok and ("Invitado agregado: " .. tostring(name) .. " (ID " .. tostring(gameId) .. ")") or (addErr or "No se pudo agregar.")
    )
end)

addEvent("mansion_guette:whitelistRemove", true)
addEventHandler("mansion_guette:whitelistRemove", root, function(cid)
    if client ~= source then
        return
    end
    if not isGuetteWhitelistAdmin(client) then
        return
    end
    local ok, err = removeGuest(cid)
    triggerClientEvent(client, "mansion_guette:whitelistPanelUpdate", resourceRoot,
        buildGuestListForPlayer(client),
        ok,
        ok and ("Invitado eliminado: ID " .. tostring(cid)) or (err or "No se pudo quitar.")
    )
end)

addCommandHandler(cfg.command or "whitelistguette", function(player, _, arg1, arg2, arg3)
    handleWhitelistCommand(player, cfg.command, arg1, arg2, arg3)
end)

addEventHandler("onResourceStart", resourceRoot, function()
    loadWhitelist()
    setTimer(syncAllPlayersKeys, 1500, 1)
    local count = 0
    for _ in pairs(guests) do
        count = count + 1
    end
    outputDebugString("[mansion_guette] Invitados con llave cargados: " .. count, 3)
end)

addEventHandler("onPlayerJoin", root, function()
    setTimer(function(p)
        if isElement(p) then
            syncPlayerKey(p)
        end
    end, 2500, 1, source)
end)

addEventHandler("onCharacterLogin", root, function()
    syncPlayerKey(source)
end)

addEventHandler("onCharacterLogout", root, function()
    if isElement(source) then
        setElementData(source, "mansionGuette:hasKey", false, true)
        setElementData(source, "mansionGuette:isOwner", false, true)
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for _, player in ipairs(getElementsByType("player")) do
        setElementData(player, "mansionGuette:hasKey", false, true)
        setElementData(player, "mansionGuette:isOwner", false, true)
    end
end)
