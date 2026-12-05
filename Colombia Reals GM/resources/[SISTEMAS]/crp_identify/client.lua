local visible = false
local fuenteTitulo
local fuenteSubtitulo
local fuenteBotones
local fuenteTexto
local iconHuella
local texBotonNormal
local texBotonHover
local texBotonFotoNormal
local texBotonFotoHover
local nombrePersonaje = ""
local apellidoPersonaje = ""
local fechaPersonaje = ""
local dniPersonaje = ""
local pantallaAncho, pantallaAlto = guiGetScreenSize()
local factorX = pantallaAncho / 1920
local factorY = pantallaAlto / 1080
local escalaGlobal = math.max(0.45, math.min(1.15, math.min(factorX, factorY)))
local screenSource
local estadoFoto = 0
local tiempoRestante = 5
local timerCuenta
local tiempoInicioAnimation = 0
local cadenaFotoBase64 = ""
local capturarFoto = false
local elementoBotonRealizar
local elementoBotonFoto

local svgBtnNormalStr = [[
<svg xmlns="http://www.w3.org/2000/svg" width="240" height="38">
  <defs>
    <linearGradient id="btnN" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#CC0000"/>
      <stop offset="100%" stop-color="#880000"/>
    </linearGradient>
  </defs>
  <rect x="0" y="0" width="240" height="38" rx="8" ry="8" fill="url(#btnN)"/>
</svg>
]]

local svgBtnHoverStr = [[
<svg xmlns="http://www.w3.org/2000/svg" width="240" height="38">
  <defs>
    <linearGradient id="btnH" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#FF2222"/>
      <stop offset="100%" stop-color="#AA0000"/>
    </linearGradient>
    <filter id="glow">
      <feGaussianBlur stdDeviation="2" result="blur"/>
      <feMerge><feMergeNode in="blur"/><feMergeNode in="SourceGraphic"/></feMerge>
    </filter>
  </defs>
  <rect x="1" y="1" width="238" height="36" rx="8" ry="8" fill="url(#btnH)" filter="url(#glow)"/>
</svg>
]]

local svgBtnFotoNormalStr = [[
<svg xmlns="http://www.w3.org/2000/svg" width="145" height="34">
  <defs>
    <linearGradient id="btnFN" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#BB0000"/>
      <stop offset="100%" stop-color="#770000"/>
    </linearGradient>
  </defs>
  <rect x="0" y="0" width="145" height="34" rx="8" ry="8" fill="url(#btnFN)"/>
</svg>
]]

local svgBtnFotoHoverStr = [[
<svg xmlns="http://www.w3.org/2000/svg" width="145" height="34">
  <defs>
    <linearGradient id="btnFH" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#EE2222"/>
      <stop offset="100%" stop-color="#990000"/>
    </linearGradient>
    <filter id="glowF">
      <feGaussianBlur stdDeviation="2" result="blur"/>
      <feMerge><feMergeNode in="blur"/><feMergeNode in="SourceGraphic"/></feMerge>
    </filter>
  </defs>
  <rect x="1" y="1" width="143" height="32" rx="8" ry="8" fill="url(#btnFH)" filter="url(#glowF)"/>
</svg>
]]

function obtenerEscala(valor)
    if not valor then return 0 end
    return math.max(1, math.floor(valor * escalaGlobal + 0.5))
end

function obtenerEscalaX(valor)
    if not valor then return 0 end
    return valor * factorX
end

function obtenerEscalaY(valor)
    if not valor then return 0 end
    return valor * factorY
end

function cerrarPanel()
    if not visible then return end
    if estadoFoto == 1 then return end
    visible = false
    showCursor(false)
    removeEventHandler("onClientRender", root, renderizarPanel)
    removeEventHandler("onClientClick", root, clickPanel)
    unbindKey("backspace", "down", cerrarPanel)
    if isElement(elementoBotonRealizar) then
        dxDestroyButton(elementoBotonRealizar)
        elementoBotonRealizar = nil
    end
    if isElement(elementoBotonFoto) then
        dxDestroyButton(elementoBotonFoto)
        elementoBotonFoto = nil
    end
    estadoFoto = 0
    cadenaFotoBase64 = ""
    capturarFoto = false
end

