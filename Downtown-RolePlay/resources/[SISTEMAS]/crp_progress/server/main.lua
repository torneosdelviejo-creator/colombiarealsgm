--[[ crp_progress — servidor (disparar barra en cliente). ]]

local function lic(player)
    if type(licenseGuard) ~= "function" then
        return true
    end
    return licenseGuard(player or client)
end

local function isPlayer(el)
    return isElement(el) and getElementType(el) == "player"
end

local function startForPlayer(player, duration, label, opts)
    if not isPlayer(player) or not lic(player) then
        return false
    end
    triggerClientEvent(player, "crp_progress:start", resourceRoot, duration, label, opts or {})
    return true
end

local function stopForPlayer(player, cancelled)
    if not isPlayer(player) or not lic(player) then
        return false
    end
    triggerClientEvent(player, "crp_progress:stop", resourceRoot, cancelled == true)
    return true
end

function startProgressForPlayer(player, duration, label, opts)
    return startForPlayer(player, duration, label, opts)
end

function stopProgressForPlayer(player, cancelled)
    return stopForPlayer(player, cancelled)
end

addEvent("crp_progress:requestStart", true)
addEventHandler("crp_progress:requestStart", root, function(duration, label, opts)
    if client and lic(client) then
        startForPlayer(client, duration, label, opts)
    end
end)

addEvent("crp_progress:completed", true)
addEvent("crp_progress:cancelled", true)

addEventHandler("crp_progress:completed", root, function()
    -- Hook para otros scripts: addEventHandler("crp_progress:completed", root, fn)
end)

addEventHandler("crp_progress:cancelled", root, function()
    -- Hook cancelacion
end)
