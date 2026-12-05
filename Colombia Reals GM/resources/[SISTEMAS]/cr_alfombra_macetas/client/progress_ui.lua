--[[ Barra de progreso vectorial (tema rojo — crp_progress / cr_target) ]]

MacetaProgressUI = MacetaProgressUI or {}

local UI = {
    baseW = 1920,
    baseH = 1080,
    scaleMin = 0.72,
    scaleMax = 1.35,
    panelW = 360,
    panelH = 106,
    pad = 16,
    trackH = 8,
    trackR = 4,
    colors = {
        bg = { 14, 14, 17 },
        surface = { 28, 28, 32 },
        border = { 46, 46, 52 },
        accent = { 220, 20, 20 },
        accentDark = { 235, 32, 28 },
        text = { 245, 245, 248 },
        textDim = { 150, 150, 156 },
        keyBg = { 20, 20, 24 },
        keyBorder = { 42, 42, 48 },
    },
}

local svgsRounded = {}
local svgTrackFill = nil
local svgTrackFillW = 0
local fonts = {}
local displayFrac = 0
local pulsePhase = 0

local function rgba(c, a)
    if type(c) == "number" then
        return c
    end
    return tocolor(c[1], c[2], c[3], a or 255)
end

local function uiScale()
    local sw, sh = guiGetScreenSize()
    local s = math.min(sw / UI.baseW, sh / UI.baseH)
    return math.max(UI.scaleMin, math.min(UI.scaleMax, s))
end

local function roundedKey(w, h, radius)
    local wf = math.max(1, math.floor(w + 0.5))
    local hf = math.max(1, math.floor(h + 0.5))
    local rx = math.min(radius, wf / 2, hf / 2)
    rx = math.max(0, math.floor(rx * 100 + 0.5) / 100)
    return wf, hf, rx
end

local function roundedMarkup(wf, hf, rx)
    return string.format(
        [[<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><rect width="%d" height="%d" rx="%s" fill="#FFFFFF"/></svg>]],
        wf, hf, wf, hf, wf, hf, tostring(rx)
    )
end

local function getRoundedSvg(w, h, radius)
    if type(svgCreate) ~= "function" then
        return nil
    end
    local wf, hf, rx = roundedKey(w, h, radius)
    if not svgsRounded[rx] then
        svgsRounded[rx] = {}
    end
    if not svgsRounded[rx][wf] then
        svgsRounded[rx][wf] = {}
    end
    if not svgsRounded[rx][wf][hf] then
        svgsRounded[rx][wf][hf] = svgCreate(wf, hf, roundedMarkup(wf, hf, rx))
    end
    return svgsRounded[rx][wf][hf]
end

local function drawRounded(x, y, w, h, radius, color, post)
    local tex = getRoundedSvg(w, h, radius)
    if tex and isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, color, post == true)
        return true
    end
    dxDrawRectangle(x, y, w, h, color)
    return false
end

local function drawFrame(x, y, w, h, radius, borderW, borderColor, fillColor, post)
    borderW = borderW or 1
    drawRounded(x, y, w, h, radius, borderColor, post)
    local innerR = math.max(0, radius - borderW * 0.75)
    drawRounded(x + borderW, y + borderW, w - borderW * 2, h - borderW * 2, innerR, fillColor, post)
end

local function getTrackFillSvg(trackW, trackH, trackR)
    if type(svgCreate) ~= "function" then
        return nil
    end
    local wf = math.max(1, math.floor(trackW + 0.5))
    local hf = math.max(1, math.floor(trackH + 0.5))
    local rx = math.min(trackR, wf / 2, hf / 2)
    if svgTrackFill and isElement(svgTrackFill) and svgTrackFillW == wf then
        return svgTrackFill, wf, hf
    end
    if svgTrackFill and isElement(svgTrackFill) then
        destroyElement(svgTrackFill)
    end
    local markup = string.format(
        [[<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="0"><stop offset="0%%" stop-color="#a81212"/><stop offset="55%%" stop-color="#dc1414"/><stop offset="100%%" stop-color="#f03228"/></linearGradient></defs><rect width="%d" height="%d" rx="%s" fill="url(#g)"/></svg>]],
        wf, hf, wf, hf, wf, hf, tostring(rx)
    )
    svgTrackFill = svgCreate(wf, hf, markup)
    svgTrackFillW = wf
    return svgTrackFill, wf, hf
end

local function formatCancelKey(key)
    key = tostring(key or "space"):lower()
    if key == "space" then
        return "ESPACIO"
    end
    return key:upper()
end

local function ensureFonts(scale)
    if fonts.scale == scale and fonts.title then
        return
    end
    if isElement(fonts.title) then
        destroyElement(fonts.title)
    end
    if isElement(fonts.body) then
        destroyElement(fonts.body)
    end
    if isElement(fonts.small) then
        destroyElement(fonts.small)
    end

    local targetRes = getResourceFromName("cr_target")
    local fontPath = targetRes and ":" .. getResourceName(targetRes) .. "/assets/font/sfprodisplay-bold.ttf"
    local function mk(size, bold)
        local px = math.max(8, math.floor(size * scale + 0.5))
        if fontPath and fileExists(fontPath) then
            local f = dxCreateFont(fontPath, px, bold ~= false, "antialiased", "latin")
            if f and isElement(f) then
                return f
            end
        end
        return bold ~= false and "default-bold" or "default"
    end

    fonts.title = mk(13, true)
    fonts.body = mk(10, false)
    fonts.small = mk(9, false)
    fonts.scale = scale
