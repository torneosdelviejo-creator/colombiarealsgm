--[[
    ui_utils.lua — tema PanelAyuda (oscuro + rojo Reals), escala 1920x1080.
    Misma base que crp_bolsa_basura/bolsa_ui.lua + componentes de tattoo shop.
]]

RadarUI = {}

local BASE_W, BASE_H = 1920, 1080
local sx, sy = guiGetScreenSize()
local scale = 1
local offsetX, offsetY = 0, 0

RadarUI.COL_RED = tocolor(220, 20, 20, 255)
RadarUI.COL_RED_HOVER = tocolor(235, 32, 28, 255)
RadarUI.COL_RED_DIM = tocolor(220, 20, 20, 220)
RadarUI.COL_PANEL = tocolor(14, 14, 16, 248)
RadarUI.COL_CARD = tocolor(20, 20, 22, 140)
RadarUI.COL_CARD_HOV = tocolor(24, 24, 28, 185)
RadarUI.COL_CARD_SEL = tocolor(26, 22, 24, 210)
RadarUI.COL_TEXT = tocolor(255, 255, 255, 255)
RadarUI.COL_TEXT_DIM = tocolor(200, 200, 205, 255)
RadarUI.COL_TEXT_MUTED = tocolor(180, 180, 185, 255)
RadarUI.COL_BTN_CANCEL = tocolor(35, 35, 40, 230)
RadarUI.COL_BTN_CANCEL_HOV = tocolor(55, 55, 60, 240)
RadarUI.COL_BORDER = tocolor(55, 55, 60, 200)

local fonts = {}
local lastFontScale = -1

function RadarUI.updateMetrics()
    sx, sy = guiGetScreenSize()
    scale = math.min(sx / BASE_W, sy / BASE_H)
    offsetX = (sx - BASE_W * scale) / 2
    offsetY = (sy - BASE_H * scale) / 2
end

local function toX(x)
    return offsetX + x * scale
end

local function toY(y)
    return offsetY + y * scale
end

function RadarUI.drawRect(x, y, w, h, color)
    dxDrawRectangle(toX(x), toY(y), w * scale, h * scale, color, true)
end

function RadarUI.drawRounded(x, y, w, h, radius, color, borderColor)
    dxDrawRadarRoundedRectangle(toX(x), toY(y), w * scale, h * scale, radius * scale, color, true, borderColor)
end

--[[ Alturas mínimas de línea (evitan recorte con clip) ]]
RadarUI.LINE_TITLE = 32
RadarUI.LINE_BODY = 22
RadarUI.LINE_SMALL = 20
RadarUI.LABEL_GAP = 10
RadarUI.BLOCK_GAP = 14

function RadarUI.drawText(text, x, y, w, h, color, font, alignX, alignY, wordBreak)
    if not text or text == "" then
        return
    end
    h = h or RadarUI.LINE_BODY
    local x1, y1 = toX(x), toY(y)
    local x2, y2 = toX(x + w), toY(y + h)
    font = font or "default-bold"
    alignX = alignX or "left"
    alignY = alignY or "top"
    color = color or RadarUI.COL_TEXT
    -- clip=false en líneas simples: el texto no se corta si la caja es justa
    local clip = wordBreak == true
    dxDrawText(text, x1 + 1, y1 + 1, x2 + 1, y2 + 1, tocolor(0, 0, 0, 200), 1, font, alignX, alignY, clip, wordBreak == true, true)
    dxDrawText(text, x1, y1, x2, y2, color, 1, font, alignX, alignY, clip, wordBreak == true, true)
end

function RadarUI.cursorInZone(x, y, w, h)
    if not isCursorShowing() then
        return false
    end
    local cx, cy = getCursorPosition()
    if not cx then
        return false
    end
    cx, cy = cx * sx, cy * sy
    local x1, y1 = toX(x), toY(y)
    local x2, y2 = x1 + w * scale, y1 + h * scale
    return cx >= x1 and cx <= x2 and cy >= y1 and cy <= y2
end

function RadarUI.panelRect(w, h)
    RadarUI.updateMetrics()
    return (BASE_W - w) / 2, (BASE_H - h) / 2, w, h
end

function RadarUI.withAlpha(color, alphaMul)
    alphaMul = alphaMul or 1
    if type(color) ~= "number" then
        return tocolor(255, 255, 255, math.floor(255 * alphaMul))
    end
    local a = bitExtract(color, 24, 8)
    local r = bitExtract(color, 16, 8)
    local g = bitExtract(color, 8, 8)
    local b = bitExtract(color, 0, 8)
    return tocolor(r, g, b, math.floor(a * alphaMul))
end

