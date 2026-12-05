local sx, sy = guiGetScreenSize()

local DESIGN_W, DESIGN_H = 480, 400

local ui = {
    open = false,
    element = nil,
    label = "Puerta",
    hover = nil,
    message = "",
    messageOk = nil,
    assetsReady = false,
    inputFocused = false,
}

local hits = {}
local pwEdit = nil
local controlsLocked = false

local function layoutMetric(panelW, panelH, designX, designY)
    local x = math.floor(designX * (panelW / DESIGN_W) + 0.5)
    local y = math.floor(designY * (panelH / DESIGN_H) + 0.5)
    return x, y
end

local function layoutW(panelW, designW)
    return math.max(1, math.floor(designW * (panelW / DESIGN_W) + 0.5))
end

local function layoutH(panelH, designH)
    return math.max(1, math.floor(designH * (panelH / DESIGN_H) + 0.5))
end

local function panelLayout()
    local scale = math.min(sx / 1920, sy / 1080)
    local w = math.floor(DESIGN_W * scale + 0.5)
    local h = math.floor(DESIGN_H * scale + 0.5)

    local maxW = math.floor(sx * 0.9)
    local maxH = math.floor(sy * 0.85)
    if w > maxW then
        w = maxW
        h = math.floor(w * (DESIGN_H / DESIGN_W) + 0.5)
    end
    if h > maxH then
        h = maxH
        w = math.floor(h * (DESIGN_W / DESIGN_H) + 0.5)
    end

    w = math.max(320, w)
    h = math.max(280, h)

    local x = (sx - w) / 2
    local y = (sy - h) / 2
    local pad = layoutW(w, 28)
    local headerH = layoutH(h, 76)
    local innerW = w - pad * 2
    local btnGap = layoutW(w, 12)
    local btnH = layoutH(h, 44)
    local btnW = math.max(1, math.floor((innerW - btnGap) / 2))
    local inputH = layoutH(h, 56)

    return {
        x = x,
        y = y,
        w = w,
        h = h,
        pad = pad,
        headerH = headerH,
        innerW = innerW,
        btnGap = btnGap,
        btnH = btnH,
        btnW = btnW,
        inputH = inputH,
    }
end

local function drawTex(tex, x, y, w, h, color)
    if isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, color or tocolor(255, 255, 255, 255), true)
        return true
    end
    return false
end

local function lockPlayerControls()
    if controlsLocked then
        return
    end
    toggleAllControls(false, true, false)
    controlsLocked = true
end

local function unlockPlayerControls()
    if not controlsLocked then
        return
    end
    toggleAllControls(true, true, false)
    controlsLocked = false
end

local function destroyPasswordEdit()
    if isElement(pwEdit) then
        destroyElement(pwEdit)
    end
    pwEdit = nil
    ui.inputFocused = false
end

local function getPasswordText()
    if isElement(pwEdit) then
        return guiGetText(pwEdit) or ""
    end
    return ""
end

local function submitPassword()
    if not isElement(ui.element) then
        return
    end
    local profile = getElementData(ui.element, "crp_target:profile")
    if profile == "garaje_mansion_guette" then
        triggerServerEvent("mansion_guette:garageSubmitPassword", localPlayer, ui.element, getPasswordText())
    else
        triggerServerEvent("mansion_guette:doorSubmitPassword", localPlayer, ui.element, getPasswordText())
    end
end

local function syncPasswordEdit(ix, iy, iw, ih)
    if not isElement(pwEdit) then
        pwEdit = guiCreateEdit(ix, iy, iw, ih, "", false)
        guiEditSetMaxLength(pwEdit, 32)
        guiEditSetMasked(pwEdit, true)
        guiSetAlpha(pwEdit, 0.01)
        guiSetProperty(pwEdit, "AlwaysOnTop", "True")
        addEventHandler("onClientGUIAccepted", pwEdit, submitPassword, false)
        addEventHandler("onClientGUIFocus", pwEdit, function()
            ui.inputFocused = true
        end, false)
        addEventHandler("onClientGUIBlur", pwEdit, function()
            ui.inputFocused = false
        end, false)
    else
        guiSetPosition(pwEdit, ix, iy, false)
        guiSetSize(pwEdit, iw, ih, false)
    end
    guiBringToFront(pwEdit)
    if not ui.inputFocused then
        guiFocus(pwEdit)
        ui.inputFocused = true
    end
end

local function closePanel()
    ui.open = false
    ui.hover = nil
    ui.message = ""
    ui.messageOk = nil
    ui.element = nil
    ui.inputFocused = false

    destroyPasswordEdit()
    unlockPlayerControls()
    showCursor(false)
    guiSetInputEnabled(false)
    guiSetInputMode("allow_binds")

    removeEventHandler("onClientRender", root, renderPanel)
    removeEventHandler("onClientClick", root, clickPanel)
    removeEventHandler("onClientKey", root, keyPanel)
