--[[ Pago desde el target: campo de monto con cursor, selección y repetición. ]]

PayUI = {}

local MAX_DIGITS = 9
local HOLD_DELAY = 360
local HOLD_SLOW = 48
local HOLD_FAST = 26

local pay = {
    open = false,
    target = nil,
    name = "",
    text = "",
    caret = 0,
    anchor = 0,
    drag = false,
    hold = nil,
    blink = 0,
    lastClick = 0,
    error = "",
    hover = nil,
}

local attached = false

local function scOf(s, v)
    return math.max(1, math.floor(v * s + 0.5))
end

local function uiScale()
    local sw, sh = guiGetScreenSize()
    local s = math.min(sw / 1920, sh / 1080)
    return math.max(0.72, math.min(1.35, s)), sw, sh
end

local function font(kind)
    return TargetAssets.getFont(kind or "body")
end

local function grouped(digits)
    if digits == "" then
        return ""
    end
    local rev = digits:reverse():gsub("(%d%d%d)", "%1."):reverse()
    if rev:sub(1, 1) == "." then
        rev = rev:sub(2)
    end
    return rev
end

local function prefixWidth(count)
    return dxGetTextWidth(grouped(pay.text:sub(1, count)), 1, font("body"))
end

local function hasSel()
    return pay.anchor ~= pay.caret
end

local function selBounds()
    if pay.anchor < pay.caret then
        return pay.anchor, pay.caret
    end
    return pay.caret, pay.anchor
end

local function collapseCaret()
    pay.anchor = pay.caret
end

local function deleteSelection()
    if not hasSel() then
        return false
    end
    local a, b = selBounds()
    pay.text = pay.text:sub(1, a) .. pay.text:sub(b + 1)
    pay.caret = a
    pay.anchor = a
    pay.blink = getTickCount()
    return true
end

local function insertDigits(chunk)
    chunk = tostring(chunk or ""):gsub("%D", "")
    if chunk == "" then
        return
    end
    deleteSelection()
    local room = MAX_DIGITS - #pay.text
    if room <= 0 then
        return
    end
    if #chunk > room then
        chunk = chunk:sub(1, room)
    end
    pay.text = pay.text:sub(1, pay.caret) .. chunk .. pay.text:sub(pay.caret + 1)
    pay.caret = pay.caret + #chunk
    pay.anchor = pay.caret
    pay.blink = getTickCount()
    pay.error = ""
end