function abrirPanel(nombre, apellido, fecha, dni)
    if visible then
        cerrarPanel()
        return
    end
    if estadoFoto == 1 then return end
    nombrePersonaje = nombre
    apellidoPersonaje = apellido
    fechaPersonaje = fecha
    dniPersonaje = tostring(dni)
    visible = true
    showCursor(true)
    tiempoInicioAnimation = getTickCount()
    
    local xBotonFoto = obtenerEscalaX(1115)
    local yBotonFoto = obtenerEscalaY(580)
    local wBotonFoto = obtenerEscalaX(145)
    local hBotonFoto = obtenerEscalaY(34)
    
    local xBotonRealizar = obtenerEscalaX(840)
    local yBotonRealizar = obtenerEscalaY(672)
    local wBotonRealizar = obtenerEscalaX(240)
    local hBotonRealizar = obtenerEscalaY(38)
    local tamTexto = obtenerEscala(1.1)
    
    elementoBotonFoto = dxCreateButton(xBotonFoto, yBotonFoto, wBotonFoto, hBotonFoto, "Realizar Foto", tocolor(255, 255, 255, 255), tamTexto, false)
    elementoBotonRealizar = dxCreateButton(xBotonRealizar, yBotonRealizar, wBotonRealizar, hBotonRealizar, "Realizar Identificacion", tocolor(255, 255, 255, 255), tamTexto, false)
    
    addEventHandler("onClientRender", root, renderizarPanel)
    addEventHandler("onClientClick", root, clickPanel)
    bindKey("backspace", "down", cerrarPanel)
end
addEvent("abrirPanelIdentificacion", true)
addEventHandler("abrirPanelIdentificacion", localPlayer, abrirPanel)

function iniciarFoto()
    if estadoFoto == 1 then return end
    estadoFoto = 1
    capturarFoto = false
    tiempoRestante = 5
    setElementFrozen(localPlayer, true)
    local px, py, pz = getElementPosition(localPlayer)
    local _, _, rz = getElementRotation(localPlayer)
    local tx, ty, tz = px, py, pz + 0.6
    local hx, hy, hz = getPedBonePosition(localPlayer, 8)
    if hx then
        tx, ty, tz = hx, hy, hz
    end
    local rad = math.rad(rz)
    local vx = -math.sin(rad)
    local vy = math.cos(rad)
    local camX = tx + vx * 0.65
    local camY = ty + vy * 0.65
    local camZ = tz + 0.05
    setCameraMatrix(camX, camY, camZ, tx, ty, tz)
    setPedLookAt(localPlayer, camX, camY, camZ, 10000)
    timerCuenta = setTimer(function()
        tiempoRestante = tiempoRestante - 1
        if tiempoRestante == 0 then
            if isTimer(timerCuenta) then killTimer(timerCuenta) end
            capturarFoto = true
        end
    end, 1000, 5)
end

function clickPanel(boton, estado)
    if estadoFoto == 1 then return end
    if boton ~= "left" or estado ~= "down" then return end
    
    local xBotonRealizar = obtenerEscalaX(840)
    local yBotonRealizar = obtenerEscalaY(672)
    local wBotonRealizar = obtenerEscalaX(240)
    local hBotonRealizar = obtenerEscalaY(38)
    if isMouseInPosition(xBotonRealizar, yBotonRealizar, wBotonRealizar, hBotonRealizar) then
        if estadoFoto == 2 then
            triggerLatentServerEvent("darDniPersonaje", 300000, false, localPlayer, cadenaFotoBase64)
            cerrarPanel()
        else
            exports.crp_notify:AddWarning("Identificacion", "Debes tomarte la foto primero.")
        end
        return
    end
    
    local xBotonFoto = obtenerEscalaX(1115)
    local yBotonFoto = obtenerEscalaY(580)
    local wBotonFoto = obtenerEscalaX(145)
    local hBotonFoto = obtenerEscalaY(34)
    if isMouseInPosition(xBotonFoto, yBotonFoto, wBotonFoto, hBotonFoto) then
        iniciarFoto()
    end
end

