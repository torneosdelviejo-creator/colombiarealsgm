--[[ Sección Radar en PanelAyuda — preview embebido + confirmación de posición ]]

RadarSection = {
    res = "sistema-radarT",
    tab = 1,
    tabs = { "Calidad", "Apariencia" },
    prefs = nil,
    zones = {},
    scroll = 0,
    posTrial = nil, -- { previous, candidate, expires }
    previewActive = false,
    TRIAL_MS = 4000,
    ui = {
        titleX = 522,
        titleY = 154,
        tabY = 210,
        contentTop = 262,
        contentX = 522,
        contentW = 800,
        contentBottom = 1000,
        tabH = 34,
        rowGap = 10,
        toggleH = 52,
        segH = 40,
        sliderH = 44,
        gridCell = 34,
        leftW = 500,
        previewW = 268,
        previewH = 280,
    },
}

local H = {}
local POS_LABELS = {
    [1] = "Arriba izq.", [2] = "Arriba centro", [3] = "Arriba der.",
    [4] = "Centro izq.", [5] = "Centro", [6] = "Centro der.",
    [7] = "Abajo izq.", [8] = "Abajo centro", [9] = "Abajo der.",
}

function RadarSection.init(helpers)
    H = helpers or {}
end

function RadarSection.running()
    local res = getResourceFromName(RadarSection.res)
    return res and getResourceState(res) == "running"
end

local function callExport(fn, ...)
    if not RadarSection.running() then
        return nil
    end
    local res = getResourceFromName(RadarSection.res)
    local ok, result = pcall(call, res, fn, ...)
    if ok then
        return result
    end
    return nil
end

function RadarSection.refresh()
    RadarSection.prefs = callExport("getRadarUserSettings") or {}
    RadarSection.scroll = 0
end

local function offsetY()
    return H.getOffsetAnimY and H.getOffsetAnimY() or 0
end

local function animOpened()
    return H.getAnimState and H.getAnimState() == "opened"
end

local function inZone(x, y, w, h)
    if H.cursorInZone then
        return H.cursorInZone(x, y + offsetY(), w, h)
    end
    return false
end

local function drawText(text, x, y, w, h, color, font, ax, ay)
    if H.drawText then
        H.drawText(text, x, y + offsetY(), w, h, color, font, ax, ay)
    end
end

local function drawRounded(x, y, w, h, r, color)
    if H.drawPanelRounded then
        H.drawPanelRounded(x, y + offsetY(), w, h, r, color)
    end
end

local function colRed()
    return H.COL_REALS_RED or tocolor(220, 20, 20, 255)
end

local function fontValues()
    if H.getFuenteValores then return H.getFuenteValores() end
    return "default-bold"
end

local function fontNormal()
    if H.getFuente1 then return H.getFuente1() end
    return "default"
end

local function fontTitle()
    if H.getFuente3 then return H.getFuente3() end
    return "default-bold"
end

