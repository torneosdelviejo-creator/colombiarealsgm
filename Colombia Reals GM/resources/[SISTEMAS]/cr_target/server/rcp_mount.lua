--[[ RCP y montarse. Movido desde panel-interactivo para que cr_target no dependa de ese recurso. ]]

local precioReanimar = 7500000
local RCP_DURATION_MS = 10000
local VITALS_TENSION_MS = 8000
local VITALS_TEMP_MS = 6000
local VITALS_BASE_DIST = 1.15
-- Acercar: tensión -25%; temperatura un poco más cerca que la base, pero no tanto.
local VITALS_TENSION_DIST = VITALS_BASE_DIST * 0.75
local VITALS_TEMP_DIST = VITALS_BASE_DIST * 0.50
local carriedTargets = {}
local rcpSessions = {}
--- Paciente esperando aceptar/rechazar factura antes de iniciar RCP.
--- [paciente] = { medico = player }
local pendingRcpPay = {}
--- Sesiones de signos vitales post-RCP: [paciente] = { medic, phase, timer, guardTimer }
local vitalsSessions = {}
local getDistanceBetweenElements

--[[
    AJUSTE RCP — offsets del médico RELATIVOS al paciente caído (CRACK/crckidle4).

    Ejes locales del paciente (según su rotación Z):
      offsetX  → lateral   (+ derecha del cuerpo, - izquierda)
      offsetY  → longitudinal (+ hacia cabeza, - hacia pies)
      offsetZ  → altura    (+ sube, - baja)

    Rotación del médico:
      rotX, rotY → inclinación del ped (casi siempre 0)
      rotZ       → giro extra sumado al ángulo hacia el paciente
      faceTarget → true = mirar al centro del paciente automáticamente

    autoSide → true = usa el lado más cercano a donde estaba el médico
                 (multiplica offsetX por +1 o -1)

    Cómo afinar en juego:
      1. /rcpsim [id]     → simula RCP (o /rcpsim ped sin nadie)
      2. /rcpoffset x y z → mueve tu posición relativa y reaplica
      3. /rcprot rx ry rz → ajusta rotación
      4. /getrcpoffset    → si te colocas a mano, imprime valores
      5. Copia a RCP_PLACE y /rcpstop
]]
local RCP_PATIENT_BLOCK = "CRACK"
local RCP_PATIENT_ANIM = "crckidle4"
local RCP_MEDIC_BLOCK = "medic"
local RCP_MEDIC_ANIM = "cpr"

local RCP_PLACE = {
    offsetX = 0.30, -- lateral (+ derecha del ped / - izquierda)
    offsetY = -0.20, -- adelante del ped (+ hacia donde mira / - atrás)
    offsetZ = 0.00, -- altura
    rotX = 0.0,
    rotY = 0.0,
    rotZ = -10.0, -- grados relativos al paciente (o extra si faceTarget)
    faceTarget = false, -- false = rotación libre (más fácil de afinar)
    autoSide = false,
}

local rcpSimByMedic = {}

--- Accesorio médico temporal (crp_accesorios).
local function setRcpMedicalProp(paciente, key, slot, enabled)
    if not isElement(paciente) or getElementType(paciente) ~= "player" then
        return false
    end
    local res = getResourceFromName("crp_accesorios")
    if not res or getResourceState(res) ~= "running" then
        return false
    end
    if not exports.crp_accesorios or not exports.crp_accesorios.setPlayerSyncedAccessory then
        return false
    end
    local ok, result = pcall(function()
        if enabled then
            return exports.crp_accesorios:setPlayerSyncedAccessory(paciente, key, slot)
        end
        return exports.crp_accesorios:setPlayerSyncedAccessory(paciente, "quitar", slot)
    end)
    return ok and result and true or false
end

local function setRcpDefibrillator(paciente, enabled)
    return setRcpMedicalProp(paciente, "desfibrilador", "med_chest", enabled)
end

local function setRcpTensiometro(paciente, enabled)
    return setRcpMedicalProp(paciente, "tensiometro", "med_arm", enabled)
end

local function setRcpTermometro(paciente, enabled)
    return setRcpMedicalProp(paciente, "termometro", "med_mouth", enabled)
end

local function startVitalsProgress(player, durationMs, label)
    if not isElement(player) then
        return false
    end
    local res = getResourceFromName("crp_progress")
    if not res or getResourceState(res) ~= "running" then
        return false
    end
    if not exports.crp_progress or not exports.crp_progress.startProgressForPlayer then
        return false
    end
    local ok = pcall(function()
        exports.crp_progress:startProgressForPlayer(player, durationMs, label, {})
    end)
    return ok and true or false
end

local function stopVitalsProgress(player, cancelled)
    if not isElement(player) then
        return
    end
    local res = getResourceFromName("crp_progress")
    if not res or getResourceState(res) ~= "running" then
        return
    end
    if exports.crp_progress and exports.crp_progress.stopProgressForPlayer then
        pcall(function()
            exports.crp_progress:stopProgressForPlayer(player, cancelled == true)
        end)
    end
end

--- Coloca al paciente de pie frente al médico (mirándose).
local function placePatientInFrontOfMedic(medico, paciente, dist)
    if not isElement(medico) or not isElement(paciente) then
        return
    end
    dist = tonumber(dist) or VITALS_BASE_DIST
    local mx, my, mz = getElementPosition(medico)
    local _, _, mrz = getElementRotation(medico)
    local rad = math.rad(tonumber(mrz) or 0)
    local fx, fy = -math.sin(rad), math.cos(rad)
    local px = mx + fx * dist
    local py = my + fy * dist
    setElementDimension(paciente, getElementDimension(medico))
    setElementInterior(paciente, getElementInterior(medico))
    setElementPosition(paciente, px, py, mz)
    local faceZ = -math.deg(math.atan2(mx - px, my - py))
    if faceZ < 0 then
        faceZ = faceZ + 360
    end
    setElementRotation(paciente, 0, 0, faceZ, "default", true)
    if type(setPedRotation) == "function" then
        setPedRotation(paciente, faceZ)
    end
end

local function cleanPlayerName(player)
    if not isElement(player) then
        return "alguien"
    end
    return getPlayerName(player):gsub("#%x%x%x%x%x%x", ""):gsub("_", " ")
end

local function medicMe(medico, text)
    if not isElement(medico) or type(text) ~= "string" or text == "" then
        return
    end
    if exports.chat and exports.chat.me then
        pcall(function()
            exports.chat:me(medico, text)
        end)
    end
end

