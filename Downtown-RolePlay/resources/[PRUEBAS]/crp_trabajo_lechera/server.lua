local jobs, cows = {}, {}
local recruiter, buyer

local function notify(player, text, kind)
    if not isElement(player) then return end
    local res = getResourceFromName("crp_notify")
    if res and getResourceState(res) == "running" and exports.crp_notify then
        if kind == "error" and exports.crp_notify.AddError then
            exports.crp_notify:AddError(player, "Lechero", text)
        elseif kind == "success" and exports.crp_notify.AddSuccess then
            exports.crp_notify:AddSuccess(player, "Lechero", text)
        elseif exports.crp_notify.AddInfo then
            exports.crp_notify:AddInfo(player, "Lechero", text)
        end
        return
    end
    outputChatBox(text, player, 255, 255, 255)
end

local function progressStart(player, ms, label)
    local res = getResourceFromName("crp_progress")
    if res and getResourceState(res) == "running" and exports.crp_progress and exports.crp_progress.startProgressForPlayer then
        exports.crp_progress:startProgressForPlayer(player, ms, label, {})
    end
end

local function progressStop(player, cancelled)
    local res = getResourceFromName("crp_progress")
    if res and getResourceState(res) == "running" and exports.crp_progress and exports.crp_progress.stopProgressForPlayer then
        exports.crp_progress:stopProgressForPlayer(player, cancelled == true)
    end
end

local function near(player, element, radius)
    if not isElement(player) or not isElement(element) or isPedDead(player) then return false end
    if getElementInterior(player) ~= getElementInterior(element) or getElementDimension(player) ~= getElementDimension(element) then return false end
    local x, y, z = getElementPosition(player)
    return getDistanceBetweenPoints3D(x, y, z, getElementPosition(element)) <= (radius or CONFIG.interactRadius)
end

local function validClient()
    return client and source == client and getElementType(client) == "player"
end

local function quantity(player, itemId)
    itemId = tonumber(itemId)
    if not itemId or not exports.items or not exports.items.count then return 0 end
    return tonumber(exports.items:count(player, itemId)) or 0
end

local function bottleFor(player)
    if quantity(player, CONFIG.itemBottleEmpty) > 0 then return CONFIG.itemBottleEmpty end
    if quantity(player, CONFIG.itemBottleAlt) > 0 then return CONFIG.itemBottleAlt end
    end

local function takeOne(player, itemId)
    return exports.items and exports.items.take2 and exports.items:take2(player, itemId, 1, true) == true
end

local function releaseMilking(player, cancelled)
    local job = jobs[player]
    if not job then return end
    if isTimer(job.timer) then killTimer(job.timer) end
    job.timer = nil
    local cow = job.cow
    if cow and cows[cow] and cows[cow].owner == player then
        cows[cow].owner = nil
        if isElement(cow) then setElementData(cow, "milkjob_milking", false) end
    end
    job.cow = nil
    if isElement(player) then
        progressStop(player, cancelled ~= false)
        setElementData(player, "milkjob_collecting", false)
        if job.frozen ~= nil then
            setElementFrozen(player, job.frozen)
            job.frozen = nil
            setPedAnimation(player)
        end
        triggerClientEvent(player, "milkjob:milkDone", player)
    end
end

local function cancel(player)
    local job = jobs[player]
    if not job then return end
    if isElement(job.leash) then releaseCowLeash(job.leash, true) end
    releaseMilking(player, true)
    jobs[player] = nil
    if isElement(job.vehicle) then destroyElement(job.vehicle) end
    if isElement(player) then
        setElementData(player, "milkjob >> working", false)
        triggerClientEvent(player, "milkjob:cancelled", player)
    end
end

