--[[ Utilidades DX — tienda mesh (placas PNG estilo crp_accesorios, scripts/gen-mesh-shop-plates.mjs) ]]

ShopUI = {}

local sw, sh = guiGetScreenSize()
ShopUI.screenW, ShopUI.screenH = sw, sh
ShopUI.scale = 1

local fonts = {}
local plates = {}

local PLATE_SIZE = {
    panel = { 470, 600 },
    notes = { 300, 320 },
    tab = { 112, 32 },
    tab_hover = { 112, 32 },
    tab_on = { 112, 32 },
    row = { 322, 48 },
    row_hover = { 322, 48 },
    row_on = { 322, 48 },
    card = { 157, 78 },
    card_hover = { 157, 78 },
    card_on = { 157, 78 },
    thumb = { 58, 58 },
    chip = { 22, 22 },
    chip_hover = { 22, 22 },
    chip_val = { 30, 22 },
    close = { 28, 28 },
    close_hover = { 28, 28 },
    btn = { 200, 40 },
    btn_hover = { 200, 40 },
    btn_ghost = { 112, 40 },
    btn_ghost_hover = { 112, 40 },
    badge = { 52, 16 },
    hint = { 380, 48 },
    prompt = { 420, 44 },
}

local GREEN = { 34, 219, 119 }

local function rgba(c, a)
    a = a or 255
    return tocolor(c[1] or 255, c[2] or 255, c[3] or 255, a)
end

ShopUI.rgba = rgba

local function S(n)
    return math.max(1, math.floor(n * ShopUI.scale + 0.5))
end

ShopUI.S = S

--- Geometría del panel en píxeles de pantalla. Todo escala con el mismo factor.
function ShopUI.layout()
    local s = math.max(0.6, math.min(1, (sh - 48) / 600, (sw - 360) / 520))
    ShopUI.scale = s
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
        cardW = S(157),
        cardH = S(78),
        cardGap = S(8),
        cardStep = S(82),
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
        notesX = S(28),
        notesW = S(300),
        notesH = S(320),
    }
    L.stepperW = L.arrow * 2 + L.chipVal + L.chipGap * 2
    return L
end

function ShopUI.loadPlates()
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

function ShopUI.blit(name, x, y)
    ShopUI.loadPlates()
    local sz = PLATE_SIZE[name]
    local tex = plates[name]
    if not sz or not tex or not isElement(tex) then
        return false
    end
    dxDrawImage(x, y, S(sz[1]), S(sz[2]), tex, 0, 0, 0, tocolor(255, 255, 255, 255), true)
    return true
end

local function blitOr(name, x, y, w, h, color)
    if not ShopUI.blit(name, x, y) then
        dxDrawRectangle(x, y, w, h, color, true)
    end
end

function ShopUI.loadFonts()
    if fonts.title then
        return
    end
    fonts.title = dxCreateFont("fonts/bold.ttf", math.max(14, math.floor(sh / 54)), false, "cleartype") or "default-bold"
    fonts.body = dxCreateFont("fonts/medium.ttf", math.max(11, math.floor(sh / 72)), false, "cleartype") or "default"
    fonts.small = dxCreateFont("fonts/regular.ttf", math.max(10, math.floor(sh / 84)), false, "cleartype") or "default"
end

function ShopUI.font(kind)
    ShopUI.loadFonts()
    return fonts[kind] or fonts.body
end

function ShopUI.isMouseIn(x, y, w, h)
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

local function drawText(text, x, y, w, h, color, font, alignX, alignY)
    if not text or text == "" then
        return
    end
    alignX = alignX or "left"
    alignY = alignY or "center"
    dxDrawText(text, x + 1, y + 1, x + w + 1, y + h + 1, tocolor(0, 0, 0, 200), 1, font, alignX, alignY, true, false, true)
    dxDrawText(text, x, y, x + w, y + h, color, 1, font, alignX, alignY, true, false, true)
end

ShopUI.drawText = drawText

function ShopUI.panel(x, y, w, h)
    blitOr("panel", x, y, w, h, rgba(MeshShopConfig.theme.panel, 245))
end

function ShopUI.button(x, y, w, h, label, variant, hovered)
    local t = MeshShopConfig.theme
    local name
    if variant == "primary" then
        name = hovered and "btn_hover" or "btn"
    else
        name = hovered and "btn_ghost_hover" or "btn_ghost"
    end
    blitOr(name, x, y, w, h, rgba(t.card, 230))
    local fg = variant == "primary" and tocolor(255, 255, 255, 255) or rgba(t.text, 255)
    drawText(label, x, y, w, h, fg, ShopUI.font("body"), "center", "center")
end

function ShopUI.tab(x, y, w, h, label, active, hovered)
    local t = MeshShopConfig.theme
    blitOr(active and "tab_on" or (hovered and "tab_hover" or "tab"), x, y, w, h, rgba(t.card, 220))
    local col = active and rgba(t.text, 255) or rgba(t.textDim, hovered and 255 or 210)
    drawText(label, x + S(12), y, w - S(16), h, col, ShopUI.font(active and "body" or "small"), "left", "center")
end