local function clearVitalsSession(paciente)
    local session = vitalsSessions[paciente]
    if not session then
        return
    end
    if isTimer(session.timer) then
        killTimer(session.timer)
    end
    if isTimer(session.guardTimer) then
        killTimer(session.guardTimer)
    end
    local medic = session.medic
    vitalsSessions[paciente] = nil
    if isElement(medic) then
        stopVitalsProgress(medic, true)
    end
    if isElement(paciente) then
        stopVitalsProgress(paciente, true)
        setRcpTensiometro(paciente, false)
        setRcpTermometro(paciente, false)
        removeElementData(paciente, "panelInteractivo:vitalsArm")
        triggerClientEvent(root, "panelInteractivo:vitalsArm", resourceRoot, paciente, false)
        setElementFrozen(paciente, false)
        setPedAnimation(paciente, false)
        toggleAllControls(paciente, true, true, true)
    end
end

local function beginVitalsTemperature(medico, paciente)
    if not isElement(medico) or not isElement(paciente) then
        return
    end
    local session = vitalsSessions[paciente]
    if not session then
        return
    end
    if isTimer(session.timer) then
        killTimer(session.timer)
    end

    -- Fin tensión → inicio temperatura (más cerca)
    setRcpTensiometro(paciente, false)
    removeElementData(paciente, "panelInteractivo:vitalsArm")
    triggerClientEvent(root, "panelInteractivo:vitalsArm", resourceRoot, paciente, false)

    placePatientInFrontOfMedic(medico, paciente, VITALS_TEMP_DIST)
    setRcpTermometro(paciente, true)
    session.phase = "temp"

    local nombre = cleanPlayerName(paciente)
    medicMe(medico, "le toma la temperatura a " .. nombre .. ".")

    startVitalsProgress(medico, VITALS_TEMP_MS, "Tomando temperatura...")
    startVitalsProgress(paciente, VITALS_TEMP_MS, "Midiendo temperatura...")
    exports["crp_notify"]:AddDefault(medico, "info", "Signos vitales", "Midiendo temperatura del paciente.")
    exports["crp_notify"]:AddDefault(paciente, "info", "Signos vitales", "El médico te está tomando la temperatura.")

    session.timer = setTimer(function(med, pac)
        clearVitalsSession(pac)
        if isElement(med) then
            exports["crp_notify"]:AddDefault(med, "info", "Signos vitales", "Tensión y temperatura completadas.")
        end
        if isElement(pac) then
            exports["crp_notify"]:AddDefault(pac, "info", "Signos vitales", "Revisión de signos vitales finalizada.")
        end
    end, VITALS_TEMP_MS, 1, medico, paciente)
end

local function beginVitalsTension(medico, paciente)
    if not isElement(medico) or not isElement(paciente) then
        return
    end

    setPedAnimation(paciente, false)
    placePatientInFrontOfMedic(medico, paciente, VITALS_TENSION_DIST)
    setElementFrozen(paciente, true)
    toggleAllControls(paciente, false, true, true)

    setRcpDefibrillator(paciente, false)
    setRcpTermometro(paciente, false)
    setRcpTensiometro(paciente, true)
    setElementData(paciente, "panelInteractivo:vitalsArm", true, true)
    triggerClientEvent(root, "panelInteractivo:vitalsArm", resourceRoot, paciente, true)

    local nombre = cleanPlayerName(paciente)
    medicMe(medico, "le toma la tensión arterial a " .. nombre .. ".")

    local guardTimer = setTimer(function(p)
        if not isElement(p) or not vitalsSessions[p] then
            return
        end
        setElementFrozen(p, true)
        setPedAnimation(p, false)
    end, 300, 0, paciente)

    startVitalsProgress(medico, VITALS_TENSION_MS, "Tomando tensión...")
    startVitalsProgress(paciente, VITALS_TENSION_MS, "Midiendo tensión arterial...")

    local endTimer = setTimer(function(med, pac)
        beginVitalsTemperature(med, pac)
    end, VITALS_TENSION_MS, 1, medico, paciente)

    vitalsSessions[paciente] = {
        medic = medico,
        phase = "tension",
        timer = endTimer,
        guardTimer = guardTimer,
    }
end

--- Tras el desfibrilador: levantar, tensión (brazo) → temperatura (termómetro).
local function startPostRcpVitalsCheck(medico, paciente)
    if not isElement(medico) or not isElement(paciente) then
        return
    end
    clearVitalsSession(paciente)

    if getElementData(paciente, "muerto") then
        triggerEvent("reanimarEfectivo", root, medico, paciente, true)
    end

    exports["crp_notify"]:AddDefault(medico, "info", "Reanimación", "RCP completada. Iniciando signos vitales...")
    exports["crp_notify"]:AddDefault(paciente, "info", "Reanimación", "Has sido reanimado. El médico revisará tu tensión y temperatura.")

    setTimer(function(med, pac)
        if not isElement(med) or not isElement(pac) then
            return
        end
        beginVitalsTension(med, pac)
    end, 2100, 1, medico, paciente)
end

--- FX cliente: efecto de pantalla al paciente + sonido 3D a quienes estén cerca.
local function setRcpClientFx(paciente, enabled)
    if not isElement(paciente) then
        return
    end
    if enabled then
        triggerClientEvent(paciente, "panelInteractivo:rcpPatientFx", paciente, true)
        triggerClientEvent(root, "panelInteractivo:rcpAmbient", resourceRoot, paciente, true)
    else
        triggerClientEvent(paciente, "panelInteractivo:rcpPatientFx", paciente, false)
        triggerClientEvent(root, "panelInteractivo:rcpAmbient", resourceRoot, paciente, false)
    end
end

--- Ejes MTA: rotZ 0 mira al norte (+Y). Forward = (-sin, cos), Right = (cos, sin).
local function getPatientAxes(rz)
    local r = math.rad(tonumber(rz) or 0)
    local headX, headY = -math.sin(r), math.cos(r) -- adelante (hacia donde "mira" el ped)
    local perpX, perpY = math.cos(r), math.sin(r) -- derecha
    return headX, headY, perpX, perpY
end

local function localToWorld(px, py, pz, rz, offsetX, offsetY, offsetZ)
    local headX, headY, perpX, perpY = getPatientAxes(rz)
    return
        px + perpX * (offsetX or 0) + headX * (offsetY or 0),
        py + perpY * (offsetX or 0) + headY * (offsetY or 0),
        pz + (offsetZ or 0)
end

local function worldToLocal(px, py, pz, rz, wx, wy, wz)
    local headX, headY, perpX, perpY = getPatientAxes(rz)
    local dx, dy = wx - px, wy - py
    return
        dx * perpX + dy * perpY, -- lateral
        dx * headX + dy * headY, -- adelante
        wz - pz
end

--- Ángulo Z para que un ped mire hacia (tx,ty) desde (sx,sy) — convención MTA.
local function findRotation(sx, sy, tx, ty)
    local rot = -math.deg(math.atan2(tx - sx, ty - sy))
    if rot < 0 then
        rot = rot + 360
    end
    return rot
