-- ============================================================
-- CLIENTE OPTIMIZADO - IPB reducido significativamente
-- ============================================================
-- Cache de funciones nativas para evitar lookups repetidos
local mFloor = math.floor
local mCeil = math.ceil
local mAbs = math.abs
local mSin = math.sin
local mCos = math.cos
local mRad = math.rad
local mRandom = math.random
local tick = getTickCount

-- Variables para el temporizador y efectos
local temporizadorC4 = nil
local sonidoReproduciendo = nil
local efectosHumo = {}
local temporizadorRespawn = nil
local renderC4Activo = false
local renderRespawnActivo = false

-- ============================================================
-- SONIDO DE EXPLOSION
-- ============================================================
function reproducirSonidoExplosion(x, y, z, sonido, dim, int)
    if not fileExists(sonido) then return end

    sonidoReproduciendo = playSound3D(sonido, x, y, z, false)
    if isElement(sonidoReproduciendo) then
        setSoundMaxDistance(sonidoReproduciendo, 50)
        setSoundVolume(sonidoReproduciendo, 2.5)
        setElementDimension(sonidoReproduciendo, tonumber(dim) or 0)
        setElementInterior(sonidoReproduciendo, tonumber(int) or 0)
    end
end
addEvent("reproducirSonidoExplosion", true)
addEventHandler("reproducirSonidoExplosion", root, reproducirSonidoExplosion)

-- ============================================================
-- TEMPORIZADOR C4
-- ============================================================
function crearTemporizadorC4(x, y, z, tiempoTotal, dim, int)
    -- Limpiar anterior
    if temporizadorC4 and temporizadorC4.activo then
        if temporizadorC4.luzTimer and isTimer(temporizadorC4.luzTimer) then killTimer(temporizadorC4.luzTimer) end
        temporizadorC4.activo = false
    end
    if renderC4Activo then
        removeEventHandler("onClientRender", root, renderizarTemporizador)
        renderC4Activo = false
    end

    local ahora = tick()
    temporizadorC4 = {
        x = x, y = y, z = z,
        dimension = dim,
        interior = int,
        tiempoTotal = tiempoTotal,
        activo = true,
        finTiempo = ahora + tiempoTotal
    }

    -- Registrar render (sin timer de 100ms - se calcula todo en el render)
    addEventHandler("onClientRender", root, renderizarTemporizador)
    renderC4Activo = true

    -- Luz parpadeante a 500ms en vez de 100ms
    if createLight then
        local luzC4 = createLight(0, x, y, z, 5, 255, 0, 0, 0, 0, 0)
        if isElement(luzC4) then
            setElementDimension(luzC4, dim)
            setElementInterior(luzC4, int)
            temporizadorC4.luz = luzC4
            temporizadorC4.luzTimer = setTimer(function()
                if isElement(luzC4) then
                    setLightRadius(luzC4, mRandom(3, 8))
                end
            end, 500, 0)
        end
    end

    outputChatBox("ALERTA! C4 ACTIVADO - Detonacion en " .. mCeil(tiempoTotal / 1000) .. " segundos.", 255, 0, 0)

    -- Sonido tictac con menos timers (cada 2 segundos en vez de cada 1)
    local sonidoTictac = playSound3D("tictac.mp3", x, y, z, true)
    if isElement(sonidoTictac) then
        setSoundMaxDistance(sonidoTictac, 15)
        setElementDimension(sonidoTictac, dim)
        setElementInterior(sonidoTictac, int)
        temporizadorC4.sonidoTictac = sonidoTictac

        local tiempoTotalSeg = tiempoTotal / 1000
        local pasos = mCeil(tiempoTotalSeg / 2)
        for i = 1, pasos do
            local seg = i * 2
            if seg <= tiempoTotalSeg then
                setTimer(function()
                    if isElement(sonidoTictac) then
                        local progreso = seg / tiempoTotalSeg
                        setSoundSpeed(sonidoTictac, 1.0 + 0.8 * progreso)
                        setSoundVolume(sonidoTictac, 0.8 + 0.7 * progreso)
                    end
                end, seg * 1000, 1)
            end
        end

        setTimer(function()
            if isElement(sonidoTictac) then destroyElement(sonidoTictac) end
        end, tiempoTotal, 1)
    end
end
addEvent("crearTemporizadorC4", true)
addEventHandler("crearTemporizadorC4", root, crearTemporizadorC4)

