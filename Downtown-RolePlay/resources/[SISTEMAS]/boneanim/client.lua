--[[
  /boneanim — editor de rotación de huesos (torso / lean).
  Pensado para sacar el cuerpo de la pared y exportar poses tipo passengerBones.
]]

local sw, sh = guiGetScreenSize()
local scale = math.min(sw / 1920, sh / 1080)
local function S(v)
    return math.floor(v * scale + 0.5)
end

-- Huesos útiles para torsión / peek (IDs setElementBoneRotation)
local BONE_LIST = {
    { id = 1,  name = "Pelvis" },
    { id = 2,  name = "Spine" },
    { id = 3,  name = "Spine1 (torso)" },
    { id = 4,  name = "Cuello" },
    { id = 5,  name = "Cabeza" },
    { id = 21, name = "Torso der" },
    { id = 22, name = "Hombro der" },
    { id = 23, name = "Codo der" },
    { id = 31, name = "Torso izq" },
    { id = 32, name = "Hombro izq" },
    { id = 33, name = "Codo izq" },
}

-- Presets rápidos: sacar el cuerpo de la esquina
local PRESETS = {
    {
        label = "Peek der (torso fuera)",
        bones = {
            [2] = { 0, 18, 0 },
            [3] = { 0, 28, 8 },
            [4] = { 0, 12, 6 },
            [21] = { -8, 22, 10 },
            [22] = { -12, 8, 6 },
        },
    },
    {
        label = "Peek izq (torso fuera)",
        bones = {
            [2] = { 0, -18, 0 },
            [3] = { 0, -28, -8 },
            [4] = { 0, -12, -6 },
            [31] = { 8, -22, -10 },
            [32] = { 12, -8, -6 },
        },
    },
    {
        label = "Lean fuerte der",
        bones = {
            [1] = { 0, 10, 0 },
            [2] = { 0, 25, 5 },
            [3] = { 5, 35, 12 },
            [4] = { 0, 15, 8 },
            [21] = { -10, 30, 14 },
        },
    },
    {
        label = "Lean fuerte izq",
        bones = {
            [1] = { 0, -10, 0 },
            [2] = { 0, -25, -5 },
            [3] = { -5, -35, -12 },
            [4] = { 0, -15, -8 },
            [31] = { 10, -30, -14 },
        },
    },
}

local STEP_MODES = {
    fine = 1,
    normal = 5,
    coarse = 15,
}

local editor = {
    active = false,
    pendingCapture = false,
    selected = 1, -- index in BONE_LIST
    bones = {},   -- [boneId] = { rx, ry, rz }
    stepMode = "normal",
    step = 5,
    axis = "ry", -- rx / ry / rz  (ry = ladeo lateral, lo más útil para peek)
    clickAreas = {},
    font = "default-bold",
    fontSmall = "default",
}

local renderAttached = false
local pedsProcessAttached = false

local function notify(msg)
    local res = getResourceFromName("crp_notify")
    if res and getResourceState(res) == "running" and exports.crp_notify then
        pcall(function()
            exports.crp_notify:AddInfo("BoneAnim", msg)
        end)
        return
    end
    outputChatBox("#7ec8ff[boneanim] #ffffff" .. tostring(msg), 255, 255, 255, true)
end

local function ensureBone(id)
    if not editor.bones[id] then
        editor.bones[id] = { 0, 0, 0 }
    end
    return editor.bones[id]
end

local function getSelectedBoneId()
    local row = BONE_LIST[editor.selected]
    return row and row.id or 3
end

--- Lee la pose actual del ped (todos los huesos disponibles).
local function captureCurrentBones()
    local captured = {}
    if type(getElementBoneRotation) ~= "function" or not isElement(localPlayer) then
        editor.bones = captured
        return 0
    end

    local count = 0
    for id = 0, 54 do
        local rx, ry, rz = getElementBoneRotation(localPlayer, id)
        if rx ~= nil and ry ~= nil and rz ~= nil then
            captured[id] = { rx + 0, ry + 0, rz + 0 }
            count = count + 1
        end
    end

    -- Asegurar que los del panel existan aunque vengan en 0.
    for _, row in ipairs(BONE_LIST) do
        if not captured[row.id] then
            local rx, ry, rz = getElementBoneRotation(localPlayer, row.id)
            captured[row.id] = { tonumber(rx) or 0, tonumber(ry) or 0, tonumber(rz) or 0 }
        end
    end

    editor.bones = captured
    return count
end

local function applyBonesToPed()
    if not isElement(localPlayer) then
        return
    end
    for boneId, rot in pairs(editor.bones) do
        setElementBoneRotation(localPlayer, boneId, rot[1] or 0, rot[2] or 0, rot[3] or 0)
    end
    if type(updateElementRpHAnim) == "function" then
        updateElementRpHAnim(localPlayer)
    end
