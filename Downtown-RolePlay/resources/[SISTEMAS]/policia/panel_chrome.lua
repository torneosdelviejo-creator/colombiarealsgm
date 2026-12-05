--[[
    panel_chrome.lua — marco tablet + home MDT policial
]]

VISTA_HOME = "home"
VISTA_APP = "app"
vistaTablet = VISTA_HOME

local STATUS_H = 30
local BEZEL = 16
local SAFE = 36

local appHits = {}
local homeBackHit, closeHit, homeIndicatorHit, themeHit = nil, nil, nil, nil

local APPS = {
    { id = "depositoHist", key = "perfil",    label = "Histórico" },
    { id = "multas",       key = "multas",    label = "Multas" },
    { id = "deposito",     key = "plantilla",  label = "Depósito" },
}

local APP_TITLES = {
    deposito = "Depósito",
    depositoHist = "Histórico",
    multas = "Multas",
}

tabActiva = "deposito"
tabAnimStart = 0
tabAnimDir = 1
busquedaEnfocada = false
cuadroEditBusqueda = nil
datosPanel = nil

function formatHours()
    return ""
end

function setTabActiva(nueva)
    if nueva == tabActiva then
        tabAnimStart = getTickCount()
        tabAnimDir = 1
        return
    end
    tabAnimDir = 1
    tabAnimStart = getTickCount()
    tabActiva = nueva
end

local function tcol(key, a)
    if type(Theme_tocolor) == "function" then
        return Theme_tocolor(key, a)
    end
    return tocolor(255, 255, 255, math.floor(255 * (a or 1)))
end

local function isDark()
    return type(Theme_isDark) == "function" and Theme_isDark()
end

function TabletChrome_cargar()
    if type(Theme_init) == "function" then Theme_init() end
    if type(Components_cargar) == "function" then
        Components_cargar()
    end
end

function TabletChrome_reset()
    vistaTablet = VISTA_HOME
    appHits = {}
    homeBackHit, closeHit, homeIndicatorHit, themeHit = nil, nil, nil, nil
end

function TabletChrome_irHome()
    vistaTablet = VISTA_HOME
    busquedaEnfocada = false
    if isElement(cuadroEditBusqueda) then
        guiSetVisible(cuadroEditBusqueda, false)
        guiSetInputEnabled(false)
    end
    if type(PanelMDT_onHome) == "function" then
        PanelMDT_onHome()
    end
end

function TabletChrome_abrirApp(tabId)
    vistaTablet = VISTA_APP
    setTabActiva(tabId)
    if type(PanelMDT_onOpenApp) == "function" then
        PanelMDT_onOpenApp(tabId)
    end
end

local function pad(n)
    return string.format("%02d", n)
end

local function clockText()
    local t = getRealTime()
    return pad(t.hour) .. ":" .. pad(t.minute)
end

function TabletChrome_dibujarMarco(centroX, centroY, esc, a)
    local bezel = BEZEL * escaladoX * esc
    local outerW = panelAncho * esc + bezel * 2
    local outerH = panelAlto * esc + bezel * 2
    local ox = centroX - outerW / 2
    local oy = centroY - outerH / 2

    local sx = centroX - (panelAncho * esc) / 2
    local sy = centroY - (panelAlto * esc) / 2
    local sw = panelAncho * esc
    local sh = panelAlto * esc

    local frameKey = (vistaTablet == VISTA_HOME) and "chrome/frame_home" or "chrome/frame_app"
    if not Components_draw(frameKey, ox, oy, outerW, outerH, a) then
        dxDrawRectangle(ox, oy, outerW, outerH, tocolor(28, 30, 34, 255 * a), false)
        local sc = (type(Theme_c) == "function") and Theme_c("screen") or { 242, 244, 247 }
        if vistaTablet == VISTA_APP then
            dxDrawRectangle(sx, sy, sw, sh, tocolor(sc[1], sc[2], sc[3], 255 * a), false)
        else
            if not Components_draw("chrome/wallpaper", sx, sy, sw, sh, a) then
                dxDrawRectangle(sx, sy, sw, sh, tocolor(26, 32, 42, 255 * a), false)
            end
        end
    end

    return sx, sy, sw, sh
end