-- Render del temporizador C4 - optimizado (menos draws, sin esquinas decorativas)
function renderizarTemporizador()
    if not temporizadorC4 or not temporizadorC4.activo then
        removeEventHandler("onClientRender", root, renderizarTemporizador)
        renderC4Activo = false
        return
    end

    local pDim = getElementDimension(localPlayer)
    local pInt = getElementInterior(localPlayer)
    if pDim ~= temporizadorC4.dimension or pInt ~= temporizadorC4.interior then return end

    local x, y, z = temporizadorC4.x, temporizadorC4.y, temporizadorC4.z
    local px, py, pz = getElementPosition(localPlayer)
    local distancia = getDistanceBetweenPoints3D(x, y, z, px, py, pz)
    if distancia > 30 then return end

    local sx, sy = getScreenFromWorldPosition(x, y, z)
    if not sx or not sy then return end

    local ahora = tick()
    local tiempoRestante = temporizadorC4.finTiempo - ahora
    if tiempoRestante <= 0 then
        temporizadorC4.activo = false
        if temporizadorC4.luzTimer and isTimer(temporizadorC4.luzTimer) then killTimer(temporizadorC4.luzTimer) end
        if temporizadorC4.luz and isElement(temporizadorC4.luz) then destroyElement(temporizadorC4.luz) end
        return
    end

    local segundosRestantes = mCeil(tiempoRestante / 1000)
    local porcentaje = tiempoRestante / temporizadorC4.tiempoTotal
    if porcentaje > 1 then porcentaje = 1 end

    -- Color segun tiempo
    local r, g, b = 255, 0, 0
    if porcentaje > 0.6 then
        r, g, b = 0, 255, 0
    elseif porcentaje > 0.3 then
        r, g, b = 255, 255, 0
    end

    -- Parpadeo solo en ultimos 3 segundos
    local alpha = 255
    if segundosRestantes <= 3 then
        alpha = mAbs(mSin(ahora * 0.01)) * 255
    end

    local escala = 1.5 - (distancia / 30)
    if escala < 0.8 then escala = 0.8 end

    local anchoBase = 180 * escala
    local altoBase = 100 * escala
    local halfW = anchoBase / 2
    local halfH = altoBase / 2

    -- Fondo
    dxDrawRectangle(sx - halfW, sy - halfH, anchoBase, altoBase, tocolor(0, 0, 0, 200))

    -- Barra de progreso
    local anchoBarra = anchoBase - 20
    local altoBarra = 12 * escala
    dxDrawRectangle(sx - anchoBarra / 2, sy + 20, anchoBarra, altoBarra, tocolor(50, 50, 50, 200))
    dxDrawRectangle(sx - anchoBarra / 2, sy + 20, anchoBarra * porcentaje, altoBarra, tocolor(r, g, b, alpha))

    -- Bordes (4 draws en vez de 4 + 8 esquinas)
    local borde = 2 * escala
    dxDrawRectangle(sx - halfW, sy - halfH, anchoBase, borde, tocolor(r, g, b, alpha))
    dxDrawRectangle(sx - halfW, sy + halfH - borde, anchoBase, borde, tocolor(r, g, b, alpha))
    dxDrawRectangle(sx - halfW, sy - halfH, borde, altoBase, tocolor(r, g, b, alpha))
    dxDrawRectangle(sx + halfW - borde, sy - halfH, borde, altoBase, tocolor(r, g, b, alpha))

    -- Textos (6 draws reducidos a 4)
    local tamTexto = 3.0 * escala
    local tamC4 = 1.8 * escala

    dxDrawText(segundosRestantes, sx + 1, sy - 4, sx + 1, sy - 4, tocolor(0, 0, 0, alpha), tamTexto, "default-bold", "center", "center")
    dxDrawText(segundosRestantes, sx, sy - 5, sx, sy - 5, tocolor(r, g, b, alpha), tamTexto, "default-bold", "center", "center")

    dxDrawText("C4 EXPLOSIVO", sx, sy - 35, sx, sy - 35, tocolor(255, 200, 0, alpha), tamC4, "default-bold", "center", "center")

    local tamDetona = 1.2 * escala
    local alphaDetona = mAbs(mSin(ahora * 0.005)) * 255
    dxDrawText("DETONANDO!", sx, sy + 40, sx, sy + 40, tocolor(255, 0, 0, alphaDetona), tamDetona, "default-bold", "center", "center")
end

