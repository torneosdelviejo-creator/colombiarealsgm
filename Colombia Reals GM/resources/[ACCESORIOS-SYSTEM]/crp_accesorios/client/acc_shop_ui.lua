--[[ Utilidades DX — tienda accesorios (mismo estilo que crp_mesh_shop / tattoo_shop) ]]

AccShopUI = {}

local sw, sh = guiGetScreenSize()
AccShopUI.screenW, AccShopUI.screenH = sw, sh

local roundedCache = {}
local fonts = {}
local plates = {}

AccShopUI.scale = 1

local PLATE_SIZE = {
    panel = { 420, 520 },
    tab = { 104, 32 },
    tab_hover = { 104, 32 },
    tab_on = { 104, 32 },
    row = { 276, 48 },
    row_hover = { 276, 48 },
    row_on = { 276, 48 },
    btn = { 168, 40 },
    btn_hover = { 168, 40 },
    btn_ghost = { 112, 40 },
    btn_ghost_hover = { 112, 40 },
    btn_wide = { 392, 40 },
    btn_wide_hover = { 392, 40 },
    close = { 28, 28 },
    close_hover = { 28, 28 },
}

local themeOverride = nil

local function getTheme()
    if themeOverride then
        return themeOverride
    end
    local cfg = ConfigAccesorios or {}
    local shop = cfg.Shop or {}
    return shop.theme or {
        panel = { 14, 14, 17 },
        card = { 20, 20, 24 },
        cardHover = { 30, 30, 35 },
        accent = { 220, 20, 20 },
        accentHover = { 235, 32, 28 },
        text = { 245, 245, 248 },
        textDim = { 150, 150, 156 },
        muted = { 150, 150, 156 },
        border = { 255, 255, 255 },
        shadow = { 0, 0, 0 },
    }
end

function AccShopUI.setThemeOverride(theme)
    if type(theme) == "table" then
        themeOverride = theme
    else
        themeOverride = nil
    end
end

local function rgba(c, a)
    a = a or 255
    return tocolor(c[1] or 255, c[2] or 255, c[3] or 255, a)
end

AccShopUI.rgba = rgba
AccShopUI.theme = getTheme

function AccShopUI.loadPlates()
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

function AccShopUI.blit(name, x, y)
    AccShopUI.loadPlates()
    local sz = PLATE_SIZE[name]
    local tex = plates[name]
    if not sz or not tex or not isElement(tex) then
        return false
    end
    local s = AccShopUI.scale or 1
    local w = math.max(1, math.floor(sz[1] * s + 0.5))
    local h = math.max(1, math.floor(sz[2] * s + 0.5))
    dxDrawImage(x, y, w, h, tex, 0, 0, 0, tocolor(255, 255, 255, 255), true)
    return true
end

function AccShopUI.loadFonts()
    if fonts.title then
        return
    end
    local base = "assets/fonts/"
    fonts.title = dxCreateFont(base .. "bold.ttf", math.max(14, math.floor(sh / 54)), false, "cleartype") or "default-bold"
    fonts.body = dxCreateFont(base .. "medium.ttf", math.max(11, math.floor(sh / 72)), false, "cleartype") or "default"
    fonts.small = dxCreateFont(base .. "regular.ttf", math.max(10, math.floor(sh / 84)), false, "cleartype") or "default"
end

function AccShopUI.font(kind)
    AccShopUI.loadFonts()
    return fonts[kind] or fonts.body
end

function AccShopUI.isMouseIn(x, y, w, h)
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

local function roundedKey(w, h, radius)
    local wf = math.max(1, math.floor(w + 0.5))
    local hf = math.max(1, math.floor(h + 0.5))
    local rx = math.min(radius or 0, wf / 2, hf / 2)
    rx = math.max(0, math.floor(rx * 100 + 0.5) / 100)
    return wf, hf, rx
end

local function getRoundedSvg(w, h, radius)
    if type(svgCreate) ~= "function" then
        return nil
    end
    local wf, hf, rx = roundedKey(w, h, radius)
    roundedCache[rx] = roundedCache[rx] or {}
    roundedCache[rx][wf] = roundedCache[rx][wf] or {}
    if not roundedCache[rx][wf][hf] or not isElement(roundedCache[rx][wf][hf]) then
        local markup = string.format(
            '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><rect width="%d" height="%d" rx="%s" fill="#FFFFFF"/></svg>',
            wf, hf, wf, hf, wf, hf, rx
        )
        roundedCache[rx][wf][hf] = svgCreate(wf, hf, markup)
    end
    return roundedCache[rx][wf][hf]