function TabletChrome_dibujarStatusBar(sx, sy, sw, sh, a, onHome)
    local h = STATUS_H * escaladoY
    local inset = SAFE * escaladoX * 0.55
    local ink = onHome and tcol("statusInkHome", a) or tcol("statusInk", a)

    dxDrawText(clockText(), sx + inset, sy, sx + inset + 70 * escaladoX, sy + h,
        ink, 1, fuentes.pestana or "default-bold", "left", "center")

    if onHome then
        dxDrawText("Tránsito y Transporte de Colombia", sx, sy, sx + sw, sy + h, tcol("homeLabel", a * 0.85), 1, fuentes.pequena or "default", "center", "center")
    end

    local iconS = 14 * escaladoY
    local right = sx + sw - inset
    local cw, ch = 20 * escaladoX, 20 * escaladoY
    local cx = right - cw
    local cy = sy + (h - ch) / 2
    closeHit = { x = cx - 4, y = cy - 2, w = cw + 8, h = ch + 4 }

    local themeIcon = isDark() and "icons/ic_sun" or "icons/ic_moon"
    local tx = right - cw - 28 * escaladoX
    themeHit = { x = tx - 4, y = cy - 2, w = iconS + 10, h = ch + 4 }
    Components_draw(themeIcon, tx, sy + (h - iconS) / 2, iconS, iconS, a)

    local px, py = getCursorPosition()
    if px then px, py = px * anchoPantalla, py * altoPantalla end
    local hover = px and comprobarPosicionPuntero(closeHit.x, closeHit.y, closeHit.w, closeHit.h, px, py)
    dxDrawText("✕", cx, cy, cx + cw, cy + ch,
        hover and tocolor(180, 50, 50, 255 * a) or tcol("muted", a),
        1, fuentes.pequena or "default", "center", "center")

    local ir = isDark() and 200 or (onHome and 255 or 50)
    Components_draw("icons/ic_battery", right - cw - 52 * escaladoX, sy + (h - iconS) / 2, iconS, iconS, a, ir, ir, ir)
    Components_draw("icons/ic_wifi", right - cw - 74 * escaladoX, sy + (h - iconS) / 2, iconS, iconS, a, ir, ir, ir)

    return h
end

local function drawAppIcon(x, y, size, app, a)
    local px, py = getCursorPosition()
    if px then px, py = px * anchoPantalla, py * altoPantalla end
    local hitH = size + 26 * escaladoY
    local hover = px and comprobarPosicionPuntero(x, y, size, hitH, px, py)
    local s = hover and (size * 1.06) or size
    local ox = x - (s - size) / 2
    local oy = y - (s - size) / 2

    if not Components_appIcon(app.key, ox, oy, s, a) then
        if type(UI_roundRect) == "function" then
            UI_roundRect(ox, oy, s, s, 60, 70, 90, 230 * a, 16)
        else
            dxDrawRectangle(ox, oy, s, s, tocolor(60, 70, 90, 230 * a), false)
        end
        dxDrawText(string.sub(app.label, 1, 1), ox, oy, ox + s, oy + s,
            tocolor(255, 255, 255, 255 * a), 1, fuentes.grande or "default-bold", "center", "center")
    end
    dxDrawText(app.label, x - 10 * escaladoX, y + size + 4 * escaladoY, x + size + 10 * escaladoX, y + size + 24 * escaladoY,
        tcol("homeLabel", a), 1, fuentes.pequena or "default", "center", "top")
    table.insert(appHits, { x = x, y = y, w = size, h = hitH, id = app.id })
end

function TabletChrome_dibujarHome(sx, sy, sw, sh, a)
    appHits = {}
    local statusH = TabletChrome_dibujarStatusBar(sx, sy, sw, sh, a, true)

    local pad = SAFE * escaladoX
    local contentTop = sy + statusH + 16 * escaladoY
    local contentBottom = sy + sh - 24 * escaladoY

    local gapW = 16 * escaladoX
    local ww = (sw - pad * 2 - gapW) / 2
    local wh = math.min(110 * escaladoY, (contentBottom - contentTop) * 0.28)
    local wx = sx + pad
    local wy = contentTop

    Components_draw("widgets/widget_duty", wx, wy, ww, wh, a)
    Components_draw("widgets/widget_prestige", wx + ww + gapW, wy, ww, wh, a)

    local tPadX = 22 * escaladoX
    local tPadY = 16 * escaladoY
    local officer = getPlayerName(localPlayer):gsub("_", " ")
    dxDrawText("Agente", wx + tPadX, wy + tPadY, wx + ww - tPadX, wy + tPadY + 16 * escaladoY,
        tcol("widgetLabel", a), 1, fuentes.pequena or "default", "left", "center")
    dxDrawText(officer, wx + tPadX, wy + tPadY + 18 * escaladoY, wx + ww - tPadX, wy + tPadY + 48 * escaladoY,
        tcol("title", a), 1, fuentes.grande or "default-bold", "left", "center", true)
    dxDrawText("Tránsito y Transporte de Colombia", wx + tPadX, wy + wh - tPadY - 18 * escaladoY, wx + ww - tPadX, wy + wh - tPadY,
        tcol("widgetSub", a), 1, fuentes.pequena or "default", "left", "center", true)

    local wx2 = wx + ww + gapW
    local logo = texturas and (texturas.logoTransito or texturas.logoPolicia)
    local ls = 0
    if isElement(logo) then
        ls = math.min(72 * escaladoY, wh - 18 * escaladoY)
        dxDrawImage(wx2 + ww - ls - 16 * escaladoX, wy + (wh - ls) / 2, ls, ls, logo, 0, 0, 0, tocolor(255, 255, 255, 250 * a), false)
    end
    local textRight = wx2 + ww - (ls > 0 and (ls + 24 * escaladoX) or tPadX)
    dxDrawText("Sistema", wx2 + tPadX, wy + tPadY, textRight, wy + tPadY + 16 * escaladoY,
        tcol("widgetLabel", a), 1, fuentes.pequena or "default", "left", "center")
    dxDrawText("MDT Institucional", wx2 + tPadX, wy + tPadY + 18 * escaladoY, textRight, wy + tPadY + 48 * escaladoY,
        tcol("title", a), 1, fuentes.titulo or "default-bold", "left", "center")
    dxDrawText("Colombia Reals", wx2 + tPadX, wy + wh - tPadY - 18 * escaladoY, textRight, wy + wh - tPadY,
        tcol("widgetSub", a), 1, fuentes.cuerpo or "default", "left", "center")

    local iconSize = 72 * escaladoY
    local gapX = 48 * escaladoX
    local n = #APPS
    local gridW = n * iconSize + (n - 1) * gapX
    local startX = sx + (sw - gridW) / 2
    local gridY = wy + wh + math.max(28 * escaladoY, (contentBottom - (wy + wh) - iconSize - 26 * escaladoY) * 0.4)

    for i, app in ipairs(APPS) do
        local ix = startX + (i - 1) * (iconSize + gapX)
        drawAppIcon(ix, gridY, iconSize, app, a)
    end
