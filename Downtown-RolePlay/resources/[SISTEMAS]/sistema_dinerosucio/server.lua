-- ============================================================
-- 🔥 LAVADO DE DINERO SUCIO — SERVER
--   Flujo:
--     1) Jugador entra al marker → server abre UI de confirmación.
--     2) Cliente envía monto a lavar (porcentaje preset).
--     3) Debe quedarse a ≤5 m del marker. Al iniciar se alerta a PD/PFA.
--        Solo un lavado activo en el punto a la vez.
--     4) Al terminar: aplica tier, evento aleatorio, da dinero limpio
--        con exports.players:giveMoney.
-- ============================================================

-- =====================================================================
-- 🔥 MARKER
-- =====================================================================
local mCfg = Config.marker
local markerLavado = createMarker(
    mCfg.x, mCfg.y, mCfg.z,
    "cylinder", mCfg.size,
    mCfg.color[1], mCfg.color[2], mCfg.color[3], mCfg.color[4]
)
setElementInterior(markerLavado, mCfg.interior or 0)
setElementDimension(markerLavado, mCfg.dimension or 0)

-- =====================================================================
-- 🔥 OBJETO DEL LAVADERO
--   - Si autoCreate=true → lo crea cerca del marker en onResourceStart.
--   - findNearbyObject() lo localiza también si fue mapeado por aparte.
-- =====================================================================
local lavaderoObject = nil

local function findNearbyObject()
    if isElement(lavaderoObject) then return lavaderoObject end
    local oc = Config.objeto
    if not oc or not oc.model then return nil end
    local maxDist = tonumber(oc.searchRadius) or 6.0
    local best, bestDist = nil, maxDist
    for _, obj in ipairs(getElementsByType("object")) do
        if getElementModel(obj) == oc.model then
            local ox, oy, oz = getElementPosition(obj)
            local d = getDistanceBetweenPoints3D(ox, oy, oz, mCfg.x, mCfg.y, mCfg.z)
            if d < bestDist then
                best = obj
                bestDist = d
            end
        end
    end
    if best then
        lavaderoObject = best
        return best
    end
    return nil
end

addEventHandler("onResourceStart", resourceRoot, function()
    -- No se crea mesa junto al marker. Si quedó una de un restart anterior, se borra.
    for _, obj in ipairs(getElementsByType("object", resourceRoot)) do
        if getElementData(obj, "lavadoSucio:objeto") then
            destroyElement(obj)
        end
    end
    lavaderoObject = nil
end)

-- =====================================================================
-- 🔥 ESTADO
-- =====================================================================
local lavadoPlayers  = {}  -- [player] = {timer, montoTomado, timeMs, ...}
local stationWasher  = nil  -- jugador que ocupa el lavadero (solo uno)

-- =====================================================================
-- 🔥 HELPERS
-- =====================================================================
local function notify(player, title, msg, typ)
    if not isElement(player) then return end
    local res = getResourceFromName("crp_notify")
    if not res or getResourceState(res) ~= "running" or not exports.crp_notify then
        outputChatBox(("[%s] %s"):format(title, msg), player, 220, 200, 40)
        return
    end
    pcall(function()
        if typ == "error" and exports.crp_notify.AddError then
            exports.crp_notify:AddError(player, title, msg)
        elseif typ == "success" and exports.crp_notify.AddSuccess then
            exports.crp_notify:AddSuccess(player, title, msg)
        else
            exports.crp_notify:AddInfo(player, title, msg)
        end
    end)
end

local function formatMoney(amount)
    local formatted = tostring(math.floor(tonumber(amount) or 0))
    while true do
        local k
        formatted, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1,%2")
        if k == 0 then break end
    end
    return formatted
end

