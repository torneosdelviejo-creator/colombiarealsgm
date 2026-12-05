local fuente1
local fuente2
local fuente3
local fuenteValores
local fuenteTecla
local fuenteComunidadTitulo
local fuenteComunidadDesc
local fuenteNormTitulo
local fuenteNormItem
local fuenteNormBody
local effect
local backLight
local buttonList
local home
local reglas
local iconAtajos
local iconComandos
local overlaySuspended = false
local box
local box1
local avatar
local logo
local bgIconTexture
local jobIconTexture
local ubicacionTextures = {}
local comunidadTextures = {}
local vipTextures = {}
local vipEffectStart = 0
local avatarDiscord = nil
local shaderCirculo = nil
local shaderCode = [[
    texture gTexture;
    sampler2D TextureSampler = sampler_state
    {
        Texture = <gTexture>;
        MinFilter = Linear;
        MagFilter = Linear;
        MipFilter = Linear;
    };
    float4 PixelShaderFunction(float2 TexCoord : TEXCOORD0, float4 Color : COLOR0) : COLOR0
    {
        float2 uv = TexCoord - 0.5;
        float dist = length(uv);
        float alpha = smoothstep(0.5, 0.485, dist);
        float4 texColor = tex2D(TextureSampler, TexCoord);
        texColor.a *= alpha;
        return texColor * Color;
    }
    technique Tech
    {
        pass Pass1
        {
            PixelShader = compile ps_2_0 PixelShaderFunction();
        }
    }
]]

local visible = false
local lastDatosRequestTick = 0
local animState = "closed"
local animStart = 0
local duracionAnim = 400
local offsetAnimY = 0
local seccionActiva = 1
local datosCargados = false

local BASE_W, BASE_H = 1920, 1080
local sx, sy = guiGetScreenSize()
local scale = 1
local offsetX, offsetY = 0, 0
local scrollY = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }

local normativaActiva = 1
local normativaLineCache = {}

local CONTENT_TOP = 200
local CONTENT_BOTTOM = 1040
local POST_GUI = true
local RENDER_PRIORITY = "high+99999"
local HOVER_UPDATE_MS = 100
local ROUND_SEGMENTS = 8

local KB_AREA = { x = 522, y = 154, w = 800, h = 886 }
local KB_COLOR_DEFAULT = tocolor(28, 28, 32, 210)
local COL_REALS_RED = tocolor(220, 20, 20, 255)
local COL_REALS_RED_HOVER = tocolor(235, 32, 28, 255)
local COL_REALS_RED_DIM = tocolor(220, 20, 20, 220)
local KB_COLOR_ACTIVE = COL_REALS_RED_DIM
local KB_COLOR_HOVER = COL_REALS_RED_HOVER
local KB_TEXT_DEFAULT = tocolor(150, 150, 155, 255)
local KB_TEXT_ACTIVE = tocolor(255, 255, 255, 255)

local teclasBindingMap = {}
local keyboardKeys = {}
local keyboardHoverKey = nil
local keyboardLayoutDirty = true
local atajosListScroll = 0

local hoverStates = {}
local lastHoverUpdate = 0
local gpsCheckTimer = nil
local metricsDirty = true

local function updateScreenMetrics()
    sx, sy = guiGetScreenSize()
    scale = math.min(sx / BASE_W, sy / BASE_H)
    offsetX = (sx - BASE_W * scale) / 2
    offsetY = (sy - BASE_H * scale) / 2
    metricsDirty = false
end

local function ensureScreenMetrics()
    if metricsDirty then
        updateScreenMetrics()
    end
end

local function markMetricsDirty()
    metricsDirty = true
    keyboardLayoutDirty = true
end

-- Con crp_chat activo el chat nativo de MTA debe permanecer oculto.
local function restoreChatAfterHelp()
    local crp = getResourceFromName("crp_chat")
    if crp and getResourceState(crp) == "running" then
        showChat(false)
        return
    end
    showChat(true)
end

local function toScreenX(x)
    return offsetX + x * scale
end

local function toScreenY(y)
    return offsetY + y * scale
end

local function getScrollActivo()
    return scrollY[seccionActiva] or 0
end

local function clampScrollForSection(section, maxScroll)
    scrollY[section] = math.max(0, math.min(maxScroll, scrollY[section] or 0))
end

local function isVisibleInContentArea(y, h)
    local bottom = y + h
    return bottom > CONTENT_TOP and y < CONTENT_BOTTOM
end

local function recrearFuentes()
    if isElement(fuente1) then destroyElement(fuente1) end
    if isElement(fuente2) then destroyElement(fuente2) end
    if isElement(fuente3) then destroyElement(fuente3) end
    if isElement(fuenteValores) then destroyElement(fuenteValores) end
    if isElement(fuenteTecla) then destroyElement(fuenteTecla) end
    if isElement(fuenteComunidadTitulo) then destroyElement(fuenteComunidadTitulo) end
    if isElement(fuenteComunidadDesc) then destroyElement(fuenteComunidadDesc) end
    if isElement(fuenteNormTitulo) then destroyElement(fuenteNormTitulo) end
    if isElement(fuenteNormItem) then destroyElement(fuenteNormItem) end
    if isElement(fuenteNormBody) then destroyElement(fuenteNormBody) end

    local fontScale = scale
    fuente1 = createFont("assets/fonts/medium.ttf", 12, fontScale)
    fuente2 = createFont("assets/fonts/bold.ttf", 40, fontScale)
    fuente3 = createFont("assets/fonts/bold.ttf", 25, fontScale)
    fuenteValores = createFont("assets/fonts/bold.ttf", 16, fontScale)
    fuenteTecla = createFont("assets/fonts/medium.ttf", 11, fontScale)
    fuenteComunidadTitulo = createFont("assets/fonts/bold.ttf", 13, fontScale)
    fuenteComunidadDesc = createFont("assets/fonts/medium.ttf", 11, fontScale)
    fuenteNormTitulo = createFont("assets/fonts/bold.ttf", 20, fontScale)
    fuenteNormItem = createFont("assets/fonts/bold.ttf", 13, fontScale)
    fuenteNormBody = createFont("assets/fonts/regular.ttf", 13, fontScale)

    -- El layout de la normativa depende del tamano de fuente/escala
    normativaLineCache = {}
end
local gpsMarker = nil
local gpsBlip = nil
local gpsUbicacionIndex = nil
local gpsTarget = nil
local gpsTargetTick = 0
local gpsRender = false
local GPS_TARGET_MS = 400
local GPS_COLOR_R, GPS_COLOR_G, GPS_COLOR_B = 160, 80, 255
local GPS_COLOR_LINE = tocolor(160, 80, 255, 170)

local datosJugador = {
    nombre = "Cargando...",
    horas = "Cargando...",
    creacion = "Cargando...",
    conexion = "Cargando...",
    uid = "Cargando...",
    vipColocado = false,
    vipInsignias = { [1] = 0, [2] = 0, [3] = 0, [4] = 0 },
    otrosPersonajes = {},
    edad = 0,
    genero = 0,
    facciones = {},
}

local function getConfig()
    return PanelAyudaConfig or {}
end

local function getComandos()
    return getConfig().comandos or {}
end

local function getTeclas()
    return getConfig().teclas or {}
end

local function getUbicaciones()
    return getConfig().ubicaciones or {}
end

local function getUiText(key, fallback)
    local ui = getConfig().ui
    if ui and ui[key] then
        return ui[key]
    end
    return fallback
end

local function getComunidad()
    return getConfig().comunidad or {}
end

local function getVips()
    return getConfig().vips or {}
end

--[[ Grid Inicio: 2 filas alineadas
     Fila 1: [ Perfil superior ] | [ VIP 1 + VIP 2 ]
     Fila 2: [ Perfil inferior ] | [ VIP 3 + VIP 4 ]
     Fila 3: [ Otro PJ 1 ] [ Otro PJ 2 ]  (ancho completo)
]]
local INICIO_GRID = {
    x = 522,
    w = 800,
    titleY = 154,
    titleH = 30,
    titleGap = 8,
    leftW = 518,
    rightW = 264,
    gapX = 18,
    rowH = 166,
    rowGap = 14,
    vipStackGap = 8,
    cardPad = 18,
    avatarSize = 68,
    otrosTitleH = 26,
    otrosTitleGap = 8,
    otrosCardH = 120,
    otrosFooterH = 30,
    otrosGapX = 14,
}

local inicioOtrosHover = { false, false }
local puedeCambiarPjCache = false

local CAMBIO_PJ_SEGUNDOS = 5
local cambioPj = {
    activo = false,
    endTime = 0,
    charID = nil,
    nombre = nil,
    timer = nil,
    renderAttached = false,
    congelado = false,
}

local CONFIRM_CAMBIO_MODAL = { w = 500, h = 252 }
local confirmCambioPj = {
    activo = false,
    pj = nil,
}

local function inicioContentY()
    return INICIO_GRID.titleY + INICIO_GRID.titleH + INICIO_GRID.titleGap
end

local function inicioRowY(row)
    return inicioContentY() + (row - 1) * (INICIO_GRID.rowH + INICIO_GRID.rowGap)
end

local function inicioPerfilRect(row)
    return INICIO_GRID.x, inicioRowY(row), INICIO_GRID.leftW, INICIO_GRID.rowH
end

local function inicioVipColumnX()
    return INICIO_GRID.x + INICIO_GRID.leftW + INICIO_GRID.gapX
end

local function inicioVipSlotH()
    return (INICIO_GRID.rowH - INICIO_GRID.vipStackGap) / 2
end

local function inicioVipRect(index)
    local row = math.ceil(index / 2)
    local slot = ((index - 1) % 2) + 1
    local slotH = inicioVipSlotH()
    local vipY = inicioRowY(row) + (slot - 1) * (slotH + INICIO_GRID.vipStackGap)
    return inicioVipColumnX(), vipY, INICIO_GRID.rightW, slotH
end

local function inicioOtrosSectionY()
    return inicioRowY(2) + INICIO_GRID.rowH + INICIO_GRID.rowGap
end

local function inicioOtrosCardW()
    return (INICIO_GRID.w - INICIO_GRID.otrosGapX) / 2
end

local function inicioOtrosRect(index)
    local cardW = inicioOtrosCardW()
    local cardY = inicioOtrosSectionY() + INICIO_GRID.otrosTitleH + INICIO_GRID.otrosTitleGap
    local cardX = INICIO_GRID.x + (index - 1) * (cardW + INICIO_GRID.otrosGapX)
    return cardX, cardY, cardW, INICIO_GRID.otrosCardH
end

local function getOtrosPersonajes()
    local list = datosJugador.otrosPersonajes
    if type(list) ~= "table" then
        return {}
    end
    return list
end

local function generoPersonajeLabel(genero)
    genero = tonumber(genero) or 0
    if genero == 1 then
        return "Masculino"
    elseif genero == 2 then
        return "Femenino"
    end
    return "Sin definir"
end

local function formatoFacciones(facciones)
    if type(facciones) ~= "table" or #facciones == 0 then
        return getUiText("pjSinFacciones", "Sin facciones")
    end
    local partes = {}
    for _, fac in ipairs(facciones) do
        local nombre = fac.nombre or "?"
        if fac.lider then
            nombre = nombre .. " (Lider)"
        end
        table.insert(partes, nombre)
    end
    return table.concat(partes, ", ")
end

local function dibujarVipPillMini(x, y, parentW)
    local vipLabel = "VIP"
    local pillW = math.min(parentW - 16, dxGetTextWidth(vipLabel, 1, fuenteComunidadDesc) + 14)
    local pillH = 20
    local pillX = x - pillW
    local rr = math.min(4 * scale, pillW * scale / 2, pillH * scale / 2)
    HelpPanel_drawRoundedRect(toScreenX(pillX), toScreenY(y + offsetAnimY), pillW * scale, pillH * scale, rr, tocolor(220, 20, 20, 210), POST_GUI)
    drawText(vipLabel, pillX, y + offsetAnimY, pillW, pillH, tocolor(255, 255, 255, 255), fuenteComunidadDesc, "center", "center")
end

local function dibujarVipGlowRounded(x, y, w, h, radius, color)
    local rr = math.min(radius * scale, w * scale / 2, h * scale / 2)
    HelpPanel_drawRoundedRect(toScreenX(x), toScreenY(y), w * scale, h * scale, rr, color, POST_GUI)
end

local function puedeCambiarPersonajeCliente()
    local charID = tonumber(getElementData(localPlayer, "characterID")) or 0
    if charID <= 0 then
        return false
    end
    local tj = tonumber(getElementData(localPlayer, "tjail")) or 0
    local aj = tonumber(getElementData(localPlayer, "ajail")) or 0
    if tj > 0 or aj > 0 then
        return false
    end
    if getElementData(localPlayer, "crp_tomarehen:isHostage") == true
        or getElementData(localPlayer, "crp_tomarehen:isKidnapper") == true then
        return false
    end
    if getElementData(localPlayer, "muerto") == true
        or getElementData(localPlayer, "tazed") == true
        or getElementData(localPlayer, "accidente") == true then
        return false
    end
    if getElementData(localPlayer, "asaltobarco_hackeo") == true then
        return false
    end
    if not exports.players or not exports.players.selectCharacter then
        return false
    end
    return true
end

local function guardarPosicionAntesCambioPj()
    local px, py, pz = getElementPosition(localPlayer)
    triggerServerEvent(
        "selector:saveLeavePosition",
        localPlayer,
        px,
        py,
        pz,
        getElementInterior(localPlayer) or 0,
        getElementDimension(localPlayer) or 0,
        getPedRotation(localPlayer)
    )
end

local function cerrarConfirmCambioPj()
    confirmCambioPj.activo = false
    confirmCambioPj.pj = nil
