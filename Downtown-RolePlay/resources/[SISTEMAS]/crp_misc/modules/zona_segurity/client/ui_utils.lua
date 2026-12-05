--[[
    Zona segura — piezas del panel Colombia Reals.
    Escala uniforme sobre 1920x1080 y placas con corte.
    Las rutas salen de la raíz de crp_misc.
]]

SafeZoneUI = {}

local ROOT = "modules/zona_segurity/assets/"
local DW, DH = 420, 92
local fonts = {}
local fontsReady = false
local plates = {}
local icons = {}

local PLATES = { "panel", "close", "close_hot" }
local ICONS = { "shield", "close" }

local COL = {
    text = { 244, 241, 236 },
    muted = { 155, 152, 148 },
    accent = { 239, 28, 49 },
    green = { 34, 219, 119 },
}

function SafeZoneUI.metrics()
    local sw, sh = guiGetScreenSize()
    SafeZoneUI.screenW, SafeZoneUI.screenH = sw, sh
    local s = math.min(sw / 1920, sh / 1080)
    if s < 0.01 then s = 0.01 end
    local ox = (sw - 1920 * s) / 2
    local oy = (sh - 1080 * s) / 2
    return sw, sh, s, ox, oy
end

local function fontPx(n)
    return math.max(9, math.floor(n * select(3, SafeZoneUI.metrics()) + 0.5))
end

function SafeZoneUI.rgba(c, a)
    return tocolor(c[1], c[2], c[3], a or 255)
end

function SafeZoneUI.loadFonts()
    if fontsReady then
        return
    end
    local title = dxCreateFont(ROOT .. "fonts/bold.ttf", fontPx(14), false, "cleartype")
    local small = dxCreateFont(ROOT .. "fonts/regular.ttf", fontPx(11), false, "cleartype")
    fonts.title = (title and isElement(title)) and title or "default-bold"
    fonts.small = (small and isElement(small)) and small or "default"
    fontsReady = true
    SafeZoneUI.loadAssets()
end

function SafeZoneUI.loadAssets()
    for _, name in ipairs(PLATES) do
        if not plates[name] or not isElement(plates[name]) then
            plates[name] = dxCreateTexture(ROOT .. "ui/" .. name .. ".png", "argb", false, "clamp")
        end
    end
    for _, name in ipairs(ICONS) do
        if not icons[name] or not isElement(icons[name]) then
            icons[name] = dxCreateTexture(ROOT .. "ui/icon_" .. name .. ".png", "argb", false, "clamp")
        end
    end
end

function SafeZoneUI.font(kind)
    SafeZoneUI.loadFonts()
    return fonts[kind] or fonts.small
end

function SafeZoneUI.layout()
    local _, _, s, ox, oy = SafeZoneUI.metrics()
    local w, h = DW * s, DH * s
    local x = ox + (1920 * s - w) * 0.5
    local y = oy + (1080 * s) - h - (28 * s)
    local close = 26 * s
    return {
        x = x, y = y, w = w, h = h,
        closeX = x + w - close - (14 * s),
        closeY = y + (14 * s),
        closeS = close,
    }
end

function SafeZoneUI.isMouseIn(x, y, w, h)
    if not isCursorShowing() then
        return false
    end
    local cx, cy = getCursorPosition()
    if not cx then
        return false
    end
    local sw, sh = SafeZoneUI.screenW, SafeZoneUI.screenH
    cx, cy = cx * sw, cy * sh
    return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

function SafeZoneUI.plate(name, x, y, w, h, alpha)
    local tex = plates[name]
    local a = math.max(0, math.min(255, math.floor(alpha or 255)))
    if tex and isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, tocolor(255, 255, 255, a), true)
        return
    end
    dxDrawRectangle(x, y, w, h, tocolor(9, 11, 15, a), true)
end

function SafeZoneUI.icon(name, x, y, w, h, color)
    local tex = icons[name]
    if tex and isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, color, true)
    end
end

function SafeZoneUI.text(str, x, y, w, h, color, font, ax)
    dxDrawText(tostring(str or ""), x, y - 1, x + w, y + h + 1, color, 1, font or fonts.small, ax or "left", "center", true, false, true)
end

function SafeZoneUI.colors()
    return COL
end

local function destroyAssets()
    for name, tex in pairs(plates) do
        if tex and isElement(tex) then
            destroyElement(tex)
        end
        plates[name] = nil
    end
    for name, tex in pairs(icons) do
        if tex and isElement(tex) then
            destroyElement(tex)
        end
        icons[name] = nil
    end
    for kind, f in pairs(fonts) do
        if isElement(f) then
            destroyElement(f)
        end
        fonts[kind] = nil
    end
    fontsReady = false
end

addEventHandler("onClientRestore", root, function(cleared)
    if cleared == false then
        return
    end
    destroyAssets()
    SafeZoneUI.loadFonts()
end)

addEventHandler("onClientResourceStop", resourceRoot, destroyAssets)
