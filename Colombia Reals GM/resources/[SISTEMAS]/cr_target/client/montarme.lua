--[[ Cliente — montarse como gorra (crp_attach):
     Orden crítico en onClientPedsProcessed:
       1) high+60: mover rider al bone del carrier + aplicar pose de huesos
       2) normal:  crp_attach / barber colocan accesorios sobre ese ped ya listo
     Si movemos DESPUÉS, gorras/barba "brincan" un frame.
]]

local flatBones = MontarmeConfig and MontarmeConfig.getFlatBones and MontarmeConfig.getFlatBones() or {}
local handlerActive = false

local getBoneMatrix = getElementBoneMatrix

local function refreshDefaultAttach()
    if MontarmeConfig and MontarmeConfig.getAttach then
        return MontarmeConfig.getAttach()
    end
    local a = (MontarmeConfig and MontarmeConfig.attach) or {}
    return {
        bone = tonumber(a.bone) or 3,
        x = tonumber(a.x) or 0,
        y = tonumber(a.y) or 0,
        z = tonumber(a.z) or 0,
        rx = tonumber(a.rx) or 0,
        ry = tonumber(a.ry) or 0,
        rz = tonumber(a.rz) or 0,
    }
end

local DEFAULT_ATTACH = refreshDefaultAttach()

local edit = {
    open = false,
    x = DEFAULT_ATTACH.x,
    y = DEFAULT_ATTACH.y,
    z = DEFAULT_ATTACH.z,
    rx = DEFAULT_ATTACH.rx,
    ry = DEFAULT_ATTACH.ry,
    rz = DEFAULT_ATTACH.rz,
    dragging = nil,
    copyFlash = 0,
    lastSync = 0,
    rotMat = nil,
    rotKey = "",
}

local PANEL_W, PANEL_H = 340, 420
local ROW_H = 36
local COL = {
    bg = tocolor(16, 18, 26, 240),
    header = tocolor(28, 32, 44, 250),
    row = tocolor(30, 34, 46, 220),
    text = tocolor(255, 255, 255, 255),
    dim = tocolor(180, 185, 195, 230),
    value = tocolor(120, 210, 255, 255),
    track = tocolor(20, 22, 30, 240),
    fill = tocolor(70, 150, 240, 255),
    btn = tocolor(42, 46, 58, 240),
    btnHover = tocolor(55, 120, 200, 240),
    btnOk = tocolor(55, 130, 75, 245),
}

local SLIDERS = {
    { key = "x",  label = "X (lateral)",     min = -1.5, max = 1.5,  step = 0.01 },
    { key = "y",  label = "Y (adelante/atrás)", min = -1.5, max = 1.5, step = 0.01 },
    { key = "z",  label = "Z (altura)",      min = -0.5, max = 2.0,  step = 0.01 },
    { key = "rx", label = "Rot X",           min = -180, max = 180,  step = 0.5 },
    { key = "ry", label = "Rot Y",           min = -180, max = 180,  step = 0.5 },
    { key = "rz", label = "Rot Z",           min = -180, max = 180,  step = 0.5 },
}

local function roundN(n, step)
    step = step or 0.01
    return math.floor(n / step + 0.5) * step
end

local function clamp(v, a, b)
    if v < a then return a end
    if v > b then return b end
    return v
end

local function isCursorIn(x, y, w, h)
    if not isCursorShowing() then return false end
    local cx, cy = getCursorPosition()
    if not cx then return false end
    local sw, sh = guiGetScreenSize()
    cx, cy = cx * sw, cy * sh
    return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

local function drawShadowText(text, x1, y1, x2, y2, color, scale, font, ax, ay)
    dxDrawText(text, x1 + 1, y1 + 1, x2 + 1, y2 + 1, tocolor(0, 0, 0, 200), scale, font, ax, ay, false, false, true)
    dxDrawText(text, x1, y1, x2, y2, color, scale, font, ax, ay, false, false, true)
