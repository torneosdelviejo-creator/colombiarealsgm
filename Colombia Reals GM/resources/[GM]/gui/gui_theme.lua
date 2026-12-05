--[[
    gui_theme.lua — paleta y redondeados alineados con crp_bolsa_basura / shops.
]]

GuiTheme = {}

local COL = {
    -- Palette requested by client:
    -- Primary 60,255,0 / #3CFF00
    -- Secondary 255,0,175 / #FF00AF
    -- Tertiary 0,255,255 / #00FFFF
    -- Quaternary 255,0,255 / #FF00FF
    glass = { 18, 18, 24 },
    glassEdge = { 40, 42, 54 },
    panelTop = { 28, 52, 34 },
    accent = { 60, 255, 0 },
    accentSoft = { 120, 255, 120 },
    green = { 60, 255, 0 },
    greenHov = { 120, 255, 120 },
    red = { 255, 0, 175 },
    redHov = { 255, 102, 205 },
    gold = { 0, 255, 255 },
    cyan = { 0, 255, 255 },
    purple = { 255, 0, 255 },
    text = { 240, 242, 248 },
    textDim = { 150, 154, 168 },
    card = { 30, 30, 40 },
    cardHov = { 38, 44, 42 },
    cardSel = { 34, 48, 40 },
}

GuiTheme.COL = COL

local roundedCache = {}
local panelBg = nil
local PANEL_BG_SLICE = 27

local function c(t, a)
    return tocolor(t[1], t[2], t[3], a or 255)
end

GuiTheme.c = c

function GuiTheme.getUiScale()
    local sw, sh = guiGetScreenSize()
    return math.max(0.70, math.min(math.min(sw / 1600, sh / 900), 1.65))
end

function GuiTheme.S(n)
    return n * GuiTheme.getUiScale()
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
            [[<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><rect width="%d" height="%d" rx="%s" fill="#FFFFFF"/></svg>]],
            wf, hf, wf, hf, wf, hf, rx
        )
        roundedCache[rx][wf][hf] = svgCreate(wf, hf, markup)
    end

    return roundedCache[rx][wf][hf]
end

function GuiTheme.drawRounded(x, y, w, h, radius, color, postGUI, borderColor)
    postGUI = postGUI == true
    radius = math.max(0, math.min(radius or 0, math.min(w, h) / 2))

    if borderColor and radius > 0 then
        local bw = 1.5
        local tex = getRoundedSvg(w, h, radius)
        if tex and isElement(tex) then
            dxDrawImage(x, y, w, h, tex, 0, 0, 0, borderColor, postGUI)
            local innerR = math.max(0, radius - bw * 0.85)
            local inner = getRoundedSvg(w - bw * 2, h - bw * 2, innerR)
            if inner and isElement(inner) then
                dxDrawImage(x + bw, y + bw, w - bw * 2, h - bw * 2, inner, 0, 0, 0, color, postGUI)
                return
            end
        end
    end

    local tex = getRoundedSvg(w, h, radius)
    if tex and isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, color, postGUI)
        return
    end
    dxDrawRectangle(x, y, w, h, color, postGUI)
end

