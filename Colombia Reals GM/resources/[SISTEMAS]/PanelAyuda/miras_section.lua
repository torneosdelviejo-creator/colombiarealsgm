--[[ Sección Miras en PanelAyuda — usa exports de crp_miras ]]

MirasSection = {
    res = "crp_miras",
    tab = 1,
    tabs = { "Opciones", "Galería" },
    prefs = nil,
    catalog = nil,
    colors = nil,
    zones = {},
    scroll = 0,
    svgCache = {},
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
        sliderH = 44,
        previewW = 268,
        previewH = 230,
        leftW = 500,
    },
}

local H = {}

function MirasSection.init(helpers)
    H = helpers or {}
end

function MirasSection.running()
    local res = getResourceFromName(MirasSection.res)
    return res and getResourceState(res) == "running"
end

local function callExport(fn, ...)
    if not MirasSection.running() then
        return nil
    end
    local ok, result = pcall(exports[MirasSection.res][fn], exports[MirasSection.res], ...)
    if ok then
        return result
    end
    return nil
end

function MirasSection.refresh()
    MirasSection.prefs = callExport("getMirasPrefsForPanel") or {}
    MirasSection.catalog = callExport("getMirasCatalogForPanel") or {}
    MirasSection.colors = callExport("getMirasColorsForPanel") or {}
    MirasSection.scroll = 0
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