end

local function onPedsProcessed()
    if not editor.active then
        return
    end
    -- Primera pasada: congelar la pose real del frame actual.
    if editor.pendingCapture then
        local n = captureCurrentBones()
        editor.pendingCapture = false
        notify(("Pose actual conservada (%d huesos)."):format(n))
    end
    applyBonesToPed()
end

local function attachHandlers()
    if not renderAttached then
        addEventHandler("onClientRender", root, drawEditor)
        renderAttached = true
    end
    if not pedsProcessAttached then
        addEventHandler("onClientPedsProcessed", root, onPedsProcessed, false, "low")
        pedsProcessAttached = true
    end
end

local function detachHandlers()
    if renderAttached then
        removeEventHandler("onClientRender", root, drawEditor)
        renderAttached = false
    end
    if pedsProcessAttached then
        removeEventHandler("onClientPedsProcessed", root, onPedsProcessed)
        pedsProcessAttached = false
    end
end

local function resetAllBones()
    editor.bones = {}
    for _, row in ipairs(BONE_LIST) do
        setElementBoneRotation(localPlayer, row.id, 0, 0, 0)
    end
    if type(updateElementRpHAnim) == "function" then
        updateElementRpHAnim(localPlayer)
    end
    notify("Huesos reseteados.")
end

local function applyPreset(preset)
    if type(preset) ~= "table" or type(preset.bones) ~= "table" then
        return
    end
    editor.bones = {}
    for boneId, rot in pairs(preset.bones) do
        editor.bones[boneId] = {
            tonumber(rot[1]) or 0,
            tonumber(rot[2]) or 0,
            tonumber(rot[3]) or 0,
        }
    end
    applyBonesToPed()
    notify("Preset: " .. tostring(preset.label))
end

local function bumpAxis(delta)
    local id = getSelectedBoneId()
    local rot = ensureBone(id)
    local idx = (editor.axis == "rx" and 1) or (editor.axis == "ry" and 2) or 3
    rot[idx] = rot[idx] + delta * editor.step
    -- Mantener en rango razonable
    if rot[idx] > 180 then
        rot[idx] = rot[idx] - 360
    elseif rot[idx] < -180 then
        rot[idx] = rot[idx] + 360
    end
    applyBonesToPed()
end