end

local function normalizeAngle(a)
    a = tonumber(a) or 0
    while a > 180 do a = a - 360 end
    while a < -180 do a = a + 360 end
    return a
end

local function resolveTargetPlayer(player, arg)
    if arg and tonumber(arg) then
        local target, _ = exports.players:getFromName(player, arg)
        if target and isElement(target) and getElementType(target) == "player" then
            return target
        end
    end

    local best, bestDist = nil, 4
    local px, py, pz = getElementPosition(player)
    for _, plr in ipairs(getElementsByType("player")) do
        if plr ~= player and getElementData(plr, "muerto") then
            local tx, ty, tz = getElementPosition(plr)
            local dist = getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz)
            if dist < bestDist then
                bestDist = dist
                best = plr
            end
        end
    end
    return best
end

--- Para simulación: ID, o cualquier jugador cercano (no solo muertos).
local function resolveSimTarget(player, arg)
    if arg and tonumber(arg) then
        local target = exports.players:getFromName(player, arg)
        if target and isElement(target) and getElementType(target) == "player" and target ~= player then
            return target
        end
    end

    local best, bestDist = nil, 5
    local px, py, pz = getElementPosition(player)
    for _, plr in ipairs(getElementsByType("player")) do
        if plr ~= player then
            local tx, ty, tz = getElementPosition(plr)
            local dist = getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz)
            if dist < bestDist then
                bestDist = dist
                best = plr
            end
        end
    end
    return best
end

local function canUseRcpTools(player)
    return exports.factions:isPlayerInFaction(player, 2)
        or getElementData(player, "account:gmduty") == true
end

local function applyPatientFloorAnim(paciente)
    if not isElement(paciente) then
        return
    end
    setPedAnimation(paciente, RCP_PATIENT_BLOCK, RCP_PATIENT_ANIM, -1, true, false, false, false)
end

local function applyMedicCprAnim(medico, duration)
    if not isElement(medico) then
        return
    end
    duration = tonumber(duration) or -1
    -- updatePosition=false: la anim no empuja la posición del médico
    setPedAnimation(medico, RCP_MEDIC_BLOCK, RCP_MEDIC_ANIM, duration, true, false, false, false)
end

local placeMedicForRCP

--- Calcula rotación world del médico según cfg.
local function computeMedicRotation(medico, paciente, cfg)
    cfg = cfg or RCP_PLACE
    local px, py = getElementPosition(paciente)
    local mx, my = getElementPosition(medico)
    local _, _, prz = getElementRotation(paciente)

    local rotX = tonumber(cfg.rotX) or 0
    local rotY = tonumber(cfg.rotY) or 0
    local rotZ = tonumber(cfg.rotZ) or 0

    local finalZ
    if cfg.faceTarget then
        finalZ = findRotation(mx, my, px, py) + rotZ
    else
        finalZ = (tonumber(prz) or 0) + rotZ
    end
    return rotX, rotY, finalZ
end

local function clearMedicRotLock(medico)
    if isElement(medico) and getElementType(medico) == "player" then
        triggerClientEvent(medico, "panelInteractivo:rcpRotLock", medico, false)
    end
end

local function applyMedicRotation(medico, paciente, cfg)
    if not isElement(medico) or not isElement(paciente) then
        return
    end
    local rotX, rotY, finalZ = computeMedicRotation(medico, paciente, cfg)
    setElementRotation(medico, rotX, rotY, finalZ, "default", true)
    if type(setPedRotation) == "function" then
        setPedRotation(medico, finalZ)
    end
    -- La anim CPR pisa la rot en servidor: el cliente la reafirma post-anim
    if getElementType(medico) == "player" then
        triggerClientEvent(medico, "panelInteractivo:rcpRotLock", medico, rotX, rotY, finalZ)
    end
    return rotX, rotY, finalZ
end

local function snapshotRcpPlace()
    return {
        offsetX = tonumber(RCP_PLACE.offsetX) or 0,
        offsetY = tonumber(RCP_PLACE.offsetY) or 0,
        offsetZ = tonumber(RCP_PLACE.offsetZ) or 0,
        rotX = tonumber(RCP_PLACE.rotX) or 0,
        rotY = tonumber(RCP_PLACE.rotY) or 0,
        rotZ = tonumber(RCP_PLACE.rotZ) or 0,
        faceTarget = RCP_PLACE.faceTarget == true,
        autoSide = RCP_PLACE.autoSide == true,
    }
end

local function stopRcpSim(medico, restorePatient)
    local session = rcpSimByMedic[medico]
    if not session then
        return false
    end
    if isTimer(session.guardTimer) then
        killTimer(session.guardTimer)
    end
    rcpSimByMedic[medico] = nil

    if isElement(medico) then
        setPedAnimation(medico, false)
        setElementFrozen(medico, false)
        toggleAllControls(medico, true, true, true)
        clearMedicRotLock(medico)
        triggerClientEvent(medico, "panelInteractivo:rcpSimClose", medico)
    end

    if isElement(session.target) and not session.isDummy then
        setRcpDefibrillator(session.target, false)
        setRcpClientFx(session.target, false)
    end

    if restorePatient ~= false and isElement(session.target) then
        if session.isDummy then
            destroyElement(session.target)
        else
            setPedAnimation(session.target, false)
            setElementFrozen(session.target, false)
        end
    elseif session.isDummy and isElement(session.target) then
        destroyElement(session.target)
    end
    return true
end

local function startRcpSim(medico, paciente, isDummy)
    stopRcpSim(medico, true)

    -- Simulacro: control manual exacto desde el panel
    RCP_PLACE.autoSide = false
    if RCP_PLACE.faceTarget == nil then
        RCP_PLACE.faceTarget = false
    end

    placeMedicForRCP(medico, paciente, RCP_PLACE)
    setElementFrozen(medico, true)
    -- Mantener mouse/UI; bloquear movimiento GTA
    toggleAllControls(medico, false, true, false)
    if not isDummy then
        setElementFrozen(paciente, true)
        setRcpDefibrillator(paciente, true)
        setRcpClientFx(paciente, true)
    end

    applyPatientFloorAnim(paciente)
    applyMedicCprAnim(medico, -1)

    local guardTimer = setTimer(function(med, pac)
        if not isElement(med) or not rcpSimByMedic[med] then
            return
        end
        -- getPedAnimation es solo cliente: aquí solo reafirmamos la rotación
        if isElement(pac) then
            applyMedicRotation(med, pac, snapshotRcpPlace())
        end
    end, 500, 0, medico, paciente)

    rcpSimByMedic[medico] = {
        target = paciente,
        isDummy = isDummy == true,
        guardTimer = guardTimer,
    }

    triggerClientEvent(medico, "panelInteractivo:rcpSimOpen", medico, snapshotRcpPlace())
    outputChatBox("#00E5FF[RCP SIM]#FFFFFF Panel abierto a la derecha. ESC o Cerrar para salir.", medico, 255, 255, 255, true)