-- ============================================================
-- EFECTOS DE EXPLOSION - reducidos significativamente
-- ============================================================
function crearEfectoExplosion(x, y, z, dim, int)
    local pDim = getElementDimension(localPlayer)
    local pInt = getElementInterior(localPlayer)
    if pDim ~= dim or pInt ~= int then return end

    -- Explosion principal
    createExplosion(x, y, z, 7, false, 0.5, false)

    -- Explosiones secundarias: 5 en vez de 12, intervalo mayor
    for i = 1, 5 do
        local ox = mRandom(-3, 3) * 0.5
        local oy = mRandom(-3, 3) * 0.5
        local oz = mRandom(-2, 2) * 0.5
        setTimer(function()
            createExplosion(x + ox, y + oy, z + oz, 12, false, 0.3, false)
        end, i * 150, 1)
    end

    -- Humo: 2 en vez de 5
    for i = 1, 2 do
        local ox = mRandom(-2, 2)
        local oy = mRandom(-2, 2)
        local humo = createEffect("smoke", x + ox, y + oy, z, 0, 0, 0, 4)
        if isElement(humo) then
            setElementDimension(humo, dim)
            setElementInterior(humo, int)
            table.insert(efectosHumo, {elemento = humo, tiempoCreacion = tick()})
        end
    end

    -- Fuego: 1 en vez de 3
    local fuego = createEffect("fire", x, y, z - 1, 0, 0, 0, 3)
    if isElement(fuego) then
        setElementDimension(fuego, dim)
        setElementInterior(fuego, int)
        setTimer(destroyElement, 8000, 1, fuego)
    end

    -- Escombros: 8 en vez de 30, solo 2 tipos
    for i = 1, 8 do
        local px = x + mRandom(-30, 30) / 10
        local py = y + mRandom(-30, 30) / 10
        local pz = z + mRandom(0, 20) / 10
        local tipo = (i % 2 == 0) and "gunshot" or "spraycan"
        local particula = createEffect(tipo, px, py, pz)
        if isElement(particula) then
            setElementDimension(particula, dim)
            setElementInterior(particula, int)
            setTimer(destroyElement, mRandom(1000, 3000), 1, particula)
        end
    end

    -- Luz de explosion simplificada: 3 pasos en vez de 10
    if createLight then
        local luzExp = createLight(0, x, y, z, 15, 255, 150, 0, 0, 0, 0)
        if isElement(luzExp) then
            setElementDimension(luzExp, dim)
            setElementInterior(luzExp, int)
            setTimer(function() if isElement(luzExp) then setLightRadius(luzExp, 10) end end, 500, 1)
            setTimer(function() if isElement(luzExp) then setLightRadius(luzExp, 5) end end, 1000, 1)
            setTimer(destroyElement, 2000, 1, luzExp)
        end
    end

    -- Sacudir camara
    sacudirCamara()

    -- Limpiar humo despues de 15 segundos
    setTimer(function()
        local ahora = tick()
        local nuevaTabla = {}
        for _, ef in ipairs(efectosHumo) do
            if ef and isElement(ef.elemento) then
                if ahora - ef.tiempoCreacion > 15000 then
                    destroyElement(ef.elemento)
                else
                    table.insert(nuevaTabla, ef)
                end
            end
        end
        efectosHumo = nuevaTabla
    end, 16000, 1)
end
addEvent("crearEfectoExplosion", true)
addEventHandler("crearEfectoExplosion", root, crearEfectoExplosion)

-- ============================================================
-- SACUDIR CAMARA - corregido para remover handler correctamente
-- ============================================================
local sacudidaActiva = false
local sacudidaInicio = 0
local sacudidaDuracion = 3000

local function renderSacudida()
    local transcurrido = tick() - sacudidaInicio
    if transcurrido > sacudidaDuracion then
        setCameraDrunkLevel(0)
        removeEventHandler("onClientRender", root, renderSacudida)
        sacudidaActiva = false
        return
    end
    local factor = 1 - (transcurrido / sacudidaDuracion)
    setCameraDrunkLevel(factor * 2.4)
end

function sacudirCamara()
    if sacudidaActiva then
        -- Reiniciar el tiempo si ya esta activa
        sacudidaInicio = tick()
        return
    end
    sacudidaActiva = true
    sacudidaInicio = tick()
    addEventHandler("onClientRender", root, renderSacudida)
end
addEvent("sacudirCamara", true)
addEventHandler("sacudirCamara", root, sacudirCamara)

