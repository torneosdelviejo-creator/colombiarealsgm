local active = nil

local function minutesMs()
    local m = tonumber(CHALECO and CHALECO.minutes) or 1
    if m < 0.05 then m = 0.05 end
    if m > 30 then m = 30 end
    return math.floor(m * 60000)
end

local function copsNeeded()
    local n = tonumber(CHALECO and CHALECO.policeRequired) or 0
    if n < 0 then n = 0 end
    return math.floor(n)
end

local function stayMeters()
    local n = tonumber(CHALECO and CHALECO.stayMeters) or 7
    if n < 2 then n = 2 end
    return n
end

local function inFaction(player, factionId)
    local ok, res = pcall(function()
        return exports.factions:isPlayerInFaction(player, factionId)
    end)
    return ok and res and true or false
end

local function loggedIn(player)
    local ok, res = pcall(function()
        return exports.players:isLoggedIn(player)
    end)
    if not ok then
        return true
    end
    return res and true or false
end

local function notify(player, kind, text)
    if not isElement(player) then
        return
    end
    local ok = pcall(function()
        exports.crp_notify:AddDefault(player, kind, "Chaleco", text)
    end)
    if not ok then
        outputChatBox(text, player, 255, 255, 255)
    end
end

local function countPolice()
    local factionId = tonumber(CHALECO.policeFaction) or 1
    local n = 0
    for _, player in ipairs(getElementsByType("player")) do
        if inFaction(player, factionId) then
            n = n + 1
        end
    end
    return n
end

local function distToCraft(player)
    local x, y, z = getElementPosition(player)
    local dx = x - CHALECO.x
    local dy = y - CHALECO.y
    local dz = z - CHALECO.z
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function atSpot(player)
    if not isElement(player) then
        return false
    end
    if getElementInterior(player) ~= (tonumber(CHALECO.interior) or 0) then
        return false
    end
    if getElementDimension(player) ~= (tonumber(CHALECO.dimension) or 0) then
        return false
    end
    if isPedInVehicle(player) or isPedDead(player) then
        return false
    end
    return distToCraft(player) <= stayMeters()
end

local function clearBlips()
    if not active or not active.blips then
        return
    end
    for _, blip in ipairs(active.blips) do
        if isElement(blip) then
            destroyElement(blip)
        end
    end
    active.blips = {}
end

local function refundActive()
    if not active or active.refunded or active.done then
        return
    end
    active.refunded = true
    local player = active.player
    if not isElement(player) then
        return
    end
    for _, itemId in ipairs(active.taken or {}) do
        pcall(function()
            exports.items:give(player, itemId, 1)
        end)
    end
end

local function stopActive(text, kind)
    if not active then
        return
    end
    local player = active.player
    refundActive()
    clearBlips()
    if isElement(player) then
        triggerClientEvent(player, "crp_chaleco:done", resourceRoot, false)
        if text then
            notify(player, kind or "error", text)
        end
    end
    active = nil
end

