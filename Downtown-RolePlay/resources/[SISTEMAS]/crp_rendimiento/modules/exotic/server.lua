local CFG = ExoticConfig
local jobs = {}
local missionPed, vanPed
local dealerPeds = {} -- [routeIndex][dealerIndex] = ped

local function notify(player, kind, title, msg)
    local res = getResourceFromName("crp_notify")
    if res and getResourceState(res) == "running" then
        if kind == "ok" and exports.crp_notify.AddSuccess then
            exports.crp_notify:AddSuccess(player, title, msg)
        elseif kind == "warn" and exports.crp_notify.AddWarning then
            exports.crp_notify:AddWarning(player, title, msg)
        elseif exports.crp_notify.AddInfo then
            exports.crp_notify:AddInfo(player, title, msg)
        else
            outputChatBox("[" .. title .. "] " .. msg, player, 200, 255, 140)
        end
        return
    end
    outputChatBox("[" .. title .. "] " .. msg, player, 200, 255, 140)
end

local function loggedIn(player)
    local res = getResourceFromName("players")
    if res and getResourceState(res) == "running" and exports.players and exports.players.isLoggedIn then
        return exports.players:isLoggedIn(player) and true or false
    end
    return true
end

local function dist(a, b)
    if not isElement(a) then
        return 99999
    end
    local x1, y1, z1 = getElementPosition(a)
    return getDistanceBetweenPoints3D(x1, y1, z1, b.x, b.y, b.z)
end

local function distTo(el, x, y, z)
    if not isElement(el) then
        return 99999
    end
    local px, py, pz = getElementPosition(el)
    return getDistanceBetweenPoints3D(px, py, pz, x, y, z)
end

