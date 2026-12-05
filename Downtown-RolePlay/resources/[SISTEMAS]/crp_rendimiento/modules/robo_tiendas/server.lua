--[[ Robo a tiendas — servidor. Eventos validados, cooldown por NPC, zona automática. ]]

local CFG = StoreRobberyConfig
local npcById = {}
local npcList = {}
local cooldowns = {}
local activeByPlayer = {}
local policeBlips = {}
local startLock = {}

local function cfg(key, fallback)
    return CFG and CFG[key] ~= nil and CFG[key] or fallback
end

local function zoneOf(ped, fallbackX, fallbackY, fallbackZ)
    if isElement(ped) then
        local x, y, z = getElementPosition(ped)
        return CFG.zoneName(x, y, z)
    end
    return CFG.zoneName(fallbackX or 0, fallbackY or 0, fallbackZ or 0)
end

local function validPlayer(player)
    return isElement(player)
        and getElementType(player) == "player"
        and not isPedDead(player)
end

local function loggedIn(player)
    if exports.players and exports.players.isLoggedIn then
        return exports.players:isLoggedIn(player) == true
    end
    return true
end

local function isStateForce(player)
    if not exports.factions or not exports.factions.isPlayerInFaction then
        return false
    end
    local ids = cfg("factions", { 1, 13 })
    for i = 1, #ids do
        local ok, res = pcall(function()
            return exports.factions:isPlayerInFaction(player, ids[i])
        end)
        if ok and res then
            return true
        end
    end
    return false
end

local function distTo(player, ped)
    if not isElement(player) or not isElement(ped) then
        return 9999
    end
    if getElementInterior(player) ~= getElementInterior(ped) then
        return 9999
    end
    if getElementDimension(player) ~= getElementDimension(ped) then
        return 9999
    end
    local px, py, pz = getElementPosition(player)
    local x, y, z = getElementPosition(ped)
    return getDistanceBetweenPoints3D(px, py, pz, x, y, z)
end

local function giveReward(player, amount)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then
        return false
    end
    if exports.players and exports.players.giveMoney then
        return exports.players:giveMoney(player, amount) and true or false
    end
    givePlayerMoney(player, amount)
    return true
end

local function notifyChat(player, msg, r, g, b)
    if isElement(player) then
        outputChatBox(msg, player, r or 255, g or 80, b or 80)
    end
end

local function resetNpc(ped)
    if not isElement(ped) then
        return
    end
    setElementData(ped, "storeRobbery:robbing", false, true)
    setPedAnimation(ped, "COP_AMBIENT", "Coplook_loop", -1, true, false, false, true)
end

local function handsUp(ped)
    if not isElement(ped) then
        return
    end
    setPedAnimation(ped, "ped", "handsup", -1, false, false, false, true)
end

local function clearBlips(player)
    local pack = policeBlips[player]
    if not pack then
        return
    end
    if isTimer(pack.timer) then
        killTimer(pack.timer)
    end
    if pack.blips then
        for i = 1, #pack.blips do
            if isElement(pack.blips[i]) then
                destroyElement(pack.blips[i])
            end
        end
    end
    policeBlips[player] = nil
end

local function clearRobbery(player)
    local st = activeByPlayer[player]
    if not st then
        return
    end
    if isTimer(st.endTimer) then
        killTimer(st.endTimer)
    end
    if isTimer(st.checkTimer) then
        killTimer(st.checkTimer)
    end
    activeByPlayer[player] = nil
end

local function stopAlarm(npcId)
    triggerClientEvent(root, "crpRoboTiendas:alarm", resourceRoot, npcId, false)
end

local function cancelRobbery(player, ped, reason)
    local st = activeByPlayer[player]
    if st then
        stopAlarm(st.npcId)
    end
    clearRobbery(player)
    resetNpc(ped)
    if isElement(player) then
        triggerClientEvent(player, "crpRoboTiendas:finish", resourceRoot)
        if reason then
            notifyChat(player, reason, 255, 80, 80)
        end
    end
end