-- ============================================================
-- TEMPORIZADOR DE RESPAWN - sin timer de 1000ms, sin efecto holografico pesado
-- ============================================================
function crearTemporizadorRespawn(x, y, z, tiempoTotal, dim, int)
    -- Limpiar anterior
    if temporizadorRespawn and temporizadorRespawn.activo then
        if isElement(temporizadorRespawn.luzHolograma) then destroyElement(temporizadorRespawn.luzHolograma) end
    end
    if renderRespawnActivo then
        removeEventHandler("onClientRender", root, renderizarTemporizadorRespawn)
        renderRespawnActivo = false
    end

    if tiempoTotal < 5000 then return end

    local ahora = tick()
    temporizadorRespawn = {
        x = x, y = y, z = z + 2.5,
        dimension = dim,
        interior = int,
        tiempoTotal = tiempoTotal,
        activo = true,
        finTiempo = ahora + tiempoTotal
    }

    addEventHandler("onClientRender", root, renderizarTemporizadorRespawn)
    renderRespawnActivo = true

    -- Luz simple sin efecto holografico pesado (eliminado water_splash)
    if createLight then
        local luzH = createLight(0, x, y, z, 6, 0, 150, 255, 0, 0, 0)
        if isElement(luzH) then
            setElementDimension(luzH, dim)
            setElementInterior(luzH, int)
            temporizadorRespawn.luzHolograma = luzH
        end
    end

    local minutos = mFloor(tiempoTotal / 60000)
    local segundos = mFloor((tiempoTotal % 60000) / 1000)
    outputChatBox("SISTEMA: La puerta se regenerara en " .. minutos .. " minutos y " .. segundos .. " segundos.", 0, 200, 255)
end
addEvent("crearTemporizadorRespawn", true)
addEventHandler("crearTemporizadorRespawn", root, crearTemporizadorRespawn)

-- Render respawn - eliminado dxDrawCircle (costoso), particulas, lineas decorativas
function renderizarTemporizadorRespawn()
    if not temporizadorRespawn or not temporizadorRespawn.activo then
        removeEventHandler("onClientRender", root, renderizarTemporizadorRespawn)
        renderRespawnActivo = false
        return
    end

    local pDim = getElementDimension(localPlayer)
    local pInt = getElementInterior(localPlayer)
    if pDim ~= temporizadorRespawn.dimension or pInt ~= temporizadorRespawn.interior then return end

    local x, y, z = temporizadorRespawn.x, temporizadorRespawn.y, temporizadorRespawn.z
    local px, py, pz = getElementPosition(localPlayer)
    local distancia = getDistanceBetweenPoints3D(x, y, z, px, py, pz)
    if distancia > 40 then return end

    local sx, sy = getScreenFromWorldPosition(x, y, z)
    if not sx or not sy then return end

    local ahora = tick()
    local tiempoRestante = temporizadorRespawn.finTiempo - ahora

    if tiempoRestante <= 0 then
        temporizadorRespawn.activo = false
        if isElement(temporizadorRespawn.luzHolograma) then destroyElement(temporizadorRespawn.luzHolograma) end
        return
    end

    local porcentaje = 1 - (tiempoRestante / temporizadorRespawn.tiempoTotal)
    if porcentaje < 0 then porcentaje = 0 end
    if porcentaje > 1 then porcentaje = 1 end

    -- Formato de tiempo
    local segTotales = mCeil(tiempoRestante / 1000)
    local horas = mFloor(segTotales / 3600)
    local minutos = mFloor((segTotales % 3600) / 60)
    local segundos = segTotales % 60

    local tiempoFmt
    if horas > 0 then
        tiempoFmt = string.format("%02d:%02d:%02d", horas, minutos, segundos)
    else
        tiempoFmt = string.format("%02d:%02d", minutos, segundos)
    end

    local escala = 1.4 - (distancia / 40)
    if escala < 0.8 then escala = 0.8 end

    local anchoBase = 240 * escala
    local altoBase = 80 * escala
    local halfW = anchoBase / 2
    local halfH = altoBase / 2

    -- Color de progreso por interpolacion directa
    local r = 50 + (0 - 50) * porcentaje
    local g = 100 + (200 - 100) * porcentaje
    local b = 255 + (100 - 255) * porcentaje

    -- Fondo
    dxDrawRectangle(sx - halfW, sy - halfH, anchoBase, altoBase, tocolor(10, 20, 40, 220))

    -- Bordes simples
    local borde = 2 * escala
    dxDrawRectangle(sx - halfW, sy - halfH, anchoBase, borde, tocolor(r, g, b, 220))
    dxDrawRectangle(sx - halfW, sy + halfH - borde, anchoBase, borde, tocolor(r, g, b, 220))
    dxDrawRectangle(sx - halfW, sy - halfH, borde, altoBase, tocolor(r, g, b, 220))
    dxDrawRectangle(sx + halfW - borde, sy - halfH, borde, altoBase, tocolor(r, g, b, 220))

    -- Barra de progreso horizontal (reemplaza el circulo costoso)
    local anchoBarra = anchoBase - 20
    local altoBarra = 10 * escala
    local barraY = sy + 12
    dxDrawRectangle(sx - anchoBarra / 2, barraY, anchoBarra, altoBarra, tocolor(30, 30, 50, 200))
    dxDrawRectangle(sx - anchoBarra / 2, barraY, anchoBarra * porcentaje, altoBarra, tocolor(r, g, b, 220))

    -- Textos (5 draws reducidos a 3)
    local tamTitulo = 1.1 * escala
    local tamTiempo = 1.3 * escala

    dxDrawText("REGENERACION DE PUERTA", sx, sy - 22, sx, sy - 22, tocolor(255, 255, 255, 230), tamTitulo, "default-bold", "center", "center")

    dxDrawText(tiempoFmt, sx, sy - 2, sx, sy - 2, tocolor(255, 255, 255, 255), tamTiempo, "default-bold", "center", "center")

    local porcentajeTexto = mFloor(porcentaje * 100) .. "%"
    dxDrawText(porcentajeTexto, sx, sy + 28, sx, sy + 28, tocolor(r, g, b, 255), tamTitulo, "default-bold", "center", "center")