end

placeMedicForRCP = function(medico, paciente, cfg)
    cfg = cfg or RCP_PLACE
    if not isElement(medico) or not isElement(paciente) then
        return
    end

    local px, py, pz = getElementPosition(paciente)
    local _, _, rz = getElementRotation(paciente)
    local mx0, my0 = getElementPosition(medico)

    local offsetX = tonumber(cfg.offsetX) or 0
    local offsetY = tonumber(cfg.offsetY) or 0
    local offsetZ = tonumber(cfg.offsetZ) or 0

    if cfg.autoSide == true then
        local headX, headY, perpX, perpY = getPatientAxes(rz)
        local probeX = px + perpX * offsetX + headX * offsetY
        local probeY = py + perpY * offsetX + headY * offsetY
        local relX = mx0 - probeX
        local relY = my0 - probeY
        if relX * perpX + relY * perpY < 0 then
            offsetX = -offsetX
        end
    end

    local medX, medY, medZ = localToWorld(px, py, pz, rz, offsetX, offsetY, offsetZ)

    -- Descongelar un instante para que pos/rot peguen bien con la anim
    local wasFrozen = isElementFrozen(medico)
    if wasFrozen then
        setElementFrozen(medico, false)
    end

    setElementPosition(medico, medX, medY, medZ)
    setElementInterior(medico, getElementInterior(paciente))
    setElementDimension(medico, getElementDimension(paciente))

    -- Anim primero, rotación después (la anim pisa rot si va al revés)
    applyMedicCprAnim(medico, -1)
    applyMedicRotation(medico, paciente, cfg)

    if wasFrozen then
        setElementFrozen(medico, true)
    end

    -- Reaplicar rot un frame después: setPedAnimation a veces la resetea
    setTimer(function(med, pac, c)
        if isElement(med) and isElement(pac) then
            applyMedicRotation(med, pac, c)
        end
    end, 80, 1, medico, paciente, {
        rotX = tonumber(cfg.rotX) or 0,
        rotY = tonumber(cfg.rotY) or 0,
        rotZ = tonumber(cfg.rotZ) or 0,
        faceTarget = cfg.faceTarget and true or false,
    })

    return medX, medY, medZ
end

local function clearRcpSession(medico)
    local session = rcpSessions[medico]
    if not session then
        return
    end
    if isTimer(session.guardTimer) then
        killTimer(session.guardTimer)
    end
    if isTimer(session.endTimer) then
        killTimer(session.endTimer)
    end
    rcpSessions[medico] = nil
end

local function stopRcpSession(medico, doRevive, paciente)
    if not isElement(medico) then
        return
    end

    local session = rcpSessions[medico]
    local target = paciente
    if (not isElement(target)) and session then
        target = session.target
    end

    clearRcpSession(medico)
    setPedAnimation(medico, false)
    setElementFrozen(medico, false)
    toggleAllControls(medico, true, true, true)
    setElementData(medico, "panelInteractivo:rcpActive", false, true)
    clearMedicRotLock(medico)
    setRcpDefibrillator(target, false)
    setRcpClientFx(target, false)

    triggerClientEvent(medico, "panelInteractivo:terminarRCP", medico)

    -- Tras desfibrilador: levantar, frente al médico, tensiómetro + pose de brazo.
    if doRevive and isElement(target) then
        startPostRcpVitalsCheck(medico, target)
    end
end

local function clearPendingRcpPay(paciente)
    if not paciente then
        return
    end
    pendingRcpPay[paciente] = nil
    if isElement(paciente) then
        removeElementData(paciente, "panelInteractivo:awaitingRcp")
    end
end

local function startPaidRcp(medico, paciente)
    if not isElement(medico) or not isElement(paciente) then
        return false
    end
    if not getElementData(paciente, "muerto") then
        exports["crp_notify"]:AddDefault(medico, "error", "Reanimación", "El paciente ya no necesita reanimación.")
        return false
    end
    if getDistanceBetweenElements(medico, paciente) > 8 then
        exports["crp_notify"]:AddDefault(medico, "error", "Reanimación", "Estás demasiado lejos del paciente para iniciar la RCP.")
        return false
    end
    if rcpSessions[medico] or getElementData(medico, "panelInteractivo:rcpActive") then
        return false
    end

    clearRcpSession(medico)
    placeMedicForRCP(medico, paciente)

    setElementFrozen(medico, true)
    toggleAllControls(medico, false, true, true)
    setElementData(medico, "panelInteractivo:rcpActive", true, true)
    applyPatientFloorAnim(paciente)
    applyMedicCprAnim(medico, RCP_DURATION_MS)
    setRcpDefibrillator(paciente, true)
    setRcpClientFx(paciente, true)
    triggerClientEvent(medico, "panelInteractivo:iniciarRCP", medico)
    exports["crp_notify"]:AddDefault(medico, "info", "RCP en curso", "El paciente aceptó. Realizando RCP...")
    exports["crp_notify"]:AddDefault(paciente, "info", "RCP en curso", "El médico está realizando la reanimación.")

    local guardTimer = setTimer(function(med, pac)
        if not isElement(med) or not getElementData(med, "panelInteractivo:rcpActive") then
            return
        end
        setElementFrozen(med, true)
        applyMedicCprAnim(med, -1)
        if isElement(pac) and getElementData(pac, "muerto") then
            applyPatientFloorAnim(pac)
        end
    end, 350, 0, medico, paciente)

    local endTimer = setTimer(function(med, pac)
        stopRcpSession(med, true, pac)
    end, RCP_DURATION_MS, 1, medico, paciente)

    rcpSessions[medico] = {
        target = paciente,
        guardTimer = guardTimer,
        endTimer = endTimer,
        paid = true,
    }
    return true
end

getDistanceBetweenElements = function(a, b)
    if not (isElement(a) and isElement(b)) then
        return 9999
    end
    local ax, ay, az = getElementPosition(a)
    local bx, by, bz = getElementPosition(b)
    return getDistanceBetweenPoints3D(ax, ay, az, bx, by, bz)
end

