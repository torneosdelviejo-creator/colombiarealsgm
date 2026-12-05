--[[ crp_ia_npc — servidor multi-NPC: patrulla + reacción ]]

local agents = {}      -- [id] = state
local pedToAgent = {}  -- [ped] = state
local deadToAgent = {} -- [corpse] = state
local lootBoxToAgent = {} -- [lootBox] = state
local resourceStopping = false
local spawnAgent -- forward decl (revive / fallback)

local function defaults()
    return Config.Defaults or {}
end

local function cfgOf(agent, key, fallback)
    local n = agent.cfg or {}
    local d = defaults()
    if n[key] ~= nil then
        return n[key]
    end
    if d[key] ~= nil then
        return d[key]
    end
    return fallback
end

local function reactionOf(agent)
    return agent.cfg.reaction or Config.Reaction or {}
end

local function takeAllWeapons(ped)
    if not isElement(ped) then
        return
    end
    for slot = 0, 12 do
        local w = getPedWeapon(ped, slot)
        if w and w > 0 then
            takeWeapon(ped, w)
        end
    end
end

local function notify(player, kind, title, msg)
    if not isElement(player) then
        return
    end
    if exports.crp_notify and exports.crp_notify.AddDefault then
        exports.crp_notify:AddDefault(player, kind or "info", title or "NPC", msg)
    else
        outputChatBox("[" .. tostring(title or "NPC") .. "] " .. tostring(msg), player, 255, 220, 100)
    end
end

local function roleOf(agent)
    local r = string.lower(tostring(cfgOf(agent, "role", "civil") or "civil"))
    if r == "trabajador" or r == "worker" or r == "empleado" then
        return "trabajador"
    end
    return "civil"
end

local function roleTitle(agent)
    return roleOf(agent) == "trabajador" and "Trabajador" or "Civil"
end

local function rolePhrase(agent)
    if roleOf(agent) == "trabajador" then
        local company = cfgOf(agent, "company", nil)
        if company and tostring(company) ~= "" then
            return "trabajador del " .. tostring(company)
        end
        return "trabajador"
    end
    return "civil"
end

local function mdClientName(agent)
    local name = tostring(cfgOf(agent, "name", "NPC"))
    if roleOf(agent) == "trabajador" then
        local company = cfgOf(agent, "company", "negocio")
        return "Trabajador " .. tostring(company) .. " · " .. name
    end
    return "Civil · " .. name
end

local function mdCallMessage(agent)
    local name = tostring(cfgOf(agent, "name", "NPC"))
    if roleOf(agent) == "trabajador" then
        local company = cfgOf(agent, "company", "un negocio")
        return "Trabajador de " .. tostring(company) .. " herido tras un robo (" .. name .. ")"
    end
    return "Civil herido tras un robo (" .. name .. ")"
end

local function applyNpcVitality(ped, agent)
    if not isElement(ped) then
        return
    end
    local cfg = (reactionOf(agent).combat) or {}
    local hp = tonumber(cfg.health) or 35
    local armor = tonumber(cfg.armor) or 0
    if hp < 1 then
        hp = 1
    elseif hp > 100 then
        hp = 100
    end
    if armor < 0 then
        armor = 0
    elseif armor > 100 then
        armor = 100
    end
    setElementHealth(ped, hp)
    if setPedArmor then
        setPedArmor(ped, armor)
    end
end

local function clearAgentTimer(agent, key)
    if not agent or not agent.timers then
        return
    end
    local t = agent.timers[key]
    if t and isTimer(t) then
        killTimer(t)
    end
    agent.timers[key] = nil
end

local function clearAllAgentTimers(agent)
    if not agent or not agent.timers then
        return
    end
    for key in pairs(agent.timers) do
        clearAgentTimer(agent, key)
    end
end

local function facingRotation(fromX, fromY, toX, toY)
    local dx, dy = toX - fromX, toY - fromY
    if dx == 0 and dy == 0 then
        return 0
    end
    return -math.deg(math.atan2(dx, dy))
end

local function syncNpcState(agent, mode, focus)
    local ped = agent.ped
    if not isElement(ped) then
        return
    end
    setElementData(ped, "crp_ia_npc:mode", mode or "patrol", true)
    if isElement(focus) then
        setElementData(ped, "crp_ia_npc:focus", focus, true)
    else
        removeElementData(ped, "crp_ia_npc:focus")
    end
end

local function isReacting(agent)
    local s = agent.state
    return s == "collab" or s == "collab_hold" or s == "return_home" or s == "hostile"
end

local function sameWorld(agent, player)
    local ped = agent.ped
    if not isElement(player) or not isElement(ped) then
        return false
    end
    return getElementInterior(player) == getElementInterior(ped)
        and getElementDimension(player) == getElementDimension(ped)
end

local function distTo(agent, el)
    local ped = agent.ped
    if not isElement(el) or not isElement(ped) then
        return 9999
    end
    local x, y, z = getElementPosition(ped)
    local px, py, pz = getElementPosition(el)
    return getDistanceBetweenPoints3D(x, y, z, px, py, pz)
end

local function playerHasWeaponDrawn(player)
    if not isElement(player) then
        return false
    end
    local w = getPedWeapon(player)
    return type(w) == "number" and w >= 22 and w <= 38
end