end

-- ============================================================
-- SINCRONIZACION
-- ============================================================
function sincronizarTemporizadorNuevosJugadores()
    if temporizadorC4 and temporizadorC4.activo then
        local pDim = getElementDimension(localPlayer)
        local pInt = getElementInterior(localPlayer)
        if pDim == temporizadorC4.dimension and pInt == temporizadorC4.interior then
            local rest = mCeil((temporizadorC4.finTiempo - tick()) / 1000)
            if rest > 0 then
                outputChatBox("Cuidado! Hay un C4 activo que explotara en " .. rest .. " segundos.", 255, 0, 0)
            end
        end
    end
end
addEventHandler("onClientElementDimensionChange", localPlayer, sincronizarTemporizadorNuevosJugadores)
addEventHandler("onClientElementInteriorChange", localPlayer, sincronizarTemporizadorNuevosJugadores)

-- ============================================================
-- LIMPIEZA DE RECURSOS
-- ============================================================
function limpiarRecursos()
    if isElement(sonidoReproduciendo) then destroyElement(sonidoReproduciendo) end

    for _, ef in ipairs(efectosHumo) do
        if ef and isElement(ef.elemento) then destroyElement(ef.elemento) end
    end
    efectosHumo = {}

    if temporizadorC4 then
        if temporizadorC4.luzTimer and isTimer(temporizadorC4.luzTimer) then killTimer(temporizadorC4.luzTimer) end
        if temporizadorC4.luz and isElement(temporizadorC4.luz) then destroyElement(temporizadorC4.luz) end
        if temporizadorC4.sonidoTictac and isElement(temporizadorC4.sonidoTictac) then destroyElement(temporizadorC4.sonidoTictac) end
        temporizadorC4 = nil
    end

    if temporizadorRespawn then
        if isElement(temporizadorRespawn.luzHolograma) then destroyElement(temporizadorRespawn.luzHolograma) end
        temporizadorRespawn = nil
    end

    if renderC4Activo then
        removeEventHandler("onClientRender", root, renderizarTemporizador)
        renderC4Activo = false
    end
    if renderRespawnActivo then
        removeEventHandler("onClientRender", root, renderizarTemporizadorRespawn)
        renderRespawnActivo = false
    end
    if sacudidaActiva then
        removeEventHandler("onClientRender", root, renderSacudida)
        sacudidaActiva = false
        setCameraDrunkLevel(0)
    end
end
addEventHandler("onClientResourceStop", resourceRoot, limpiarRecursos)

function sincronizarTemporizadorAlConectar()
    triggerServerEvent("solicitarEstadoPuerta", localPlayer)
end
addEventHandler("onClientResourceStart", resourceRoot, sincronizarTemporizadorAlConectar)