addEvent("panelInteractivo:requestReanimar", true)
addEventHandler("panelInteractivo:requestReanimar", resourceRoot,
    function(target)
        local player = client
        if not isElement(player) or getElementType(player) ~= "player" then
            return
        end

        if not isElement(target) or getElementType(target) ~= "player" then
            return
        end

        if player == target then
            exports["crp_notify"]:AddDefault(player, "error", "Informacion", "No te puedes reanimar a ti mismo")
            return
        end

        if not exports.factions:isPlayerInFaction(player, 2) then
            return
        end

        local dutyValue = getElementData(player, "dutyS")
        if not (dutyValue == true or dutyValue == 1 or dutyValue == "1") then
            exports["crp_notify"]:AddDefault(player, "error", "Informacion", "Debes estar en duty medico para reanimar.")
            return
        end

        if getDistanceBetweenElements(player, target) > 5 then
            exports["crp_notify"]:AddDefault(player, "error", "Informacion", "Estas muy lejos del jugador")
            return
        end

        if not getElementData(target, "muerto") then
            outputChatBox("El jugador no necesita una reanimacion.", player, 255, 0, 0)
            return
        end
        if getElementData(target, "desmayoPorHambre") == true then
            outputChatBox("Usa el botón Suero para desmayo por hambre/sed.", player, 255, 255, 0)
            return
        end

        local characterID = exports.players:getCharacterID(target)
        if not characterID then
            exports["crp_notify"]:AddDefault(player, "error", "Informacion", "No se pudo obtener el Character ID del jugador.")
            return
        end

        local result = exports.sql:query_assoc_single("SELECT hoursPlayed FROM characters WHERE characterID = ?", characterID)
        local horas = tonumber(result and result.hoursPlayed or 0)

        -- Mantener misma logica actual de PanelSura.
        if horas > 5 then
            triggerEvent("reanimarEfectivo", root, player, target, true)
            exports["crp_notify"]:AddDefault(player, "info", "Reanimacion automatica", "El jugador tiene menos de 10h, fue reanimado gratuitamente.")
            exports["crp_notify"]:AddDefault(target, "info", "Fuiste reanimado", "Un medico te reanimo sin costo por ser nuevo.")
            return
        end

        local pacienteID = tostring(getElementData(target, "playerid") or "")
        if pacienteID == "" then
            exports["crp_notify"]:AddDefault(player, "error", "Informacion", "No se pudo identificar al paciente.")
            return
        end

        local unitReanimar = math.floor(precioReanimar / 3)
        local remReanimar = precioReanimar - (unitReanimar * 3)
        local seleccionados = {
            { id = 0, nombre = "Maniobras de reanimación cardiopulmonar", precio = unitReanimar, cantidad = 1 },
            { id = 0, nombre = "Recuperación de pulso", precio = unitReanimar, cantidad = 1 },
            { id = 0, nombre = "Estabilización inicial", precio = unitReanimar + remReanimar, cantidad = 1 }
        }
        local descripcion = "Procedimiento de RCP para recuperar signos vitales."

        -- Evitar doble factura / RCP en curso
        if pendingRcpPay[target] then
            exports["crp_notify"]:AddDefault(player, "error", "Reanimación", "El paciente ya tiene una factura de reanimación pendiente.")
            return
        end
        if rcpSessions[player] or getElementData(player, "panelInteractivo:rcpActive") then
            exports["crp_notify"]:AddDefault(player, "error", "Reanimación", "Ya tienes una RCP en curso.")
            return
        end

        -- 1) Factura primero → el paciente acepta o rechaza
        local ok = exports.crp_billing:enviarFacturaReanimacion(player, target, seleccionados, descripcion, precioReanimar)
        if not ok then
            outputChatBox("No se pudo enviar la factura al paciente.", player, 255, 0, 0)
            return
        end

        pendingRcpPay[target] = { medico = player }
        setElementData(target, "panelInteractivo:awaitingRcp", true, false)
        exports["crp_notify"]:AddDefault(player, "info", "Factura enviada", "Espera a que el paciente acepte o rechace la reanimación.")
        exports["crp_notify"]:AddDefault(target, "info", "Factura recibida", "Acepta la factura para que el médico inicie la RCP, o recházala.")
    end
)

-- Paciente aceptó/pagó → iniciar RCP (PanelSura no revive si awaitingRcp está activo).
addEventHandler("facturaPagada", root, function(medico, paciente, monto, servicios)
    local pending = pendingRcpPay[paciente]
    if not pending then
        return
    end
    if isElement(pending.medico) and isElement(medico) and pending.medico ~= medico then
        return
    end
    clearPendingRcpPay(paciente)
    local med = pending.medico
    if not isElement(med) then
        med = medico
    end
    if not startPaidRcp(med, paciente) then
        -- Ya pagó: si no se pudo iniciar RCP, revivir igual
        if isElement(paciente) and getElementData(paciente, "muerto") and isElement(med) then
            triggerEvent("reanimarEfectivo", root, med, paciente, true)
        end
    end
end)

addEventHandler("billing:paid", root, function(emisor, paciente, total, servicios, brand)
    -- Respaldo si facturaPagada no llega; startPaidRcp es idempotente vía rcpSessions.
    local pending = pendingRcpPay[paciente]
    if not pending then
        return
    end
    if brand and brand ~= "sura" then
        return
    end
    clearPendingRcpPay(paciente)
    local med = pending.medico
    if not isElement(med) then
        med = emisor
    end
    if not startPaidRcp(med, paciente) then
        if isElement(paciente) and getElementData(paciente, "muerto") and isElement(med) then
            triggerEvent("reanimarEfectivo", root, med, paciente, true)
        end
    end
end)

addEventHandler("billing:rejected", root, function(emisor, paciente, brand)
    local pending = pendingRcpPay[paciente]
    if not pending then
        return
    end
    clearPendingRcpPay(paciente)
    local med = pending.medico
    if isElement(med) then
        exports["crp_notify"]:AddDefault(med, "error", "Reanimación", "El paciente rechazó la factura. No se inició la RCP.")
    elseif isElement(emisor) then
        exports["crp_notify"]:AddDefault(emisor, "error", "Reanimación", "El paciente rechazó la factura. No se inició la RCP.")
    end
end)

