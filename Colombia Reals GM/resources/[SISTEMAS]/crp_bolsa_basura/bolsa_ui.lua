--[[
    Tema visual alineado con PanelAyuda (1920x1080 base, rojo Reals, cards oscuras).
]]

BolsaUI = {}

local BASE_W, BASE_H = 1920, 1080
local sx, sy = guiGetScreenSize()
local scale = 1
local offsetX, offsetY = 0, 0

BolsaUI.COL_RED = tocolor(220, 20, 20, 255)
BolsaUI.COL_RED_HOVER = tocolor(235, 32, 28, 255)
BolsaUI.COL_RED_DIM = tocolor(220, 20, 20, 220)
BolsaUI.COL_PANEL = tocolor(14, 14, 16, 245)
BolsaUI.COL_CARD = tocolor(20, 20, 22, 130)
BolsaUI.COL_CARD_HOV = tocolor(24, 24, 28, 175)
BolsaUI.COL_CARD_SEL = tocolor(26, 22, 24, 200)
BolsaUI.COL_TEXT = tocolor(255, 255, 255, 255)
BolsaUI.COL_TEXT_DIM = tocolor(200, 200, 205, 255)
BolsaUI.COL_TEXT_MUTED = tocolor(180, 180, 185, 255)
BolsaUI.COL_BTN_CANCEL = tocolor(35, 35, 40, 230)
BolsaUI.COL_BTN_CANCEL_HOV = tocolor(55, 55, 60, 240)

function BolsaUI.updateMetrics()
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

function BolsaUI.drawRect(x, y, w, h, color)
    dxDrawRectangle(toX(x), toY(y), w * scale, h * scale, color, true)
end

function BolsaUI.drawRounded(x, y, w, h, radius, color, borderColor)
    dxDrawRoundedRectangle(toX(x), toY(y), w * scale, h * scale, radius * scale, color, true, borderColor)
end

function BolsaUI.drawText(text, x, y, w, h, color, font, alignX, alignY, wordBreak)
    if not text or text == "" then
        return
    end
    local x1, y1 = toX(x), toY(y)
    local x2, y2 = toX(x + w), toY(y + h)
    font = font or "default-bold"
    alignX = alignX or "left"
    alignY = alignY or "top"
    color = color or BolsaUI.COL_TEXT
    dxDrawText(text, x1 + 1, y1 + 1, x2 + 1, y2 + 1, tocolor(0, 0, 0, 200), 1, font, alignX, alignY, true, wordBreak == true, true)
    dxDrawText(text, x1, y1, x2, y2, color, 1, font, alignX, alignY, true, wordBreak == true, true)
end

function BolsaUI.cursorInZone(x, y, w, h)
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

function BolsaUI.panelRect(w, h)
    BolsaUI.updateMetrics()
    return (BASE_W - w) / 2, (BASE_H - h) / 2, w, h
end

function BolsaUI.withAlpha(color, alphaMul)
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
