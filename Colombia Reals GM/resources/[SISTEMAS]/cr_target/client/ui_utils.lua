--[[ Utilidades DX — tema unificado Colombia Reals (rojo) ]]

TargetUI = {}

local sw, sh = guiGetScreenSize()
TargetUI.screenW, TargetUI.screenH = sw, sh

local roundedCache = {}
local fonts = {}

local function theme()
    return Config.Theme or {}
end

function TargetUI.rgba(c, a)
    a = a or 255
    if type(c) ~= "table" then
        return tocolor(255, 255, 255, a)
    end
    return tocolor(c[1] or 255, c[2] or 255, c[3] or 255, c[4] or a)
end

function TargetUI.loadFonts()
    if fonts.title then
        return
    end
    local bold = "assets/font/sfprodisplay-bold.ttf"
    fonts.title = dxCreateFont(bold, math.max(14, math.floor(sh / 54)), false, "cleartype") or "default-bold"
    fonts.body = dxCreateFont(bold, math.max(11, math.floor(sh / 72)), false, "cleartype") or "default-bold"
    fonts.small = dxCreateFont(bold, math.max(10, math.floor(sh / 84)), false, "cleartype") or "default"
end

function TargetUI.font(kind)
    TargetUI.loadFonts()
    return fonts[kind] or fonts.body
end

function TargetUI.isMouseIn(x, y, w, h)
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

local plateCache = {}

function TargetUI.chamferPlate(w, h, fill, stroke)
    w = math.max(1, math.floor(w + 0.5))
    h = math.max(1, math.floor(h + 0.5))
    fill = fill or "#090B0F"
    stroke = stroke or "#4A1722"
    local key = w .. "x" .. h .. "|" .. fill .. "|" .. stroke
    local cached = plateCache[key]
    if cached and isElement(cached) then
        return cached
    end
    if type(svgCreate) ~= "function" then
        return nil
    end
    local cut = math.max(6, math.min(11, math.floor(math.min(w, h) * 0.22)))
    if cut * 2 >= h then
        cut = math.max(4, math.floor(h / 4))
    end
    local path = string.format(
        "M1 1 H%d L%d %d V%d H%d L1 %d Z",
        w - cut, w - 1, cut, h - 1, cut, h - cut
    )
    local markup = string.format(
        '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><path d="%s" fill="%s" stroke="%s" stroke-width="1"/></svg>',
        w, h, w, h, path, fill, stroke
    )
    local svg = svgCreate(w, h, markup)
    if svg and isElement(svg) then
        plateCache[key] = svg
    end
    return svg
end

function TargetUI.drawAccentCorners(x, y, w, h, postGUI)
    local len = math.max(12, math.min(18, math.floor(math.min(w, h) * 0.08)))
    local t = 2
    local m = 10
    local red = tocolor(239, 28, 49, 255)
    dxDrawRectangle(x + m, y + m, len, t, red, postGUI == true)
    dxDrawRectangle(x + m, y + m, t, len, red, postGUI == true)
    dxDrawRectangle(x + w - m - len, y + h - m - t, len, t, red, postGUI == true)
    dxDrawRectangle(x + w - m - t, y + h - m - len, t, len, red, postGUI == true)
end

function TargetUI.drawChamfer(x, y, w, h, fill, stroke, postGUI)
    local tex = TargetUI.chamferPlate(w, h, fill, stroke)
    if tex and isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, tocolor(255, 255, 255, 255), postGUI == true)
        return true
    end
    dxDrawRectangle(x, y, w, h, tocolor(9, 11, 15, 235), postGUI == true)
    return false
end

function TargetUI.roundedRect(x, y, w, h, radius, color, postGUI)
    local tex = getRoundedSvg(w, h, radius)
    if tex and isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, color, postGUI == true)
    else
        dxDrawRectangle(x, y, w, h, color, postGUI == true)
    end
end

function TargetUI.drawText(text, x, y, w, h, color, font, alignX, alignY)
    if not text or text == "" then
        return
    end
    alignX = alignX or "left"
    alignY = alignY or "center"
    dxDrawText(text, x + 1, y + 1, x + w + 1, y + h + 1, tocolor(0, 0, 0, 200), 1, font, alignX, alignY, true, false, true)
    dxDrawText(text, x, y, x + w, y + h, color, 1, font, alignX, alignY, true, false, true)
end

function TargetUI.panel(x, y, w, h, alpha)
    alpha = alpha or 245
    local t = theme()
    TargetUI.roundedRect(x - 2, y - 2, w + 4, h + 4, 18, TargetUI.rgba(t.shadow or { 0, 0, 0 }, 120), true)
    TargetUI.roundedRect(x, y, w, h, 16, TargetUI.rgba(t.panel or { 14, 14, 17 }, alpha), true)
    TargetUI.roundedRect(x + 16, y, w - 32, 3, 2, TargetUI.rgba(t.accent or { 220, 20, 20 }, 255), true)
    dxDrawRectangle(x + 16, y + 58, w - 32, 1, TargetUI.rgba(t.border or { 255, 255, 255 }, 40), true)
end

function TargetUI.progressBar(x, y, w, h, progress, radius)
    local t = theme()
    local p = Config.Progress or {}
    progress = math.max(0, math.min(1, progress or 0))
    radius = radius or 5
    local track = p.track or { 28, 28, 32 }
    local fill = p.trackFill or t.accent or { 235, 32, 28 }

    TargetUI.roundedRect(x, y, w, h, radius, TargetUI.rgba(track, 255), true)
    if progress <= 0 then
        return
    end

    local inset = 1
    local fillW = math.max(1, math.floor((w - inset * 2) * progress + 0.5))
    dxDrawRectangle(x + inset, y + inset, fillW, h - inset * 2, TargetUI.rgba(fill, 255), true)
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
    for _, svg in pairs(plateCache) do
        if isElement(svg) then
            destroyElement(svg)
        end
    end
    plateCache = {}
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    TargetUI.loadFonts()
end)