addCommandHandler("getrcpoffset", function(player, _, arg)
    if not canUseRcpTools(player) then
        outputChatBox("Solo médicos o staff pueden usar este comando.", player, 255, 80, 80)
        return
    end

    local session = rcpSimByMedic[player]
    local target = (session and session.target) or resolveSimTarget(player, arg) or resolveTargetPlayer(player, arg)
    if not target or not isElement(target) then
        outputChatBox("Uso: colócate donde quieras el RCP y escribe /getrcpoffset [id paciente]", player, 255, 200, 80)
        return
    end

    local px, py, pz = getElementPosition(target)
    local _, _, trz = getElementRotation(target)
    local mx, my, mz = getElementPosition(player)
    local mrx, mry, mrz = getElementRotation(player)

    local offsetX, offsetY, offsetZ = worldToLocal(px, py, pz, trz, mx, my, mz)
    local faceAngle = findRotation(mx, my, px, py)
    local rotZExtra = normalizeAngle(mrz - (tonumber(trz) or 0))
    local rotZFace = normalizeAngle(mrz - faceAngle)

    outputChatBox("——— Copia esto en RCP_PLACE (server.lua) ———", player, 0, 220, 255)
    outputChatBox(string.format("offsetX = %.2f,  -- lateral (+der / -izq)", offsetX), player, 255, 255, 255)
    outputChatBox(string.format("offsetY = %.2f,  -- adelante (+mirada / -atrás)", offsetY), player, 255, 255, 255)
    outputChatBox(string.format("offsetZ = %.2f,  -- altura", offsetZ), player, 255, 255, 255)
    outputChatBox(string.format("rotX = %.1f, rotY = %.1f, rotZ = %.1f,  -- rotZ relativo al paciente", mrx, mry, rotZExtra), player, 255, 255, 255)
    outputChatBox(string.format("-- si faceTarget=true usa rotZ=%.1f (extra sobre mirada)", rotZFace), player, 180, 220, 255)
    outputChatBox("faceTarget = false, autoSide = false,", player, 255, 255, 255)
end)

local function refreshSimPlacement(player)
    local session = rcpSimByMedic[player]
    if not session or not isElement(session.target) then
        return false
    end
    local cfg = snapshotRcpPlace()
    -- Forzar valores exactos del panel (sin autoSide forzoso)
    cfg.autoSide = RCP_PLACE.autoSide == true
    cfg.faceTarget = RCP_PLACE.faceTarget == true
    placeMedicForRCP(player, session.target, cfg)
    return true
end

addEvent("panelInteractivo:rcpSimSet", true)
addEventHandler("panelInteractivo:rcpSimSet", resourceRoot, function(cfg)
    local player = client
    if not isElement(player) or not canUseRcpTools(player) then
        return
    end
    if not rcpSimByMedic[player] then
        return
    end
    if type(cfg) ~= "table" then
        return
    end

    if cfg.offsetX ~= nil then RCP_PLACE.offsetX = tonumber(cfg.offsetX) or RCP_PLACE.offsetX end
    if cfg.offsetY ~= nil then RCP_PLACE.offsetY = tonumber(cfg.offsetY) or RCP_PLACE.offsetY end
    if cfg.offsetZ ~= nil then RCP_PLACE.offsetZ = tonumber(cfg.offsetZ) or RCP_PLACE.offsetZ end
    if cfg.rotX ~= nil then RCP_PLACE.rotX = tonumber(cfg.rotX) or RCP_PLACE.rotX end
    if cfg.rotY ~= nil then RCP_PLACE.rotY = tonumber(cfg.rotY) or RCP_PLACE.rotY end
    if cfg.rotZ ~= nil then RCP_PLACE.rotZ = tonumber(cfg.rotZ) or RCP_PLACE.rotZ end
    if cfg.faceTarget ~= nil then RCP_PLACE.faceTarget = cfg.faceTarget and true or false end
    if cfg.autoSide ~= nil then RCP_PLACE.autoSide = cfg.autoSide and true or false end

    refreshSimPlacement(player)
    triggerClientEvent(player, "panelInteractivo:rcpSimSync", player, snapshotRcpPlace())
end)

addEvent("panelInteractivo:rcpSimStop", true)
addEventHandler("panelInteractivo:rcpSimStop", resourceRoot, function()
    local player = client
    if not isElement(player) or not canUseRcpTools(player) then
        return
    end
    if stopRcpSim(player, true) then
        outputChatBox("#00E5FF[RCP SIM]#FFFFFF Simulación detenida.", player, 255, 255, 255, true)
    end
end)

addEvent("panelInteractivo:rcpSimCopy", true)
addEventHandler("panelInteractivo:rcpSimCopy", resourceRoot, function()
    local player = client
    if not isElement(player) or not canUseRcpTools(player) then
        return
    end
    outputChatBox("——— Copia esto en RCP_PLACE (server.lua) ———", player, 0, 220, 255)
    outputChatBox(string.format("offsetX = %.2f,", RCP_PLACE.offsetX), player, 255, 255, 255)
    outputChatBox(string.format("offsetY = %.2f,", RCP_PLACE.offsetY), player, 255, 255, 255)
    outputChatBox(string.format("offsetZ = %.2f,", RCP_PLACE.offsetZ), player, 255, 255, 255)
    outputChatBox(string.format("rotX = %.1f, rotY = %.1f, rotZ = %.1f,", RCP_PLACE.rotX, RCP_PLACE.rotY, RCP_PLACE.rotZ), player, 255, 255, 255)
    outputChatBox(string.format("faceTarget = %s, autoSide = %s,", tostring(RCP_PLACE.faceTarget ~= false), tostring(RCP_PLACE.autoSide == true)), player, 255, 255, 255)
end)

addCommandHandler("rcpsim", function(player, _, arg)
    if not canUseRcpTools(player) then
        outputChatBox("Solo médicos o staff pueden usar este comando.", player, 255, 80, 80)
        return
    end

    arg = arg and tostring(arg):lower() or ""
    if arg == "ped" or arg == "solo" or arg == "dummy" then
        local x, y, z = getElementPosition(player)
        local _, _, rz = getElementRotation(player)
        local ped = createPed(0, x + 0.8, y, z)
        if not isElement(ped) then
            outputChatBox("No se pudo crear el ped de prueba.", player, 255, 80, 80)
            return
        end
        setElementInterior(ped, getElementInterior(player))
        setElementDimension(ped, getElementDimension(player))
        setElementRotation(ped, 0, 0, rz)
        setElementFrozen(ped, true)
        startRcpSim(player, ped, true)
        return
    end

    local target = resolveSimTarget(player, arg)
    if not target then
        outputChatBox("Uso: /rcpsim [id]  |  /rcpsim ped  (solo, sin jugador)", player, 255, 200, 80)
        return
    end

    startRcpSim(player, target, false)
end)

addCommandHandler("rcpprobar", function(player, _, arg)
    executeCommandHandler("rcpsim", player, arg or "")
end)

addCommandHandler("rcpstop", function(player)
    if not canUseRcpTools(player) then
        return
    end
    if stopRcpSim(player, true) then
        outputChatBox("#00E5FF[RCP SIM]#FFFFFF Simulación detenida.", player, 255, 255, 255, true)
    else
        outputChatBox("No hay simulación RCP activa.", player, 255, 200, 80)
    end
end)


-- MONTARSE (piggyback) — como gorra de crp_accesorios:
-- objeto mount → crp_attach al bone del carrier → ped sigue el mount en cliente
-- ============================================================
local mountByRider = {}   -- rider -> carrier
local mountByCarrier = {} -- carrier -> rider
local mountObjects = {}   -- rider -> object
local MOUNT_MODEL = 1271
local softSyncTimer = nil

