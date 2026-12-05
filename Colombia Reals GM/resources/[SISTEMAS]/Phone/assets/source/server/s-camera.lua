--[[ Cámara / Galería / VikSEPAN — servidor (validado) ]]

local db
local lastPublish = {}
local lastVote = {}
local MAX_JPEG = 90000
local MAX_POSTS_PLAYER = 12
local FEED_LIMIT = 60

local function notify(player, msg, typ)
    if not isElement(player) then return end
    if exports.crp_notify then
        pcall(function()
            if typ == "error" and exports.crp_notify.AddError then
                exports.crp_notify:AddError(player, "Instagram", msg)
            elseif typ == "success" and exports.crp_notify.AddSuccess then
                exports.crp_notify:AddSuccess(player, "Instagram", msg)
            else
                exports.crp_notify:AddInfo(player, "Instagram", msg)
            end
        end)
        return
    end
    outputChatBox("[Instagram] " .. msg, player, 200, 200, 210)
end

local function validPlayer(player)
    return isElement(player) and getElementType(player) == "player"
end

local function playerKey(player)
    if not validPlayer(player) then return nil end
    if exports.players and exports.players.getCharacterID then
        local cid = tonumber(exports.players:getCharacterID(player))
        if cid and cid > 0 then
            return "c:" .. cid
        end
    end
    local cid = tonumber(getElementData(player, "character:id") or getElementData(player, "dbid"))
    if cid and cid > 0 then
        return "c:" .. cid
    end
    return "s:" .. tostring(getPlayerSerial(player) or getPlayerName(player) or "x")
end

local function playerName(player)
    return (getPlayerName(player) or "Unknown"):gsub("_", " ")
end

local function toJpeg(data)
    if type(data) ~= "string" or #data < 24 then
        return nil
    end
    if data:sub(1, 2) == "\255\216" then
        return data
    end
    if decodeString then
        local ok, raw = pcall(decodeString, "base64", data)
        if ok and type(raw) == "string" and #raw >= 24 and raw:sub(1, 2) == "\255\216" then
            return raw
        end
    end
    return nil
end

local function openDb()
    db = dbConnect("sqlite", "phone_media.db")
    if not db then
        outputDebugString("[Phone] No se pudo abrir phone_media.db", 1)
        return
    end
    dbExec(db, [[
        CREATE TABLE IF NOT EXISTS ig_posts (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            owner_key TEXT NOT NULL,
            owner_name TEXT NOT NULL,
            created INTEGER NOT NULL,
            likes INTEGER NOT NULL DEFAULT 0,
            dislikes INTEGER NOT NULL DEFAULT 0,
            jpeg BLOB NOT NULL
        )
    ]])
    dbExec(db, [[
        CREATE TABLE IF NOT EXISTS ig_votes (
            post_id INTEGER NOT NULL,
            voter_key TEXT NOT NULL,
            vote INTEGER NOT NULL,
            PRIMARY KEY (post_id, voter_key)
        )
    ]])
end

local function countOwned(key)
    local qh = dbQuery(db, "SELECT COUNT(*) AS n FROM ig_posts WHERE owner_key = ?", key)
    local rows = qh and dbPoll(qh, -1)
    return (rows and rows[1] and tonumber(rows[1].n)) or 0
end

local function packPost(row, includeJpeg)
    local item = {
        id = tonumber(row.id),
        name = row.owner_name,
        created = tonumber(row.created),
        likes = tonumber(row.likes) or 0,
        dislikes = tonumber(row.dislikes) or 0,
        mine = false,
    }
    if includeJpeg then
        item.jpeg = row.jpeg
    end
    return item
end