local function putPlayerUnconscious(agent, player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    if getElementData(player, "muerto") == true then
        triggerClientEvent(player, "medico:showDeadUI", player)
        return
    end
    if isPedInVehicle(player) then
        removePedFromVehicle(player)
    end
    setElementHealth(player, 1)
    setElementData(player, "muerto:killer", cfgOf(agent, "name", roleTitle(agent)))
    triggerEvent("onSufrirAtaque", player, false, 22, 3, true, false)
    if getElementData(player, "muerto") ~= true then
        setElementData(player, "muerto", true)
        setPedAnimation(player, "crack", "crckidle2", -1, true, false, false, false)
        local medRes = getResourceFromName("medico")
        if medRes and getResourceState(medRes) == "running" and exports.medico and exports.medico.bloquearArmasMuerto then
            exports.medico:bloquearArmasMuerto(player)
        end
    end
    setElementHealth(player, 1)
    triggerClientEvent(player, "medico:showDeadUI", player)
end

local function pickWeightedWaitMs(buckets)
    if type(buckets) ~= "table" or #buckets == 0 then
        return math.random(10000, 25000)
    end
    local total = 0
    for _, b in ipairs(buckets) do
        total = total + math.max(0, tonumber(b.weight) or 0)
    end
    if total <= 0 then
        local b = buckets[1]
        local a = math.floor(tonumber(b.minMs) or 8000)
        local z = math.floor(tonumber(b.maxMs) or a)
        if z < a then z = a end
        return math.random(a, z)
    end
    local roll = math.random() * total
    local acc = 0
    for _, b in ipairs(buckets) do
        acc = acc + math.max(0, tonumber(b.weight) or 0)
        if roll <= acc then
            local a = math.floor(tonumber(b.minMs) or 8000)
            local z = math.floor(tonumber(b.maxMs) or a)
            if z < a then z = a end
            return math.random(a, z)
        end
    end
    local last = buckets[#buckets]
    local a = math.floor(tonumber(last.minMs) or 8000)
    local z = math.floor(tonumber(last.maxMs) or a)
    if z < a then z = a end
    return math.random(a, z)
end

------------------------------------------------------------
-- Caminata
------------------------------------------------------------

local function getWalkSpeedUnits(agent)
    local name = cfgOf(agent, "walkSpeed", "walk")
    if type(name) == "number" then
        return name
    end
    return NPC_SPEED_ONFOOT[name] or NPC_SPEED_ONFOOT.walk
end

local function arriveDist(agent)
    return tonumber(cfgOf(agent, "arriveDistance", 1.25)) or 1.25
end

local function setWalkDest(agent, point)
    local ped = agent.ped
    if not isElement(ped) then
        return
    end
    if point then
        setElementData(ped, WALK_DEST, { point.x, point.y, point.z }, true)
        setElementData(ped, WALK_ACTIVE, true, true)
        setElementData(ped, WALK_SPEED, cfgOf(agent, "walkSpeed", "walk"), true)
        setElementData(ped, "crp_ia_npc:arrive", arriveDist(agent), true)
        setPedAnimation(ped)
    else
        setElementData(ped, WALK_DEST, false, true)
        setElementData(ped, WALK_ACTIVE, false, true)
    end
end

local function stopWalk(agent)
    setWalkDest(agent, false)
    if isElement(agent.ped) then
        setPedAnimation(agent.ped)
    end
end

local function setIdleAnim(agent)
    stopWalk(agent)
    if isElement(agent.ped) then
        setPedAnimation(agent.ped, "PED", "IDLE_stance", -1, true, false, false, false)
    end
end

local function setHandsUpAnim(agent)
    stopWalk(agent)
    if isElement(agent.ped) then
        setPedAnimation(agent.ped, "PED", "handsup", -1, false, false, false, true)
    end
end

local function buildPath(agent, direction)
    local wps = agent.waypoints
    local forward = {}
    for i = 1, #wps do
        forward[i] = wps[i]
    end
    if direction ~= "back" then
        return forward
    end
    local back = {}
    for i = #forward, 1, -1 do
        back[#back + 1] = forward[i]
    end
    return back
end

local function startPhase(agent, direction)
    agent.state = direction
    agent.path = buildPath(agent, direction)
    agent.pathIndex = 2
    agent.waitingUntil = 0
    if agent.pathIndex > #agent.path then
        return false
    end
    syncNpcState(agent, "patrol", nil)
    setWalkDest(agent, agent.path[agent.pathIndex])
    return true
end

local function applyWaitFacing(agent)
    local ped = agent.ped
    if not isElement(ped) then
        return
    end
    local start = agent.waypoints[1]
    if not start then
        return
    end
    local waitRot = cfgOf(agent, "waitRotation", nil)
    if waitRot ~= nil then
        setElementRotation(ped, 0, 0, tonumber(waitRot) or 0)
        return
    end
    local look = cfgOf(agent, "waitLookAt", nil)
    if type(look) == "table" and look.x and look.y then
        setElementRotation(ped, 0, 0, facingRotation(start.x, start.y, look.x, look.y))
        return
    end
    if agent.waypoints[2] then
        setElementRotation(ped, 0, 0, facingRotation(start.x, start.y, agent.waypoints[2].x, agent.waypoints[2].y))
    end
end

local function beginWaitAtStart(agent, forceSnap)
    agent.waitingUntil = getTickCount() + pickWeightedWaitMs(cfgOf(agent, "waitAtStart", {}))
    agent.state = "wait"
    agent.pathIndex = 1
    agent.path = {}
    stopWalk(agent)
    setIdleAnim(agent)
    setElementCollisionsEnabled(agent.ped, true)
    syncNpcState(agent, "patrol", nil)
    takeAllWeapons(agent.ped)

    local start = agent.waypoints[1]
    if start and forceSnap then
        setElementPosition(agent.ped, start.x, start.y, start.z)
        agent.logical.x, agent.logical.y, agent.logical.z = start.x, start.y, start.z
    elseif isElement(agent.ped) then
        local x, y, z = getElementPosition(agent.ped)
        agent.logical.x, agent.logical.y, agent.logical.z = x, y, z
    end
    applyWaitFacing(agent)
end

local function beginOutbound(agent)
    if #agent.waypoints < 2 then
        return
    end
    startPhase(agent, "out")
end

local function afterOutboundComplete(agent)
    agent.state = "pause_end"
    agent.waitingUntil = getTickCount() + math.max(0, tonumber(cfgOf(agent, "waitAtEndMs", 1500)) or 0)
    stopWalk(agent)
    setIdleAnim(agent)
end

--- Guarda dónde iba la patrulla para reanudarla tras colaborar/combatir
local function snapshotPatrol(agent)
    if agent.state == "out" or agent.state == "back" then
        local pathCopy = {}
        for i = 1, #(agent.path or {}) do
            pathCopy[i] = agent.path[i]
        end
        agent.resume = {
            state = agent.state,
            path = pathCopy,
            pathIndex = agent.pathIndex,
        }
    elseif agent.state == "pause_end" then
        agent.resume = { state = "pause_end" }
    elseif agent.state == "wait" then
        agent.resume = { state = "wait" }
    else
        agent.resume = nil
    end
end

local function beginReturnHome(agent)
    agent.state = "return_home"
    agent.waitingUntil = 0
    agent.path = { agent.waypoints[1] }
    agent.pathIndex = 1
    takeAllWeapons(agent.ped)
    syncNpcState(agent, "patrol", nil)
    triggerClientEvent(root, "crp_ia_npc:combatStop", resourceRoot, agent.ped)
    if isElement(agent.ped) then
        local x, y, z = getElementPosition(agent.ped)
        agent.logical.x, agent.logical.y, agent.logical.z = x, y, z
    end
    if agent.waypoints[1] then
        setWalkDest(agent, agent.waypoints[1])
    else
        beginWaitAtStart(agent, true)
    end
end

--- Reanuda la ruta desde el waypoint que iba, o vuelve al inicio si no hay snapshot
local function resumeAfterReaction(agent, preferResume)
    agent.hostileTargets = {}
    agent.hostileFocus = nil
    agent.combatAmmo = 0
    agent.combatEndAt = 0
    agent.reactionCooldownUntil = getTickCount() + (tonumber(reactionOf(agent).cooldownMs) or 1800000)
    agent.collabTarget = nil
    takeAllWeapons(agent.ped)
    triggerClientEvent(root, "crp_ia_npc:combatStop", resourceRoot, agent.ped)

    local collabCfg = (reactionOf(agent).collab) or {}
    local resume = agent.resume
    agent.resume = nil

    local wantResume = preferResume and collabCfg.resumePatrol ~= false and type(resume) == "table"

    if wantResume and (resume.state == "out" or resume.state == "back") and resume.path and resume.pathIndex then
        agent.state = resume.state
        agent.path = resume.path
        agent.pathIndex = resume.pathIndex
        agent.waitingUntil = 0
        if isElement(agent.ped) then
            local x, y, z = getElementPosition(agent.ped)
            agent.logical.x, agent.logical.y, agent.logical.z = x, y, z
            setPedAnimation(agent.ped)
        end
        syncNpcState(agent, "patrol", nil)

        local dest = agent.path[agent.pathIndex]
        if dest then
            setWalkDest(agent, dest)
        else
            -- Ya no hay destino: cerrar fase
            if agent.state == "out" then
                afterOutboundComplete(agent)
            else
                beginWaitAtStart(agent, false)
            end
        end
        return
    end

    if wantResume and resume.state == "pause_end" then
        startPhase(agent, "back")
        return
    end

    if wantResume and resume.state == "wait" then
        beginOutbound(agent)
        return
    end

    beginReturnHome(agent)
end

local function endReactionWalkHome(agent)
    resumeAfterReaction(agent, false)
end

local function advanceWaypoint(agent)
    if agent.state == "return_home" then
        beginWaitAtStart(agent, false)
        return
    end

    agent.pathIndex = agent.pathIndex + 1
    if agent.pathIndex > #agent.path then
        if agent.state == "out" then
            afterOutboundComplete(agent)
        elseif agent.state == "back" then
            beginWaitAtStart(agent, false)
        end
        return
    end
    setWalkDest(agent, agent.path[agent.pathIndex])
end

local function stepLogical(agent, tx, ty, tz, dt)
    local L = agent.logical
    local ped = agent.ped
    local dx, dy, dz = tx - L.x, ty - L.y, tz - L.z
    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
    local arrive = arriveDist(agent)

    if dist <= arrive then
        L.x, L.y, L.z = tx, ty, tz
        setElementPosition(ped, tx, ty, tz, false)
        return true
    end

    local move = getWalkSpeedUnits(agent) * dt
    if move > dist then
        move = dist
    end
    local k = move / dist
    L.x = L.x + dx * k
    L.y = L.y + dy * k
    L.z = L.z + dz * k
    setElementPosition(ped, L.x, L.y, L.z, false)
    setPedRotation(ped, -math.deg(math.atan2(dx, dy)))
    return false
end

local function tickWalk(agent, dt)
    local ped = agent.ped
    if not isElement(ped) then
        return
    end
    if agent.state ~= "out" and agent.state ~= "back" and agent.state ~= "return_home" then
        return
    end

    local dest
    if agent.state == "return_home" then
        dest = agent.waypoints[1]
    else
        dest = agent.path[agent.pathIndex]
    end
    if not dest then
        return
    end

    if getElementSyncer(ped) then
        local x, y, z = getElementPosition(ped)
        agent.logical.x, agent.logical.y, agent.logical.z = x, y, z
        if getDistanceBetweenPoints3D(x, y, z, dest.x, dest.y, dest.z) <= arriveDist(agent) then
            advanceWaypoint(agent)
        end
    else
        if stepLogical(agent, dest.x, dest.y, dest.z, dt) then
            advanceWaypoint(agent)
        end
    end
end

------------------------------------------------------------
-- Reacción
------------------------------------------------------------

local function buildHostileList(agent, aimer)
    local cfg = reactionOf(agent)
    local storeDist = tonumber(cfg.storeDistance) or 22
    agent.hostileTargets = {}
    if isElement(aimer) and sameWorld(agent, aimer) then
        agent.hostileTargets[aimer] = true
    end
    for _, p in ipairs(getElementsByType("player")) do
        if sameWorld(agent, p) and distTo(agent, p) <= storeDist and playerHasWeaponDrawn(p) then
            agent.hostileTargets[p] = true
        end
    end
end

local function pickHostileFocus(agent)
    local cfg = (reactionOf(agent).combat) or {}
    local engage = tonumber(cfg.engageDistance) or 16

    if cfg.preferAimer ~= false and isElement(agent.collabTarget) and agent.hostileTargets[agent.collabTarget] then
        if sameWorld(agent, agent.collabTarget) and not isPedDead(agent.collabTarget) and getElementHealth(agent.collabTarget) > 0 then
            if distTo(agent, agent.collabTarget) <= engage then
                return agent.collabTarget
            end
        end
    end

    local best, bestDist = nil, 9999
    for p in pairs(agent.hostileTargets) do
        if isElement(p) and sameWorld(agent, p) and not isPedDead(p) and getElementHealth(p) > 0 then
            local d = distTo(agent, p)
            if d <= engage and d < bestDist then
                best, bestDist = p, d
            end
        else
            agent.hostileTargets[p] = nil
        end
    end
    return best
end

local function deliverKeys(agent, player)
    local cfg = (reactionOf(agent).collab) or {}
    local itemId = tonumber(cfg.itemId) or 157
    local itemValue = SafeSystem_getKeyValue(agent.id) or cfg.itemValue or 1
    local itemName = SafeSystem_getKeyName(agent.id) or tostring(cfg.itemName or "Llave Universal")

    local ok = false
    if exports.items and exports.items.give then
        ok = exports.items:give(player, itemId, itemValue, itemName) and true or false
    end
    if ok then
        agent.keyGiven = true
        notify(player, "success", roleTitle(agent),
            roleOf(agent) == "trabajador"
                and ("Te entrega la llave de la caja fuerte de " .. tostring(cfgOf(agent, "company", "su negocio")) .. " y se aleja.")
                or "Te entrega la llave de su caja fuerte y se aleja.")
    else
        notify(player, "error", roleTitle(agent), "Quiso darte las llaves, pero no caben en el inventario.")
    end
end

local function startCollaborate(agent, player)
    snapshotPatrol(agent)
    stopWalk(agent)
    agent.state = "collab"
    agent.collabTarget = player
    local cfg = (reactionOf(agent).collab) or {}
    agent.waitingUntil = getTickCount() + (tonumber(cfg.surrenderTimeoutMs) or 45000)
    setHandsUpAnim(agent)
    setElementCollisionsEnabled(agent.ped, true)
    syncNpcState(agent, "collab", player)
    if isElement(agent.ped) and isElement(player) then
        local px, py = getElementPosition(player)
        local nx, ny = getElementPosition(agent.ped)
        setElementRotation(agent.ped, 0, 0, facingRotation(nx, ny, px, py))
    end
    triggerClientEvent(root, "crp_ia_npc:react", resourceRoot, agent.ped, "collab", player)
end

local function finishCollabDeliver(agent)
    if agent.state ~= "collab" or not isElement(agent.collabTarget) then
        return false
    end
    local cfg = (reactionOf(agent).collab) or {}
    if distTo(agent, agent.collabTarget) > (tonumber(cfg.deliverDistance) or 2.0) then
        return false
    end
    deliverKeys(agent, agent.collabTarget)
    setIdleAnim(agent)
    agent.state = "collab_hold"
    agent.waitingUntil = getTickCount() + (tonumber(cfg.afterDeliverWaitMs) or 2000)
    syncNpcState(agent, "patrol", nil)
    return true
end

local function tickCollabSurrender(agent)
    if not isElement(agent.collabTarget) or not sameWorld(agent, agent.collabTarget) or isPedDead(agent.collabTarget) then
        resumeAfterReaction(agent, true)
        return
    end
    if finishCollabDeliver(agent) then
        return
    end
    if getTickCount() >= agent.waitingUntil then
        resumeAfterReaction(agent, true)
    end
end

local function startHostile(agent, player)
    snapshotPatrol(agent)
    local cfg = (reactionOf(agent).combat) or {}
    local weaponId = tonumber(cfg.weaponId) or 22
    local ammo = tonumber(cfg.ammo) or 30

    stopWalk(agent)
    agent.state = "hostile"
    agent.collabTarget = player
    buildHostileList(agent, player)
    agent.combatAmmo = ammo
    agent.combatEndAt = getTickCount() + (tonumber(cfg.maxCombatMs) or 60000)
    agent.lastShotAt = 0
    agent.lastRetargetAt = 0
    takeAllWeapons(agent.ped)
    -- No regenerar vida al pelear: si ya le pegaron, se mantiene herido
    if setPedArmor then
        setPedArmor(agent.ped, tonumber(cfg.armor) or 0)
    end
    setElementCollisionsEnabled(agent.ped, true)
    giveWeapon(agent.ped, weaponId, ammo + 50, true)
    setPedWeaponSlot(agent.ped, 2)
    if setPedStat then
        setPedStat(agent.ped, 69, 999)
        setPedStat(agent.ped, 76, 999)
    end
    agent.hostileFocus = pickHostileFocus(agent) or player
    syncNpcState(agent, "hostile", agent.hostileFocus)
    notify(player, "error", roleTitle(agent),
        roleOf(agent) == "trabajador" and "¡El trabajador sacó un arma!" or "¡El civil sacó un arma!")
    triggerClientEvent(root, "crp_ia_npc:react", resourceRoot, agent.ped, "hostile", agent.hostileFocus)
end

local function tryReact(agent, player)
    local cfg = reactionOf(agent)
    if cfg.enabled == false or not isElement(agent.ped) or not isElement(player) then
        return
    end
    if isReacting(agent) then
        return
    end
    if getTickCount() < (agent.reactionCooldownUntil or 0) then
        local now = getTickCount()
        if now - (agent.lastCooldownNotify[player] or 0) > 8000 then
            agent.lastCooldownNotify[player] = now
            local leftMin = math.max(1, math.ceil((agent.reactionCooldownUntil - now) / 60000))
            notify(player, "info", roleTitle(agent),
                (roleOf(agent) == "trabajador" and "Este trabajador" or "Este civil")
                    .. " ya fue amenazado. Espera ~" .. leftMin .. " min.")
        end
        return
    end
    if not sameWorld(agent, player) then
        return
    end
    if distTo(agent, player) > (tonumber(cfg.detectDistance) or 18) then
        return
    end
    if math.random() <= (tonumber(cfg.collaborateChance) or 0.35) then
        startCollaborate(agent, player)
    else
        startHostile(agent, player)
    end
end

addEvent("crp_ia_npc:aimed", true)
addEventHandler("crp_ia_npc:aimed", root, function(ped)
    local player = client
    local agent = pedToAgent[ped]
    if not isElement(player) or not agent then
        return
    end
    tryReact(agent, player)
end)

local function tickHostile(agent)
    local cfg = (reactionOf(agent).combat) or {}
    local now = getTickCount()
    local ped = agent.ped

    if now >= agent.combatEndAt or agent.combatAmmo <= 0 then
        endReactionWalkHome(agent)
        return
    end

    buildHostileList(agent, agent.collabTarget)

    if now - agent.lastRetargetAt >= (tonumber(cfg.retargetMs) or 900) then
        agent.lastRetargetAt = now
        agent.hostileFocus = pickHostileFocus(agent)
        syncNpcState(agent, "hostile", agent.hostileFocus)
        if isElement(agent.hostileFocus) then
            triggerClientEvent(root, "crp_ia_npc:combatFocus", resourceRoot, ped, agent.hostileFocus)
        end
    end

    if not isElement(agent.hostileFocus) then
        endReactionWalkHome(agent)
        return
    end

    local hx, hy, hz = getElementPosition(agent.hostileFocus)
    local nx, ny = getElementPosition(ped)
    setElementRotation(ped, 0, 0, facingRotation(nx, ny, hx, hy))
    if setPedAimTarget then
        setPedAimTarget(ped, hx, hy, hz + 0.55)
    end

    if now - agent.lastShotAt < (tonumber(cfg.fireIntervalMs) or 900) then
        return
    end
    agent.lastShotAt = now
    agent.combatAmmo = agent.combatAmmo - 1
    agent.pendingShotId = (agent.pendingShotId or 0) + 1
    triggerClientEvent(root, "crp_ia_npc:firePulse", resourceRoot, ped, agent.hostileFocus, agent.pendingShotId)
    triggerClientEvent(agent.hostileFocus, "crp_ia_npc:checkLos", resourceRoot, ped, agent.pendingShotId)
end

addEvent("crp_ia_npc:losResult", true)
addEventHandler("crp_ia_npc:losResult", root, function(ped, shotId, clear)
    local player = client
    local agent = pedToAgent[ped]
    if not agent or agent.state ~= "hostile" or not isElement(agent.ped) then
        return
    end
    if player ~= agent.hostileFocus or tonumber(shotId) ~= agent.pendingShotId or clear ~= true then
        return
    end
    if distTo(agent, player) > (((reactionOf(agent).combat) or {}).engageDistance or 16) + 2 then
        return
    end

    local combat = (reactionOf(agent).combat) or {}
    local dmg = tonumber(combat.damagePerShot) or 5
    local weaponId = tonumber(combat.weaponId) or 22
    local hp = getElementHealth(player)
    triggerClientEvent(player, "crp_ia_npc:bulletHit", player, weaponId, 3)
    setElementData(player, "herida3", true)

    if hp - dmg <= 0 then
        putPlayerUnconscious(agent, player)
        agent.hostileTargets[player] = nil
        agent.hostileFocus = pickHostileFocus(agent)
        syncNpcState(agent, "hostile", agent.hostileFocus)
    else
        setElementHealth(player, hp - dmg)
    end
end)

------------------------------------------------------------
-- Tick / spawn
------------------------------------------------------------

local function tickAgent(agent, now, dt)
    if not agent or agent.state == "downed" or agent.reviving then
        return
    end
    if not isElement(agent.ped) or isPedDead(agent.ped) then
        return
    end
    if not isElement(agent.ped) or #agent.waypoints < 2 then
        return
    end

    if agent.state == "collab" then
        tickCollabSurrender(agent)
        return
    end
    if agent.state == "collab_hold" then
        if now >= agent.waitingUntil then
            resumeAfterReaction(agent, true)
        end
        return
    end
    if agent.state == "hostile" then
        tickHostile(agent)
        return
    end
    if agent.state == "wait" then
        if now >= agent.waitingUntil then
            beginOutbound(agent)
        end
        return
    end
    if agent.state == "pause_end" then
        if now >= agent.waitingUntil then
            startPhase(agent, "back")
        end
        return
    end
    tickWalk(agent, dt)
end

local function onMoveTick()
    local now = getTickCount()
    for _, agent in pairs(agents) do
        local dt = (now - agent.lastWalkTick) / 1000
        agent.lastWalkTick = now
        if dt <= 0 then
            dt = 0.05
        elseif dt > 0.25 then
            dt = 0.25
        end
        tickAgent(agent, now, dt)
    end
end

local function releaseLootReview(agent, player)
    if not agent then
        return
    end
    if player and agent.lootReviewer ~= player then
        return
    end
    local reviewer = agent.lootReviewer
    agent.lootReviewer = nil
    if isElement(agent.deadNpc) then
        removeElementData(agent.deadNpc, "crp_ia_npc:beingLooted")
    end
    if isElement(reviewer) then
        triggerClientEvent(reviewer, "crp_ia_npc:lootProgress", resourceRoot, false)
    end
end

local function destroyLootBox(agent)
    if not agent then
        return
    end
    local box = agent.lootBox
    agent.lootBox = nil
    if isElement(box) then
        lootBoxToAgent[box] = nil
        destroyElement(box)
    end
end

local function createLootBoxForAgent(agent)
    destroyLootBox(agent)
    if not agent or not isElement(agent.deadNpc) or agent.keyGiven or agent.keysLooted then
        return nil
    end

    local lootCfg = (reactionOf(agent).loot) or {}
    local collab = (reactionOf(agent).collab) or {}
    local itemId = tonumber(lootCfg.itemId) or tonumber(collab.itemId) or 157
    local itemValue = SafeSystem_getKeyValue(agent.id) or lootCfg.itemValue or collab.itemValue or 1
    local itemName = SafeSystem_getKeyName(agent.id)
        or tostring(lootCfg.itemName or collab.itemName or "Llave Universal")

    local x, y, z = getElementPosition(agent.deadNpc)
    local box = createObject(1220, x, y, z - 0.85)
    if not isElement(box) then
        return nil
    end

    setElementInterior(box, getElementInterior(agent.deadNpc))
    setElementDimension(box, getElementDimension(agent.deadNpc))
    setElementAlpha(box, 0)
    setElementCollisionsEnabled(box, false)
    setElementFrozen(box, true)
    setElementData(box, "crp_ia_npc:lootBox", true, true)
    setElementData(box, "crp_ia_npc:lootLabel",
        roleOf(agent) == "trabajador" and "Cuerpo del trabajador" or "Cuerpo del civil", true)
    setElementData(box, "crp_ia_npc:id", agent.id, false)
    setElementData(box, "items", {
        {
            item = itemId,
            value = itemValue,
            name = itemName,
            quantity = 1,
        },
    }, true)

    agent.lootBox = box
    lootBoxToAgent[box] = agent
    return box
end

local function cancelNpcMdCall(agent)
    if not agent then
        return
    end
    local corpse = agent.deadNpc
    if isElement(corpse) then
        local avisos = getResourceFromName("crp_avisos")
        if avisos and getResourceState(avisos) == "running" and exports.crp_avisos and exports.crp_avisos.cancelMDCallsForClient then
            exports.crp_avisos:cancelMDCallsForClient(corpse)
        end
        removeElementData(corpse, "crp_ia_npc:needsMd")
        removeElementData(corpse, "crp_avisos:needsAssist")
        removeElementData(corpse, "crp_target:profile")
    end
    agent.mdCallId = nil
    agent.awaitingSura = false
end

local function reviveAgentContinue(agent, medicPlayer, isAuto)
    if not agent or agent.reviving then
        return
    end
    agent.reviving = true
    clearAllAgentTimers(agent)
    releaseLootReview(agent)
    destroyLootBox(agent)
    cancelNpcMdCall(agent)

    local corpse = agent.deadNpc
    local x, y, z = 0, 0, 0
    local int, dim = 0, 0
    local rot = 0
    if isElement(corpse) then
        x, y, z = getElementPosition(corpse)
        int = getElementInterior(corpse)
        dim = getElementDimension(corpse)
        local _, _, rz = getElementRotation(corpse)
        rot = rz or 0
        deadToAgent[corpse] = nil
        destroyElement(corpse)
    elseif agent.logical then
        x, y, z = agent.logical.x, agent.logical.y, agent.logical.z
        int = tonumber(cfgOf(agent, "interior", 0)) or 0
        dim = tonumber(cfgOf(agent, "dimension", 0)) or 0
    end
    agent.deadNpc = nil

    local skin = tonumber(cfgOf(agent, "skin", nil)) or getElementModel(agent.ped) or 37
    if isElement(agent.ped) then
        pedToAgent[agent.ped] = nil
        destroyElement(agent.ped)
        agent.ped = nil
    end

    local ped = createPed(skin, x, y, z, rot, true)
    if not isElement(ped) then
        agent.reviving = false
        outputDebugString("[crp_ia_npc] Falló revive createPed (" .. tostring(agent.id) .. ")", 1)
        return
    end

    setElementInterior(ped, int)
    setElementDimension(ped, dim)
    applyNpcVitality(ped, agent)
    setElementFrozen(ped, cfgOf(agent, "frozen", false) == true)
    local style = tonumber(cfgOf(agent, "walkingStyle", nil)) or 118
    if setPedWalkingStyle then
        setPedWalkingStyle(ped, style)
    end
    setElementData(ped, "crp_ia_npc", true, true)
    setElementData(ped, "crp_ia_npc:id", agent.id, true)
    setElementData(ped, "npcname", tostring(cfgOf(agent, "name", agent.id)), true)
    setElementData(ped, WALK_SPEED, cfgOf(agent, "walkSpeed", "walk") or "walk", true)
    setElementData(ped, "crp_ia_npc:arrive", tonumber(cfgOf(agent, "arriveDistance", 1.25)) or 1.25, true)

    agent.ped = ped
    agent.logical = { x = x, y = y, z = z }
    agent.keysLooted = false
    agent.keyGiven = false
    agent.medicalScheduled = false
    agent.awaitingSura = false
    agent.reviving = false
    pedToAgent[ped] = agent

    local pay = tonumber(medicalCfg().payAmount) or 5000000
    if isElement(medicPlayer) and getElementType(medicPlayer) == "player" and not isAuto then
        if exports.players and exports.players.giveMoney then
            exports.players:giveMoney(medicPlayer, pay)
        end
        notify(medicPlayer, "success", "SURA",
            "Reanimaste al " .. rolePhrase(agent) .. " y te pagó $" .. tostring(pay) .. ".")
        if exports.chat and exports.chat.me then
            exports.chat:me(medicPlayer, "reanima al " .. rolePhrase(agent) .. " y estabiliza sus signos vitales.")
        end
        local facId = tonumber(medicalCfg().factionId) or 2
        if exports.factions and exports.factions.giveFactionPresupuesto then
            exports.factions:giveFactionPresupuesto(facId, math.floor(pay * 0.1))
        end
    end

    for _, p in ipairs(getElementsByType("player")) do
        broadcastPeds(p)
    end

    triggerClientEvent(root, "crp_ia_npc:pedReady", resourceRoot, ped)
    resumeAfterReaction(agent, true)
end

local function sendNpcMdCall(agent)
    if not agent or not isElement(agent.deadNpc) then
        return
    end
    if medicalCfg().enabled == false then
        reviveAgentContinue(agent, nil, true)
        return
    end

    local corpse = agent.deadNpc
    setElementData(corpse, "crp_ia_npc:needsMd", true, true)
    setElementData(corpse, "crp_target:profile", medicalCfg().downedProfile or "crp_ia_npc_downed", true)

    local ok, callId = false, nil
    local avisos = getResourceFromName("crp_avisos")
    if avisos and getResourceState(avisos) == "running" and exports.crp_avisos and exports.crp_avisos.createNpcMDCall then
        ok, callId = exports.crp_avisos:createNpcMDCall(corpse, mdClientName(agent), mdCallMessage(agent))
    end
    agent.mdCallId = callId
    agent.awaitingSura = true

    if not ok then
        outputDebugString("[crp_ia_npc] No se pudo crear aviso MD; auto-revive en ventana SURA.", 2)
    end

    local responseMs = tonumber(medicalCfg().suraResponseMs) or 600000
    clearAgentTimer(agent, "suraWait")
    agent.timers = agent.timers or {}
    agent.timers.suraWait = setTimer(function()
        if agents[agent.id] ~= agent then
            return
        end
        if not agent.awaitingSura then
            return
        end
        reviveAgentContinue(agent, nil, true)
    end, responseMs, 1)
end

--- Tras requisa (o fin de ventana de loot): espera y luego aviso MD
local function onRobberyPhaseDone(agent)
    if not agent or agent.medicalScheduled then
        return
    end
    agent.medicalScheduled = true
    clearAgentTimer(agent, "lootWindow")
    releaseLootReview(agent)
    destroyLootBox(agent)

    if isElement(agent.deadNpc) then
        setElementData(agent.deadNpc, "crp_ia_npc:lootKeys", false, true)
        removeElementData(agent.deadNpc, "crp_ia_npc:beingLooted")
    end

    if medicalCfg().enabled == false then
        local id, cfg, corpse = agent.id, agent.cfg, agent.deadNpc
        setTimer(function()
            local a = agents[id]
            if a then
                releaseLootReview(a)
                destroyLootBox(a)
            end
            if isElement(corpse) then
                deadToAgent[corpse] = nil
                destroyElement(corpse)
            end
            if agents[id] and agents[id].deadNpc == corpse then
                agents[id].deadNpc = nil
            end
            if agents[id] and not isElement(agents[id].ped) then
                spawnAgent(cfg)
                for _, p in ipairs(getElementsByType("player")) do
                    broadcastPeds(p)
                end
            end
        end, 5000, 1)
        return
    end

    local waitMs = tonumber(medicalCfg().waitAfterRobberyMs) or 600000
    clearAgentTimer(agent, "waitMd")
    agent.timers = agent.timers or {}
    agent.timers.waitMd = setTimer(function()
        if agents[agent.id] ~= agent then
            return
        end
        sendNpcMdCall(agent)
    end, waitMs, 1)
end

local function destroyAgent(id)
    local agent = agents[id]
    if not agent then
        return
    end
    stopWalk(agent)
    clearAllAgentTimers(agent)
    cancelNpcMdCall(agent)
    releaseLootReview(agent)
    destroyLootBox(agent)
    if isElement(agent.ped) then
        pedToAgent[agent.ped] = nil
        destroyElement(agent.ped)
    end
    if isElement(agent.deadNpc) then
        deadToAgent[agent.deadNpc] = nil
        destroyElement(agent.deadNpc)
    end
    agents[id] = nil
end

local function destroyAll()
    for id in pairs(agents) do
        destroyAgent(id)
    end
    pedToAgent = {}
    deadToAgent = {}
    lootBoxToAgent = {}
end

function spawnAgent(npcCfg)
    local id = npcCfg.id or ("npc_" .. tostring(math.random(1000, 9999)))
    destroyAgent(id)

    local wps = npcCfg.waypoints or {}
    if #wps < 2 then
        outputDebugString("[crp_ia_npc] NPC " .. id .. " necesita >= 2 waypoints.", 1)
        return false
    end

    local start = wps[1]
    local skin = tonumber(npcCfg.skin) or tonumber(defaults().skin) or 37
    local ped = createPed(skin, start.x, start.y, start.z, 0, true)
    if not isElement(ped) then
        outputDebugString("[crp_ia_npc] Falló createPed (" .. id .. ")", 1)
        return false
    end

    setElementInterior(ped, tonumber(npcCfg.interior) or 0)
    setElementDimension(ped, tonumber(npcCfg.dimension) or 0)
    setElementFrozen(ped, npcCfg.frozen == true or defaults().frozen == true)
    setElementCollisionsEnabled(ped, true)

    local style = tonumber(npcCfg.walkingStyle) or tonumber(defaults().walkingStyle) or 118
    if setPedWalkingStyle then
        setPedWalkingStyle(ped, style)
    end

    local name = tostring(npcCfg.name or id)
    setElementData(ped, "crp_ia_npc", true, true)
    setElementData(ped, "crp_ia_npc:id", id, true)
    setElementData(ped, "name", name, true)
    setElementData(ped, "npcname", name, true)
    setElementData(ped, WALK_SPEED, npcCfg.walkSpeed or defaults().walkSpeed or "walk", true)
    setElementData(ped, "crp_ia_npc:arrive", tonumber(npcCfg.arriveDistance) or defaults().arriveDistance or 1.25, true)

    local agent = {
        id = id,
        cfg = npcCfg,
        waypoints = wps,
        ped = ped,
        state = "wait",
        path = {},
        pathIndex = 1,
        waitingUntil = 0,
        logical = { x = start.x, y = start.y, z = start.z },
        lastWalkTick = getTickCount(),
        reactionCooldownUntil = 0,
        lastCooldownNotify = {},
        collabTarget = nil,
        hostileTargets = {},
        hostileFocus = nil,
        combatAmmo = 0,
        combatEndAt = 0,
        lastShotAt = 0,
        lastRetargetAt = 0,
        pendingShotId = 0,
        deadNpc = nil,
        lootBox = nil,
        lootReviewer = nil,
        keysLooted = false,
        keyGiven = false,
        timers = {},
        medicalScheduled = false,
        awaitingSura = false,
        reviving = false,
        mdCallId = nil,
    }

    agents[id] = agent
    pedToAgent[ped] = agent
    applyNpcVitality(ped, agent)
    syncNpcState(agent, "patrol", nil)

    if cfgOf(agent, "waitOnSpawn", true) ~= false then
        beginWaitAtStart(agent, true)
    else
        beginOutbound(agent)
    end
    return true
end

local function spawnAll()
    destroyAll()
    local list = Config.NPCs or {}
    for i = 1, #list do
        spawnAgent(list[i])
    end
end

local function broadcastPeds(player)
    for _, agent in pairs(agents) do
        if isElement(agent.ped) then
            triggerClientEvent(player, "crp_ia_npc:pedReady", resourceRoot, agent.ped)
        end
    end
end

addEvent("crp_ia_npc:requestPed", true)
addEventHandler("crp_ia_npc:requestPed", root, function()
    local player = client
    if isElement(player) then
        broadcastPeds(player)
    end
end)

addEvent("crp_ia_npc:clientReady", true)
addEventHandler("crp_ia_npc:clientReady", root, function()
    local player = client
    if isElement(player) then
        broadcastPeds(player)
    end
end)

addEventHandler("crp_ia_npc:licenseOk", resourceRoot, function()
    resourceStopping = false
    math.randomseed(getTickCount() % 2147483647)
    spawnAll()
    setTimer(onMoveTick, 100, 0)
    outputDebugString("[crp_ia_npc] " .. tostring(#(Config.NPCs or {})) .. " NPC(s) listos.", 3)
end)

addEventHandler("onResourceStop", resourceRoot, function()
    resourceStopping = true
    destroyAll()
end)

addEventHandler("onPlayerQuit", root, function()
    for _, agent in pairs(agents) do
        if agent.collabTarget == source then
            agent.collabTarget = nil
        end
        agent.hostileTargets[source] = nil
        if agent.hostileFocus == source then
            agent.hostileFocus = pickHostileFocus(agent)
            syncNpcState(agent, agent.state == "hostile" and "hostile" or "patrol", agent.hostileFocus)
        end
        agent.lastCooldownNotify[source] = nil
        if agent.lootReviewer == source then
            releaseLootReview(agent, source)
        end
    end
end)

addEventHandler("onPedWasted", root, function(totalAmmo, killer)
    local agent = pedToAgent[source]
    if not agent then
        return
    end

    stopWalk(agent)
    triggerClientEvent(root, "crp_ia_npc:combatStop", resourceRoot, source)
    agent.state = "downed"
    agent.collabTarget = nil
    agent.hostileTargets = {}
    agent.hostileFocus = nil
    agent.combatAmmo = 0
    agent.reactionCooldownUntil = getTickCount() + (tonumber(reactionOf(agent).cooldownMs) or 1800000)
    agent.medicalScheduled = false
    agent.awaitingSura = false
    agent.reviving = false
    agent.timers = agent.timers or {}
    clearAllAgentTimers(agent)

    local lootCfg = (reactionOf(agent).loot) or {}
    local canLoot = lootCfg.enabled ~= false and not agent.keyGiven
    agent.keysLooted = not canLoot
    agent.deadNpc = source
    pedToAgent[source] = nil
    deadToAgent[source] = agent
    -- Mantener agent.ped = corpse mientras esté caído (para sameWorld/dist en revive)
    agent.ped = source

    if isElement(agent.deadNpc) then
        setElementData(agent.deadNpc, "crp_ia_npc", true, true)
        setElementData(agent.deadNpc, "crp_ia_npc:dead", true, true)
        setElementData(agent.deadNpc, "crp_ia_npc:id", agent.id, true)
        setElementData(agent.deadNpc, "crp_ia_npc:lootKeys", canLoot, true)
        setElementData(agent.deadNpc, "crp_ia_npc:role", roleOf(agent), true)
        local company = cfgOf(agent, "company", nil)
        if company then
            setElementData(agent.deadNpc, "crp_ia_npc:company", tostring(company), true)
        end
    end

    if canLoot then
        createLootBoxForAgent(agent)
        if isElement(killer) and getElementType(killer) == "player" then
            triggerClientEvent(killer, "crp_ia_npc:lootHint", resourceRoot, true)
        end
        local lootWindow = tonumber(lootCfg.lootWindowMs) or 120000
        clearAgentTimer(agent, "lootWindow")
        agent.timers.lootWindow = setTimer(function()
            if agents[agent.id] ~= agent or agent.medicalScheduled then
                return
            end
            onRobberyPhaseDone(agent)
        end, lootWindow, 1)
    else
        -- Ya entregó llave / sin loot: pasar a fase médica tras breve espera
        clearAgentTimer(agent, "lootWindow")
        agent.timers.lootWindow = setTimer(function()
            if agents[agent.id] ~= agent or agent.medicalScheduled then
                return
            end
            onRobberyPhaseDone(agent)
        end, 8000, 1)
    end
end)

addEvent("crp_ia_npc:lootKeys", true)
addEventHandler("crp_ia_npc:lootKeys", root, function(ped)
    local player = client
    if not isElement(player) then
        return
    end
    local agent = deadToAgent[ped]
    if not agent then
        return
    end
    local lootCfg = (reactionOf(agent).loot) or {}
    if lootCfg.enabled == false or agent.keysLooted or agent.keyGiven then
        return
    end
    if not isElement(ped) or ped ~= agent.deadNpc or not getElementData(ped, "crp_ia_npc:lootKeys") then
        return
    end
    if isPedDead(player) or getElementData(player, "muerto") or isPedInVehicle(player) then
        return
    end

    if isElement(agent.lootReviewer) and agent.lootReviewer ~= player then
        notify(player, "error", roleTitle(agent), "Alguien ya está revisando este cuerpo.")
        return
    end

    local px, py, pz = getElementPosition(player)
    local dx, dy, dz = getElementPosition(ped)
    local maxDist = tonumber(lootCfg.distance) or 2.2
    if getDistanceBetweenPoints3D(px, py, pz, dx, dy, dz) > maxDist + 0.6 then
        return
    end
    if getElementInterior(player) ~= getElementInterior(ped)
        or getElementDimension(player) ~= getElementDimension(ped) then
        return
    end

    if not isElement(agent.lootBox) then
        createLootBoxForAgent(agent)
    end
    if not isElement(agent.lootBox) then
        notify(player, "error", roleTitle(agent), "No hay nada que revisar.")
        return
    end

    local items = getElementData(agent.lootBox, "items") or {}
    if type(items) ~= "table" or #items == 0 then
        agent.keysLooted = true
        setElementData(ped, "crp_ia_npc:lootKeys", false, true)
        notify(player, "info", roleTitle(agent), "El cuerpo ya no tiene nada útil.")
        onRobberyPhaseDone(agent)
        return
    end

    agent.lootReviewer = player
    setElementData(ped, "crp_ia_npc:beingLooted", true, true)
    setElementRotation(player, 0, 0, facingRotation(px, py, dx, dy))
    setPedAnimation(player, "BOMBER", "BOM_Plant", tonumber(lootCfg.animMs) or 2000, false, false, false, false)
    toggleAllControls(player, false)
    toggleControl(player, "chatbox", true)
    triggerClientEvent(player, "crp_ia_npc:lootProgress", resourceRoot, true)

    local animMs = math.min(tonumber(lootCfg.animMs) or 2000, 2000)
    local lootBox = agent.lootBox
    setTimer(function()
        if not isElement(player) then
            releaseLootReview(agent)
            return
        end
        setPedAnimation(player)
        toggleAllControls(player, true)
        triggerClientEvent(player, "crp_ia_npc:lootProgress", resourceRoot, false)

        if agent.lootReviewer ~= player then
            return
        end
        if agent.keysLooted or not isElement(ped) or ped ~= agent.deadNpc then
            releaseLootReview(agent, player)
            return
        end
        if not isElement(lootBox) or lootBox ~= agent.lootBox then
            releaseLootReview(agent, player)
            return
        end
        if isPedDead(player) or getElementData(player, "muerto") then
            releaseLootReview(agent, player)
            return
        end

        local x2, y2, z2 = getElementPosition(player)
        local cx, cy, cz = getElementPosition(ped)
        if getDistanceBetweenPoints3D(x2, y2, z2, cx, cy, cz) > maxDist + 1.2 then
            releaseLootReview(agent, player)
            notify(player, "error", roleTitle(agent), "Te alejaste demasiado del cuerpo.")
            return
        end

        triggerClientEvent(player, "crp_ia_npc:openLootPanel", resourceRoot, lootBox)
        if exports.chat and exports.chat.me then
            exports.chat:me(player, "revisa el cuerpo del " .. rolePhrase(agent) .. ".")
        end
    end, animMs, 1)
end)

addEvent("crp_ia_npc:closeLootPanel", true)
addEventHandler("crp_ia_npc:closeLootPanel", root, function(lootBox)
    local player = client
    if not isElement(player) then
        return
    end
    local agent = lootBox and lootBoxToAgent[lootBox]
    if not agent then
        for _, a in pairs(agents) do
            if a.lootReviewer == player then
                agent = a
                break
            end
        end
    end
    if agent then
        releaseLootReview(agent, player)
    end
end)

local function markLootBoxEmptied(agent, player)
    if not agent or agent.keysLooted then
        return
    end
    agent.keysLooted = true
    agent.keyGiven = true
    if isElement(agent.deadNpc) then
        setElementData(agent.deadNpc, "crp_ia_npc:lootKeys", false, true)
    end
    if isElement(player) then
        notify(player, "success", roleTitle(agent), "Tomaste lo que había en el cuerpo.")
        triggerClientEvent(player, "crp_ia_npc:lootHint", resourceRoot, false)
    elseif isElement(agent.lootReviewer) then
        notify(agent.lootReviewer, "success", roleTitle(agent), "Tomaste lo que había en el cuerpo.")
        triggerClientEvent(agent.lootReviewer, "crp_ia_npc:lootHint", resourceRoot, false)
    end
    releaseLootReview(agent)
    onRobberyPhaseDone(agent)
end

addEventHandler("onElementDataChange", root, function(dataName)
    if dataName ~= "items" then
        return
    end
    local agent = lootBoxToAgent[source]
    if not agent then
        return
    end
    local remaining = getElementData(source, "items") or {}
    if type(remaining) == "table" and #remaining > 0 then
        return
    end
    markLootBoxEmptied(agent, agent.lootReviewer)
    if agent.lootBox == source then
        lootBoxToAgent[source] = nil
        agent.lootBox = nil
    end
end)

addEventHandler("onElementDestroy", root, function()
    local agent = lootBoxToAgent[source]
    if not agent then
        return
    end
    lootBoxToAgent[source] = nil
    if agent.lootBox == source then
        agent.lootBox = nil
    end
    releaseLootReview(agent)
end)

addEventHandler("onPlayerWasted", root, function()
    for _, agent in pairs(agents) do
        if agent.lootReviewer == source then
            releaseLootReview(agent, source)
        end
    end
end)

addEventHandler("crp_target:action", root, function(profileId, optionId, element)
    local player = client
    if not isElement(player) then
        return
    end
    local downedProfile = (medicalCfg().downedProfile) or "crp_ia_npc_downed"
    if tostring(profileId) ~= downedProfile or tostring(optionId) ~= "reanimar" then
        return
    end
    if not isElement(element) or getElementType(element) ~= "ped" then
        return
    end

    local facId = tonumber(medicalCfg().factionId) or 2
    if not (exports.factions and exports.factions.isPlayerInFaction and exports.factions:isPlayerInFaction(player, facId)) then
        notify(player, "error", "SURA", "Solo personal SURA puede reanimar.")
        return
    end

    local agent = deadToAgent[element]
    if not agent or not agent.awaitingSura or getElementData(element, "crp_ia_npc:needsMd") ~= true then
        notify(player, "error", "SURA", "Este cuerpo aún no solicitó asistencia médica.")
        return
    end

    local maxDist = tonumber(medicalCfg().reviveDistance) or 4.0
    local px, py, pz = getElementPosition(player)
    local dx, dy, dz = getElementPosition(element)
    if getDistanceBetweenPoints3D(px, py, pz, dx, dy, dz) > maxDist then
        notify(player, "error", "SURA", "Acércate más al herido.")
        return
    end
    if getElementInterior(player) ~= getElementInterior(element)
        or getElementDimension(player) ~= getElementDimension(element) then
        return
    end

    setPedAnimation(player, "medic", "cpr", 8000, true, false, false, false)
    setElementFrozen(player, true)
    notify(player, "info", "SURA", "Realizando RCP...")

    setTimer(function()
        if isElement(player) then
            setPedAnimation(player)
            setElementFrozen(player, false)
        end
        if agents[agent.id] ~= agent or not agent.awaitingSura then
            return
        end
        if not isElement(element) or element ~= agent.deadNpc then
            return
        end
        reviveAgentContinue(agent, player, false)
    end, 8000, 1)
end)