function renderizarPanel()
    if not visible then return end
    if estadoFoto == 1 and capturarFoto then
        capturarFoto = false
        if screenSource then
            dxUpdateScreenSource(screenSource, true)
            local pixelesJpeg = dxGetTexturePixels(screenSource, "jpeg")
            if pixelesJpeg and string.len(pixelesJpeg) > 100 then
                cadenaFotoBase64 = encodeString("base64", pixelesJpeg)
            end
        end
        playSound("soundselfie.mp3")
        setCameraTarget(localPlayer)
        setElementFrozen(localPlayer, false)
        estadoFoto = 2
    end
    if estadoFoto == 1 then
        local px, py, pz = getElementPosition(localPlayer)
        local _, _, rz = getElementRotation(localPlayer)
        local tx, ty, tz = px, py, pz + 0.6
        local hx, hy, hz = getPedBonePosition(localPlayer, 8)
        if hx then
            tx, ty, tz = hx, hy, hz
        end
        local rad = math.rad(rz)
        local vx = -math.sin(rad)
        local vy = math.cos(rad)
        local camX = tx + vx * 0.65
        local camY = ty + vy * 0.65
        local camZ = tz + 0.05
        setPedLookAt(localPlayer, camX, camY, camZ, 1000)
        
        dxDrawText2("Tomando foto en " .. tostring(tiempoRestante) .. "...", 0, pantallaAlto * 0.7, pantallaAncho, 50, tocolor(255, 255, 255, 255), 1, fuenteTitulo, "center", "center")
        return
    end
    
    local ticks = getTickCount() - tiempoInicioAnimation
    local progreso = math.min(1, ticks / 300)
    local escalaAnim = getEasingValue(progreso, "OutBack")
    
    local function dibujarRedondo(x, y, w, h, radio, color)
        local xN = 960 + (x - 960) * escalaAnim
        local yN = 540 + (y - 540) * escalaAnim
        local wN = w * escalaAnim
        local hN = h * escalaAnim
        local xE = obtenerEscalaX(xN)
        local yE = obtenerEscalaY(yN)
        local wE = obtenerEscalaX(wN)
        local hE = obtenerEscalaY(hN)
        local rE = obtenerEscala(radio)
        dxDrawRoundedRectangle(xE, yE, wE, hE, rE, color, false, nil)
    end

    local function dibujarImg(x, y, w, h, textura, color)
        local xN = 960 + (x - 960) * escalaAnim
        local yN = 540 + (y - 540) * escalaAnim
        local wN = w * escalaAnim
        local hN = h * escalaAnim
        local xE = obtenerEscalaX(xN)
        local yE = obtenerEscalaY(yN)
        local wE = obtenerEscalaX(wN)
        local hE = obtenerEscalaY(hN)
        if wE > 1 and hE > 1 then
            dxDrawImage(xE, yE, wE, hE, textura, 0, 0, 0, color or tocolor(255, 255, 255, 255))
        end
    end

    local function dibujarTxt(texto, x, y, w, h, color, fuente, alignX, alignY)
        local xN = 960 + (x - 960) * escalaAnim
        local yN = 540 + (y - 540) * escalaAnim
        local wN = w * escalaAnim
        local hN = h * escalaAnim
        local xE = obtenerEscalaX(xN)
        local yE = obtenerEscalaY(yN)
        local wE = obtenerEscalaX(wN)
        local hE = obtenerEscalaY(hN)
        dxDrawText2(texto, xE, yE, wE, hE, color or tocolor(255, 255, 255, 255), 1, fuente or "default", alignX or "left", alignY or "top")
    end

    dibujarRedondo(620, 350, 680, 390, 14, tocolor(12, 12, 15, 250))
    dibujarRedondo(620, 350, 680, 44, 14, tocolor(22, 22, 26, 255))
    
    dibujarRedondo(635, 358, 28, 28, 6, tocolor(200, 0, 0, 255))
    if iconHuella then
        dibujarImg(639, 362, 20, 20, iconHuella, tocolor(255, 255, 255, 255))
    end
    
    dibujarTxt("Panel De Identificacion", 620, 350, 680, 44, tocolor(255, 255, 255, 255), fuenteTitulo, "center", "center")
    
    dibujarTxt("El Nombre y Apellido Que Tendras Sera El Siguiente :", 635, 410, 440, 18, tocolor(240, 240, 240, 255), fuenteSubtitulo, "left", "top")
    dibujarRedondo(635, 432, 440, 90, 10, tocolor(16, 16, 20, 230))
    
    dibujarTxt("Nombre:", 645, 442, 60, 16, tocolor(200, 200, 200, 255), fuenteTexto, "left", "top")
    dibujarRedondo(645, 462, 200, 44, 8, tocolor(28, 28, 34, 240))
    dibujarTxt(nombrePersonaje, 645, 462, 200, 44, tocolor(255, 255, 255, 255), fuenteTexto, "center", "center")
    
    dibujarTxt("Apellido:", 865, 442, 60, 16, tocolor(200, 200, 200, 255), fuenteTexto, "left", "top")
    dibujarRedondo(865, 462, 200, 44, 8, tocolor(28, 28, 34, 240))
    dibujarTxt(apellidoPersonaje, 865, 462, 200, 44, tocolor(255, 255, 255, 255), fuenteTexto, "center", "center")
    
    dibujarTxt("Fecha De Nacimiento y Num De DNI :", 635, 534, 440, 18, tocolor(240, 240, 240, 255), fuenteSubtitulo, "left", "top")
    dibujarRedondo(635, 556, 440, 90, 10, tocolor(16, 16, 20, 230))
    
    dibujarTxt("Fecha De Nacimiento :", 645, 566, 140, 16, tocolor(200, 200, 200, 255), fuenteTexto, "left", "top")
    dibujarRedondo(645, 586, 200, 44, 8, tocolor(28, 28, 34, 240))
    dibujarTxt(fechaPersonaje, 645, 586, 200, 44, tocolor(255, 255, 255, 255), fuenteTexto, "center", "center")
    
    dibujarTxt("Numero De DNI :", 865, 566, 110, 16, tocolor(200, 200, 200, 255), fuenteTexto, "left", "top")
    dibujarRedondo(865, 586, 200, 44, 8, tocolor(28, 28, 34, 240))
    dibujarTxt(dniPersonaje, 865, 586, 200, 44, tocolor(255, 255, 255, 255), fuenteTexto, "center", "center")
    
    dibujarRedondo(1115, 410, 145, 145, 12, tocolor(16, 16, 20, 240))
    if estadoFoto == 2 and screenSource then
        dibujarImg(1115, 410, 145, 145, screenSource)
    else
        dibujarTxt("[ FOTO ]", 1115, 410, 145, 145, tocolor(180, 180, 180, 180), fuenteSubtitulo, "center", "center")
    end
    dibujarTxt("Foto De Identificacion", 1115, 558, 145, 16, tocolor(220, 220, 220, 255), fuenteTexto, "center", "center")
    
    local xBotonFoto = obtenerEscalaX(1115)
    local yBotonFoto = obtenerEscalaY(580)
    local wBotonFoto = obtenerEscalaX(145)
    local hBotonFoto = obtenerEscalaY(34)
    local estaHoverFoto = isMouseInPosition(xBotonFoto, yBotonFoto, wBotonFoto, hBotonFoto)
    local texFoto = estaHoverFoto and texBotonFotoHover or texBotonFotoNormal
    if isElement(texFoto) then
        dibujarImg(1115, 580, 145, 34, texFoto)
    end
    if isElement(elementoBotonFoto) then
        dxDrawButton(elementoBotonFoto)
    end
    
    local xBotonReal = obtenerEscalaX(840)
    local yBotonReal = obtenerEscalaY(672)
    local wBotonReal = obtenerEscalaX(240)
    local hBotonReal = obtenerEscalaY(38)
    local estaHoverReal = isMouseInPosition(xBotonReal, yBotonReal, wBotonReal, hBotonReal)
    local texReal = estaHoverReal and texBotonHover or texBotonNormal
    if isElement(texReal) then
        dibujarImg(840, 672, 240, 38, texReal)
    end
    if isElement(elementoBotonRealizar) then
        dxDrawButton(elementoBotonRealizar)
    end
