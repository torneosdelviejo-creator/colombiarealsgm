--[[ Panel Ruleta / Racha. Solo dibuja mientras está abierto. ]]

local C = RuletaConfig
local open = false
local tab = "ruleta"
local state = { streak = 0, claimed = {}, canSpin = true, pending = false }
local spinning = false
local spinStart = 0
local spinMs = 4600
local spinFrom = 0
local rendering = false
local hits = {}
local tex = {}
local fontTitle = "default-bold"
local fontBody = "default"
local fontsReady = false
local cursorOn = false

local DW, DH = 900, 560
local FONT_TITLE = ":crp_hud_pro/assets/velocimetro/fonts/black.ttf"
local FONT_BODY = ":crp_hud_pro/assets/velocimetro/fonts/medium.ttf"

local function ensureFonts()
    if fontsReady then
        return
    end
    fontsReady = true
    local title = dxCreateFont(FONT_TITLE, 18, false, "cleartype")
    local body = dxCreateFont(FONT_BODY, 13, false, "cleartype")
    if title then
        fontTitle = title
    end
    if body then
        fontBody = body
    end
end

local function texture(name)
    if isElement(tex[name]) then
        return tex[name]
    end
    local created = dxCreateTexture(name, "argb", true, "clamp")
    if created then
        tex[name] = created
    end
    return created
end

local function roundRect(x, y, w, h, color, radius)
    radius = math.min(radius or 12, math.floor(w / 2), math.floor(h / 2))
    if w < 2 or h < 2 then
        return
    end
    dxDrawRectangle(x + radius, y, w - radius * 2, h, color, true)
    dxDrawRectangle(x, y + radius, radius, h - radius * 2, color, true)
    dxDrawRectangle(x + w - radius, y + radius, radius, h - radius * 2, color, true)
    dxDrawCircle(x + radius, y + radius, radius, 180, 270, color, color, 10, 1, true)
    dxDrawCircle(x + w - radius, y + radius, radius, 270, 360, color, color, 10, 1, true)
    dxDrawCircle(x + radius, y + h - radius, radius, 90, 180, color, color, 10, 1, true)
    dxDrawCircle(x + w - radius, y + h - radius, radius, 0, 90, color, color, 10, 1, true)
end