local function alertForces(player, zoneName)
    clearBlips(player)
    local ids = cfg("factions", { 1, 13 })
    local c = cfg("blipColor", { 255, 50, 50 })
    local icon = cfg("blipIcon", 41)
    local name = getPlayerName(player):gsub("_", " ")
    local place = zoneName and (" en " .. zoneName) or ""
    local msg = "[CENTRAL] Robo a tienda" .. place .. ". Sospechoso: " .. name .. "."

    if exports.factions and exports.factions.sendMessageToFaction then
        for i = 1, #ids do
            pcall(function()
                exports.factions:sendMessageToFaction(ids[i], msg, 255, 70, 70)
            end)
        end
    end

    local blips = {}
    for _, p in ipairs(getElementsByType("player")) do
        if isElement(p) and p ~= player and isStateForce(p) then
            outputChatBox(msg, p, 255, 70, 70)
            local blip = createBlipAttachedTo(player, icon, 2, c[1], c[2], c[3], 255, 0, 99999, p)
            if isElement(blip) then
                setElementData(blip, "blip:name", "Robo · " .. (zoneName or "Tienda"), false)
                blips[#blips + 1] = blip
            end
        end
    end

    local pack = { blips = blips }
    pack.timer = setTimer(function(pl)
        clearBlips(pl)
    end, cfg("robMs", 15 * 60 * 1000), 1, player)
    policeBlips[player] = pack
end

addEventHandler("onResourceStart", resourceRoot, function()
    local shops = cfg("shops", {})
    for i = 1, #shops do
        local v = shops[i]
        local ped = createPed(v.skin or 17, v.x, v.y, v.z, v.rot or 0)
        if isElement(ped) then
            setElementInterior(ped, v.int or 0)
            setElementDimension(ped, v.dim or 0)
            setElementFrozen(ped, true)
            local zone = CFG.zoneName(v.x, v.y, v.z)
            setElementData(ped, "storeRobbery:npc", true, true)
            setElementData(ped, "storeRobbery:id", i, true)
            setElementData(ped, "storeRobbery:name", zone, true)
            setElementData(ped, "storeRobbery:robbing", false, true)
            setPedAnimation(ped, "COP_AMBIENT", "Coplook_loop", -1, true, false, false, true)
            npcById[i] = ped
            npcList[#npcList + 1] = ped
        end
    end
end)

addEvent("crpRoboTiendas:start", true)
addEventHandler("crpRoboTiendas:start", root, function(npcId)
    local player = client
    if not validPlayer(player) or player ~= source then
        return
    end
    if not loggedIn(player) then
        return
    end

    local now = getTickCount()
    if startLock[player] and (now - startLock[player]) < cfg("fireRateMs", 1200) then
        return
    end
    startLock[player] = now

    if isPedInVehicle(player) then
        return
    end
    if isStateForce(player) then
        notifyChat(player, "No puedes robar de servicio.", 255, 80, 80)
        return
    end
    if getPedWeapon(player) < 22 then
        return
    end
    if activeByPlayer[player] then
        notifyChat(player, "Ya estás robando una tienda.", 255, 100, 100)
        return
    end

    npcId = tonumber(npcId)
    local ped = npcId and npcById[npcId]
    if not isElement(ped) or getElementData(ped, "storeRobbery:npc") ~= true then
        return
    end
    if distTo(player, ped) > cfg("startDist", 8) then
        notifyChat(player, "Acércate más al vendedor.", 255, 100, 100)
        return
    end
    if getElementData(ped, "storeRobbery:robbing") then
        notifyChat(player, "Este vendedor ya está siendo robado.", 255, 80, 80)
        return
    end
    if cooldowns[npcId] and now < cooldowns[npcId] then
        local minLeft = math.ceil((cooldowns[npcId] - now) / 60000)
        notifyChat(player, "Esta tienda ya fue robada. Espera " .. minLeft .. " min.", 255, 80, 80)
        return
    end

    local robMs = cfg("robMs", 15 * 60 * 1000)
    local zoneName = zoneOf(ped)
    setElementData(ped, "storeRobbery:name", zoneName, true)
    setElementData(ped, "storeRobbery:robbing", true, true)
    handsUp(ped)

    triggerClientEvent(root, "crpRoboTiendas:alarm", resourceRoot, npcId, true)
    triggerClientEvent(player, "crpRoboTiendas:progress", resourceRoot, npcId, robMs, zoneName)

    if exports.chat and exports.chat.me then
        pcall(function()
            exports.chat:me(player, "apunta al tendero y empieza a robar la tienda.")
        end)
    end

    alertForces(player, zoneName)
    notifyChat(player, "El tendero alza las manos. Quédate a menos de 10m (" .. math.floor(robMs / 60000) .. " min).", 255, 200, 80)

    local checkTimer = setTimer(function()
        local st = activeByPlayer[player]
        if not st then
            return
        end
        if not validPlayer(player) or not isElement(ped) then
            cancelRobbery(player, ped, nil)
            return
        end
        if distTo(player, ped) > cfg("maxDist", 10) then
            cancelRobbery(player, ped, "Te alejaste más de 10m. El robo se canceló.")
        end
    end, 1000, 0)

    local endTimer = setTimer(function()
        local st = activeByPlayer[player]
        if not st then
            return
        end
        if not validPlayer(player) or not isElement(ped) then
            stopAlarm(npcId)
            clearRobbery(player)
            resetNpc(ped)
            return
        end
        if distTo(player, ped) > cfg("maxDist", 10) then
            cancelRobbery(player, ped, "Te alejaste demasiado.")
            return
        end

        local reward = math.random(cfg("rewardMin", 800000), cfg("rewardMax", 2800000))
        giveReward(player, reward)
        notifyChat(player, "Robaste $" .. tostring(reward) .. " en " .. zoneOf(ped) .. ".", 80, 220, 120)
        triggerEvent("f3logros:progress", player, "tiendas", 1)

        clearRobbery(player)
        resetNpc(ped)
        stopAlarm(npcId)
        triggerClientEvent(player, "crpRoboTiendas:finish", resourceRoot)
        cooldowns[npcId] = getTickCount() + cfg("cooldownMs", 30 * 60 * 1000)
    end, robMs, 1)

    activeByPlayer[player] = {
        npcId = npcId,
        ped = ped,
        endTimer = endTimer,
        checkTimer = checkTimer,
    }
end)

addEvent("crpRoboTiendas:cancel", true)
addEventHandler("crpRoboTiendas:cancel", root, function(npcId)
    local player = client
    if not validPlayer(player) or player ~= source then
        return
    end
    local st = activeByPlayer[player]
    if not st then
        return
    end
    npcId = tonumber(npcId)
    if npcId and st.npcId ~= npcId then
        return
    end
    cancelRobbery(player, st.ped, "Te alejaste más de 10m. El robo se canceló.")
end)

addEventHandler("onPlayerQuit", root, function()
    startLock[source] = nil
    local st = activeByPlayer[source]
    if st then
        stopAlarm(st.npcId)
        clearRobbery(source)
        resetNpc(st.ped)
    end
    clearBlips(source)
end)

addEventHandler("onPlayerWasted", root, function()
    local st = activeByPlayer[source]
    if st then
        cancelRobbery(source, st.ped, "Moriste. El robo se canceló.")
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for i = 1, #npcList do
        if isElement(npcList[i]) then
            destroyElement(npcList[i])
        end
    end
end)