local function showCows(player)
    local list = {}
    for cow in pairs(cows) do
        if isElement(cow) then list[#list + 1] = cow end
    end
    triggerClientEvent(player, "milkjob:showAllCowBlips", player, list)
end

local function tagPed(ped, profile)
    if not isElement(ped) then return end
    setElementFrozen(ped, true)
    setElementData(ped, "crp_target:profile", profile, true)
end

local cowWanderTimer
local stallCow = {}
local COW_WALK_SPEED = 1.5559
local COW_ARRIVE = 1.35
local setCowDest
local separateCows

local function releaseCowLeash(cow, backToPasture)
    local state = cow and cows[cow]
    if not state then return end
    local leader = state.leader
    if state.stall and stallCow[state.stall] == cow then
        stallCow[state.stall] = nil
    end
    state.leader = nil
    state.stall = nil
    state.walking = false
    state.tx, state.ty = nil, nil
    if isElement(cow) then
        setElementFrozen(cow, false)
        removeElementData(cow, "milkjob:lead")
        removeElementData(cow, "milkjob:stall")
        setCowDest(cow, state, false)
    end
    if isElement(leader) then
        local job = jobs[leader]
        if job and job.leash == cow then job.leash = nil end
        removeElementData(leader, "milkjob:leading")
    end
    if backToPasture and state then
        state.pauseUntil = getTickCount() + 600
    end
end

local function parkCowAtStall(cow, state, index)
    local stall = CONFIG.milkStalls[index]
    if not stall or not isElement(cow) then return end
    stallCow[index] = cow
    state.stall = index
    state.walking = false
    state.tx, state.ty = nil, nil
    setElementFrozen(cow, true)
    setElementPosition(cow, stall.x, stall.y, stall.z)
    setElementRotation(cow, 0, 0, stall.rot)
    setElementData(cow, "milkjob:stall", index, true)
    setCowDest(cow, state, false)
    if isElement(state.leader) then
        notify(state.leader, "La vaca quedó en el puesto " .. index .. ". Ya puedes ordeñarla.", "success")
    end
end

local function followLeader(cow, state)
    local player = state.leader
    if not isElement(player) then
        releaseCowLeash(cow, true)
        return
    end
    local px, py, pz = getElementPosition(player)
    local _, _, rz = getElementRotation(player)
    local stalls = CONFIG.milkStalls or {}
    local radius = tonumber(CONFIG.milkStallRadius) or 2.2
    for i = 1, #stalls do
        local stall = stalls[i]
        local dx, dy = px - stall.x, py - stall.y
        if dx * dx + dy * dy <= radius * radius and (not stallCow[i] or stallCow[i] == cow) then
            parkCowAtStall(cow, state, i)
            return
        end
    end
    local rad = math.rad(rz)
    local bx = px + math.sin(rad) * 2.3
    local by = py - math.cos(rad) * 2.3
    if not state.tx or (state.tx - bx) ^ 2 + (state.ty - by) ^ 2 > 0.64 then
        state.tx, state.ty, state.z = bx, by, pz
        state.walking = true
        state.pauseUntil = nil
        setElementFrozen(cow, false)
        setCowDest(cow, state, true)
    end
end

function setCowDest(cow, state, moving)
    if not isElement(cow) then return end
    if moving and state.tx then
        setPedAnimation(cow)
        setElementData(cow, "milkjob:walk", { state.tx, state.ty, state.z }, true)
    else
        setElementData(cow, "milkjob:walk", false, true)
        if state.stall then
            setPedAnimation(cow)
        else
            setPedAnimation(cow, "PED", "IDLE_stance", -1, true, false, false, false)
        end
    end
end

local function buildGrazingRoute(minX, maxX, minY, maxY, z)
    local pts = {}
    local stops = math.random(3, 4)
    local spanX = maxX - minX
    local spanY = maxY - minY
    for n = 1, stops do
        local along = (n - 0.5) / stops + (math.random() - 0.5) * 0.16
        if along < 0.08 then along = 0.08 elseif along > 0.92 then along = 0.92 end
        local across = 0.16 + math.random() * 0.68
        pts[n] = {
            x = minX + spanX * across,
            y = minY + spanY * along,
            z = z,
        }
    end
    return pts
end

local function assignCowLeg(cow, state)
    local point = state.route[state.index]
    state.tx, state.ty, state.z = point.x, point.y, point.z
    state.walking = true
    setCowDest(cow, state, true)
end

local function pauseCow(cow, state, now, pauseMin, pauseMax)
    state.walking = false
    state.tx, state.ty = nil, nil
    local n = #state.route
    local nxt = state.index + state.dir
    if nxt < 1 or nxt > n then
        state.dir = -state.dir
        nxt = state.index + state.dir
    end
    if nxt < 1 then nxt = 1 elseif nxt > n then nxt = n end
    state.index = nxt
    state.pauseUntil = now + math.random(pauseMin, pauseMax)
    setCowDest(cow, state, false)
end

local function tickCows()
    local tickMs = math.max(120, tonumber(CONFIG.cowPatrolTickMs) or 200)
    local pauseMin = math.floor(tonumber(CONFIG.cowWanderPauseMinMs) or 2200)
    local pauseMax = math.floor(tonumber(CONFIG.cowWanderPauseMaxMs) or 6000)
    if pauseMax < pauseMin then pauseMax = pauseMin end
    local now = getTickCount()
    local dt = tickMs / 1000
    for cow, state in pairs(cows) do
        if not isElement(cow) then
            cows[cow] = nil
        elseif state.owner or state.stall then
            if state.walking then
                state.walking = false
                setCowDest(cow, state, false)
            end
        elseif state.leader then
            followLeader(cow, state)
        elseif state.pauseUntil and now < state.pauseUntil then
            if state.walking then
                state.walking = false
                setCowDest(cow, state, false)
            end
        else
            if not state.tx then
                assignCowLeg(cow, state)
            elseif not state.walking then
                state.walking = true
                setCowDest(cow, state, true)
            end
            local x, y = getElementPosition(cow)
            local dx, dy = state.tx - x, state.ty - y
            local dist = math.sqrt(dx * dx + dy * dy)
            if dist <= COW_ARRIVE then
                pauseCow(cow, state, now, pauseMin, pauseMax)
            elseif not getElementSyncer(cow) then
                local move = math.min(COW_WALK_SPEED * dt, dist)
                local nx = x + dx / dist * move
                local ny = y + dy / dist * move
                setElementPosition(cow, nx, ny, state.z)
                setElementRotation(cow, 0, 0, (-math.deg(math.atan2(dx, dy))) % 360)
            end
        end
    end
    separateCows()
end

function separateCows()
    local p = CONFIG.cowPasture
    local minGap = 3.0
    local list = {}
    for cow, state in pairs(cows) do
        if isElement(cow) and not state.stall and not state.owner then
            list[#list + 1] = { cow = cow, state = state }
        end
    end
    for i = 1, #list do
        local a = list[i]
        local ax, ay, az = getElementPosition(a.cow)
        local pushX, pushY = 0, 0
        for j = 1, #list do
            if i ~= j then
                local bx, by = getElementPosition(list[j].cow)
                local dx, dy = ax - bx, ay - by
                local distSq = dx * dx + dy * dy
                if distSq < minGap * minGap and distSq > 0.0001 then
                    local dist = math.sqrt(distSq)
                    local force = (minGap - dist) / minGap
                    pushX = pushX + (dx / dist) * force
                    pushY = pushY + (dy / dist) * force
                end
            end
        end
        if pushX ~= 0 or pushY ~= 0 then
            local steerX = math.max(p.minX + 0.8, math.min(p.maxX - 0.8, (a.state.tx or ax) + pushX * 4))
            local steerY = math.max(p.minY + 0.8, math.min(p.maxY - 0.8, (a.state.ty or ay) + pushY * 4))
            a.state.tx, a.state.ty = steerX, steerY
            a.state.walking = true
            a.state.pauseUntil = nil
            setCowDest(a.cow, a.state, true)
            if pushX * pushX + pushY * pushY > 0.35 then
                local nx = math.max(p.minX + 0.8, math.min(p.maxX - 0.8, ax + pushX * 0.55))
                local ny = math.max(p.minY + 0.8, math.min(p.maxY - 0.8, ay + pushY * 0.55))
                setElementPosition(a.cow, nx, ny, az)
            end
        end
    end
end

local function startCowWander()
    if isTimer(cowWanderTimer) then killTimer(cowWanderTimer) end
    local tickMs = math.max(120, tonumber(CONFIG.cowPatrolTickMs) or 200)
    cowWanderTimer = setTimer(tickCows, math.max(tickMs, 250), 0)
end

addEventHandler("onResourceStart", resourceRoot, function()
    local r, b = CONFIG.recruiterPos, CONFIG.buyerPos
    recruiter = createPed(CONFIG.recruiterSkin, r.x, r.y, r.z, r.rot)
    buyer = createPed(CONFIG.buyerSkin, b.x, b.y, b.z, b.rot)
    tagPed(recruiter, "lechero_encargado")
    tagPed(buyer, "lechero_comprador")
    setElementData(recruiter, "milkjob_recruiter", true)
    setElementData(buyer, "milkjob_buyer", true)

    local p = CONFIG.cowPasture
    local count = math.max(1, math.min(40, tonumber(CONFIG.cowCount) or 15))
    local spanX = p.maxX - p.minX
    local spanY = p.maxY - p.minY
    local insetX = math.min(tonumber(CONFIG.cowPatrolInnerMargin) or 1.2, spanX * 0.2)
    local insetY = math.min(tonumber(CONFIG.cowPatrolInnerMargin) or 1.2, spanY * 0.08)
    local minX, maxX = p.minX + insetX, p.maxX - insetX
    local minY, maxY = p.minY + insetY, p.maxY - insetY
    local usableX = math.max(0.2, maxX - minX)
    local usableY = math.max(0.2, maxY - minY)
    for i = 1, count do
        local x = minX + usableX * ((i - 0.5) / count)
        local y = minY + usableY * (((i - 1) % 5) / 5)
        local route = buildGrazingRoute(minX, maxX, minY, maxY, p.z)
        local cow = createPed(CONFIG.animalSkins[math.random(#CONFIG.animalSkins)], x, y, p.z, math.random(0, 359))
        if cow then
            setElementFrozen(cow, false)
            setElementCollisionsEnabled(cow, true)
            setElementData(cow, "milkjob_cow", true)
            setElementData(cow, "crp_target:profile", "lechero_vaca", true)
            setElementData(cow, "milkjob:walk", false, true)
            cows[cow] = {
                uses = 0,
                untilTick = 0,
                route = route,
                index = math.random(1, #route),
                dir = (i % 2 == 0) and -1 or 1,
                z = p.z,
                pauseUntil = getTickCount() + math.random(400, 3200),
            }
        end
    end
    startCowWander()
end)

addEvent("milkjob >> startJob", true)
addEventHandler("milkjob >> startJob", root, function()
    if not validClient() then return end
    local player = client
    if jobs[player] then return notify(player, "Ya estás trabajando como lechero.", "info") end
    if not near(player, recruiter) or getPedOccupiedVehicle(player) then
        return notify(player, "Habla a pie con el encargado de la granja.", "error")
    end
    if not exports.players or not exports.players:isLoggedIn(player) then
        return notify(player, "Entra con un personaje para trabajar.", "error")
    end
    if not bottleFor(player) then
        return notify(player, "Necesitas un balde o una botella vacía. Cómpralo al encargado.", "error")
    end
    jobs[player] = {}
    setElementData(player, "milkjob >> working", true)
    showCows(player)
    notify(player, "Trabajo iniciado. El GPS marca el pasto. Ordeña con el target.", "success")
end)

addEvent("milkjob >> buyBottle", true)
addEventHandler("milkjob >> buyBottle", root, function()
    if not validClient() then return end
    local player = client
    if not near(player, recruiter) or getPedOccupiedVehicle(player) then
        return notify(player, "Acércate a pie al encargado para comprar el balde.", "error")
    end
    local price = math.floor(tonumber(CONFIG.emptyBottlePrice) or 0)
    if price <= 0 then return end
    if not exports.players or not exports.players:takeMoney(player, price) then
        return notify(player, "No tienes $" .. price .. " para el balde vacío.", "error")
    end
    if not exports.items or not exports.items:give(player, CONFIG.itemBottleEmpty, 1) then
        exports.players:giveMoney(player, price)
        return notify(player, "No hay espacio en el inventario. Te devolvieron el dinero.", "error")
    end
    notify(player, "Compraste un balde vacío por $" .. price .. ".", "success")
end)

addEvent("milkjob >> leashCow", true)
addEventHandler("milkjob >> leashCow", root, function(cow)
    if not validClient() then return end
    local player = client
    local job = jobs[player]
    local state = cows[cow]
    if not job or not state or not near(player, cow, 4) or getPedOccupiedVehicle(player) then return end
    if job.leash then return notify(player, "Ya llevas una vaca enlazada.", "info") end
    if state.leader and state.leader ~= player then return notify(player, "Esa vaca ya está enlazada.", "error") end
    if state.owner then return end
    state.leader = player
    state.stall = nil
    state.pauseUntil = nil
    job.leash = cow
    setElementFrozen(cow, false)
    setElementData(cow, "milkjob:lead", player, true)
    setElementData(player, "milkjob:leading", true)
    notify(player, "Vaca enlazada. Llévala a un puesto libre.", "success")
end)

addEvent("milkjob >> unleashCow", true)
addEventHandler("milkjob >> unleashCow", root, function(cow)
    if not validClient() then return end
    local player = client
    local job = jobs[player]
    if not job then return end
    local target = cows[cow] and cow or job.leash
    local state = target and cows[target]
    if not state or state.leader ~= player then
        return notify(player, "No llevas esa vaca.", "info")
    end
    releaseCowLeash(target, true)
    notify(player, "Soltaste la vaca.", "info")
end)

addEvent("milkjob >> milkCow", true)
addEventHandler("milkjob >> milkCow", root, function(first, second)
    if not validClient() then return end
    local player = client
    local job = jobs[player]
    local cow = cows[second] and second or first
    local state = cows[cow]
    if not job or job.cow or not state or not near(player, cow) or getPedOccupiedVehicle(player) then return end
    if not state.stall or state.leader ~= player then
        return notify(player, "Enlaza la vaca y llévala a un puesto libre para ordeñarla.", "info")
    end
    if state.owner then return notify(player, "Otra persona está ordeñando esta vaca.", "error") end
    if getTickCount() < state.untilTick then return notify(player, "Esta vaca está descansando. Prueba otra.", "info") end
    local empty = bottleFor(player)
    if not empty then return notify(player, CONFIG.notifyNeedBottle.msg, "error") end
    state.owner = player
    job.cow = cow
    job.frozen = isElementFrozen(player)
    setElementFrozen(player, true)
    setElementData(player, "milkjob_collecting", true)
    setElementData(cow, "milkjob_milking", true)
    setPedAnimation(player, "COP_AMBIENT", "Copbrowse_loop", -1, true, false, false, false)
    triggerClientEvent(player, "milkjob:startMilking", player, cow)
    progressStart(player, CONFIG.milkDuration, "Ordeñando...")
    local elapsed = 0
    job.timer = setTimer(function()
        if jobs[player] ~= job or job.cow ~= cow then return end
        if not near(player, cow) or getPedOccupiedVehicle(player) or getElementData(player, "milkjob >> working") ~= true then
            releaseMilking(player, true)
            return
        end
        elapsed = elapsed + 500
        if elapsed < CONFIG.milkDuration then return end
        if quantity(player, empty) < 1 or not takeOne(player, empty) then
            releaseMilking(player, true)
            return notify(player, "Ya no tienes el balde vacío.", "error")
        end
        local before = quantity(player, CONFIG.itemBottleMilk)
        local gave = exports.items:give(player, CONFIG.itemBottleMilk, 1)
        if not gave or quantity(player, CONFIG.itemBottleMilk) ~= before + 1 then
            exports.items:give(player, empty, 1)
            releaseMilking(player, true)
            return notify(player, "No se pudo guardar la leche. Revisa el espacio del inventario.", "error")
        end
        state.uses = state.uses + 1
        if state.uses >= (CONFIG.milkMaxPerRound or 3) then
            state.uses = 0
            state.untilTick = getTickCount() + (CONFIG.milkCowCooldownMs or 60000)
            setElementData(cow, "milkjob_cooldown", true)
            setTimer(function()
                if isElement(cow) then setElementData(cow, "milkjob_cooldown", false) end
            end, CONFIG.milkCowCooldownMs or 60000, 1)
        end
        releaseMilking(player, false)
        if state.uses == 0 then
            releaseCowLeash(cow, true)
        end
        triggerClientEvent(player, "milkjob:markBuyer", player)
        notify(player, "Obtuviste un balde de leche. El GPS marca al comprador.", "success")
    end, 500, 0)
end)

addEvent("milkjob >> cancelJob", true)
addEventHandler("milkjob >> cancelJob", root, function()
    if not validClient() then return end
    if not jobs[client] then return notify(client, "No estás en el turno de lechero.", "info") end
    cancel(client)
    notify(client, CONFIG.notifyCancel.msg, "error")
end)

addEvent("milkjob >> sellMilk", true)
addEventHandler("milkjob >> sellMilk", root, function()
    if not validClient() then return end
    local player = client
    if not near(player, buyer) or getPedOccupiedVehicle(player) then
        return notify(player, "Acércate a pie al comprador de leche.", "error")
    end
    if jobs[player] and jobs[player].cow then return end
    local qty = quantity(player, CONFIG.itemBottleMilk)
    if qty < 1 then return notify(player, CONFIG.notifyNoMilk.msg, "error") end
    local price = math.floor(tonumber(CONFIG.milkPrice) or 0)
    if price <= 0 then return end
    local removed = 0
    for _ = 1, qty do
        if not takeOne(player, CONFIG.itemBottleMilk) then break end
        removed = removed + 1
    end
    if removed < 1 then return notify(player, "No se pudo retirar la leche del inventario.", "error") end
    local pay = removed * price
    if not exports.players or not exports.players:giveMoney(player, pay) then
        for _ = 1, removed do
            exports.items:give(player, CONFIG.itemBottleMilk, 1)
        end
        return notify(player, "No se pudo completar el pago.", "error")
    end
    notify(player, "Vendiste " .. removed .. " baldes por $" .. pay .. ".", "success")
end)

addEvent("milkjob:requestState", true)
addEventHandler("milkjob:requestState", root, function()
    if validClient() and jobs[client] then showCows(client) end
end)

addEventHandler("onPlayerQuit", root, function() cancel(source) end)
addEventHandler("onPlayerLogout", root, function() cancel(source) end)
addEventHandler("onPlayerWasted", root, function() cancel(source) end)
addEventHandler("onResourceStop", resourceRoot, function()
    if isTimer(cowWanderTimer) then killTimer(cowWanderTimer) end
    local list = {}
    for player in pairs(jobs) do list[#list + 1] = player end
    for _, player in ipairs(list) do cancel(player) end
end)