local function drawImage(x, y, w, h, tex, color, rot)
    if H.drawImage and isElement(tex) then
        H.drawImage(x, y + offsetY(), w, h, tex, color, rot)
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
    local ui = MirasSection.ui
    return (ui.contentW - (#MirasSection.tabs - 1) * 8) / #MirasSection.tabs
end

local function getPreviewColor(p)
    p = p or {}
    if p.useCustomColor then
        return p.customR or 255, p.customG or 255, p.customB or 255
    end
    local colors = MirasSection.colors or {}
    local c = colors[p.colorIndex or 1] or colors[1] or { r = 255, g = 255, b = 255 }
    return c.r or 255, c.g or 255, c.b or 255
end

local function findCrosshairSvg(crosshairId)
    for _, row in ipairs(MirasSection.catalog or {}) do
        if row.id == crosshairId then
            return row.svg
        end
    end
    return nil
end

local function getCrosshairSvg(crosshairId, size, svgRel)
    svgRel = svgRel or findCrosshairSvg(crosshairId)
    if not svgRel then
        return nil
    end
    size = math.max(8, math.floor(tonumber(size) or 32))
    local cacheKey = tostring(crosshairId) .. ":" .. size
    local cached = MirasSection.svgCache[cacheKey]
    if cached and isElement(cached) then
        return cached
    end
    local path = ":" .. MirasSection.res .. "/" .. svgRel
    if not fileExists(path) then
        return nil
    end
    local el = svgCreate(size, size, path)
    if el then
        MirasSection.svgCache[cacheKey] = el
    end
    return el
end

local function drawCrosshairGraphic(cx, cy, size, crosshairId, svgRel, r, g, b, alpha)
    local tex = getCrosshairSvg(crosshairId, size, svgRel)
    if not tex then
        drawText("+", cx - 20, cy - 20, 40, 40, tocolor(r, g, b, alpha or 255), fontValues(), "center", "center")
        return
    end
    drawImage(cx - size * 0.5, cy - size * 0.5, size, size, tex, tocolor(r, g, b, alpha or 255))
end

function MirasSection.drawPreviewPanel(x, y, w, h, p)
    p = p or {}
    drawRounded(x, y, w, h, 12, tocolor(16, 16, 22, 235))
    drawText("Vista previa", x + 14, y + 10, w - 28, 22, tocolor(255, 255, 255, 240), fontValues(), "left", "center")

    local areaX, areaY = x + 14, y + 38
    local areaW, areaH = w - 28, h - 52
    drawRounded(areaX, areaY, areaW, areaH, 10, tocolor(8, 8, 12, 255))

    local previewSize = math.min(72, math.max(14, tonumber(p.size) or 26))
    local alpha = tonumber(p.alpha) or 230
    local r, g, b = getPreviewColor(p)
    local centerX = areaX + areaW * 0.5
    local centerY = areaY + areaH * 0.5

    if p.enabled ~= false then
        drawCrosshairGraphic(centerX, centerY, previewSize, p.crosshairId or "plus", nil, r, g, b, alpha)
    else
        drawText("Mira desactivada", areaX, areaY, areaW, areaH, tocolor(140, 140, 148, 220), fontNormal(), "center", "center")
    end

    local label = "plus"
    for _, row in ipairs(MirasSection.catalog or {}) do
        if row.id == p.crosshairId then
            label = row.label or row.id
            break
        end
    end
    drawText(label, areaX + 8, areaY + areaH - 24, areaW - 16, 18, tocolor(160, 160, 168, 255), fontNormal(), "center", "center")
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
    return math.floor(z.minV + t * (z.maxV - z.minV) + 0.5)
end

function MirasSection.drawTabs()
    local ui = MirasSection.ui
    local tw = tabWidth()
    for i, name in ipairs(MirasSection.tabs) do
        local tx = ui.contentX + (i - 1) * (tw + 8)
        local active = MirasSection.tab == i
        local hover = animOpened() and inZone(tx, ui.tabY, tw, ui.tabH)
        local bg = active and colRed() or (hover and tocolor(44, 44, 50, 235) or tocolor(22, 22, 26, 205))
        drawRounded(tx, ui.tabY, tw, ui.tabH, 8, bg)
        drawText(name, tx, ui.tabY, tw, ui.tabH, tocolor(255, 255, 255, active and 255 or 205), fontValues(), "center", "center")
        MirasSection.zones[#MirasSection.zones + 1] = { k = "tab", index = i, x = tx, y = ui.tabY, w = tw, h = ui.tabH }
    end
end

function MirasSection.toggleRow(x, y, w, title, desc, value, field)
    local ui = MirasSection.ui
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
    MirasSection.zones[#MirasSection.zones + 1] = { k = "toggle", field = field, x = x, y = y, w = w, h = h }
    return y + h + ui.rowGap
end

function MirasSection.sliderRow(x, y, w, label, value, minV, maxV, field)
    local ui = MirasSection.ui
    drawText(label, x, y, w, 18, tocolor(185, 185, 192, 255), fontNormal(), "left", "top")
    local sy = y + 20
    local trackX, trackW = x + 14, w - 28
    drawRounded(trackX, sy + 10, trackW, 8, 4, tocolor(40, 40, 46, 255))
    local t = (value - minV) / (maxV - minV)
    if t < 0 then t = 0 elseif t > 1 then t = 1 end
    drawRounded(trackX, sy + 10, math.max(8, trackW * t), 8, 4, colRed())
    local thumbX = trackX + trackW * t - 7
    drawRounded(thumbX, sy + 4, 14, 20, 7, tocolor(255, 255, 255, 240))
    drawText(tostring(value), x + w - 60, y, 56, 18, tocolor(255, 255, 255, 220), fontValues(), "right", "top")
    MirasSection.zones[#MirasSection.zones + 1] = {
        k = "slider", field = field, minV = minV, maxV = maxV,
        trackX = trackX, trackW = trackW, x = x, y = sy, w = w, h = ui.sliderH,
    }
    return sy + ui.sliderH + ui.rowGap
end

function MirasSection.drawTabOptions(x, y, w, scroll)
    local p = MirasSection.prefs or {}
    local cy = y - scroll
    local ui = MirasSection.ui
    w = ui.leftW

    local toggleH = ui.toggleH + ui.rowGap
    if cy + toggleH > ui.contentTop and cy < ui.contentBottom then
        MirasSection.toggleRow(x, cy, w, "Activar mira custom", "Muestra la mira personalizada", p.enabled == true, "enabled")
    end
    cy = cy + toggleH

    if cy + toggleH > ui.contentTop and cy < ui.contentBottom then
        MirasSection.toggleRow(x, cy, w, "Solo al apuntar/disparar", "Oculta la mira en reposo", p.onlyWhenAiming == true, "onlyWhenAiming")
    end
    cy = cy + toggleH

    if cy + toggleH > ui.contentTop and cy < ui.contentBottom then
        MirasSection.toggleRow(x, cy, w, "Ocultar mira nativa", "Esconde el crosshair de GTA", p.hideNative == true, "hideNative")
    end
    cy = cy + toggleH + 8

    local sliderH = ui.sliderH + ui.rowGap
    if cy + sliderH > ui.contentTop and cy < ui.contentBottom then
        MirasSection.sliderRow(x, cy, w, "Tamaño", p.size or 26, 10, 64, "size")
    end
    cy = cy + sliderH

    if cy + sliderH > ui.contentTop and cy < ui.contentBottom then
        MirasSection.sliderRow(x, cy, w, "Opacidad", p.alpha or 230, 40, 255, "alpha")
    end
    cy = cy + sliderH + 10

    if cy + 18 > ui.contentTop and cy < ui.contentBottom then
        drawText("Color", x, cy, 120, 18, tocolor(185, 185, 192, 255), fontNormal(), "left", "top")
    end
    cy = cy + 22
    local csz, pad = 28, 10
    local colors = MirasSection.colors or {}
    for i, c in ipairs(colors) do
        local px = x + (i - 1) * (csz + pad)
        local py = cy
        if py + csz > ui.contentTop and py < ui.contentBottom then
            local selected = (not p.useCustomColor) and (p.colorIndex == i)
            drawRounded(px - 2, py - 2, csz + 4, csz + 4, 6, selected and colRed() or tocolor(255, 255, 255, 40))
            drawRounded(px, py, csz, csz, 4, tocolor(c.r or 255, c.g or 255, c.b or 255, 255))
        end
        MirasSection.zones[#MirasSection.zones + 1] = { k = "color", index = i, x = x + (i - 1) * (csz + pad), y = cy, w = csz, h = csz }
    end

    local rgbX = x + #colors * (csz + pad) + 8
    local rgbY = cy
    if rgbY + csz > ui.contentTop and rgbY < ui.contentBottom then
        local rgbHover = animOpened() and inZone(rgbX, cy, 70, csz)
        drawRounded(rgbX, rgbY, 70, csz, 6, rgbHover and tocolor(44, 44, 50, 235) or tocolor(22, 22, 26, 205))
        drawText("RGB", rgbX, rgbY, 70, csz, tocolor(255, 255, 255, 220), fontValues(), "center", "center")
    end
    MirasSection.zones[#MirasSection.zones + 1] = { k = "rgb", x = rgbX, y = cy, w = 70, h = csz }

    cy = cy + csz + ui.rowGap
    return cy - y + scroll
end

function MirasSection.drawTabGallery(x, y, w, scroll)
    local p = MirasSection.prefs or {}
    local ui = MirasSection.ui
    local cardW, cardH, gap = 118, 118, 12
    local cols = 4
    local catalog = MirasSection.catalog or {}
    local cy = y - scroll
    local r, g, b = getPreviewColor(p)
    local alpha = tonumber(p.alpha) or 230
    local iconSize = 56

    for idx, row in ipairs(catalog) do
        local col = (idx - 1) % cols
        local rowIdx = math.floor((idx - 1) / cols)
        local px = x + col * (cardW + gap)
        local py = cy + rowIdx * (cardH + gap)
        if py + cardH > ui.contentTop and py < ui.contentBottom then
            local selected = p.crosshairId == row.id
            local hover = animOpened() and inZone(px, py, cardW, cardH)
            local bg = selected and colRed() or (hover and tocolor(44, 44, 50, 235) or tocolor(22, 22, 26, 205))
            drawRounded(px, py, cardW, cardH, 10, bg)
            drawRounded(px + 8, py + 8, cardW - 16, cardH - 34, 8, tocolor(8, 8, 12, 255))
            drawCrosshairGraphic(px + cardW * 0.5, py + 42, iconSize, row.id, row.svg, r, g, b, alpha)
            drawText(row.label or row.id, px + 6, py + cardH - 28, cardW - 12, 22, tocolor(255, 255, 255, selected and 255 or 205), fontValues(), "center", "center")
        end
        MirasSection.zones[#MirasSection.zones + 1] = {
            k = "crosshair", id = row.id, x = px, y = py, w = cardW, h = cardH,
        }
    end

    local rows = math.max(1, math.ceil(#catalog / cols))
    return rows * (cardH + gap)
end

function MirasSection.draw()
    local ui = MirasSection.ui
    local title = (PanelAyudaConfig and PanelAyudaConfig.ui and PanelAyudaConfig.ui.tituloMiras) or "Miras personalizadas"
    if H.drawSectionTitle then
        H.drawSectionTitle("miras", title, ui.titleX, ui.titleY, 800, 40, fontTitle())
    else
        drawText(title, ui.titleX, ui.titleY, 800, 40, tocolor(255, 255, 255, 255), fontTitle(), "left", "center")
    end

    MirasSection.zones = {}

    if not MirasSection.running() then
        drawText("El sistema de miras no está disponible.", ui.contentX, ui.contentTop + 30, ui.contentW, 30,
            tocolor(220, 130, 130, 255), fontValues(), "left", "top")
        return
    end

    if not MirasSection.prefs then
        MirasSection.refresh()
    end

    MirasSection.drawTabs()

    local contentH = 0
    local x, y, w = ui.contentX, ui.contentTop, ui.contentW
    local scroll = MirasSection.scroll or 0

    if MirasSection.tab == 1 then
        contentH = MirasSection.drawTabOptions(x, y, w, scroll)
        MirasSection.drawPreviewPanel(
            ui.contentX + ui.leftW + 16,
            ui.contentTop,
            ui.previewW,
            ui.previewH,
            MirasSection.prefs
        )
    else
        contentH = MirasSection.drawTabGallery(x, y, w, scroll)
    end

    local visibleH = ui.contentBottom - ui.contentTop
    local maxScroll = math.max(0, contentH - visibleH)
    if MirasSection.scroll > maxScroll then
        MirasSection.scroll = maxScroll
    end
    if maxScroll > 0 then
        local trackX = ui.contentX + ui.contentW - 8
        drawRounded(trackX, ui.contentTop, 4, visibleH, 2, tocolor(255, 255, 255, 25))
        local thumbH = math.max(36, visibleH * (visibleH / contentH))
        local thumbY = ui.contentTop + (visibleH - thumbH) * (MirasSection.scroll / maxScroll)
        drawRounded(trackX, thumbY, 4, thumbH, 2, colRed())
    end

    local hint = (PanelAyudaConfig and PanelAyudaConfig.ui and PanelAyudaConfig.ui.mirasGuardado)
        or "Los cambios se guardan en tu cliente."
    drawText(hint, ui.contentX, ui.contentBottom + 8, ui.contentW, 22, tocolor(150, 150, 158, 255), fontNormal(), "left", "top")

    local rbW, rbH = 180, 38
    local rbX = ui.contentX + ui.contentW - rbW
    local rbY = ui.contentBottom + 4
    local rbHover = animOpened() and inZone(rbX, rbY, rbW, rbH)
    drawRounded(rbX, rbY, rbW, rbH, 9, rbHover and tocolor(62, 62, 70, 235) or tocolor(34, 34, 40, 220))
    drawText("Restablecer", rbX, rbY, rbW, rbH, tocolor(255, 255, 255, 235), fontValues(), "center", "center")
    MirasSection.zones[#MirasSection.zones + 1] = { k = "reset", x = rbX, y = rbY, w = rbW, h = rbH }
end

function MirasSection.click()
    if not MirasSection.running() then
        return
    end
    for _, z in ipairs(MirasSection.zones or {}) do
        if inZone(z.x, z.y, z.w, z.h) then
            if z.k == "tab" then
                MirasSection.tab = z.index
                MirasSection.scroll = 0
            elseif z.k == "toggle" and z.field then
                local p = MirasSection.prefs or {}
                callExport("setMirasToggleKey", z.field, not (p[z.field] == true))
                MirasSection.prefs = callExport("getMirasPrefsForPanel")
            elseif z.k == "slider" and z.field then
                local val = sliderValueFromClick(z)
                if val then
                    callExport("setMirasPrefKey", z.field, val)
                    MirasSection.prefs = callExport("getMirasPrefsForPanel")
                end
            elseif z.k == "color" and z.index then
                callExport("setMirasColorIndex", z.index)
                MirasSection.prefs = callExport("getMirasPrefsForPanel")
            elseif z.k == "rgb" then
                callExport("openMirasColorPickerForPanel", MirasSection.ui.contentX, MirasSection.ui.contentTop, MirasSection.ui.contentW)
                MirasSection.prefs = callExport("getMirasPrefsForPanel")
            elseif z.k == "crosshair" and z.id then
                callExport("setMirasCrosshairId", z.id)
                MirasSection.prefs = callExport("getMirasPrefsForPanel")
            elseif z.k == "reset" then
                callExport("resetMirasPrefsForPanel")
                MirasSection.refresh()
            end
            break
        end
    end
end

function MirasSection.scrollBy(delta)
    local ui = MirasSection.ui
    if not inZone(ui.contentX, ui.contentTop, ui.contentW, ui.contentBottom - ui.contentTop) then
        return false
    end
    MirasSection.scroll = (MirasSection.scroll or 0) + delta
    if MirasSection.scroll < 0 then
        MirasSection.scroll = 0
    end
    return true
end