function RadarUI.loadFonts()
    RadarUI.updateMetrics()
    if fonts.title and math.abs(scale - lastFontScale) < 0.04 then
        return
    end
    RadarUI.destroyFonts()
    lastFontScale = scale
    local fs = scale
    local fontPath = "assets/fonts/Montserrat-Medium.ttf"
    fonts.title = dxCreateFont(fontPath, math.max(14, math.floor(20 * fs)), false, "cleartype") or "default-bold"
    fonts.bold = dxCreateFont(fontPath, math.max(11, math.floor(13 * fs)), false, "cleartype") or "default-bold"
    fonts.body = dxCreateFont(fontPath, math.max(10, math.floor(12 * fs)), false, "cleartype") or "default"
    fonts.small = dxCreateFont(fontPath, math.max(9, math.floor(11 * fs)), false, "cleartype") or "default"
end

function RadarUI.font(kind)
    RadarUI.loadFonts()
    return fonts[kind] or fonts.body
end

function RadarUI.destroyFonts()
    for k, font in pairs(fonts) do
        if isElement(font) then
            destroyElement(font)
        end
        fonts[k] = nil
    end
    lastFontScale = -1
end

--[[ ============================ Componentes ============================ ]]

function RadarUI.panelFrame(px, py, w, h, alpha, headerLineY)
    alpha = alpha or 1
    headerLineY = headerLineY or 58
    RadarUI.drawRounded(px - 2, py - 2, w + 4, h + 4, 14, RadarUI.withAlpha(tocolor(0, 0, 0, 120), alpha))
    RadarUI.drawRounded(px, py, w, h, 12, RadarUI.withAlpha(RadarUI.COL_PANEL, alpha))
    RadarUI.drawRounded(px + 20, py, w - 40, 3, 2, RadarUI.withAlpha(RadarUI.COL_RED, alpha))
    RadarUI.drawRect(px + 20, py + headerLineY, w - 40, 1, RadarUI.withAlpha(RadarUI.COL_BORDER, alpha * 0.4))
end

function RadarUI.chip(px, py, w, h, label, hovered, alpha)
    alpha = alpha or 1
    local bg = hovered and RadarUI.COL_CARD_HOV or RadarUI.COL_CARD
    RadarUI.drawRounded(px, py, w, h, 6, RadarUI.withAlpha(bg, alpha))
    RadarUI.drawText(label, px, py, w, h, RadarUI.withAlpha(hovered and RadarUI.COL_TEXT or RadarUI.COL_TEXT_DIM, alpha),
        RadarUI.font("small"), "center", "center")
end

function RadarUI.button(px, py, w, h, label, primary, hovered, alpha, id)
    alpha = alpha or 1
    local bg = primary
        and (hovered and RadarUI.COL_RED_HOVER or RadarUI.COL_RED_DIM)
        or (hovered and RadarUI.COL_BTN_CANCEL_HOV or RadarUI.COL_BTN_CANCEL)
    RadarUI.drawRounded(px, py, w, h, 8, RadarUI.withAlpha(bg, alpha))
    RadarUI.drawText(label, px, py, w, h, RadarUI.withAlpha(RadarUI.COL_TEXT, alpha),
        RadarUI.font("bold"), "center", "center")
    return hovered and id or nil
end

function RadarUI.tab(px, py, w, h, label, active, hovered, alpha)
    alpha = alpha or 1
    h = math.max(h, 36)
    if active then
        RadarUI.drawRounded(px, py, w, h, 8, RadarUI.withAlpha(tocolor(220, 20, 20, 45), alpha))
        RadarUI.drawRounded(px, py + 6, 3, h - 12, 2, RadarUI.withAlpha(RadarUI.COL_RED, alpha))
    elseif hovered then
        RadarUI.drawRounded(px, py, w, h, 8, RadarUI.withAlpha(RadarUI.COL_CARD_HOV, alpha))
    end
    local col = active and RadarUI.COL_TEXT or (hovered and RadarUI.COL_TEXT_DIM or RadarUI.COL_TEXT_MUTED)
    RadarUI.drawText(label, px + 14, py, w - 18, h, RadarUI.withAlpha(col, alpha), RadarUI.font(active and "bold" or "small"), "left", "center")
end