function ShopUI.itemRow(x, y, w, h, title, subtitle, selected, hovered, rightReserve)
    rightReserve = rightReserve or S(12)
    local t = MeshShopConfig.theme
    blitOr(selected and "row_on" or (hovered and "row_hover" or "row"), x, y, w, h, rgba(t.card, 200))
    local tx = x + (selected and S(16) or S(14))
    local textW = math.max(20, (x + w) - tx - S(12) - rightReserve)
    if subtitle and subtitle ~= "" then
        drawText(title, tx, y + S(5), textW, S(22), rgba(t.text, 255), ShopUI.font("body"), "left", "top")
        drawText(subtitle, tx, y + h - S(24), textW, S(20), rgba(t.textDim, 255), ShopUI.font("small"), "left", "top")
    else
        drawText(title, tx, y, textW, h, rgba(t.text, 255), ShopUI.font("body"), "left", "center")
    end
end

function ShopUI.close(x, y, hovered)
    local t = MeshShopConfig.theme
    local s = S(28)
    blitOr(hovered and "close_hover" or "close", x, y, s, s, rgba(t.card, 220))
    drawText("X", x, y, s, s, hovered and rgba(t.text, 255) or rgba(t.textDim, 255), ShopUI.font("small"), "center", "center")
end

function ShopUI.arrow(x, y, text, hovered)
    local t = MeshShopConfig.theme
    local s = S(22)
    blitOr(hovered and "chip_hover" or "chip", x, y, s, s, rgba(t.card, 220))
    drawText(text, x, y, s, s, hovered and rgba(t.text, 255) or rgba(t.textDim, 255), ShopUI.font("small"), "center", "center")
end

function ShopUI.valueChip(x, y, text)
    local t = MeshShopConfig.theme
    blitOr("chip_val", x, y, S(30), S(22), rgba({ 6, 6, 7 }, 255))
    drawText(text, x, y, S(30), S(22), rgba(t.text, 255), ShopUI.font("small"), "center", "center")
end

function ShopUI.badge(x, y, text)
    blitOr("badge", x, y, S(52), S(16), rgba({ 12, 26, 18 }, 255))
    drawText(text, x, y, S(52), S(16), rgba(GREEN, 255), ShopUI.font("small"), "center", "center")
end

function ShopUI.hint(x, y, text)
    local t = MeshShopConfig.theme
    blitOr("hint", x, y, S(380), S(48), rgba(t.panel, 210))
    drawText(text, x + S(16), y, S(380) - S(28), S(48), rgba(t.muted, 255), ShopUI.font("small"), "left", "center")
end

--- Aviso "[E] ..." del marcador, centrado abajo. Escala fija 1: va fuera del panel.
function ShopUI.prompt(text)
    local t = MeshShopConfig.theme
    local old = ShopUI.scale
    ShopUI.scale = 1
    local w, h = 420, 44
    local x, y = math.floor((sw - w) / 2), sh - 96
    blitOr("prompt", x, y, w, h, rgba(t.panel, 235))
    drawText(text, x + 28, y, w - 40, h, rgba(t.text, 255), ShopUI.font("body"), "left", "center")
    ShopUI.scale = old
end

function ShopUI.patchNotes(x, y)
    local t = MeshShopConfig.theme
    local w, h = S(300), S(320)
    blitOr("notes", x, y, w, h, rgba(t.panel, 240))
    drawText("Parche 1.2", x + S(22), y + S(14), w - S(40), S(30), rgba(t.text, 255), ShopUI.font("title"), "left", "center")

    local lines = {
        "Se añadió función de armario.",
        "Nueva ropa en Torso y Gorras.",
        "Nuevas secciones en la tienda.",
        "Ahora va a haber ropa exclusiva por temporadas.",
    }
    local yy = y + S(66)
    local red = tocolor(239, 28, 49, 255)
    for i = 1, #lines do
        dxDrawRectangle(x + S(18), yy + S(7), S(6), S(2), red, true)
        drawText(lines[i], x + S(32), yy, w - S(50), S(44), rgba(t.textDim, 255), ShopUI.font("small"), "left", "top")
        yy = yy + S(52)
    end
end

function ShopUI.wardrobeCard(x, y, w, h, title, subtitle, thumb, selected, hovered, owned)
    local t = MeshShopConfig.theme
    blitOr(selected and "card_on" or (hovered and "card_hover" or "card"), x, y, w, h, rgba(t.card, 210))

    local thumbX, thumbY, thumbS = x + S(10), y + S(10), S(58)
    blitOr("thumb", thumbX, thumbY, thumbS, thumbS, rgba({ 6, 6, 7 }, 255))
    local initials = tostring(title or ""):sub(1, 2)
    drawText(initials, thumbX, thumbY, thumbS, thumbS, rgba(t.textDim, 255), ShopUI.font("small"), "center", "center")

    local tx = thumbX + thumbS + S(10)
    local textW = x + w - tx - S(10)
    drawText(title, tx, y + S(8), textW, S(20), rgba(t.text, 255), ShopUI.font("body"), "left", "top")
    if subtitle and subtitle ~= "" then
        drawText(subtitle, tx, y + S(30), textW, S(18), rgba(t.textDim, 255), ShopUI.font("small"), "left", "top")
    end
    if owned then
        ShopUI.badge(tx, y + h - S(24), "TUYO")
    end
end

local function destroyPlates()
    for name, tex in pairs(plates) do
        if isElement(tex) then
            destroyElement(tex)
        end
        plates[name] = nil
    end
end

addEventHandler("onClientResourceStop", resourceRoot, destroyPlates)
