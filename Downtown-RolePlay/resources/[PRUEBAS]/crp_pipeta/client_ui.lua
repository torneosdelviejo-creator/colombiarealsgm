--[[ Utilidades UI estilo crp_mesh_tattoo_shop / mesh_shop ]]

PipetaUI = {
    screenW = guiGetScreenSize(),
    screenH = select(2, guiGetScreenSize()),
}

local sw, sh = PipetaUI.screenW, PipetaUI.screenH
local FONT_DIR = "assets/fonts/"
local UI_DIR = "assets/ui/"
local fonts = {}
local textures = {}
local roundedCache = {}

local theme = {
    panel = { 14, 14, 17 },
    card = { 20, 20, 24 },
    cardHover = { 30, 30, 35 },
    accent = { 220, 20, 20 },
    accentHover = { 235, 32, 28 },
    text = { 245, 245, 248 },
    textDim = { 150, 150, 156 },
    border = { 255, 255, 255 },
    shadow = { 0, 0, 0 },
    warn = { 255, 190, 60 },
}

PipetaUI.theme = theme

local function fontScale()
    return math.max(0.75, math.min(1.4, sh / 1080))
end

local function loadFont(path, size)
    local f = dxCreateFont(path, math.max(1, math.floor(size * fontScale() + 0.5)), false, "cleartype")
    return isElement(f) and f or nil
end

function PipetaUI.loadFonts()
    if fonts.loaded then
        return
    end
    fonts.loaded = true
    fonts.title = loadFont(FONT_DIR .. "bold.ttf", 16)
    fonts.button = loadFont(FONT_DIR .. "bold.ttf", 12)
    fonts.body = loadFont(FONT_DIR .. "medium.ttf", 11)
    fonts.small = loadFont(FONT_DIR .. "regular.ttf", 10)
    fonts.timer = loadFont(FONT_DIR .. "bold.ttf", 28)
end

function PipetaUI.font(kind)
    PipetaUI.loadFonts()
    if kind == "title" then
        return fonts.title or "default-bold"
    elseif kind == "button" then
        return fonts.button or "default-bold"
    elseif kind == "small" then
        return fonts.small or "default"
    elseif kind == "timer" then
        return fonts.timer or "default-bold"
    end
    return fonts.body or "default"
end

function PipetaUI.destroyFonts()
    for k, f in pairs(fonts) do
        if isElement(f) then
            destroyElement(f)
        end
        fonts[k] = nil
    end
end

function PipetaUI.tex(name)
    if textures[name] and isElement(textures[name]) then
        return textures[name]
    end
    local path = UI_DIR .. name
    if fileExists(path) then
        textures[name] = dxCreateTexture(path, "dxt5", true, "clamp")
    end
    return textures[name]
end

function PipetaUI.destroyTextures()
    for k, t in pairs(textures) do
        if isElement(t) then
            destroyElement(t)
        end
        textures[k] = nil
    end
end

local function rgba(c, a)
    a = a or (c[4] or 255)
    return tocolor(c[1] or 255, c[2] or 255, c[3] or 255, a)
end

PipetaUI.rgba = rgba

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
            [[<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><rect width="%d" height="%d" rx="%s" fill="#FFFFFF"/></svg>]],
            wf, hf, wf, hf, wf, hf, rx
        )
        roundedCache[rx][wf][hf] = svgCreate(wf, hf, markup)
    end
    return roundedCache[rx][wf][hf]
end

function PipetaUI.roundedRect(x, y, w, h, radius, color, postGUI)
    postGUI = postGUI == true
    local tex = getRoundedSvg(w, h, radius)
    if tex and isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, color, postGUI)
        return
    end
    dxDrawRectangle(x, y, w, h, color, postGUI)
end

function PipetaUI.destroyRoundedCache()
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
end

function PipetaUI.drawText(text, x, y, w, h, color, font, alignX, alignY)
    if not text or text == "" then
        return
    end
    alignX = alignX or "left"
    alignY = alignY or "center"
    dxDrawText(text, x + 1, y + 1, x + w + 1, y + h + 1, tocolor(0, 0, 0, 200), 1, font, alignX, alignY, true, false, true)
    dxDrawText(text, x, y, x + w, y + h, color, 1, font, alignX, alignY, true, false, true)
end

function PipetaUI.isMouseIn(x, y, w, h)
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

function PipetaUI.panel(x, y, w, h, alpha)
    alpha = alpha or 250
    local t = theme
    PipetaUI.roundedRect(x - 2, y - 2, w + 4, h + 4, 18, rgba(t.shadow, 130), true)
    PipetaUI.roundedRect(x, y, w, h, 16, rgba(t.panel, alpha), true)
    -- Textura sutil solo en el cuerpo (sin tapar las esquinas redondas)
    local bg = PipetaUI.tex("panel_bg.png")
    if bg then
        dxDrawImage(x + 8, y + 62, w - 16, h - 78, bg, 0, 0, 0, tocolor(255, 255, 255, 55), true)
    end
    PipetaUI.roundedRect(x + 16, y, w - 32, 3, 2, rgba(t.accent, 255), true)
    dxDrawRectangle(x + 16, y + 58, w - 32, 1, rgba(t.border, 40), true)
end

function PipetaUI.button(x, y, w, h, label, variant, hovered)
    local t = theme
    local bg, fg
    if variant == "primary" then
        bg = hovered and rgba(t.accentHover, 255) or rgba(t.accent, 240)
        fg = rgba({ 255, 255, 255 }, 255)
    else
        bg = hovered and rgba(t.cardHover, 245) or rgba(t.card, 220)
        fg = rgba(t.text, 255)
    end
    PipetaUI.roundedRect(x, y, w, h, 9, bg, true)
    PipetaUI.drawText(label, x, y, w, h, fg, PipetaUI.font("button"), "center", "center")
end

function PipetaUI.wireRow(x, y, w, h, wireName, texName, hovered)
    local t = theme
    local bg = hovered and rgba(t.cardHover, 250) or rgba(t.card, 210)
    PipetaUI.roundedRect(x, y, w, h, 12, bg, true)
    if hovered then
        PipetaUI.roundedRect(x, y, 4, h, 2, rgba(t.accent, 255), true)
    end

    local tex = PipetaUI.tex(texName)
    local imgH = math.floor(h * 0.72)
    local imgW = math.floor(imgH * 2.6)
    local ix = x + 18
    local iy = y + (h - imgH) * 0.5
    if tex then
        dxDrawImage(ix, iy, imgW, imgH, tex, 0, 0, 0, tocolor(255, 255, 255, hovered and 255 or 230), true)
    else
        PipetaUI.roundedRect(ix, iy + imgH * 0.35, imgW, imgH * 0.3, 4, rgba(t.accent, 200), true)
    end

    local label = "Cortar  " .. tostring(wireName)
    PipetaUI.drawText(
        label,
        x + imgW + 28,
        y,
        w - imgW - 40,
        h,
        hovered and rgba(t.text, 255) or rgba(t.textDim, 255),
        PipetaUI.font("button"),
        "left",
        "center"
    )
end

addEventHandler("onClientRestore", root, function(didClear)
    if didClear == false then
        return
    end
    PipetaUI.destroyRoundedCache()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    PipetaUI.destroyRoundedCache()
    PipetaUI.destroyFonts()
    PipetaUI.destroyTextures()
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    -- Fuentes/texturas se cargan lazy al abrir el puzzle (cero coste en idle)
end)