local function getTierForAmount(amount)
    for _, t in ipairs(Config.tiers) do
        if amount <= t.max then return t end
    end
    return Config.tiers[#Config.tiers]
end

local function getWashTimeMs(tier)
    local base = tonumber(tier and tier.timeMs) or 30000
    local mult = tonumber(Config.timeMultiplier) or 1
    return math.floor(base * mult)
end

local function getWashRemainingMs(st)
    if not st then return 0 end
    local total = tonumber(st.timeMs) or 0
    local elapsed = getTickCount() - (tonumber(st.startTick) or 0)
    return math.max(0, total - elapsed)
end

local function syncEstacionClientes(activo, washer, monto, stOrTimeMs, startTick)
    local timeMs = 0
    local remainingMs = 0
    if type(stOrTimeMs) == "table" then
        timeMs = tonumber(stOrTimeMs.timeMs) or 0
        remainingMs = getWashRemainingMs(stOrTimeMs)
    else
        timeMs = tonumber(stOrTimeMs) or 0
        if activo and startTick then
            remainingMs = math.max(0, timeMs - (getTickCount() - startTick))
        end
    end
    triggerClientEvent(root, "lavado:syncEstacion", resourceRoot, {
        activo        = activo == true,
        washer        = isElement(washer) and washer or nil,
        nombre        = isElement(washer) and getPlayerName(washer) or nil,
        monto         = tonumber(monto) or 0,
        timeMs        = timeMs,
        remainingMs   = remainingMs,
    })
end

local function clearStationWasher(player)
    if stationWasher == player then
        stationWasher = nil
        syncEstacionClientes(false)
    end
end

local function isStationBusyByOther(player)
    return isElement(stationWasher)
        and stationWasher ~= player
        and lavadoPlayers[stationWasher] ~= nil
end

local function getPlayerDirtyMoney(player)
    local inv = exports.items:get(player)
    if not inv then return 0, nil, nil end

    local total = 0
    local bestSlot, bestV, bestAmt = nil, nil, 0

    for slot, v in ipairs(inv) do
        if exports.items:isDineroSucioItemId(v.item) then
            local amt = exports.items:parseDineroSucioAmount(v.value)
            total = total + amt
            if amt >= bestAmt then
                bestAmt = amt
                bestSlot = slot
                bestV = v
            end
        end
    end

    if total <= 0 then
        return 0, nil, nil
    end
    return total, bestSlot, bestV
end

local function giveDirtyMoney(player, amount)
    amount = math.floor(tonumber(amount) or 0)
    if amount < 1 then return true end
    return exports.items:give(player, Config.itemDineroSucio, amount, "Dinero Sucio")
end

local function takeDirtyMoneyForWash(player, monto)
    pcall(function()
        exports.items:mergeAllDineroSucioForPlayer(player, true)
    end)

    local total, slot, v = getPlayerDirtyMoney(player)
    if not slot or total < monto then
        return false
    end

    if monto >= total then
        return exports.items:take(player, slot)
    end

    if not exports.items:take(player, slot) then
        return false
    end

    local sobrante = total - monto
    if sobrante > 0 then
        return giveDirtyMoney(player, sobrante)
    end
    return true
end

local function ensureSqlReady()
    local res = getResourceFromName("sql")
    return res and getResourceState(res) == "running" and exports.sql
end

-- =====================================================================
-- 🔥 VALIDACIÓN DE FACCIÓN + HORARIO (COP)
-- =====================================================================
local function parseTimeToMinutes(hhmm)
    if type(hhmm) ~= "string" then return nil end
    local h, m = hhmm:match("^(%d%d?):(%d%d)$")
    h, m = tonumber(h), tonumber(m)
    if not h or not m or h < 0 or h > 23 or m < 0 or m > 59 then
        return nil
    end
    return h * 60 + m
end

local function getColombiaMinutesOfDay()
    local rt = getRealTime(nil, true)
    local offset = 0
    if Config.timezone and Config.timezone.offsetHours then
        offset = tonumber(Config.timezone.offsetHours) or 0
    end
    local total = rt.hour * 60 + rt.minute + offset * 60
    total = total % (24 * 60)
    if total < 0 then
        total = total + 24 * 60
    end
    return total
end

local function isInLavadoTimeWindow(horario)
    if not horario or horario.anytime then
        return true
    end
    local fromM = parseTimeToMinutes(horario.from)
    local toM = parseTimeToMinutes(horario.to)
    if not fromM or not toM then
        return true
    end
    local now = getColombiaMinutesOfDay()
    if fromM < toM then
        return now >= fromM and now < toM
    end
    return now >= fromM or now < toM
end

local function getPlayerLavadoFactionType(player)
    if not isElement(player) then return nil end
    if not Config.allowedFactionTypes or #Config.allowedFactionTypes == 0 then
        return nil
    end
    local fRes = getResourceFromName("factions")
    if not fRes or getResourceState(fRes) ~= "running"
        or not exports.factions or not exports.factions.isPlayerInFactionType then
        return nil
    end
    for _, ft in ipairs(Config.allowedFactionTypes) do
        local ok, res = pcall(function()
            return exports.factions:isPlayerInFactionType(player, ft)
        end)
        if ok and res then
            return tonumber(ft)
        end
    end
    return nil
end

local function canPlayerLavarNow(player)
    local ft = getPlayerLavadoFactionType(player)
    if not ft then
        return false, "no_faction"
    end
    local horario = Config.lavadoHorarios and Config.lavadoHorarios[ft]
    if isInLavadoTimeWindow(horario) then
        return true, ft
    end
    return false, "horario", horario
end

local function getStayRadius()
    return tonumber(Config.stayRadius) or 5
end

local function getDistToMarker2D(player)
    if not isElement(player) then return 9999 end
    local px, py = getElementPosition(player)
    return getDistanceBetweenPoints2D(px, py, mCfg.x, mCfg.y)
end

local function notifyLavadoAccessDenied(player, reason, horario)
    if reason == "horario" and horario then
        local rango = horario.label
            or (horario.from and horario.to and (horario.from .. " – " .. horario.to))
            or "el horario permitido"
        notify(player, "Fuera de horario",
            ("Tu organización solo puede lavar entre %s (hora Colombia)."):format(rango),
            "error")
        return
    end
    notify(player, "Acceso denegado",
        "Sólo las organizaciones criminales autorizadas pueden lavar aquí.",
        "error")
end

-- =====================================================================
-- 🔥 ALERTA A LA POLICÍA
-- =====================================================================
local activeGpsBlips = {} -- [player] = { blip, blip, ... } por receptor

local function clearPlayerGps(player)
    local arr = activeGpsBlips[player]
    if not arr then return end
    for _, b in ipairs(arr) do
        if isElement(b) then destroyElement(b) end
    end
    activeGpsBlips[player] = nil
end

local function alertPolice(player, montoSucio)
    local fRes = getResourceFromName("factions")
    if not fRes or getResourceState(fRes) ~= "running" or not exports.factions then
        return
    end

    local msg = ("Lavado de dinero en curso por $%s. El sospechoso debe permanecer en el punto."):format(
        formatMoney(montoSucio)
    )

    clearPlayerGps(player)
    activeGpsBlips[player] = {}

    if exports.factions.sendMessageToFaction then
        for _, fid in ipairs(Config.police.factionIds) do
            pcall(function()
                exports.factions:sendMessageToFaction(fid, "[ALERTA] " .. msg, 255, 80, 80)
            end)
        end
    end

    for _, p in ipairs(getElementsByType("player")) do
        if isElement(p) and p ~= player then
            local enFaccion = false
            if exports.factions.isPlayerInFaction then
                for _, fid in ipairs(Config.police.factionIds) do
                    local ok, res = pcall(function()
                        return exports.factions:isPlayerInFaction(p, fid)
                    end)
                    if ok and res then
                        enFaccion = true
                        break
                    end
                end
            end
            if enFaccion then
                notify(p, "Alerta", msg, "error")
                if isElement(player) then
                    local c = Config.police.gpsColor or { 255, 0, 0 }
                    local blip = createBlipAttachedTo(
                        player,
                        Config.police.gpsIcon or 50,
                        2,
                        c[1], c[2], c[3], 255,
                        0, 200, p
                    )
                    if isElement(blip) then
                        table.insert(activeGpsBlips[player], blip)
                    end
                end
            end
        end
    end
end

-- =====================================================================
-- 🔥 LIMPIAR ESTADO LAVADO
-- =====================================================================
local function stopProximityWatch(st)
    if st and isTimer(st.proxTimer) then
        killTimer(st.proxTimer)
        st.proxTimer = nil
    end
end

local function cancelarLavado(player, motivo)
    local st = lavadoPlayers[player]
    if not st then return end
    if isTimer(st.timer) then killTimer(st.timer) end
    stopProximityWatch(st)
    clearPlayerGps(player)

    if isElement(player) then
        triggerClientEvent(player, "lavado:cancelarProgress", player)
    end

    -- Devolver el dinero sucio que se había quitado
    if st.montoTomado and st.montoTomado > 0 and isElement(player) then
        local ok = pcall(function()
            giveDirtyMoney(player, st.montoTomado)
        end)
        if not ok then
            -- Fallback: log mínimo, no perder el monto silenciosamente
            outputDebugString(
                ("[sistema_dinerosucio] No se pudo devolver $%d sucio al jugador %s"):format(
                    st.montoTomado, getPlayerName(player) or "?"
                ),
                2
            )
        end
    end

    if motivo and isElement(player) then
        notify(player, "Lavado cancelado", motivo, "error")
    end

    lavadoPlayers[player] = nil
    clearStationWasher(player)
end

-- =====================================================================
-- 🔥 ENTRADA AL MARKER → ABRIR UI
-- =====================================================================
addEventHandler("onMarkerHit", markerLavado, function(player, matchingDimension)
    if not matchingDimension then return end
    if getElementType(player) ~= "player" then return end
    if isPedInVehicle(player) then return end
    if isStationBusyByOther(player) then
        notify(player, "Lavadero ocupado",
            ("%s está lavando dinero aquí. Espera a que termine."):format(
                getPlayerName(stationWasher) or "Otro jugador"
            ),
            "error")
        return
    end

    if lavadoPlayers[player] then
        local st = lavadoPlayers[player]
        triggerClientEvent(player, "lavado:continuarProgress", player,
            st.timeMs, getWashRemainingMs(st), st.montoTomado)
        syncEstacionClientes(true, player, st.montoTomado, st)
        notify(player, "Lavado en curso",
            ("Sigue en el punto. No te alejes más de %d m o se cancela."):format(getStayRadius()),
            "info")
        return
    end

    local puede, razon, horario = canPlayerLavarNow(player)
    if not puede then
        notifyLavadoAccessDenied(player, razon, horario)
        return
    end

    local dineroSucio = getPlayerDirtyMoney(player)
    if dineroSucio <= 0 then
        notify(player, "Información", "No tienes dinero sucio.", "info")
        return
    end

    -- Calcular preview de tiers para que el cliente muestre opciones
    local previews = {}
    for _, pct in ipairs(Config.percentPresets) do
        local monto = math.floor(dineroSucio * pct / 100)
        if monto >= Config.minMonto then
            local tier = getTierForAmount(monto)
            local recibe = math.floor(monto * tier.pct)
            table.insert(previews, {
                percent = pct,
                amount  = monto,
                receive = recibe,
                lost    = monto - recibe,
                timeMs  = getWashTimeMs(tier),
                pct     = tier.pct,
                riesgo  = tier.riesgo,
            })
        end
    end

    triggerClientEvent(player, "lavado:abrirUI", player, {
        dineroSucio   = dineroSucio,
        minMonto      = Config.minMonto,
        previews      = previews,
        stayRadius    = getStayRadius(),
    })
end)

-- =====================================================================
-- 🔥 SALIR DEL MARKER → CANCELAR SI ESTABA LAVANDO
-- =====================================================================
addEventHandler("onMarkerLeave", markerLavado, function(player, matchingDimension)
    if not matchingDimension then return end
    if getElementType(player) ~= "player" then return end
    triggerClientEvent(player, "lavado:cerrarUI", player)
end)

-- =====================================================================
-- 🔥 INICIAR LAVADO (cliente → server)
-- =====================================================================
addEvent("lavado:iniciar", true)
addEventHandler("lavado:iniciar", root, function(percent)
    local player = client
    if not isElement(player) then return end
    if lavadoPlayers[player] then return end

    if isStationBusyByOther(player) then
        notify(player, "Lavadero ocupado",
            ("%s está lavando dinero aquí. Espera a que termine."):format(
                getPlayerName(stationWasher) or "Otro jugador"
            ),
            "error")
        return
    end

    -- Anti-cheat: revalidar facción y horario
    local puede, razon, horario = canPlayerLavarNow(player)
    if not puede then
        notifyLavadoAccessDenied(player, razon, horario)
        return
    end

    percent = tonumber(percent)
    if not percent or percent <= 0 or percent > 100 then
        notify(player, "Error", "Porcentaje inválido.", "error")
        return
    end

    -- Anti-cheat de posición
    local px, py, pz = getElementPosition(player)
    local dx, dy, dz = mCfg.x, mCfg.y, mCfg.z
    if getDistanceBetweenPoints3D(px, py, pz, dx, dy, dz) > (mCfg.size + 1.5) then
        notify(player, "Error", "Debes estar en el marker.", "error")
        return
    end
    if isPedInVehicle(player) then
        notify(player, "Error", "No puedes lavar dentro de un vehículo.", "error")
        return
    end
    if getElementData(player, "muerto") then
        notify(player, "Error", "No puedes lavar estando muerto.", "error")
        return
    end

    local dineroSucio, slot, v = getPlayerDirtyMoney(player)
    if dineroSucio <= 0 then
        notify(player, "Información", "No tienes dinero sucio.", "info")
        return
    end

    local monto = math.floor(dineroSucio * percent / 100)
    if monto < Config.minMonto then
        notify(player, "Información",
            ("Monto mínimo lavable: $%s"):format(formatMoney(Config.minMonto)),
            "info")
        return
    end
    if monto > dineroSucio then monto = dineroSucio end

    local tier      = getTierForAmount(monto)
    local washTime  = getWashTimeMs(tier)
    local recibe    = math.floor(monto * tier.pct)

    if not takeDirtyMoneyForWash(player, monto) then
        notify(player, "Error", "No se pudo reservar el dinero sucio para lavar.", "error")
        return
    end

    local startTick = getTickCount()
    local stayMax = getStayRadius()
    lavadoPlayers[player] = {
        montoTomado = monto,
        recibe      = recibe,
        original    = monto,
        tier        = tier,
        timeMs      = washTime,
        startTick   = startTick,
        lastWarnM   = -1,
    }
    stationWasher = player
    syncEstacionClientes(true, player, monto, washTime, startTick)

    triggerClientEvent(player, "lavado:cerrarUI", player)
    triggerClientEvent(player, "lavado:iniciarProgress", player, washTime, monto, stayMax)

    notify(player, "Lavado iniciado",
        ("Lavando $%s — riesgo %s, ~%ds. Quédate a menos de %d m o se cancela. La policía ya fue avisada."):format(
            formatMoney(monto),
            tier.riesgo,
            math.floor(washTime / 1000),
            stayMax
        ),
        "info"
    )

    -- Alerta inmediata a facciones 1 y 13
    alertPolice(player, monto)

    lavadoPlayers[player].proxTimer = setTimer(function(plr)
        local st = lavadoPlayers[plr]
        if not st or not isElement(plr) then return end
        if getElementData(plr, "muerto") then
            cancelarLavado(plr, "El lavado se canceló porque moriste.")
            return
        end
        local dist = getDistToMarker2D(plr)
        local maxD = getStayRadius()
        if dist > maxD then
            cancelarLavado(plr, ("Te alejaste más de %d m del lavadero."):format(maxD))
            return
        end
        local meters = math.floor(dist)
        if meters ~= st.lastWarnM and meters >= 2 then
            st.lastWarnM = meters
            local queda = math.max(0, maxD - dist)
            notify(plr, "Cuidado",
                ("Estás a %.1f m del lavadero. Te quedan %.1f m; si superas %d m se cancela."):format(
                    dist, queda, maxD
                ),
                meters >= 4 and "error" or "info"
            )
        end
        triggerClientEvent(plr, "lavado:distancia", plr, dist, maxD)
    end, 400, 0, player)

    -- =====================================================================
    -- 🔥 FINALIZAR
    -- =====================================================================
    lavadoPlayers[player].timer = setTimer(function(plr)
        if not isElement(plr) then return end
        local st = lavadoPlayers[plr]
        if not st then return end

        stopProximityWatch(st)
        clearPlayerGps(plr)
        triggerClientEvent(plr, "lavado:finalizarVista", plr)
        clearStationWasher(plr)

        -- Evento aleatorio
        local recibeFinal = st.recibe
        local eventoMsg = nil
        if Config.events.enabled and math.random() < (Config.events.chance or 0) then
            local ev = Config.events.list[math.random(#Config.events.list)]
            if ev then
                recibeFinal = math.floor(st.recibe * ev.mult)
                eventoMsg = ev.msg
            end
        end

        exports.players:giveMoney(plr, recibeFinal)

        local extraEvento = eventoMsg and (" Evento: " .. eventoMsg) or ""
        notify(plr, "Lavado completado",
            ("Recibiste $%s limpio. Lavaste $%s sucio (pérdida $%s).%s"):format(
                formatMoney(recibeFinal),
                formatMoney(st.original),
                formatMoney(st.original - recibeFinal),
                extraEvento
            ),
            "success"
        )
        triggerEvent("f3logros:progress", plr, "lavado", 1)

        lavadoPlayers[plr] = nil
    end, washTime, 1, player)
end)

-- =====================================================================
-- 🔥 CANCELAR LAVADO (cliente → server) — botón cancelar UI
-- =====================================================================
addEvent("lavado:cancelar", true)
addEventHandler("lavado:cancelar", root, function()
    local player = client
    if not isElement(player) then return end
    if lavadoPlayers[player] then
        cancelarLavado(player, "Cancelaste el lavado.")
    else
        triggerClientEvent(player, "lavado:cerrarUI", player)
    end
end)

-- =====================================================================
-- 🔥 LIMPIEZA AL DESCONECTAR / DETENER RECURSO
-- =====================================================================
addEventHandler("onPlayerJoin", root, function()
    if not isElement(stationWasher) or not lavadoPlayers[stationWasher] then return end
    local st = lavadoPlayers[stationWasher]
    setTimer(function(plr)
        if not isElement(plr) then return end
        if not isElement(stationWasher) or not lavadoPlayers[stationWasher] then return end
        syncEstacionClientes(true, stationWasher, st.montoTomado, st)
    end, 1500, 1, source)
end)

addEventHandler("onPlayerQuit", root, function()
    if lavadoPlayers[source] then
        cancelarLavado(source, nil)
    end
    clearPlayerGps(source)
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for player, _ in pairs(lavadoPlayers) do
        cancelarLavado(player, "Sistema detenido.")
    end
    for player, _ in pairs(activeGpsBlips) do
        clearPlayerGps(player)
    end
    -- Destruimos el objeto solo si lo creó este recurso (no si era mapeado).
    if isElement(lavaderoObject) and getElementData(lavaderoObject, "lavadoSucio:objeto") then
        destroyElement(lavaderoObject)
        lavaderoObject = nil
    end
end)
