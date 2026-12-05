UI = UI or {}

local _dxDrawImage = dxDrawImage
local _dxDrawText = dxDrawText

local texCache = {}
local fonts = {}

local function fontSize(base)
    return math.max(7, math.floor(base * (math.max(720, select(2, guiGetScreenSize())) / 1080) + 0.5))
end

function UI.initFonts()
    for kind, path in pairs({
        bold = "assets/fonts/bold.ttf",
        medium = "assets/fonts/medium.ttf",
        regular = "assets/fonts/regular.ttf",
    }) do
        if fonts[kind] and isElement(fonts[kind]) then
            destroyElement(fonts[kind])
        end
        local size = (kind == "bold") and 11 or ((kind == "medium") and 8 or 7)
        fonts[kind] = dxCreateFont(path, fontSize(size)) or (kind == "regular" and "default" or "default-bold")
    end
end

function UI.getFont(kind)
    return fonts[kind] or fonts.regular or "default"
end

function UI.scale(value)
    return value * (math.max(720, select(2, guiGetScreenSize())) / 1080)
end

function UI.tocolor(cfg)
    return tocolor(cfg[1], cfg[2], cfg[3], cfg[4])
end

function UI.getTexture(path)
    if texCache[path] == nil then
        if fileExists(path) then
            texCache[path] = dxCreateTexture(path, "argb", true, "clamp")
        else
            texCache[path] = false
        end
    end
    local tex = texCache[path]
    if tex and isElement(tex) then
        return tex
    end
    return nil
end

function UI.drawImg(path, x, y, w, h, alpha)
    local tex = UI.getTexture(path)
    if not tex then
        return false
    end
    _dxDrawImage(x, y, w, h, tex, 0, 0, 0, tocolor(255, 255, 255, alpha or 255), true)
    return true
end

function UI.drawText(text, x1, y1, x2, y2, color, fontKind, alignX, alignY, clip)
    _dxDrawText(
        text, x1, y1, x2, y2,
        color, 1, UI.getFont(fontKind or "regular"),
        alignX or "left", alignY or "top",
        clip or false, false, true, false
    )
end

function UI.drawPngIcon(fileBase, x, y, size, alpha)
    if not fileBase or fileBase == "" then
        return false
    end
    return UI.drawImg("assets/icons/" .. fileBase .. ".png", x, y, size, size, alpha)
end

function UI.drawPanel(x, y, w, h)
    local shadow = UI.scale(2)
    UI.drawImg(Config.UIAssets.panel, x + shadow, y + shadow, w, h, 180)
    UI.drawImg(Config.UIAssets.panel, x, y, w, h, 255)
end

function UI.drawIconCell(x, y, w, h, hovered, enabled)
    local asset = Config.UIAssets.btnCell
    if not enabled then
        asset = Config.UIAssets.btnCellDisabled
    elseif hovered then
        asset = Config.UIAssets.btnCellHover
    end
    UI.drawImg(asset, x, y, w, h, 255)
end

function UI.drawBadgeBg(x, y, w, h)
    UI.drawImg(Config.UIAssets.badge, x, y, w, h, 255)
end

function UI.drawSectionLine(x, y, w)
    UI.drawImg(Config.UIAssets.sectionLine, x, y, w, UI.scale(1), 255)
end

function UI.isCursorOn(x, y, w, h)
    if not isCursorShowing() then
        return false
    end
    local cx, cy = getCursorPosition()
    if not cx then
        return false
    end
    local sw, sh = guiGetScreenSize()
    cx, cy = cx * sw, cy * sh
    return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

function UI.destroyCaches()
    for _, tex in pairs(texCache) do
        if isElement(tex) then
            destroyElement(tex)
        end
    end
    texCache = {}

    for _, f in pairs(fonts) do
        if isElement(f) then
            destroyElement(f)
        end
    end
    fonts = {}
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    UI.destroyCaches()
    UI.initFonts()
end)

addEventHandler("onClientResourceStop", resourceRoot, UI.destroyCaches)
