--[[
    crp_progress — libreria de barra de progreso (cliente).
    Estilo: paleta crp_bolsa_basura + layout tipo cr_target (panel oscuro + barra acento izquierda).
]]

Progress = Progress or {}

local CFG = CRP_PROGRESS or {}
local COL = CFG.Colors or {}

local state = {
    active = false,
    startTick = 0,
    endTick = 0,
    fadeStart = 0,
    label = "",
    subtitle = "",
    showPercent = true,
    onComplete = nil,
    onCancel = nil,
    completeTimer = nil,
    renderHooked = false,
}

local fonts = { bold = nil, small = nil }
local fontsReady = false
local metrics = { sx = 0, sy = 0, scale = 1, ox = 0, oy = 0 }

local function rgba(t, alphaMul)
    t = t or { 255, 255, 255, 255 }
    alphaMul = alphaMul or 1
    return tocolor(t[1] or 255, t[2] or 255, t[3] or 255, math.floor((t[4] or 255) * alphaMul))
end

local function clamp01(v)
    if v < 0 then return 0 end
    if v > 1 then return 1 end
    return v
end

local function updateMetrics()
    metrics.sx, metrics.sy = guiGetScreenSize()
    local baseW = tonumber(CFG.BaseW) or 1920
    local baseH = tonumber(CFG.BaseH) or 1080
    metrics.scale = math.min(metrics.sx / baseW, metrics.sy / baseH)
    metrics.ox = (metrics.sx - baseW * metrics.scale) / 2
    metrics.oy = (metrics.sy - baseH * metrics.scale) / 2
end

local function sc(n)
    return n * metrics.scale
end

local function loadFont(def)
    def = def or {}
    local size = math.max(8, math.floor((def.size or 12) * metrics.scale))
    local path = def.path
    if path and fileExists(path) then
        local f = dxCreateFont(path, size, false, "cleartype")
        if f then
            return f
        end
    end
    return def.fallback or "default-bold"
end

local function destroyFonts()
    if isElement(fonts.bold) then
        destroyElement(fonts.bold)
    end
    if isElement(fonts.small) then
        destroyElement(fonts.small)
    end
    fonts.bold, fonts.small = nil, nil
    fontsReady = false
end

local function ensureFonts()
    updateMetrics()
    if fontsReady then
        return
    end
    local fb = CFG.Fonts and CFG.Fonts.bold or {}
    local fs = CFG.Fonts and CFG.Fonts.small or {}
    fonts.bold = loadFont(fb)
    fonts.small = loadFont(fs)
    fontsReady = true
end

local function drawTrackFill(x, y, w, h, frac, alphaMul, postGUI)
    local fillW = math.floor(w * clamp01(frac) + 0.5)
    if fillW <= 0 then
        return
    end

    local inset = sc(1)
    local fx, fy, fw, fh = x + inset, y + inset, fillW - inset * 2, h - inset * 2
    if fw <= 0 or fh <= 0 then
        return
    end

    local baseW = 360
    local srcW = math.max(2, (fw / math.max(1, w - inset * 2)) * baseW)
    local col = rgba(COL.trackFill, alphaMul)
    local ok = ProgressAssets.drawSection("progress_fill", fx, fy, fw, fh, srcW, 10, col, postGUI)

    if not ok then
        ProgressRounded.draw(fx, fy, fw, fh, sc(4), rgba(COL.accent, alphaMul), postGUI)
    end
end

local function drawPanelFallback(px, py, panelW, panelH, alphaMul, postGUI)
    ProgressRounded.draw(px, py, panelW, panelH, sc(10), rgba(COL.panel, alphaMul), postGUI)
    dxDrawRectangle(px + sc(1), py + sc(1), panelW - sc(2), sc(2), rgba(COL.accent, alphaMul), postGUI == true)
end

local function drawTextShadow(text, x1, y1, x2, y2, color, font, ax, ay, wordBreak)
    dxDrawText(text, x1 + 1, y1 + 1, x2 + 1, y2 + 1, rgba(COL.shadow, 0.9), 1, font, ax, ay, false, wordBreak == true, true)
    dxDrawText(text, x1, y1, x2, y2, color, 1, font, ax, ay, false, wordBreak == true, true)
end

local function clearCompleteTimer()
    if state.completeTimer and isTimer(state.completeTimer) then
        killTimer(state.completeTimer)
    end
    state.completeTimer = nil
end

local function detachRender()
    if state.renderHooked then
        removeEventHandler("onClientRender", root, Progress.onRender)
        state.renderHooked = false
    end
end

local function attachRender()
    if not state.renderHooked then
        addEventHandler("onClientRender", root, Progress.onRender)
        state.renderHooked = true
    end
end

local function finishProgress(cancelled)
    if not state.active then
        return false
    end

    clearCompleteTimer()
    state.active = false
    detachRender()

    local onComplete = state.onComplete
    local onCancel = state.onCancel
    state.onComplete = nil
    state.onCancel = nil

    if cancelled then
        if type(onCancel) == "function" then
            onCancel()
        end
        triggerServerEvent("crp_progress:cancelled", resourceRoot)
    else
        if type(onComplete) == "function" then
            onComplete()
        end
        triggerServerEvent("crp_progress:completed", resourceRoot)
    end
    return true
end