local function enabledRoutes()
    local list = {}
    local maxN = tonumber(CFG.activeRoutes) or 1
    local n = 0
    for i, route in ipairs(CFG.routes or {}) do
        if route.enabled and route.dealers and #route.dealers > 0 then
            n = n + 1
            if n <= maxN then
                list[#list + 1] = { index = i, route = route }
            end
        end
    end
    return list
end

local function shuffle(t)
    for i = #t, 2, -1 do
        local j = math.random(i)
        t[i], t[j] = t[j], t[i]
    end
    return t
end

local function pickDealers(route)
    local pool = {}
    for i = 1, #(route.dealers or {}) do
        pool[#pool + 1] = i
    end
    shuffle(pool)
    local need = math.min(tonumber(CFG.dealersPerRun) or 4, #pool)
    local out = {}
    for i = 1, need do
        out[i] = pool[i]
    end
    return out
end

local function range()
    return tonumber(CFG.interactRange) or 12
end

local function sync(player)
    local job = jobs[player]
    if not job then
        triggerClientEvent(player, "exotic:sync", player, false)
        return
    end
    local dealer
    if job.order and job.stepIndex then
        local di = job.order[job.stepIndex]
        dealer = job.route.dealers[di]
    end
    triggerClientEvent(player, "exotic:sync", player, {
        state = job.state,
        done = job.done,
        total = job.total,
        holding = job.holding and true or false,
        hitReady = job.hitReady and true or false,
        gps = job.gps,
        dealerName = dealer and dealer.name or nil,
    })
end

local function setGps(job, x, y, z, label)
    job.gps = { x = x, y = y, z = z, label = label }
end

local function destroyPaca(job)
    if job.paca and isElement(job.paca) then
        local att = getResourceFromName("pAttach")
        if att and getResourceState(att) == "running" then
            pcall(function()
                exports.pAttach:detach(job.paca)
            end)
        end
        destroyElement(job.paca)
    end
    job.paca = nil
end

local function attachPaca(job, ped)
    destroyPaca(job)
    if not isElement(ped) then
        return
    end
    local x, y, z = getElementPosition(ped)
    job.paca = createObject(CFG.pacaModel or 1575, x, y, z)
    if not isElement(job.paca) then
        return
    end
    setElementCollisionsEnabled(job.paca, false)
    setElementInterior(job.paca, getElementInterior(ped))
    setElementDimension(job.paca, getElementDimension(ped))
    local att = getResourceFromName("pAttach")
    if att and getResourceState(att) == "running" then
        pcall(function()
            exports.pAttach:attach(job.paca, ped, "right-hand", 0.04, 0.08, 0.02, 0, 90, 0)
        end)
    else
        attachElements(job.paca, ped, 0.15, 0.25, 0.05)
    end
end

local function clearHitCol(job)
    if job.hitCol and isElement(job.hitCol) then
        destroyElement(job.hitCol)
    end
    job.hitCol = nil
end

local function destroyVan(job)
    if job.van and isElement(job.van) then
        destroyElement(job.van)
    end
    job.van = nil
end

local function stopJob(player, silent)
    local job = jobs[player]
    if not job then
        return
    end
    clearHitCol(job)
    destroyPaca(job)
    destroyVan(job)
    if job.npc and isElement(job.npc) then
        setPedAnimation(job.npc, false)
    end
    jobs[player] = nil
    if isElement(player) then
        setPedAnimation(player, false)
        sync(player)
        if not silent then
            notify(player, "warn", "Exotic", "La corrida se canceló.")
        end
    end
end

local function currentDealer(job)
    local di = job.order[job.stepIndex]
    return job.route.dealers[di], di
end

local function gotoDealerHit(player)
    local job = jobs[player]
    local dealer = currentDealer(job)
    if not dealer then
        return
    end
    job.state = "hit"
    job.hitReady = false
    job.holding = false
    job.npc = dealerPeds[job.routeIndex] and dealerPeds[job.routeIndex][job.order[job.stepIndex]]
    clearHitCol(job)
    job.hitCol = createColSphere(dealer.hit.x, dealer.hit.y, dealer.hit.z, range())
    addEventHandler("onColShapeHit", job.hitCol, function(el)
        local j = jobs[player]
        if not j or source ~= j.hitCol then
            return
        end
        if getElementType(el) ~= "vehicle" or el ~= j.van then
            return
        end
        local driver = getVehicleOccupant(el, 0)
        if driver ~= player then
            return
        end
        j.hitReady = true
        j.state = "npc"
        setGps(j, dealer.npc.x, dealer.npc.y, dealer.npc.z, "Dealer · " .. (dealer.name or ""))
        notify(player, "ok", "Exotic", "Baja y habla con el dealer. Recibe la paca.")
        if j.npc and isElement(j.npc) then
            setPedAnimation(j.npc, "DEALER", "DEALER_IDLE", -1, true, false, false, false)
            attachPaca(j, j.npc)
        end
        sync(player)
    end)
    setGps(job, dealer.hit.x, dealer.hit.y, dealer.hit.z, "Parada · " .. (dealer.name or ""))
    notify(player, "info", "Exotic", "Lleva el furgón a " .. (dealer.name or "la parada") .. " y chócalo con el punto.")
    sync(player)
end

local function finishRun(player)
    local job = jobs[player]
    if not job then
        return
    end
    job.state = "return"
    job.holding = false
    clearHitCol(job)
    setGps(job, CFG.vanNpc.x, CFG.vanNpc.y, CFG.vanNpc.z, "Devolver furgón")
    notify(player, "ok", "Exotic", "Merca completa. Devuelve el furgón para la recompensa.")
    sync(player)
end

local function giveRewards(player)
    local itemsRes = getResourceFromName("items")
    if not itemsRes or getResourceState(itemsRes) ~= "running" then
        notify(player, "warn", "Exotic", "No se pudo entregar la droga (items apagado).")
        return false
    end
    for _, rec in ipairs(CFG.rewards or {}) do
        local id = tonumber(rec.item)
        local amount = tonumber(rec.amount) or 1
        if id then
            for _ = 1, amount do
                exports.items:give(player, id, 1, rec.name)
            end
        end
    end
    return true
end

local function faceEachOther(a, b)
    if not isElement(a) or not isElement(b) then
        return
    end
    local x1, y1 = getElementPosition(a)
    local x2, y2 = getElementPosition(b)
    local function rot(ax, ay, bx, by)
        local t = -math.deg(math.atan2(bx - ax, by - ay))
        if t < 0 then
            t = t + 360
        end
        return t
    end
    setElementRotation(a, 0, 0, rot(x1, y1, x2, y2), "default", true)
    setElementRotation(b, 0, 0, rot(x2, y2, x1, y1), "default", true)
end

addEvent("exotic:accept", true)
addEventHandler("exotic:accept", root, function()
    local player = client
    if not isElement(player) or not loggedIn(player) then
        return
    end
    if jobs[player] then
        notify(player, "warn", "Exotic", "Ya tienes una corrida activa.")
        return
    end
    if dist(player, CFG.missionNpc) > range() then
        notify(player, "warn", "Exotic", "Acércate al contacto.")
        return
    end
    local routes = enabledRoutes()
    if #routes == 0 then
        notify(player, "warn", "Exotic", "No hay rutas activas en settings.")
        return
    end
    local pick = routes[math.random(1, #routes)]
    local order = pickDealers(pick.route)
    if #order < 1 then
        notify(player, "warn", "Exotic", "Esta ruta no tiene dealers.")
        return
    end
    jobs[player] = {
        state = "van",
        route = pick.route,
        routeIndex = pick.index,
        order = order,
        stepIndex = 1,
        done = 0,
        total = #order,
        hitReady = false,
        holding = false,
    }
    setGps(jobs[player], CFG.vanNpc.x, CFG.vanNpc.y, CFG.vanNpc.z, "Pedir furgón")
    notify(player, "ok", "Exotic", "Aceptada. Ve por el furgón. " .. #order .. " dealers al azar.")
    sync(player)
end)

addEvent("exotic:cancel", true)
addEventHandler("exotic:cancel", root, function()
    local player = client
    if jobs[player] then
        stopJob(player, false)
    end
end)

local function besideNpc(npc, side, forward)
    local rot = tonumber(npc.rot) or 0
    local rad = math.rad(rot)
    local fx, fy = -math.sin(rad), math.cos(rad)
    local rx, ry = math.cos(rad), math.sin(rad)
    return
        npc.x + rx * side + fx * forward,
        npc.y + ry * side + fy * forward,
        (npc.z or 13.5) + 0.85,
        rot + 90
end

local function spawnJobVan()
    local npc = CFG.vanNpc
    local model = CFG.vehicleModel or 459
    local spawn = CFG.vanSpawn or {}
    local tries = {}
    local sx, sy, sz, sr = besideNpc(npc, spawn.besideSide or 5.8, spawn.besideForward or 3.4)
    tries[#tries + 1] = { sx, sy, sz, sr }
    if spawn.x then
        tries[#tries + 1] = { spawn.x, spawn.y, spawn.z + 0.6, spawn.rot or sr }
    end
    local extras = { { 6.6, 1.2 }, { -5.8, 3.4 }, { 0, 7.2 }, { 7.4, 4.0 }, { -7.0, 1.0 } }
    for i = 1, #extras do
        local x, y, z, r = besideNpc(npc, extras[i][1], extras[i][2])
        tries[#tries + 1] = { x, y, z, r }
    end
    for i = 1, #tries do
        local t = tries[i]
        local veh = createVehicle(model, t[1], t[2], t[3], 0, 0, t[4] or 0)
        if isElement(veh) then
            setElementInterior(veh, 0)
            setElementDimension(veh, 0)
            setElementPosition(veh, t[1], t[2], t[3])
            setElementRotation(veh, 0, 0, t[4] or 0)
            return veh
        end
    end
    return nil
end

addEvent("exotic:spawnVan", true)
addEventHandler("exotic:spawnVan", root, function()
    local player = client
    local job = jobs[player]
    if not job or job.state ~= "van" then
        return
    end
    if dist(player, CFG.vanNpc) > range() then
        notify(player, "warn", "Exotic", "Acércate al que presta el furgón.")
        return
    end
    if job.van and isElement(job.van) then
        notify(player, "warn", "Exotic", "Ya te prestaron el furgón.")
        return
    end
    local s = CFG.vanSpawn
    job.van = spawnJobVan()
    if not isElement(job.van) then
        notify(player, "warn", "Exotic", "No se pudo sacar el furgón.")
        return
    end
    setElementData(job.van, "exotic:owner", player)
    setVehiclePlateText(job.van, "MARI")
    setVehicleColor(job.van, 210, 200, 40, 210, 200, 40)
    addEventHandler("onVehicleStartEnter", job.van, function(who)
        if who ~= player then
            cancelEvent()
        end
    end)
    addEventHandler("onVehicleExplode", job.van, function()
        if jobs[player] then
            notify(player, "warn", "Exotic", "El furgón se destruyó. Corrida perdida.")
            stopJob(player, true)
        end
    end)
    gotoDealerHit(player)
end)

addEvent("exotic:talkDealer", true)
addEventHandler("exotic:talkDealer", root, function()
    local player = client
    local job = jobs[player]
    if not job or job.state ~= "npc" or not job.hitReady then
        notify(player, "warn", "Exotic", "Primero choca el furgón en el punto de parada.")
        return
    end
    local dealer = currentDealer(job)
    if not dealer then
        return
    end
    if dist(player, dealer.npc) > range() then
        notify(player, "warn", "Exotic", "Acércate al dealer.")
        return
    end
    if job.holding then
        notify(player, "info", "Exotic", "Ya tienes la paca. Súbela al furgón.")
        return
    end
    local npc = job.npc
    faceEachOther(player, npc)
    if isElement(npc) then
        setPedAnimation(npc, "DEALER", "DEALER_DEAL", 4000, false, false, false, false)
        setTimer(function()
            if isElement(npc) then
                setPedAnimation(npc, "GANGS", "hndshkaa", 3000, false, false, false, false)
            end
        end, 900, 1)
    end
    setPedAnimation(player, "GANGS", "hndshkaa", 3000, false, false, false, false)
    setTimer(function()
        if not isElement(player) or jobs[player] ~= job then
            return
        end
        job.holding = true
        job.state = "load"
        if isElement(npc) then
            attachPaca(job, player)
        end
        setPedAnimation(player, "CARRY", "crry_prtial", -1, true, true, false, true)
        if job.van and isElement(job.van) then
            local vx, vy, vz = getElementPosition(job.van)
            setGps(job, vx, vy, vz, "Subir paca al furgón")
        end
        notify(player, "ok", "Exotic", "Te pasaron la paca. Súbela al furgón (click o E).")
        sync(player)
    end, 2800, 1)
end)

addEvent("exotic:loadVan", true)
addEventHandler("exotic:loadVan", root, function()
    local player = client
    local job = jobs[player]
    if not job or not job.holding or not isElement(job.van) then
        return
    end
    if distTo(player, getElementPosition(job.van)) > range() then
        notify(player, "warn", "Exotic", "Acércate al furgón para subir la paca.")
        return
    end
    destroyPaca(job)
    setPedAnimation(player, false)
    job.holding = false
    job.done = job.done + 1
    job.hitReady = false
    clearHitCol(job)
    notify(player, "ok", "Exotic", "Paca en el furgón. " .. job.done .. "/" .. job.total)
    if job.done >= job.total then
        finishRun(player)
        return
    end
    job.stepIndex = job.stepIndex + 1
    gotoDealerHit(player)
end)

addEvent("exotic:returnVan", true)
addEventHandler("exotic:returnVan", root, function()
    local player = client
    local job = jobs[player]
    if not job or job.state ~= "return" then
        return
    end
    if dist(player, CFG.vanNpc) > range() then
        notify(player, "warn", "Exotic", "Vuelve con quien te prestó el furgón.")
        return
    end
    if not isElement(job.van) or distTo(job.van, CFG.vanNpc.x, CFG.vanNpc.y, CFG.vanNpc.z) > (range() + 8) then
        notify(player, "warn", "Exotic", "Trae el furgón hasta acá.")
        return
    end
    giveRewards(player)
    local lines = {}
    for _, rec in ipairs(CFG.rewards or {}) do
        lines[#lines + 1] = "x" .. tostring(rec.amount) .. " " .. (rec.name or ("item " .. tostring(rec.item)))
    end
    notify(player, "ok", "Exotic", "Corrida lista. Recompensa: " .. table.concat(lines, ", "))
    stopJob(player, true)
end)

addEvent("exotic:clickPed", true)
addEventHandler("exotic:clickPed", root, function(kind, routeId, dealerId)
    local player = client
    kind = tostring(kind or "")
    if kind == "mission" then
        triggerClientEvent(player, "exotic:panel", player, "mission", jobs[player] ~= nil)
        return
    end
    if kind == "van" then
        local job = jobs[player]
        if not job then
            notify(player, "info", "Exotic", "Primero acepta la corrida con Exotic.")
            return
        end
        if job.state == "van" then
            triggerClientEvent(player, "exotic:panel", player, "van")
        elseif job.state == "return" then
            triggerClientEvent(player, "exotic:panel", player, "return")
        else
            notify(player, "info", "Exotic", "Sigue el GPS. Cuando termines, vuelve con el furgón.")
        end
        return
    end
    if kind == "dealer" then
        local job = jobs[player]
        if not job then
            return
        end
        local di = job.order[job.stepIndex]
        if tonumber(routeId) ~= job.routeIndex or tonumber(dealerId) ~= di then
            notify(player, "warn", "Exotic", "Este no es el dealer del GPS.")
            return
        end
        triggerClientEvent(player, "exotic:panel", player, "dealer", job.hitReady and job.state == "npc")
    end
end)

local function makePed(skin, pos, kind, extra)
    local ped = createPed(skin or 29, pos.x, pos.y, pos.z, pos.rot or 0)
    if not isElement(ped) then
        return nil
    end
    setElementFrozen(ped, true)
    setElementInterior(ped, 0)
    setElementDimension(ped, 0)
    setElementData(ped, "exotic:kind", kind)
    if extra then
        for k, v in pairs(extra) do
            setElementData(ped, k, v)
        end
    end
    addEventHandler("onPedWasted", ped, function()
        cancelEvent()
    end)
    return ped
end

addEventHandler("onResourceStart", resourceRoot, function()
    math.randomseed(getTickCount())
    missionPed = makePed(CFG.missionNpc.skin, CFG.missionNpc, "mission")
    vanPed = makePed(CFG.vanNpc.skin, CFG.vanNpc, "van")
    for ri, route in ipairs(CFG.routes or {}) do
        dealerPeds[ri] = {}
        for di, dealer in ipairs(route.dealers or {}) do
            dealerPeds[ri][di] = makePed(dealer.npc.skin, dealer.npc, "dealer", {
                ["exotic:route"] = ri,
                ["exotic:dealer"] = di,
            })
        end
    end
end)

addEventHandler("onPlayerQuit", root, function()
    stopJob(source, true)
end)

addEventHandler("onPlayerWasted", root, function()
    local job = jobs[source]
    if job and job.holding then
        destroyPaca(job)
        job.holding = false
        setGps(job, job.gps and job.gps.x or 0, job.gps and job.gps.y or 0, job.gps and job.gps.z or 0, job.gps and job.gps.label)
        notify(source, "warn", "Exotic", "Perdiste la paca. Vuelve al dealer.")
        job.state = "npc"
        sync(source)
    end
end)

addCommandHandler("exoticcancel", function(player)
    if jobs[player] then
        stopJob(player, false)
    end
end)
