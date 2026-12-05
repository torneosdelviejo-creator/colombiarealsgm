local CFG = PASAJERO_CFG or {}
local MODEL = tonumber(CFG.vehicleModel) or 408

local editor = {
    active = false,
    vehicle = nil,
    off = { x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0 },
    step = tonumber(CFG.editorStepNormal) or 0.05,
    rotStep = tonumber(CFG.editorRotStepNormal) or 5,
    stepMode = "normal",
    rotateMouseMode = false,
    lastMX = nil,
    lastMY = nil,
    font = "default-bold",
    fontSmall = "default",
}

local STEP_MODES = {
    fine = {
        pos = tonumber(CFG.editorStepFine) or 0.02,
        rot = tonumber(CFG.editorRotStepFine) or 1,
    },
    normal = {
        pos = tonumber(CFG.editorStepNormal) or 0.05,
        rot = tonumber(CFG.editorRotStepNormal) or 5,
    },
    coarse = {
        pos = tonumber(CFG.editorStepCoarse) or 0.15,
        rot = tonumber(CFG.editorRotStepCoarse) or 15,
    },
}

local POS_FIELDS = {
    { key = "x", label = "X (izq/der)" },
    { key = "y", label = "Y (adel/atr)" },
    { key = "z", label = "Z (arriba/abajo)" },
}

local ROT_FIELDS = {
    { key = "rx", label = "Rot X (inclinar)" },
    { key = "ry", label = "Rot Y (ladeo)" },
    { key = "rz", label = "Rot Z (giro)" },
}

local ROT_KEYS = {
    rx = { dec = { "z" }, inc = { "x" } },
    ry = { dec = { "c" }, inc = { "v" } },
    rz = { dec = { "q", "num_4", "mouse_wheel_down" }, inc = { "e", "num_6", "mouse_wheel_up" } },
}

local function notify(msg, nType)
    nType = tostring(nType or "info"):lower()
    local res = getResourceFromName("crp_notify")
    if res and getResourceState(res) == "running" and exports.crp_notify and exports.crp_notify.AddInfo then
        exports.crp_notify:AddInfo("Editor pasajero", msg)
        return
    end
    outputChatBox("[Pasajero] " .. msg, 200, 220, 255)
end

local function findNearestTruck(maxDist)
    local px, py, pz = getElementPosition(localPlayer)
    local pint = getElementInterior(localPlayer)
    local pdim = getElementDimension(localPlayer)

    local nearest, best = nil, maxDist
    for _, veh in ipairs(getElementsByType("vehicle", root, true)) do
        if getElementModel(veh) == MODEL
            and getElementInterior(veh) == pint
            and getElementDimension(veh) == pdim then
            local vx, vy, vz = getElementPosition(veh)
            local dist = getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz)
            if dist <= best then
                best = dist
                nearest = veh
            end
        end
    end
    return nearest
end

local function formatOffset(off)
    return string.format(
        "manualOffset = {\n    x = %.4f,\n    y = %.4f,\n    z = %.4f,\n    rx = %.2f,\n    ry = %.2f,\n    rz = %.2f,\n},",
        off.x, off.y, off.z, off.rx, off.ry, off.rz
    )
end

local function applyPreview()
    if not editor.active or not isElement(editor.vehicle) then
        return
    end

    if getElementAttachedTo(localPlayer) == editor.vehicle then
        detachElements(localPlayer, editor.vehicle)
    end

    local o = editor.off
    attachElements(localPlayer, editor.vehicle, o.x, o.y, o.z, o.rx, o.ry, o.rz)
    setElementCollisionsEnabled(localPlayer, false)
    setPedAnimation(localPlayer)
end

local function bumpField(key, delta, isRot)
    local step = isRot and editor.rotStep or editor.step
    if isRot then
        editor.off[key] = (editor.off[key] + delta * step) % 360
    else
        editor.off[key] = editor.off[key] + delta * step
    end
    applyPreview()
end

local function setStepMode(mode)
    if not STEP_MODES[mode] then
        return
    end
    editor.stepMode = mode
    editor.step = STEP_MODES[mode].pos
    editor.rotStep = STEP_MODES[mode].rot
end

local function copyOffset()
    local text = formatOffset(editor.off)
    if type(setClipboard) == "function" then
        setClipboard(text)
        notify("Offset copiado al portapapeles y al chat.", "success")
    else
        notify("Offset mostrado en el chat (copialo a config.lua).", "info")
    end
    outputChatBox("----- crp_basurero_pasajero -----", 120, 220, 120)
    for line in text:gmatch("[^\n]+") do
        outputChatBox(line, 120, 220, 120)
    end
    outputChatBox("---------------------------------", 120, 220, 120)