function GuiTheme.drawNineSlice(texture, x, y, w, h, slice, color, postGUI)
    if not isElement(texture) then
        return false
    end
    color = color or tocolor(255, 255, 255, 255)
    postGUI = postGUI == true

    local tw, th = dxGetMaterialSize(texture)
    tw = (tw and tw > 0) and tw or 547
    th = (th and th > 0) and th or 547
    slice = slice or 27
    slice = math.min(slice, math.floor(math.min(tw, th) / 2) - 1)
    if slice < 2 or w < slice * 2 or h < slice * 2 then
        dxDrawImage(x, y, w, h, texture, 0, 0, 0, color, postGUI)
        return true
    end

    local sw, sh = slice, slice
    local mw, mh = w - sw * 2, h - sh * 2
    local tsw, tsh = tw - sw * 2, th - sh * 2

    dxDrawImageSection(x, y, sw, sh, 0, 0, sw, sh, texture, 0, 0, 0, color, postGUI)
    dxDrawImageSection(x + sw, y, mw, sh, sw, 0, tsw, sh, texture, 0, 0, 0, color, postGUI)
    dxDrawImageSection(x + sw + mw, y, sw, sh, tw - sw, 0, sw, sh, texture, 0, 0, 0, color, postGUI)
    dxDrawImageSection(x, y + sh, sw, mh, 0, sh, sw, tsh, texture, 0, 0, 0, color, postGUI)
    dxDrawImageSection(x + sw, y + sh, mw, mh, sw, sh, tsw, tsh, texture, 0, 0, 0, color, postGUI)
    dxDrawImageSection(x + sw + mw, y + sh, sw, mh, tw - sw, sh, sw, tsh, texture, 0, 0, 0, color, postGUI)
    dxDrawImageSection(x, y + sh + mh, sw, sh, 0, th - sh, sw, sh, texture, 0, 0, 0, color, postGUI)
    dxDrawImageSection(x + sw, y + sh + mh, mw, sh, sw, th - sh, tsw, sh, texture, 0, 0, 0, color, postGUI)
    dxDrawImageSection(x + sw + mw, y + sh + mh, sw, sh, tw - sw, th - sh, sw, sh, texture, 0, 0, 0, color, postGUI)
    return true
end

function GuiTheme.isMaleteroWindow(name)
    return name and name:find("^maletero") ~= nil
end

function GuiTheme.getHeaderHeight()
    return math.floor(GuiTheme.S(72))
end

function GuiTheme.load()
    if isElement(panelBg) then
        return
    end
    local paths = {
        ":crp_inventory/files/assets/inv_background_1.png",
        ":crp_bolsa_basura/assets/inv_background_1.png",
    }
    for _, path in ipairs(paths) do
        panelBg = dxCreateTexture(path, "argb", true, "clamp")
        if isElement(panelBg) then
            break
        end
    end
end

function GuiTheme.unload()
    if isElement(panelBg) then
        destroyElement(panelBg)
    end
    panelBg = nil
    for _, byW in pairs(roundedCache) do
        for _, byH in pairs(byW) do
            for _, svg in pairs(byH) do
                if svg and isElement(svg) then
                    destroyElement(svg)
                end
            end
        end
    end
    roundedCache = {}
end

function GuiTheme.drawPanelBackground(x, y, w, h, alpha)
    alpha = alpha or 1
    if isElement(panelBg) then
        GuiTheme.drawNineSlice(
            panelBg,
            x, y, w, h,
            math.floor(PANEL_BG_SLICE * GuiTheme.getUiScale()),
            tocolor(255, 255, 255, math.floor(248 * alpha)),
            true
        )
        return
    end
    GuiTheme.drawRounded(x, y, w, h, GuiTheme.S(14), c(COL.glass, 245 * alpha), true, c(COL.glassEdge, 70 * alpha))
end

function GuiTheme.drawWindowChrome(x, y, w, h, title, subtitle, alpha)
    alpha = alpha or 1
    local pad = GuiTheme.S(14)
    local headerH = GuiTheme.getHeaderHeight()

    GuiTheme.drawRounded(x - GuiTheme.S(4), y + GuiTheme.S(6), w + GuiTheme.S(8), h + GuiTheme.S(4), GuiTheme.S(16), tocolor(0, 0, 0, math.floor(110 * alpha)), true)
    GuiTheme.drawPanelBackground(x, y, w, h, alpha)
    GuiTheme.drawRounded(x, y, w, headerH, GuiTheme.S(14), c(COL.panelTop, 230 * alpha), true)
    dxDrawRectangle(x, y + headerH - GuiTheme.S(22), w, GuiTheme.S(22), c(COL.glass, 220 * alpha), true)
    dxDrawRectangle(x + pad, y + headerH - GuiTheme.S(2), w - pad * 2, GuiTheme.S(2), c(COL.accent, 220 * alpha), true)

    dxDrawText(
        title or "Vehículo",
        x + pad, y + GuiTheme.S(14), x + w - pad, y + GuiTheme.S(36),
        c(COL.text, 255 * alpha), 1, "default-bold", "left", "top", true, false, true
    )
    if subtitle and subtitle ~= "" then
        dxDrawText(
            subtitle,
            x + pad, y + GuiTheme.S(36), x + w - pad, y + headerH - GuiTheme.S(10),
            c(COL.textDim, 215 * alpha), 1, "default", "left", "top", true, true, true
        )
    end