local function alertPolice(player)
    local factions = CHALECO.alertFactions or { CHALECO.policeFaction or 1 }
    local px, py, pz = CHALECO.x, CHALECO.y, CHALECO.z
    for _, cop in ipairs(getElementsByType("player")) do
        local alert = false
        for _, factionId in ipairs(factions) do
            if inFaction(cop, factionId) then
                alert = true
                break
            end
        end
        if alert then
            outputChatBox("[CENTRAL] Están fabricando un chaleco antibalas. Revisen el mapa.", cop, 255, 70, 70)
            pcall(function()
                exports.crp_notify:AddInfo(cop, "Central", "Fabricación de chaleco en curso.")
            end)
            local blip = createBlip(px, py, pz, 41, 2, 255, 40, 40, 255, 0, 99999, cop)
            if blip then
                setElementInterior(blip, getElementInterior(cop))
                setElementDimension(blip, getElementDimension(cop))
                active.blips[#active.blips + 1] = blip
            end
        end
    end
end

local function finishCraft()
    if not active or not isElement(active.player) then
        active = nil
        return
    end
    local player = active.player
    active.done = true
    clearBlips()
    pcall(function()
        exports.items:give(player, tonumber(CHALECO.rewardItem) or 46, tonumber(CHALECO.rewardValue) or 100, "Chaleco Antibalas")
    end)
    triggerClientEvent(player, "crp_chaleco:done", resourceRoot, true)
    notify(player, "success", "Fabricaste un chaleco antibalas.")
    active = nil
end

local function deny(player, text)
    notify(player, "error", text)
    if isElement(player) then
        triggerClientEvent(player, "crp_chaleco:denied", resourceRoot, text)
    end
end

local function tryOpen(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    if not loggedIn(player) or isPedDead(player) or isPedInVehicle(player) then
        return
    end
    if active and active.player ~= player and isElement(active.player) then
        notify(player, "error", "Alguien ya está fabricando un chaleco.")
        return
    end
    if active and active.player == player then
        return
    end
    local need = copsNeeded()
    local cops = countPolice()
    if cops < need then
        notify(player, "error", "Se necesitan " .. need .. " policías conectados. Hay " .. cops .. ".")
        return
    end
    local list = {}
    for _, item in ipairs(CHALECO.items or {}) do
        local have = false
        local ok, res = pcall(function()
            return exports.items:has(player, item.id)
        end)
        have = ok and res and true or false
        list[#list + 1] = {
            id = item.id,
            name = item.name or ("Item " .. tostring(item.id)),
            have = have,
        }
    end
    triggerClientEvent(player, "crp_chaleco:open", resourceRoot, {
        items = list,
        minutes = tonumber(CHALECO.minutes) or 1,
        police = need,
        stay = stayMeters(),
    })
end

local function takeRequirements(player)
    local taken = {}
    for _, item in ipairs(CHALECO.items or {}) do
        local ok, slot = exports.items:has(player, item.id)
        if not ok then
            for _, itemId in ipairs(taken) do
                exports.items:give(player, itemId, 1)
            end
            return false, item.name or "un material"
        end
        if not exports.items:take(player, slot) then
            for _, itemId in ipairs(taken) do
                exports.items:give(player, itemId, 1)
            end
            return false, item.name or "un material"
        end
        taken[#taken + 1] = item.id
    end
    return true, taken
end

addEvent("crp_chaleco:start", true)
addEventHandler("crp_chaleco:start", root, function()
    local player = client
    if not isElement(player) or player ~= source then
        return
    end
    if active and isElement(active.player) then
        deny(player, "Alguien ya está fabricando un chaleco.")
        return
    end
    local need = copsNeeded()
    if countPolice() < need then
        deny(player, "Ya no hay suficientes policías conectados.")
        return
    end
    if not atSpot(player) then
        deny(player, "Quédate a " .. stayMeters() .. " metros del marker.")
        return
    end
    local ok, takenOrName = takeRequirements(player)
    if not ok then
        deny(player, "Te falta " .. tostring(takenOrName) .. ".")
        return
    end
    active = {
        player = player,
        taken = takenOrName,
        elapsed = 0,
        total = minutesMs(),
        away = 0,
        blips = {},
        lastTick = getTickCount(),
        done = false,
        refunded = false,
    }
    alertPolice(player)
    triggerClientEvent(player, "crp_chaleco:begin", resourceRoot, active.total, stayMeters())
    notify(player, "info", "La policía fue avisada. No te alejes más de " .. stayMeters() .. " metros.")
    outputChatBox("Fabricando chaleco. Quédate junto al marker.", player, 255, 220, 120)
end)

setTimer(function()
    if not active or not isElement(active.player) then
        if active then
            stopActive()
        end
        return
    end
    local now = getTickCount()
    local dt = now - (active.lastTick or now)
    active.lastTick = now
    if dt < 0 or dt > 2000 then
        dt = 250
    end
    local player = active.player
    if isPedDead(player) then
        stopActive("Se canceló la fabricación.", "error")
        return
    end
    if not atSpot(player) then
        active.away = (active.away or 0) + dt
        local limit = (tonumber(CHALECO.cancelAwaySeconds) or 20) * 1000
        if active.away >= limit then
            stopActive("Te alejaste y se canceló la fabricación. Te devolvieron los materiales.", "error")
            return
        end
        triggerClientEvent(player, "crp_chaleco:sync", resourceRoot, active.elapsed, active.total, true)
        return
    end
    active.away = 0
    active.elapsed = active.elapsed + dt
    if active.elapsed >= active.total then
        finishCraft()
        return
    end
    triggerClientEvent(player, "crp_chaleco:sync", resourceRoot, active.elapsed, active.total, false)
end, 250, 0)

local marker = createMarker(CHALECO.x, CHALECO.y, CHALECO.z - 1, "cylinder", 1.7, 0, 0, 0, 0)
setElementInterior(marker, tonumber(CHALECO.interior) or 0)
setElementDimension(marker, tonumber(CHALECO.dimension) or 0)
setElementData(marker, "chaleco:marker", true, true)

addEventHandler("onMarkerHit", marker, function(hitElement, matchingDimension)
    if not matchingDimension or getElementType(hitElement) ~= "player" then
        return
    end
    tryOpen(hitElement)
end)

addEventHandler("onPlayerQuit", root, function()
    if active and active.player == source then
        stopActive()
    end
end)

addEventHandler("onPlayerWasted", root, function()
    if active and active.player == source then
        stopActive("Se canceló la fabricación.", "error")
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    if active then
        stopActive("Se reinició el sistema. Te devolvieron los materiales.", "info")
    end
    if isElement(marker) then
        destroyElement(marker)
    end
end)