end

local function confirmCambioModalRect()
    local mx = (BASE_W - CONFIRM_CAMBIO_MODAL.w) / 2
    local my = (BASE_H - CONFIRM_CAMBIO_MODAL.h) / 2
    return mx, my, CONFIRM_CAMBIO_MODAL.w, CONFIRM_CAMBIO_MODAL.h
end

local function confirmCambioBtnRects(mx, my, mw, mh)
    local pad = 24
    local btnH = 38
    local btnY = my + mh - pad - btnH
    local gap = 14
    local btnW = (mw - pad * 2 - gap) / 2
    local cancelX = mx + pad
    local confirmX = cancelX + btnW + gap
    return cancelX, btnY, btnW, btnH, confirmX, btnY, btnW, btnH
end

local function abrirConfirmCambioPj(pj)
    if not pj or not pj.characterID then
        return
    end
    if tonumber(pj.ck2) == 1 then
        outputChatBox("Este personaje posee CK2 y no puede ser utilizado.", 255, 50, 50)
        return
    end
    if not puedeCambiarPersonajeCliente() then
        outputChatBox(getUiText("pjCambioBloqueado", "Cambio de personaje no disponible"), 255, 80, 80)
        return
    end
    confirmCambioPj.activo = true
    confirmCambioPj.pj = pj
end

local solicitarCambioPersonaje

local function dibujarConfirmCambioModal()
    if not confirmCambioPj.activo or not confirmCambioPj.pj then
        return
    end

    drawRectangle(0, 0 + offsetAnimY, BASE_W, BASE_H, tocolor(0, 0, 0, 150))

    local mx, my, mw, mh = confirmCambioModalRect()
    drawRoundedRectangle(mx, my + offsetAnimY, mw, mh, 12, tocolor(14, 14, 16, 245))
    drawRectangle(mx, my + offsetAnimY, mw, 3, COL_REALS_RED)

    local pj = confirmCambioPj.pj
    local pad = 24
    local titulo = getUiText("pjConfirmTitulo", "Cambiar de personaje")
    local mensaje = string.format(
        getUiText("pjConfirmMensaje", "¿Seguro que quieres jugar como %s?"),
        tostring(pj.nombre or "?")
    )
    local advertencia = getUiText(
        "pjConfirmAdvertencia",
        "Evadir rol puede resultar en 180 minutos de jail OOC."
    )

    drawText(titulo, mx + pad, my + 20 + offsetAnimY, mw - pad * 2, 28, tocolor(255, 255, 255, 255), fuenteValores, "left", "top")
    drawTextWrapped(mensaje, mx + pad, my + 54 + offsetAnimY, mw - pad * 2, 44, tocolor(235, 235, 240, 255), fuenteValores, "left", "top")
    drawTextWrapped(advertencia, mx + pad, my + 104 + offsetAnimY, mw - pad * 2, 52, tocolor(255, 190, 80, 255), fuenteComunidadDesc, "left", "top")

    local cancelX, cancelY, cancelW, cancelH, confirmX, confirmY, confirmW, confirmH =
        confirmCambioBtnRects(mx, my, mw, mh)

    local hoverCancel = animState == "opened" and cursorInZone(cancelX, cancelY + offsetAnimY, cancelW, cancelH)
    local hoverConfirm = animState == "opened" and cursorInZone(confirmX, confirmY + offsetAnimY, confirmW, confirmH)

    drawRoundedRectangle(cancelX, cancelY + offsetAnimY, cancelW, cancelH, 8, hoverCancel and tocolor(55, 55, 60, 240) or tocolor(35, 35, 40, 230))
    drawRoundedRectangle(confirmX, confirmY + offsetAnimY, confirmW, confirmH, 8, hoverConfirm and COL_REALS_RED_HOVER or COL_REALS_RED_DIM)

    drawText(getUiText("pjConfirmNo", "Cancelar"), cancelX, cancelY + offsetAnimY, cancelW, cancelH, tocolor(255, 255, 255, 255), fuenteComunidadDesc, "center", "center")
    drawText(getUiText("pjConfirmSi", "Confirmar"), confirmX, confirmY + offsetAnimY, confirmW, confirmH, tocolor(255, 255, 255, 255), fuenteComunidadDesc, "center", "center")
end

local function manejarClickConfirmCambio()
    if not confirmCambioPj.activo or not confirmCambioPj.pj then
        return false
    end

    local mx, my, mw, mh = confirmCambioModalRect()
    local cancelX, cancelY, cancelW, cancelH, confirmX, confirmY, confirmW, confirmH =
        confirmCambioBtnRects(mx, my, mw, mh)

    if cursorInZone(confirmX, confirmY + offsetAnimY, confirmW, confirmH) then
        local pj = confirmCambioPj.pj
        cerrarConfirmCambioPj()
        solicitarCambioPersonaje(pj)
        return true
    end

    if cursorInZone(cancelX, cancelY + offsetAnimY, cancelW, cancelH) then
        cerrarConfirmCambioPj()
        return true
    end

    if cursorInZone(0, 0 + offsetAnimY, BASE_W, BASE_H)
        and not cursorInZone(mx, my + offsetAnimY, mw, mh) then
        cerrarConfirmCambioPj()
        return true
    end

    return true
end

solicitarCambioPersonaje = function(pj)
    if not pj or not pj.characterID then
        return
    end
    if tonumber(pj.ck2) == 1 then
        outputChatBox("Este personaje posee CK2 y no puede ser utilizado.", 255, 50, 50)
        return
    end
    if not puedeCambiarPersonajeCliente() then
        outputChatBox(getUiText("pjCambioBloqueado", "Cambio de personaje no disponible"), 255, 80, 80)
        return
    end
    triggerServerEvent("help:cambiarPersonaje", localPlayer, pj.characterID)
end

local function detenerCuentaRegresivaCambioPj()
    if cambioPj.timer and isTimer(cambioPj.timer) then
        killTimer(cambioPj.timer)
    end
    cambioPj.timer = nil
    cambioPj.activo = false
    cambioPj.charID = nil
    cambioPj.nombre = nil
    cambioPj.endTime = 0

    if cambioPj.congelado then
        setElementFrozen(localPlayer, false)
        cambioPj.congelado = false
    end

    if cambioPj.renderAttached then
        removeEventHandler("onClientRender", root, renderCuentaRegresivaCambioPj)
        cambioPj.renderAttached = false
    end
end

function renderCuentaRegresivaCambioPj()
    if not cambioPj.activo then
        return
    end

    if PanelAyudaPerf and PanelAyudaPerf.shouldRun and not PanelAyudaPerf.shouldRun("panel_ayuda.cambio_pj", 1) then
        return
    end

    local sw, sh = guiGetScreenSize()
    local restante = math.max(0, cambioPj.endTime - getTickCount())
    local segundos = math.max(1, math.ceil(restante / 1000))
    local titulo = getUiText("pjCambioCountdownTitulo", "Cambio de personaje")
    local texto = string.format(getUiText("pjCambioCountdown", "Cambiando de personaje en %d..."), segundos)
    local boxW, boxH = 420, 92
    local boxX = (sw - boxW) / 2
    local boxY = sh * 0.72

    dxDrawRectangle(boxX, boxY, boxW, boxH, tocolor(10, 10, 12, 210), true)
    dxDrawRectangle(boxX, boxY, boxW, 3, tocolor(220, 20, 20, 230), true)
    dxDrawText(titulo, boxX, boxY + 14, boxX + boxW, boxY + 38, tocolor(255, 255, 255, 255), 1, fuenteValores or "default-bold", "center", "top", false, false, true, true)
    dxDrawText(texto, boxX, boxY + 44, boxX + boxW, boxY + 78, tocolor(220, 220, 225, 245), 1, fuenteComunidadDesc or "default", "center", "top", false, false, true, true)
    if cambioPj.nombre and cambioPj.nombre ~= "" then
        dxDrawText("→ " .. tostring(cambioPj.nombre), boxX, boxY + 66, boxX + boxW, boxY + 86, tocolor(180, 180, 185, 220), 1, fuenteComunidadDesc or "default", "center", "top", false, false, true, true)
    end
end

local function iniciarCuentaRegresivaCambioPj(charID, nombre)
    charID = tonumber(charID)
    if not charID or not nombre then
        return
    end

    detenerCuentaRegresivaCambioPj()
    cerrarConfirmCambioPj()

    if visible then
        toggleHelp()
    end

    guardarPosicionAntesCambioPj()

    cambioPj.charID = charID
    cambioPj.nombre = nombre
    cambioPj.endTime = getTickCount() + (CAMBIO_PJ_SEGUNDOS * 1000)
    cambioPj.activo = true

    setElementFrozen(localPlayer, true)
    cambioPj.congelado = true

    if not cambioPj.renderAttached then
        addEventHandler("onClientRender", root, renderCuentaRegresivaCambioPj)
        cambioPj.renderAttached = true
    end

    cambioPj.timer = setTimer(function()
        if not cambioPj.activo then
            return
        end
        local id = cambioPj.charID
        detenerCuentaRegresivaCambioPj()
        if id then
            triggerServerEvent("help:finalizarCambioPersonaje", localPlayer, id)
        end
    end, CAMBIO_PJ_SEGUNDOS * 1000, 1)
end
addEvent("help:iniciarCuentaRegresivaCambioPj", true)
addEventHandler("help:iniciarCuentaRegresivaCambioPj", root, iniciarCuentaRegresivaCambioPj)

local function cancelarCambioPersonajeHelp(motivo)
    detenerCuentaRegresivaCambioPj()
    if motivo and motivo ~= "" then
        outputChatBox(tostring(motivo), 255, 80, 80)
    end
end
addEvent("help:cancelarCambioPersonaje", true)
addEventHandler("help:cancelarCambioPersonaje", root, cancelarCambioPersonajeHelp)

function ejecutarCambioPersonajeHelp(charID, nombre)
    charID = tonumber(charID)
    if not charID or not nombre then
        return
    end

    detenerCuentaRegresivaCambioPj()

    setTimer(function()
        if exports.players and exports.players.selectCharacter then
            exports.players:selectCharacter(charID, nombre)
        end
    end, 120, 1)
end
addEvent("help:ejecutarCambioPersonaje", true)
addEventHandler("help:ejecutarCambioPersonaje", root, ejecutarCambioPersonajeHelp)

local function dibujarInicioPerfilTextos()
    local pad = INICIO_GRID.cardPad
    local px1, card1Y, cw, ch1 = inicioPerfilRect(1)
    local px2, card2Y, _, ch2 = inicioPerfilRect(2)
    local textX = px1 + pad + INICIO_GRID.avatarSize + 14
    local textW = cw - pad - INICIO_GRID.avatarSize - 14 - pad
    local colW = math.floor(textW / 2)

    drawText(getUiText("tituloPerfil", "Mi Perfil"), INICIO_GRID.x, INICIO_GRID.titleY + offsetAnimY, INICIO_GRID.leftW, INICIO_GRID.titleH, tocolor(255, 255, 255, 255), fuenteValores, "left", "center")

    drawText("Nombre Completo", textX, card1Y + 24 + offsetAnimY, colW - 10, 22, tocolor(255, 255, 255, 255), fuenteValores)
    drawText(tostring(datosJugador.nombre), textX, card1Y + 48 + offsetAnimY, colW - 10, 30, tocolor(255, 255, 255, 255), fuenteValores)
    drawText("Horas En Este PJ", textX + colW, card1Y + 24 + offsetAnimY, colW - 10, 22, tocolor(255, 255, 255, 255), fuenteValores)
    drawText(tostring(datosJugador.horas) .. " horas", textX + colW, card1Y + 48 + offsetAnimY, colW - 10, 30, tocolor(255, 255, 255, 255), fuenteValores)

    local edadTxt = (tonumber(datosJugador.edad) or 0) > 0 and tostring(datosJugador.edad) .. " años" or "—"
    drawText("Edad / Genero", textX, card1Y + 76 + offsetAnimY, textW, 18, tocolor(255, 255, 255, 255), fuenteValores)
    drawText(edadTxt .. " · " .. generoPersonajeLabel(datosJugador.genero), textX, card1Y + 94 + offsetAnimY, textW, 24, tocolor(255, 255, 255, 255), fuenteValores)

    if datosJugador.vipColocado then
        dibujarVipPillMini(px1 + cw - 8, card1Y + 12, cw)
    end

    local col3W = math.floor((cw - pad * 2) / 3)
    local c2x1 = px2 + pad
    local c2x2 = c2x1 + col3W
    local c2x3 = c2x2 + col3W

    drawText("Creacion Del PJ", c2x1, card2Y + 24 + offsetAnimY, col3W - 8, 22, tocolor(255, 255, 255, 255), fuenteValores)
    drawText(tostring(datosJugador.creacion), c2x1, card2Y + 48 + offsetAnimY, col3W - 8, 30, tocolor(255, 255, 255, 255), fuenteValores)
    drawText("Ultima Conexion", c2x2, card2Y + 24 + offsetAnimY, col3W - 8, 22, tocolor(255, 255, 255, 255), fuenteValores)
    drawText(tostring(datosJugador.conexion), c2x2, card2Y + 48 + offsetAnimY, col3W - 8, 30, tocolor(255, 255, 255, 255), fuenteValores)
    drawText("UID", c2x3, card2Y + 24 + offsetAnimY, col3W - 8, 22, tocolor(255, 255, 255, 255), fuenteValores)
    drawText(tostring(datosJugador.uid), c2x3, card2Y + 48 + offsetAnimY, col3W - 8, 30, tocolor(255, 255, 255, 255), fuenteValores)

    drawText("Facciones", px2 + pad, card2Y + 76 + offsetAnimY, cw - pad * 2, 18, tocolor(255, 255, 255, 255), fuenteValores)
    drawTextWrapped(formatoFacciones(datosJugador.facciones), px2 + pad, card2Y + 94 + offsetAnimY, cw - pad * 2, 52, tocolor(220, 220, 225, 240), fuenteComunidadDesc, "left", "top")