function Progress.onRender()
    if not state.active then
        detachRender()
        return
    end

    ensureFonts()
    updateMetrics()

    local now = getTickCount()
    local total = math.max(1, state.endTick - state.startTick)
    local elapsed = now - state.startTick
    local frac = clamp01(elapsed / total)
    local fadeMs = tonumber(CFG.FadeInMs) or 120
    local fadeAlpha = clamp01((now - state.fadeStart) / fadeMs)

    if now >= state.endTick then
        finishProgress(false)
        return
    end

    local panelW = sc(CFG.PanelW or 400)
    local panelH = sc(CFG.PanelH or 72)
    local px = (metrics.sx - panelW) / 2
    local py = metrics.sy * (tonumber(CFG.AnchorY) or 0.80) - panelH / 2
    local pad = sc(CFG.Pad or 16)
    local accentW = sc(CFG.AccentW or 3)
    local trackH = sc(CFG.TrackH or 8)
    local hasSubtitle = state.subtitle and state.subtitle ~= ""
    local contentX = px + pad + accentW + sc(8)
    local contentW = panelW - pad * 2 - accentW - sc(8)
    local postGUI = true
    local white = tocolor(255, 255, 255, math.floor(255 * fadeAlpha))
    local pctTxt = state.showPercent and ("%d%%"):format(math.floor(frac * 100 + 0.5)) or nil

    if not ProgressAssets.draw("progress_panel", px, py, panelW, panelH, white, postGUI) then
        drawPanelFallback(px, py, panelW, panelH, fadeAlpha, postGUI)
    end

    local accentX = px + sc(6)
    local accentTop = py + sc(12)
    local accentH = panelH - sc(24)
    ProgressAssets.draw("progress_accent_bar", accentX, accentTop, accentW, accentH, white, postGUI)

    local pointerY = accentTop + accentH * 0.5 - sc(6)
    ProgressAssets.draw("progress_accent_pointer", accentX + accentW + sc(1), pointerY, sc(8), sc(12), white, postGUI)

    local titleY = py + sc(14)
    local titleRight = contentX + contentW
    if pctTxt then
        titleRight = contentX + contentW - sc(44)
        drawTextShadow(
            pctTxt, contentX + contentW - sc(42), titleY, contentX + contentW, titleY + sc(18),
            rgba(COL.textAccent, fadeAlpha), fonts.bold, "right", "top"
        )
    end

    drawTextShadow(
        state.label ~= "" and state.label or "Procesando...",
        contentX, titleY, titleRight, titleY + sc(18),
        rgba(COL.text, fadeAlpha), fonts.bold, "left", "top", true
    )

    local trackY = py + panelH - pad - trackH
    if hasSubtitle then
        drawTextShadow(
            state.subtitle,
            contentX, titleY + sc(18), contentX + contentW, trackY - sc(6),
            rgba(COL.textDim, fadeAlpha), fonts.small, "left", "top", true
        )
    end

    if not ProgressAssets.draw("progress_track", contentX, trackY, contentW, trackH, white, postGUI) then
        ProgressRounded.draw(contentX, trackY, contentW, trackH, sc(4), rgba(COL.track, fadeAlpha), postGUI)
    end
    drawTrackFill(contentX, trackY, contentW, trackH, frac, fadeAlpha, postGUI)
end

local function normalizeOptions(duration, label, opts)
    if type(duration) == "table" then
        opts = duration
        duration = opts.duration or opts.time or opts.ms
        label = opts.label or opts.text or opts.title
    end
    opts = type(opts) == "table" and opts or {}
    return tonumber(duration) or 3000, tostring(label or opts.label or opts.text or "Procesando..."), opts
end

function Progress.start(duration, label, opts)
    duration, label, opts = normalizeOptions(duration, label, opts)
    duration = math.max(100, math.floor(duration))

    if state.active then
        finishProgress(true)
    end

    local now = getTickCount()
    state.active = true
    state.startTick = now
    state.endTick = now + duration
    state.fadeStart = now
    state.label = label
    state.subtitle = tostring(opts.subtitle or "")
    state.showPercent = opts.showPercent ~= false
    state.onComplete = opts.onComplete
    state.onCancel = opts.onCancel

    destroyFonts()
    ensureFonts()

    clearCompleteTimer()
    state.completeTimer = setTimer(function()
        finishProgress(false)
    end, duration + 50, 1)

    attachRender()
    return true
end

function Progress.stop(cancelled)
    if not state.active then
        return false
    end
    return finishProgress(cancelled == true)
end

function Progress.isActive()
    return state.active == true
end

function Progress.getFraction()
    if not state.active then
        return 0
    end
    local total = math.max(1, state.endTick - state.startTick)
    return clamp01((getTickCount() - state.startTick) / total)
end

local function onClientStart(duration, label, opts)
    Progress.start(duration, label, opts)
end

addEvent("crp_progress:start", true)
addEventHandler("crp_progress:start", root, onClientStart)

addEvent("crp_progress:stop", true)
addEventHandler("crp_progress:stop", root, function(cancelled)
    Progress.stop(cancelled == true)
end)

-- Compatibilidad con recursos que usan triggerClientEvent(..., "progressBar", ..., ms, text)
addEvent("progressBar", true)
addEventHandler("progressBar", root, function(duration, text)
    Progress.start(duration, text)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    Progress.stop(true)
    clearCompleteTimer()
    detachRender()
    destroyFonts()
    ProgressRounded.clearCache()
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    ensureFonts()
end)