end

local function isLocalMounted()
    return getElementData(localPlayer, "panelInteractivo:isMounted") == true
end

local function crpAttachReady()
    local r = getResourceFromName("crp_attach")
    return r and getResourceState(r) == "running" and exports.crp_attach and exports.crp_attach.setPositionOffset
end

local function findPlayerByPid(pid)
    pid = tonumber(pid)
    if not pid then
        return nil
    end
    for _, p in ipairs(getElementsByType("player")) do
        local id = tonumber(getElementData(p, "playerid")) or tonumber(getElementData(p, "dbid"))
        if id == pid then
            return p
        end
    end
    return nil
end

local function getCarrier(ped)
    return findPlayerByPid(getElementData(ped, "panelInteractivo:mountCarrierPID"))
end

local function getMountObject(ped)
    local mount = getElementData(ped, "panelInteractivo:mountObject")
    if isElement(mount) then
        return mount
    end
    return nil
end

local function getOffsetsForPed(ped)
    if ped == localPlayer and edit.open then
        return edit.x, edit.y, edit.z, edit.rx, edit.ry, edit.rz
    end
    local off = getElementData(ped, "panelInteractivo:mountOffset")
    if type(off) == "table" then
        return tonumber(off.x) or 0,
            tonumber(off.y) or 0,
            tonumber(off.z) or 0,
            tonumber(off.rx) or 0,
            tonumber(off.ry) or 0,
            tonumber(off.rz) or 0
    end
    local a = refreshDefaultAttach()
    return a.x, a.y, a.z, a.rx, a.ry, a.rz
end

local function applyBonesToPed(ped)
    if not isElement(ped) then
        return
    end
    for boneId, rot in pairs(flatBones) do
        setElementBoneRotation(ped, boneId, rot[1], rot[2], rot[3])
    end
    updateElementRpHAnim(ped)
end

-- Posición: bone del carrier (como gorra). Rotación: yaw del carrier + offsets (sin espejo).
local function placePedOnCarrierBone(ped)
    local carrier = getCarrier(ped)
    if not isElement(carrier) or carrier == ped then
        return false
    end
    -- Si el carrier también va montado (sobre todo en este ped), perseguirse el hueso los lanza.
    if getElementData(carrier, "panelInteractivo:isMounted") == true then
        return false
    end
    if getCarrier(carrier) == ped then
        return false
    end

    local ox, oy, oz, orx, ory, orz = getOffsetsForPed(ped)
    local boneId = tonumber((getElementData(ped, "panelInteractivo:mountOffset") or {}).bone)
        or tonumber((MontarmeConfig.attach and MontarmeConfig.attach.bone) or 3)
        or 3

    local boneMat = getBoneMatrix(carrier, boneId)
    if not boneMat then
        return false
    end

    local bM1X, bM1Y, bM1Z = boneMat[1][1], boneMat[1][2], boneMat[1][3]
    local bM2X, bM2Y, bM2Z = boneMat[2][1], boneMat[2][2], boneMat[2][3]
    local bM3X, bM3Y, bM3Z = boneMat[3][1], boneMat[3][2], boneMat[3][3]
    local bM4X, bM4Y, bM4Z = boneMat[4][1], boneMat[4][2], boneMat[4][3]

    -- Solo posición desde el bone (sigue caminar/anim). Misma fórmula que crp_attach.
    local px = oz * bM1X + oy * bM2X - ox * bM3X + bM4X
    local py = oz * bM1Y + oy * bM2Y - ox * bM3Y + bM4Y
    local pz = oz * bM1Z + oy * bM2Z - ox * bM3Z + bM4Z

    setElementPosition(ped, px, py, pz, true)

    -- Yaw del carrier (como crp_basurero_pasajero): evita el giro espejado del euler de la matriz.
    local _, _, crz = getElementRotation(carrier)
    setElementRotation(ped, orx, ory, (crz + orz) % 360, "default", true)

    setElementInterior(ped, getElementInterior(carrier))
    setElementDimension(ped, getElementDimension(carrier))
    setElementCollisionsEnabled(ped, false)
    setElementVelocity(ped, 0, 0, 0)
    if type(setElementAngularVelocity) == "function" then
        setElementAngularVelocity(ped, 0, 0, 0)
    end
    return true
