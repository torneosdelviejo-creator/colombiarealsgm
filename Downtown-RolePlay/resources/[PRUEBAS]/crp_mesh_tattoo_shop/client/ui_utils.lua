--[[ Utilidades DX — tienda de tatuajes (placas PNG estilo crp_accesorios, scripts/gen-mesh-shop-plates.mjs) ]]

TattooUI = {}

local sw, sh = guiGetScreenSize()
TattooUI.screenW, TattooUI.screenH = sw, sh
TattooUI.scale = 1

local FONT_DIR = "assets/fonts/"
local fonts = {}
local plates = {}

local PLATE_SIZE = {
    panel = { 470, 600 },
    tab = { 112, 32 },
    tab_hover = { 112, 32 },
    tab_on = { 112, 32 },
    row = { 322, 48 },
    row_hover = { 322, 48 },
    row_on = { 322, 48 },
    chip = { 22, 22 },
    chip_hover = { 22, 22 },
    chip_val = { 30, 22 },
    close = { 28, 28 },
    close_hover = { 28, 28 },
    btn = { 200, 40 },
    btn_hover = { 200, 40 },
    btn_ghost = { 112, 40 },
    btn_ghost_hover = { 112, 40 },
    hint = { 380, 48 },
    prompt = { 420, 44 },
}

local function rgba(c, a)
    a = a or (c[4] or 255)
    return tocolor(c[1] or 255, c[2] or 255, c[3] or 255, a)
end

TattooUI.rgba = rgba

local function S(n)
    return math.max(1, math.floor(n * TattooUI.scale + 0.5))
end

TattooUI.S = S

--- Geometría del panel en píxeles de pantalla. Todo escala con el mismo factor.
function TattooUI.layout()
    local s = math.max(0.6, math.min(1, (sh - 48) / 600, (sw - 360) / 520))
    TattooUI.scale = s
    local pw, ph = S(470), S(600)
    local px = sw - pw - S(28)
    local py = math.max(24, math.floor((sh - ph) / 2))
    local L = {
        s = s,
        px = px,
        py = py,
        pw = pw,
        ph = ph,
        sideX = px + S(12),
        tabW = S(112),
        tabH = S(32),
        tabStep = S(36),
        listTop = py + S(82),
        listH = S(458),
        contentX = px + S(136),
        contentW = S(322),
        rowStep = S(52),
        rowH = S(48),
        arrow = S(22),
        chipVal = S(30),
        chipGap = S(5),
        stepperPad = S(12),
        footY = py + S(548),
        btnH = S(40),
        cancelX = px + S(14),
        cancelW = S(112),
        buyX = px + S(256),
        buyW = S(200),
        closeX = px + S(428),
        closeY = py + S(18),
        closeS = S(28),
    }
    L.stepperW = L.arrow * 2 + L.chipVal + L.chipGap * 2
    return L
end

function TattooUI.loadPlates()
    if plates.panel and isElement(plates.panel) then
        return
    end
    for name in pairs(PLATE_SIZE) do
        local tex = dxCreateTexture("assets/ui/" .. name .. ".png", "argb", true, "clamp")
        if tex then
            plates[name] = tex
        end
    end
end

function TattooUI.blit(name, x, y)
    TattooUI.loadPlates()
    local sz = PLATE_SIZE[name]
    local tex = plates[name]
    if not sz or not tex or not isElement(tex) then
        return false
    end
    dxDrawImage(x, y, S(sz[1]), S(sz[2]), tex, 0, 0, 0, tocolor(255, 255, 255, 255), true)
    return true
end

local function blitOr(name, x, y, w, h, color)
    if not TattooUI.blit(name, x, y) then
        dxDrawRectangle(x, y, w, h, color, true)
    end
end

local function fontScale()
    return math.max(0.75, math.min(1.4, sh / 1080))
end

local function loadFont(path, size)
    local f = dxCreateFont(path, math.max(1, math.floor(size * fontScale() + 0.5)))
    return isElement(f) and f or nil
end

function TattooUI.loadFonts()
    if fonts.loaded then
        return
    end
    fonts.loaded = true
    fonts.title = loadFont(FONT_DIR .. "bold.ttf", 15)
    fonts.button = loadFont(FONT_DIR .. "bold.ttf", 12)
    fonts.body = loadFont(FONT_DIR .. "medium.ttf", 11)
    fonts.small = loadFont(FONT_DIR .. "regular.ttf", 10)
end

function TattooUI.font(kind)
    TattooUI.loadFonts()
    if kind == "title" then
        return fonts.title or "default-bold"
    elseif kind == "button" then
        return fonts.button or "default-bold"
    elseif kind == "small" then
        return fonts.small or "default"
    end
    return fonts.body or "default"
end

function TattooUI.destroyFonts()
    for k, f in pairs(fonts) do
        if isElement(f) then
            destroyElement(f)
        end
        fonts[k] = nil
    end
end

