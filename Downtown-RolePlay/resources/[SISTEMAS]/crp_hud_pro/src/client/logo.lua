--[[
    Logo Colombia Reals — integrado en crp_hud_pro (4 capas)
    Normal: logo centrado arriba. F10: captura de pantalla + logo arriba-derecha.
]]

local ASSET = "assets/logo/"
local PATH_APTOS    = ASSET .. "apartamentos_sup.png"
local PATH_PALM_IZQ = ASSET .. "palmera_izq.png"
local PATH_PALM_DER = ASSET .. "palmera_der.png"
local PATH_TEXTO    = ASSET .. "texto_inf.png"
local PATH_SPARK    = ASSET .. "spark.png"

local LOGO_MARGIN_Y   = 16
local LOGO_BASE_WIDTH = 128
local F10_BIND        = "F10"
local F10_REF_W, F10_REF_H = 1920, 1080
local F10_LOGO_SIZE   = 150
local SPARK_UPDATE_MS = 400

local REF_W = 512
local REF_H = 407
local APT_H = 231
local TXT_H = 176

local LAYER_APTOS = { x = 9 / REF_W,           y = 0 / REF_H,              w = 494 / REF_W, h = APT_H / REF_H }
local LAYER_TEXTO = { x = 0 / REF_W,           y = (REF_H - TXT_H) / REF_H, w = 512 / REF_W, h = TXT_H / REF_H }
local LAYER_PIZQ  = { x = 122 / REF_W,         y = 15 / REF_H,             w = 187 / REF_W, h = 231 / REF_H }
local LAYER_PDER  = { x = 244 / REF_W,         y = 11 / REF_H,             w = 176 / REF_W, h = 222 / REF_H }

local PALM_SPREAD_RATIO = 0.14
local WIND_SPEED     = 1.9
local WIND_ANGLE     = 5.0
local WIND_SECONDARY = 0.38
local PIVOT_IZQ_X, PIVOT_IZQ_Y = 0.13, 0.99
local PIVOT_DER_X, PIVOT_DER_Y = 0.61, 0.99
local WIND_PHASE_DER = 3.45575

local TEXTO_SHINE_PATH = {
    cycle = 4500, phase = 0.00, sparkSize = 0.11, tint = tocolor(255, 200, 200, 255),
    points = {
        { t = 0.00, x = 0.137, y = 0.784 }, { t = 0.11, x = 0.180, y = 0.932 },
        { t = 0.22, x = 0.281, y = 0.932 }, { t = 0.33, x = 0.375, y = 0.909 },
        { t = 0.44, x = 0.461, y = 0.898 }, { t = 0.56, x = 0.520, y = 0.898 },
        { t = 0.67, x = 0.582, y = 0.898 }, { t = 0.78, x = 0.711, y = 0.932 },
        { t = 0.89, x = 0.801, y = 0.955 }, { t = 1.00, x = 0.859, y = 0.852 },
    },
}

local APTOS_SHINE_PATH = {
    cycle = 4800, phase = 0.45, sparkSize = 0.11, tint = tocolor(255, 225, 225, 255),
    points = {
        { t = 0.00, x = 0.235, y = 0.416 }, { t = 0.11, x = 0.296, y = 0.338 },
        { t = 0.22, x = 0.368, y = 0.286 }, { t = 0.33, x = 0.457, y = 0.130 },
        { t = 0.44, x = 0.462, y = 0.121 }, { t = 0.56, x = 0.530, y = 0.035 },
        { t = 0.67, x = 0.583, y = 0.087 }, { t = 0.78, x = 0.656, y = 0.251 },
        { t = 0.89, x = 0.725, y = 0.303 }, { t = 1.00, x = 0.794, y = 0.416 },
    },
}

local texAptos, texPalmIzq, texPalmDer, texTexto, texSpark = nil, nil, nil, nil, nil
local textureAspect = REF_H / REF_W
local isVisible, isRendering = true, false
local isScreenShowing = true
local screenW, screenH = 0, 0
local myScreenSource = nil
local animStartTick = 0
local sparkTimer = nil
local cachedBaseW, cachedBaseH, cachedDrawX, cachedDrawY = 0, 0, 0, 0
local cachedSpread = 0
local colorWhite = tocolor(255, 255, 255, 255)
local lastLayout = { x = 0, y = 0, width = 0, height = 0, bottom = 0 }

