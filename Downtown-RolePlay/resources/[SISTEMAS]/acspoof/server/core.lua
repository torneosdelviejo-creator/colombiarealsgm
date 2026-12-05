local punishedPlayers = {}

function clairePunish(player, reason)
    if not isElement(player) then return end

    local serial = getPlayerSerial(player)
    if isSerialWhitelisted(serial) then return end
    if punishedPlayers[player] then return end

    punishedPlayers[player] = true

    local kickReason = reason or "Claire: Rule violation"
    outputDebugString("[Claire] Player kicked: " .. getPlayerName(player) .. " | Reason: " .. kickReason, 3)
    kickPlayer(player, kickReason)
end

function claireBan(player, reason, hours)
    if not isElement(player) then return false end

    local serial = getPlayerSerial(player)
    if isSerialWhitelisted(serial) then return false end

    if punishedPlayers[player] then return false end

    punishedPlayers[player] = true

    hours = tonumber(hours) or 0
    local duration = hours == 0 and 0 or math.ceil(hours * 3600)
    local banReason = reason or "Claire: Anti-cheat"

    local userId = nil
    pcall(function()
        if exports.players then
            userId = exports.players:getUserID(player)
        end
    end)

    if userId then
        pcall(function()
            exports.sql:query_free(
                "UPDATE wcf1_user SET banned = 1, banReason = '%s', banUser = 0 WHERE userID = " .. tonumber(userId),
                banReason:gsub("'", "''")
            )
        end)
    end

    outputDebugString("[Claire] Ban anti-cheat: " .. getPlayerName(player):gsub("_", " "), 3)
    banPlayer(player, true, false, false, root, banReason, duration)
    if serial then
        addBan(nil, nil, serial, root, banReason, duration)
    end
    return true
end

addEvent("clairePunish", true)
addEventHandler("clairePunish", root, function(reason)
    clairePunish(client, reason)
end)

addEventHandler("onPlayerQuit", root, function()
    punishedPlayers[source] = nil
end)