local function hit(id, x, y, w, h)
    hits[#hits + 1] = { id = id, x = x, y = y, w = w, h = h }
end

local function claimed(day)
    for _, value in ipairs(state.claimed or {}) do
        if tonumber(value) == tonumber(day) then
            return true
        end
    end
    return false
end

local function flameName(days)
    if days >= 7 then
        return "racha_f3.png"
    end
    if days >= 3 then
        return "racha_f2.png"
    end
    return "racha_f1.png"
end

local function iconName(kind)
    if kind == "vip" then
        return "premio_vip.png"
    end
    if kind == "car" then
        return "premio_carro.png"
    end
    return "premio_dinero.png"
end

local function drawIcon(name, x, y, size)
    local image = texture(name)
    if image then
        dxDrawImage(x, y, size, size, image, 0, 0, 0, tocolor(255, 255, 255, 255), true)
    end
end

local function button(id, x, y, w, h, label, fill, enabled)
    roundRect(x, y, w, h, fill, math.floor(h / 2))
    local color = enabled and tocolor(255, 255, 255, 245) or tocolor(180, 170, 170, 180)
    dxDrawText(label, x, y, x + w, y + h, color, 1, fontTitle, "center", "center", false, false, true)
    if enabled then
        hit(id, x, y, w, h)
    end
end

local function drawWheel(cx, cy, radius, angle)
    local colors = {
        { 150, 28, 36 },
        { 92, 18, 24 },
        { 196, 92, 28 },
        { 120, 24, 32 },
    }
    local sweep = 360 / 12
    for i = 1, 12 do
        local col = colors[(i % #colors) + 1]
        local a = angle + (i - 1) * sweep
        dxDrawCircle(cx, cy, radius, a, a + sweep - 0.8, tocolor(col[1], col[2], col[3], 235), tocolor(col[1], col[2], col[3], 235), 7, 1, true)
    end
    dxDrawCircle(cx, cy, radius * 0.46, 0, 360, tocolor(18, 8, 10, 245), tocolor(18, 8, 10, 245), 18, 1, true)
    local tip = cy - radius - 8
    dxDrawRectangle(cx - 7, tip, 14, 18, tocolor(255, 214, 120, 245), true)
end

local function drawRuleta(x, y, w, s)
    local cx = x + w * 0.38
    local cy = y + 188 * s
    local radius = 132 * s
    local now = getTickCount()
    local angle = spinFrom
    if spinning then
        local t = math.min(1, (now - spinStart) / math.max(1, spinMs))
        local inv = 1 - t
        angle = spinFrom + (980 * (1 - inv * inv * inv))
        if t >= 1 then
            spinning = false
        end
    end
    drawWheel(cx, cy, radius, angle)

    local prize = (not spinning) and type(state.pending) == "table" and state.pending or nil
    if spinning then
        dxDrawText("Girando", cx - 70 * s, cy - 16 * s, cx + 70 * s, cy + 18 * s, tocolor(255, 255, 255, 240), 1, fontTitle, "center", "center", false, false, true)
    elseif prize then
        drawIcon(iconName(prize.icon), cx - 18 * s, cy - 46 * s, 36 * s)
        dxDrawText(prize.label or "", cx - 90 * s, cy - 6 * s, cx + 90 * s, cy + 16 * s, tocolor(255, 255, 255, 245), 1, fontBody, "center", "center", true, false, true)
        dxDrawText(prize.rarity or "", cx - 90 * s, cy + 16 * s, cx + 90 * s, cy + 34 * s, tocolor(255, 214, 120, 240), 1, fontBody, "center", "center", false, false, true)
    else
        dxDrawText("Ruleta", cx - 70 * s, cy - 12 * s, cx + 70 * s, cy + 16 * s, tocolor(255, 255, 255, 240), 1, fontTitle, "center", "center", false, false, true)
    end

    local infoX = x + w * 0.66
    dxDrawText("Un giro por día.", infoX, y + 36 * s, x + w - 28 * s, y + 60 * s, tocolor(255, 255, 255, 230), 1, fontTitle, "left", "top", false, false, true)
    dxDrawText("VIP y $120.000.000 salen al 1%. Entre más caro el carro, más raro sale. Los VIP y los exclusivos no entran.", infoX, y + 64 * s, x + w - 24 * s, y + 160 * s, tocolor(220, 200, 200, 230), 1, fontBody, "left", "top", true, true, true)

    local by = y + 360 * s
    if prize and not spinning then
        button("claim", x + 150 * s, by, 200 * s, 42 * s, "Reclamar", tocolor(214, 92, 28, 240), true)
        button("reject", x + 370 * s, by, 200 * s, 42 * s, "Rechazar", tocolor(120, 28, 36, 235), true)
    else
        local enabled = state.canSpin and not spinning
        local label = spinning and "Girando" or (state.canSpin and "Girar" or "Vuelve mañana")
        button("spin", x + 250 * s, by, 220 * s, 44 * s, label, enabled and tocolor(214, 92, 28, 240) or tocolor(70, 40, 42, 220), enabled)
    end
end

local function drawRacha(x, y, w, s)
    local days = tonumber(state.streak) or 0
    local size = 92 * s
    drawIcon(flameName(days), x + 36 * s, y + 28 * s, size)
    dxDrawText("Día " .. days, x + 140 * s, y + 40 * s, x + 420 * s, y + 72 * s, tocolor(255, 255, 255, 245), 1, fontTitle, "left", "center", false, false, true)
    dxDrawText("Días seguidos conectado. Si faltas un día, la racha vuelve a empezar.", x + 140 * s, y + 74 * s, x + w - 28 * s, y + 110 * s, tocolor(220, 200, 200, 230), 1, fontBody, "left", "top", true, true, true)

    local slot = 58 * s
    local gap = 12 * s
    local rowX = x + 36 * s
    local rowY = y + 150 * s
    for day = 1, 7 do
        local sx = rowX + (day - 1) * (slot + gap)
        local on = days >= day
        roundRect(sx, rowY, slot, slot + 18 * s, on and tocolor(92, 28, 24, 230) or tocolor(32, 18, 20, 210), 12)
        if on then
            drawIcon(flameName(day), sx + 10 * s, rowY + 6 * s, slot - 20 * s)
        end
        dxDrawText(tostring(day), sx, rowY + slot - 8 * s, sx + slot, rowY + slot + 14 * s, tocolor(255, 255, 255, on and 245 or 120), 1, fontBody, "center", "center", false, false, true)
    end

    local cardW = 150 * s
    local cardH = 148 * s
    local cards = #C.streaks
    local totalW = cards * cardW + (cards - 1) * 12 * s
    local cx = x + (w - totalW) / 2
    local cy = y + 250 * s
    for index, row in ipairs(C.streaks) do
        local sx = cx + (index - 1) * (cardW + 12 * s)
        local ready = days >= row.day and not claimed(row.day)
        local done = claimed(row.day)
        roundRect(sx, cy, cardW, cardH, done and tocolor(36, 48, 32, 230) or tocolor(28, 14, 16, 230), 14)
        drawIcon("premio_dinero.png", sx + (cardW - 42 * s) / 2, cy + 12 * s, 42 * s)
        dxDrawText("Día " .. row.day, sx + 6, cy + 58 * s, sx + cardW - 6, cy + 78 * s, tocolor(255, 214, 120, 240), 1, fontBody, "center", "center", false, false, true)
        dxDrawText(C.moneyLabel(row.money), sx + 6, cy + 78 * s, sx + cardW - 6, cy + 100 * s, tocolor(255, 255, 255, 240), 1, fontBody, "center", "center", false, false, true)
        local label = done and "Listo" or (ready and "Reclamar" or "Bloqueado")
        button("day:" .. row.day, sx + 14 * s, cy + cardH - 38 * s, cardW - 28 * s, 28 * s, label, ready and tocolor(214, 92, 28, 240) or tocolor(58, 32, 34, 210), ready)
    end
end

local function draw()
    if not open then
        return
    end
    ensureFonts()
    hits = {}
    local sw, sh = guiGetScreenSize()
    local s = math.min(1, (sw - 48) / DW, (sh - 48) / DH)
    local w, h = DW * s, DH * s
    local x, y = (sw - w) / 2, (sh - h) / 2
    dxDrawRectangle(0, 0, sw, sh, tocolor(0, 0, 0, 90), true)
    roundRect(x, y, w, h, tocolor(16, 8, 10, 242), 18)
    roundRect(x + 10 * s, y + 10 * s, w - 20 * s, 58 * s, tocolor(28, 12, 14, 230), 14)

    local tabW, tabH = 150 * s, 34 * s
    local tabY = y + 22 * s
    local tabX = x + (w - (tabW * 2 + 12 * s)) / 2
    button("tab:ruleta", tabX, tabY, tabW, tabH, "Ruleta", tab == "ruleta" and tocolor(214, 92, 28, 245) or tocolor(48, 22, 26, 230), true)
    button("tab:racha", tabX + tabW + 12 * s, tabY, tabW, tabH, "Racha", tab == "racha" and tocolor(214, 92, 28, 245) or tocolor(48, 22, 26, 230), true)

    local close = 32 * s
    local cx, cy = x + w - close - 18 * s, y + 22 * s
    roundRect(cx, cy, close, close, tocolor(150, 28, 36, 240), 8)
    dxDrawText("X", cx, cy, cx + close, cy + close, tocolor(255, 255, 255, 245), 1, fontTitle, "center", "center", false, false, true)
    hit("close", cx, cy, close, close)

    if tab == "racha" then
        drawRacha(x + 16 * s, y + 84 * s, w - 32 * s, s)
    else
        drawRuleta(x + 16 * s, y + 84 * s, w - 32 * s, s)
    end
end

local function setCursor(on)
    if on and not cursorOn then
        showCursor(true)
        cursorOn = true
    elseif not on and cursorOn then
        showCursor(false)
        cursorOn = false
    end
end

local function setOpen(on, which)
    open = on and true or false
    if which == "racha" or which == "ruleta" then
        tab = which
    end
    if open then
        if not rendering then
            addEventHandler("onClientRender", root, draw)
            rendering = true
        end
        setCursor(true)
    else
        if rendering then
            removeEventHandler("onClientRender", root, draw)
            rendering = false
        end
        setCursor(false)
        spinning = false
    end
end

local function press(id)
    if id == "close" then
        setOpen(false)
    elseif id == "tab:ruleta" then
        tab = "ruleta"
    elseif id == "tab:racha" then
        tab = "racha"
    elseif id == "spin" then
        if state.canSpin and not spinning and type(state.pending) ~= "table" then
            triggerServerEvent("crp_ruleta:spin", resourceRoot)
        end
    elseif id == "claim" then
        if not spinning then
            triggerServerEvent("crp_ruleta:claim", resourceRoot)
        end
    elseif id == "reject" then
        if not spinning then
            triggerServerEvent("crp_ruleta:reject", resourceRoot)
        end
    elseif id:sub(1, 4) == "day:" then
        triggerServerEvent("crp_ruleta:claimDay", resourceRoot, tonumber(id:sub(5)))
    end
end

addEventHandler("onClientClick", root, function(button, pressed)
    if not open or button ~= "left" or pressed ~= "down" then
        return
    end
    local cx, cy = getCursorPosition()
    if not cx then
        return
    end
    local sw, sh = guiGetScreenSize()
    cx, cy = cx * sw, cy * sh
    for i = #hits, 1, -1 do
        local box = hits[i]
        if cx >= box.x and cx <= box.x + box.w and cy >= box.y and cy <= box.y + box.h then
            press(box.id)
            return
        end
    end
end)

addEventHandler("onClientKey", root, function(key, down)
    if open and down and key == "escape" then
        setOpen(false)
        cancelEvent()
    end
end)

addEvent("crp_ruleta:state", true)
addEventHandler("crp_ruleta:state", resourceRoot, function(data, which)
    if type(data) == "table" then
        state = data
    end
    if type(state.pending) == "table" then
        spinning = false
    end
    setOpen(true, which)
end)

addEvent("crp_ruleta:result", true)
addEventHandler("crp_ruleta:result", resourceRoot, function(pending, ms)
    state.pending = pending
    state.canSpin = false
    spinning = true
    spinFrom = math.random(0, 360)
    spinMs = tonumber(ms) or C.spinMs
    spinStart = getTickCount()
    tab = "ruleta"
    setOpen(true, "ruleta")
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    setCursor(false)
end)
