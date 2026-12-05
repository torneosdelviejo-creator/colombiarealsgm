--[[
  RCP sim — panel DX de ajuste de offsets/rotación.
  Eventos: panelInteractivo:rcpSimOpen / rcpSimClose / rcpSimSync
]]

addEvent("panelInteractivo:iniciarRCP", true)
addEvent("panelInteractivo:terminarRCP", true)
addEvent("sura_iniciarRCP", true)
addEvent("sura_terminarRCP", true)

addEvent("panelInteractivo:rcpSimOpen", true)
addEvent("panelInteractivo:rcpSimClose", true)
addEvent("panelInteractivo:rcpSimSync", true)
addEvent("panelInteractivo:rcpRotLock", true)
addEvent("panelInteractivo:rcpPatientFx", true)
addEvent("panelInteractivo:rcpAmbient", true)

--[[
  La anim medic/cpr pisa setElementRotation en servidor.
  onClientPedsProcessed corre DESPUÉS de la anim → aquí sí queda la rotación.
]]
local rcpRotLock = nil -- { rx, ry, rz }

addEventHandler("onClientPedsProcessed", root, function()
    if not rcpRotLock then
        return
    end
    local rx, ry, rz = rcpRotLock.rx, rcpRotLock.ry, rcpRotLock.rz
    setElementRotation(localPlayer, rx, ry, rz, "default", true)
    if type(setPedRotation) == "function" then
        setPedRotation(localPlayer, rz)
    end
end)

addEventHandler("panelInteractivo:rcpRotLock", root, function(rx, ry, rz)
    if rx == false or rx == nil then
        rcpRotLock = nil
        return
    end
    rcpRotLock = {
        rx = tonumber(rx) or 0,
        ry = tonumber(ry) or 0,
        rz = tonumber(rz) or 0,
    }
end)

addEventHandler("panelInteractivo:terminarRCP", root, function()
    rcpRotLock = nil
end)

addEventHandler("panelInteractivo:rcpSimClose", root, function()
    rcpRotLock = nil
end)

---------------------------------------------------------------------------
-- FX paciente + sonido 3D. Aclara la visión de muerte (fuegos_c) vía rcp:visionClear
---------------------------------------------------------------------------
local DEFIB_SOUND_FILE = "sound_desfibrillator.mp3"
local DEFIB_MAX_DIST = 28
local DEFIB_MIN_DIST = 4
-- MP3 ~3s: pito 0–2s, golpe en el segundo 2. Flash visual = golpe.
local DEFIB_SHOCK_MS = 2000
local DEFIB_REPLAY_MS = 5000
local DEFIB_FLASH_MS = 450
local DEFIB_CLEAR_PER_SHOCK = { 0.42, 0.88 }

local patientFx = {
    active = false,
    startTick = 0,
    flashUntil = 0,
    nextShockAt = 0,
    shockIndex = 0,
    visionClear = 0,
    bound = false,
}

local ambient = {
    sound = nil,
    patient = nil,
    replayTimer = nil,
}

local function pushVisionToDeadUI()
    setElementData(localPlayer, "rcp:visionClear", patientFx.visionClear, false)
    setElementData(localPlayer, "rcp:flashUntil", patientFx.flashUntil, false)
    setElementData(localPlayer, "rcp:flashDur", DEFIB_FLASH_MS, false)
end

local function clearVisionFromDeadUI()
    patientFx.visionClear = 0
    patientFx.flashUntil = 0
    setElementData(localPlayer, "rcp:visionClear", 0, false)
    setElementData(localPlayer, "rcp:flashUntil", 0, false)
end

local function destroyAmbientSound()
    if isTimer(ambient.replayTimer) then
        killTimer(ambient.replayTimer)
    end
    ambient.replayTimer = nil
    if isElement(ambient.sound) then
        destroyElement(ambient.sound)
    end
    ambient.sound = nil
    ambient.patient = nil
end