end

local function pointIn(x, y, bx, by, bw, bh)
    return x >= bx and x <= bx + bw and y >= by and y <= by + bh
end

local function addHit(id, x, y, w, h)
    hits[id] = { x, y, w, h }
end

local function drawFallbackBtn(id, x, y, w, h, text, primary)
    local hot = ui.hover == id
    local bg = primary and (hot and { 214, 40, 40, 240 } or { 180, 28, 28, 230 })
        or (hot and { 45, 48, 58, 240 } or { 28, 30, 38, 230 })
    dxDrawRectangle(x, y, w, h, tocolor(bg[1], bg[2], bg[3], bg[4]), true)
    dxDrawText(text, x, y, x + w, y + h, tocolor(245, 245, 248, 255), 1, "default-bold", "center", "center", false, false, true)
    addHit(id, x, y, w, h)
end

function renderPanel()
    if not ui.open then
        return
    end

    hits = {}
    dxDrawRectangle(0, 0, sx, sy, tocolor(0, 0, 0, 175), true)

    local L = panelLayout()
    local x, y, w, h = L.x, L.y, L.w, L.h
    local pad, headerH = L.pad, L.headerH
    local innerW, inputH = L.innerW, L.inputH
    local btnW, btnH, btnGap = L.btnW, L.btnH, L.btnGap

    local shadowOffX = layoutW(w, 4)
    local shadowOffY = layoutH(h, 8)
    dxDrawRectangle(x + shadowOffX, y + shadowOffY, w, h, tocolor(0, 0, 0, 110), true)

    local useAssets = ui.assetsReady and GuetteDoorUi and GuetteDoorUi.isReady()
    local password = getPasswordText()
    local mask = string.rep("•", #password)
    local textPadX = layoutW(w, 18)

    if useAssets then
        drawTex(GuetteDoorUi.getTexture("panel"), x, y, w, h)
        drawTex(GuetteDoorUi.getTexture("header"), x, y, w, headerH)
    else
        dxDrawRectangle(x, y, w, h, tocolor(14, 16, 22, 245), true)
        dxDrawRectangle(x, y, w, headerH, tocolor(196, 30, 36, 255), true)
        dxDrawText(
            "MANSION GUETTE",
            x + pad, y, x + w - pad, y + headerH,
            tocolor(245, 245, 248, 255), 1.15, "default-bold", "left", "center", false, false, true
        )
    end

    local _, contentY = layoutMetric(w, h, 0, 76 + 18)
    contentY = y + contentY
    local labelH = layoutH(h, 24)
    local subtitleY = contentY + layoutH(h, 28)
    local subtitleH = layoutH(h, 20)

    dxDrawText(
        ui.label,
        x + pad, contentY, x + w - pad, contentY + labelH,
        tocolor(226, 232, 240, 255), 1, "default-bold", "left", "top", false, false, true
    )
    dxDrawText(
        "Introduce la clave de acceso",
        x + pad, subtitleY, x + w - pad, subtitleY + subtitleH,
        tocolor(148, 163, 184, 255), 1, "default", "left", "top", false, false, true
    )

    local ix = x + pad
    local iy = subtitleY + layoutH(h, 30)
    local iw, ih = innerW, inputH

    if useAssets then
        local inputTex = ui.inputFocused and GuetteDoorUi.getTexture("inputFocus") or GuetteDoorUi.getTexture("input")
        drawTex(inputTex, ix, iy, iw, ih)
    else
        dxDrawRectangle(ix, iy, iw, ih, tocolor(10, 12, 18, 255), true)
        local borderH = ui.inputFocused and layoutH(h, 2) or 1
        dxDrawRectangle(ix, iy, iw, borderH, tocolor(ui.inputFocused and 196 or 75, ui.inputFocused and 30 or 85, ui.inputFocused and 36 or 99, 255), true)
    end

    syncPasswordEdit(ix, iy, iw, ih)

    local placeholder = mask ~= "" and mask or "Escribe la clave..."
    local caret = ui.inputFocused and (math.floor(getTickCount() / 500) % 2 == 0 and "|" or "") or ""
    dxDrawText(
        placeholder .. caret,
        ix + textPadX, iy, ix + iw - textPadX, iy + ih,
        tocolor(mask ~= "" and 241 or 100, mask ~= "" and 245 or 116, mask ~= "" and 249 or 139, 255),
        1, "default-bold", "left", "center", false, false, true
    )
    addHit("input", ix, iy, iw, ih)

    if ui.message ~= "" then
        local col = ui.messageOk and tocolor(74, 222, 128, 255) or tocolor(248, 113, 113, 255)
        local msgY = iy + ih + layoutH(h, 10)
        dxDrawText(ui.message, x + pad, msgY, x + w - pad, msgY + layoutH(h, 22), col, 1, "default-bold", "left", "top", false, false, true)
    end

    local btnX = x + pad
    local btnY = y + h - pad - btnH

    if useAssets then
        local cancelHot = ui.hover == "cancel"
        local okHot = ui.hover == "ok"
        drawTex(GuetteDoorUi.getTexture(cancelHot and "btnCancelHot" or "btnCancel"), btnX, btnY, btnW, btnH)
        drawTex(GuetteDoorUi.getTexture(okHot and "btnUnlockHot" or "btnUnlock"), btnX + btnW + btnGap, btnY, btnW, btnH)
    else
        drawFallbackBtn("cancel", btnX, btnY, btnW, btnH, "Cancelar", false)
        drawFallbackBtn("ok", btnX + btnW + btnGap, btnY, btnW, btnH, "Desbloquear", true)
    end

    addHit("cancel", btnX, btnY, btnW, btnH)
    addHit("ok", btnX + btnW + btnGap, btnY, btnW, btnH)

    local cx, cy = getCursorPosition()
    if cx then
        cx, cy = cx * sx, cy * sy
        ui.hover = nil
        for id, r in pairs(hits) do
            if pointIn(cx, cy, r[1], r[2], r[3], r[4]) then
                ui.hover = id
                break
            end
        end
    end
end

function clickPanel(button, state)
    if not ui.open or button ~= "left" or state ~= "down" then
        return
    end
    local cx, cy = getCursorPosition()
    if not cx then
        return
    end
    cx, cy = cx * sx, cy * sy

    if hits.input and pointIn(cx, cy, hits.input[1], hits.input[2], hits.input[3], hits.input[4]) then
        if isElement(pwEdit) then
            guiFocus(pwEdit)
            ui.inputFocused = true
        end
        cancelEvent()
        return
    end

    if hits.ok and pointIn(cx, cy, hits.ok[1], hits.ok[2], hits.ok[3], hits.ok[4]) then
        submitPassword()
        cancelEvent()
        return
    end
    if hits.cancel and pointIn(cx, cy, hits.cancel[1], hits.cancel[2], hits.cancel[3], hits.cancel[4]) then
        closePanel()
        cancelEvent()
        return
    end
end

function keyPanel(key, press)
    if not ui.open or not press then
        return
    end

    if key == "escape" then
        closePanel()
        cancelEvent()
        return
    end

    cancelEvent()
end

local function beginPanel(element)
    ui.open = true
    ui.element = element
    ui.label = getElementData(element, "mansionGuette:doorLabel") or "Puerta"
    ui.message = ""
    ui.messageOk = nil
    ui.inputFocused = false
    ui.assetsReady = GuetteDoorUi and GuetteDoorUi.isReady() or false

    lockPlayerControls()
    showCursor(true)
    guiSetInputEnabled(true)
    guiSetInputMode("no_binds_when_editing")

    addEventHandler("onClientRender", root, renderPanel)
    addEventHandler("onClientClick", root, clickPanel)
    addEventHandler("onClientKey", root, keyPanel, true, "high")
end

function openGuetteDoorPanel(element)
    if not isElement(element) then
        return
    end
    if ui.open then
        closePanel()
    end

    if GuetteDoorUi and GuetteDoorUi.ensureLoaded then
        GuetteDoorUi.ensureLoaded(function(ok)
            ui.assetsReady = ok == true
            beginPanel(element)
        end)
    else
        beginPanel(element)
    end
end

addEvent("mansion_guette:openDoorPanel", true)
addEventHandler("mansion_guette:openDoorPanel", root, function(element)
    openGuetteDoorPanel(element)
end)

addEvent("mansion_guette:doorPasswordResult", true)
addEventHandler("mansion_guette:doorPasswordResult", resourceRoot, function(ok, msg)
    ui.message = tostring(msg or "")
    ui.messageOk = ok == true
    if ok then
        setTimer(closePanel, 900, 1)
    end
end)

addEvent("mansion_guette:doorPlaySound", true)
addEventHandler("mansion_guette:doorPlaySound", resourceRoot, function(element, kind)
    if not isElement(element) then
        return
    end
    local px, py, pz = getElementPosition(element)
    local soundName = kind == "unlock" and "unlock.wav" or "lock.wav"
    local paths = {
        ":cr_puertas_1492/sounds/" .. soundName,
        "sounds/" .. soundName,
    }
    for _, path in ipairs(paths) do
        if fileExists(path) then
            playSound3D(path, px, py, pz)
            break
        end
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if ui.open then
        closePanel()
    else
        destroyPasswordEdit()
        unlockPlayerControls()
    end
end)