end

function GuiTheme.drawCompactItem(ix, iy, itemW, itemH, value, hovered, font, alpha)
    alpha = alpha or 1
    local baseCol = hovered and COL.cardHov or COL.card
    local borderCol = hovered and c(COL.accent, math.floor(90 * alpha)) or nil
    GuiTheme.drawRounded(ix, iy, itemW, itemH, GuiTheme.S(10), c(baseCol, math.floor(235 * alpha)), true, borderCol)

    local imgSize = GuiTheme.S(24)
    dxDrawText(
        value.title or "",
        ix + GuiTheme.S(12), iy, ix + itemW - imgSize - GuiTheme.S(14), iy + itemH,
        c(COL.text, 255 * alpha), 1, font or "default-bold", "left", "center", true, false, true
    )
    if value.image then
        dxDrawImage(
            ix + itemW - imgSize - GuiTheme.S(8),
            iy + (itemH - imgSize) / 2,
            imgSize, imgSize,
            value.image, 0, 0, 0,
            c(hovered and COL.accentSoft or COL.textDim, math.floor(240 * alpha)),
            true
        )
    end
end

function GuiTheme.drawPaneRow(x, y, w, value, hovered, font, fontSmall, alpha)
    alpha = alpha or 1
    local rowH = GuiTheme.S(64)
    local baseCol = hovered and COL.cardHov or COL.card
    local borderCol = hovered and c(COL.accent, math.floor(90 * alpha)) or nil
    GuiTheme.drawRounded(x, y, w, rowH, GuiTheme.S(10), c(baseCol, math.floor(235 * alpha)), true, borderCol)

    local imgSize = GuiTheme.S(44)
    if value.image then
        dxDrawImage(x + GuiTheme.S(10), y + (rowH - imgSize) / 2, imgSize, imgSize, value.image, 0, 0, 0, tocolor(255, 255, 255, math.floor(255 * alpha)), true)
    end

    local textX = x + GuiTheme.S(62)
    dxDrawText(value.title or "", textX, y + GuiTheme.S(10), x + w - GuiTheme.S(10), y + GuiTheme.S(28), c(COL.text, 255 * alpha), 1, font or "default-bold", "left", "top", true, false, true)
    if value.text ~= nil then
        local txt = type(value.text) == "function" and value.text() or value.text
        dxDrawText(tostring(txt), textX, y + GuiTheme.S(28), x + w - GuiTheme.S(10), y + rowH - GuiTheme.S(8), c(COL.textDim, 230 * alpha), 1, fontSmall or "default", "left", "top", true, value.wordBreak or false, true)
    end
    return rowH + GuiTheme.S(6)
end

function GuiTheme.drawThemedButton(x, y, w, h, text, hovered, variant, font, alpha)
    alpha = alpha or 1
    local col = COL.card
    if variant == "close" then
        col = hovered and COL.redHov or COL.red
    elseif variant == "primary" then
        col = hovered and COL.greenHov or COL.green
    else
        col = hovered and COL.cardHov or COL.card
    end
    GuiTheme.drawRounded(x, y, w, h, GuiTheme.S(10), c(col, math.floor(235 * alpha)), true)
    dxDrawText(text or "", x, y, x + w, y + h, tocolor(255, 255, 255, math.floor(255 * alpha)), 1, font or "default-bold", "center", "center", true, false, true)
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    GuiTheme.load()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    GuiTheme.unload()
end)

addEventHandler("onClientRestore", root, function(didClearRenderTargets)
    if didClearRenderTargets == false then
        return
    end
    GuiTheme.unload()
    GuiTheme.load()
end)
