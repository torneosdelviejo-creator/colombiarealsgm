anchoPantalla, altoPantalla = guiGetScreenSize()
escaladoX, escaladoY = anchoPantalla / 1920, altoPantalla / 1080

local estaVisible = false
local enAnimacion = false
local inicioAnimacion = 0
local duracionAnimacion = 450
local alphaPanel = 0
local escalaAnimacion = 0.7

local scrollInicio, scrollPlantilla = 0, 0
local maxScrollInicio, maxScrollPlantilla = 0, 0

TAB_INICIO = 1
TAB_SERVICIOS = 2
TAB_PLANTILLA = 3
TAB_PERFIL = 4
tabActiva = TAB_INICIO
tabAnimStart = 0
tabAnimDir = 1
local TAB_ANIM_MS = 200

datosPanel = nil
local textoBusqueda = ""
busquedaEnfocada = false
cuadroEditBusqueda = nil

texturas = {}
fuentes = {}
panelAncho, panelAlto = 987 * escaladoX, 590 * escaladoY
local reclamarBotones = {}

local renderTargetInicio = nil
local renderTargetPlantilla = nil

-- Tablet handheld (Phone pattern; model 3301 avoids Phone's 3300)
local TABLET_MODEL_ID = 3301
local tabletObject = nil
local tabletModelLoaded = false
local tabletDestroyTimer = nil

-- Acento rojo del panel (antes azul)
local COLOR_TAB = { 200, 55, 55 }
local COLOR_TAB_LINE = { 255, 80, 80 }

local function easeOutQuad(t)
    return 1 - (1 - t) * (1 - t)
end

local function getTabAnimOffset()
    if not tabAnimStart or tabAnimStart <= 0 then return 0, 1 end
    local t = (getTickCount() - tabAnimStart) / TAB_ANIM_MS
    if t >= 1 then
        tabAnimStart = 0
        return 0, 1
    end
    local p = easeOutQuad(math.max(0, math.min(1, t)))
    local offset = (1 - p) * 28 * escaladoX * (tabAnimDir or 1)
    return offset, 0.55 + 0.45 * p
end

function setTabActiva(nueva)
    if nueva == tabActiva then return end
    tabAnimDir = (nueva > tabActiva) and 1 or -1
    tabAnimStart = getTickCount()
    tabActiva = nueva
end

local function cleanupTabletObject()
    if isTimer(tabletDestroyTimer) then
        killTimer(tabletDestroyTimer)
        tabletDestroyTimer = nil
    end
    if isElement(tabletObject) then
        local boneRes = getResourceFromName("bone_attach")
        if boneRes and getResourceState(boneRes) == "running" then
            pcall(function()
                exports.bone_attach:detachElementFromBone(tabletObject)
            end)
        end
        destroyElement(tabletObject)
        tabletObject = nil
    end
end

local function cargarModeloTablet()
    if tabletModelLoaded then return true end
    local txd = engineLoadTXD("models/tablet.txd")
    if not txd then return false end
    engineImportTXD(txd, TABLET_MODEL_ID)
    local dff = engineLoadDFF("models/tablet.dff", TABLET_MODEL_ID)
    if not dff then return false end
    engineReplaceModel(dff, TABLET_MODEL_ID)
    tabletModelLoaded = true
    return true
end

local function attachTabletObject()
    cleanupTabletObject()
    triggerServerEvent("servicio:tabletAnim", localPlayer, true)

    local boneRes = getResourceFromName("bone_attach")
    if not boneRes or getResourceState(boneRes) ~= "running" then
        return
    end
    if not cargarModeloTablet() then return end

    local x, y, z = getElementPosition(localPlayer)
    tabletObject = createObject(TABLET_MODEL_ID, x, y, z)
    if not isElement(tabletObject) then return end
    setElementCollisionsEnabled(tabletObject, false)
    setElementDimension(tabletObject, getElementDimension(localPlayer))
    setElementInterior(tabletObject, getElementInterior(localPlayer))
    pcall(function()
        exports.bone_attach:attachElementToBone(tabletObject, localPlayer, 12, 0.04, 0.03, 0.01, -20, -95, 5)
    end)
end

local function detachTabletObject()
    triggerServerEvent("servicio:tabletAnim", localPlayer, false)
    local boneRes = getResourceFromName("bone_attach")
    if boneRes and getResourceState(boneRes) == "running" and isElement(tabletObject) then
        pcall(function()
            exports.bone_attach:detachElementFromBone(tabletObject)
        end)
    end
    if isTimer(tabletDestroyTimer) then killTimer(tabletDestroyTimer) end
    tabletDestroyTimer = setTimer(function()
        if isElement(tabletObject) then
            destroyElement(tabletObject)
            tabletObject = nil
        end
        tabletDestroyTimer = nil
    end, 800, 1)
end

function recrearRenderTargets()
    if isElement(renderTargetInicio) then destroyElement(renderTargetInicio) end
    if isElement(renderTargetPlantilla) then destroyElement(renderTargetPlantilla) end

    -- RT grande para lista de logros (casi todo el panel)
    local wInicio = math.max(1, math.floor(720 * escaladoX))
    local hInicio = math.max(1, math.floor(500 * escaladoY))
    renderTargetInicio = dxCreateRenderTarget(wInicio, hInicio, true)

    local wPlantilla = math.max(1, math.floor(932 * escaladoX))
    local hPlantilla = math.max(1, math.floor(388 * escaladoY))
    renderTargetPlantilla = dxCreateRenderTarget(wPlantilla, hPlantilla, true)
end

function cargarRecursos()
    texturas.fondoBase = dxCreateTexture("img/rectangle.png", "dxt5")
    texturas.itemInicio = dxCreateTexture("img/rect_list.png", "dxt5")
    texturas.inputBusqueda = dxCreateTexture("img/input.png", "dxt5")
    texturas.itemPlantilla = dxCreateTexture("img/list_players.png", "dxt5")
    texturas.tarjetaHeaderPerfil = dxCreateTexture("img/rectangle2.png", "dxt5")
    texturas.tarjetaEstadistica = dxCreateTexture("img/rectangle3.png", "dxt5")
    texturas.iconoBusqueda = dxCreateTexture("img/icon_search.png", "dxt5")
    texturas.logoPolicia = dxCreateTexture("img/logo_policia.png", "dxt5")
    texturas.logoEjercito = dxCreateTexture("img/logo_ejercito.png", "dxt5")
    texturas.uiPerfil = dxCreateTexture("img/ui/perfil.png", "dxt5")

    fuentes.titulo = dxCreateFont("fonts/bold.ttf", math.max(12, math.floor(20 * escaladoY))) or "default-bold"
    fuentes.pestana = dxCreateFont("fonts/bold.ttf", math.max(10, math.floor(13 * escaladoY))) or "default-bold"
    fuentes.cuerpo = dxCreateFont("fonts/Font1.ttf", math.max(10, math.floor(12 * escaladoY))) or "default"
    fuentes.pequena = dxCreateFont("fonts/Font2.otf", math.max(9, math.floor(10 * escaladoY))) or "default"
    fuentes.numero = dxCreateFont("fonts/bold.ttf", math.max(10, math.floor(12 * escaladoY))) or "default-bold"
    fuentes.grande = dxCreateFont("fonts/bold.ttf", math.max(14, math.floor(16 * escaladoY))) or "default-bold"

    recrearRenderTargets()
    if type(Components_cargar) == "function" then
        Components_cargar()
    end
    if type(TabletChrome_cargar) == "function" then
        TabletChrome_cargar()
    end
    if type(Servicios_cargarTexturas) == "function" then
        Servicios_cargarTexturas()
    end
end

function comprobarPosicionPuntero(x, y, w, h, px, py)
    return px and py and px >= x and px <= x + w and py >= y and py <= y + h
end

function transformarRectangulo(relX, relY, relW, relH, centroX, centroY, escala)
    local relCentroX = relX - (panelAncho / 2)
    local relCentroY = relY - (panelAlto / 2)
    local rx = centroX + relCentroX * escala
    local ry = centroY + relCentroY * escala
    local rw = relW * escala
    local rh = relH * escala
    return rx, ry, rw, rh
end

function dibujarBarraProgreso(x, y, w, h, progreso, alpha, r, g, b)
    progreso = math.max(0, math.min(1, progreso or 0))
    dxDrawRectangle(x, y, w, h, tocolor(30, 34, 42, 200 * alpha), false)
    local anchoLleno = w * progreso
    if anchoLleno > 0 then
        dxDrawRectangle(x, y, anchoLleno, h, tocolor(r, g, b, 230 * alpha), false)
        dxDrawRectangle(x + math.max(0, anchoLleno - 3 * escaladoX), y, 3 * escaladoX, h, tocolor(255, 255, 255, 90 * alpha), false)
    end
end

function obtenerMiembrosFiltrados()
    if not datosPanel or not datosPanel.members then return {} end
    local consulta = string.lower(textoBusqueda or "")
    local lista = {}
    for _, miembro in ipairs(datosPanel.members) do
        if consulta == "" or string.find(string.lower(miembro.name or ""), consulta, 1, true)
            or string.find(string.lower(tostring(miembro.plate or "")), consulta, 1, true) then
            table.insert(lista, miembro)
        end
    end
    return lista
end

function cerrarPanel()
    if not estaVisible and not enAnimacion then return end
    if estaVisible then
        estaVisible = false
    end
    enAnimacion = true
    inicioAnimacion = getTickCount()
    busquedaEnfocada = false
    if isElement(cuadroEditBusqueda) then
        guiSetVisible(cuadroEditBusqueda, false)
        guiSetInputEnabled(false)
    end
    showCursor(false)
    detachTabletObject()
end

function abrirPanel(datos)
    datosPanel = datos
    tabActiva = TAB_INICIO
    tabAnimStart = 0
    textoBusqueda = ""
    scrollInicio, scrollPlantilla = 0, 0
    estaVisible = true
    enAnimacion = true
    inicioAnimacion = getTickCount()
    alphaPanel = 0
    escalaAnimacion = 0.7
    showCursor(true)
    if type(TabletChrome_reset) == "function" then
        TabletChrome_reset()
    end
    if type(Servicios_reset) == "function" then
        Servicios_reset()
    end
    attachTabletObject()

    if not isElement(cuadroEditBusqueda) then
        cuadroEditBusqueda = guiCreateEdit(0, 0, 1, 1, "", false)
        guiSetAlpha(cuadroEditBusqueda, 0)
        guiSetVisible(cuadroEditBusqueda, false)
        addEventHandler("onClientGUIChanged", cuadroEditBusqueda, function()
            if source == cuadroEditBusqueda then
                textoBusqueda = guiGetText(cuadroEditBusqueda) or ""
            end
        end)
    else
        guiSetText(cuadroEditBusqueda, "")
        guiSetVisible(cuadroEditBusqueda, false)
    end

    removeEventHandler("onClientRender", root, renderizarServicio)
    addEventHandler("onClientRender", root, renderizarServicio)
end

function dibujarTarjetaEstadistica(x, y, w, h, etiqueta, valor, a, acento)
    acento = acento or {220, 70, 70}
    if texturas.tarjetaEstadistica then
        dxDrawImage(x, y, w, h, texturas.tarjetaEstadistica, 0, 0, 0, tocolor(255, 255, 255, 255 * a))
    else
        dxDrawRectangle(x, y, w, h, tocolor(28, 30, 38, 220 * a))
    end
    dxDrawText(etiqueta, x + 12 * escaladoX, y + 10 * escaladoY, x + w - 12 * escaladoX, y + 30 * escaladoY,
        tocolor(150, 165, 190, 255 * a), 1, fuentes.pequena, "left", "center")
    dxDrawText(valor, x + 12 * escaladoX, y + 30 * escaladoY, x + w - 12 * escaladoX, y + h - 10 * escaladoY,
        tocolor(acento[1], acento[2], acento[3], 255 * a), 1, fuentes.grande, "left", "center")
end

function renderizarServicio()
    if not estaVisible and not enAnimacion then return end

    local progreso = math.min(1, (getTickCount() - inicioAnimacion) / duracionAnimacion)

    if enAnimacion then
        if estaVisible then
            escalaAnimacion = interpolateBetween(0.7, 0, 0, 1.0, 0, 0, progreso, "OutBack")
            alphaPanel = progreso
            if progreso >= 1 then enAnimacion = false end
        else
            escalaAnimacion = interpolateBetween(1.0, 0, 0, 0.7, 0, 0, progreso, "InQuad")
            alphaPanel = 1 - progreso
            if progreso >= 1 then
                enAnimacion = false
                estaVisible = false
                removeEventHandler("onClientRender", root, renderizarServicio)
                return
            end
        end
    else
        escalaAnimacion = 1.0
        alphaPanel = 1.0
    end

    local a = alphaPanel
    local esc = escalaAnimacion
    local centroX = anchoPantalla / 2
    local centroY = altoPantalla / 2

    local punteroX, punteroY = getCursorPosition()
    if punteroX then punteroX, punteroY = punteroX * anchoPantalla, punteroY * altoPantalla end

    -- Oscurecer mundo detrÃ¡s de la tablet
    dxDrawRectangle(0, 0, anchoPantalla, altoPantalla, tocolor(0, 0, 0, 120 * a), false)

    local sx, sy, sw, sh = 0, 0, 0, 0
    if type(TabletChrome_dibujarMarco) == "function" then
        sx, sy, sw, sh = TabletChrome_dibujarMarco(centroX, centroY, esc, a)
    else
        local px, py, pw, ph = transformarRectangulo(0, 0, panelAncho, panelAlto, centroX, centroY, esc)
        if texturas.fondoBase then
            dxDrawImage(px, py, pw, ph, texturas.fondoBase, 0, 0, 0, tocolor(255, 255, 255, 200 * a))
        else
            dxDrawRectangle(px, py, pw, ph, tocolor(18, 20, 26, 200 * a))
        end
        sx, sy, sw, sh = px, py, pw, ph
    end

    reclamarBotones = {}

    -- HOME estilo iPad
    if vistaTablet == VISTA_HOME or vistaTablet == nil then
        if type(TabletChrome_dibujarHome) == "function" then
            TabletChrome_dibujarHome(sx, sy, sw, sh, a)
        end
        if isElement(cuadroEditBusqueda) then guiSetVisible(cuadroEditBusqueda, false) end
        return
    end

    -- APP abierta: chrome + contenido
    if type(TabletChrome_dibujarAppChrome) == "function" then
        TabletChrome_dibujarAppChrome(sx, sy, sw, sh, a, punteroX, punteroY)
    end

    local tabOffX, tabAnimA = getTabAnimOffset()
    local contentCentroX = centroX + tabOffX
    local contentA = a * tabAnimA

    if tabActiva == TAB_INICIO then
        dibujarInicio(contentCentroX, centroY, esc, contentA, punteroX, punteroY)
        if isElement(cuadroEditBusqueda) then guiSetVisible(cuadroEditBusqueda, false) end
    elseif tabActiva == TAB_SERVICIOS then
        if type(dibujarServicios) == "function" then
            dibujarServicios(contentCentroX, centroY, esc, contentA, punteroX, punteroY)
        end
        if isElement(cuadroEditBusqueda) then guiSetVisible(cuadroEditBusqueda, false) end
    elseif tabActiva == TAB_PLANTILLA then
        dibujarPlantilla(contentCentroX, centroY, esc, contentA, punteroX, punteroY)
    else
        dibujarPerfil(contentCentroX, centroY, esc, contentA)
        if isElement(cuadroEditBusqueda) then guiSetVisible(cuadroEditBusqueda, false) end
    end
end

function dibujarInicio(centroX, centroY, esc, a, punteroX, punteroY)
    if not datosPanel then return end

    local dark = type(Theme_isDark) == "function" and Theme_isDark()
    local ink = (type(Theme_c) == "function") and Theme_c("ink") or (dark and { 226, 232, 240 } or { 20, 28, 40 })
    local muted = (type(Theme_c) == "function") and Theme_c("muted") or { 148, 163, 184 }

    local inset = 28 * escaladoX
    local top = 78 * escaladoY
    local bottomPad = 28 * escaladoY
    local gap = 16 * escaladoX

    local sideW = 200 * escaladoX
    local sideX = inset
    local sideY = top
    local sideH = panelAlto - top - bottomPad

    local sx, sy, sw, sh = transformarRectangulo(sideX, sideY, sideW, sideH, centroX, centroY, esc)
    if type(Components_draw) == "function" and Components_draw("panels/panel_dark", sx, sy, sw, sh, a) then
        -- ok
    elseif type(UI_card) == "function" then
        UI_card(sx, sy, sw, sh, a, 16)
    else
        dxDrawRectangle(sx, sy, sw, sh, tocolor(255, 255, 255, 240 * a), false)
    end

    local logo = (datosPanel.factionID == FACTION_POLICE) and texturas.logoPolicia or texturas.logoEjercito
    local tamanoLogo = 84 * escaladoY
    if logo then
        local lx, ly, lw, lh = transformarRectangulo(sideX + (sideW - tamanoLogo) / 2, sideY + 20 * escaladoY, tamanoLogo, tamanoLogo, centroX, centroY, esc)
        dxDrawImage(lx, ly, lw, lh, logo, 0, 0, 0, tocolor(255, 255, 255, 255 * a))
    end

    local prestigio = datosPanel.prestige or { name = "Aspirante", color = {120, 120, 120} }
    local pc = prestigio.color or {120, 120, 120}
    local px, py, pw, ph = transformarRectangulo(sideX + 14 * escaladoX, sideY + 118 * escaladoY, sideW - 28 * escaladoX, 26 * escaladoY, centroX, centroY, esc)
    dxDrawText(prestigio.name, px, py, px + pw, py + ph, tocolor(pc[1], pc[2], pc[3], 255 * a), 1, fuentes.grande, "center", "center")

    local function sideStat(relY, label, value, vc)
        local lx, ly, lw, lh = transformarRectangulo(sideX + 14 * escaladoX, sideY + relY, sideW - 28 * escaladoX, 15 * escaladoY, centroX, centroY, esc)
        dxDrawText(label, lx, ly, lx + lw, ly + lh, tocolor(muted[1], muted[2], muted[3], 255 * a), 1, fuentes.pequena, "center", "center")
        lx, ly, lw, lh = transformarRectangulo(sideX + 14 * escaladoX, sideY + relY + 15 * escaladoY, sideW - 28 * escaladoX, 22 * escaladoY, centroX, centroY, esc)
        local c = vc or ink
        dxDrawText(value, lx, ly, lx + lw, ly + lh, tocolor(c[1], c[2], c[3], 255 * a), 1, fuentes.numero, "center", "center")
    end
    sideStat(160 * escaladoY, "Tiempo en duty", formatHours(datosPanel.totalSeconds), ink)
    sideStat(210 * escaladoY, "Esta semana", formatHoursShort(datosPanel.weekSeconds), ink)
    sideStat(260 * escaladoY, "Racha", tostring(datosPanel.streak or 0) .. " días", { 251, 191, 36 })

    local textoDuty, colorDuty
    if datosPanel.afk then
        textoDuty, colorDuty = "Pausado (AFK)", {234, 179, 8}
    elseif datosPanel.onDuty then
        textoDuty, colorDuty = "En servicio", {34, 197, 94}
    else
        textoDuty, colorDuty = "Fuera de servicio", {239, 68, 68}
    end
    px, py, pw, ph = transformarRectangulo(sideX + 14 * escaladoX, sideY + sideH - 44 * escaladoY, sideW - 28 * escaladoX, 28 * escaladoY, centroX, centroY, esc)
    if type(UI_button) == "function" then
        UI_button(px, py, pw, ph, textoDuty, a, false, "accent")
    else
        if type(UI_roundRect) == "function" then
            UI_roundRect(px, py, pw, ph, colorDuty[1], colorDuty[2], colorDuty[3], math.floor(220 * a), 10)
        else
            dxDrawRectangle(px, py, pw, ph, tocolor(colorDuty[1], colorDuty[2], colorDuty[3], 220 * a), false)
        end
        dxDrawText(textoDuty, px, py, px + pw, py + ph, tocolor(255, 255, 255, 255 * a), 1, fuentes.pestana, "center", "center")
    end

    local listaRelX = sideX + sideW + gap
    local listaRelY = top
    local listaRelW = panelAncho - listaRelX - inset
    local listaRelH = sideH
    local altoFila = 86 * escaladoY
    local espaciado = 12 * escaladoY
    local padCard = 16 * escaladoX
    local logros = datosPanel.achievements or {}
    maxScrollInicio = math.max(0, #logros * (altoFila + espaciado) - listaRelH)

    if not isElement(renderTargetInicio) then recrearRenderTargets() end

    local progCol = dark and { 148, 163, 184 } or { 80, 90, 110 }

    if isElement(renderTargetInicio) then
        dxSetRenderTarget(renderTargetInicio, true)
        dxSetBlendMode("blend")

        local renderYRel = -scrollInicio
        for _, logro in ipairs(logros) do
            if renderYRel + altoFila > 0 and renderYRel < listaRelH then
                local ready = logro.done and not logro.claimed
                if type(Components_draw) == "function" and Components_draw("panels/row", 0, renderYRel, listaRelW, altoFila, 1) then
                    -- ok
                elseif type(UI_card) == "function" then
                    UI_card(0, renderYRel, listaRelW, altoFila, 1, 14, ready)
                else
                    dxDrawRectangle(0, renderYRel, listaRelW, altoFila, tocolor(255, 255, 255, 250), false)
                end

                local rightCol = listaRelW - padCard
                local leftCol = padCard
                local midRight = listaRelW - 150 * escaladoX

                dxDrawText(logro.title or "", leftCol, renderYRel + 12 * escaladoY, midRight, renderYRel + 34 * escaladoY,
                    tocolor(ink[1], ink[2], ink[3], 255), 1, fuentes.pestana, "left", "center")
                dxDrawText(logro.desc or "", leftCol, renderYRel + 34 * escaladoY, midRight, renderYRel + 52 * escaladoY,
                    tocolor(muted[1], muted[2], muted[3], 255), 1, fuentes.pequena, "left", "center")

                if type(UI_progress) == "function" then
                    UI_progress(leftCol, renderYRel + 62 * escaladoY, midRight - leftCol - 8 * escaladoX, 8 * escaladoY, logro.progress, 1)
                else
                    dibujarBarraProgreso(leftCol, renderYRel + 62 * escaladoY, midRight - leftCol, 8 * escaladoY, logro.progress, 1, 59, 130, 246)
                end

                local textoValor
                if logro.type == "hours" or logro.type == "weekly" then
                    textoValor = string.format("%.1fh / %sh", logro.value or 0, tostring(logro.target or 0))
                elseif logro.type == "streak" then
                    textoValor = string.format("%d / %d días", math.floor(logro.value or 0), logro.target or 0)
                else
                    textoValor = string.format("%d / %d", math.floor(logro.value or 0), logro.target or 0)
                end
                dxDrawText(textoValor, midRight, renderYRel + 12 * escaladoY, rightCol, renderYRel + 34 * escaladoY,
                    tocolor(progCol[1], progCol[2], progCol[3], 255), 1, fuentes.numero, "right", "center")

                if ready then
                    local localBw = 112 * escaladoX
                    local localBh = 30 * escaladoY
                    local localBx = rightCol - localBw
                    local localBy = renderYRel + 42 * escaladoY
                    local panelBx = listaRelX + localBx
                    local panelBy = listaRelY + localBy
                    local rbx, rby, rbw, rbh = transformarRectangulo(panelBx, panelBy, localBw, localBh, centroX, centroY, esc)
                    local hover = comprobarPosicionPuntero(rbx, rby, rbw, rbh, punteroX, punteroY)
                    if type(Components_button) == "function" then
                        Components_button("success", localBx, localBy, localBw, localBh, "Reclamar", 1, hover)
                    elseif type(UI_roundRect) == "function" then
                        UI_roundRect(localBx, localBy, localBw, localBh, 52, 199, 89, hover and 255 or 220, 10)
                        dxDrawText("Reclamar", localBx, localBy, localBx + localBw, localBy + localBh, tocolor(255, 255, 255, 255), 1, fuentes.pequena, "center", "center")
                    else
                        dxDrawRectangle(localBx, localBy, localBw, localBh, tocolor(52, 199, 89, hover and 255 or 220), false)
                        dxDrawText("Reclamar", localBx, localBy, localBx + localBw, localBy + localBh, tocolor(255, 255, 255, 255), 1, fuentes.pequena, "center", "center")
                    end
                    table.insert(reclamarBotones, { x = rbx, y = rby, w = rbw, h = rbh, id = logro.id })
                elseif logro.claimed then
                    dxDrawText("Reclamado", midRight, renderYRel + 42 * escaladoY, rightCol, renderYRel + 68 * escaladoY,
                        tocolor(muted[1], muted[2], muted[3], 255), 1, fuentes.pequena, "right", "center")
                else
                    dxDrawText(logro.rewardLabel or "", midRight, renderYRel + 42 * escaladoY, rightCol, renderYRel + 68 * escaladoY,
                        tocolor(251, 191, 36, 255), 1, fuentes.pequena, "right", "center")
                end
            end
            renderYRel = renderYRel + altoFila + espaciado
        end

        dxSetRenderTarget()
        dxSetBlendMode("blend")

        local rx, ry, rw, rh = transformarRectangulo(listaRelX, listaRelY, listaRelW, listaRelH, centroX, centroY, esc)
        dxDrawImage(rx, ry, rw, rh, renderTargetInicio, 0, 0, 0, tocolor(255, 255, 255, 255 * a))
    end
end

function dibujarPlantilla(centroX, centroY, esc, a, punteroX, punteroY)
    if not datosPanel then return end

    local buscadorRelX = 28 * escaladoX
    local buscadorRelY = 96 * escaladoY
    local buscadorRelW = 931 * escaladoX
    local buscadorRelH = 44 * escaladoY

    local bx, by, bw, bh = transformarRectangulo(buscadorRelX, buscadorRelY, buscadorRelW, buscadorRelH, centroX, centroY, esc)
    if type(Components_draw) == "function" and Components_draw(busquedaEnfocada and "inputs/input_focus" or "inputs/search", bx, by, bw, bh, a) then
        -- ok
    elseif texturas.inputBusqueda then
        dxDrawImage(bx, by, bw, bh, texturas.inputBusqueda, 0, 0, 0, tocolor(255, 255, 255, 255 * a))
    else
        dxDrawRectangle(bx, by, bw, bh, tocolor(255, 255, 255, 245 * a), false)
    end

    local iconS = 18 * escaladoY
    local ix = bx + 14 * escaladoX
    local iy = by + (bh - iconS) / 2
    if not (type(Components_draw) == "function" and Components_draw("icons/ic_search", ix, iy, iconS, iconS, a)) then
        if texturas.iconoBusqueda then
            dxDrawImage(ix, iy, iconS, iconS, texturas.iconoBusqueda, 0, 0, 0, tocolor(148, 163, 184, 255 * a))
        end
    end

    local textoSugerencia = (textoBusqueda == "" and not busquedaEnfocada) and "Buscar por nombre o placa..." or textoBusqueda
    local colorTexto
    if type(Theme_tocolor) == "function" then
        colorTexto = Theme_tocolor((textoBusqueda == "" and not busquedaEnfocada) and "muted" or "ink", a)
    else
        colorTexto = (textoBusqueda == "" and not busquedaEnfocada) and tocolor(148, 163, 184, 230 * a) or tocolor(226, 232, 240, 255 * a)
    end
    local tx, ty, tw, th = transformarRectangulo(buscadorRelX + 44 * escaladoX, buscadorRelY, buscadorRelW - 56 * escaladoX, buscadorRelH, centroX, centroY, esc)
    dxDrawText(textoSugerencia, tx, ty, tx + tw, ty + th, colorTexto, 1, fuentes.cuerpo, "left", "center")

    if isElement(cuadroEditBusqueda) then
        guiSetVisible(cuadroEditBusqueda, true)
        guiSetSize(cuadroEditBusqueda, math.max(1, tw), math.max(1, th - 8 * escaladoY), false)
        guiSetPosition(cuadroEditBusqueda, tx, ty + 4 * escaladoY, false)
        if busquedaEnfocada then
            guiBringToFront(cuadroEditBusqueda)
            guiSetInputEnabled(true)
        end
    end

    tx, ty, tw, th = transformarRectangulo(28 * escaladoX, 148 * escaladoY, 931 * escaladoX, 20 * escaladoY, centroX, centroY, esc)
    local hintCol = (type(Theme_tocolor) == "function") and Theme_tocolor("hint", a) or tocolor(120, 130, 145, 230 * a)
    dxDrawText("Ordenados por mas horas  ·  verde = en duty", tx, ty, tx + tw, ty + th,
        hintCol, 1, fuentes.pequena, "left", "center")

    local listaRelX = 28 * escaladoX
    local listaRelY = 172 * escaladoY
    local listaRelW = 931 * escaladoX
    local listaRelH = 390 * escaladoY
    local altoFila = 52 * escaladoY
    local espaciado = 8 * escaladoY
    local miembros = obtenerMiembrosFiltrados()
    maxScrollPlantilla = math.max(0, #miembros * (altoFila + espaciado) - listaRelH)

    local medallas = {
        [1] = { "TOP 1", {180, 130, 20} },
        [2] = { "TOP 2", {100, 116, 139} },
        [3] = { "TOP 3", {180, 100, 50} },
    }

    if not isElement(renderTargetPlantilla) then recrearRenderTargets() end

    local getTex = (type(Components_getThemed) == "function") and Components_getThemed or Components_get
    local rowTex = type(getTex) == "function" and getTex("panels/row") or nil
    local rowTopTex = type(getTex) == "function" and getTex("panels/row_top") or nil
    local badgeTex = type(getTex) == "function" and getTex("widgets/badge") or nil
    local dotDuty = type(Components_get) == "function" and Components_get("widgets/dot_duty") or nil
    local dotOnline = type(Components_get) == "function" and Components_get("widgets/dot_online") or nil
    local dotOff = type(Components_get) == "function" and Components_get("widgets/dot_offline") or nil

    local nameCol = (type(Theme_c) == "function") and Theme_c("name") or { 30, 41, 59 }
    local plateCol = (type(Theme_c) == "function") and Theme_c("plate") or { 100, 116, 139 }
    local streakCol = (type(Theme_c) == "function") and Theme_c("streak") or { 180, 120, 40 }
    local hoursCol = (type(Theme_c) == "function") and Theme_c("hours") or { 30, 64, 120 }
    local rankDef = (type(Theme_c) == "function") and Theme_c("rank") or { 100, 116, 139 }

    if isElement(renderTargetPlantilla) then
        dxSetRenderTarget(renderTargetPlantilla, true)
        dxSetBlendMode("blend")

        local renderYRel = -scrollPlantilla
        for i, miembro in ipairs(miembros) do
            if renderYRel + altoFila > 0 and renderYRel < listaRelH then
                local isTop = (i <= 3)
                local bg = (isTop and isElement(rowTopTex)) and rowTopTex or rowTex
                if isElement(bg) then
                    dxDrawImage(0, renderYRel, listaRelW, altoFila, bg, 0, 0, 0, tocolor(255, 255, 255, 255), false)
                elseif type(UI_roundRect) == "function" then
                    UI_roundRect(0, renderYRel, listaRelW, altoFila, 255, 255, 255, 255, 14)
                else
                    dxDrawRectangle(0, renderYRel, listaRelW, altoFila, tocolor(255, 255, 255, 255), false)
                end

                -- Badge rango
                local badgeW, badgeH = 58 * escaladoX, 28 * escaladoY
                local badgeX, badgeY = 12 * escaladoX, renderYRel + (altoFila - badgeH) / 2
                if isElement(badgeTex) then
                    dxDrawImage(badgeX, badgeY, badgeW, badgeH, badgeTex, 0, 0, 0, tocolor(255, 255, 255, 255), false)
                elseif type(UI_roundRect) == "function" then
                    UI_roundRect(badgeX, badgeY, badgeW, badgeH, 241, 245, 249, 255, 10)
                end
                local etiquetaRango = "#" .. i
                local colorRango = rankDef
                if medallas[i] then
                    etiquetaRango = medallas[i][1]
                    colorRango = medallas[i][2]
                end
                dxDrawText(etiquetaRango, badgeX, badgeY, badgeX + badgeW, badgeY + badgeH,
                    tocolor(colorRango[1], colorRango[2], colorRango[3], 255), 1, fuentes.pequena, "center", "center")

                -- Dot circular (duty / online / offline)
                local dotSize = 12 * escaladoY
                local dotX = badgeX + badgeW + 12 * escaladoX
                local dotY = renderYRel + (altoFila - dotSize) / 2
                local dotTex = dotOff
                if miembro.onDuty then
                    dotTex = dotDuty
                elseif miembro.online then
                    dotTex = dotOnline
                end
                if isElement(dotTex) then
                    dxDrawImage(dotX, dotY, dotSize, dotSize, dotTex, 0, 0, 0, tocolor(255, 255, 255, 255), false)
                elseif type(UI_roundRect) == "function" then
                    local dr, dg, db = 239, 68, 68
                    if miembro.onDuty then dr, dg, db = 34, 197, 94
                    elseif miembro.online then dr, dg, db = 234, 179, 8 end
                    UI_roundRect(dotX, dotY, dotSize, dotSize, dr, dg, db, 255, math.floor(dotSize / 2))
                else
                    local dr, dg, db = 239, 68, 68
                    if miembro.onDuty then dr, dg, db = 34, 197, 94
                    elseif miembro.online then dr, dg, db = 234, 179, 8 end
                    dxDrawRectangle(dotX, dotY, dotSize, dotSize, tocolor(dr, dg, db, 255), false)
                end

                local nameX = dotX + dotSize + 10 * escaladoX
                dxDrawText(miembro.name or "?", nameX, renderYRel, 380 * escaladoX, renderYRel + altoFila,
                    tocolor(nameCol[1], nameCol[2], nameCol[3], 255), 1, fuentes.cuerpo, "left", "center", true)

                dxDrawText("Placa " .. tostring(miembro.plate or "-"), 390 * escaladoX, renderYRel, 540 * escaladoX, renderYRel + altoFila,
                    tocolor(plateCol[1], plateCol[2], plateCol[3], 255), 1, fuentes.pequena, "left", "center")

                dxDrawText(tostring(miembro.streak or 0) .. "d racha", 550 * escaladoX, renderYRel, 700 * escaladoX, renderYRel + altoFila,
                    tocolor(streakCol[1], streakCol[2], streakCol[3], 255), 1, fuentes.pequena, "left", "center")

                dxDrawText(formatHours(miembro.totalSeconds), 710 * escaladoX, renderYRel, listaRelW - 16 * escaladoX, renderYRel + altoFila,
                    tocolor(hoursCol[1], hoursCol[2], hoursCol[3], 255), 1, fuentes.numero, "right", "center")
            end
            renderYRel = renderYRel + altoFila + espaciado
        end

        dxSetBlendMode("blend")
        dxSetRenderTarget()

        local rx, ry, rw, rh = transformarRectangulo(listaRelX, listaRelY, listaRelW, listaRelH, centroX, centroY, esc)
        dxDrawImage(rx, ry, rw, rh, renderTargetPlantilla, 0, 0, 0, tocolor(255, 255, 255, 255 * a))
    end
end

function dibujarPerfil(centroX, centroY, esc, a)
    if not datosPanel or not datosPanel.profile then return end
    local p = datosPanel.profile

    local izquierdaW = 220 * escaladoX
    local logo = (datosPanel.factionID == FACTION_POLICE) and texturas.logoPolicia or texturas.logoEjercito
    local tamanoLogo = 145 * escaladoY
    if logo then
        local lx, ly, lw, lh = transformarRectangulo(22 * escaladoX + (izquierdaW - tamanoLogo) / 2, 110 * escaladoY, tamanoLogo, tamanoLogo, centroX, centroY, esc)
        dxDrawImage(lx, ly, lw, lh, logo, 0, 0, 0, tocolor(255, 255, 255, 255 * a))
    end

    local derechaRelX = 260 * escaladoX
    local derechaRelW = 692 * escaladoX

    -- Perfil portrait blink on left side of profile header
    if texturas.uiPerfil then
        local blinkA = 180 + 75 * math.sin(getTickCount() / 220)
        local pxImg, pyImg, pwImg, phImg = transformarRectangulo(derechaRelX, 100 * escaladoY, 56 * escaladoX, 56 * escaladoY, centroX, centroY, esc)
        dxDrawImage(pxImg, pyImg, pwImg, phImg, texturas.uiPerfil, 0, 0, 0, tocolor(255, 255, 255, blinkA * a))
    end

    local tx, ty, tw, th = transformarRectangulo(derechaRelX + 68 * escaladoX, 100 * escaladoY, derechaRelW - 68 * escaladoX, 32 * escaladoY, centroX, centroY, esc)
    dxDrawText(p.name or "?", tx, ty, tx + tw, ty + th,
        tocolor(245, 248, 255, 255 * a), 1, fuentes.titulo, "left", "center")

    tx, ty, tw, th = transformarRectangulo(derechaRelX + 68 * escaladoX, 132 * escaladoY, derechaRelW - 68 * escaladoX, 24 * escaladoY, centroX, centroY, esc)
    dxDrawText(datosPanel.factionName or "", tx, ty, tx + tw, ty + th,
        tocolor(150, 170, 210, 255 * a), 1, fuentes.cuerpo, "left", "center")

    local hx, hy, hw, hh = transformarRectangulo(derechaRelX, 162 * escaladoY, derechaRelW, 91 * escaladoY, centroX, centroY, esc)
    if texturas.tarjetaHeaderPerfil then
        dxDrawImage(hx, hy, hw, hh, texturas.tarjetaHeaderPerfil, 0, 0, 0, tocolor(255, 255, 255, 255 * a))
    else
        dxDrawRectangle(hx, hy, hw, hh, tocolor(28, 30, 38, 220 * a))
    end

    tx, ty, tw, th = transformarRectangulo(derechaRelX + 20 * escaladoX, 174 * escaladoY, 200 * escaladoX, 20 * escaladoY, centroX, centroY, esc)
    dxDrawText("Placa", tx, ty, tx + tw, ty + th,
        tocolor(140, 155, 180, 255 * a), 1, fuentes.pequena, "left", "center")
    tx, ty, tw, th = transformarRectangulo(derechaRelX + 20 * escaladoX, 196 * escaladoY, 200 * escaladoX, 32 * escaladoY, centroX, centroY, esc)
    dxDrawText(tostring(p.plate or "Sin placa"), tx, ty, tx + tw, ty + th,
        tocolor(255, 220, 120, 255 * a), 1, fuentes.grande, "left", "center")

    tx, ty, tw, th = transformarRectangulo(derechaRelX + 240 * escaladoX, 174 * escaladoY, 200 * escaladoX, 20 * escaladoY, centroX, centroY, esc)
    dxDrawText("Ingreso", tx, ty, tx + tw, ty + th,
        tocolor(140, 155, 180, 255 * a), 1, fuentes.pequena, "left", "center")
    tx, ty, tw, th = transformarRectangulo(derechaRelX + 240 * escaladoX, 196 * escaladoY, 200 * escaladoX, 32 * escaladoY, centroX, centroY, esc)
    dxDrawText(tostring(p.joinedAt or "-"), tx, ty, tx + tw, ty + th,
        tocolor(220, 230, 245, 255 * a), 1, fuentes.grande, "left", "center")

    tx, ty, tw, th = transformarRectangulo(derechaRelX + 460 * escaladoX, 174 * escaladoY, 200 * escaladoX, 20 * escaladoY, centroX, centroY, esc)
    dxDrawText("Rango", tx, ty, tx + tw, ty + th,
        tocolor(140, 155, 180, 255 * a), 1, fuentes.pequena, "left", "center")
    tx, ty, tw, th = transformarRectangulo(derechaRelX + 460 * escaladoX, 196 * escaladoY, 200 * escaladoX, 32 * escaladoY, centroX, centroY, esc)
    dxDrawText(tostring(p.rankName or "-"), tx, ty, tx + tw, ty + th,
        tocolor(180, 210, 255, 255 * a), 1, fuentes.numero, "left", "center")

    local tarjetaRelY1 = 268 * escaladoY
    local tarjetaH = 80 * escaladoY
    local tarjetaW = 216 * escaladoX
    local espaciadoX = 22 * escaladoX

    local sx1, sy1, sw1, sh1 = transformarRectangulo(derechaRelX, tarjetaRelY1, tarjetaW, tarjetaH, centroX, centroY, esc)
    dibujarTarjetaEstadistica(sx1, sy1, sw1, sh1, "Tiempo duty", formatHours(p.totalSeconds), a, {120, 180, 255})

    local sx2, sy2, sw2, sh2 = transformarRectangulo(derechaRelX + tarjetaW + espaciadoX, tarjetaRelY1, tarjetaW, tarjetaH, centroX, centroY, esc)
    dibujarTarjetaEstadistica(sx2, sy2, sw2, sh2, "Racha", tostring(p.streak or 0) .. " dias", a, {255, 190, 80})

    local sx3, sy3, sw3, sh3 = transformarRectangulo(derechaRelX + (tarjetaW + espaciadoX) * 2, tarjetaRelY1, tarjetaW, tarjetaH, centroX, centroY, esc)
    dibujarTarjetaEstadistica(sx3, sy3, sw3, sh3, "Esta semana", formatHoursShort(p.weekSeconds), a, {140, 220, 180})

    local tarjetaRelY2 = tarjetaRelY1 + tarjetaH + 12 * escaladoY
    local sx4, sy4, sw4, sh4 = transformarRectangulo(derechaRelX, tarjetaRelY2, tarjetaW, tarjetaH, centroX, centroY, esc)
    dibujarTarjetaEstadistica(sx4, sy4, sw4, sh4, "Arrestos", tostring(p.arrests or 0), a, {255, 120, 120})

    local sx5, sy5, sw5, sh5 = transformarRectangulo(derechaRelX + tarjetaW + espaciadoX, tarjetaRelY2, tarjetaW, tarjetaH, centroX, centroY, esc)
    dibujarTarjetaEstadistica(sx5, sy5, sw5, sh5, "Esposas", tostring(p.cuffs or 0), a, {200, 160, 255})

    local textoEstado = p.afk and "AFK" or (p.onDuty and "En duty" or "Fuera")
    local colorEstado = p.afk and {255, 170, 60} or (p.onDuty and {80, 220, 120} or {220, 90, 90})
    local sx6, sy6, sw6, sh6 = transformarRectangulo(derechaRelX + (tarjetaW + espaciadoX) * 2, tarjetaRelY2, tarjetaW, tarjetaH, centroX, centroY, esc)
    dibujarTarjetaEstadistica(sx6, sy6, sw6, sh6, "Estado", textoEstado, a, colorEstado)

    tx, ty, tw, th = transformarRectangulo(22 * escaladoX, 545 * escaladoY, 943 * escaladoX, 30 * escaladoY, centroX, centroY, esc)
    dxDrawText("AFK 5 min pausa el tiempo. Arrestos/esposas de misma faccion no suman.",
        tx, ty, tx + tw, ty + th,
        tocolor(130, 140, 160, 220 * a), 1, fuentes.pequena, "left", "center")
end

addEventHandler("onClientClick", root, function(boton, estado)
    if boton ~= "left" or estado ~= "down" then return end
    if not estaVisible or not datosPanel then return end

    local punteroX, punteroY = getCursorPosition()
    if not punteroX then return end
    punteroX, punteroY = punteroX * anchoPantalla, punteroY * altoPantalla

    local centroX = anchoPantalla / 2
    local centroY = altoPantalla / 2
    local esc = escalaAnimacion

    -- Chrome tablet (cerrar / home / apps / dock)
    if type(TabletChrome_onClick) == "function" and TabletChrome_onClick(punteroX, punteroY) then
        return
    end

    if vistaTablet == VISTA_HOME then
        return
    end

    if tabActiva == TAB_SERVICIOS and type(Servicios_onClick) == "function" then
        if Servicios_onClick(punteroX, punteroY, centroX, centroY, esc) then
            return
        end
    end

    for _, b in ipairs(reclamarBotones) do
        if comprobarPosicionPuntero(b.x, b.y, b.w, b.h, punteroX, punteroY) then
            triggerServerEvent("servicio:claimReward", localPlayer, b.id)
            return
        end
    end

    if tabActiva == TAB_PLANTILLA then
        local bx, by, bw, bh = transformarRectangulo(22 * escaladoX, 100 * escaladoY, 943 * escaladoX, 47 * escaladoY, centroX, centroY, esc)
        if comprobarPosicionPuntero(bx, by, bw, bh, punteroX, punteroY) then
            busquedaEnfocada = true
            if isElement(cuadroEditBusqueda) then
                guiSetVisible(cuadroEditBusqueda, true)
                guiBringToFront(cuadroEditBusqueda)
                guiSetInputEnabled(true)
            end
        else
            busquedaEnfocada = false
            guiSetInputEnabled(false)
        end
    end
end)

addEventHandler("onClientKey", root, function(tecla, presionada)
    if not estaVisible or not presionada then return end
    if tecla == "escape" then
        cancelEvent()
        if tabActiva == TAB_SERVICIOS and type(Servicios_onKey) == "function" and Servicios_onKey(tecla) then
            return
        end
        if vistaTablet == VISTA_APP then
            if type(TabletChrome_irHome) == "function" then
                TabletChrome_irHome()
            end
            return
        end
        cerrarPanel()
        return
    end

    if vistaTablet == VISTA_HOME then return end

    if tabActiva == TAB_SERVICIOS and type(Servicios_onKey) == "function" then
        if Servicios_onKey(tecla) then
            cancelEvent()
            return
        end
    end

    local delta = 0
    if tecla == "mouse_wheel_up" then delta = -40 * escaladoY
    elseif tecla == "mouse_wheel_down" then delta = 40 * escaladoY end
    if delta ~= 0 then
        if tabActiva == TAB_INICIO then
            scrollInicio = math.max(0, math.min(maxScrollInicio, scrollInicio + delta))
        elseif tabActiva == TAB_SERVICIOS and type(Servicios_onScroll) == "function" then
            Servicios_onScroll(delta)
        elseif tabActiva == TAB_PLANTILLA then
            scrollPlantilla = math.max(0, math.min(maxScrollPlantilla, scrollPlantilla + delta))
        end
    end
end)

addEvent("servicio:openPanel", true)
addEventHandler("servicio:openPanel", root, function(datos)
    abrirPanel(datos)
end)

addEvent("servicio:updatePanel", true)
addEventHandler("servicio:updatePanel", root, function(datos)
    datosPanel = datos
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    cargarRecursos()
    cargarModeloTablet()
end)
addEventHandler("onClientRestore", root, recrearRenderTargets)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if isElement(cuadroEditBusqueda) then destroyElement(cuadroEditBusqueda) end
    if isElement(renderTargetInicio) then destroyElement(renderTargetInicio) end
    if isElement(renderTargetPlantilla) then destroyElement(renderTargetPlantilla) end
    cleanupTabletObject()
    if tabletModelLoaded then
        engineRestoreModel(TABLET_MODEL_ID)
        tabletModelLoaded = false
    end
    showCursor(false)
    guiSetInputEnabled(false)
end)

bindKey("F7", "down", function()
    if estaVisible then
        cerrarPanel()
    else
        triggerServerEvent("servicio:requestPanel", localPlayer)
    end
end)