local function formatExport()
    local lines = { "bones = {" }
    local ids = {}
    for boneId in pairs(editor.bones) do
        ids[#ids + 1] = boneId
    end
    table.sort(ids)
    for _, boneId in ipairs(ids) do
        local r = editor.bones[boneId]
        if r and (math.abs(r[1]) > 0.01 or math.abs(r[2]) > 0.01 or math.abs(r[3]) > 0.01) then
            lines[#lines + 1] = string.format(
                "\t[%d] = { %.1f, %.1f, %.1f },",
                boneId, r[1], r[2], r[3]
            )
        end
    end
    lines[#lines + 1] = "},"
    return table.concat(lines, "\n")
end

local function copyExport()
    local text = formatExport()
    if type(setClipboard) == "function" then
        setClipboard(text)
        notify("Pose copiada al portapapeles.")
    end
    outputChatBox("----- boneanim export -----", 120, 220, 120)
    for line in text:gmatch("[^\n]+") do
        outputChatBox(line, 200, 220, 255)
    end
end

local function isMouseIn(x, y, w, h)
    if not isCursorShowing() then
        return false
    end
    local cx, cy = getCursorPosition()
    if not cx then
        return false
    end
    cx, cy = cx * sw, cy * sh
    return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

local function drawBtn(x, y, w, h, label, hot, on)
    local bg = on and tocolor(40, 90, 140, 230) or (hot and tocolor(45, 52, 70, 230) or tocolor(28, 32, 44, 220))
    dxDrawRectangle(x, y, w, h, bg, true)
    dxDrawRectangle(x, y, w, 1, tocolor(70, 80, 100, 180), true)
    dxDrawText(label, x, y, x + w, y + h, tocolor(240, 244, 248, 255), 1, editor.fontSmall, "center", "center", false, false, true)
end

function drawEditor()
    if not editor.active then
        return
    end

    local pw, ph = S(520), S(620)
    local px = sw - pw - S(24)
    local py = (sh - ph) / 2
    editor.clickAreas = {}

    dxDrawRectangle(px, py, pw, ph, tocolor(16, 18, 24, 235), true)
    dxDrawRectangle(px, py, pw, S(44), tocolor(22, 28, 40, 255), true)
    dxDrawText(
        "/boneanim — Editor torso / lean",
        px + S(14), py, px + pw - S(14), py + S(44),
        tocolor(255, 255, 255, 250), 1, editor.font, "left", "center", false, false, true
    )

    local y = py + S(56)
    dxDrawText(
        "Mueve el torso para sacarlo de la pared. Eje RY = ladeo lateral.",
        px + S(14), y, px + pw - S(14), y + S(36),
        tocolor(170, 180, 200, 230), 0.9, editor.fontSmall, "left", "top", true, false, true
    )
    y = y + S(40)

    -- Lista de huesos
    dxDrawText("Hueso", px + S(14), y, px + pw, y + S(20), tocolor(120, 180, 255, 240), 1, editor.font, "left", "center", false, false, true)
    y = y + S(24)
    local colW = (pw - S(36)) / 2
    for i, row in ipairs(BONE_LIST) do
        local col = ((i - 1) % 2)
        local rowI = math.floor((i - 1) / 2)
        local bx = px + S(14) + col * (colW + S(8))
        local by = y + rowI * S(30)
        local hot = isMouseIn(bx, by, colW, S(26))
        local on = editor.selected == i
        drawBtn(bx, by, colW, S(26), row.id .. " " .. row.name, hot, on)
        editor.clickAreas[#editor.clickAreas + 1] = {
            action = "select", index = i, x = bx, y = by, w = colW, h = S(26),
        }
    end
    y = y + math.ceil(#BONE_LIST / 2) * S(30) + S(10)

    local boneId = getSelectedBoneId()
    local rot = ensureBone(boneId)
    dxDrawText(
        ("Seleccionado: #%d   RX %.1f  RY %.1f  RZ %.1f"):format(boneId, rot[1], rot[2], rot[3]),
        px + S(14), y, px + pw - S(14), y + S(22),
        tocolor(255, 210, 120, 245), 1, editor.fontSmall, "left", "center", false, false, true
    )
    y = y + S(28)

    -- Eje
    dxDrawText("Eje", px + S(14), y, px + pw, y + S(20), tocolor(255, 190, 120, 240), 1, editor.font, "left", "center", false, false, true)
    y = y + S(24)
    local axes = { "rx", "ry", "rz" }
    local axisLabels = { rx = "RX inclinar", ry = "RY ladeo", rz = "RZ giro" }
    local aw = (pw - S(40)) / 3
    for i, ax in ipairs(axes) do
        local bx = px + S(14) + (i - 1) * (aw + S(6))
        local hot = isMouseIn(bx, y, aw, S(28))
        drawBtn(bx, y, aw, S(28), axisLabels[ax], hot, editor.axis == ax)
        editor.clickAreas[#editor.clickAreas + 1] = {
            action = "axis", axis = ax, x = bx, y = y, w = aw, h = S(28),
        }
    end
    y = y + S(36)

    -- +/- 
    local btnW = S(70)
    local minusX = px + S(14)
    local plusX = px + pw - S(14) - btnW
    local hotM = isMouseIn(minusX, y, btnW, S(34))
    local hotP = isMouseIn(plusX, y, btnW, S(34))
    drawBtn(minusX, y, btnW, S(34), "−", hotM, false)
    drawBtn(plusX, y, btnW, S(34), "+", hotP, false)
    dxDrawText(
        "Paso: " .. tostring(editor.step) .. "°",
        minusX + btnW, y, plusX, y + S(34),
        tocolor(220, 225, 235, 240), 1, editor.font, "center", "center", false, false, true
    )
    editor.clickAreas[#editor.clickAreas + 1] = { action = "dec", x = minusX, y = y, w = btnW, h = S(34) }
    editor.clickAreas[#editor.clickAreas + 1] = { action = "inc", x = plusX, y = y, w = btnW, h = S(34) }
    y = y + S(42)

    -- Step modes
    local modes = { "fine", "normal", "coarse" }
    local mw = (pw - S(40)) / 3
    for i, mode in ipairs(modes) do
        local bx = px + S(14) + (i - 1) * (mw + S(6))
        local hot = isMouseIn(bx, y, mw, S(26))
        drawBtn(bx, y, mw, S(26), mode .. " (" .. STEP_MODES[mode] .. "°)", hot, editor.stepMode == mode)
        editor.clickAreas[#editor.clickAreas + 1] = {
            action = "step", mode = mode, x = bx, y = y, w = mw, h = S(26),
        }
    end
    y = y + S(36)

    -- Presets
    dxDrawText("Presets peek / lean", px + S(14), y, px + pw, y + S(20), tocolor(120, 220, 160, 240), 1, editor.font, "left", "center", false, false, true)
    y = y + S(24)
    for i, preset in ipairs(PRESETS) do
        local hot = isMouseIn(px + S(14), y, pw - S(28), S(28))
        drawBtn(px + S(14), y, pw - S(28), S(28), preset.label, hot, false)
        editor.clickAreas[#editor.clickAreas + 1] = {
            action = "preset", index = i, x = px + S(14), y = y, w = pw - S(28), h = S(28),
        }
        y = y + S(32)
    end

    y = y + S(6)
    local half = (pw - S(36)) / 2
    local hotCopy = isMouseIn(px + S(14), y, half, S(34))
    local hotReset = isMouseIn(px + S(22) + half, y, half, S(34))
    drawBtn(px + S(14), y, half, S(34), "Copiar Lua", hotCopy, false)
    drawBtn(px + S(22) + half, y, half, S(34), "Reset", hotReset, false)
    editor.clickAreas[#editor.clickAreas + 1] = { action = "copy", x = px + S(14), y = y, w = half, h = S(34) }
    editor.clickAreas[#editor.clickAreas + 1] = { action = "reset", x = px + S(22) + half, y = y, w = half, h = S(34) }
    y = y + S(42)

    local hotClose = isMouseIn(px + S(14), y, pw - S(28), S(34))
    drawBtn(px + S(14), y, pw - S(28), S(34), "Cerrar (ESC /boneanim)", hotClose, false)
    editor.clickAreas[#editor.clickAreas + 1] = { action = "close", x = px + S(14), y = y, w = pw - S(28), h = S(34) }

    -- Zona panel para clicks fuera
    editor._panel = { x = px, y = py, w = pw, h = ph }
end

local function openEditor()
    if editor.active then
        return
    end
    if type(setElementBoneRotation) ~= "function" then
        notify("Tu cliente MTA no soporta setElementBoneRotation.")
        return
    end
    editor.active = true
    editor.pendingCapture = true
    -- Captura inmediata + otra en el próximo pedsProcessed (pose animada real).
    captureCurrentBones()
    showCursor(true)
    attachHandlers()
    notify("Editor abierto. Conservando tu pose actual de huesos.")
end

local function closeEditor(keepPose)
    if not editor.active then
        return
    end
    editor.active = false
    showCursor(false)
    detachHandlers()
    if not keepPose then
        -- Dejamos la pose aplicada hasta que el ped se mueva / otra anim la pise.
        applyBonesToPed()
    end
    notify("Editor cerrado.")
end

local function toggleEditor()
    if editor.active then
        closeEditor(true)
    else
        openEditor()
    end
end

addCommandHandler("boneanim", function()
    toggleEditor()
end)

addEventHandler("onClientClick", root, function(button, state)
    if not editor.active or button ~= "left" or state ~= "down" then
        return
    end
    for i = 1, #editor.clickAreas do
        local a = editor.clickAreas[i]
        if isMouseIn(a.x, a.y, a.w, a.h) then
            if a.action == "select" then
                editor.selected = a.index
            elseif a.action == "axis" then
                editor.axis = a.axis
            elseif a.action == "dec" then
                bumpAxis(-1)
            elseif a.action == "inc" then
                bumpAxis(1)
            elseif a.action == "step" then
                editor.stepMode = a.mode
                editor.step = STEP_MODES[a.mode] or 5
            elseif a.action == "preset" then
                applyPreset(PRESETS[a.index])
            elseif a.action == "copy" then
                copyExport()
            elseif a.action == "reset" then
                resetAllBones()
            elseif a.action == "close" then
                closeEditor(true)
            end
            cancelEvent()
            return
        end
    end
end)

addEventHandler("onClientKey", root, function(key, press)
    if not editor.active or not press then
        return
    end
    if key == "escape" then
        closeEditor(true)
        cancelEvent()
        return
    end
    if key == "arrow_l" or key == "a" then
        bumpAxis(-1)
        cancelEvent()
    elseif key == "arrow_r" or key == "d" then
        bumpAxis(1)
        cancelEvent()
    elseif key == "arrow_u" then
        editor.selected = editor.selected - 1
        if editor.selected < 1 then
            editor.selected = #BONE_LIST
        end
        cancelEvent()
    elseif key == "arrow_d" then
        editor.selected = editor.selected + 1
        if editor.selected > #BONE_LIST then
            editor.selected = 1
        end
        cancelEvent()
    elseif key == "1" then
        editor.axis = "rx"
        cancelEvent()
    elseif key == "2" then
        editor.axis = "ry"
        cancelEvent()
    elseif key == "3" then
        editor.axis = "rz"
        cancelEvent()
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if editor.active then
        showCursor(false)
    end
    detachHandlers()
    editor.active = false
end)