end

local function panelLayout()
    local sw, sh = guiGetScreenSize()
    local pw, ph = math.min(440, sw * 0.92), math.min(580, sh * 0.88)
    local px, py = (sw - pw) / 2, sh - ph - 20
    return px, py, pw, ph
end

local function isMouseOverPanel(mx, my)
    if not mx or not my then
        return false
    end
    local px, py, pw, ph = panelLayout()
    return mx >= px and mx <= px + pw and my >= py and my <= py + ph
end

local function hitBox(mx, my, x, y, w, h)
    return mx >= x and mx <= x + w and my >= y and my <= y + h
end

local function drawButton(x, y, w, h, label, hovered, active)
    local bg
    if active then
        bg = tocolor(70, 140, 90, 235)
    elseif hovered then
        bg = tocolor(55, 120, 200, 230)
    else
        bg = tocolor(35, 38, 48, 220)
    end
    dxDrawRectangle(x, y, w, h, bg, true)
    dxDrawRectangle(x, y, w, 1, tocolor(255, 255, 255, 30), true)
    dxDrawText(label, x, y, x + w, y + h, tocolor(255, 255, 255, 245), 1, editor.fontSmall, "center", "center", false, false, true)
end

local function drawFieldRows(px, py, pw, startY, fields, isRot, mx, my)
    local rowH = 40
    local btnW, btnH = 34, 28
    local bodyFont = editor.fontSmall

    for i = 1, #fields do
        local field = fields[i]
        local val = editor.off[field.key]
        local y = startY + (i - 1) * rowH

        dxDrawText(field.label, px + 16, y, px + 168, y + rowH, tocolor(200, 210, 225, 240), 1, bodyFont, "left", "center", false, false, true)

        local minusX = px + pw - 16 - btnW * 2 - 88
        local plusX = px + pw - 16 - btnW - 88
        local valX = minusX + btnW + 4
        local valW = plusX - valX - 4

        local hMinus = mx and hitBox(mx, my, minusX, y + 6, btnW, btnH)
        local hPlus = mx and hitBox(mx, my, plusX, y + 6, btnW, btnH)
        drawButton(minusX, y + 6, btnW, btnH, "-", hMinus)
        drawButton(plusX, y + 6, btnW, btnH, "+", hPlus)

        local valText = isRot and string.format("%.1f°", val) or string.format("%.4f", val)
        dxDrawText(valText, valX, y, valX + valW, y + rowH, tocolor(120, 220, 160, 245), 1, bodyFont, "center", "center", false, false, true)

        editor._clickAreas[#editor._clickAreas + 1] = { x = minusX, y = y + 6, w = btnW, h = btnH, key = field.key, delta = -1, rot = isRot }
        editor._clickAreas[#editor._clickAreas + 1] = { x = plusX, y = y + 6, w = btnW, h = btnH, key = field.key, delta = 1, rot = isRot }
    end

    return startY + #fields * rowH
end

local function drawEditor()
    if not editor.active then
        return
    end

    if not isElement(editor.vehicle) then
        closeEditor("El camion 408 desaparecio.")
        return
    end

    local mx, my = getCursorPosition()
    if mx then
        mx, my = mx * guiGetScreenSize(), my * select(2, guiGetScreenSize())
    end

    local px, py, pw, ph = panelLayout()
    dxDrawRectangle(px, py, pw, ph, tocolor(10, 12, 18, 215), true)
    dxDrawRectangle(px, py, pw, 2, tocolor(80, 160, 255, 220), true)

    local bodyFont = editor.fontSmall
    dxDrawText("Editor posicion /pasajero", px + 16, py + 10, px + pw - 16, py + 34, tocolor(255, 255, 255, 245), 1, editor.font, "left", "center", false, false, true)
    dxDrawText("Pos: flechas X/Y, PgUp/PgDn Z  |  Rot: Z/X RX, C/V RY, Q/E RZ  |  R: rotar con mouse", px + 16, py + 34, px + pw - 16, py + 54, tocolor(180, 190, 210, 220), 0.82, bodyFont, "left", "top", true, false, true)

    editor._clickAreas = {}

    local rowY = py + 62
    dxDrawText("Posicion", px + 16, rowY, px + pw, rowY + 18, tocolor(120, 180, 255, 230), 1, editor.font, "left", "center", false, false, true)
    rowY = drawFieldRows(px, py, pw, rowY + 22, POS_FIELDS, false, mx, my)

    rowY = rowY + 10
    dxDrawText("Rotacion (grados)", px + 16, rowY, px + pw, rowY + 18, tocolor(255, 190, 120, 230), 1, editor.font, "left", "center", false, false, true)
    rowY = drawFieldRows(px, py, pw, rowY + 22, ROT_FIELDS, true, mx, my)

    rowY = rowY + 6
    dxDrawText("Paso pos: " .. string.format("%.3f", editor.step) .. "  |  Paso rot: " .. string.format("%.0f", editor.rotStep) .. "°", px + 16, rowY, px + pw - 16, rowY + 20, tocolor(180, 190, 210, 230), 1, bodyFont, "left", "center", false, false, true)

    local modes = { "fine", "normal", "coarse" }
    local modeW = 88
    for i = 1, #modes do
        local mode = modes[i]
        local bx = px + 16 + (i - 1) * (modeW + 8)
        local by = rowY + 24
        local hovered = mx and hitBox(mx, my, bx, by, modeW, 28)
        drawButton(bx, by, modeW, 28, mode, hovered, editor.stepMode == mode)
        editor._clickAreas[#editor._clickAreas + 1] = { mode = mode, x = bx, y = by, w = modeW, h = 28 }
    end

    local rotBtnX = px + 16
    local rotBtnY = rowY + 60
    local rotBtnW = pw - 32
    local hRotBtn = mx and hitBox(mx, my, rotBtnX, rotBtnY, rotBtnW, 32)
    drawButton(rotBtnX, rotBtnY, rotBtnW, 32, editor.rotateMouseMode and "Modo mouse ROTAR: ON (mueve el cursor fuera del panel)" or "Modo mouse ROTAR: OFF (pulsa R)", hRotBtn, editor.rotateMouseMode)
    editor._clickAreas[#editor._clickAreas + 1] = { action = "toggleRotateMouse", x = rotBtnX, y = rotBtnY, w = rotBtnW, h = 32 }

    local actionY = py + ph - 48
    local copyX = px + 16
    local closeX = px + pw - 16 - 118
    local actionW = 118
    local hCopy = mx and hitBox(mx, my, copyX, actionY, actionW, 34)
    local hClose = mx and hitBox(mx, my, closeX, actionY, actionW, 34)
    drawButton(copyX, actionY, actionW, 34, "Copiar", hCopy)
    drawButton(closeX, actionY, actionW, 34, "Cerrar", hClose)
    editor._clickAreas[#editor._clickAreas + 1] = { action = "copy", x = copyX, y = actionY, w = actionW, h = 34 }
    editor._clickAreas[#editor._clickAreas + 1] = { action = "close", x = closeX, y = actionY, w = actionW, h = 34 }

    dxDrawText("Enter: copiar  |  Backspace: cerrar  |  1/2/3: paso", px + 16, py + ph - 20, px + pw - 16, py + ph - 4, tocolor(150, 160, 175, 210), 0.82, bodyFont, "left", "center", false, false, true)
end

local function toggleRotateMouseMode()
    editor.rotateMouseMode = not editor.rotateMouseMode
    editor.lastMX = nil
    editor.lastMY = nil
    if editor.rotateMouseMode then
        notify("Mueve el mouse fuera del panel: horizontal = RZ, vertical = RX.", "info")
    end
end

local function applyMouseRotation(mx, my)
    if not editor.rotateMouseMode or isMouseOverPanel(mx, my) then
        editor.lastMX = mx
        editor.lastMY = my
        return
    end

    if editor.lastMX and editor.lastMY then
        local dx = mx - editor.lastMX
        local dy = my - editor.lastMY
        if math.abs(dx) > 0.01 or math.abs(dy) > 0.01 then
            editor.off.rz = (editor.off.rz + dx * 0.35) % 360
            editor.off.rx = (editor.off.rx - dy * 0.25) % 360
            applyPreview()
        end
    end

    editor.lastMX = mx
    editor.lastMY = my
end

local function onEditorClick(button, state)
    if not editor.active or button ~= "left" or state ~= "down" then
        return
    end

    if not isCursorShowing() then
        return
    end

    local mx, my = getCursorPosition()
    if not mx then
        return
    end
    mx, my = mx * guiGetScreenSize(), my * select(2, guiGetScreenSize())

    for i = 1, #(editor._clickAreas or {}) do
        local area = editor._clickAreas[i]
        if hitBox(mx, my, area.x, area.y, area.w, area.h) then
            if area.action == "copy" then
                copyOffset()
            elseif area.action == "close" then
                closeEditor()
            elseif area.action == "toggleRotateMouse" then
                toggleRotateMouseMode()
            elseif area.mode then
                setStepMode(area.mode)
            elseif area.key then
                bumpField(area.key, area.delta, area.rot == true)
            end
            return
        end
    end
end

local function keyMatches(button, keys)
    for i = 1, #keys do
        if keys[i] == button then
            return true
        end
    end
    return false
end

local function onEditorKey(button, press)
    if not editor.active or not press then
        return
    end

    if button == "backspace" then
        closeEditor()
        cancelEvent()
    elseif button == "enter" then
        copyOffset()
        cancelEvent()
    elseif button == "r" then
        toggleRotateMouseMode()
        cancelEvent()
    elseif button == "arrow_l" then
        bumpField("x", -1, false)
        cancelEvent()
    elseif button == "arrow_r" then
        bumpField("x", 1, false)
        cancelEvent()
    elseif button == "arrow_u" then
        bumpField("y", 1, false)
        cancelEvent()
    elseif button == "arrow_d" then
        bumpField("y", -1, false)
        cancelEvent()
    elseif button == "pgup" then
        bumpField("z", 1, false)
        cancelEvent()
    elseif button == "pgdn" then
        bumpField("z", -1, false)
        cancelEvent()
    elseif button == "1" then
        setStepMode("fine")
    elseif button == "2" then
        setStepMode("normal")
    elseif button == "3" then
        setStepMode("coarse")
    else
        for _, field in ipairs(ROT_FIELDS) do
            local keys = ROT_KEYS[field.key]
            if keys then
                if keyMatches(button, keys.dec) then
                    bumpField(field.key, -1, true)
                    cancelEvent()
                    return
                end
                if keyMatches(button, keys.inc) then
                    bumpField(field.key, 1, true)
                    cancelEvent()
                    return
                end
            end
        end
    end
end

local function onCursorMove(_, _, ax, ay)
    if not editor.active or not editor.rotateMouseMode then
        return
    end

    local mx, my = ax, ay
    if not mx and getCursorPosition() then
        mx, my = getCursorPosition()
        mx, my = mx * guiGetScreenSize(), my * select(2, guiGetScreenSize())
    end

    if mx and my then
        applyMouseRotation(mx, my)
    end
end

function closeEditor(reason)
    if not editor.active then
        return
    end

    editor.active = false
    editor.rotateMouseMode = false
    editor.lastMX = nil
    editor.lastMY = nil

    removeEventHandler("onClientRender", root, drawEditor)
    removeEventHandler("onClientClick", root, onEditorClick)
    removeEventHandler("onClientKey", root, onEditorKey)
    removeEventHandler("onClientCursorMove", root, onCursorMove)

    showCursor(false)
    toggleAllControls(true, true, true)

    if getElementAttachedTo(localPlayer) == editor.vehicle then
        detachElements(localPlayer, editor.vehicle)
    end
    setElementCollisionsEnabled(localPlayer, true)
    setPedAnimation(localPlayer)

    if isElement(editor.vehicle) then
        local x, y, z = getElementPosition(editor.vehicle)
        local _, _, rz = getElementRotation(editor.vehicle)
        local rad = math.rad(rz)
        local fx, fy = -math.sin(rad), math.cos(rad)
        setElementPosition(localPlayer, x - fx * 5.5, y - fy * 5.5, z + 1.1)
    end

    editor.vehicle = nil
    editor._clickAreas = nil

    if reason then
        notify(reason, "info")
    end
end

local function openEditor()
    if editor.active then
        closeEditor()
        return
    end

    if isPedInVehicle(localPlayer) then
        notify("Baja del vehiculo primero.", "warning")
        return
    end

    local maxDist = tonumber(CFG.editorMaxDistance) or 15
    local vehicle = findNearestTruck(maxDist)
    if not isElement(vehicle) then
        notify("No hay un camion 408 cerca para editar.", "warning")
        return
    end

    local manual = CFG.manualOffset or {}
    editor.off = {
        x = tonumber(manual.x) or 0,
        y = tonumber(manual.y) or 0,
        z = tonumber(manual.z) or 0,
        rx = tonumber(manual.rx) or 0,
        ry = tonumber(manual.ry) or 0,
        rz = tonumber(manual.rz) or 0,
    }
    editor.vehicle = vehicle
    editor.active = true
    editor.rotateMouseMode = false
    setStepMode("normal")

    applyPreview()

    showCursor(true)
    toggleAllControls(false, true, false)

    addEventHandler("onClientRender", root, drawEditor)
    addEventHandler("onClientClick", root, onEditorClick)
    addEventHandler("onClientKey", root, onEditorKey)
    addEventHandler("onClientCursorMove", root, onCursorMove)

    notify("Editor abierto. Usa Z/X C/V Q/E para rotar o activa modo mouse con R.", "info")
end

addCommandHandler(CFG.editorCommand or "pasajeropos", openEditor)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if editor.active then
        closeEditor()
    end
end)
