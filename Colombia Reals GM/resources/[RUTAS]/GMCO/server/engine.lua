--[[
    GMCO - Motor de rutas (server)
    Idle: sin timers globales; solo estado por jugador activo.
]]

local RES = getResourceName(resource)
local p = {} -- [player] = { jobId, route, checkpoint, startTime, vehicleOnResourceStart }

local vehicleModels = {} -- [jobId] = { [model]=true }

local function buildVehicleIndex()
    vehicleModels = {}
    for jobId, def in pairs(JobDefs) do
        if def.enabled ~= false then
            local map = {}
            for _, name in ipairs(def.vehicles) do
                local model = getVehicleModelFromName(name)
                if model then
                    map[model] = true
                else
                    outputDebugString("[GMCO] Vehículo inválido en " .. jobId .. ": " .. tostring(name), 2)
                end
            end
            vehicleModels[jobId] = map
        end
    end
end

local function resolveJob(vehicle)
    if not isElement(vehicle) then return nil end
    local owner = exports.vehicles:getOwner(vehicle)
    local model = getElementModel(vehicle)
    local candidates = JobByOwner[owner]
    if not candidates then return nil end

    local match = nil
    for _, jobId in ipairs(candidates) do
        local def = JobDefs[jobId]
        if def and def.enabled ~= false and vehicleModels[jobId] and vehicleModels[jobId][model] then
            if match then
                -- Conflicto owner+modelo: priorizar el primero habilitado ya tomado
                outputDebugString("[GMCO] Conflicto owner/modelo: " .. match .. " vs " .. jobId .. " (se usa " .. match .. ")", 2)
            else
                match = jobId
            end
        end
    end
    return match
end

local function clearJobData(player, def)
    if not def then return end
    local k = def.keys
    removeElementData(player, k.conductor)
    removeElementData(player, k.ruta)
    removeElementData(player, k.last)
    removeElementData(player, "gmco:job")
end

local function advanceRoute(player)
    local st = p[player]
    if not st or not st.route or not st.checkpoint then return false end

    local def = JobDefs[st.jobId]
    local cp = st.checkpoint + 1
    local c = st.route[cp]
    local n = st.route[cp + 1]

    if not c then
        triggerClientEvent(player, RES .. ":set", player)
        return false
    end

    local aerial = c.aerial and true or false
    if not n then
        triggerClientEvent(player, RES .. ":set", player, c.x, c.y, c.z, c.stop and true, aerial)
        setElementData(player, def.keys.last, true)
    else
        removeElementData(player, def.keys.last)
        triggerClientEvent(
            player, RES .. ":set", player,
            c.x, c.y, c.z, c.stop and true, aerial,
            n.x, n.y, n.z, n.stop and true
        )
    end

    st.checkpoint = cp
    return true
end