local aptosScreen, textoScreen, palmIzqScreen, palmDerScreen = {}, {}, {}, {}
local sparkAptos = { x = 0, y = 0, size = 0, rot = 0, tint = APTOS_SHINE_PATH.tint, ready = false }
local sparkTexto = { x = 0, y = 0, size = 0, rot = 0, tint = TEXTO_SHINE_PATH.tint, ready = false }

-- Capas estáticas (aptos+texto) en RT: cada frame solo palmeras + sparks (sin parpadeo).
local staticLogoRT = nil
local staticLogoDirty = true
local staticLogoW, staticLogoH = 0, 0

local function refreshScreenSize()
    screenW, screenH = guiGetScreenSize()
end

local function ensureScreenSource()
    if isScreenShowing then
        if myScreenSource and isElement(myScreenSource) then
            destroyElement(myScreenSource)
            myScreenSource = nil
        end
        return
    end
    if myScreenSource and isElement(myScreenSource) then
        return
    end
    myScreenSource = dxCreateScreenSource(screenW, screenH)
end

local function getPathUV(t, points)
    if t <= 0 then return points[1].x, points[1].y end
    if t >= 1 then return points[#points].x, points[#points].y end
    for i = 1, #points - 1 do
        local a, b = points[i], points[i + 1]
        if t <= b.t then
            local span = b.t - a.t
            local lt = span > 0 and (t - a.t) / span or 0
            return a.x + (b.x - a.x) * lt, a.y + (b.y - a.y) * lt
        end
    end
    return points[#points].x, points[#points].y
end

local function cacheSparkScreen(sparkCache, screenRect, path, elapsed)
    local progress = ((elapsed + path.phase * path.cycle) % path.cycle) / path.cycle
    local headT = 0.5 - 0.5 * math.cos(progress * math.pi)
    local rx, ry = getPathUV(headT, path.points)
    local size = screenRect.w * path.sparkSize
    sparkCache.size = size
    sparkCache.rot = progress * 120
    sparkCache.x = screenRect.x + screenRect.w * rx - size * 0.5
    sparkCache.y = screenRect.y + screenRect.h * ry - size * 0.5
    sparkCache.ready = true
end

local function updateSparkCache()
    local elapsed = getTickCount() - animStartTick
    cacheSparkScreen(sparkAptos, aptosScreen, APTOS_SHINE_PATH, elapsed)
    cacheSparkScreen(sparkTexto, textoScreen, TEXTO_SHINE_PATH, elapsed)
end

local function updateLayoutCache()
    local scale = math.min(screenW, screenH) / 1080
    cachedSpread = 0

    if isScreenShowing then
        cachedBaseW = LOGO_BASE_WIDTH * scale
        cachedBaseH = cachedBaseW * textureAspect
        cachedDrawX = screenW * 0.5 - cachedBaseW * 0.5
        cachedDrawY = LOGO_MARGIN_Y * scale
        cachedSpread = cachedBaseW * PALM_SPREAD_RATIO
    else
        local sx = screenW / F10_REF_W
        cachedBaseW = sx * F10_LOGO_SIZE
        cachedBaseH = cachedBaseW * textureAspect
        cachedDrawX = screenW - cachedBaseW
        cachedDrawY = 0
        cachedSpread = cachedBaseW * PALM_SPREAD_RATIO
    end

    lastLayout.x = cachedDrawX
    lastLayout.y = cachedDrawY
    lastLayout.width = cachedBaseW
    lastLayout.height = cachedBaseH
    lastLayout.bottom = cachedDrawY + cachedBaseH

    local bw, bh = cachedBaseW, cachedBaseH
    local dx, dy = cachedDrawX, cachedDrawY

    aptosScreen.x = dx + bw * LAYER_APTOS.x
    aptosScreen.y = dy + bh * LAYER_APTOS.y
    aptosScreen.w = bw * LAYER_APTOS.w
    aptosScreen.h = bh * LAYER_APTOS.h

    textoScreen.x = dx + bw * LAYER_TEXTO.x
    textoScreen.y = dy + bh * LAYER_TEXTO.y
    textoScreen.w = bw * LAYER_TEXTO.w
    textoScreen.h = bh * LAYER_TEXTO.h

    local izqX = bw * LAYER_PIZQ.x - cachedSpread
    local izqY = bh * LAYER_PIZQ.y
    local izqW = bw * LAYER_PIZQ.w
    local izqH = bh * LAYER_PIZQ.h
    palmIzqScreen.x = dx + izqX
    palmIzqScreen.y = dy + izqY
    palmIzqScreen.w = izqW
    palmIzqScreen.h = izqH
    palmIzqScreen.px = izqW * PIVOT_IZQ_X
    palmIzqScreen.py = izqH * PIVOT_IZQ_Y

    local derX = bw * LAYER_PDER.x + cachedSpread
    local derY = bh * LAYER_PDER.y
    local derW = bw * LAYER_PDER.w
    local derH = bh * LAYER_PDER.h
    palmDerScreen.x = dx + derX
    palmDerScreen.y = dy + derY
    palmDerScreen.w = derW
    palmDerScreen.h = derH
    palmDerScreen.px = derW * PIVOT_DER_X
    palmDerScreen.py = derH * PIVOT_DER_Y

    staticLogoDirty = true
    updateSparkCache()
end

local function destroyStaticLogoRT()
    if staticLogoRT and isElement(staticLogoRT) then
        destroyElement(staticLogoRT)
    end
    staticLogoRT = nil
    staticLogoW, staticLogoH = 0, 0
end

local function rebuildStaticLogoRT()
    destroyStaticLogoRT()
    if not texAptos then
        staticLogoDirty = true
        return
    end
    -- Solo aptos (fondo). El texto se dibuja después de las palmeras.
    local w = math.max(1, math.ceil(aptosScreen.w))
    local h = math.max(1, math.ceil(aptosScreen.h))
    staticLogoRT = dxCreateRenderTarget(w, h, true)
    if not staticLogoRT then
        staticLogoDirty = true
        return
    end
    staticLogoW, staticLogoH = w, h
    dxSetRenderTarget(staticLogoRT, true)
    dxDrawImage(0, 0, w, h, texAptos, 0, 0, 0, colorWhite, false)
    dxSetRenderTarget()
    staticLogoDirty = false
end

local function destroyTextures()
    destroyStaticLogoRT()
    if texAptos and isElement(texAptos) then destroyElement(texAptos) end
    if texPalmIzq and isElement(texPalmIzq) then destroyElement(texPalmIzq) end
    if texPalmDer and isElement(texPalmDer) then destroyElement(texPalmDer) end
    if texTexto and isElement(texTexto) then destroyElement(texTexto) end
    if texSpark and isElement(texSpark) then destroyElement(texSpark) end
    if myScreenSource and isElement(myScreenSource) then destroyElement(myScreenSource) end
    texAptos, texPalmIzq, texPalmDer, texTexto, texSpark = nil, nil, nil, nil, nil
    myScreenSource = nil
    staticLogoDirty = true
end

local function createTextures()
    destroyTextures()
    texAptos   = dxCreateTexture(PATH_APTOS, "argb", false, "clamp")
    texPalmIzq = dxCreateTexture(PATH_PALM_IZQ, "argb", false, "clamp")
    texPalmDer = dxCreateTexture(PATH_PALM_DER, "argb", false, "clamp")
    texTexto   = dxCreateTexture(PATH_TEXTO, "argb", false, "clamp")
    texSpark   = dxCreateTexture(PATH_SPARK, "argb", false, "clamp")
end

local function getWindSway(elapsed, phaseOffset)
    local t = elapsed * 0.001 * WIND_SPEED + phaseOffset
    return math.sin(t) * WIND_ANGLE + math.sin(t * 2.35 + 0.8) * WIND_ANGLE * WIND_SECONDARY
end

local function drawCachedSpark(spark)
    if not spark.ready then return end
    local s = spark.size
    local h = s * 0.5
    dxDrawImage(spark.x, spark.y, s, s, texSpark, spark.rot, h, h, spark.tint, true)
end

local windIzq, windDer = 0, 0
local lastWindTick = 0

local function getCachedWind(elapsed)
    local now = getTickCount()
    if now - lastWindTick < 50 then
        return windIzq, windDer
    end
    lastWindTick = now
    windIzq = getWindSway(elapsed, 0)
    windDer = getWindSway(elapsed, WIND_PHASE_DER)
    return windIzq, windDer
end

local function drawLogoLayers(elapsed)
    local a, t = aptosScreen, textoScreen
    local pi, pd = palmIzqScreen, palmDerScreen

    if staticLogoDirty or not staticLogoRT or not isElement(staticLogoRT) then
        rebuildStaticLogoRT()
    end
    if staticLogoRT and isElement(staticLogoRT) then
        dxDrawImage(a.x, a.y, a.w, a.h, staticLogoRT, 0, 0, 0, colorWhite, true)
    else
        dxDrawImage(a.x, a.y, a.w, a.h, texAptos, 0, 0, 0, colorWhite, true)
    end

    local wIzq, wDer = getCachedWind(elapsed)
    dxDrawImage(pi.x, pi.y, pi.w, pi.h, texPalmIzq, wIzq, pi.px, pi.py, colorWhite, true)
    dxDrawImage(pd.x, pd.y, pd.w, pd.h, texPalmDer, wDer, pd.px, pd.py, colorWhite, true)
    dxDrawImage(t.x, t.y, t.w, t.h, texTexto, 0, 0, 0, colorWhite, true)
    if sparkAptos.ready or sparkTexto.ready then
        dxSetBlendMode("modulate_add")
        drawCachedSpark(sparkAptos)
        drawCachedSpark(sparkTexto)
        dxSetBlendMode("blend")
    end
end

local logoHudOk, lastLogoHudTick = true, 0

local function hudAllowsLogo()
    if not isScreenShowing then
        return true
    end
    local now = getTickCount()
    if now - lastLogoHudTick < 200 then
        return logoHudOk
    end
    lastLogoHudTick = now
    if type(isHudAvanzadoShowing) == "function" then
        logoHudOk = isHudAvanzadoShowing() == true
    else
        logoHudOk = true
    end
    return logoHudOk
end

local function drawLogo()
    if not isVisible then return end
    if not hudAllowsLogo() then return end

    if not isScreenShowing and myScreenSource and isElement(myScreenSource) then
        dxUpdateScreenSource(myScreenSource)
        dxDrawImage(0, 0, screenW, screenH, myScreenSource, 0, 0, 0, colorWhite, true)
    end

    drawLogoLayers(getTickCount() - animStartTick)
end

local function startSparkTimer()
    if sparkTimer and isTimer(sparkTimer) then
        killTimer(sparkTimer)
    end
    sparkTimer = setTimer(updateSparkCache, SPARK_UPDATE_MS, 0)
end

local function stopSparkTimer()
    if sparkTimer and isTimer(sparkTimer) then
        killTimer(sparkTimer)
        sparkTimer = nil
    end
end

local function startRendering()
    if isRendering then return end
    addEventHandler("onClientRender", root, drawLogo, false, "low-2")
    startSparkTimer()
    isRendering = true
end

local function stopRendering()
    if not isRendering then return end
    removeEventHandler("onClientRender", root, drawLogo)
    stopSparkTimer()
    isRendering = false
end

function getLogoBottom()
    return lastLayout.bottom
end

function setLogoVisible(visible)
    isVisible = visible == true
end

function isLogoVisible()
    return isVisible
end

function isScreenShowingLogo()
    return isScreenShowing
end

function setScreenShowingLogo(showing)
    isScreenShowing = showing ~= false
    updateLayoutCache()
    ensureScreenSource()
end

local function toggleScreenShowing()
    if getElementData(localPlayer, "parkour:run") == true then
        return
    end
    isScreenShowing = not isScreenShowing
    updateLayoutCache()
    ensureScreenSource()
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    refreshScreenSize()
    animStartTick = getTickCount()
    createTextures()
    updateLayoutCache()

    if texTexto and texAptos then
        startRendering()
        bindKey(F10_BIND, "down", toggleScreenShowing)
    else
        outputDebugString("[crp_hud_pro] No se pudieron cargar las texturas del logo.", 1)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    unbindKey(F10_BIND, "down", toggleScreenShowing)
    stopRendering()
    destroyTextures()
end)

addEventHandler("onClientRestore", root, function()
    refreshScreenSize()
    if not texTexto or not isElement(texTexto) then
        createTextures()
    end
    ensureScreenSource()
    updateLayoutCache()
end)

addCommandHandler("toggleimage", function()
    isVisible = not isVisible
end)