end

function AccShopUI.roundedRect(x, y, w, h, radius, color, postGUI)
    local tex = getRoundedSvg(w, h, radius)
    if tex and isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, color, postGUI == true)
    else
        dxDrawRectangle(x, y, w, h, color, postGUI == true)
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

AccShopUI.drawText = drawText

function AccShopUI.panel(x, y, w, h, alpha)
    if AccShopUI.blit("panel", x, y) then
        return
    end
    alpha = alpha or 245
    local t = getTheme()
    AccShopUI.roundedRect(x, y, w, h, 0, rgba(t.panel, alpha), true)
end

function AccShopUI.button(x, y, w, h, label, variant, hovered, wide)
    local t = getTheme()
    local name
    if wide then
        name = hovered and "btn_wide_hover" or "btn_wide"
    elseif variant == "primary" then
        name = hovered and "btn_hover" or "btn"
    else
        name = hovered and "btn_ghost_hover" or "btn_ghost"
    end
    if not AccShopUI.blit(name, x, y) then
        local bg = variant == "primary" and rgba(t.accent, 240) or rgba(t.card, 220)
        AccShopUI.roundedRect(x, y, w, h, 0, bg, true)
    end
    local fg = variant == "primary" and rgba({ 255, 255, 255 }, 255) or rgba(t.text, 255)
    drawText(label, x, y, w, h, fg, AccShopUI.font("body"), "center", "center")
end

function AccShopUI.tab(x, y, w, h, label, active, hovered)
    local t = getTheme()
    local name = active and "tab_on" or (hovered and "tab_hover" or "tab")
    if not AccShopUI.blit(name, x, y) then
        AccShopUI.roundedRect(x, y, w, h, 0, rgba(t.card, 220), true)
    end
    local col = active and rgba(t.text, 255) or rgba(t.textDim, hovered and 255 or 210)
    drawText(label, x + 12, y, w - 16, h, col, AccShopUI.font(active and "body" or "small"), "left", "center")
end

function AccShopUI.itemRow(x, y, w, h, title, subtitle, selected, hovered, rightReserve)
    rightReserve = rightReserve or 12
    local t = getTheme()
    local bg
    if selected then
        bg = rgba(t.accent, 32)
    elseif hovered then
        bg = rgba(t.cardHover, 235)
    else
        bg = rgba(t.card, 200)
    end
    local plate = selected and "row_on" or (hovered and "row_hover" or "row")
    if not AccShopUI.blit(plate, x, y) then
        AccShopUI.roundedRect(x, y, w, h, 0, bg, true)
    end
    local tx = x + (selected and 16 or 14)
    local textW = (x + w) - tx - 12 - rightReserve
    if textW < 20 then
        textW = 20
    end
    if subtitle and subtitle ~= "" then
        drawText(title, tx, y + 6, textW, 24, rgba(t.text, 255), AccShopUI.font("body"), "left", "top")
        drawText(subtitle, tx, y + h - 26, textW, 22, rgba(t.textDim, 255), AccShopUI.font("small"), "left", "top")
    else
        drawText(title, tx, y, textW, h, rgba(t.text, 255), AccShopUI.font("body"), "left", "center")
    end
end

function AccShopUI.chip(x, y, w, h, text, hovered)
    local t = getTheme()
    local name = hovered and "close_hover" or "close"
    if not AccShopUI.blit(name, x, y) then
        AccShopUI.roundedRect(x, y, w, h, 0, rgba(t.card, 220), true)
    end
    drawText(text, x, y, w, h, hovered and rgba(t.text, 255) or rgba(t.textDim, 255), AccShopUI.font("small"), "center", "center")
end

addEventHandler("onClientRestore", root, function(cleared)
    if cleared == false then
        return
    end
    for _, byW in pairs(roundedCache) do
        for _, byH in pairs(byW) do
            for _, svg in pairs(byH) do
                if isElement(svg) then
                    destroyElement(svg)
                end
            end
        end
    end
    roundedCache = {}
end)