local function clearMountFlags(player)
    if not isElement(player) then
        return
    end
    removeElementData(player, "panelInteractivo:isMounted")
    removeElementData(player, "panelInteractivo:hasRider")
    removeElementData(player, "panelInteractivo:mountPartner")
    removeElementData(player, "panelInteractivo:mountOffset")
    removeElementData(player, "panelInteractivo:mountCarrierPID")
    removeElementData(player, "panelInteractivo:mountObject")
end

local function getPlayerPid(player)
    return tonumber(getElementData(player, "playerid")) or tonumber(getElementData(player, "dbid"))
end

local function crpAttachReady()
    local r = getResourceFromName("crp_attach")
    return r and getResourceState(r) == "running" and exports.crp_attach and exports.crp_attach.attach
end

local function destroyMountObject(rider)
    local mount = mountObjects[rider]
    mountObjects[rider] = nil
    if isElement(mount) then
        if crpAttachReady() and exports.crp_attach.isAttached and exports.crp_attach:isAttached(mount) then
            pcall(function()
                exports.crp_attach:detach(mount)
            end)
        end
        if isElementAttached(mount) then
            detachElements(mount)
        end
        destroyElement(mount)
    end
end

local function restoreRiderControls(rider)
    if not isElement(rider) then
        return
    end
    setElementFrozen(rider, false)
    setPedGravity(rider, 0.008)
    setElementCollisionsEnabled(rider, true)
    setPedAnimation(rider, false)
    toggleAllControls(rider, true, true, true)
end

local function lockRiderControls(rider)
    if not isElement(rider) then
        return
    end
    setElementFrozen(rider, false)
    toggleAllControls(rider, false, true, false)
    toggleControl(rider, "chatbox", true)
    toggleControl(rider, "radar", true)
    setPedAnimation(rider, false)
    setElementCollisionsEnabled(rider, false)
    setPedGravity(rider, 0)
end

local function refreshSoftSyncTimer()
    local any = next(mountByRider) ~= nil
    if any and not isTimer(softSyncTimer) then
        -- Solo dim/int/gravedad. NO setElementPosition: pelea con el follow del cliente y hace brincar la cámara del rider.
        softSyncTimer = setTimer(function()
            for rider, carrier in pairs(mountByRider) do
                if isElement(rider) and isElement(carrier) then
                    setElementInterior(rider, getElementInterior(carrier))
                    setElementDimension(rider, getElementDimension(carrier))
                    setPedGravity(rider, 0)
                    setElementCollisionsEnabled(rider, false)
                    setElementVelocity(rider, 0, 0, 0)
                end
            end
        end, 500, 0)
    elseif not any and isTimer(softSyncTimer) then
        killTimer(softSyncTimer)
        softSyncTimer = nil
    end
end

local function stopMount(rider, silent)
    local carrier = mountByRider[rider]
    if carrier and mountByCarrier[carrier] == rider then
        mountByCarrier[carrier] = nil
    end
    mountByRider[rider] = nil

    if isElement(rider) then
        if isElementAttached(rider) then
            detachElements(rider)
        end
        destroyMountObject(rider)
        restoreRiderControls(rider)
        clearMountFlags(rider)
        if not silent then
            outputChatBox("Te bajaste de la espalda.", rider, 180, 220, 180)
        end
    else
        destroyMountObject(rider)
    end

    if isElement(carrier) then
        clearMountFlags(carrier)
        if not silent then
            outputChatBox((isElement(rider) and getPlayerName(rider):gsub("_", " ") or "Alguien") .. " se bajó de tu espalda.", carrier, 180, 220, 180)
        end
    end
    refreshSoftSyncTimer()
end

local function canStartMount(rider, carrier)
    if not isElement(rider) or not isElement(carrier) then
        return false, "Jugador inválido."
    end
    if rider == carrier then
        return false, "No puedes montarte a ti mismo."
    end
    if getElementType(rider) ~= "player" or getElementType(carrier) ~= "player" then
        return false, "Solo puedes montarte en jugadores."
    end
    if not crpAttachReady() then
        return false, "Sistema de attach (crp_attach) no está disponible."
    end
    if getDistanceBetweenElements(rider, carrier) > (MontarmeConfig.maxDistance or 3.5) then
        return false, "Estás demasiado lejos."
    end
    if getElementInterior(rider) ~= getElementInterior(carrier)
        or getElementDimension(rider) ~= getElementDimension(carrier) then
        return false, "No están en el mismo lugar."
    end
    if getElementData(rider, "muerto") or isPedDead(rider) then
        return false, "No puedes montarte estando herido."
    end
    if getElementData(carrier, "muerto") or isPedDead(carrier) then
        return false, "Esa persona no puede cargarte ahora."
    end
    if isPedInVehicle(rider) or isPedInVehicle(carrier) then
        return false, "Ninguno puede estar en un vehículo."
    end
    if mountByRider[rider] or getElementData(rider, "panelInteractivo:isMounted") then
        return false, "Ya estás montado. Usa /bajarme."
    end
    if mountByCarrier[rider] or getElementData(rider, "panelInteractivo:hasRider") then
        return false, "No puedes montarte mientras llevas a alguien encima."
    end
    if mountByRider[carrier] or getElementData(carrier, "panelInteractivo:isMounted") then
        return false, "Esa persona ya va montada en alguien."
    end
    if mountByCarrier[carrier] or getElementData(carrier, "panelInteractivo:hasRider") then
        return false, "Esa persona ya tiene a alguien montado."
    end
    if mountByRider[carrier] == rider or mountByCarrier[rider] == carrier then
        return false, "No pueden montarse el uno al otro."
    end
    if getElementData(rider, "panelInteractivo:isCarrying") or getElementData(carrier, "panelInteractivo:isCarrying") then
        return false, "No disponible mientras alguien está siendo cargado."
    end
    local carrierPid = getPlayerPid(carrier)
    if not carrierPid then
        return false, "No se pudo identificar al jugador."
    end
    return true
end