end

function MacetaProgressUI.reset()
    displayFrac = 0
    pulsePhase = 0
end

function MacetaProgressUI.destroy()
    for rx, byW in pairs(svgsRounded) do
        for wf, byH in pairs(byW) do
            for hf, el in pairs(byH) do
                if isElement(el) then
                    destroyElement(el)
                end
                byH[hf] = nil
            end
            byW[wf] = nil
        end
        svgsRounded[rx] = nil
    end
    if isElement(svgTrackFill) then
        destroyElement(svgTrackFill)
    end
    svgTrackFill = nil
    svgTrackFillW = 0
    if isElement(fonts.title) then
        destroyElement(fonts.title)
    end
    if isElement(fonts.body) then
        destroyElement(fonts.body)
    end
    if isElement(fonts.small) then
        destroyElement(fonts.small)
    end
    fonts = {}
    displayFrac = 0
    pulsePhase = 0
end

function MacetaProgressUI.draw(opts)
    opts = opts or {}
    local alpha = math.max(0, math.min(255, tonumber(opts.alpha) or 0))
    if alpha <= 0 then
        return
    end

    local frac = math.max(0, math.min(1, tonumber(opts.frac) or 0))
    local text = tostring(opts.text or "Procesando...")
    local cancelHint = tostring(opts.cancelHint or "para cancelar")
    local cancelKey = formatCancelKey(opts.cancelKey)

    local dt = math.min(0.05, tonumber(opts.deltaTime) or 0.016)
    displayFrac = displayFrac + (frac - displayFrac) * math.min(1, dt * 10)
    pulsePhase = pulsePhase + dt * 2.4

    local sc = uiScale()
    ensureFonts(sc)

    local sw, sh = guiGetScreenSize()
    local panelW = UI.panelW * sc
    local panelH = UI.panelH * sc
    local pad = UI.pad * sc
    local trackH = UI.trackH * sc
    local trackR = UI.trackR * sc
    local radius = 12 * sc

    local x = (sw - panelW) / 2
    local y = sh * 0.76 - panelH / 2

    local C = UI.colors
    local glowA = math.floor(alpha * (0.10 + 0.04 * (0.5 + 0.5 * math.sin(pulsePhase))))
    drawRounded(x - 3 * sc, y - 3 * sc, panelW + 6 * sc, panelH + 6 * sc, radius + 3 * sc, rgba(C.accent, glowA), false)
    drawFrame(x, y, panelW, panelH, radius, 1 * sc, rgba(C.border, math.floor(alpha * 0.85)), rgba(C.bg, math.floor(alpha * 0.94)), false)
    dxDrawRectangle(x + pad, y + 1 * sc, panelW - pad * 2, 2 * sc, rgba(C.accent, alpha), false)

    local titleFont = fonts.title or "default-bold"
    local bodyFont = fonts.body or "default"
    local smallFont = fonts.small or "default"

    local titleY = y + pad
    local percent = math.floor(displayFrac * 100 + 0.5)
    dxDrawText(
        text,
        x + pad, titleY,
        x + panelW - pad, titleY + 22 * sc,
        rgba(C.text, alpha),
        1, titleFont, "left", "center",
        false, false, false, true
    )
    dxDrawText(
        percent .. "%",
        x + pad, titleY,
        x + panelW - pad, titleY + 22 * sc,
        rgba(C.accent, alpha),
        1, titleFont, "right", "center",
        false, false, false, true
    )

    local trackY = y + pad + 28 * sc
    local trackW = panelW - pad * 2
    drawRounded(x + pad, trackY, trackW, trackH, trackR, rgba(C.surface, math.floor(alpha * 0.95)), false)

    local fillW = math.max(trackR * 2, trackW * displayFrac)
    if fillW > 0.5 then
        local fillTex, texW, texH = getTrackFillSvg(trackW, trackH, trackR)
        if fillTex and isElement(fillTex) then
            local drawW = math.min(fillW, trackW)
            local srcW = math.min(texW, math.max(1, math.floor((drawW / trackW) * texW + 0.5)))
            dxDrawImageSection(
                x + pad, trackY,
                drawW, trackH,
                0, 0, srcW, texH,
                fillTex, 0, 0, 0,
                tocolor(255, 255, 255, alpha),
                false
            )
        else
            drawRounded(x + pad, trackY, fillW, trackH, trackR, rgba(C.accent, alpha), false)
        end
    end

    local cancelY = trackY + trackH + 12 * sc
    local keyW = math.max(52 * sc, dxGetTextWidth(cancelKey, 1, smallFont) + 16 * sc)
    local keyH = 20 * sc
    local keyX = x + pad
    drawFrame(keyX, cancelY, keyW, keyH, 5 * sc, 1, rgba(C.keyBorder, math.floor(alpha * 0.9)), rgba(C.keyBg, math.floor(alpha * 0.95)), false)
    dxDrawText(
        cancelKey,
        keyX, cancelY,
        keyX + keyW, cancelY + keyH,
        rgba(C.accent, alpha),
        1, smallFont, "center", "center",
        false, false, false, true
    )
    dxDrawText(
        cancelHint,
        keyX + keyW + 8 * sc, cancelY,
        x + panelW - pad, cancelY + keyH,
        rgba(C.textDim, math.floor(alpha * 0.92)),
        1, bodyFont, "left", "center",
        false, false, false, true
    )
end

addEventHandler("onClientResourceStop", resourceRoot, function()
    MacetaProgressUI.destroy()
end)