local function moveCaret(dir, shift, jump)
    local dest
    if jump then
        dest = dir < 0 and 0 or #pay.text
    elseif not shift and hasSel() then
        local a, b = selBounds()
        dest = dir < 0 and a or b
    else
        dest = pay.caret + dir
    end
    dest = math.max(0, math.min(#pay.text, dest))
    if shift then
        pay.caret = dest
    else
        pay.caret = dest
        pay.anchor = dest
    end
    pay.blink = getTickCount()
end

local function backspace()
    if deleteSelection() then
        return
    end
    if pay.caret <= 0 then
        return
    end
    pay.text = pay.text:sub(1, pay.caret - 1) .. pay.text:sub(pay.caret + 1)
    pay.caret = pay.caret - 1
    pay.anchor = pay.caret
    pay.blink = getTickCount()
end

local function deleteForward()
    if deleteSelection() then
        return
    end
    if pay.caret >= #pay.text then
        return
    end
    pay.text = pay.text:sub(1, pay.caret) .. pay.text:sub(pay.caret + 2)
    pay.anchor = pay.caret
    pay.blink = getTickCount()
end

local function applyEditKey(key)
    local shift = getKeyState("lshift") or getKeyState("rshift")
    local ctrl = getKeyState("lctrl") or getKeyState("rctrl")
    if key == "arrow_l" then
        moveCaret(-1, shift, ctrl)
    elseif key == "arrow_r" then
        moveCaret(1, shift, ctrl)
    elseif key == "home" then
        moveCaret(-1, shift, true)
    elseif key == "end" then
        moveCaret(1, shift, true)
    elseif key == "backspace" then
        if ctrl then
            pay.anchor = 0
            deleteSelection()
        else
            backspace()
        end
    elseif key == "delete" then
        deleteForward()
    end
end

local function caretFromX(px, fieldX)
    local pad = pay.padX or 16
    local best, bestDist = 0, math.huge
    for i = 0, #pay.text do
        local x = fieldX + pad + prefixWidth(i)
        local dist = math.abs(px - x)
        if dist < bestDist then
            bestDist = dist
            best = i
        end
    end
    return best
end

local function layout()
    local s, sw, sh = uiScale()
    local sc = function(v)
        return scOf(s, v)
    end
    local w = sc(340)
    local top = sc(70)
    local rowH = sc(40)
    local gap = sc(6)
    local pad = sc(10)
    local bot = sc(28)
    local rowW = sc(312)
    local inset = math.floor((w - rowW) / 2)
    local h = top + pad + rowH + gap + rowH + pad + bot
    local x = math.floor((sw - w) / 2)
    local y = math.floor(sh * 0.5 - h * 0.5)
    local field = { x = x + inset, y = y + top + pad, w = rowW, h = rowH }
    local btnW = math.floor((rowW - gap) / 2)
    local btnY = field.y + rowH + gap
    return {
        x = x, y = y, w = w, h = h, top = top, bot = bot,
        field = field,
        payBtn = { x = field.x, y = btnY, w = btnW, h = rowH },
        cancelBtn = { x = field.x + btnW + gap, y = btnY, w = rowW - btnW - gap, h = rowH },
        close = {
            x = x + w - sc(18) - sc(8) - sc(26),
            y = y + sc(18),
            w = sc(26),
            h = sc(26),
        },
        padX = sc(16),
        cut = sc(18),
    }
end

local function hit(r, px, py)
    return r and px >= r.x and px <= r.x + r.w and py >= r.y and py <= r.y + r.h
end

local function cursorPos()
    if not isCursorShowing() then
        return nil
    end
    local mx, my = getCursorPosition()
    if not mx then
        return nil
    end
    local sw, sh = guiGetScreenSize()
    return mx * sw, my * sh
end

local function drawText(text, x, y, w, h, color, kind, ax, ay)
    dxDrawText(text, x, y, x + w, y + h, color, 1, font(kind), ax or "left", ay or "center", true, false, true)
end

local function drawField(box)
    local shown = grouped(pay.text)
    local pad = box.padX
    local textX = box.field.x + pad
    local textY = box.field.y
    local textW = box.field.w - pad * 2
    local textH = box.field.h
    if hasSel() and shown ~= "" then
        local a, b = selBounds()
        local x1 = textX + prefixWidth(a)
        local x2 = textX + prefixWidth(b)
        dxDrawRectangle(x1, textY + scOf(uiScale(), 8), math.max(1, x2 - x1), textH - scOf(uiScale(), 16), tocolor(239, 28, 49, 90), true)
    end
    if shown == "" then
        drawText("0", textX, textY, textW, textH, tocolor(155, 152, 148, 180), "body", "left", "center")
    else
        drawText(shown, textX, textY, textW, textH, tocolor(244, 244, 245, 255), "body", "left", "center")
    end
    local blinkOn = ((getTickCount() - pay.blink) % 1000) < 530
    if blinkOn then
        local cx = textX + prefixWidth(pay.caret)
        dxDrawRectangle(cx, textY + scOf(uiScale(), 10), math.max(1, scOf(uiScale(), 1)), textH - scOf(uiScale(), 20), tocolor(244, 244, 245, 230), true)
    end
end

local function drawPay()
    if not pay.open then
        return
    end
    local box = layout()
    pay.padX = box.padX
    local cx, cy = cursorPos()
    pay.hover = nil
    if cx then
        if hit(box.payBtn, cx, cy) then
            pay.hover = "pay"
        elseif hit(box.cancelBtn, cx, cy) then
            pay.hover = "cancel"
        elseif hit(box.close, cx, cy) then
            pay.hover = "close"
        elseif hit(box.field, cx, cy) then
            pay.hover = "field"
        end
    end

    TargetUI.drawChamfer(box.x, box.y, box.w, box.h, "#0A0C10", "#4A1722", true)
    TargetUI.drawAccentCorners(box.x, box.y, box.w, box.h, true)
    dxDrawRectangle(box.x + 14, box.y + box.top, box.w - 28, 1, tocolor(74, 23, 34, 255), true)

    local titleRight = box.close.x - 8
    drawText("PAGAR", box.x + box.cut + 22, box.y + 8, titleRight - (box.x + box.cut + 22), 28, tocolor(244, 244, 245, 255), "title", "left", "center")
    drawText(pay.name, box.x + box.cut + 22, box.y + 34, titleRight - (box.x + box.cut + 22), 22, tocolor(155, 152, 148, 255), "small", "left", "center")
    TargetAssets.drawPlate("close", box.close.x, box.close.y, box.close.w, box.close.h, true)

    local fieldPlate = pay.hover == "field" and "row_on" or "row"
    TargetAssets.drawPlate(fieldPlate, box.field.x, box.field.y, box.field.w, box.field.h, true)
    drawField(box)

    local payPlate = pay.hover == "pay" and "row_on" or "row"
    local cancelPlate = (pay.hover == "cancel") and "row_danger_on" or "row_danger"
    TargetAssets.drawPlate(payPlate, box.payBtn.x, box.payBtn.y, box.payBtn.w, box.payBtn.h, true)
    TargetAssets.drawPlate(cancelPlate, box.cancelBtn.x, box.cancelBtn.y, box.cancelBtn.w, box.cancelBtn.h, true)
    drawText("PAGAR", box.payBtn.x, box.payBtn.y, box.payBtn.w, box.payBtn.h, tocolor(244, 244, 245, 255), "body", "center", "center")
    drawText("CANCELAR", box.cancelBtn.x, box.cancelBtn.y, box.cancelBtn.w, box.cancelBtn.h, tocolor(239, 28, 49, 255), "body", "center", "center")

    if pay.error ~= "" then
        drawText(pay.error, box.field.x, box.field.y - 16, box.field.w, 14, tocolor(239, 28, 49, 255), "small", "left", "center")
    end

    if pay.hold and getTickCount() >= pay.hold.next then
        pay.hold.repeats = pay.hold.repeats + 1
        pay.hold.next = getTickCount() + (pay.hold.repeats > 8 and HOLD_FAST or HOLD_SLOW)
        applyEditKey(pay.hold.key)
    end

    if pay.drag and cx then
        pay.caret = caretFromX(cx, box.field.x)
    end
end

local function submit()
    local amount = tonumber(pay.text)
    if not amount or amount <= 0 or math.ceil(amount) ~= amount then
        pay.error = "Escribe una cantidad entera."
        return
    end
    if not isElement(pay.target) then
        PayUI.close()
        return
    end
    triggerServerEvent("crp_target:pagar", localPlayer, pay.target, amount)
    PayUI.close()
end

local function onClick(button, state)
    if not pay.open or button ~= "left" then
        return
    end
    local cx, cy = cursorPos()
    if not cx then
        return
    end
    local box = layout()
    if state == "up" then
        pay.drag = false
        return
    end
    if hit(box.close, cx, cy) or hit(box.cancelBtn, cx, cy) then
        PayUI.close()
        return
    end
    if hit(box.payBtn, cx, cy) then
        submit()
        return
    end
    if not (cx >= box.x and cx <= box.x + box.w and cy >= box.y and cy <= box.y + box.h) then
        PayUI.close()
        return
    end
    if hit(box.field, cx, cy) then
        local now = getTickCount()
        local pos = caretFromX(cx, box.field.x)
        if now - pay.lastClick < 280 then
            pay.anchor = 0
            pay.caret = #pay.text
        else
            if not (getKeyState("lshift") or getKeyState("rshift")) then
                pay.anchor = pos
            end
            pay.caret = pos
            pay.drag = true
        end
        pay.lastClick = now
        pay.blink = now
        pay.error = ""
        return
    end
    PayUI.close()
end

local EDIT_KEYS = {
    arrow_l = true,
    arrow_r = true,
    backspace = true,
    delete = true,
    home = true,
    ["end"] = true,
}

local function onKey(key, press)
    if not pay.open then
        return
    end
    local ctrl = getKeyState("lctrl") or getKeyState("rctrl")
    if key == "escape" and press then
        PayUI.close()
        cancelEvent()
        return
    end
    if (key == "enter" or key == "num_enter") and press then
        submit()
        cancelEvent()
        return
    end
    if press and ctrl and key == "a" then
        pay.anchor = 0
        pay.caret = #pay.text
        pay.blink = getTickCount()
        cancelEvent()
        return
    end
    if press and ctrl and key == "c" then
        local a, b = selBounds()
        if a ~= b then
            setClipboard(pay.text:sub(a + 1, b))
        end
        cancelEvent()
        return
    end
    if press and ctrl and (key == "v" or key == "x") then
        if key == "x" and hasSel() then
            local a, b = selBounds()
            setClipboard(pay.text:sub(a + 1, b))
            deleteSelection()
        end
        if key == "v" then
            insertDigits(getClipboard() or "")
        end
        cancelEvent()
        return
    end
    if not EDIT_KEYS[key] then
        return
    end
    cancelEvent()
    if press then
        applyEditKey(key)
        pay.hold = { key = key, next = getTickCount() + HOLD_DELAY, repeats = 0 }
    elseif pay.hold and pay.hold.key == key then
        pay.hold = nil
    end
end

local function onChar(ch)
    if not pay.open then
        return
    end
    if type(ch) ~= "string" or not ch:match("^%d$") then
        cancelEvent()
        return
    end
    insertDigits(ch)
    cancelEvent()
end

local function attach()
    if attached then
        return
    end
    addEventHandler("onClientRender", root, drawPay)
    addEventHandler("onClientClick", root, onClick)
    addEventHandler("onClientKey", root, onKey, true, "high+100")
    addEventHandler("onClientCharacter", root, onChar)
    attached = true
end

local function detach()
    if not attached then
        return
    end
    removeEventHandler("onClientRender", root, drawPay)
    removeEventHandler("onClientClick", root, onClick)
    removeEventHandler("onClientKey", root, onKey)
    removeEventHandler("onClientCharacter", root, onChar)
    attached = false
end

function PayUI.isOpen()
    return pay.open
end

function PayUI.open(target)
    if not isElement(target) or getElementType(target) ~= "player" or target == localPlayer then
        return false
    end
    pay.open = true
    pay.target = target
    pay.name = (TargetPlayers and TargetPlayers.menuTitle and TargetPlayers.menuTitle(target))
        or getPlayerName(target):gsub("_", " ")
    pay.text = ""
    pay.caret = 0
    pay.anchor = 0
    pay.drag = false
    pay.hold = nil
    pay.blink = getTickCount()
    pay.lastClick = 0
    pay.error = ""
    showCursor(true)
    guiSetInputMode("no_binds")
    attach()
    return true
end

function PayUI.close()
    pay.open = false
    pay.target = nil
    pay.drag = false
    pay.hold = nil
    detach()
    showCursor(false)
    guiSetInputMode("allow_binds")
end