local function drawText(text, x, y, w, h, color, font, alignX, alignY)
    if not text or text == "" then
        return
    end
    alignX = alignX or "left"
    alignY = alignY or "center"
    dxDrawText(text, x + 1, y + 1, x + w + 1, y + h + 1, tocolor(0, 0, 0, 200), 1, font, alignX, alignY, true, false, true)
    dxDrawText(text, x, y, x + w, y + h, color, 1, font, alignX, alignY, true, false, true)
end

TattooUI.drawText = drawText

function TattooUI.isMouseIn(x, y, w, h)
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

function TattooUI.panel(x, y, w, h)
    blitOr("panel", x, y, w, h, rgba(MeshTattooShopConfig.theme.panel, 245))
end

function TattooUI.close(x, y, hovered)
    local t = MeshTattooShopConfig.theme
    local s = S(28)
    blitOr(hovered and "close_hover" or "close", x, y, s, s, rgba(t.card, 220))
    drawText("X", x, y, s, s, hovered and rgba(t.text, 255) or rgba(t.textDim, 255), TattooUI.font("small"), "center", "center")
end

function TattooUI.arrow(x, y, text, hovered)
    local t = MeshTattooShopConfig.theme
    local s = S(22)
    blitOr(hovered and "chip_hover" or "chip", x, y, s, s, rgba(t.card, 220))
    drawText(text, x, y, s, s, hovered and rgba(t.text, 255) or rgba(t.textDim, 255), TattooUI.font("small"), "center", "center")
end

function TattooUI.valueChip(x, y, text)
    local t = MeshTattooShopConfig.theme
    blitOr("chip_val", x, y, S(30), S(22), rgba({ 6, 6, 7 }, 255))
    drawText(text, x, y, S(30), S(22), rgba(t.text, 255), TattooUI.font("small"), "center", "center")
end

function TattooUI.button(x, y, w, h, label, variant, hovered)
    local t = MeshTattooShopConfig.theme
    local name
    if variant == "primary" then
        name = hovered and "btn_hover" or "btn"
    else
        name = hovered and "btn_ghost_hover" or "btn_ghost"
    end
    blitOr(name, x, y, w, h, rgba(t.card, 230))
    local fg = variant == "primary" and tocolor(255, 255, 255, 255) or rgba(t.text, 255)
    drawText(label, x, y, w, h, fg, TattooUI.font("button"), "center", "center")
end

function TattooUI.tab(x, y, w, h, label, active, hovered)
    local t = MeshTattooShopConfig.theme
    blitOr(active and "tab_on" or (hovered and "tab_hover" or "tab"), x, y, w, h, rgba(t.card, 220))
    local col = active and rgba(t.text, 255) or rgba(t.textDim, hovered and 255 or 210)
    drawText(label, x + S(12), y, w - S(16), h, col, TattooUI.font(active and "button" or "small"), "left", "center")
end

function TattooUI.itemRow(x, y, w, h, title, subtitle, selected, hovered, rightReserve)
    rightReserve = rightReserve or S(12)
    local t = MeshTattooShopConfig.theme
    blitOr(selected and "row_on" or (hovered and "row_hover" or "row"), x, y, w, h, rgba(t.card, 200))
    local tx = x + (selected and S(16) or S(14))
    local textW = math.max(20, (x + w) - tx - S(12) - rightReserve)
    if subtitle and subtitle ~= "" then
        drawText(title, tx, y + S(5), textW, S(22), rgba(t.text, 255), TattooUI.font("body"), "left", "top")
        drawText(subtitle, tx, y + h - S(24), textW, S(20), rgba(t.textDim, 255), TattooUI.font("small"), "left", "top")
    else
        drawText(title, tx, y, textW, h, rgba(t.text, 255), TattooUI.font("body"), "left", "center")
    end
end

function TattooUI.hint(x, y, text)
    local t = MeshTattooShopConfig.theme
    blitOr("hint", x, y, S(380), S(48), rgba(t.panel, 210))
    drawText(text, x + S(16), y, S(380) - S(28), S(48), rgba(t.muted, 255), TattooUI.font("small"), "left", "center")
end

--- Aviso "[E] ..." del marcador, centrado abajo. Escala fija 1: va fuera del panel.
function TattooUI.prompt(text)
    local t = MeshTattooShopConfig.theme
    local old = TattooUI.scale
    TattooUI.scale = 1
    local w, h = 420, 44
    local x, y = math.floor((sw - w) / 2), sh - 96
    blitOr("prompt", x, y, w, h, rgba(t.panel, 235))
    drawText(text, x + 28, y, w - 40, h, rgba(t.text, 255), TattooUI.font("body"), "left", "center")
    TattooUI.scale = old
end

addEventHandler("onClientResourceStop", resourceRoot, function()
    for name, tex in pairs(plates) do
        if isElement(tex) then
            destroyElement(tex)
        end
        plates[name] = nil
    end
    TattooUI.destroyFonts()
end)
