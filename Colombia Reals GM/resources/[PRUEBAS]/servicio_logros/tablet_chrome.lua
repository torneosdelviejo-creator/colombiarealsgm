--[[
    tablet_chrome.lua — marco iPad + home + tema claro/oscuro
]]

VISTA_HOME = "home"
VISTA_APP = "app"

vistaTablet = VISTA_HOME

local STATUS_H = 30
local BEZEL = 16
local SAFE = 36

local appHits = {}
local homeBackHit = nil
local closeHit = nil
local homeIndicatorHit = nil
local themeHit = nil

local APPS = nil

local function getApps()
    if APPS then return APPS end
    APPS = {
        { id = TAB_INICIO,    key = "logros",    label = "Logros" },
        { id = TAB_SERVICIOS, key = "servicios", label = "Servicios" },
        { id = TAB_PLANTILLA, key = "plantilla", label = "Plantilla" },
        { id = TAB_PERFIL,    key = "perfil",    label = "Perfil" },
    }
    return APPS
end

local APP_TITLES = {
    [1] = "Logros",
    [2] = "Servicios",
    [3] = "Plantilla",
    [4] = "Perfil",
}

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
end

function TabletChrome_abrirApp(tabId)
    vistaTablet = VISTA_APP
    if tabId ~= tabActiva then
        setTabActiva(tabId)
    else
        tabActiva = tabId
        tabAnimStart = getTickCount()
        tabAnimDir = 1
    end
    busquedaEnfocada = (tabId == TAB_PLANTILLA)
    if tabId ~= TAB_PLANTILLA and isElement(cuadroEditBusqueda) then
        guiSetVisible(cuadroEditBusqueda, false)
        guiSetInputEnabled(false)
    end
    if tabId == TAB_SERVICIOS and type(Servicios_reset) == "function" then
        Servicios_reset()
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
        local fac = datosPanel and (datosPanel.factionName or "") or ""
        if fac ~= "" then
            dxDrawText(fac, sx, sy, sx + sw, sy + h, tcol("homeLabel", a * 0.85), 1, fuentes.pequena or "default", "center", "center")
        end
    end

    local iconS = 14 * escaladoY
    local right = sx + sw - inset
    local cw, ch = 20 * escaladoX, 20 * escaladoY
    local cx = right - cw
    local cy = sy + (h - ch) / 2
    closeHit = { x = cx - 4, y = cy - 2, w = cw + 8, h = ch + 4 }

    -- Toggle tema (luna / sol) a la izquierda del close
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

local function drawAppIcon(x, y, size, appKey, label, a, hitsTable, tabId)
    local px, py = getCursorPosition()
    if px then px, py = px * anchoPantalla, py * altoPantalla end
    local hitH = size + (label and 26 * escaladoY or 0)
    local hover = px and comprobarPosicionPuntero(x, y, size, hitH, px, py)
    local s = hover and (size * 1.05) or size
    local ox = x - (s - size) / 2
    local oy = y - (s - size) / 2

    if not Components_appIcon(appKey, ox, oy, s, a) then
        if type(UI_roundRect) == "function" then
            UI_roundRect(ox, oy, s, s, 60, 70, 90, 230 * a, 16)
        else
            dxDrawRectangle(ox, oy, s, s, tocolor(60, 70, 90, 230 * a), false)
        end
    end
    if label then
        dxDrawText(label, x - 12 * escaladoX, y + size + 6 * escaladoY, x + size + 12 * escaladoX, y + size + 24 * escaladoY,
            tcol("homeLabel", a), 1, fuentes.pequena or "default", "center", "top")
    end
    table.insert(hitsTable, { x = x, y = y, w = size, h = hitH, id = tabId })
end