end

function TabletChrome_dibujarAppChrome(sx, sy, sw, sh, a, punteroX, punteroY)
    homeBackHit, homeIndicatorHit = nil, nil
    local statusH = TabletChrome_dibujarStatusBar(sx, sy, sw, sh, a, false)
    local inset = SAFE * escaladoX * 0.55

    local chromeH = 38 * escaladoY
    local cy = sy + statusH
    local sep = (type(Theme_c) == "function") and Theme_c("sep") or { 0, 0, 0 }
    local sepA = isDark() and 28 or 18
    dxDrawRectangle(sx + inset, cy + chromeH - 1, sw - inset * 2, 1, tocolor(sep[1], sep[2], sep[3], sepA * a), false)

    local bw, bh = 110 * escaladoX, 26 * escaladoY
    local bx, by = sx + inset, cy + (chromeH - bh) / 2
    homeBackHit = { x = bx, y = by, w = bw, h = bh }
    local hover = punteroX and comprobarPosicionPuntero(bx, by, bw, bh, punteroX, punteroY)
    local iconS = 16 * escaladoY
    Components_draw("icons/ic_back", bx, by + (bh - iconS) / 2, iconS, iconS, a)
    local link = hover and tcol("linkHover", a) or tcol("link", a)
    dxDrawText("Inicio", bx + iconS + 4 * escaladoX, by, bx + bw, by + bh,
        link, 1, fuentes.pestana or "default-bold", "left", "center")

    local title = APP_TITLES[tabActiva] or "MDT"
    dxDrawText(title, sx, cy, sx + sw, cy + chromeH, tcol("title", a), 1, fuentes.grande or "default-bold", "center", "center")

    local iw = 108 * escaladoX
    local ih = 5 * escaladoY
    local ix = sx + (sw - iw) / 2
    local iy = sy + sh - 16 * escaladoY
    homeIndicatorHit = { x = ix - 20 * escaladoX, y = iy - 8 * escaladoY, w = iw + 40 * escaladoX, h = ih + 16 * escaladoY }
    local indA = isDark() and 0.55 or 1
    if not Components_draw("chrome/home_indicator", ix, iy, iw, ih, a * indA) then
        dxDrawRectangle(ix, iy, iw, ih, tocolor(200, 200, 210, 90 * a), false)
    end

    return statusH + chromeH
end

function TabletChrome_onClick(px, py)
    if themeHit and comprobarPosicionPuntero(themeHit.x, themeHit.y, themeHit.w, themeHit.h, px, py) then
        if type(Theme_toggle) == "function" then
            Theme_toggle()
        end
        return true
    end

    if closeHit and comprobarPosicionPuntero(closeHit.x, closeHit.y, closeHit.w, closeHit.h, px, py) then
        cerrarPanel()
        return true
    end

    if vistaTablet == VISTA_HOME then
        for _, h in ipairs(appHits) do
            if comprobarPosicionPuntero(h.x, h.y, h.w, h.h, px, py) then
                TabletChrome_abrirApp(h.id)
                return true
            end
        end
        return true
    end

    if homeBackHit and comprobarPosicionPuntero(homeBackHit.x, homeBackHit.y, homeBackHit.w, homeBackHit.h, px, py) then
        TabletChrome_irHome()
        return true
    end
    if homeIndicatorHit and comprobarPosicionPuntero(homeIndicatorHit.x, homeIndicatorHit.y, homeIndicatorHit.w, homeIndicatorHit.h, px, py) then
        TabletChrome_irHome()
        return true
    end
    return false
end

function TabletChrome_contentOffsetY()
    return (STATUS_H + 38) * escaladoY
end

function TabletChrome_contentInset()
    return SAFE * escaladoX
end