function RadarUI.settingRow(px, py, w, h, title, subtitle, alpha)
    alpha = alpha or 1
    h = math.max(h, 52)
    RadarUI.drawRounded(px, py, w, h, 10, RadarUI.withAlpha(RadarUI.COL_CARD, alpha))
    RadarUI.drawRounded(px, py + 8, 4, h - 16, 2, RadarUI.withAlpha(RadarUI.COL_RED_DIM, alpha * 0.85))
    RadarUI.drawText(title, px + 16, py + 10, w - 32, RadarUI.LINE_BODY, RadarUI.withAlpha(RadarUI.COL_TEXT, alpha), RadarUI.font("bold"), "left", "top")
    if subtitle and subtitle ~= "" then
        RadarUI.drawText(subtitle, px + 16, py + 30, w - 32, RadarUI.LINE_SMALL, RadarUI.withAlpha(RadarUI.COL_TEXT_MUTED, alpha), RadarUI.font("small"), "left", "top")
    end
end

function RadarUI.segment(px, py, w, h, labels, selected, idPrefix, alpha)
    alpha = alpha or 1
    local n = #labels
    local gap = 5
    local bw = (w - gap * (n - 1)) / n
    local hovered = nil
    for i = 1, n do
        local bx = px + (i - 1) * (bw + gap)
        local active = selected == i
        local hover = RadarUI.cursorInZone(bx, py, bw, h)
        if hover then
            hovered = idPrefix .. i
        end
        local bg = active and RadarUI.COL_RED_DIM or (hover and RadarUI.COL_CARD_HOV or RadarUI.COL_BTN_CANCEL)
        RadarUI.drawRounded(bx, py, bw, h, 6, RadarUI.withAlpha(bg, alpha))
        local fg = active and RadarUI.COL_TEXT or RadarUI.COL_TEXT_DIM
        RadarUI.drawText(labels[i], bx + 4, py, bw - 8, h, RadarUI.withAlpha(fg, alpha), RadarUI.font("small"), "center", "center")
    end
    return hovered
end

function RadarUI.toggleRow(px, py, w, h, label, subtitle, on, id, alpha)
    alpha = alpha or 1
    h = math.max(h, 58)
    RadarUI.drawRounded(px, py, w, h, 10, RadarUI.withAlpha(RadarUI.COL_CARD, alpha))
    RadarUI.drawRounded(px, py + 8, 4, h - 16, 2, RadarUI.withAlpha(RadarUI.COL_RED_DIM, alpha * 0.85))
    RadarUI.drawText(label, px + 16, py + 10, w - 80, RadarUI.LINE_BODY, RadarUI.withAlpha(RadarUI.COL_TEXT, alpha), RadarUI.font("bold"), "left", "top")
    if subtitle and subtitle ~= "" then
        RadarUI.drawText(subtitle, px + 16, py + 30, w - 80, RadarUI.LINE_SMALL, RadarUI.withAlpha(RadarUI.COL_TEXT_MUTED, alpha), RadarUI.font("small"), "left", "top")
    end
    local trackW, trackH = 46, 24
    local tx = px + w - trackW - 14
    local ty = py + (h - trackH) / 2
    local hover = RadarUI.cursorInZone(px, py, w, h)
    local trackCol = on and RadarUI.COL_RED_DIM or RadarUI.COL_BTN_CANCEL
    RadarUI.drawRounded(tx, ty, trackW, trackH, 12, RadarUI.withAlpha(trackCol, alpha))
    local knob = trackH - 6
    local kx = on and (tx + trackW - knob - 3) or (tx + 3)
    RadarUI.drawRounded(kx, ty + 3, knob, knob, knob / 2, RadarUI.withAlpha(RadarUI.COL_TEXT, alpha))
    if hover then
        return id
    end
    return nil
end

function RadarUI.drawImageContain(px, py, boxW, boxH, texture, alpha, forceSquare)
    if not texture or not isElement(texture) then
        return
    end
    alpha = alpha or 1
    local tw, th = dxGetMaterialSize(texture)
    if not tw or tw <= 0 then
        tw, th = 1, 1
    end

    local padX, padY = 10, 6
    local availW = boxW - padX * 2
    local availH = boxH - padY * 2
    if forceSquare then
        local side = math.min(availW, availH)
        availW, availH = side, side
    end

    local sc = math.min(availW / tw, availH / th)
    local dw, dh = tw * sc, th * sc
    local bx = px + (boxW - dw) / 2
    local by = py + (boxH - dh) / 2
    dxDrawImage(
        toX(bx), toY(by), dw * scale, dh * scale,
        texture, 0, 0, 0,
        RadarUI.withAlpha(tocolor(255, 255, 255, 235), alpha),
        true
    )
end

