--[[
    Movimiento imposible (teleport, airbreak, speedhack).
    Compara la distancia entre muestras con la velocidad máxima del estado actual del jugador,
    con margen por ping y tolerancia fija. Se ignoran muestras con pérdida de paquetes alta,
    jugadores congelados, adjuntos, en tren o dentro de una ventana de gracia. Solo se registra
    tras mv_strikes infracciones en mv_window_ms.
]]

local hasJetpack = isPedWearingJetpack or doesPedHaveJetPack

local function graceFor(element)
    if not isElement(element) then return end
    local ms = Guard.cfg.mv_grace_ms
    local etype = getElementType(element)
    if etype == "player" then
        Guard.grantGrace(element, "move", ms)
    elseif etype == "vehicle" then
        for _, occupant in pairs(getVehicleOccupants(element) or {}) do
            if Guard.isPlayer(occupant) then Guard.grantGrace(occupant, "move", ms) end
        end
    end
end

for _, fn in ipairs({
    "setElementPosition", "setElementInterior", "setElementDimension", "setElementVelocity",
    "setElementFrozen", "attachElements", "detachElements", "spawnPlayer",
    "warpPedIntoVehicle", "removePedFromVehicle",
}) do
    Guard.addHook(fn, function(origin, element) graceFor(element) end)
end

local function graceSource() graceFor(source) end
addEventHandler("onPlayerWasted", root, graceSource)
addEventHandler("onPlayerVehicleEnter", root, graceSource)
addEventHandler("onPlayerVehicleExit", root, graceSource)

-- type 0: empieza una interrupción de red; 1: termina. El reenganche suele producir saltos.
addEventHandler("onPlayerNetworkStatus", root, function(statusType)
    Guard.grantGrace(source, "move", Guard.cfg.mv_grace_ms * 2)
    Guard.grantGrace(source, "heartbeat", Guard.cfg.client_heartbeat_ms * 2)
end)

--[[
    Detección nativa (CPlayerPuresyncPacket): salto >= player_teleport_alert (mtaserver.conf)
    en un paquete de sincronización a pie, sin que el servidor haya movido al jugador
    (setElementPosition / setElementMatrix / spawn marcan el teleport como legítimo).
]]
addEventHandler("onPlayerTeleport", root, function(px, py, pz, cx, cy, cz)
    if not Guard.cfg.movement_enabled then return end
    local s = Guard.getState(source)
    if not s.ready or Guard.inGrace(s, "move") then return end
    Guard.flag(source, "movement", "teleport_native", nil, {
        distance = getDistanceBetweenPoints3D(px, py, pz, cx, cy, cz),
        from = ("%.1f,%.1f,%.1f"):format(px, py, pz), to = ("%.1f,%.1f,%.1f"):format(cx, cy, cz),
        ping = getPlayerPing(source),
    })
end)

local function speedLimit(player, vehicle, cfg, now)
    if vehicle then
        local vtype = getVehicleType(vehicle)
        if vtype == "Train" or vtype == "Trailer" then return nil end
        if vtype == "Plane" then return cfg.mv_plane_speed, "plane" end
        if vtype == "Helicopter" then return cfg.mv_heli_speed, "heli" end
        local vs = Guard.vehicleState(vehicle)
        if not vs.maxV or now - vs.maxVTick > 30000 then
            local handling = getVehicleHandling(vehicle)
            vs.maxV = ((handling and handling.maxVelocity) or 200) / 3.6
            vs.maxVTick = now
        end
        return math.max(cfg.mv_vehicle_min_speed, vs.maxV * cfg.mv_vehicle_factor), "vehicle"
    end
    if hasJetpack and hasJetpack(player) then return cfg.mv_jetpack_speed, "jetpack" end
    return cfg.mv_foot_speed, "foot"
end

local function shouldSkip(player, vehicle, s, now)
    if isPedDead(player) or isElementFrozen(player) or getElementAttachedTo(player) then return true end
    if Guard.inGrace(s, "move", now) then return true end
    if vehicle then
        if isElementFrozen(vehicle) or getElementAttachedTo(vehicle) or getVehicleTowingVehicle(vehicle) then return true end
        if Guard.inGrace(Guard.vehicleState(vehicle), "move", now) then return true end
    end
    local stats = getNetworkStats(player)
    if stats and (stats.packetlossLastSecond or 0) > Guard.cfg.mv_max_packetloss then return true end
    return false
end

local function sample(player, s, now)
    local cfg = Guard.cfg
    local x, y, z = getElementPosition(player)
    local vehicle = getPedOccupiedVehicle(player)
    local interior, dimension = getElementInterior(player), getElementDimension(player)
    local mv = s.mv

    local fresh = not mv or mv.interior ~= interior or mv.dimension ~= dimension or mv.vehicle ~= vehicle
    if fresh or shouldSkip(player, vehicle, s, now) then
        s.mv = {
            x = x, y = y, z = z, t = now, interior = interior, dimension = dimension, vehicle = vehicle,
            validX = x, validY = y, validZ = z,
        }
        return
    end

    local dt = (now - mv.t) / 1000
    if dt <= 0 then return end
    local limit, mode = speedLimit(player, vehicle, cfg, now)
    local dx, dy, dz = x - mv.x, y - mv.y, z - mv.z
    local horizontal = math.sqrt(dx * dx + dy * dy)
    local pingMargin = getPlayerPing(player) / 1000

    local violation
    if limit then
        local allowed = limit * (dt + pingMargin) + cfg.mv_tolerance_m
        if horizontal > allowed then
            violation = { code = "speed", mode = mode, speed = horizontal / dt, limit = limit, distance = horizontal }
        elseif mode == "foot" and dz > cfg.mv_foot_up_speed * (dt + pingMargin) + cfg.mv_tolerance_m then
            violation = { code = "fly", mode = mode, climb = dz / dt, limit = cfg.mv_foot_up_speed }
        end
    end

    mv.x, mv.y, mv.z, mv.t = x, y, z, now

    if not violation then
        mv.validX, mv.validY, mv.validZ = x, y, z
        return
    end

    local reached, count = Guard.strike(s, "mv_" .. violation.code, cfg.mv_window_ms, cfg.mv_strikes, now)
    if not reached then return end

    local code = violation.code
    violation.code = nil
    violation.ping = getPlayerPing(player)
    violation.strikes = count
    Guard.flag(player, "movement", code, nil, violation)

    if cfg.mv_setback and (not vehicle or getVehicleController(vehicle) == player) then
        Guard.grantGrace(player, "move", cfg.mv_grace_ms)
        setElementPosition(vehicle or player, mv.validX, mv.validY, mv.validZ)
    end
end

Guard.registerModule({ name = "movement", enabledKey = "movement_enabled", sample = sample })