local function newRoute(player)
    local st = p[player]
    if not st then return end
    local def = JobDefs[st.jobId]
    local routes = JobRoutes[st.jobId]
    if not routes or #routes == 0 then
        outputChatBox("[GMCO] No hay rutas cargadas para " .. tostring(def.label), player, 255, 0, 0)
        return
    end

    st.vehicleOnResourceStart = nil
    local idx = math.random(#routes)
    st.route = routes[idx]
    st.checkpoint = 0
    st.startTime = getTickCount()

    setElementData(player, def.keys.conductor, true)
    setElementData(player, def.keys.ruta, tonumber(idx))
    setElementData(player, "gmco:job", st.jobId)
    removeElementData(player, def.keys.last)

    triggerClientEvent(player, RES .. ":job", player, st.jobId, def.delay or 0, def.aerialRadius or 300)
    advanceRoute(player)
end

local function isJobVehicle(vehicle, jobId)
    local def = JobDefs[jobId]
    if not def or not vehicleModels[jobId] then return false end
    return vehicleModels[jobId][getElementModel(vehicle)]
        and exports.vehicles:getOwner(vehicle) == def.owner
end

local function giveRewards(player, st, vehicle)
    local def = JobDefs[st.jobId]
    local health = math.min(1000, getElementHealth(vehicle))

    if def.payMode == "items_end" then
        local given = 0
        local count = def.itemCount or 1
        for i = 1, count do
            if exports.items:give(player, def.itemId, 1) then
                given = given + 1
            end
        end
        if given >= count then
            outputChatBox("Ruta completada (" .. def.label .. "). Recibiste " .. count .. " items.", player, 0, 255, 0)
        elseif given > 0 then
            outputChatBox("Ruta completada. Items: " .. given .. "/" .. count .. " (revisa inventario).", player, 255, 200, 0)
        else
            outputChatBox("Ruta completada pero no se pudieron dar items.", player, 255, 0, 0)
        end
    else
        local earnings = 0
        if def.payMode == "health_end" then
            local c = st.route[st.checkpoint]
            earnings = (c and c.stop) and math.ceil((health - 350) / 650 * def.maxEarnings) or 0
        else
            earnings = def.maxEarnings or 0
        end
        if earnings and earnings > 0 then
            exports.players:giveMoney(player, earnings)
            outputChatBox("Ruta completada (" .. def.label .. "). Ganaste $" .. tostring(earnings) .. ".", player, 0, 255, 0)
        end

        local presup = def.presupuestoAmount
        if not presup and def.presupuestoPercent and earnings then
            presup = math.floor(earnings * def.presupuestoPercent)
        end
        if presup and def.presupuestoFaction then
            exports.factions:giveFactionPresupuesto(def.presupuestoFaction, presup)
        end
    end

    if def.rankingFaction then
        if def.rankingBonus then
            sumarRuta(player, def.rankingFaction, def.rankingBonus)
        else
            sumarRuta(player, def.rankingFaction)
        end
    end

    if def.historial and type(registrarRutaHistorial) == "function" then
        local routeTime = st.startTime and (getTickCount() - st.startTime) or nil
        registrarRutaHistorial(player, routeTime)
    end
end

-- Markers informativos opcionales (OFF por defecto = menos elementos / menos IPB)
local function createInfoMarkers(jobId, def)
    if not def.infoMarkers then return end
    local routes = JobRoutes[jobId]
    if not routes then return end
    local nparada = 100
    for i = 1, #routes do
        local rout = routes[i]
        if type(rout) == "table" then
            for _, v in ipairs(rout) do
                local m = createMarker(v.x, v.y, v.z - 1, "cylinder", 6.0, 255, 165, 0, 0)
                if m then
                    setElementData(m, "gmco:info", true)
                    setElementData(m, "nlinea", tonumber(i))
                    setElementData(m, "nparada", tonumber(nparada))
                    setElementData(m, "nzona", tostring(getZoneName(v.x, v.y, v.z)))
                    nparada = nparada + 1
                end
            end
        end
    end
end

addEventHandler("onResourceStart", resourceRoot, function()
    buildVehicleIndex()

    local loaded = 0
    for jobId, def in pairs(JobDefs) do
        if def.enabled ~= false then
            local routes = JobRoutes[jobId]
            if routes and #routes > 0 then
                loaded = loaded + 1
                createInfoMarkers(jobId, def)
                setElementData(resourceRoot, "delay:" .. jobId, def.delay or 0)
            else
                outputDebugString("[GMCO] Sin rutas: " .. jobId, 2)
            end
        end
    end
    outputDebugString("[GMCO] Jobs activos: " .. loaded)

    for _, player in ipairs(getElementsByType("player")) do
        local vehicle = getPedOccupiedVehicle(player)
        if vehicle and getPedOccupiedVehicleSeat(player) == 0 then
            local jobId = resolveJob(vehicle)
            if jobId and exports.factions:isPlayerInFaction(player, JobDefs[jobId].faction) then
                p[player] = { jobId = jobId, vehicleOnResourceStart = vehicle }
            end
        end
    end

    setTimer(function()
        for player, st in pairs(p) do
            st.vehicleOnResourceStart = nil
        end
    end, 10000, 1)
end)

addEventHandler("onVehicleEnter", root, function(player, seat)
    if seat ~= 0 or not isElement(player) then return end
    local jobId = resolveJob(source)
    if not jobId then return end
    local def = JobDefs[jobId]
    if not exports.factions:isPlayerInFaction(player, def.faction) then return end

    if not p[player] then
        p[player] = { jobId = jobId }
    else
        p[player].jobId = jobId
    end

    if not p[player].route then
        newRoute(player)
    else
        triggerClientEvent(player, RES .. ":show", player)
    end
end)

addEvent(RES .. ":ready", true)
addEventHandler(RES .. ":ready", root, function()
    if source ~= client then return end
    local st = p[source]
    if st and st.vehicleOnResourceStart
        and getPedOccupiedVehicle(source) == st.vehicleOnResourceStart
        and getPedOccupiedVehicleSeat(source) == 0 then
        newRoute(source)
    end
end)

addEvent(RES .. ":complete", true)
addEventHandler(RES .. ":complete", root, function()
    if source ~= client then return end
    local player = source
    local st = p[player]
    if not st or not st.route then return end

    local def = JobDefs[st.jobId]
    local vehicle = getPedOccupiedVehicle(player)
    if not vehicle or getPedOccupiedVehicleSeat(player) ~= 0 then return end
    if not isJobVehicle(vehicle, st.jobId) then return end
    if not exports.factions:isPlayerInFaction(player, def.faction) then return end

    local cp = st.route[st.checkpoint]
    if not cp then return end

    if cp.stop then
        local x, y = getElementPosition(vehicle)
        if getDistanceBetweenPoints2D(cp.x, cp.y, x, y) >= 15 then
            return
        end
    end

    local health = math.min(1000, getElementHealth(vehicle))
    if health <= 350 then return end

    if getElementData(player, def.keys.last) == true then
        giveRewards(player, st, vehicle)
        removeElementData(player, def.keys.last)
        newRoute(player)
        outputChatBox("Nueva ruta iniciada (" .. def.label .. "). Sigue los checkpoints.", player, 255, 255, 0)
    else
        advanceRoute(player)
    end
end)

local function cleanupPlayer(player)
    local st = p[player]
    if st and st.route then
        triggerClientEvent(player, RES .. ":set", player)
    end
    if st and JobDefs[st.jobId] then
        clearJobData(player, JobDefs[st.jobId])
    end
    p[player] = nil
end

addEventHandler("onCharacterLogout", root, function()
    cleanupPlayer(source)
end)

addEventHandler("onPlayerQuit", root, function()
    cleanupPlayer(source)
end)

-- Restricción Taxis (modelo 420) — misma lógica que Ruta-Taxis
addEventHandler("onVehicleEnter", root, function(player, seat)
    if seat ~= 0 or not isElement(player) then return end
    if getElementModel(source) ~= 420 then return end
    if not exports.factions:isPlayerInFaction(player, 19) then
        outputChatBox("Solo miembros de Taxis S.A.S pueden conducir este vehículo.", player, 255, 0, 0)
        setTimer(function()
            if isElement(player) then removePedFromVehicle(player) end
        end, 100, 1)
    end
end)
