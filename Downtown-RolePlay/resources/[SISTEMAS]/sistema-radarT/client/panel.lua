--[[ Panel /panelradar — ajustes del minimapa (tema PanelAyuda) ]]

CRPRadarPanel = {
    open = false,
    hover = nil,
    draggingSlider = nil,
    sliderTracks = {},
}

local PANEL_W, PANEL_H = 880, 720
local PAD = 24
local HEADER_H = 76
local FOOTER_H = 56
local COL_GAP = 24
local QUALITY_SCALES = { 1.0, 1.5, 2.0 }

local BLIP_MIN = 10
local BLIP_MAX = 48
local BIGMAP_BLIP_MIN = 16
local BIGMAP_BLIP_MAX = 56

local SEG_H = 28
local TOGGLE_H = 52
local SLIDER_H = 48
local ROW_GAP = 8

local handlers = { render = false, click = false, key = false }

local function registerSliderTrack(id, trackX, trackW, minV, maxV)
    CRPRadarPanel.sliderTracks[id] = { x = trackX, w = trackW, min = minV, max = maxV }
end

local function getLayout()
    local px, py = RadarUI.panelRect(PANEL_W, PANEL_H)
    local bodyX = px + PAD
    local bodyW = PANEL_W - PAD * 2
    local colW = math.floor((bodyW - COL_GAP) * 0.5)
    local listY = py + HEADER_H + 10
    local footY = py + PANEL_H - FOOTER_H - 14
    local bodyH = footY - listY - 12

    return {
        px = px, py = py,
        bodyX = bodyX, bodyW = bodyW, bodyH = bodyH,
        leftX = bodyX, leftW = colW,
        rightX = bodyX + colW + COL_GAP, rightW = colW,
        listY = listY, footY = footY,
        btnW = 118, btnH = 34,
    }
end

local function applyQuality()
    local q = Config.radar.minimapQuality or 2
    Config.radar.renderScale = QUALITY_SCALES[q] or 1.5
end

function CRPRadarPanel.applyAll()
    applyQuality()
    if Config.map.themes[Config.map.theme] then
        CRPRender.reloadTheme()
    end
end

local function setThemeKey(key)
    if Config.map.themes[key] then
        Config.map.theme = key
        CRPRender.reloadTheme()
    end
end

local function drawFieldLabel(x, y, w, text)
    RadarUI.drawText(text, x, y, w, RadarUI.LINE_SMALL, RadarUI.COL_TEXT_DIM, RadarUI.font("small"), "left", "top")
    return y + RadarUI.LINE_SMALL + 8
end

local function afterRow(y, h)
    return y + h + ROW_GAP
end

local function drawSectionTitle(x, y, w, text)
    RadarUI.drawText(text, x, y, w, RadarUI.LINE_BODY, RadarUI.COL_TEXT, RadarUI.font("bold"), "left", "top")
    return y + RadarUI.LINE_BODY + 8
end

local function drawLeftColumn(L, hover)
    local x, w = L.leftX, L.leftW
    local y = L.listY

    y = drawSectionTitle(x, y, w, "Calidad y detalle")

    y = drawFieldLabel(x, y, w, "Calidad del mapa")
    local h1 = RadarUI.segment(x, y, w, SEG_H, { "Bajo", "Medio", "Alto" }, Config.radar.mapQuality or 2, "mapQ")
    if h1 then hover = h1 end
    y = afterRow(y, SEG_H)

    y = drawFieldLabel(x, y, w, "Calidad del minimapa")
    local h2 = RadarUI.segment(x, y, w, SEG_H, { "Bajo", "Medio", "Alto" }, Config.radar.minimapQuality or 2, "miniQ")
    if h2 then hover = h2 end
    y = afterRow(y, SEG_H)

    y = drawFieldLabel(x, y, w, "Nivel de detalle")
    local h3 = RadarUI.segment(x, y, w, SEG_H, { "Mínimo", "Completo" }, Config.radar.detailLevel or 2, "detail")
    if h3 then hover = h3 end
    y = afterRow(y, SEG_H)

    local h4 = RadarUI.toggleRow(x, y, w, TOGGLE_H, "Solo en vehículo", "Oculta el minimapa a pie", Config.radar.requireVehicle, "vehicle")
    if h4 then hover = h4 end
    y = afterRow(y, TOGGLE_H)

    y = drawFieldLabel(x, y, w, "Modo de visualización")
    local modeSel = Config.radar.perspective.enabled and 2 or 1
    local h5 = RadarUI.segment(x, y, w, SEG_H, { "2D", "3D" }, modeSel, "mode")
    if h5 then hover = h5 end

    return hover
end