end

local function dibujarOtrosPersonajes()
    local titleY = inicioOtrosSectionY()
    drawText(
        getUiText("tituloOtrosPersonajes", "Mis otros personajes"),
        INICIO_GRID.x,
        titleY + offsetAnimY,
        INICIO_GRID.w,
        INICIO_GRID.otrosTitleH,
        tocolor(255, 255, 255, 255),
        fuenteValores,
        "left",
        "center"
    )

    local otros = getOtrosPersonajes()
    local pad = INICIO_GRID.cardPad
    puedeCambiarPjCache = puedeCambiarPersonajeCliente()

    for slot = 1, 2 do
        local cardX, cardY, cardW, cardH = inicioOtrosRect(slot)
        local pj = otros[slot]
        local footerH = INICIO_GRID.otrosFooterH
        local footerY = cardY + cardH - footerH
        local esCk = tonumber(pj and pj.ck2) == 1
        local hover = animState == "opened" and pj and pj.characterID and not esCk and puedeCambiarPjCache
            and cursorInZone(cardX, cardY + offsetAnimY, cardW, cardH)
        inicioOtrosHover[slot] = hover == true

        drawImage(cardX, cardY + offsetAnimY, cardW, cardH, box)

        if pj and pj.characterID then
            if hover then
                dibujarVipGlowRounded(cardX - 2, cardY - 2 + offsetAnimY, cardW + 4, cardH + 4, 8, tocolor(220, 20, 20, 35))
                drawRoundedRectangle(cardX, cardY + offsetAnimY, cardW, cardH, 8, tocolor(220, 20, 20, 14))
            else
                drawRoundedRectangle(cardX, cardY + offsetAnimY, cardW, cardH, 8, tocolor(0, 0, 0, 18))
            end

            local textX = cardX + pad
            local textW = cardW - pad * 2
            local colW = math.floor(textW / 2)

            local nombrePj = pj.nombre or "?"
            local colNombrePj = tocolor(255, 255, 255, 255)
            if esCk then
                nombrePj = "[CK2] " .. nombrePj
                colNombrePj = tocolor(230, 50, 50, 255)
            end

            drawText(nombrePj, textX, cardY + 12 + offsetAnimY, textW - 44, 24, colNombrePj, fuenteValores)
            drawText("UID " .. tostring(pj.characterID), textX, cardY + 36 + offsetAnimY, textW, 16, tocolor(200, 200, 205, 230), fuenteComunidadDesc)

            drawText("Horas", textX, cardY + 56 + offsetAnimY, colW - 8, 16, tocolor(255, 255, 255, 255), fuenteComunidadDesc)
            drawText(tostring(pj.horas or 0) .. " h", textX, cardY + 72 + offsetAnimY, colW - 8, 18, tocolor(255, 255, 255, 255), fuenteValores)

            local edadTxt = (tonumber(pj.edad) or 0) > 0 and tostring(pj.edad) .. " años" or "—"
            drawText("Edad / Genero", textX + colW, cardY + 56 + offsetAnimY, colW - 8, 16, tocolor(255, 255, 255, 255), fuenteComunidadDesc)
            drawText(edadTxt .. " · " .. generoPersonajeLabel(pj.genero), textX + colW, cardY + 72 + offsetAnimY, colW - 8, 18, tocolor(255, 255, 255, 255), fuenteValores)

            if pj.vipColocado then
                dibujarVipPillMini(cardX + cardW - 8, cardY + 10, cardW)
            end

            drawRectangle(cardX + pad, footerY + offsetAnimY, cardW - pad * 2, 1, tocolor(255, 255, 255, 28))

            if esCk then
                local hint = "Bloqueado (CK2)"
                local btnH = 22
                local btnW = math.min(cardW - pad * 2, dxGetTextWidth(hint, 1, fuenteComunidadDesc) + 28)
                local btnX = cardX + (cardW - btnW) / 2
                local btnY = footerY + math.floor((footerH - btnH) / 2)
                drawRoundedRectangle(btnX, btnY + offsetAnimY, btnW, btnH, 6, tocolor(180, 50, 50, 180))
                drawText(hint, btnX, btnY + offsetAnimY, btnW, btnH, tocolor(255, 255, 255, 255), fuenteComunidadDesc, "center", "center")
            elseif puedeCambiarPjCache then
                local hint = getUiText("pjClicParaJugar", "Clic para jugar")
                local btnH = 22
                local btnW = math.min(cardW - pad * 2, dxGetTextWidth(hint, 1, fuenteComunidadDesc) + 28)
                local btnX = cardX + (cardW - btnW) / 2
                local btnY = footerY + math.floor((footerH - btnH) / 2)
                local btnBg = hover and COL_REALS_RED_HOVER or COL_REALS_RED_DIM
                drawRoundedRectangle(btnX, btnY + offsetAnimY, btnW, btnH, 6, btnBg)
                drawText(hint, btnX, btnY + offsetAnimY, btnW, btnH, tocolor(255, 255, 255, 255), fuenteComunidadDesc, "center", "center")
            end
        else
            drawRoundedRectangle(cardX, cardY + offsetAnimY, cardW, cardH, 8, tocolor(0, 0, 0, 30))
            local vacio = getUiText("pjSinPersonaje", "Sin personaje creado")
            drawText(getUiText("pjSlotVacio", "Slot disponible"), cardX, cardY + 32 + offsetAnimY, cardW, 22, tocolor(180, 180, 185, 200), fuenteComunidadDesc, "center", "center")
            drawText(vacio, cardX, cardY + 56 + offsetAnimY, cardW, 24, tocolor(140, 140, 145, 180), fuenteComunidadDesc, "center", "center")
        end
    end
end

local function getVipInsigniaCount(tier)
    local ins = datosJugador.vipInsignias
    if type(ins) ~= "table" then
        return 0
    end
    return tonumber(ins[tier] or ins[tostring(tier)]) or 0
end

local function hasAnyVipInsignia()
    for i = 1, 4 do
        if getVipInsigniaCount(i) > 0 then
            return true
        end
    end
    return false
end

function cargarTexturasVip()
    for i, vip in ipairs(getVips()) do
        if vip.image and not isElement(vipTextures[i]) then
            vipTextures[i] = createTexture(vip.image)
        end
    end
end

local function dibujarVipEstadoBadge(x, y, w, h, label, active)
    local font = fuenteComunidadDesc
    local pillH = 22
    local pillW = math.min(w - 10, dxGetTextWidth(label, 1, font) + 16)
    local pillX = x + w - pillW - 5
    local pillY = y + h - pillH - 5
    local bg = active and tocolor(220, 20, 20, 220) or tocolor(0, 0, 0, 185)
    local fg = tocolor(255, 255, 255, active and 255 or 230)
    local rr = math.min(5 * scale, pillW * scale / 2, pillH * scale / 2)
    HelpPanel_drawRoundedRect(toScreenX(pillX), toScreenY(pillY + offsetAnimY), pillW * scale, pillH * scale, rr, bg, POST_GUI)
    drawText(label, pillX, pillY + offsetAnimY, pillW, pillH, fg, font, "center", "center")
end

local function dibujarVipsInicio()
    local vips = getVips()
    if #vips == 0 then
        return
    end

    local vipX = inicioVipColumnX()
    local anyActive = hasAnyVipInsignia()

    drawText(getUiText("tituloVips", "Membresias VIP"), vipX, INICIO_GRID.titleY + offsetAnimY, INICIO_GRID.rightW, INICIO_GRID.titleH, tocolor(255, 255, 255, 255), fuenteValores, "left", "center")

    local pulse = 1
    local glowA = 0
    if anyActive and vipEffectStart > 0 then
        local elapsed = getTickCount() - vipEffectStart
        if elapsed < 1400 then
            pulse = 1 + 0.045 * math.sin((elapsed / 1400) * math.pi)
            glowA = math.floor(50 + 50 * math.sin(elapsed / 170 * math.pi))
        end
    end

    for i, vip in ipairs(vips) do
        local tier = vip.tier or i
        local count = getVipInsigniaCount(tier)
        local isActive = count > 0
        local slotX, slotY, itemW, itemH = inicioVipRect(i)

        drawRoundedRectangle(slotX, slotY + offsetAnimY, itemW, itemH, 8, tocolor(10, 10, 12, 200))

        local imgPad = 4
        local imgX = slotX + imgPad
        local imgY = slotY + imgPad
        local imgW = itemW - imgPad * 2
        local imgH = itemH - imgPad * 2
        local drawX, drawY, drawW, drawH = imgX, imgY, imgW, imgH

        if isActive then
            drawW = imgW * pulse
            drawH = imgH * pulse
            drawX = imgX + (imgW - drawW) / 2
            drawY = imgY + (imgH - drawH) / 2
        end

        if isActive and glowA > 0 then
            dibujarVipGlowRounded(slotX - 3, slotY - 3 + offsetAnimY, itemW + 6, itemH + 6, 8, tocolor(220, 20, 20, glowA))
        end

        local tex = vipTextures[i]
        if isElement(tex) then
            local imgColor = isActive and tocolor(255, 255, 255, 255) or tocolor(215, 215, 220, 235)
            drawImageContain(drawX, drawY + offsetAnimY, drawW, drawH, tex, imgColor)
        end

        if not isActive then
            drawRoundedRectangle(slotX, slotY + offsetAnimY, itemW, itemH, 8, tocolor(0, 0, 0, 35))
            dibujarVipEstadoBadge(slotX, slotY, itemW, itemH, getUiText("vipNoAdquirido", "No adquirido"), false)
        else
            drawRectangle(slotX, slotY + offsetAnimY, 3, itemH, COL_REALS_RED)
            local badgeLabel = getUiText("vipActivo", "Activo")
            if count > 1 then
                badgeLabel = badgeLabel .. " x" .. count
            end
            dibujarVipEstadoBadge(slotX, slotY, itemW, itemH, badgeLabel, true)
        end
    end
end

local function getNormativa()
    return PanelAyudaNormativa or {}
end

local COMUNIDAD_GRID = {
    x = 522,
    y = 192,
    w = 800,
    cols = 3,
    gapX = 14,
    gapY = 12,
    cardH = 278,
    imgSize = 88,
    pad = 12,
    btnH = 32,
    imgToTitle = 6,
    titleH = 38,
    descToBtn = 6,
}

local function comunidadCardRect(index)
    local cols = COMUNIDAD_GRID.cols
    local col = (index - 1) % cols
    local row = math.floor((index - 1) / cols)
    local cardW = (COMUNIDAD_GRID.w - COMUNIDAD_GRID.gapX * (cols - 1)) / cols
    local cardX = COMUNIDAD_GRID.x + col * (cardW + COMUNIDAD_GRID.gapX)
    local cardY = COMUNIDAD_GRID.y + row * (COMUNIDAD_GRID.cardH + COMUNIDAD_GRID.gapY)
    return cardX, cardY, cardW, COMUNIDAD_GRID.cardH
end

local function comunidadCardBtnRect(cardX, cardY, cardW, cardH)
    local pad = COMUNIDAD_GRID.pad
    local btnH = COMUNIDAD_GRID.btnH
    return cardX + pad, cardY + cardH - pad - btnH, cardW - pad * 2, btnH
end

local function dibujarComunidadTarjetas(soloTextos)
    local comunidad = getComunidad()
    local imgSize = COMUNIDAD_GRID.imgSize
    local pad = COMUNIDAD_GRID.pad

    for i, item in ipairs(comunidad) do
        local cardX, cardY, cardW, cardH = comunidadCardRect(i)
        local btnX, btnY, btnW, btnH = comunidadCardBtnRect(cardX, cardY, cardW, cardH)
        local textW = cardW - pad * 2
        local titleY = cardY + pad + imgSize + COMUNIDAD_GRID.imgToTitle
        local descY = titleY + COMUNIDAD_GRID.titleH
        local descH = math.max(34, btnY - descY - COMUNIDAD_GRID.descToBtn)

        if not soloTextos then
            local hoverCard = animState == "opened" and cursorInZone(cardX, cardY + offsetAnimY, cardW, cardH)
            local cardAlpha = hoverCard and 175 or 130
            drawRoundedRectangle(cardX, cardY + offsetAnimY, cardW, cardH, 12, tocolor(20, 20, 22, cardAlpha))

            local texComunidad = comunidadTextures[i]
            if isElement(texComunidad) then
                local imgX = cardX + (cardW - imgSize) / 2
                drawImage(imgX, cardY + pad + offsetAnimY, imgSize, imgSize, texComunidad)
            end

            local hoverBtn = animState == "opened" and cursorInZone(btnX, btnY + offsetAnimY, btnW, btnH)
            local colorDiscordBtn = hoverBtn and COL_REALS_RED_HOVER or COL_REALS_RED_DIM
            drawRoundedRectangle(btnX, btnY + offsetAnimY, btnW, btnH, 8, colorDiscordBtn)
        else
            drawTextWrapped(item.title or "", cardX + pad, titleY + offsetAnimY, textW, COMUNIDAD_GRID.titleH + 6, tocolor(255, 255, 255, 255), fuenteComunidadTitulo, "center", "top")
            drawTextWrapped(item.description or "", cardX + pad, descY + offsetAnimY, textW, descH, tocolor(180, 180, 185, 255), fuenteComunidadDesc, "center", "top")
            drawText(getUiText("botonDiscord", "Copiar Discord"), btnX, btnY + offsetAnimY, btnW, btnH, tocolor(255, 255, 255, 255), fuenteComunidadDesc, "center", "center")
        end
    end