end

function iniciarRecurso()
    fuenteTitulo = dxCreateFont("fonts/bold.ttf", obtenerEscala(20)) or "default-bold"
    fuenteSubtitulo = dxCreateFont("fonts/medium.ttf", obtenerEscala(12)) or "default-bold"
    fuenteBotones = dxCreateFont("fonts/bold.ttf", obtenerEscala(12)) or "default-bold"
    fuenteTexto = dxCreateFont("fonts/regular.ttf", obtenerEscala(10)) or "default"
    iconHuella = dxCreateTexture("huella.png")
    
    if svgCreate then
        texBotonNormal = svgCreate(240, 38, svgBtnNormalStr)
        texBotonHover = svgCreate(240, 38, svgBtnHoverStr)
        texBotonFotoNormal = svgCreate(145, 34, svgBtnFotoNormalStr)
        texBotonFotoHover = svgCreate(145, 34, svgBtnFotoHoverStr)
    end
    
    screenSource = dxCreateScreenSource(640, 480)
    if exports.cr_target then
        exports.cr_target:registerTargetProfile("identificacion_ped", {
            label = "Identificacion",
            subtitle = "Tramita tu cedula",
            headerIcon = "icon_info",
            maxDistance = 4.0,
            options = {
                { id = "sacar_cedula", label = "Sacar Cedula", description = "Obtener tu DNI", icon = "icon_chevron" }
            }
        })
    end
end
addEventHandler("onClientResourceStart", resourceRoot, iniciarRecurso)