local function tabWidth()
    local ui = RadarSection.ui
    return (ui.contentW - (#RadarSection.tabs - 1) * 8) / #RadarSection.tabs
end

local function setMinimapVisibleForPanel(show)
    if not RadarSection.running() then
        return
    end
    local res = getResourceFromName(RadarSection.res)
    pcall(call, res, "changeMinimapVisualization", show and true or false)
end

local function clearRadarOverrides()
    callExport("clearRadarPanelOverrides")
    RadarSection.previewActive = false
end

local function designToScreenRect(x, y, w, h)
    local oy = offsetY()
    if H.toScreenX and H.toScreenY and H.getScale then
        local sc = H.getScale()
        return H.toScreenX(x), H.toScreenY(y + oy), w * sc, h * sc
    end
    return x, y + oy, w, h
end

local function pushEmbeddedPreview(areaX, areaY, areaW, areaH)
    -- Solo con el panel totalmente abierto. Durante la animación de cierre
    -- el draw sigue corriendo y re-aplicaba el preview tras onPanelClose.
    if not animOpened() or RadarSection.posTrial then
        return
    end
    local sx, sy, sw, sh = designToScreenRect(areaX, areaY, areaW, areaH)
    local size = math.min(sw, sh) * 0.88
    if size < 48 then
        size = math.min(sw, sh)
    end
    local rx = sx + (sw - size) * 0.5
    local ry = sy + (sh - size) * 0.5
    callExport("setRadarPositionTrial", false)
    callExport("setRadarPanelPreview", rx, ry, size, size)
    RadarSection.previewActive = true
end

local function stopPositionTrial(restorePrevious)
    local trial = RadarSection.posTrial
    RadarSection.posTrial = nil
    callExport("setRadarPositionTrial", false)
    if trial and restorePrevious then
        callExport("setRadarPositionLive", trial.previous)
        if RadarSection.prefs then
            RadarSection.prefs.position = trial.previous
        end
    end
end

local function confirmPositionTrial()
    local trial = RadarSection.posTrial
    if not trial then
        return
    end
    local pos = trial.candidate
    RadarSection.posTrial = nil
    callExport("setRadarPositionTrial", false)
    local prefs = {}
    for k, v in pairs(RadarSection.prefs or {}) do
        prefs[k] = v
    end
    prefs.position = pos
    callExport("applyRadarUserSettings", prefs)
    RadarSection.prefs = callExport("getRadarUserSettings") or prefs
end

local function startPositionTrial(newPos)
    newPos = tonumber(newPos)
    if not newPos then
        return
    end
    local current = (RadarSection.prefs and RadarSection.prefs.position) or 7
    local previous = current
    if RadarSection.posTrial then
        previous = RadarSection.posTrial.previous
        if RadarSection.posTrial.candidate == newPos then
            -- reiniciar temporizador
            RadarSection.posTrial.expires = getTickCount() + RadarSection.TRIAL_MS
            return
        end
    elseif newPos == current then
        return
    end

    RadarSection.posTrial = {
        previous = previous,
        candidate = newPos,
        expires = getTickCount() + RadarSection.TRIAL_MS,
    }
    if RadarSection.prefs then
        RadarSection.prefs.position = newPos
    end
    callExport("setRadarPanelPreview", false)
    callExport("setRadarPositionLive", newPos)
    callExport("setRadarPositionTrial", true)
    RadarSection.previewActive = false
end

local function tickPositionTrial()
    local trial = RadarSection.posTrial
    if not trial then
        return
    end
    if getTickCount() >= trial.expires then
        stopPositionTrial(true)
    end
end

local function patchPrefs(field, value)
    if RadarSection.posTrial then
        stopPositionTrial(true)
    end
    local prefs = {}
    for k, v in pairs(RadarSection.prefs or {}) do
        prefs[k] = v
    end
    prefs[field] = value
    callExport("applyRadarUserSettings", prefs)
    RadarSection.prefs = callExport("getRadarUserSettings") or prefs
end

local function sliderValueFromClick(z)
    if not H.getCursorDesignXY then
        return nil
    end
    local mx = H.getCursorDesignXY()
    if not mx then
        return nil
    end
    local t = (mx - z.trackX) / z.trackW
    if t < 0 then t = 0 elseif t > 1 then t = 1 end
    return z.minV + t * (z.maxV - z.minV)
end

function RadarSection.drawTabs()
    local ui = RadarSection.ui
    local tw = tabWidth()
    for i, name in ipairs(RadarSection.tabs) do
        local tx = ui.contentX + (i - 1) * (tw + 8)
        local active = RadarSection.tab == i
        local hover = animOpened() and inZone(tx, ui.tabY, tw, ui.tabH)
        local bg = active and colRed() or (hover and tocolor(44, 44, 50, 235) or tocolor(22, 22, 26, 205))
        drawRounded(tx, ui.tabY, tw, ui.tabH, 8, bg)
        drawText(name, tx, ui.tabY, tw, ui.tabH, tocolor(255, 255, 255, active and 255 or 205), fontValues(), "center", "center")
        RadarSection.zones[#RadarSection.zones + 1] = { k = "tab", index = i, x = tx, y = ui.tabY, w = tw, h = ui.tabH }
    end
end

function RadarSection.segmentRow(x, y, w, label, options, idx, field)
    local ui = RadarSection.ui
    drawText(label, x, y, w, 20, tocolor(185, 185, 192, 255), fontNormal(), "left", "top")
    local sy = y + 22
    local n = #options
    local segW = (w - (n - 1) * 6) / n
    idx = math.max(1, math.min(n, tonumber(idx) or 1))
    for i = 1, n do
        local sx0 = x + (i - 1) * (segW + 6)
        local selected = i == idx
        local hover = animOpened() and inZone(sx0, sy, segW, ui.segH)
        local bg = selected and colRed() or (hover and tocolor(44, 44, 50, 235) or tocolor(22, 22, 26, 205))
        drawRounded(sx0, sy, segW, ui.segH, 8, bg)
        local optLabel = options[i] or ("Opción " .. i)
        if #optLabel > 12 then
            optLabel = optLabel:sub(1, 11) .. "…"
        end
        drawText(optLabel, sx0, sy, segW, ui.segH, tocolor(255, 255, 255, selected and 255 or 205), fontValues(), "center", "center")
        RadarSection.zones[#RadarSection.zones + 1] = {
            k = "segment", field = field, value = i, x = sx0, y = sy, w = segW, h = ui.segH,
        }
    end
    return sy + ui.segH + ui.rowGap
end

function RadarSection.toggleRow(x, y, w, title, desc, value, field)
    local ui = RadarSection.ui
    local h = ui.toggleH
    local hover = animOpened() and inZone(x, y, w, h)
    drawRounded(x, y, w, h, 10, hover and tocolor(30, 30, 35, 230) or tocolor(20, 20, 24, 205))
    drawText(title, x + 14, y + 8, w - 90, 20, tocolor(255, 255, 255, 255), fontValues(), "left", "top")
    drawText(desc or "", x + 14, y + 28, w - 90, 18, tocolor(160, 160, 168, 255), fontNormal(), "left", "top")
    local swW, swH = 46, 24
    local swX = x + w - swW - 14
    local swY = y + (h - swH) / 2
    drawRounded(swX, swY, swW, swH, swH / 2, value and colRed() or tocolor(70, 70, 78, 255))
    local knob = swH - 6
    local knobX = value and (swX + swW - knob - 3) or (swX + 3)
    drawRounded(knobX, swY + 3, knob, knob, knob / 2, tocolor(255, 255, 255, 255))
    RadarSection.zones[#RadarSection.zones + 1] = { k = "toggle", field = field, x = x, y = y, w = w, h = h }
    return y + h + ui.rowGap
end

function RadarSection.sliderRow(x, y, w, label, value, minV, maxV, field, integer)
    local ui = RadarSection.ui
    drawText(label, x, y, w, 18, tocolor(185, 185, 192, 255), fontNormal(), "left", "top")
    local sy = y + 20
    local trackX, trackW = x + 14, w - 28
    drawRounded(trackX, sy + 10, trackW, 8, 4, tocolor(40, 40, 46, 255))
    local t = (value - minV) / (maxV - minV)
    if t < 0 then t = 0 elseif t > 1 then t = 1 end
    local fillW = math.max(8, trackW * t)
    drawRounded(trackX, sy + 10, fillW, 8, 4, colRed())
    local thumbX = trackX + trackW * t - 7
    drawRounded(thumbX, sy + 4, 14, 20, 7, tocolor(255, 255, 255, 240))
    local shown = integer and tostring(math.floor(value + 0.5)) or string.format("%.2f", value)
    drawText(shown, x + w - 60, y, 56, 18, tocolor(255, 255, 255, 220), fontValues(), "right", "top")
    RadarSection.zones[#RadarSection.zones + 1] = {
        k = "slider", field = field, minV = minV, maxV = maxV, integer = integer,
        trackX = trackX, trackW = trackW, x = x, y = sy, w = w, h = ui.sliderH,
    }
    return sy + ui.sliderH + ui.rowGap
end

function RadarSection.positionGrid(x, y, selected)
    local ui = RadarSection.ui
    local cell = ui.gridCell
    local gap = 6
    drawText("Posición en pantalla", x, y - 22, 300, 18, tocolor(185, 185, 192, 255), fontNormal(), "left", "bottom")
    for pos = 1, 9 do
        local col = (pos - 1) % 3
        local row = math.floor((pos - 1) / 3)
        local px = x + col * (cell + gap)
        local py = y + row * (cell + gap)
        local active = selected == pos
        local hover = animOpened() and inZone(px, py, cell, cell)
        local bg = active and colRed() or (hover and tocolor(44, 44, 50, 235) or tocolor(22, 22, 26, 205))
        drawRounded(px, py, cell, cell, 6, bg)
        drawText(tostring(pos), px, py, cell, cell, tocolor(255, 255, 255, active and 255 or 190), fontValues(), "center", "center")
        RadarSection.zones[#RadarSection.zones + 1] = {
            k = "pos", value = pos, x = px, y = py, w = cell, h = cell,
        }
    end
    return y + (cell + gap) * 3 + ui.rowGap
end

function RadarSection.drawPreviewPanel(x, y, w, h)
    local p = RadarSection.prefs or {}
    drawRounded(x, y, w, h, 12, tocolor(16, 16, 22, 235))
    drawText("Vista previa", x + 14, y + 10, w - 28, 22, tocolor(255, 255, 255, 240), fontValues(), "left", "center")

    local areaX, areaY = x + 14, y + 38
    local areaW, areaH = w - 28, h - 72
    drawRounded(areaX, areaY, areaW, areaH, 10, tocolor(8, 8, 12, 255))

    if RadarSection.posTrial then
        drawText("Probando posición\nen pantalla…", areaX, areaY, areaW, areaH,
            tocolor(170, 170, 178, 255), fontNormal(), "center", "center")
    elseif animOpened() then
        pushEmbeddedPreview(areaX, areaY, areaW, areaH)
        drawText("Minimapa en vivo", areaX + 8, areaY + 8, areaW - 16, 18,
            tocolor(120, 120, 128, 200), fontNormal(), "left", "top")
    else
        drawText("Minimapa", areaX, areaY, areaW, areaH,
            tocolor(140, 140, 148, 220), fontNormal(), "center", "center")
    end

    local pos = tonumber(p.position) or 7
    local label = POS_LABELS[pos] or ("Posición " .. tostring(pos))
    drawText(label, areaX + 8, y + h - 28, areaW - 16, 20, tocolor(160, 160, 168, 255), fontNormal(), "center", "center")
end

function RadarSection.drawTrialBanner()
    local trial = RadarSection.posTrial
    if not trial then
        return
    end
    local ui = RadarSection.ui
    local remain = math.max(0, math.ceil((trial.expires - getTickCount()) / 1000))
    local bw, bh = ui.contentW, 72
    local bx, by = ui.contentX, ui.contentBottom - bh - 4

    drawRounded(bx, by, bw, bh, 12, tocolor(18, 18, 24, 245))
    local posLabel = POS_LABELS[trial.candidate] or ("#" .. tostring(trial.candidate))
    drawText("¿Dejar el radar en " .. posLabel .. "?", bx + 16, by + 10, bw - 32, 22,
        tocolor(255, 255, 255, 255), fontValues(), "left", "top")
    drawText("Confirma o se restaura en " .. remain .. "s", bx + 16, by + 34, bw - 280, 20,
        tocolor(170, 170, 178, 255), fontNormal(), "left", "top")

    local btnW, btnH = 110, 34
    local cy = by + (bh - btnH) / 2
    local cancelX = bx + bw - btnW - 14
    local okX = cancelX - btnW - 10

    local okHover = animOpened() and inZone(okX, cy, btnW, btnH)
    drawRounded(okX, cy, btnW, btnH, 8, okHover and colRed() or tocolor(220, 20, 20, 230))
    drawText("Confirmar", okX, cy, btnW, btnH, tocolor(255, 255, 255, 255), fontValues(), "center", "center")
    RadarSection.zones[#RadarSection.zones + 1] = { k = "pos_ok", x = okX, y = cy, w = btnW, h = btnH }

    local cancelHover = animOpened() and inZone(cancelX, cy, btnW, btnH)
    drawRounded(cancelX, cy, btnW, btnH, 8, cancelHover and tocolor(62, 62, 70, 235) or tocolor(34, 34, 40, 220))
    drawText("Cancelar", cancelX, cy, btnW, btnH, tocolor(255, 255, 255, 235), fontValues(), "center", "center")
    RadarSection.zones[#RadarSection.zones + 1] = { k = "pos_cancel", x = cancelX, y = cy, w = btnW, h = btnH }
end

function RadarSection.drawTabQuality(x, y, w, scroll)
    local p = RadarSection.prefs or {}
    local cy = y - scroll
    local ui = RadarSection.ui
    w = ui.leftW

    local rowH = 22 + ui.segH + ui.rowGap
    if cy + rowH > ui.contentTop and cy < ui.contentBottom then
        RadarSection.segmentRow(x, cy, w, "Calidad del mapa", { "Bajo", "Medio", "Alto" }, p.mapQuality or 2, "mapQuality")
    end
    cy = cy + rowH

    if cy + rowH > ui.contentTop and cy < ui.contentBottom then
        RadarSection.segmentRow(x, cy, w, "Calidad del minimapa", { "Bajo", "Medio", "Alto" }, p.minimapQuality or 2, "minimapQuality")
    end
    cy = cy + rowH

    if cy + rowH > ui.contentTop and cy < ui.contentBottom then
        RadarSection.segmentRow(x, cy, w, "Nivel de detalle", { "Mínimo", "Completo" }, p.detailLevel or 2, "detailLevel")
    end
    cy = cy + rowH

    local toggleH = ui.toggleH + ui.rowGap
    if cy + toggleH > ui.contentTop and cy < ui.contentBottom then
        RadarSection.toggleRow(x, cy, w, "Solo en vehículo", "Oculta el minimapa a pie", p.requireVehicle == true, "requireVehicle")
    end
    cy = cy + toggleH

    if cy + rowH > ui.contentTop and cy < ui.contentBottom then
        RadarSection.segmentRow(x, cy, w, "Modo de visualización", { "2D", "3D" }, p.perspective3d ~= false and 2 or 1, "perspective3d")
    end
    cy = cy + rowH

    return cy - y + scroll
end

function RadarSection.drawTabAppearance(x, y, w, scroll)
    local p = RadarSection.prefs or {}
    local cy = y - scroll
    local ui = RadarSection.ui
    w = ui.leftW
    local rowH = 22 + ui.segH + ui.rowGap

    local gridH = 22 + (ui.gridCell + 6) * 3 + ui.rowGap
    if cy + gridH > ui.contentTop and cy < ui.contentBottom then
        RadarSection.positionGrid(x, cy + 22, p.position or 7)
    end
    cy = cy + gridH

    if cy + rowH > ui.contentTop and cy < ui.contentBottom then
        local themeIdx = ({ default = 1, gtav = 2, dark = 3 })[p.theme or "default"] or 1
        RadarSection.segmentRow(x, cy, w, "Tema del mapa", { "Default", "Claro", "Oscuro" }, themeIdx, "theme")
    end
    cy = cy + rowH

    if cy + rowH > ui.contentTop and cy < ui.contentBottom then
        local fmtIdx = ({ circle = 1, square = 2, octagon = 3 })[p.format or "circle"] or 1
        RadarSection.segmentRow(x, cy, w, "Formato del minimapa", { "Círculo", "Cuadrado", "Octágono" }, fmtIdx, "format")
    end
    cy = cy + rowH

    local sliderH = ui.sliderH + ui.rowGap
    if cy + sliderH > ui.contentTop and cy < ui.contentBottom then
        RadarSection.sliderRow(x, cy, w, "Tamaño del minimapa", p.size or 0.7, 0.45, 1.0, "size", false)
    end
    cy = cy + sliderH

    if cy + sliderH > ui.contentTop and cy < ui.contentBottom then
        RadarSection.sliderRow(x, cy, w, "Blips en el radar", p.blipMinimapSize or 22, 10, 48, "blipMinimapSize", true)
    end
    cy = cy + sliderH

    if cy + sliderH > ui.contentTop and cy < ui.contentBottom then
        RadarSection.sliderRow(x, cy, w, "Blips en mapa (F11)", p.blipBigmapSize or 32, 16, 56, "blipBigmapSize", true)
    end
    cy = cy + sliderH

    return cy - y + scroll
end

function RadarSection.draw()
    local ui = RadarSection.ui
    local title = (PanelAyudaConfig and PanelAyudaConfig.ui and PanelAyudaConfig.ui.tituloRadar) or "Minimapa y radar"
    if H.drawSectionTitle then
        H.drawSectionTitle("radar", title, ui.titleX, ui.titleY, 800, 40, fontTitle())
    else
        drawText(title, ui.titleX, ui.titleY, 800, 40, tocolor(255, 255, 255, 255), fontTitle(), "left", "center")
    end

    RadarSection.zones = {}
    tickPositionTrial()

    if not RadarSection.running() then
        drawText("El sistema de radar no está disponible.", ui.contentX, ui.contentTop + 30, ui.contentW, 30,
            tocolor(220, 130, 130, 255), fontValues(), "left", "top")
        return
    end

    if not RadarSection.prefs then
        RadarSection.refresh()
    end

    RadarSection.drawTabs()

    local contentH = 0
    local x, y = ui.contentX, ui.contentTop
    local scroll = RadarSection.scroll or 0

    if RadarSection.tab == 1 then
        contentH = RadarSection.drawTabQuality(x, y, ui.leftW, scroll)
    else
        contentH = RadarSection.drawTabAppearance(x, y, ui.leftW, scroll)
    end

    RadarSection.drawPreviewPanel(
        ui.contentX + ui.leftW + 16,
        ui.contentTop,
        ui.previewW,
        ui.previewH
    )

    if RadarSection.posTrial then
        RadarSection.drawTrialBanner()
    end

    local visibleH = ui.contentBottom - ui.contentTop
    local maxScroll = math.max(0, contentH - visibleH)
    if RadarSection.scroll > maxScroll then
        RadarSection.scroll = maxScroll
    end
    if maxScroll > 0 then
        local trackX = ui.contentX + ui.leftW - 8
        drawRounded(trackX, ui.contentTop, 4, visibleH, 2, tocolor(255, 255, 255, 25))
        local thumbH = math.max(36, visibleH * (visibleH / contentH))
        local thumbY = ui.contentTop + (visibleH - thumbH) * (RadarSection.scroll / maxScroll)
        drawRounded(trackX, thumbY, 4, thumbH, 2, colRed())
    end

    if not RadarSection.posTrial then
        local hint = (PanelAyudaConfig and PanelAyudaConfig.ui and PanelAyudaConfig.ui.radarGuardado)
            or "Los cambios se guardan por personaje."
        drawText(hint, ui.contentX, ui.contentBottom + 8, ui.contentW - 200, 22, tocolor(150, 150, 158, 255), fontNormal(), "left", "top")

        local rbW, rbH = 180, 38
        local rbX = ui.contentX + ui.contentW - rbW
        local rbY = ui.contentBottom + 4
        local rbHover = animOpened() and inZone(rbX, rbY, rbW, rbH)
        drawRounded(rbX, rbY, rbW, rbH, 9, rbHover and tocolor(62, 62, 70, 235) or tocolor(34, 34, 40, 220))
        drawText("Restablecer", rbX, rbY, rbW, rbH, tocolor(255, 255, 255, 235), fontValues(), "center", "center")
        RadarSection.zones[#RadarSection.zones + 1] = { k = "reset", x = rbX, y = rbY, w = rbW, h = rbH }
    end
end

function RadarSection.applySegment(field, value)
    if field == "mapQuality" or field == "minimapQuality" or field == "detailLevel" then
        patchPrefs(field, value)
    elseif field == "perspective3d" then
        patchPrefs("perspective3d", value == 2)
    elseif field == "theme" then
        local themes = { "default", "gtav", "dark" }
        patchPrefs("theme", themes[value] or "default")
    elseif field == "format" then
        local formats = { "circle", "square", "octagon" }
        patchPrefs("format", formats[value] or "circle")
    end
end

function RadarSection.applySlider(field, value, integer)
    if integer then
        value = math.floor(value + 0.5)
    end
    if field == "size" or field == "blipMinimapSize" or field == "blipBigmapSize" then
        patchPrefs(field, value)
    end
end

function RadarSection.click()
    if not RadarSection.running() then
        return
    end
    for _, z in ipairs(RadarSection.zones or {}) do
        if inZone(z.x, z.y, z.w, z.h) then
            if z.k == "pos_ok" then
                confirmPositionTrial()
            elseif z.k == "pos_cancel" then
                stopPositionTrial(true)
            elseif z.k == "tab" then
                if RadarSection.posTrial then
                    stopPositionTrial(true)
                end
                RadarSection.tab = z.index
                RadarSection.scroll = 0
            elseif z.k == "toggle" and z.field == "requireVehicle" then
                patchPrefs("requireVehicle", not (RadarSection.prefs.requireVehicle == true))
            elseif z.k == "segment" and z.field then
                RadarSection.applySegment(z.field, z.value)
            elseif z.k == "pos" then
                startPositionTrial(z.value)
            elseif z.k == "slider" and z.field then
                local val = sliderValueFromClick(z)
                if val then
                    RadarSection.applySlider(z.field, val, z.integer)
                end
            elseif z.k == "reset" then
                if RadarSection.posTrial then
                    stopPositionTrial(false)
                end
                callExport("resetRadarUserSettings")
                RadarSection.refresh()
            end
            break
        end
    end
end

function RadarSection.scrollBy(delta)
    local ui = RadarSection.ui
    if not inZone(ui.contentX, ui.contentTop, ui.leftW, ui.contentBottom - ui.contentTop) then
        return false
    end
    RadarSection.scroll = (RadarSection.scroll or 0) + delta
    if RadarSection.scroll < 0 then
        RadarSection.scroll = 0
    end
    return true
end

function RadarSection.onPanelOpen()
    -- F1 abierto: nunca radar en la esquina
    setMinimapVisibleForPanel(false)
    clearRadarOverrides()
    RadarSection.posTrial = nil
end

function RadarSection.onPanelClose()
    if RadarSection.posTrial then
        stopPositionTrial(true)
    end
    clearRadarOverrides()
    setMinimapVisibleForPanel(true)
end

--- Llamar al terminar la animación de cierre (refuerzo anti-preview pegado).
function RadarSection.onPanelClosedFully()
    RadarSection.posTrial = nil
    clearRadarOverrides()
    setMinimapVisibleForPanel(true)
end

function RadarSection.onEnter()
    -- Solo preview embebido; sin radar en esquina
    setMinimapVisibleForPanel(false)
    RadarSection.previewActive = false
end

function RadarSection.onLeave()
    if RadarSection.posTrial then
        stopPositionTrial(true)
    end
    clearRadarOverrides()
    setMinimapVisibleForPanel(false)
end