function RadarUI.sliderRow(px, py, w, h, label, value, minV, maxV, id, alpha, opts)
    alpha = alpha or 1
    opts = opts or {}
    h = math.max(h, 58)
    value = tonumber(value) or minV
    minV, maxV = tonumber(minV) or 0, tonumber(maxV) or 1

    RadarUI.drawRounded(px, py, w, h, 10, RadarUI.withAlpha(RadarUI.COL_CARD, alpha))
    RadarUI.drawRounded(px, py + 8, 4, h - 16, 2, RadarUI.withAlpha(RadarUI.COL_RED_DIM, alpha * 0.85))
    RadarUI.drawText(label, px + 16, py + 10, w - 72, RadarUI.LINE_BODY, RadarUI.withAlpha(RadarUI.COL_TEXT, alpha), RadarUI.font("bold"), "left", "top")

    local pctText
    if opts.format == "px" then
        pctText = ("%dpx"):format(math.floor(value + 0.5))
    else
        pctText = ("%d%%"):format(math.floor(((value - minV) / (maxV - minV)) * 100 + 0.5))
    end
    RadarUI.drawText(pctText, px + w - 62, py + 10, 46, RadarUI.LINE_BODY,
        RadarUI.withAlpha(RadarUI.COL_TEXT, alpha), RadarUI.font("bold"), "right", "center")

    local trackX = px + 16
    local trackW = w - 32
    local trackY = py + h - 15
    local trackH = 5
    RadarUI.drawRounded(trackX, trackY, trackW, trackH, 3, RadarUI.withAlpha(RadarUI.COL_BTN_CANCEL, alpha))
    local pct = CRPMath.clamp((value - minV) / (maxV - minV), 0, 1)
    local fillW = math.max(8, trackW * pct)
    RadarUI.drawRounded(trackX, trackY, fillW, trackH, 3, RadarUI.withAlpha(RadarUI.COL_RED_DIM, alpha))
    local thumb = 11
    RadarUI.drawRounded(trackX + fillW - thumb / 2, trackY - 3, thumb, thumb, 6, RadarUI.withAlpha(RadarUI.COL_TEXT, alpha))
    if RadarUI.cursorInZone(trackX, trackY - 6, trackW, trackH + 12) then
        return id
    end
    return nil
end

function RadarUI.positionGrid(px, py, cellSize, selected, idPrefix, alpha)
    alpha = alpha or 1
    local gap = 5
    local gridW = cellSize * 3 + gap * 2
    local gridH = gridW

    RadarUI.drawRounded(px - 10, py - 10, gridW + 20, gridH + 20, 10, RadarUI.withAlpha(RadarUI.COL_CARD, alpha * 0.9))

    local hovered = nil
    for row = 1, 3 do
        for col = 1, 3 do
            local idx = (row - 1) * 3 + col
            local cx = px + (col - 1) * (cellSize + gap)
            local cy = py + (row - 1) * (cellSize + gap)
            local active = selected == idx
            local hover = RadarUI.cursorInZone(cx, cy, cellSize, cellSize)
            if hover then
                hovered = idPrefix .. idx
            end
            local bg = active and RadarUI.COL_RED_DIM or (hover and RadarUI.COL_CARD_HOV or RadarUI.COL_BTN_CANCEL)
            RadarUI.drawRounded(cx, cy, cellSize, cellSize, 6, RadarUI.withAlpha(bg, alpha))
            if active then
                drawRadarPanelIcon("check", cx + cellSize / 2 - 7, cy + cellSize / 2 - 7, 14, 14, RadarUI.withAlpha(RadarUI.COL_TEXT, alpha))
            end
        end
    end
    return hovered, gridW, gridH
end

function RadarUI.previewCard(px, py, w, h, title, texture, label, alpha, opts)
    alpha = alpha or 1
    opts = opts or {}

    RadarUI.drawRounded(px, py, w, h, 10, RadarUI.withAlpha(RadarUI.COL_CARD, alpha))
    RadarUI.drawText(title, px + 12, py + 10, w - 24, RadarUI.LINE_SMALL, RadarUI.withAlpha(RadarUI.COL_TEXT_DIM, alpha), RadarUI.font("small"), "left", "top")

    local imgY = py + 30
    local imgH = h - (label and 52 or 38)
    RadarUI.drawImageContain(px, imgY, w, imgH, texture, alpha, opts.square == true)

    if label and label ~= "" then
        RadarUI.drawText(label, px + 8, py + h - 26, w - 16, RadarUI.LINE_SMALL,
            RadarUI.withAlpha(RadarUI.COL_TEXT_MUTED, alpha), RadarUI.font("small"), "center", "center")
    end
end

function RadarUI.getSliderValue(px, trackW, minV, maxV)
    local cx = getCursorPosition()
    if not cx then
        return nil
    end
    cx = cx * sx
    local x1 = toX(px)
    local pct = CRPMath.clamp((cx - x1) / (trackW * scale), 0, 1)
    return minV + pct * (maxV - minV)
end