local function sendFeed(player, mineOnly)
    if not db then return end
    local key = playerKey(player)
    local rows
    if mineOnly then
        local qh = dbQuery(db, "SELECT id, owner_key, owner_name, created, likes, dislikes FROM ig_posts WHERE owner_key = ? ORDER BY id DESC LIMIT 24", key or "")
        rows = qh and dbPoll(qh, -1) or {}
    else
        local qh = dbQuery(db, "SELECT id, owner_key, owner_name, created, likes, dislikes FROM ig_posts ORDER BY id DESC LIMIT ?", FEED_LIMIT)
        rows = qh and dbPoll(qh, -1) or {}
    end
    local list = {}
    for i = 1, #rows do
        local it = packPost(rows[i], false)
        it.mine = (key ~= nil and rows[i].owner_key == key)
        list[#list + 1] = it
    end
    triggerClientEvent(player, "PhoneMedia:feed", player, mineOnly and "mine" or "public", list)
end

local function sendPostImage(player, postId)
    if not db then return end
    postId = tonumber(postId)
    if not postId then return end
    local qh = dbQuery(db, "SELECT jpeg FROM ig_posts WHERE id = ? LIMIT 1", postId)
    local rows = qh and dbPoll(qh, -1)
    if not rows or not rows[1] or type(rows[1].jpeg) ~= "string" then
        return
    end
    local jpeg = toJpeg(rows[1].jpeg) or rows[1].jpeg
    triggerLatentClientEvent(player, "PhoneMedia:image", 120000, false, player, postId, jpeg)
end

addEventHandler("onResourceStart", resourceRoot, openDb)

addEvent("PhoneMedia:requestFeed", true)
addEventHandler("PhoneMedia:requestFeed", root, function(kind)
    local player = client
    if not validPlayer(player) then return end
    sendFeed(player, kind == "mine")
end)

addEvent("PhoneMedia:requestImage", true)
addEventHandler("PhoneMedia:requestImage", root, function(postId)
    local player = client
    if not validPlayer(player) then return end
    sendPostImage(player, postId)
end)

addEvent("PhoneMedia:publish", true)
addEventHandler("PhoneMedia:publish", root, function(payload)
    local player = client
    if not validPlayer(player) then return end
    local key = playerKey(player)
    if not key then
        notify(player, "Debes tener un personaje activo.", "error")
        triggerClientEvent(player, "PhoneMedia:published", player, false, "Debes tener un personaje activo.")
        return
    end
    local now = getTickCount()
    if lastPublish[player] and (now - lastPublish[player]) < 2500 then
        triggerClientEvent(player, "PhoneMedia:published", player, false, "Espera un momento.")
        return
    end
    lastPublish[player] = now
    if type(payload) ~= "string" or #payload > MAX_JPEG then
        notify(player, "La foto no es válida.", "error")
        triggerClientEvent(player, "PhoneMedia:published", player, false, "La foto no es válida.")
        return
    end
    local jpeg = toJpeg(payload)
    if not jpeg or #jpeg > 70000 then
        notify(player, "La foto no es válida.", "error")
        triggerClientEvent(player, "PhoneMedia:published", player, false, "La foto no es válida.")
        return
    end
    if countOwned(key) >= MAX_POSTS_PLAYER then
        notify(player, "Límite de publicaciones alcanzado.", "error")
        triggerClientEvent(player, "PhoneMedia:published", player, false, "Límite de publicaciones alcanzado.")
        return
    end
    local stored = jpeg
    if encodeString then
        local ok, b64 = pcall(encodeString, "base64", jpeg)
        if ok and type(b64) == "string" then stored = b64 end
    end
    dbExec(db, "INSERT INTO ig_posts (owner_key, owner_name, created, jpeg) VALUES (?, ?, ?, ?)",
        key, playerName(player), getRealTime().timestamp, stored)
    notify(player, "Publicación subida.", "success")
    triggerClientEvent(player, "PhoneMedia:published", player, true, "Publicación subida.")
    sendFeed(player, false)
end)

addEvent("PhoneMedia:vote", true)
addEventHandler("PhoneMedia:vote", root, function(postId, dir)
    local player = client
    if not validPlayer(player) then return end
    local key = playerKey(player)
    if not key then return end
    postId = tonumber(postId)
    dir = tonumber(dir)
    if not postId or (dir ~= 1 and dir ~= -1) then return end
    local now = getTickCount()
    if lastVote[player] and (now - lastVote[player]) < 400 then return end
    lastVote[player] = now
    local qh = dbQuery(db, "SELECT vote FROM ig_votes WHERE post_id = ? AND voter_key = ?", postId, key)
    local rows = qh and dbPoll(qh, -1)
    local prev = rows and rows[1] and tonumber(rows[1].vote)
    if prev == dir then
        return
    end
    if prev then
        if prev == 1 then
            dbExec(db, "UPDATE ig_posts SET likes = CASE WHEN likes > 0 THEN likes - 1 ELSE 0 END WHERE id = ?", postId)
        else
            dbExec(db, "UPDATE ig_posts SET dislikes = CASE WHEN dislikes > 0 THEN dislikes - 1 ELSE 0 END WHERE id = ?", postId)
        end
        dbExec(db, "UPDATE ig_votes SET vote = ? WHERE post_id = ? AND voter_key = ?", dir, postId, key)
    else
        dbExec(db, "INSERT INTO ig_votes (post_id, voter_key, vote) VALUES (?, ?, ?)", postId, key, dir)
    end
    if dir == 1 then
        dbExec(db, "UPDATE ig_posts SET likes = likes + 1 WHERE id = ?", postId)
    else
        dbExec(db, "UPDATE ig_posts SET dislikes = dislikes + 1 WHERE id = ?", postId)
    end
    local qh2 = dbQuery(db, "SELECT likes, dislikes FROM ig_posts WHERE id = ? LIMIT 1", postId)
    local rows2 = qh2 and dbPoll(qh2, -1)
    local likes = (rows2 and rows2[1] and tonumber(rows2[1].likes)) or 0
    local dislikes = (rows2 and rows2[1] and tonumber(rows2[1].dislikes)) or 0
    triggerClientEvent(root, "PhoneMedia:voteUpdate", resourceRoot, postId, likes, dislikes)
end)

local liveByPlayer = {}

local function packLives()
    local list = {}
    for p, data in pairs(liveByPlayer) do
        if isElement(p) then
            list[#list + 1] = { name = data.name, started = data.started }
        else
            liveByPlayer[p] = nil
        end
    end
    table.sort(list, function(a, b)
        return (a.started or 0) > (b.started or 0)
    end)
    return list
end

local function broadcastLives()
    triggerClientEvent(root, "PhoneMedia:lives", resourceRoot, packLives())
end

addEvent("PhoneMedia:requestLives", true)
addEventHandler("PhoneMedia:requestLives", root, function()
    local player = client
    if not validPlayer(player) then return end
    triggerClientEvent(player, "PhoneMedia:lives", resourceRoot, packLives())
    triggerClientEvent(player, "PhoneMedia:liveState", player, liveByPlayer[player] ~= nil)
end)

addEvent("PhoneMedia:liveToggle", true)
addEventHandler("PhoneMedia:liveToggle", root, function(on)
    local player = client
    if not validPlayer(player) then return end
    if on then
        liveByPlayer[player] = { name = playerName(player), started = getRealTime().timestamp }
    else
        liveByPlayer[player] = nil
    end
    triggerClientEvent(player, "PhoneMedia:liveState", player, liveByPlayer[player] ~= nil)
    broadcastLives()
end)

addEvent("PhoneMedia:deletePost", true)
addEventHandler("PhoneMedia:deletePost", root, function(postId)
    local player = client
    if not validPlayer(player) then return end
    local key = playerKey(player)
    if not key then return end
    postId = tonumber(postId)
    if not postId then return end
    dbExec(db, "DELETE FROM ig_posts WHERE id = ? AND owner_key = ?", postId, key)
    dbExec(db, "DELETE FROM ig_votes WHERE post_id = ?", postId)
    sendFeed(player, true)
end)

addEventHandler("onPlayerQuit", root, function()
    lastPublish[source] = nil
    lastVote[source] = nil
    if liveByPlayer[source] then
        liveByPlayer[source] = nil
        broadcastLives()
    end
end)