local function playDefibAtPatient(paciente)
    if not isElement(paciente) then
        return
    end
    local x, y, z = getElementPosition(paciente)
    local px, py, pz = getElementPosition(localPlayer)
    local dist = getDistanceBetweenPoints3D(x, y, z, px, py, pz)
    if dist > DEFIB_MAX_DIST + 5 then
        return
    end
    if getElementDimension(paciente) ~= getElementDimension(localPlayer) then
        return
    end
    if getElementInterior(paciente) ~= getElementInterior(localPlayer) then
        return
    end

    if isElement(ambient.sound) then
        destroyElement(ambient.sound)
    end

    local snd = playSound3D(DEFIB_SOUND_FILE, x, y, z, false)
    if not snd then
        return
    end
    setSoundMaxDistance(snd, DEFIB_MAX_DIST)
    setSoundMinDistance(snd, DEFIB_MIN_DIST)
    setSoundVolume(snd, 1.0)
    attachElements(snd, paciente)
    ambient.sound = snd
    ambient.patient = paciente
end

local function startAmbientDefib(paciente)
    destroyAmbientSound()
    if not isElement(paciente) then
        return
    end
    ambient.patient = paciente
    playDefibAtPatient(paciente)
    ambient.replayTimer = setTimer(function(pac)
        if isElement(pac) and ambient.patient == pac then
            playDefibAtPatient(pac)
        end
    end, DEFIB_REPLAY_MS, 1, paciente)
end