function TabletChrome_dibujarHome(sx, sy, sw, sh, a)
    appHits = {}
    local statusH = TabletChrome_dibujarStatusBar(sx, sy, sw, sh, a, true)

    local pad = SAFE * escaladoX
    local contentTop = sy + statusH + 20 * escaladoY
    local contentBottom = sy + sh - 28 * escaladoY
    local contentH = contentBottom - contentTop

    local gapW = 16 * escaladoX
    local ww = (sw - pad * 2 - gapW) / 2
    local wh = math.min(128 * escaladoY, contentH * 0.36)
    local wx = sx + pad
    local wy = contentTop

    Components_draw("widgets/widget_duty", wx, wy, ww, wh, a)
    Components_draw("widgets/widget_prestige", wx + ww + gapW, wy, ww, wh, a)

    local onDuty = datosPanel and datosPanel.onDuty
    local dutyTxt = "Fuera de servicio"
    local dutyCol = tocolor(239, 68, 68, 255 * a)
    if datosPanel then
        if datosPanel.afk then
            dutyTxt, dutyCol = "Pausado (AFK)", tocolor(234, 179, 8, 255 * a)
        elseif onDuty then
            dutyTxt, dutyCol = "En servicio", tocolor(34, 197, 94, 255 * a)
        end
    end

    local tPadX = 22 * escaladoX
    local tPadY = 18 * escaladoY
    dxDrawText("Estado", wx + tPadX, wy + tPadY, wx + ww - tPadX, wy + tPadY + 18 * escaladoY,
        tcol("widgetLabel", a), 1, fuentes.pequena or "default", "left", "center")
    dxDrawText(dutyTxt, wx + tPadX, wy + tPadY + 22 * escaladoY, wx + ww - tPadX, wy + tPadY + 52 * escaladoY,
        dutyCol, 1, fuentes.grande or "default-bold", "left", "center")
    local hours = datosPanel and formatHours(datosPanel.totalSeconds) or "0h 00m"
    local streak = datosPanel and tostring(datosPanel.streak or 0) or "0"
    dxDrawText(hours .. "  ·  Racha " .. streak .. "d", wx + tPadX, wy + wh - tPadY - 20 * escaladoY, wx + ww - tPadX, wy + wh - tPadY,
        tcol("widgetSub", a), 1, fuentes.cuerpo or "default", "left", "center")

    local wx2 = wx + ww + gapW
    local prest = datosPanel and datosPanel.prestige or { name = "Aspirante", color = {100, 100, 100} }
    local pc = prest.color or {100, 100, 100}
    local logo = datosPanel and ((datosPanel.factionID == FACTION_POLICE) and texturas.logoPolicia or texturas.logoEjercito)
    local ls = 0
    if isElement(logo) then
        ls = math.min(52 * escaladoY, wh - 36 * escaladoY)
        dxDrawImage(wx2 + ww - ls - 18 * escaladoX, wy + (wh - ls) / 2, ls, ls, logo, 0, 0, 0, tocolor(255, 255, 255, 250 * a), false)
    end
    local textRight = wx2 + ww - (ls > 0 and (ls + 28 * escaladoX) or tPadX)
    dxDrawText("Prestigio", wx2 + tPadX, wy + tPadY, textRight, wy + tPadY + 18 * escaladoY,
        tcol("widgetLabel", a), 1, fuentes.pequena or "default", "left", "center")
    dxDrawText(prest.name or "—", wx2 + tPadX, wy + tPadY + 22 * escaladoY, textRight, wy + tPadY + 52 * escaladoY,
        tocolor(pc[1], pc[2], pc[3], 255 * a), 1, fuentes.titulo or "default-bold", "left", "center")
    local facName = datosPanel and (datosPanel.factionName or "") or ""
    dxDrawText(facName, wx2 + tPadX, wy + wh - tPadY - 20 * escaladoY, textRight, wy + wh - tPadY,
        tcol("widgetSub", a), 1, fuentes.cuerpo or "default", "left", "center")

    local apps = getApps()
    local iconSize = 78 * escaladoY
    local gap = 42 * escaladoX
    local labelH = 22 * escaladoY
    local totalW = #apps * iconSize + (#apps - 1) * gap
    local startX = sx + (sw - totalW) / 2
    local appsBlockH = iconSize + labelH
    local spaceBelow = contentBottom - (wy + wh)
    local gridY = wy + wh + math.max(28 * escaladoY, (spaceBelow - appsBlockH) * 0.45)

    for i, app in ipairs(apps) do
        local ix = startX + (i - 1) * (iconSize + gap)
        drawAppIcon(ix, gridY, iconSize, app.key, app.label, a, appHits, app.id)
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

    local title = APP_TITLES[tabActiva] or "App"
    dxDrawText(title, sx, cy, sx + sw, cy + chromeH, tcol("title", a), 1, fuentes.grande or "default-bold", "center", "center")

    local iw = 108 * escaladoX
    local ih = 5 * escaladoY
    local ix = sx + (sw - iw) / 2
    local iy = sy + sh - 16 * escaladoY
    homeIndicatorHit = { x = ix - 20 * escaladoX, y = iy - 8 * escaladoY, w = iw + 40 * escaladoX, h = ih + 16 * escaladoY }
    local indA = isDark() and 0.55 or 1
    if not Components_draw("chrome/home_indicator", ix, iy, iw, ih, a * indA) then
        dxDrawRectangle(ix, iy, iw, ih, tocolor(200, 200, 210, (isDark() and 90 or 90) * a), false)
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