local function drawRightColumn(L, hover)
    local x, w = L.rightX, L.rightW
    local y = L.listY

    y = drawSectionTitle(x, y, w, "Posición en pantalla")
    local gridCell = 32
    local gridX = x + (w - (gridCell * 3 + 10)) / 2
    local h7 = RadarUI.positionGrid(gridX, y, gridCell, Config.radar.position or 7, "pos")
    if h7 then hover = h7 end
    y = y + gridCell * 3 + 18

    y = drawSectionTitle(x, y, w, "Apariencia")

    y = drawFieldLabel(x, y, w, "Tema del mapa")
    local themeIdx = ({ default = 1, gtav = 2, dark = 3 })[Config.map.theme] or 1
    local h6 = RadarUI.segment(x, y, w, SEG_H, { "Default", "Claro", "Oscuro" }, themeIdx, "theme")
    if h6 then hover = h6 end
    y = afterRow(y, SEG_H)

    y = drawFieldLabel(x, y, w, "Formato del minimapa")
    local fmtIdx = ({ circle = 1, square = 2, octagon = 3 })[Config.radar.format] or 1
    local h8 = RadarUI.segment(x, y, w, SEG_H, { "Círculo", "Cuadrado", "Octágono" }, fmtIdx, "fmt")
    if h8 then hover = h8 end
    y = afterRow(y, SEG_H)

    y = drawSectionTitle(x, y, w, "Tamaños")

    local h9 = RadarUI.sliderRow(x, y, w, SLIDER_H, "Tamaño del minimapa", Config.radar.size or 0.7, 0.45, 1.0, "size")
    if h9 then hover = h9 end
    registerSliderTrack("size", x + 16, w - 32, 0.45, 1.0)
    y = afterRow(y, SLIDER_H)

    local h10 = RadarUI.sliderRow(x, y, w, SLIDER_H, "Blips en el radar",
        Config.blips.minimapSize or 22, BLIP_MIN, BLIP_MAX, "blipMini", 1, { format = "px" })
    if h10 then hover = h10 end
    registerSliderTrack("blipMini", x + 16, w - 32, BLIP_MIN, BLIP_MAX)
    y = afterRow(y, SLIDER_H)

    local h11 = RadarUI.sliderRow(x, y, w, SLIDER_H, "Blips en el mapa (F11)",
        Config.blips.bigmapSize or 32, BIGMAP_BLIP_MIN, BIGMAP_BLIP_MAX, "blipBig", 1, { format = "px" })
    if h11 then hover = h11 end
    registerSliderTrack("blipBig", x + 16, w - 32, BIGMAP_BLIP_MIN, BIGMAP_BLIP_MAX)

    return hover
end

local function drawMainView(L, hover)
    RadarUI.drawRect(L.leftX + L.leftW + math.floor(COL_GAP * 0.5) - 1, L.listY, 1, L.bodyH,
        RadarUI.withAlpha(RadarUI.COL_BORDER, 0.5))
    hover = drawLeftColumn(L, hover) or hover
    hover = drawRightColumn(L, hover) or hover
    return hover
end

local function onRender()
    if not CRPRadarPanel.open then
        return
    end

    RadarUI.updateMetrics()
    RadarUI.loadFonts()
    CRPRadarPanel.sliderTracks = {}

    local L = getLayout()
    local hover = nil
    local sw, sh = guiGetScreenSize()

    dxDrawRectangle(0, 0, sw, sh, tocolor(0, 0, 0, 150), true)
    RadarUI.panelFrame(L.px, L.py, PANEL_W, PANEL_H, 1, HEADER_H - 4)

    drawRadarPanelIcon("map", L.px + PAD, L.py + 16, 26, 26, RadarUI.COL_TEXT)
    RadarUI.drawText("Mapa de la ciudad", L.px + PAD + 34, L.py + 12, 400, RadarUI.LINE_TITLE, RadarUI.COL_TEXT, RadarUI.font("title"), "left", "top")
    RadarUI.drawText("Ajusta el minimapa, los blips y la posición en pantalla.", L.px + PAD + 34, L.py + 42, PANEL_W - 80, RadarUI.LINE_BODY,
        RadarUI.COL_TEXT_MUTED, RadarUI.font("body"), "left", "top", true)

    local closeX, closeY = L.px + PANEL_W - PAD - 30, L.py + 12
    local closeHover = RadarUI.cursorInZone(closeX, closeY, 30, 30)
    RadarUI.drawRounded(closeX, closeY, 30, 30, 8, closeHover and RadarUI.COL_CARD_HOV or RadarUI.COL_CARD)
    drawRadarPanelIcon("close", closeX + 6, closeY + 6, 18, 18, closeHover and RadarUI.COL_TEXT or RadarUI.COL_TEXT_DIM)
    if closeHover then hover = "close" end

    hover = drawMainView(L, hover) or hover

    RadarUI.drawRect(L.px + PAD, L.footY - 6, PANEL_W - PAD * 2, 1, RadarUI.withAlpha(RadarUI.COL_BORDER, 0.45))

    local resetX = L.px + PAD
    local closeBtnX = L.px + PANEL_W - PAD - L.btnW
    local hReset = RadarUI.button(resetX, L.footY, L.btnW, L.btnH, "Restablecer", false, RadarUI.cursorInZone(resetX, L.footY, L.btnW, L.btnH), 1, "reset")
    local hCloseBtn = RadarUI.button(closeBtnX, L.footY, L.btnW, L.btnH, "Cerrar", true, RadarUI.cursorInZone(closeBtnX, L.footY, L.btnW, L.btnH), 1, "closeBtn")
    if hReset then hover = hReset end
    if hCloseBtn then hover = hCloseBtn end

    CRPRadarPanel.hover = hover

    if CRPRadarPanel.draggingSlider then
        local track = CRPRadarPanel.sliderTracks[CRPRadarPanel.draggingSlider]
        if track then
            local val = RadarUI.getSliderValue(track.x, track.w, track.min, track.max)
            if val then
                if CRPRadarPanel.draggingSlider == "size" then
                    Config.radar.size = val
                elseif CRPRadarPanel.draggingSlider == "blipMini" then
                    Config.blips.minimapSize = math.floor(val + 0.5)
                elseif CRPRadarPanel.draggingSlider == "blipBig" then
                    Config.blips.bigmapSize = math.floor(val + 0.5)
                end
            end
        end
    end