local function triggerShockFlash()
    patientFx.flashUntil = getTickCount() + DEFIB_FLASH_MS
    local idx = math.min(patientFx.shockIndex, #DEFIB_CLEAR_PER_SHOCK)
    patientFx.visionClear = DEFIB_CLEAR_PER_SHOCK[idx] or patientFx.visionClear
    pushVisionToDeadUI()
end

local function drawPatientRcpFx()
    if not patientFx.active then
        return
    end

    local now = getTickCount()
    local elapsed = now - patientFx.startTick
    local sw, sh = guiGetScreenSize()

    if patientFx.nextShockAt > 0 and now >= patientFx.nextShockAt then
        patientFx.shockIndex = patientFx.shockIndex + 1
        triggerShockFlash()
        if patientFx.shockIndex == 1 then
            patientFx.nextShockAt = patientFx.startTick + DEFIB_REPLAY_MS + DEFIB_SHOCK_MS
        else
            patientFx.nextShockAt = 0
        end
    end

    -- Durante el pito, un poco de claridad anticipada
    if patientFx.shockIndex == 0 and elapsed < DEFIB_SHOCK_MS then
        local charge = elapsed / DEFIB_SHOCK_MS
        local pending = (DEFIB_CLEAR_PER_SHOCK[1] or 0.4) * 0.25 * charge
        if pending > patientFx.visionClear then
            patientFx.visionClear = pending
            setElementData(localPlayer, "rcp:visionClear", patientFx.visionClear, false)
        end
    elseif patientFx.shockIndex == 1 then
        local t2 = patientFx.startTick + DEFIB_REPLAY_MS
        if now >= t2 and now < t2 + DEFIB_SHOCK_MS then
            local charge = (now - t2) / DEFIB_SHOCK_MS
            local base = DEFIB_CLEAR_PER_SHOCK[1] or 0.42
            local goal = DEFIB_CLEAR_PER_SHOCK[2] or 0.88
            local pending = base + (goal - base) * 0.2 * charge
            if pending > patientFx.visionClear then
                patientFx.visionClear = pending
                setElementData(localPlayer, "rcp:visionClear", patientFx.visionClear, false)
            end
        end
    end

    local pulse = (math.sin(elapsed / 350) + 1) * 0.5
    dxDrawText("DESFIBRILACIÓN EN CURSO", 0, sh * 0.16, sw, sh * 0.16 + 28,
        tocolor(255, 220, 220, 160 + pulse * 80), 1.2, "default-bold", "center", "center", false, false, false)
end

local function stopPatientFx()
    if patientFx.bound then
        removeEventHandler("onClientRender", root, drawPatientRcpFx)
        patientFx.bound = false
    end
    patientFx.active = false
    patientFx.nextShockAt = 0
    clearVisionFromDeadUI()
end

local function startPatientFx()
    if patientFx.bound then
        removeEventHandler("onClientRender", root, drawPatientRcpFx)
        patientFx.bound = false
    end
    patientFx.active = true
    patientFx.startTick = getTickCount()
    patientFx.shockIndex = 0
    patientFx.visionClear = 0.05
    patientFx.nextShockAt = patientFx.startTick + DEFIB_SHOCK_MS
    patientFx.flashUntil = 0
    pushVisionToDeadUI()
    if not patientFx.bound then
        addEventHandler("onClientRender", root, drawPatientRcpFx, true, "high-5")
        patientFx.bound = true
    end
end

addEventHandler("panelInteractivo:rcpPatientFx", root, function(enabled)
    if enabled then
        startPatientFx()
    else
        stopPatientFx()
    end
end)

addEventHandler("panelInteractivo:rcpAmbient", root, function(paciente, enabled)
    if enabled then
        startAmbientDefib(paciente)
    else
        if ambient.patient == paciente or not isElement(paciente) then
            destroyAmbientSound()
        end
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    stopPatientFx()
    destroyAmbientSound()
end)

---------------------------------------------------------------------------
-- Pose de brazo post-RCP (tensiómetro) — mismos huesos que apuntar BASE_BONES
---------------------------------------------------------------------------
local VITALS_ARM_BONES = {
    [22] = { 0, -90, 0 },
    [23] = { 0, -15, 0 },
    [24] = { 90, 0, 0 },
}

local vitalsArmPlayers = {}
local vitalsArmCount = 0
local vitalsArmHandler = false

local function applyVitalsArmBones(player)
    if not isElement(player) or not isElementStreamedIn(player) then
        return
    end
    for bone, rot in pairs(VITALS_ARM_BONES) do
        setElementBoneRotation(player, bone, rot[1], rot[2], rot[3])
    end
    if type(updateElementRpHAnim) == "function" then
        updateElementRpHAnim(player)
    end
end

local function onPedsProcessedVitalsArm()
    for player in pairs(vitalsArmPlayers) do
        if isElement(player) then
            applyVitalsArmBones(player)
        else
            vitalsArmPlayers[player] = nil
            vitalsArmCount = math.max(0, vitalsArmCount - 1)
        end
    end
end

local function refreshVitalsArmHandler()
    if vitalsArmCount > 0 and not vitalsArmHandler then
        vitalsArmHandler = true
        addEventHandler("onClientPedsProcessed", root, onPedsProcessedVitalsArm, false, "high")
    elseif vitalsArmCount <= 0 and vitalsArmHandler then
        vitalsArmHandler = false
        removeEventHandler("onClientPedsProcessed", root, onPedsProcessedVitalsArm)
    end
end

local function setVitalsArmPlayer(player, enabled)
    if not isElement(player) then
        return
    end
    if enabled then
        if not vitalsArmPlayers[player] then
            vitalsArmPlayers[player] = true
            vitalsArmCount = vitalsArmCount + 1
        end
    else
        if vitalsArmPlayers[player] then
            vitalsArmPlayers[player] = nil
            vitalsArmCount = math.max(0, vitalsArmCount - 1)
        end
    end
    refreshVitalsArmHandler()
end

addEvent("panelInteractivo:vitalsArm", true)
addEventHandler("panelInteractivo:vitalsArm", root, function(paciente, enabled)
    if not isElement(paciente) then
        return
    end
    setVitalsArmPlayer(paciente, enabled == true)
end)

addEventHandler("onClientElementDataChange", root, function(dataName)
    if dataName ~= "panelInteractivo:vitalsArm" or getElementType(source) ~= "player" then
        return
    end
    setVitalsArmPlayer(source, getElementData(source, "panelInteractivo:vitalsArm") == true)
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "player" and getElementData(source, "panelInteractivo:vitalsArm") then
        setVitalsArmPlayer(source, true)
    end
end)

addEventHandler("onClientElementStreamOut", root, function()
    if vitalsArmPlayers[source] then
        setVitalsArmPlayer(source, false)
    end
end)

addEventHandler("onClientPlayerQuit", root, function()
    if vitalsArmPlayers[source] then
        setVitalsArmPlayer(source, false)
    end
end)

local sx, sy = guiGetScreenSize()
local scale = math.min(math.max(sy / 1080, 0.75), 1.15)

local function S(v)
    return math.floor(v * scale + 0.5)
end

local ACCENT = { 225, 29, 46 }
local PANEL_BG = { 14, 16, 20 }
local ROW_BG = { 24, 28, 36 }
local MUTED = { 140, 150, 165 }
local INK = { 235, 240, 245 }

local simUI = {
    open = false,
    cfg = {
        offsetX = 0, offsetY = 0, offsetZ = 0,
        rotX = 0, rotY = 0, rotZ = 0,
        faceTarget = false,
        autoSide = false,
    },
    stepPos = 0.05,
    stepRot = 5,
    hit = {},
    holdBtn = nil,
    holdTick = 0,
    holdDelay = 280,
    holdRepeat = 90,
    sendPending = false,
}

local PANEL_W = S(320)
local PANEL_H = S(410)
local PANEL_X = sx - PANEL_W - S(24)
local PANEL_Y = (sy - PANEL_H) / 2

local function col(rgb, a)
    return tocolor(rgb[1], rgb[2], rgb[3], a or 255)
end

local function round2(n)
    return math.floor(n * 100 + 0.5) / 100
end

local function round1(n)
    return math.floor(n * 10 + 0.5) / 10
end

local function inside(x, y, w, h, cx, cy)
    return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

local function pushHit(id, x, y, w, h, meta)
    simUI.hit[id] = { x = x, y = y, w = w, h = h, meta = meta }
end

local function sendCfg()
    -- Evitar flood: un solo envío por tick corto
    if simUI.sendPending then
        return
    end
    simUI.sendPending = true
    setTimer(function()
        simUI.sendPending = false
        if not simUI.open then
            return
        end
        triggerServerEvent("panelInteractivo:rcpSimSet", resourceRoot, {
            offsetX = simUI.cfg.offsetX,
            offsetY = simUI.cfg.offsetY,
            offsetZ = simUI.cfg.offsetZ,
            rotX = simUI.cfg.rotX,
            rotY = simUI.cfg.rotY,
            rotZ = simUI.cfg.rotZ,
            faceTarget = simUI.cfg.faceTarget == true,
            autoSide = simUI.cfg.autoSide == true,
        })
    end, 40, 1)
end

local function nudge(key, delta)
    local v = tonumber(simUI.cfg[key]) or 0
    if key:sub(1, 3) == "rot" then
        v = round1(v + delta)
    else
        v = round2(v + delta)
    end
    simUI.cfg[key] = v
    sendCfg()
end

local function drawBtn(id, x, y, w, h, label, kind)
    local hovered = false
    if isCursorShowing() then
        local cx, cy = getCursorPosition()
        if cx then
            cx, cy = cx * sx, cy * sy
            hovered = inside(x, y, w, h, cx, cy)
        end
    end

    local bg = ROW_BG
    if kind == "accent" then
        bg = ACCENT
    elseif kind == "danger" then
        bg = { 160, 40, 50 }
    elseif kind == "ok" then
        bg = { 30, 120, 70 }
    end

    local a = hovered and 255 or 220
    dxDrawRectangle(x, y, w, h, col(bg, a), true)
    if hovered and kind ~= "accent" and kind ~= "danger" and kind ~= "ok" then
        dxDrawRectangle(x, y, w, h, tocolor(255, 255, 255, 18), true)
    end
    dxDrawText(label, x, y, x + w, y + h, col(INK, 255), 1, "default-bold", "center", "center", true, false, true)
    pushHit(id, x, y, w, h)
end

local function drawRow(label, key, y, isRot)
    local rowH = S(34)
    local pad = S(14)
    local x = PANEL_X + pad
    local w = PANEL_W - pad * 2

    dxDrawRectangle(x, y, w, rowH, col(ROW_BG, 230), true)
    dxDrawText(label, x + S(10), y, x + S(90), y + rowH, col(MUTED, 255), 1, "default", "left", "center", true, false, true)

    local btnW = S(28)
    local valW = S(72)
    local right = x + w - S(8)
    local plusX = right - btnW
    local valX = plusX - valW - S(4)
    local minusX = valX - btnW - S(4)

    drawBtn("m_" .. key, minusX, y + S(3), btnW, rowH - S(6), "−")
    local fmt = isRot and "%.1f" or "%.2f"
    dxDrawText(string.format(fmt, tonumber(simUI.cfg[key]) or 0), valX, y, valX + valW, y + rowH, col(INK, 255), 1, "default-bold", "center", "center", true, false, true)
    drawBtn("p_" .. key, plusX, y + S(3), btnW, rowH - S(6), "+")

    pushHit("m_" .. key, minusX, y + S(3), btnW, rowH - S(6), { key = key, dir = -1, rot = isRot })
    pushHit("p_" .. key, plusX, y + S(3), btnW, rowH - S(6), { key = key, dir = 1, rot = isRot })
end

local function drawToggle(id, x, y, w, h, label, on)
    local bg = on and { 40, 110, 70 } or ROW_BG
    dxDrawRectangle(x, y, w, h, col(bg, 235), true)
    dxDrawText(label .. (on and "  ON" or "  OFF"), x, y, x + w, y + h, col(INK, 255), 1, "default", "center", "center", true, false, true)
    pushHit(id, x, y, w, h)
end

local function renderSimPanel()
    if not simUI.open then
        return
    end

    simUI.hit = {}
    sx, sy = guiGetScreenSize()
    PANEL_W = S(320)
    PANEL_H = S(420)
    PANEL_X = sx - PANEL_W - S(24)
    PANEL_Y = math.max(S(20), (sy - PANEL_H) / 2)

    -- backdrop soft
    dxDrawRectangle(PANEL_X - S(2), PANEL_Y - S(2), PANEL_W + S(4), PANEL_H + S(4), tocolor(0, 0, 0, 120), true)
    dxDrawRectangle(PANEL_X, PANEL_Y, PANEL_W, PANEL_H, col(PANEL_BG, 245), true)
    dxDrawRectangle(PANEL_X, PANEL_Y, PANEL_W, S(4), col(ACCENT, 255), true)

    dxDrawText("AJUSTE RCP", PANEL_X + S(14), PANEL_Y + S(12), PANEL_X + PANEL_W - S(14), PANEL_Y + S(36),
        col(INK, 255), 1, "default-bold", "left", "center", true, false, true)
    dxDrawText("X=lado  Y=adelante  Z=altura  |  RotZ vs paciente", PANEL_X + S(14), PANEL_Y + S(34), PANEL_X + PANEL_W - S(14), PANEL_Y + S(52),
        col(MUTED, 255), 1, "default", "left", "center", true, false, true)

    local y = PANEL_Y + S(62)
    drawRow("X lado", "offsetX", y, false)
    y = y + S(40)
    drawRow("Y adelante", "offsetY", y, false)
    y = y + S(40)
    drawRow("Z altura", "offsetZ", y, false)
    y = y + S(46)
    drawRow("Rot X", "rotX", y, true)
    y = y + S(40)
    drawRow("Rot Y", "rotY", y, true)
    y = y + S(40)
    drawRow("Rot Z", "rotZ", y, true)

    y = y + S(48)
    local pad = S(14)
    local tw = (PANEL_W - pad * 2 - S(8)) / 2
    drawToggle("tog_face", PANEL_X + pad, y, tw, S(30), "Mirar", simUI.cfg.faceTarget)
    drawToggle("tog_side", PANEL_X + pad + tw + S(8), y, tw, S(30), "Auto lado", simUI.cfg.autoSide)

    y = y + S(40)
    dxDrawText(
        string.format("Paso pos %.2f  |  rot %.0f°", simUI.stepPos, simUI.stepRot),
        PANEL_X + pad, y, PANEL_X + PANEL_W - pad, y + S(22),
        col(MUTED, 255), 1, "default", "left", "center", true, false, true
    )
    drawBtn("step_pos", PANEL_X + PANEL_W - pad - S(70), y, S(32), S(22), "±P")
    drawBtn("step_rot", PANEL_X + PANEL_W - pad - S(34), y, S(32), S(22), "±R")

    y = y + S(34)
    local bw = (PANEL_W - pad * 2 - S(8)) / 2
    drawBtn("btn_copy", PANEL_X + pad, y, bw, S(34), "Copiar", "ok")
    drawBtn("btn_reset", PANEL_X + pad + bw + S(8), y, bw, S(34), "Reset")

    y = y + S(42)
    drawBtn("btn_close", PANEL_X + pad, y, PANEL_W - pad * 2, S(36), "Cerrar simulacro", "danger")
end

local function applyHit(id)
    if not id then
        return
    end

    if id == "btn_close" then
        triggerServerEvent("panelInteractivo:rcpSimStop", resourceRoot)
        return
    end
    if id == "btn_copy" then
        triggerServerEvent("panelInteractivo:rcpSimCopy", resourceRoot)
        return
    end
    if id == "btn_reset" then
        simUI.cfg.offsetX, simUI.cfg.offsetY, simUI.cfg.offsetZ = 0, 0, 0
        simUI.cfg.rotX, simUI.cfg.rotY, simUI.cfg.rotZ = 0, 0, 0
        sendCfg()
        return
    end
    if id == "tog_face" then
        simUI.cfg.faceTarget = not simUI.cfg.faceTarget
        sendCfg()
        return
    end
    if id == "tog_side" then
        simUI.cfg.autoSide = not simUI.cfg.autoSide
        sendCfg()
        return
    end
    if id == "step_pos" then
        if simUI.stepPos < 0.04 then
            simUI.stepPos = 0.05
        elseif simUI.stepPos < 0.09 then
            simUI.stepPos = 0.10
        elseif simUI.stepPos < 0.24 then
            simUI.stepPos = 0.25
        else
            simUI.stepPos = 0.02
        end
        return
    end
    if id == "step_rot" then
        if simUI.stepRot < 3 then
            simUI.stepRot = 5
        elseif simUI.stepRot < 8 then
            simUI.stepRot = 15
        elseif simUI.stepRot < 20 then
            simUI.stepRot = 45
        else
            simUI.stepRot = 1
        end
        return
    end

    local zone = simUI.hit[id]
    local meta = zone and zone.meta
    if meta and meta.key then
        local step = meta.rot and simUI.stepRot or simUI.stepPos
        nudge(meta.key, meta.dir * step)
    end
end

local function hitTest(cx, cy)
    for id, z in pairs(simUI.hit) do
        if inside(z.x, z.y, z.w, z.h, cx, cy) then
            return id
        end
    end
    return nil
end

local function openSimUI(cfg)
    if type(cfg) == "table" then
        for k, v in pairs(cfg) do
            simUI.cfg[k] = v
        end
    end
    simUI.open = true
    showCursor(true)
end

local renderBound = false
local holdPreRenderAttached = false

local function onSimHoldPreRender()
    if not simUI.open or not simUI.holdBtn then
        return
    end
    if simUI.holdBtn:sub(1, 2) ~= "m_" and simUI.holdBtn:sub(1, 2) ~= "p_" then
        return
    end
    local now = getTickCount()
    if now - simUI.holdTick < simUI.holdDelay then
        return
    end
    if not simUI._lastRep or now - simUI._lastRep >= simUI.holdRepeat then
        simUI._lastRep = now
        applyHit(simUI.holdBtn)
    end
end

local function syncSimHoldPreRender()
    local need = simUI.open and simUI.holdBtn
        and (simUI.holdBtn:sub(1, 2) == "m_" or simUI.holdBtn:sub(1, 2) == "p_")
    if need and not holdPreRenderAttached then
        addEventHandler("onClientPreRender", root, onSimHoldPreRender)
        holdPreRenderAttached = true
    elseif not need and holdPreRenderAttached then
        removeEventHandler("onClientPreRender", root, onSimHoldPreRender)
        holdPreRenderAttached = false
    end
end

local function bindRender(state)
    if state and not renderBound then
        addEventHandler("onClientRender", root, renderSimPanel, true, "low-5")
        renderBound = true
    elseif not state and renderBound then
        removeEventHandler("onClientRender", root, renderSimPanel)
        renderBound = false
    end
end

local function closeSimUI()
    simUI.open = false
    simUI.holdBtn = nil
    simUI._lastRep = nil
    bindRender(false)
    syncSimHoldPreRender()
    showCursor(false)
end

addEventHandler("panelInteractivo:rcpSimOpen", root, function(cfg)
    openSimUI(cfg)
    bindRender(true)
end)

addEventHandler("panelInteractivo:rcpSimClose", root, function()
    closeSimUI()
end)

addEventHandler("panelInteractivo:rcpSimSync", root, function(cfg)
    -- No pisar valores mientras el usuario mantiene +/- 
    if simUI.holdBtn then
        return
    end
    if type(cfg) == "table" then
        for k, v in pairs(cfg) do
            simUI.cfg[k] = v
        end
    end
end)

addEventHandler("onClientClick", root, function(btn, state)
    if not simUI.open or btn ~= "left" then
        return
    end
    local cx, cy = getCursorPosition()
    if not cx then
        return
    end
    cx, cy = cx * sx, cy * sy

    if state == "down" then
        local id = hitTest(cx, cy)
        if id then
            simUI.holdBtn = id
            simUI.holdTick = getTickCount()
            simUI._lastRep = getTickCount()
            applyHit(id)
            cancelEvent()
        end
    else
        simUI.holdBtn = nil
    end
    syncSimHoldPreRender()
end, true)

addEventHandler("onClientKey", root, function(key, press)
    if not press or not simUI.open then
        return
    end
    if key == "escape" then
        triggerServerEvent("panelInteractivo:rcpSimStop", resourceRoot)
        cancelEvent()
    end
end)