end

local COMANDOS_GRID = {
    x = 522,
    y = 210,
    w = 800,
    cols = 2,
    gapX = 16,
    gapY = 14,
    cardH = 110,
    pad = 14,
    badge = 82,
}

local function drawPanelRounded(x, y, w, h, radius, color)
    local rr = math.min(radius * scale, w * scale / 2, h * scale / 2)
    HelpPanel_drawRoundedRect(toScreenX(x), toScreenY(y), w * scale, h * scale, rr, color, POST_GUI)
end

local function comandosCardRect(index)
    local cols = COMANDOS_GRID.cols
    local col = (index - 1) % cols
    local row = math.floor((index - 1) / cols)
    local cardW = (COMANDOS_GRID.w - COMANDOS_GRID.gapX * (cols - 1)) / cols
    local cardX = COMANDOS_GRID.x + col * (cardW + COMANDOS_GRID.gapX)
    local cardY = COMANDOS_GRID.y + row * (COMANDOS_GRID.cardH + COMANDOS_GRID.gapY)
    return cardX, cardY, cardW, COMANDOS_GRID.cardH
end

local function dibujarComandosGrid(soloTextos)
    local items = getComandos()
    local cols = COMANDOS_GRID.cols
    local rows = math.max(1, math.ceil(#items / cols))
    local scroll = getScrollActivo()
    local totalHeight = rows * COMANDOS_GRID.cardH + (rows - 1) * COMANDOS_GRID.gapY
    local maxScroll = math.max(0, totalHeight - (CONTENT_BOTTOM - COMANDOS_GRID.y))
    clampScrollForSection(4, maxScroll)

    local pad = COMANDOS_GRID.pad
    local badge = COMANDOS_GRID.badge

    for i, item in ipairs(items) do
        local cardX, cardY, cardW, cardH = comandosCardRect(i)
        cardY = cardY - scroll
        if isVisibleInContentArea(cardY, cardH) then
            local badgeY = cardY + (cardH - badge) / 2
            local textX = cardX + pad + badge + 14
            local textW = cardW - pad * 2 - badge - 14
            local hoverCard = animState == "opened" and cursorInZone(cardX, cardY + offsetAnimY, cardW, cardH)

            if not soloTextos then
                -- Tarjeta con esquinas nitidas (SVG) y barra de acento roja
                local cardBg = hoverCard and tocolor(24, 24, 28, 230) or tocolor(15, 15, 18, 205)
                drawPanelRounded(cardX, cardY + offsetAnimY, cardW, cardH, 10, cardBg)
                drawPanelRounded(cardX, cardY + offsetAnimY, 5, cardH, 3, hoverCard and COL_REALS_RED_HOVER or COL_REALS_RED)
                -- Insignia del comando
                drawPanelRounded(cardX + pad, badgeY + offsetAnimY, badge, badge, 10, hoverCard and COL_REALS_RED_HOVER or COL_REALS_RED_DIM)
                if isElement(iconComandos) then
                    drawImage(cardX + pad + (badge - 30) / 2, badgeY + 12 + offsetAnimY, 30, 30, iconComandos)
                end
            else
                -- Texto de la insignia (nombre del comando)
                drawText(item.command or "", cardX + pad, badgeY + badge - 30 + offsetAnimY, badge, 24, tocolor(255, 255, 255, 255), fuenteComunidadTitulo, "center", "center")
                -- Titulo y descripcion
                drawText(item.title or "", textX, cardY + 22 + offsetAnimY, textW, 24, tocolor(255, 255, 255, 255), fuenteValores)
                drawTextWrapped(item.description or "", textX, cardY + 48 + offsetAnimY, textW, cardH - 60, tocolor(200, 200, 205, 255), fuenteNormBody, "left", "top")
                -- Pista de copiar
                local hintColor = hoverCard and COL_REALS_RED_HOVER or tocolor(120, 120, 125, 255)
                drawText("Clic para copiar", textX, cardY + cardH - 24 + offsetAnimY, textW, 18, hintColor, fuenteComunidadDesc, "left", "center")
            end
        end
    end
end

--[[ ============================== NORMATIVA ============================== ]]

local NORMATIVA = {
    areaX = 522,
    catY = 200,
    areaW = 800,
    catCols = 4,
    catItemH = 34,
    catGapX = 8,
    catGapY = 8,
    headerH = 48,
    detPad = 18,
}

local function normativaCategoryRows()
    local n = #getNormativa()
    if n == 0 then
        return 0
    end
    return math.ceil(n / NORMATIVA.catCols)
end

local function normativaCategoriesHeight()
    local rows = normativaCategoryRows()
    if rows == 0 then
        return 0
    end
    return rows * NORMATIVA.catItemH + (rows - 1) * NORMATIVA.catGapY
end

local function normativaDetailTop()
    return NORMATIVA.catY + normativaCategoriesHeight() + 12
end

local function normativaCatRect(index)
    local cols = NORMATIVA.catCols
    local col = (index - 1) % cols
    local row = math.floor((index - 1) / cols)
    local catW = (NORMATIVA.areaW - NORMATIVA.catGapX * (cols - 1)) / cols
    local x = NORMATIVA.areaX + col * (catW + NORMATIVA.catGapX)
    local y = NORMATIVA.catY + row * (NORMATIVA.catItemH + NORMATIVA.catGapY)
    return x, y, catW, NORMATIVA.catItemH
end

local function normativaChipLabel(cat)
    return cat.chip or cat.short or cat.title or ""
end

-- Divide un texto en lineas segun el ancho disponible (en unidades base) y la fuente.
local function normativaWrap(text, maxWidthBase, font)
    local maxPx = maxWidthBase * scale
    local lines = {}
    local cur = ""
    for word in tostring(text):gmatch("%S+") do
        local test = cur == "" and word or (cur .. " " .. word)
        if cur ~= "" and dxGetTextWidth(test, 1, font) > maxPx then
            lines[#lines + 1] = cur
            cur = word
        else
            cur = test
        end
    end
    if cur ~= "" then
        lines[#lines + 1] = cur
    end
    if #lines == 0 then
        lines[1] = ""
    end
    return lines
end

-- Construye (y cachea) la lista de lineas a dibujar para una seccion.
local function getNormativaLayout(index)
    local cached = normativaLineCache[index]
    if cached then
        return cached.items, cached.total
    end

    local cat = getNormativa()[index]
    if not cat then
        return {}, 0
    end

    local bodyH = dxGetFontHeight(1, fuenteNormBody) / scale
    local headH = dxGetFontHeight(1, fuenteNormItem) / scale
    local items = {}
    local y = 0

    for _, blk in ipairs(cat.blocks or {}) do
        if blk.t == "h" then
            y = y + 14
            for _, ln in ipairs(normativaWrap(blk.s, NORMATIVA.areaW - NORMATIVA.detPad * 2, fuenteNormItem)) do
                items[#items + 1] = { kind = "h", text = ln, y = y }
                y = y + headH + 2
            end
            y = y + 8
        elseif blk.t == "li" then
            local lns = normativaWrap(blk.s, NORMATIVA.areaW - NORMATIVA.detPad - 34, fuenteNormBody)
            for j, ln in ipairs(lns) do
                items[#items + 1] = { kind = (j == 1) and "li" or "libody", text = ln, y = y }
                y = y + bodyH + 2
            end
            y = y + 8
        else
            for _, ln in ipairs(normativaWrap(blk.s, NORMATIVA.areaW - NORMATIVA.detPad * 2, fuenteNormBody)) do
                items[#items + 1] = { kind = "p", text = ln, y = y }
                y = y + bodyH + 2
            end
            y = y + 8
        end
    end

    normativaLineCache[index] = { items = items, total = y }
    return items, y
end

local function dibujarNormativa(soloTextos)
    local cats = getNormativa()
    if #cats == 0 then
        return
    end

    if normativaActiva < 1 or normativaActiva > #cats then
        normativaActiva = 1
    end

    local detTop = normativaDetailTop()
    local detH = CONTENT_BOTTOM - detTop

    -- Chips de categorias (grid 4 columnas)
    for i, cat in ipairs(cats) do
        local cx, cy, cw, ch = normativaCatRect(i)
        if isVisibleInContentArea(cy, ch) then
            local active = (i == normativaActiva)
            local hover = animState == "opened" and cursorInZone(cx, cy + offsetAnimY, cw, ch)

            if not soloTextos then
                local bg
                if active then
                    bg = COL_REALS_RED
                elseif hover then
                    bg = tocolor(34, 34, 38, 235)
                else
                    bg = tocolor(18, 18, 22, 200)
                end
                drawPanelRounded(cx, cy + offsetAnimY, cw, ch, 7, bg)
            else
                local txtColor = active and tocolor(255, 255, 255, 255) or (hover and tocolor(240, 240, 245, 255) or tocolor(185, 185, 190, 255))
                drawTextWrapped(normativaChipLabel(cat), cx + 6, cy + offsetAnimY, cw - 12, ch, txtColor, fuenteNormItem, "center", "center")
            end
        end
    end

    -- Panel de detalle a ancho completo
    if not soloTextos then
        drawPanelRounded(NORMATIVA.areaX, detTop + offsetAnimY, NORMATIVA.areaW, detH, 10, tocolor(12, 12, 15, 210))
        drawPanelRounded(NORMATIVA.areaX, detTop + offsetAnimY, NORMATIVA.areaW, NORMATIVA.headerH, 10, tocolor(22, 22, 26, 235))
        drawRectangle(NORMATIVA.areaX, detTop + NORMATIVA.headerH - 2 + offsetAnimY, NORMATIVA.areaW, 2, COL_REALS_RED)
        return
    end

    local cat = cats[normativaActiva]
    if not cat then
        return
    end

    drawText(cat.title or "", NORMATIVA.areaX + NORMATIVA.detPad, detTop + offsetAnimY, NORMATIVA.areaW - NORMATIVA.detPad * 2 - 60, NORMATIVA.headerH, tocolor(255, 255, 255, 255), fuenteNormTitulo, "left", "center")
    drawText(normativaActiva .. " / " .. #cats, NORMATIVA.areaX + NORMATIVA.areaW - NORMATIVA.detPad - 50, detTop + offsetAnimY, 50, NORMATIVA.headerH, tocolor(140, 140, 145, 255), fuenteComunidadDesc, "right", "center")

    local items, total = getNormativaLayout(normativaActiva)
    local contentTop = detTop + NORMATIVA.headerH + 12
    local contentBottom = CONTENT_BOTTOM - 14
    local visibleH = contentBottom - contentTop
    local maxScroll = math.max(0, total - visibleH)
    scrollY[6] = math.max(0, math.min(maxScroll, scrollY[6] or 0))
    local scroll = scrollY[6]
    local textW = NORMATIVA.areaW - NORMATIVA.detPad * 2

    for _, it in ipairs(items) do
        local ly = contentTop + it.y - scroll
        if ly >= contentTop - 4 and ly < contentBottom then
            if it.kind == "h" then
                drawText(it.text, NORMATIVA.areaX + NORMATIVA.detPad, ly + offsetAnimY, textW, 24, COL_REALS_RED, fuenteNormItem, "left", "top")
            elseif it.kind == "li" then
                drawText("•", NORMATIVA.areaX + NORMATIVA.detPad, ly + offsetAnimY, 12, 22, COL_REALS_RED, fuenteNormBody, "left", "top")
                drawText(it.text, NORMATIVA.areaX + NORMATIVA.detPad + 16, ly + offsetAnimY, textW - 16, 22, tocolor(225, 225, 230, 255), fuenteNormBody, "left", "top")
            elseif it.kind == "libody" then
                drawText(it.text, NORMATIVA.areaX + NORMATIVA.detPad + 16, ly + offsetAnimY, textW - 16, 22, tocolor(225, 225, 230, 255), fuenteNormBody, "left", "top")
            else
                drawText(it.text, NORMATIVA.areaX + NORMATIVA.detPad, ly + offsetAnimY, textW, 22, tocolor(205, 205, 210, 255), fuenteNormBody, "left", "top")
            end
        end
    end

    if maxScroll > 0 then
        local trackX = NORMATIVA.areaX + NORMATIVA.areaW - 10
        drawPanelRounded(trackX, contentTop + offsetAnimY, 4, visibleH, 2, tocolor(255, 255, 255, 25))
        local thumbH = math.max(36, visibleH * (visibleH / total))
        local thumbY = contentTop + (visibleH - thumbH) * (scroll / maxScroll)
        drawPanelRounded(trackX, thumbY + offsetAnimY, 4, thumbH, 2, COL_REALS_RED)
    end
end

local MENU_BTNS = {
    { y = 155, label = "Inicio" },
    { y = 227, labelKey = "seccionUbicaciones", fallback = "Ubicaciones" },
    { y = 299, labelKey = "seccionAtajos", fallback = "Atajos" },
    { y = 371, labelKey = "seccionComandos", fallback = "Comandos" },
    { y = 443, labelKey = "seccionComunidad", fallback = "Comunidad" },
    { y = 515, label = "Normativa" },
    { y = 587, labelKey = "seccionGraficos", fallback = "Gráficos" },
    { y = 659, labelKey = "seccionRadar", fallback = "Radar" },
    { y = 731, labelKey = "seccionMiras", fallback = "Miras" },
    { y = 803, labelKey = "seccionInventario", fallback = "Inventario" },
    { y = 875, labelKey = "seccionChat", fallback = "Chat" },
    { y = 947, labelKey = "seccionCamuflaje", fallback = "Tienda" },
}

local function rebuildTeclasBindingMap()
    teclasBindingMap = KeyboardLayout_buildBindingMap(getTeclas())
end

local function actualizarLayoutTeclado()
    if not keyboardLayoutDirty and #keyboardKeys > 0 then
        return
    end
    keyboardKeys = KeyboardLayout_compute(KB_AREA.x, KB_AREA.y, KB_AREA.w, KB_AREA.h, 0.8)
    keyboardLayoutDirty = false
end

local function dibujarTeclaKey(key, bgColor, textColor)
    local rx = toScreenX(key.x)
    local ry = toScreenY(key.y + offsetAnimY)
    local rw = key.w * scale
    local rh = key.h * scale
    local rr = math.min(6 * scale, rw / 2, rh / 2)
    HelpPanel_drawRoundedRect(rx, ry, rw, rh, rr, bgColor, POST_GUI)

    if key.label and key.label ~= "" then
        drawText(key.label, key.x, key.y + offsetAnimY, key.w, key.h, textColor, fuenteTecla, "center", "center")
    end
end

local function computeAtajosPanelGeometry()
    -- bottom real del teclado
    local kbBottom = KB_AREA.y
    for _, key in ipairs(keyboardKeys) do
        kbBottom = math.max(kbBottom, key.y + key.h)
    end

    local panelX = KB_AREA.x
    local panelW = KB_AREA.w
    local panelY = kbBottom + 18
    local panelH = CONTENT_BOTTOM - panelY

    if panelH < 120 then
        return nil
    end

    local infoY = panelY + 52
    local infoH = 54
    local listY = infoY + infoH + 12
    local listH = panelY + panelH - listY - 14
    local items = getTeclas()

    -- columnas automáticas (2 o 3) para soportar 28-30 atajos
    local cols = (#items >= 18) and 3 or 2
    -- Alto suficiente para 2 líneas (título + descripción)
    local rowH = 44

    return {
        panelX = panelX,
        panelY = panelY,
        panelW = panelW,
        panelH = panelH,
        infoY = infoY,
        infoH = infoH,
        listY = listY,
        listH = listH,
        cols = cols,
        rowH = rowH,
        items = items,
    }
end

local function obtenerHoverTeclado()
    if animState ~= "opened" or seccionActiva ~= 3 then
        return nil
    end
    for _, key in ipairs(keyboardKeys) do
        if cursorInZone(key.x, key.y + offsetAnimY, key.w, key.h) then
            return key
        end
    end
    return nil
end

local function dibujarLayoutTeclado()
    actualizarLayoutTeclado()
    keyboardHoverKey = obtenerHoverTeclado()

    for _, key in ipairs(keyboardKeys) do
        local binding = teclasBindingMap[key.id]
        local hovered = keyboardHoverKey and keyboardHoverKey.id == key.id
        local bgColor = KB_COLOR_DEFAULT
        local textColor = KB_TEXT_DEFAULT

        if binding then
            bgColor = hovered and KB_COLOR_HOVER or KB_COLOR_ACTIVE
            textColor = KB_TEXT_ACTIVE
        end

        dibujarTeclaKey(key, bgColor, textColor)
    end

    -- Panel inferior: información + lista de atajos configurados
    do
        local geo = computeAtajosPanelGeometry()
        if not geo then
            return
        end

        local panelX, panelY, panelW, panelH = geo.panelX, geo.panelY, geo.panelW, geo.panelH
        HelpPanel_drawRoundedRect(toScreenX(panelX), toScreenY(panelY + offsetAnimY), panelW * scale, panelH * scale, 12 * scale, tocolor(12, 12, 14, 205), POST_GUI)
        HelpPanel_drawRoundedRect(toScreenX(panelX), toScreenY(panelY + offsetAnimY), panelW * scale, 44 * scale, 12 * scale, tocolor(22, 22, 26, 235), POST_GUI)
        drawRectangle(panelX, panelY + 42 + offsetAnimY, panelW, 2, COL_REALS_RED)

        drawText("Atajos configurados", panelX + 16, panelY + 8 + offsetAnimY, panelW - 32, 24, tocolor(255, 255, 255, 255), fuenteValores, "left", "top")

        local selectedBinding = keyboardHoverKey and teclasBindingMap[keyboardHoverKey.id] or nil
        local infoY, infoH = geo.infoY, geo.infoH

        -- Bloque compacto “tecla seleccionada”
        do
            local boxX = panelX + 16
            local boxW = panelW - 32
            HelpPanel_drawRoundedRect(toScreenX(boxX), toScreenY(infoY + offsetAnimY), boxW * scale, infoH * scale, 10 * scale, tocolor(18, 18, 22, 235), POST_GUI)
            drawRectangle(boxX, infoY + offsetAnimY, 4, infoH, COL_REALS_RED)

            if selectedBinding then
                local keyLabel = (selectedBinding.key or ""):upper()
                local title = (selectedBinding.title or "")
                local desc = (selectedBinding.description or "")
                drawText(keyLabel, boxX + 14, infoY + 8 + offsetAnimY, 90, 20, tocolor(255, 255, 255, 255), fuenteValores, "left", "top")
                drawText(title, boxX + 110, infoY + 8 + offsetAnimY, boxW - 124, 20, tocolor(255, 255, 255, 255), fuenteValores, "left", "top")
                drawText(desc, boxX + 110, infoY + 28 + offsetAnimY, boxW - 124, 20, tocolor(200, 200, 205, 255), fuente1, "left", "top")
            else
                drawText("Tip: pasa el cursor por una tecla resaltada en rojo.", boxX + 14, infoY + 10 + offsetAnimY, boxW - 28, 22, tocolor(200, 200, 205, 255), fuente1, "left", "top")
                drawText("La rueda del mouse hace scroll en la lista.", boxX + 14, infoY + 30 + offsetAnimY, boxW - 28, 22, tocolor(160, 160, 165, 255), fuente1, "left", "top")
            end
        end

        -- Lista multi-columna con scroll interno (tomada de config.lua)
        local listY, listH, items = geo.listY, geo.listH, geo.items
        if listH >= 70 and #items > 0 then
            local cols = geo.cols
            local colGap = 12
            local colW = (panelW - 32 - colGap * (cols - 1)) / cols
            local rowH = geo.rowH

            local totalRows = math.ceil(#items / cols)
            local totalH = totalRows * rowH
            local maxScroll = math.max(0, totalH - listH)
            atajosListScroll = math.max(0, math.min(maxScroll, atajosListScroll or 0))

            local scroll = atajosListScroll or 0
            local visibleTop = listY
            local visibleBottom = listY + listH

            for idx, item in ipairs(items) do
                local row = math.floor((idx - 1) / cols)
                local col = (idx - 1) % cols
                local x = panelX + 16 + col * (colW + colGap)
                local y = listY + row * rowH - scroll

                if y + (rowH - 6) > visibleTop and y < visibleBottom then
                    local active = selectedBinding and selectedBinding == item
                    local bg = active and tocolor(26, 26, 30, 245) or tocolor(16, 16, 19, 190)
                    HelpPanel_drawRoundedRect(toScreenX(x), toScreenY(y + offsetAnimY), colW * scale, (rowH - 6) * scale, 10 * scale, bg, POST_GUI)
                    if active then
                        drawRectangle(x, y + offsetAnimY, 4, rowH - 6, COL_REALS_RED)
                    end

                    local keyStr = (item.key or ""):upper()
                    local title = item.title or ""
                    local desc = item.description or ""
                    -- padding vertical más pegado para evitar “hueco” arriba
                    drawText(keyStr, x + 10, y + 3 + offsetAnimY, 76, 18, tocolor(255, 255, 255, 255), fuenteValores, "left", "top")
                    drawText(title, x + 86, y + 3 + offsetAnimY, colW - 96, 18, tocolor(235, 235, 240, 255), fuenteValores, "left", "top")
                    drawText(desc, x + 86, y + 19 + offsetAnimY, colW - 96, 18, tocolor(170, 170, 175, 255), fuente1, "left", "top")
                end
            end

            -- scrollbar sutil
            if maxScroll > 0 then
                local trackX = panelX + panelW - 10
                drawPanelRounded(trackX, listY + offsetAnimY, 4, listH, 2, tocolor(255, 255, 255, 25))
                local thumbH = math.max(34, listH * (listH / totalH))
                local thumbY = listY + (listH - thumbH) * (scroll / maxScroll)
                drawPanelRounded(trackX, thumbY + offsetAnimY, 4, thumbH, 2, COL_REALS_RED)
            end
        end
    end
end

local function dibujarTooltipTeclado()
    if not keyboardHoverKey then
        return
    end
    local binding = teclasBindingMap[keyboardHoverKey.id]
    if not binding then
        return
    end

    local title = binding.title or ""
    local desc = binding.description or ""
    local padding = 12
    local maxW = 280
    local titleW = dxGetTextWidth(title, 1, fuenteValores)
    local descW = dxGetTextWidth(desc, 1, fuente1)
    local boxW = math.min(maxW, math.max(titleW, descW) + padding * 2)
    local boxH = 58 + padding

    local key = keyboardHoverKey
    local boxX = key.x + key.w / 2 - boxW / 2
    local boxY = key.y + offsetAnimY - boxH - 10

    if boxX < KB_AREA.x then
        boxX = KB_AREA.x
    elseif boxX + boxW > KB_AREA.x + KB_AREA.w then
        boxX = KB_AREA.x + KB_AREA.w - boxW
    end
    if boxY < KB_AREA.y then
        boxY = key.y + offsetAnimY + key.h + 10
    end

    local tipRx = toScreenX(boxX)
    local tipRy = toScreenY(boxY)
    local tipRw = boxW * scale
    local tipRh = boxH * scale
    HelpPanel_drawRoundedRect(tipRx, tipRy, tipRw, tipRh, 8 * scale, tocolor(18, 18, 22, 245), POST_GUI)
    drawRectangle(boxX, boxY, 4, boxH, KB_COLOR_HOVER)
    drawText(title, boxX + padding + 4, boxY + 8, boxW - padding - 4, 22, tocolor(255, 255, 255, 255), fuenteValores)
    drawText(desc, boxX + padding + 4, boxY + 30, boxW - padding - 4, 24, tocolor(200, 200, 200, 255), fuente1, "left", "top")
end

function drawImage(x, y, w, h, tex, color, rot)
    if not isElement(tex) then
        return
    end
    dxDrawImage(toScreenX(x), toScreenY(y), w * scale, h * scale, tex, rot or 0, 0, 0, color or tocolor(255, 255, 255, 255), POST_GUI)
end

local function drawImageSectionDesign(x, y, w, h, tex, u, v, uw, uh, color)
    if not isElement(tex) or w < 1 or h < 1 or uw < 1 or uh < 1 then
        return
    end
    dxDrawImageSection(toScreenX(x), toScreenY(y), w * scale, h * scale, u, v, uw, uh, tex, 0, 0, 0, color or tocolor(255, 255, 255, 255), POST_GUI)
end

local function drawImageWithHole(x, y, w, h, tex, hole, color)
    if not hole then
        drawImage(x, y, w, h, tex, color)
        return
    end
    if not isElement(tex) then
        return
    end
    local tw, th = dxGetMaterialSize(tex)
    if not tw or not th or tw <= 0 or th <= 0 then
        drawImage(x, y, w, h, tex, color)
        return
    end
    local hx1 = math.max(x, hole.x)
    local hy1 = math.max(y, hole.y)
    local hx2 = math.min(x + w, hole.x + hole.w)
    local hy2 = math.min(y + h, hole.y + hole.h)
    if hx2 <= hx1 or hy2 <= hy1 then
        drawImage(x, y, w, h, tex, color)
        return
    end
    local function blit(dx, dy, dw, dh)
        if dw < 1 or dh < 1 then
            return
        end
        drawImageSectionDesign(dx, dy, dw, dh, tex, ((dx - x) / w) * tw, ((dy - y) / h) * th, (dw / w) * tw, (dh / h) * th, color)
    end
    blit(x, y, w, hy1 - y)
    blit(x, hy2, w, (y + h) - hy2)
    blit(x, hy1, hx1 - x, hy2 - hy1)
    blit(hx2, hy1, (x + w) - hx2, hy2 - hy1)
end

local function fillScreenWithHole(color, hole)
    if not hole then
        dxDrawRectangle(0, 0, sx, sy, color, POST_GUI)
        return
    end
    local hx = toScreenX(hole.x)
    local hy = toScreenY(hole.y)
    local hw = hole.w * scale
    local hh = hole.h * scale
    if hy > 0 then
        dxDrawRectangle(0, 0, sx, hy, color, POST_GUI)
    end
    if hy + hh < sy then
        dxDrawRectangle(0, hy + hh, sx, sy - (hy + hh), color, POST_GUI)
    end
    if hx > 0 then
        dxDrawRectangle(0, hy, hx, hh, color, POST_GUI)
    end
    if hx + hw < sx then
        dxDrawRectangle(hx + hw, hy, sx - (hx + hw), hh, color, POST_GUI)
    end
end

function drawImageContain(x, y, w, h, tex, color, rot)
    if not isElement(tex) then
        return
    end
    local tw, th = dxGetMaterialSize(tex)
    if not tw or not th or tw <= 0 or th <= 0 then
        drawImage(x, y, w, h, tex, color, rot)
        return
    end
    local s = math.min(w / tw, h / th)
    local dw = tw * s
    local dh = th * s
    local dx = x + (w - dw) / 2
    local dy = y + (h - dh) / 2
    drawImage(dx, dy, dw, dh, tex, color, rot)
end

function drawText(text, x, y, w, h, color, font, alignX, alignY)
    if not text or text == "" then
        return
    end
    local sx1, sy1 = toScreenX(x), toScreenY(y)
    local sx2, sy2 = toScreenX(x + w), toScreenY(y + h)
    local col = color or tocolor(255, 255, 255, 255)
    font = font or "default-bold"
    alignX = alignX or "left"
    alignY = alignY or "top"
    dxDrawText(text, sx1 + 1, sy1 + 1, sx2 + 1, sy2 + 1, tocolor(0, 0, 0, 220), 1, font, alignX, alignY, true, false, POST_GUI)
    dxDrawText(text, sx1, sy1, sx2, sy2, col, 1, font, alignX, alignY, true, false, POST_GUI)
end

function drawTextWrapped(text, x, y, w, h, color, font, alignX, alignY)
    if not text or text == "" then
        return
    end
    local sx1, sy1 = toScreenX(x), toScreenY(y)
    local sx2, sy2 = toScreenX(x + w), toScreenY(y + h)
    local col = color or tocolor(255, 255, 255, 255)
    font = font or "default-bold"
    alignX = alignX or "left"
    alignY = alignY or "top"
    dxDrawText(text, sx1 + 1, sy1 + 1, sx2 + 1, sy2 + 1, tocolor(0, 0, 0, 180), 1, font, alignX, alignY, true, true, POST_GUI)
    dxDrawText(text, sx1, sy1, sx2, sy2, col, 1, font, alignX, alignY, true, true, POST_GUI)
end

function drawRectangle(x, y, w, h, color, postGUI)
    dxDrawRectangle(toScreenX(x), toScreenY(y), w * scale, h * scale, color, postGUI == nil and POST_GUI or postGUI)
end

function drawRoundedRectangle(x, y, w, h, radius, color)
    local r = radius * scale
    local rx = toScreenX(x)
    local ry = toScreenY(y)
    local rw = w * scale
    local rh = h * scale
    dxDrawRectangle(rx + r, ry, rw - r * 2, rh, color, POST_GUI)
    dxDrawRectangle(rx, ry + r, r, rh - r * 2, color, POST_GUI)
    dxDrawRectangle(rx + rw - r, ry + r, r, rh - r * 2, color, POST_GUI)
    dxDrawCircle(rx + r, ry + r, r, 180, 270, color, color, ROUND_SEGMENTS, 1, POST_GUI)
    dxDrawCircle(rx + rw - r, ry + r, r, 270, 360, color, color, ROUND_SEGMENTS, 1, POST_GUI)
    dxDrawCircle(rx + r, ry + rh - r, r, 90, 180, color, color, ROUND_SEGMENTS, 1, POST_GUI)
    dxDrawCircle(rx + rw - r, ry + rh - r, r, 0, 90, color, color, ROUND_SEGMENTS, 1, POST_GUI)
end

function cursorInZone(x, y, w, h)
    if not isCursorShowing() then
        return false
    end
    local cx, cy = getCursorPosition()
    if not cx then
        return false
    end
    cx, cy = cx * sx, cy * sy
    local rx = toScreenX(x)
    local ry = toScreenY(y)
    local rw = w * scale
    local rh = h * scale
    return cx >= rx and cx <= rx + rw and cy >= ry and cy <= ry + rh
end

function getCursorDesignX()
    if not isCursorShowing() then
        return nil
    end
    local cx = select(1, getCursorPosition())
    if not cx then
        return nil
    end
    ensureScreenMetrics()
    return (cx * sx - offsetX) / scale
end

function createFont(path, size, fontScale)
    local scaledSize = math.max(1, math.floor(size * (fontScale or scale) + 0.5))
    return dxCreateFont(path, scaledSize) or "default"
end

function createTexture(path)
    if not path or path == "" then
        return false
    end
    return dxCreateTexture(path, "dxt5", false, "clamp")
end

function cargarTexturasUbicaciones()
    for i, ubicacion in ipairs(getUbicaciones()) do
        if ubicacion.image and not isElement(ubicacionTextures[i]) then
            ubicacionTextures[i] = createTexture(ubicacion.image)
        end
    end
end

function cargarTexturasComunidad()
    for i, item in ipairs(getComunidad()) do
        if item.image and not isElement(comunidadTextures[i]) then
            comunidadTextures[i] = createTexture(item.image)
        end
    end
end

local setGpsRender

local function refreshGpsTarget()
    gpsTarget = nil
    if isElement(gpsMarker) then
        local mx, my, mz = getElementPosition(gpsMarker)
        gpsTarget = { mx, my, mz + 0.15 }
    end
    gpsTargetTick = getTickCount()
end

local function drawUbicacionGpsLine()
    if PanelAyudaPerf and PanelAyudaPerf.shouldRun and not PanelAyudaPerf.shouldRun("panel_ayuda.gps_line", 2) then
        return
    end

    if not isElement(gpsMarker) then
        return
    end

    local now = getTickCount()
    if not gpsTarget or now - gpsTargetTick >= GPS_TARGET_MS then
        refreshGpsTarget()
    end

    local target = gpsTarget
    if not target then
        return
    end

    local vx, vy, vz
    local veh = getPedOccupiedVehicle(localPlayer)
    if isElement(veh) then
        vx, vy, vz = getElementPosition(veh)
    else
        vx, vy, vz = getElementPosition(localPlayer)
    end

    dxDrawLine3D(vx, vy, vz + 0.25, target[1], target[2], target[3], GPS_COLOR_LINE, 2.2)
end

setGpsRender = function(enabled)
    enabled = enabled == true
    if gpsRender == enabled then
        return
    end
    gpsRender = enabled
    if enabled then
        refreshGpsTarget()
        addEventHandler("onClientRender", root, drawUbicacionGpsLine)
    else
        gpsTarget = nil
        removeEventHandler("onClientRender", root, drawUbicacionGpsLine)
    end
end

local function limpiarGpsUbicacion(notifyArrival)
    if isElement(gpsMarker) then
        destroyElement(gpsMarker)
    end
    gpsMarker = nil
    if isElement(gpsBlip) then
        destroyElement(gpsBlip)
    end
    gpsBlip = nil
    gpsUbicacionIndex = nil
    if gpsCheckTimer and isTimer(gpsCheckTimer) then
        killTimer(gpsCheckTimer)
    end
    gpsCheckTimer = nil
    setGpsRender(false)
    if notifyArrival then
        exports.crp_notify:AddSuccess(
            getUiText("seccionUbicaciones", "Ubicaciones"),
            getUiText("gpsLlegada", "Has llegado al destino.")
        )
    end
end

function startGpsCheck()
    if gpsCheckTimer and isTimer(gpsCheckTimer) then
        return
    end
    gpsCheckTimer = setTimer(comprobarDistanciaGPS, 1000, 0)
end

function stopGpsCheck()
    if gpsCheckTimer and isTimer(gpsCheckTimer) then
        killTimer(gpsCheckTimer)
    end
    gpsCheckTimer = nil
end

function comprobarDistanciaGPS()
    if not isElement(gpsMarker) then
        limpiarGpsUbicacion(false)
        return
    end
    local px, py, pz = getElementPosition(localPlayer)
    local mx, my, mz = getElementPosition(gpsMarker)
    if getDistanceBetweenPoints3D(px, py, pz, mx, my, mz) <= 5 then
        limpiarGpsUbicacion(true)
    end
end

local function actualizarHoverStates()
    if animState ~= "opened" then
        hoverStates = {}
        return
    end

    local tick = getTickCount()
    if tick - lastHoverUpdate < HOVER_UPDATE_MS then
        return
    end
    lastHoverUpdate = tick

    for i, btn in ipairs(MENU_BTNS) do
        hoverStates[i] = cursorInZone(36, btn.y, 290, 50)
    end
end

local function isUbicacionGpsActiva(index)
    return isElement(gpsMarker) and gpsUbicacionIndex == index
end

function marcarUbicacionGPS(ubicacion, index)
    if not ubicacion or not ubicacion.x or not ubicacion.y or not ubicacion.z then
        return
    end
    limpiarGpsUbicacion(false)

    gpsBlip = createBlip(ubicacion.x, ubicacion.y, ubicacion.z, 41, 2, GPS_COLOR_R, GPS_COLOR_G, GPS_COLOR_B, 255, 0, 99999)
    gpsMarker = createMarker(ubicacion.x, ubicacion.y, ubicacion.z - 1, "cylinder", 2.0, GPS_COLOR_R, GPS_COLOR_G, GPS_COLOR_B, 150)
    gpsUbicacionIndex = index
    setGpsRender(true)
    startGpsCheck()

    exports.crp_notify:AddSuccess(
        getUiText("seccionUbicaciones", "Ubicaciones"),
        getUiText("gpsMarcado", "GPS marcado: ") .. tostring(ubicacion.title or "")
    )
    toggleHelp()
end

function quitarUbicacionGPS()
    if not isElement(gpsMarker) then
        return
    end
    limpiarGpsUbicacion(false)
    exports.crp_notify:AddSuccess(
        getUiText("seccionUbicaciones", "Ubicaciones"),
        getUiText("gpsQuitado", "GPS eliminado.")
    )
end

local function actualizarAnimacionPanel()
    local tick = getTickCount()
    local progreso = (tick - animStart) / duracionAnim
    if progreso > 1 then
        progreso = 1
    end

    local ease = 1 - (1 - progreso) * (1 - progreso)

    if animState == "opening" then
        offsetAnimY = -BASE_H * (1 - ease)
        if progreso >= 1 then
            animState = "opened"
            offsetAnimY = 0
        end
    elseif animState == "closing" then
        offsetAnimY = -BASE_H * ease
        if progreso >= 1 then
            animState = "closed"
            visible = false
            overlaySuspended = false
            removeEventHandler("onClientRender", root, renderizarPanel)
            removeEventHandler("onClientClick", root, detectarClicks)
            removeEventHandler("onClientCursorMove", root, onHelpCursorMove)
            unbindKey("mouse_wheel_up", "down", manejarScrollPanel)
            unbindKey("mouse_wheel_down", "down", manejarScrollPanel)
            removeEventHandler("onClientKey", root, onHelpClientKey)
            restoreChatAfterHelp()
            -- Refuerzo: el preview del radar no debe quedar activo tras el F1
            if RadarSection and RadarSection.onPanelClosedFully then
                RadarSection.onPanelClosedFully()
            end
            if CamuflajeSection and CamuflajeSection.onPanelClose then
                CamuflajeSection.onPanelClose()
            end
            return false
        end
    elseif animState == "opened" then
        offsetAnimY = 0
    elseif animState == "closed" then
        return false
    end

    return true, ease
end

function renderizarPanel()
    ensureScreenMetrics()

    if overlaySuspended then
        return
    end

    if PanelAyudaPerf and PanelAyudaPerf.shouldRun and not PanelAyudaPerf.shouldRun("panel_ayuda.main", 1) then
        return
    end

    local continuar, ease = actualizarAnimacionPanel()
    if not continuar then
        return
    end

    local alphaFondo = 120
    if animState == "opening" then
        alphaFondo = 120 * ease
    elseif animState == "closing" then
        alphaFondo = 120 * (1 - ease)
    end

    local overlayHole = nil
    if seccionActiva == 12 and animState == "opened" and CamuflajeSection and CamuflajeSection.getPreviewHole then
        local hx, hy, hw, hh = CamuflajeSection.getPreviewHole()
        if hx and hw and hh and hw > 8 and hh > 8 then
            overlayHole = { x = hx, y = hy + offsetAnimY, w = hw, h = hh }
        end
    end

    fillScreenWithHole(tocolor(0, 0, 0, alphaFondo), overlayHole)
    drawImageWithHole(498, 137 + offsetAnimY, 924, 771, logo, overlayHole, tocolor(255, 255, 255, 20))
    drawImageWithHole(0, 0 + offsetAnimY, BASE_W, BASE_H, effect, overlayHole)
    drawImageWithHole(0, 0 + offsetAnimY, BASE_W, BASE_H, backLight, overlayHole)

    actualizarHoverStates()

    for i, btn in ipairs(MENU_BTNS) do
        local colorBtn = (seccionActiva == i or hoverStates[i]) and tocolor(255, 255, 255, 255) or tocolor(255, 255, 255, 150)
        drawImage(36, btn.y + offsetAnimY, 290, 50, buttonList, colorBtn)
    end

    drawImage(50, 159 + offsetAnimY, 40, 40, home)
    drawImage(47, 232 + offsetAnimY, 40, 40, jobIconTexture)
    drawImage(47, 304 + offsetAnimY, 40, 40, iconAtajos)
    drawImage(47, 376 + offsetAnimY, 40, 40, iconComandos)
    if PanelMenuIcons.comunidad and isElement(PanelMenuIcons.comunidad) then
        drawImage(47, 448 + offsetAnimY, 40, 40, PanelMenuIcons.comunidad)
    end
    drawImage(47, 520 + offsetAnimY, 40, 40, reglas)
    if PanelMenuIcons.graficos and isElement(PanelMenuIcons.graficos) then
        drawImage(47, 591 + offsetAnimY, 40, 40, PanelMenuIcons.graficos)
    end
    if PanelMenuIcons.radar and isElement(PanelMenuIcons.radar) then
        drawImage(47, 663 + offsetAnimY, 40, 40, PanelMenuIcons.radar)
    end
    if PanelMenuIcons.miras and isElement(PanelMenuIcons.miras) then
        drawImage(47, 735 + offsetAnimY, 40, 40, PanelMenuIcons.miras)
    end
    if PanelMenuIcons.inventario and isElement(PanelMenuIcons.inventario) then
        drawImage(47, 807 + offsetAnimY, 40, 40, PanelMenuIcons.inventario)
    end
    if PanelMenuIcons.chat and isElement(PanelMenuIcons.chat) then
        drawImage(47, 879 + offsetAnimY, 40, 40, PanelMenuIcons.chat)
    end
    if PanelMenuIcons.camuflaje and isElement(PanelMenuIcons.camuflaje) then
        drawImage(47, 951 + offsetAnimY, 40, 40, PanelMenuIcons.camuflaje)
    end

    if seccionActiva == 1 then
        local pad = INICIO_GRID.cardPad
        local av = INICIO_GRID.avatarSize
        local px1, card1Y, cw, ch1 = inicioPerfilRect(1)
        local px2, card2Y, _, ch2 = inicioPerfilRect(2)
        drawImage(px1, card1Y + offsetAnimY, cw, ch1, box)
        local texturaMostrar = avatarDiscord or avatar
        local avY = card1Y + (ch1 - av) / 2
        if shaderCirculo and texturaMostrar then
            dxSetShaderValue(shaderCirculo, "gTexture", texturaMostrar)
            drawImage(px1 + pad, avY + offsetAnimY, av, av, shaderCirculo)
        else
            drawImage(px1 + pad, avY + offsetAnimY, av, av, texturaMostrar)
        end
        drawImage(px2, card2Y + offsetAnimY, cw, ch2, box1)
        dibujarVipsInicio()
        dibujarOtrosPersonajes()

    elseif seccionActiva == 2 then
        local gridX = 522
        local gridY = 210
        local gridW = 800
        local cols = 2
        local gapX = 18
        local gapY = 18
        local cardH = 150
        local cardW = (gridW - gapX * (cols - 1)) / cols
        local ICON_BOX = 80
        local ICON_PAD = 8
        local CARD_PAD = 18
        local BTN_H = 34

        local function cardRect(i)
            local col = (i - 1) % cols
            local row = math.floor((i - 1) / cols)
            return gridX + col * (cardW + gapX), gridY + row * (cardH + gapY), cardW, cardH
        end

        local scroll = getScrollActivo()
        local ubicaciones = getUbicaciones()
        local rows = math.ceil(#ubicaciones / cols)
        local totalHeight = rows * cardH + math.max(0, rows - 1) * gapY
        local maxScroll = math.max(0, totalHeight - (CONTENT_BOTTOM - gridY))
        clampScrollForSection(2, maxScroll)

        for i, ubicacion in ipairs(ubicaciones) do
            local cardX, cardY, w, h = cardRect(i)
            cardY = cardY - scroll
            if isVisibleInContentArea(cardY, h) then
                local hoverCard = animState == "opened" and cursorInZone(cardX, cardY + offsetAnimY, w, h)
                local cardAlpha = hoverCard and 160 or 120
                drawRoundedRectangle(cardX, cardY + offsetAnimY, w, h, 14, tocolor(20, 20, 22, cardAlpha))

                local texUbicacion = ubicacionTextures[i]
                if isElement(texUbicacion) then
                    local iconX = cardX + CARD_PAD
                    local iconY = cardY + 14
                    local iconBox = ICON_BOX
                    -- Contenedor uniforme para que ningún icono “se pierda”
                    drawRoundedRectangle(iconX, iconY + offsetAnimY, iconBox, iconBox, 16, tocolor(255, 255, 255, 10))
                    drawImageContain(iconX + ICON_PAD, iconY + ICON_PAD + offsetAnimY, iconBox - ICON_PAD * 2, iconBox - ICON_PAD * 2, texUbicacion, tocolor(255, 255, 255, 255))
                end

                local btnX = cardX + CARD_PAD
                local btnY = cardY + h - 12 - BTN_H
                local btnW = w - CARD_PAD * 2
                local btnH = BTN_H
                local hoverBtn = animState == "opened" and cursorInZone(btnX, btnY + offsetAnimY, btnW, btnH)
                local colorJobBtn = hoverBtn and COL_REALS_RED_HOVER or COL_REALS_RED_DIM
                drawRoundedRectangle(btnX, btnY + offsetAnimY, btnW, btnH, 9, colorJobBtn)
            end
        end

    elseif seccionActiva == 3 then
        dibujarLayoutTeclado()

    elseif seccionActiva == 4 then
        dibujarComandosGrid(false)

    elseif seccionActiva == 5 then
        dibujarComunidadTarjetas(false)

    elseif seccionActiva == 6 then
        dibujarNormativa(false)
    end

    local tituloParte1 = "PANEL DE AYUDA | COLOMBIA "
    local tituloParte2 = "REALS"
    drawText(tituloParte1, 36, 21 + offsetAnimY, 864, 76, tocolor(255, 255, 255, 255), fuente2)
    local tituloX = toScreenX(36)
    local tituloY = toScreenY(21 + offsetAnimY)
    local anchoParte1 = dxGetTextWidth(tituloParte1, 1, fuente2)
    dxDrawText(tituloParte2, tituloX + anchoParte1, tituloY, tituloX + anchoParte1 + 300 * scale, tituloY + 76 * scale, COL_REALS_RED, 1, fuente2, "left", "top", true, false, POST_GUI)

    for i, btn in ipairs(MENU_BTNS) do
        local label = btn.label or getUiText(btn.labelKey, btn.fallback)
        local textX = (btn.labelKey == "seccionUbicaciones" and 112)
            or (btn.labelKey == "seccionAtajos" and 120)
            or (btn.labelKey == "seccionComandos" and 107)
            or (btn.labelKey == "seccionComunidad" and 107)
            or (btn.label == "Normativa" and 107)
            or (btn.labelKey == "seccionGraficos" and 107)
            or (btn.labelKey == "seccionRadar" and 120)
            or (btn.labelKey == "seccionMiras" and 130)
            or (btn.labelKey == "seccionInventario" and 107)
            or (btn.labelKey == "seccionChat" and 130)
            or (btn.labelKey == "seccionCamuflaje" and 100)
            or 154
        drawText(label, textX, btn.y + 6 + offsetAnimY, 180, 43, tocolor(255, 255, 255, 255), fuente3)
    end

    if seccionActiva == 1 then
        dibujarInicioPerfilTextos()

    elseif seccionActiva == 2 then
        drawText(getUiText("tituloUbicaciones", "Ubicaciones Importantes"), 522, 154 + offsetAnimY, 500, 40, tocolor(255, 255, 255, 255), fuente3)

        local gridX = 522
        local gridY = 210
        local gridW = 800
        local cols = 2
        local gapX = 18
        local gapY = 18
        local cardH = 150
        local cardW = (gridW - gapX * (cols - 1)) / cols
        local ICON_BOX = 80
        local CARD_PAD = 18
        local BTN_H = 34
        local function cardRect(i)
            local col = (i - 1) % cols
            local row = math.floor((i - 1) / cols)
            return gridX + col * (cardW + gapX), gridY + row * (cardH + gapY), cardW, cardH
        end
        local scroll = getScrollActivo()

        for i, ubicacion in ipairs(getUbicaciones()) do
            local cardX, cardY, w, h = cardRect(i)
            cardY = cardY - scroll
            if isVisibleInContentArea(cardY, h) then
                local textX = cardX + CARD_PAD + ICON_BOX + 14
                local textW = w - (textX - cardX) - CARD_PAD
                -- Título con wrap (evita cortes tipo "PRACTICAR (LICENCI.)")
                drawTextWrapped((ubicacion.title or ""), textX, cardY + 16 + offsetAnimY, textW, 30, tocolor(255, 255, 255, 255), fuenteValores, "left", "top")
                drawTextWrapped((ubicacion.description or ""), textX, cardY + 40 + offsetAnimY, textW, 36, tocolor(200, 200, 200, 255), fuente1, "left", "top")

                local btnX = cardX + CARD_PAD
                local btnY = cardY + h - 12 - BTN_H
                local btnW = w - CARD_PAD * 2
                local btnH = BTN_H
                local gpsActivo = isUbicacionGpsActiva(i)
                local btnLabel = gpsActivo
                    and getUiText("gpsQuitar", "QUITAR GPS")
                    or getUiText("gpsMarcar", "MARCAR GPS")
                drawText(btnLabel, btnX, btnY + offsetAnimY, btnW, btnH, tocolor(255, 255, 255, 255), fuenteValores, "center", "center")
            end
        end

    elseif seccionActiva == 3 then
        dibujarTooltipTeclado()

    elseif seccionActiva == 4 then
        drawText(getUiText("tituloComandos", "Comandos utiles"), 522, 154 + offsetAnimY, 800, 40, tocolor(255, 255, 255, 255), fuente3)
        dibujarComandosGrid(true)

    elseif seccionActiva == 5 then
        drawText(getUiText("tituloComunidad", "Nuestra Comunidad"), 522, 154 + offsetAnimY, 500, 40, tocolor(255, 255, 255, 255), fuente3)
        dibujarComunidadTarjetas(true)

    elseif seccionActiva == 6 then
        drawText(getUiText("tituloNormativa", "Normativa del Servidor"), 522, 154 + offsetAnimY, 500, 40, tocolor(255, 255, 255, 255), fuente3)
        dibujarNormativa(true)
    elseif seccionActiva == 7 then
        AntilagSection.draw()
    elseif seccionActiva == 8 then
        RadarSection.draw()
    elseif seccionActiva == 9 then
        MirasSection.draw()
    elseif seccionActiva == 10 then
        InventarioSection.draw()
    elseif seccionActiva == 11 then
        ChatSection.draw()
    elseif seccionActiva == 12 then
        CamuflajeSection.draw()
    end

    if confirmCambioPj.activo then
        dibujarConfirmCambioModal()
    end
end

function detectarClicks(boton, estado)
    if overlaySuspended then
        return
    end
    if animState ~= "opened" or boton ~= "left" or estado ~= "down" then
        return
    end

    if confirmCambioPj.activo then
        manejarClickConfirmCambio()
        return
    end

    for i, btn in ipairs(MENU_BTNS) do
        if cursorInZone(36, btn.y, 290, 50) then
            local prevSection = seccionActiva
            seccionActiva = i
            if RadarSection then
                if i == 8 then
                    RadarSection.onEnter()
                elseif prevSection == 8 and i ~= 8 then
                    RadarSection.onLeave()
                end
            end
            if CamuflajeSection then
                if i == 12 then
                    CamuflajeSection.onEnter()
                elseif prevSection == 12 and i ~= 12 then
                    CamuflajeSection.onLeave()
                end
            end
            if i == 3 then
                keyboardLayoutDirty = true
            elseif i == 7 and AntilagSection then
                AntilagSection.refresh()
            elseif i == 8 and RadarSection then
                RadarSection.refresh()
            elseif i == 9 and MirasSection then
                MirasSection.refresh()
            elseif i == 10 and InventarioSection then
                InventarioSection.refresh()
            elseif i == 11 and ChatSection then
                ChatSection.refresh()
            elseif i == 12 and CamuflajeSection then
                CamuflajeSection.refresh()
            end
            break
        end
    end

    if seccionActiva == 1 then
        local otros = getOtrosPersonajes()
        for slot = 1, 2 do
            local pj = otros[slot]
            if pj and pj.characterID and inicioOtrosHover[slot] then
                local cardX, cardY, cardW, cardH = inicioOtrosRect(slot)
                if cursorInZone(cardX, cardY + offsetAnimY, cardW, cardH) then
                    abrirConfirmCambioPj(pj)
                    break
                end
            end
        end
    elseif seccionActiva == 2 then
        local gridX = 522
        local gridY = 210
        local gridW = 800
        local cols = 2
        local gapX = 18
        local gapY = 18
        local cardH = 150
        local cardW = (gridW - gapX * (cols - 1)) / cols
        local ICON_BOX = 80
        local CARD_PAD = 18
        local BTN_H = 34
        local function cardRect(i)
            local col = (i - 1) % cols
            local row = math.floor((i - 1) / cols)
            return gridX + col * (cardW + gapX), gridY + row * (cardH + gapY), cardW, cardH
        end
        local scroll = scrollY[2] or 0
        for i, ubicacion in ipairs(getUbicaciones()) do
            local cardX, cardY, w, h = cardRect(i)
            cardY = cardY - scroll
            local btnX = cardX + CARD_PAD
            local btnY = cardY + h - 12 - BTN_H
            local btnW = w - CARD_PAD * 2
            local btnH = BTN_H
            if isVisibleInContentArea(cardY, h) and cursorInZone(btnX, btnY + offsetAnimY, btnW, btnH) then
                if isUbicacionGpsActiva(i) then
                    quitarUbicacionGPS()
                else
                    marcarUbicacionGPS(ubicacion, i)
                end
            end
        end
    elseif seccionActiva == 5 then
        for i, item in ipairs(getComunidad()) do
            local cardX, cardY, cardW, cardH = comunidadCardRect(i)
            local btnX, btnY, btnW, btnH = comunidadCardBtnRect(cardX, cardY, cardW, cardH)
            if cursorInZone(btnX, btnY + offsetAnimY, btnW, btnH) then
                if item.discord and item.discord ~= "" then
                    setClipboard(item.discord)
                    exports.crp_notify:AddSuccess(
                        getUiText("seccionComunidad", "Comunidad"),
                        getUiText("discordCopiado", "Enlace de Discord copiado al portapapeles.")
                    )
                end
                break
            end
        end
    elseif seccionActiva == 4 then
        local scroll = scrollY[4] or 0
        for i, item in ipairs(getComandos()) do
            local cardX, cardY, cardW, cardH = comandosCardRect(i)
            cardY = cardY - scroll
            if isVisibleInContentArea(cardY, cardH) and cursorInZone(cardX, cardY + offsetAnimY, cardW, cardH) then
                if item.command and item.command ~= "" then
                    setClipboard(item.command)
                    exports.crp_notify:AddSuccess(
                        getUiText("seccionComandos", "Comandos"),
                        getUiText("comandoCopiado", "Comando copiado: ") .. tostring(item.command)
                    )
                end
                break
            end
        end
    elseif seccionActiva == 6 then
        for i in ipairs(getNormativa()) do
            local cx, cy, cw, ch = normativaCatRect(i)
            if isVisibleInContentArea(cy, ch) and cursorInZone(cx, cy + offsetAnimY, cw, ch) then
                normativaActiva = i
                scrollY[6] = 0
                normativaLineCache = {}
                break
            end
        end
    elseif seccionActiva == 7 then
        AntilagSection.click()
    elseif seccionActiva == 8 then
        RadarSection.click()
    elseif seccionActiva == 9 then
        MirasSection.click()
    elseif seccionActiva == 10 then
        InventarioSection.click()
    elseif seccionActiva == 11 then
        ChatSection.click()
    elseif seccionActiva == 12 then
        CamuflajeSection.click()
    end
end

function onHelpCursorMove()
    lastHoverUpdate = 0
    if seccionActiva == 11 and ChatSection and ChatSection.updateDrag then
        ChatSection.updateDrag()
    end
end

function manejarScrollPanel(key, press)
    if overlaySuspended then
        return
    end
    if not press or animState ~= "opened" or not visible then
        return
    end

    local delta = 0
    if key == "mouse_wheel_up" then
        delta = -60
    elseif key == "mouse_wheel_down" then
        delta = 60
    else
        return
    end

    -- Atajos: scroll interno en el listado inferior (si el cursor está sobre el panel)
    if seccionActiva == 3 then
        local geo = computeAtajosPanelGeometry()
        if geo then
            local px, py, pw, ph = geo.panelX, geo.panelY, geo.panelW, geo.panelH
            if cursorInZone(px, py + offsetAnimY, pw, ph) then
                atajosListScroll = (atajosListScroll or 0) + delta
                return
            end
        end
        return
    end

    -- Normativa: scroll solo en el panel de contenido
    if seccionActiva == 6 then
        local detTop = normativaDetailTop()
        if cursorInZone(NORMATIVA.areaX, detTop, NORMATIVA.areaW, CONTENT_BOTTOM - detTop) then
            scrollY[6] = (scrollY[6] or 0) + delta
        end
        return
    end

    if seccionActiva == 7 and AntilagSection.scrollBy(delta) then
        return
    end
    if seccionActiva == 8 and RadarSection.scrollBy(delta) then
        return
    end
    if seccionActiva == 9 and MirasSection.scrollBy(delta) then
        return
    end
    if seccionActiva == 10 and InventarioSection.scrollBy(delta) then
        return
    end
    if seccionActiva == 12 and CamuflajeSection and CamuflajeSection.scrollBy(delta) then
        return
    end
    -- Chat (11): scroll vía onClientKey (onHelpClientKey); bindKey a veces no recibe la rueda

    -- Secciones sin scroll (Inicio, Atajos, Comunidad)
    if seccionActiva < 2 or seccionActiva == 3 or seccionActiva == 5 or seccionActiva >= 7 then
        return
    end

    scrollY[seccionActiva] = (scrollY[seccionActiva] or 0) + delta
end

-- Backup fiable para la sección Chat (misma razón que crp_chat: bindKey + cursor)
function onHelpClientKey(button, press)
    if not press or not visible or animState ~= "opened" then
        return
    end
    if button ~= "mouse_wheel_up" and button ~= "mouse_wheel_down" then
        return
    end
    if seccionActiva == 11 and ChatSection and ChatSection.scrollBy then
        local delta = (button == "mouse_wheel_up") and -70 or 70
        ChatSection.scrollBy(delta)
        return
    end
    if seccionActiva == 12 and CamuflajeSection and CamuflajeSection.scrollBy then
        local delta = (button == "mouse_wheel_up") and -70 or 70
        CamuflajeSection.scrollBy(delta)
        return
    end
end

function toggleHelp()
    if animState == "opening" or animState == "closing" then
        return
    end
    if not visible then
        visible = true
        animState = "opening"
        animStart = getTickCount()
        seccionActiva = 1
        for i = 1, #scrollY do
            scrollY[i] = 0
        end
        normativaActiva = 1
        scrollY[6] = 0
        atajosListScroll = 0
        vipEffectStart = getTickCount()
        showCursor(true)
        showChat(false)
        if not datosCargados then
            datosJugador = {
                nombre = "Cargando...",
                horas = "Cargando...",
                creacion = "Cargando...",
                conexion = "Cargando...",
                uid = "Cargando...",
                vipColocado = false,
                vipInsignias = { [1] = 0, [2] = 0, [3] = 0, [4] = 0 },
                otrosPersonajes = {},
                edad = 0,
                genero = 0,
                facciones = {},
            }
        end
        -- Evitar spam SQL/eventos al abrir/cerrar F1 seguido (Network Trouble)
        local now = getTickCount()
        local DATOS_COOLDOWN_MS = 20000
        if not datosCargados or (now - (lastDatosRequestTick or 0)) >= DATOS_COOLDOWN_MS then
            lastDatosRequestTick = now
            triggerServerEvent("help:obtenerDatos", localPlayer)
        end
        updateScreenMetrics()
        if RadarSection and RadarSection.onPanelOpen then
            RadarSection.onPanelOpen()
        end
        addEventHandler("onClientRender", root, renderizarPanel, true, RENDER_PRIORITY)
        addEventHandler("onClientClick", root, detectarClicks, true, RENDER_PRIORITY)
        addEventHandler("onClientCursorMove", root, onHelpCursorMove)
        bindKey("mouse_wheel_up", "down", manejarScrollPanel)
        bindKey("mouse_wheel_down", "down", manejarScrollPanel)
        addEventHandler("onClientKey", root, onHelpClientKey)
    else
        animState = "closing"
        animStart = getTickCount()
        showCursor(false)
        restoreChatAfterHelp()
        if RadarSection and RadarSection.onPanelClose then
            RadarSection.onPanelClose()
        end
        if CamuflajeSection and CamuflajeSection.onPanelClose then
            CamuflajeSection.onPanelClose()
        end
        unbindKey("mouse_wheel_up", "down", manejarScrollPanel)
        unbindKey("mouse_wheel_down", "down", manejarScrollPanel)
        removeEventHandler("onClientKey", root, onHelpClientKey)
    end
end
bindKey("F1", "down", toggleHelp)

local function avatarClientPath(userID, urlHash)
    return "@panelayuda_avatar_" .. tostring(userID) .. "_" .. tostring(urlHash) .. ".png"
end

local function loadAvatarFromClientDisk(userID, urlHash)
    if not userID or not urlHash or urlHash == "" then
        return nil
    end
    local path = avatarClientPath(userID, urlHash)
    if not fileExists(path) then
        return nil
    end
    local tex = dxCreateTexture(path, "argb", false, "clamp")
    if isElement(tex) then
        return tex
    end
    return nil
end

local function saveAvatarToClientDisk(userID, urlHash, raw)
    if not userID or not urlHash or urlHash == "" or not raw or #raw == 0 then
        return nil
    end
    local path = avatarClientPath(userID, urlHash)
    if fileExists(path) then
        fileDelete(path)
    end
    local f = fileCreate(path)
    if not f then
        return nil
    end
    fileWrite(f, raw)
    fileClose(f)
    return path
end

local function aplicarAvatarRaw(raw, userID, urlHash)
    if isElement(avatarDiscord) then
        destroyElement(avatarDiscord)
        avatarDiscord = nil
    end

    if userID and urlHash and urlHash ~= "" then
        if raw and #raw > 0 then
            local path = saveAvatarToClientDisk(userID, urlHash, raw)
            if path then
                avatarDiscord = dxCreateTexture(path, "argb", false, "clamp")
                if isElement(avatarDiscord) then
                    return true
                end
            end
        else
            avatarDiscord = loadAvatarFromClientDisk(userID, urlHash)
            if isElement(avatarDiscord) then
                return true
            end
        end
    end

    if raw and #raw > 0 then
        local archivo = fileCreate("avatar_temp.png")
        if archivo then
            fileWrite(archivo, raw)
            fileClose(archivo)
            avatarDiscord = dxCreateTexture("avatar_temp.png", "argb", false, "clamp")
            fileDelete("avatar_temp.png")
            return isElement(avatarDiscord)
        end
    end
    return false
end

function recibirDatosF1(datos)
    if not datos then
        return
    end

    if datos.avatarOnly then
        aplicarAvatarRaw(datos.avatarRaw, datos.avatarUserID, datos.avatarUrlHash)
        return
    end

    datosJugador = datos
    datosCargados = true

    local hasAvatar = false
    if datos.avatarUserID and datos.avatarUrlHash and datos.avatarUrlHash ~= "" then
        hasAvatar = aplicarAvatarRaw(nil, datos.avatarUserID, datos.avatarUrlHash)
        if not hasAvatar then
            -- Pedir PNG solo si no está en disco local (evita Network Trouble)
            triggerServerEvent("help:pedirAvatar", localPlayer)
        end
    else
        aplicarAvatarRaw(nil)
    end
end
addEvent("help:recibirDatos", true)
addEventHandler("help:recibirDatos", root, recibirDatosF1)

function iniciarHelp()
    updateScreenMetrics()
    recrearFuentes()

    effect = createTexture("assets/UI/effect.png")
    buttonList = createTexture("assets/UI/Button_List.png", "dxt5")
    backLight = createTexture("assets/UI/backgroundLight.png", "dxt5")
    home = createTexture("assets/UI/home.png", "dxt5")
    reglas = createTexture("assets/UI/reglas.png", "dxt5")
    iconAtajos = createTexture("assets/UI/atajos.png", "dxt5")
    iconComandos = createTexture("assets/UI/command.png", "dxt5")
    box = createTexture("assets/UI/box.png", "dxt5")
    box1 = createTexture("assets/UI/box.png", "dxt5")
    avatar = createTexture("assets/UI/avatar.png", "dxt5")
    logo = createTexture("assets/UI/logo.png", "dxt5")
    shaderCirculo = dxCreateShader(shaderCode)
    rebuildTeclasBindingMap()
    keyboardLayoutDirty = true
    restoreChatAfterHelp()

    setTimer(function()
        bgIconTexture = createTexture("assets/UI/bg_icon.png", "dxt5")
        jobIconTexture = createTexture("assets/UI/jobicons.png", "dxt5")
        cargarTexturasUbicaciones()
        cargarTexturasComunidad()
        cargarTexturasVip()
        PanelMenuIcons_load()

        local sectionHelpers = {
            getOffsetAnimY = function() return offsetAnimY end,
            getAnimState = function() return animState end,
            cursorInZone = cursorInZone,
            drawText = drawText,
            drawPanelRounded = drawPanelRounded,
            getFuenteValores = function() return fuenteValores end,
            getFuente1 = function() return fuente1 end,
            getFuente3 = function() return fuente3 end,
            getCursorDesignXY = getCursorDesignX,
            drawImage = drawImage,
            drawImageContain = drawImageContain,
            toScreenX = toScreenX,
            toScreenY = toScreenY,
            getScale = function()
                ensureScreenMetrics()
                return scale
            end,
            drawSectionTitle = function(iconKey, text, x, y, w, h, font)
                local iconSize = 34
                local gap = 12
                local tex = PanelMenuIcons_get and PanelMenuIcons_get(iconKey)
                local textX = x
                if tex and isElement(tex) then
                    drawImage(x, y + (h - iconSize) * 0.5 + offsetAnimY, iconSize, iconSize, tex, tocolor(255, 255, 255, 235))
                    textX = x + iconSize + gap
                end
                drawText(text, textX, y, w - (textX - x), h, tocolor(255, 255, 255, 255), font or fuente3, "left", "center")
            end,
            COL_REALS_RED = COL_REALS_RED,
            COL_REALS_RED_HOVER = COL_REALS_RED_HOVER,
            COL_REALS_RED_DIM = COL_REALS_RED_DIM,
        }
        if AntilagSection then AntilagSection.init(sectionHelpers) end
        if RadarSection then RadarSection.init(sectionHelpers) end
        if MirasSection then MirasSection.init(sectionHelpers) end
        if InventarioSection then InventarioSection.init(sectionHelpers) end
        if ChatSection then ChatSection.init(sectionHelpers) end
        if CamuflajeSection then CamuflajeSection.init(sectionHelpers) end
    end, 100, 1)
end

local function detenerHelp()
    limpiarGpsUbicacion(false)
    detenerCuentaRegresivaCambioPj()
    cerrarConfirmCambioPj()
    if InventarioSection and InventarioSection.destroyPreviewTextures then
        InventarioSection.destroyPreviewTextures()
    end
    if RadarSection and RadarSection.onPanelClose then
        RadarSection.onPanelClose()
    end
    if CamuflajeSection and CamuflajeSection.onPanelClose then
        CamuflajeSection.onPanelClose()
    end
    if visible then
        visible = false
        animState = "closed"
        overlaySuspended = false
        showCursor(false)
        restoreChatAfterHelp()
        removeEventHandler("onClientRender", root, renderizarPanel)
        removeEventHandler("onClientClick", root, detectarClicks)
        removeEventHandler("onClientCursorMove", root, onHelpCursorMove)
        unbindKey("mouse_wheel_up", "down", manejarScrollPanel)
        unbindKey("mouse_wheel_down", "down", manejarScrollPanel)
        removeEventHandler("onClientKey", root, onHelpClientKey)
    end
end

function onHelpScreenSizeChange()
    markMetricsDirty()
    updateScreenMetrics()
    recrearFuentes()
end

function isHelpPanelOpen()
    return visible and animState ~= "closed"
end

addEvent("PanelAyuda:suspendOverlay", true)
addEventHandler("PanelAyuda:suspendOverlay", resourceRoot, function(suspended)
    overlaySuspended = suspended == true
end)

addEventHandler("onClientResourceStart", resourceRoot, iniciarHelp)
addEventHandler("onClientResourceStop", resourceRoot, detenerHelp)
addEventHandler("onClientRestore", root, onHelpScreenSizeChange)