local function startMount(rider, carrier)
    local ok, reason = canStartMount(rider, carrier)
    if not ok then
        outputChatBox(reason or "No se pudo montar.", rider, 255, 80, 80)
        return false
    end

    local off = MontarmeConfig.getAttach and MontarmeConfig.getAttach() or (MontarmeConfig.attach or {})
    local bone = tonumber(off.bone) or 3
    local ax = tonumber(off.x) or 0
    local ay = tonumber(off.y) or 0
    local az = tonumber(off.z) or 0
    local rx = tonumber(off.rx) or 0
    local ry = tonumber(off.ry) or 0
    local rz = tonumber(off.rz) or 0

    if isElementAttached(rider) then
        detachElements(rider)
    end
    destroyMountObject(rider)

    local cx, cy, cz = getElementPosition(carrier)
    local mount = createObject(MOUNT_MODEL, cx, cy, cz)
    if not isElement(mount) then
        outputChatBox("No se pudo crear el punto de montaje.", rider, 255, 80, 80)
        return false
    end

    setElementCollisionsEnabled(mount, false)
    setElementAlpha(mount, 0)
    if type(setObjectScale) == "function" then
        setObjectScale(mount, 0.01)
    end
    setElementInterior(mount, getElementInterior(carrier))
    setElementDimension(mount, getElementDimension(carrier))

    -- Igual que una gorra: el objeto sigue el bone/animación vía crp_attach.
    local attached = exports.crp_attach:attach(mount, carrier, bone, ax, ay, az, rx, ry, rz)
    if not attached then
        destroyElement(mount)
        outputChatBox("No se pudo attachar al bone (crp_attach).", rider, 255, 80, 80)
        return false
    end

    mountObjects[rider] = mount
    lockRiderControls(rider)
    mountByRider[rider] = carrier
    mountByCarrier[carrier] = rider

    setElementInterior(rider, getElementInterior(carrier))
    setElementDimension(rider, getElementDimension(carrier))

    setElementData(rider, "panelInteractivo:isMounted", true, true)
    setElementData(carrier, "panelInteractivo:hasRider", true, true)
    setElementData(rider, "panelInteractivo:mountPartner", getPlayerName(carrier), true)
    setElementData(carrier, "panelInteractivo:mountPartner", getPlayerName(rider), true)
    setElementData(rider, "panelInteractivo:mountCarrierPID", getPlayerPid(carrier), true)
    setElementData(rider, "panelInteractivo:mountObject", mount, true)
    setElementData(rider, "panelInteractivo:mountOffset", {
        x = ax, y = ay, z = az, rx = rx, ry = ry, rz = rz, bone = bone,
    }, true)

    setElementCollisionsEnabled(rider, false)
    setPedGravity(rider, 0)
    setElementFrozen(rider, false)
    refreshSoftSyncTimer()

    outputChatBox("Te montaste en la espalda de " .. getPlayerName(carrier):gsub("_", " ") .. ". /bajarme para bajar.", rider, 120, 220, 160)
    outputChatBox(getPlayerName(rider):gsub("_", " ") .. " se montó en tu espalda.", carrier, 120, 220, 160)
    return true
end

addEvent("panelInteractivo:updateMountOffset", true)
addEventHandler("panelInteractivo:updateMountOffset", resourceRoot, function(x, y, z, rx, ry, rz)
    local player = client
    if not isElement(player) or not mountByRider[player] then
        return
    end

    x = math.max(-2, math.min(2, tonumber(x) or 0))
    y = math.max(-2, math.min(2, tonumber(y) or 0))
    z = math.max(-1, math.min(2.5, tonumber(z) or 0))
    rx = math.max(-180, math.min(180, tonumber(rx) or 0))
    ry = math.max(-180, math.min(180, tonumber(ry) or 0))
    rz = math.max(-180, math.min(180, tonumber(rz) or 0))

    setElementCollisionsEnabled(player, false)
    setPedGravity(player, 0)
    setElementFrozen(player, false)

    local mount = mountObjects[player]
    if isElement(mount) and crpAttachReady() then
        pcall(function()
            exports.crp_attach:setPositionOffset(mount, x, y, z)
            exports.crp_attach:setRotationOffset(mount, rx, ry, rz)
        end)
    end

    local bone = tonumber((MontarmeConfig.getAttach and MontarmeConfig.getAttach().bone)
        or (MontarmeConfig.attach and MontarmeConfig.attach.bone) or 3) or 3
    setElementData(player, "panelInteractivo:mountOffset", {
        x = x, y = y, z = z, rx = rx, ry = ry, rz = rz, bone = bone,
    }, true)

    -- Mantener runtime alineado con lo ajustado (el .lua se actualiza al pegar el export).
    if MontarmeConfig and MontarmeConfig.attach then
        MontarmeConfig.attach.x = x
        MontarmeConfig.attach.y = y
        MontarmeConfig.attach.z = z
        MontarmeConfig.attach.rx = rx
        MontarmeConfig.attach.ry = ry
        MontarmeConfig.attach.rz = rz
        MontarmeConfig.attach.bone = bone
    end
end)

addEvent("panelInteractivo:requestMontarme", true)
addEventHandler("panelInteractivo:requestMontarme", resourceRoot, function(target)
    local player = client
    if not isElement(player) then
        return
    end
    startMount(player, target)
end)

addEvent("panelInteractivo:requestBajarme", true)
addEventHandler("panelInteractivo:requestBajarme", resourceRoot, function()
    local player = client
    if not isElement(player) then
        return
    end
    if not mountByRider[player] then
        outputChatBox("No estás montado en nadie.", player, 255, 100, 100)
        return
    end
    stopMount(player, false)
end)

local function resolveNearbyPlayer(player, arg, maxDist)
    maxDist = maxDist or (MontarmeConfig.maxDistance or 3.5)
    if arg and tostring(arg) ~= "" then
        local target = exports.players and exports.players.getFromName and select(1, exports.players:getFromName(player, arg))
        if isElement(target) and getElementType(target) == "player" then
            return target
        end
    end

    local best, bestDist = nil, maxDist
    local px, py, pz = getElementPosition(player)
    for _, plr in ipairs(getElementsByType("player")) do
        if plr ~= player then
            local tx, ty, tz = getElementPosition(plr)
            local dist = getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz)
            if dist < bestDist then
                bestDist = dist
                best = plr
            end
        end
    end
    return best
end

addCommandHandler("montarme", function(player, _, arg)
    local target = resolveNearbyPlayer(player, arg)
    if not target then
        outputChatBox("Uso: /montarme [id] — o mira cerca a alguien.", player, 255, 200, 80)
        return
    end
    startMount(player, target)
end)

addCommandHandler("bajarme", function(player)
    if not mountByRider[player] then
        outputChatBox("No estás montado en nadie.", player, 255, 100, 100)
        return
    end
    stopMount(player, false)
end)

addEventHandler("onPlayerQuit", root, function()
    if mountByRider[source] then
        stopMount(source, true)
    end
    local rider = mountByCarrier[source]
    if rider then
        stopMount(rider, true)
    end
end)

addEventHandler("onPlayerWasted", root, function()
    if mountByRider[source] then
        stopMount(source, true)
    end
    local rider = mountByCarrier[source]
    if rider then
        stopMount(rider, true)
    end
end)

addEventHandler("onVehicleStartEnter", root, function(player)
    if mountByRider[player] then
        stopMount(player, false)
    end
    local rider = mountByCarrier[player]
    if rider then
        stopMount(rider, false)
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for rider in pairs(mountByRider) do
        stopMount(rider, true)
    end
end)