end

local function onSliderReleased()
    if CRPRadarPanel.draggingSlider then
        CRPRadarSettings.onChanged()
    end
end

local function handleSettingClick(h)
    if h == "vehicle" then
        Config.radar.requireVehicle = not Config.radar.requireVehicle
        return
    end
    if h == "mode1" then Config.radar.perspective.enabled = false
    elseif h == "mode2" then Config.radar.perspective.enabled = true
    elseif h == "mapQ1" then Config.radar.mapQuality = 1
    elseif h == "mapQ2" then Config.radar.mapQuality = 2
    elseif h == "mapQ3" then Config.radar.mapQuality = 3
    elseif h == "miniQ1" then Config.radar.minimapQuality = 1
    elseif h == "miniQ2" then Config.radar.minimapQuality = 2
    elseif h == "miniQ3" then Config.radar.minimapQuality = 3
    elseif h == "detail1" then Config.radar.detailLevel = 1
    elseif h == "detail2" then Config.radar.detailLevel = 2
    elseif h == "theme1" then setThemeKey("default")
    elseif h == "theme2" then setThemeKey("gtav")
    elseif h == "theme3" then setThemeKey("dark")
    elseif h == "fmt1" then Config.radar.format = "circle"
    elseif h == "fmt2" then Config.radar.format = "square"
    elseif h == "fmt3" then Config.radar.format = "octagon"
    elseif h:sub(1, 3) == "pos" then
        Config.radar.position = tonumber(h:sub(4)) or 7
    end
    CRPRadarPanel.applyAll()
    CRPRadarSettings.onChanged()
end

local function resetDefaults()
    CRPUserSettings.applyToConfig(CRPUserSettings.getDefaults())
    CRPRadarPanel.applyAll()
    CRPRadarSettings.saveNow()
end

local function onClick(btn, state)
    if not CRPRadarPanel.open or btn ~= "left" then
        return
    end

    if state == "down" then
        if CRPRadarPanel.hover == "size"
            or CRPRadarPanel.hover == "blipMini"
            or CRPRadarPanel.hover == "blipBig" then
            CRPRadarPanel.draggingSlider = CRPRadarPanel.hover
        end
        return
    end

    CRPRadarPanel.draggingSlider = nil
    onSliderReleased()
    local h = CRPRadarPanel.hover
    if not h then
        return
    end

    if h == "close" or h == "closeBtn" then
        CRPRadarPanel.close()
        return
    end
    if h == "reset" then
        resetDefaults()
        return
    end

    handleSettingClick(h)
end

local function onKey(key, press)
    if not CRPRadarPanel.open or not press then
        return
    end
    if key == "escape" then
        CRPRadarPanel.close()
    end
end

local function attachHandlers()
    if not handlers.render then
        addEventHandler("onClientRender", root, onRender)
        handlers.render = true
    end
    if not handlers.click then
        addEventHandler("onClientClick", root, onClick)
        handlers.click = true
    end
    if not handlers.key then
        addEventHandler("onClientKey", root, onKey)
        handlers.key = true
    end
end

local function detachHandlers()
    if handlers.render then
        removeEventHandler("onClientRender", root, onRender)
        handlers.render = false
    end
    if handlers.click then
        removeEventHandler("onClientClick", root, onClick)
        handlers.click = false
    end
    if handlers.key then
        removeEventHandler("onClientKey", root, onKey)
        handlers.key = false
    end
end

function CRPRadarPanel.openPanel()
    if CRPRadarPanel.open then
        return
    end
    CRPRadarPanel.open = true
    RadarUI.loadFonts()
    loadRadarPanelIcons()
    showCursor(true)
    attachHandlers()
end

function CRPRadarPanel.close()
    if not CRPRadarPanel.open then
        return
    end
    CRPRadarPanel.open = false
    CRPRadarPanel.draggingSlider = nil
    showCursor(false)
    detachHandlers()
end

function CRPRadarPanel.toggle()
    if CRPRadarPanel.open then
        CRPRadarPanel.close()
    else
        CRPRadarPanel.openPanel()
    end
end

function CRPRadarPanel.destroy()
    CRPRadarPanel.close()
    destroyRadarPanelIcons()
    destroyRadarRoundedCache()
    RadarUI.destroyFonts()
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    loadRadarPanelIcons()
end)