end

local cameraOnCarrier = false

local function setRiderCamera(enabled)
    if enabled then
        local carrier = getCarrier(localPlayer)
        if isElement(carrier) then
            setCameraTarget(carrier)
            cameraOnCarrier = true
            return
        end
    end
    if cameraOnCarrier then
        setCameraTarget(localPlayer)
        cameraOnCarrier = false
    end
end

local function applyMountedVisual(ped)
    placePedOnCarrierBone(ped)
    applyBonesToPed(ped)
    -- La cámara del rider sigue al carrier: si sigue al ped montado, brinca (bone vs sync).
    if ped == localPlayer and isLocalMounted() then
        if not cameraOnCarrier then
            setRiderCamera(true)
        end
    end
end

local function applyEditorOffsetsLive()
    local mount = getMountObject(localPlayer)
    if isElement(mount) and crpAttachReady() then
        exports.crp_attach:setPositionOffset(mount, edit.x, edit.y, edit.z)
        exports.crp_attach:setRotationOffset(mount, edit.rx, edit.ry, edit.rz)
    end
    edit.rotMat = nil
    edit.rotKey = ""
end

local function applyLocalOffsetsLive()
    if not isLocalMounted() then
        return
    end
    applyEditorOffsetsLive()
    applyMountedVisual(localPlayer)
end

local function syncOffsetsToServer(force)
    if not isLocalMounted() then
        return
    end
    local now = getTickCount()
    if not force and (now - edit.lastSync) < 50 then
        return
    end
    edit.lastSync = now
    triggerServerEvent(
        "panelInteractivo:updateMountOffset",
        resourceRoot,
        edit.x, edit.y, edit.z, edit.rx, edit.ry, edit.rz
    )
end

local function loadOffsetsFromAttach()
    DEFAULT_ATTACH = refreshDefaultAttach()
    edit.rotMat = nil
    edit.rotKey = ""

    local off = getElementData(localPlayer, "panelInteractivo:mountOffset")
    if type(off) == "table" then
        edit.x = roundN(tonumber(off.x) or DEFAULT_ATTACH.x, 0.01)
        edit.y = roundN(tonumber(off.y) or DEFAULT_ATTACH.y, 0.01)
        edit.z = roundN(tonumber(off.z) or DEFAULT_ATTACH.z, 0.01)
        edit.rx = roundN(tonumber(off.rx) or DEFAULT_ATTACH.rx, 0.5)
        edit.ry = roundN(tonumber(off.ry) or DEFAULT_ATTACH.ry, 0.5)
        edit.rz = roundN(tonumber(off.rz) or DEFAULT_ATTACH.rz, 0.5)
    else
        edit.x = DEFAULT_ATTACH.x
        edit.y = DEFAULT_ATTACH.y
        edit.z = DEFAULT_ATTACH.z
        edit.rx = DEFAULT_ATTACH.rx
        edit.ry = DEFAULT_ATTACH.ry
        edit.rz = DEFAULT_ATTACH.rz
    end
end

local function setLocalCollisionOff(state)
    setElementCollisionsEnabled(localPlayer, not state)
    setElementFrozen(localPlayer, false)
end

local function prepareMountedPed(ped)
    if not isElement(ped) then
        return
    end
    setPedAnimation(ped)
    setElementCollisionsEnabled(ped, false)
    setElementFrozen(ped, false)
end

-- high+60: ANTES de crp_attach (prioridad normal), para que gorras/barba sigan al ped.
local function onPedsProcessed()
    local players = getElementsByType("player", root, true)
    for i = 1, #players do
        local ped = players[i]
        if getElementData(ped, "panelInteractivo:isMounted") == true then
            applyMountedVisual(ped)
        end
    end
end

local function syncHandler()
    local need = false
    for _, ped in ipairs(getElementsByType("player", root, true)) do
        if getElementData(ped, "panelInteractivo:isMounted") == true then
            need = true
            break
        end
    end

    if need and not handlerActive then
        handlerActive = true
        addEventHandler("onClientPedsProcessed", root, onPedsProcessed, false, "high+60")
    elseif not need and handlerActive then
        handlerActive = false
        removeEventHandler("onClientPedsProcessed", root, onPedsProcessed)
    end
end

local function getPanelPos()
    local sw, sh = guiGetScreenSize()
    return 24, math.floor((sh - PANEL_H) * 0.5)
end

local hitAreas = {}

local function buildExportText()
    local bone = tonumber((refreshDefaultAttach()).bone) or 3
    -- Misma precisión que los sliders (pos 0.01, rot 0.5) para que al pegar quede idéntico.
    return string.format(
        "attach = {\n\tbone = %d,\n\tx = %.2f,\n\ty = %.2f,\n\tz = %.2f,\n\trx = %.1f,\n\try = %.1f,\n\trz = %.1f,\n},",
        bone,
        roundN(edit.x, 0.01),
        roundN(edit.y, 0.01),
        roundN(edit.z, 0.01),
        roundN(edit.rx, 0.5),
        roundN(edit.ry, 0.5),
        roundN(edit.rz, 0.5)
    )
end

local function setEditorOpen(state)
    if state and not isLocalMounted() then
        outputChatBox("[MONTAR] Solo puedes ajustar offsets mientras estás montado.", 255, 120, 120)
        return
    end

    edit.open = state == true
    if edit.open then
        loadOffsetsFromAttach()
        showCursor(true)
        addEventHandler("onClientRender", root, renderMountEditor)
        addEventHandler("onClientClick", root, onMountEditorClick)
        addEventHandler("onClientCursorMove", root, onMountEditorCursorMove)
    else
        edit.dragging = nil
        removeEventHandler("onClientRender", root, renderMountEditor)
        removeEventHandler("onClientClick", root, onMountEditorClick)
        removeEventHandler("onClientCursorMove", root, onMountEditorCursorMove)
        showCursor(false)
    end
end

function renderMountEditor()
    if not edit.open then
        return
    end
    if not isLocalMounted() then
        setEditorOpen(false)
        return
    end

    local px, py = getPanelPos()
    hitAreas = { sliders = {}, buttons = {} }

    dxDrawRectangle(px, py, PANEL_W, PANEL_H, COL.bg, true)
    dxDrawRectangle(px, py, PANEL_W, 44, COL.header, true)
    drawShadowText("Ajuste montarse", px + 12, py + 8, px + PANEL_W - 12, py + 36, COL.text, 1.05, "default-bold", "left", "center")
    drawShadowText("Offsets del bone (mismo sistema que gorras/mochilas)", px + 12, py + 48, px + PANEL_W - 12, py + 66, COL.dim, 0.88, "default-bold", "left", "top")

    local y = py + 78
    for _, def in ipairs(SLIDERS) do
        local val = edit[def.key]
        dxDrawRectangle(px + 10, y, PANEL_W - 20, ROW_H - 4, COL.row, true)
        drawShadowText(def.label, px + 18, y + 2, px + PANEL_W - 90, y + 18, COL.text, 0.92, "default-bold", "left", "top")
        drawShadowText(string.format("%.2f", val), px + PANEL_W - 86, y + 2, px + PANEL_W - 18, y + 18, COL.value, 0.92, "default-bold", "right", "top")

        local trackX, trackY, trackW = px + 18, y + 22, PANEL_W - 36
        dxDrawRectangle(trackX, trackY, trackW, 5, COL.track, true)
        local pct = clamp((val - def.min) / (def.max - def.min), 0, 1)
        if pct > 0 then
            dxDrawRectangle(trackX, trackY, trackW * pct, 5, COL.fill, true)
        end
        local knobX = trackX + trackW * pct
        dxDrawRectangle(knobX - 5, trackY - 4, 10, 13, tocolor(255, 255, 255, 255), true)

        hitAreas.sliders[#hitAreas.sliders + 1] = {
            key = def.key, min = def.min, max = def.max, step = def.step,
            x = trackX, y = y, w = trackW, h = ROW_H - 4,
        }
        y = y + ROW_H
    end

    local btnY = py + PANEL_H - 78
    local btnW = (PANEL_W - 32 - 8) / 2
    local btnH = 30
    local buttons = {
        { id = "copy", x = px + 16, y = btnY, w = btnW, h = btnH, label = getTickCount() < edit.copyFlash and "¡Copiado!" or "Copiar config" },
        { id = "sync", x = px + 16 + btnW + 8, y = btnY, w = btnW, h = btnH, label = "Sincronizar" },
        { id = "reset", x = px + 16, y = btnY + 36, w = btnW, h = btnH, label = "Reset" },
        { id = "close", x = px + 16 + btnW + 8, y = btnY + 36, w = btnW, h = btnH, label = "Cerrar panel" },
    }

    for _, btn in ipairs(buttons) do
        local hover = isCursorIn(btn.x, btn.y, btn.w, btn.h)
        local bg = (btn.id == "copy" and getTickCount() < edit.copyFlash) and COL.btnOk
            or hover and COL.btnHover
            or COL.btn
        dxDrawRectangle(btn.x, btn.y, btn.w, btn.h, bg, true)
        drawShadowText(btn.label, btn.x, btn.y, btn.x + btn.w, btn.y + btn.h, COL.text, 0.9, "default-bold", "center", "center")
        hitAreas.buttons[#hitAreas.buttons + 1] = btn
    end
end

local function sliderValueFromCursor(slider, cx)
    local pct = clamp((cx - slider.x) / slider.w, 0, 1)
    local raw = slider.min + pct * (slider.max - slider.min)
    return roundN(raw, slider.step)
end

function onMountEditorClick(button, state)
    if not edit.open or button ~= "left" then
        return
    end

    if state == "down" then
        for _, btn in ipairs(hitAreas.buttons or {}) do
            if isCursorIn(btn.x, btn.y, btn.w, btn.h) then
                if btn.id == "copy" then
                    -- Sincronizar primero para que lo copiado = lo que está aplicado.
                    applyLocalOffsetsLive()
                    syncOffsetsToServer(true)
                    local text = buildExportText()
                    if setClipboard(text) then
                        edit.copyFlash = getTickCount() + 2000
                        outputChatBox("[MONTAR] Config copiada. Reemplaza el bloque attach = { ... } en montarme_config.lua", 120, 220, 160)
                        outputChatBox("[MONTAR] Luego: restart cr_target, /bajarme y montarte de nuevo.", 180, 200, 220)
                    else
                        outputConsole(text)
                        outputChatBox("[MONTAR] No se pudo copiar. Revisa F8.", 255, 120, 120)
                    end
                elseif btn.id == "sync" then
                    applyLocalOffsetsLive()
                    syncOffsetsToServer(true)
                    outputChatBox("[MONTAR] Offset sincronizado al servidor.", 120, 220, 160)
                elseif btn.id == "reset" then
                    DEFAULT_ATTACH = refreshDefaultAttach()
                    edit.x = DEFAULT_ATTACH.x
                    edit.y = DEFAULT_ATTACH.y
                    edit.z = DEFAULT_ATTACH.z
                    edit.rx = DEFAULT_ATTACH.rx
                    edit.ry = DEFAULT_ATTACH.ry
                    edit.rz = DEFAULT_ATTACH.rz
                    edit.rotMat = nil
                    edit.rotKey = ""
                    applyLocalOffsetsLive()
                    syncOffsetsToServer(true)
                elseif btn.id == "close" then
                    syncOffsetsToServer(true)
                    setEditorOpen(false)
                end
                return
            end
        end

        for _, slider in ipairs(hitAreas.sliders or {}) do
            if isCursorIn(slider.x, slider.y, slider.w, slider.h) then
                edit.dragging = slider
                local cx = getCursorPosition()
                if cx then
                    edit[slider.key] = sliderValueFromCursor(slider, cx * guiGetScreenSize())
                    if slider.key == "rx" or slider.key == "ry" or slider.key == "rz" then
                        edit.rotMat = nil
                        edit.rotKey = ""
                    end
                    applyLocalOffsetsLive()
                    syncOffsetsToServer(false)
                end
                return
            end
        end
    elseif state == "up" then
        if edit.dragging then
            syncOffsetsToServer(true)
        end
        edit.dragging = nil
    end
end

function onMountEditorCursorMove(_, _, ax)
    if not edit.open or not edit.dragging then
        return
    end
    local slider = edit.dragging
    edit[slider.key] = sliderValueFromCursor(slider, ax)
    if slider.key == "rx" or slider.key == "ry" or slider.key == "rz" then
        edit.rotMat = nil
        edit.rotKey = ""
    end
    applyLocalOffsetsLive()
    syncOffsetsToServer(false)
end

addEvent("panelInteractivo:openMountEditor", true)
addEventHandler("panelInteractivo:openMountEditor", resourceRoot, function()
    setEditorOpen(true)
end)

addEventHandler("onClientElementDataChange", root, function(dataName)
    if getElementType(source) ~= "player" then
        return
    end

    if dataName == "panelInteractivo:isMounted" or dataName == "panelInteractivo:mountObject" then
        syncHandler()
        if getElementData(source, "panelInteractivo:isMounted") == true then
            prepareMountedPed(source)
        end
        if source == localPlayer and dataName == "panelInteractivo:isMounted" then
            local mounted = getElementData(localPlayer, "panelInteractivo:isMounted") == true
            setLocalCollisionOff(mounted)
            if mounted then
                setRiderCamera(true)
            else
                setRiderCamera(false)
                if edit.open then
                    setEditorOpen(false)
                end
                setElementCollisionsEnabled(localPlayer, true)
            end
        end
    end
end)

addCommandHandler("montarpos", function()
    if edit.open then
        setEditorOpen(false)
    else
        setEditorOpen(true)
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    flatBones = MontarmeConfig.getFlatBones()
    DEFAULT_ATTACH = refreshDefaultAttach()
    edit.x, edit.y, edit.z = DEFAULT_ATTACH.x, DEFAULT_ATTACH.y, DEFAULT_ATTACH.z
    edit.rx, edit.ry, edit.rz = DEFAULT_ATTACH.rx, DEFAULT_ATTACH.ry, DEFAULT_ATTACH.rz
    edit.rotMat = nil
    edit.rotKey = ""
    syncHandler()
    if isLocalMounted() then
        setLocalCollisionOff(true)
        setRiderCamera(true)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if handlerActive then
        removeEventHandler("onClientPedsProcessed", root, onPedsProcessed)
        handlerActive = false
    end
    if edit.open then
        setEditorOpen(false)
    end
    setRiderCamera(false)
    if isLocalMounted() then
        setElementCollisionsEnabled(localPlayer, true)
    end
end)

addEventHandler("onClientPlayerStreamIn", root, function()
    if getElementData(source, "panelInteractivo:isMounted") == true then
        prepareMountedPed(source)
        syncHandler()
    end
end)
