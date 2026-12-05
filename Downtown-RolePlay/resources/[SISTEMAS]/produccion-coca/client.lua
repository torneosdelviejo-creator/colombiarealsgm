----------------------------------------------------------------
-- SISTEMA DE PRODUCCION DE COCA (cliente)
-- Imagenes sobre las plantas, tiempo restante, punto de entrega,
-- barra de progreso, sonidos, panel de venta y ruta del camion.
----------------------------------------------------------------

local ENTREGA = SETTINGS.ENTREGA
local VENTA   = SETTINGS.VENTA
local MUNDO   = SETTINGS.MUNDO or { interior = 0, dimension = 0 }
local DIST_RENDER = 40
local DIST_ENTREGA = 45

local imgCreciendo = dxCreateTexture("img_creciendo.png")
local imgLista     = dxCreateTexture("img_lista.png")
local imgEntrega   = dxCreateTexture("img_entrega.png")
local imgCamion    = dxCreateTexture("img_camion.png")
local imgFondo     = dxCreateTexture("panel_fondo.png")
local imgBoton     = dxCreateTexture("panel_boton.png")

local fontCoca      = dxCreateFont("Font1.ttf", 11) or "default-bold"
local fontCocaSmall = dxCreateFont("Font1.ttf", 9) or "default-bold"
local fontCocaTitle = dxCreateFont("Font1.ttf", 15) or "default-bold"

-- Tamaño de las imagenes (mas anchas que altas)
local IMG_W, IMG_H = 96, 64
local IMG_ENTREGA_W, IMG_ENTREGA_H = 108, 72

-- [planta] = { estado = "creciendo"|"lista"|"recortada", finTick = tickCount }
local plantas = {}

local progressActive = false
local progressStart, progressEnd = 0, 0
local progressText = ""

local panelVisible = false
local panelMetas = 0
local panelBotones = {} -- { aceptar = {x,y,w,h}, cerrar = {x,y,w,h} }

-- Popups de items gastados: { itemId, cantidad, inicio }
local gastados = {}
local GASTADO_DURACION = 2600

-- Venta activa (destino de la ruta elegida y limite de tiempo)
local ventaDestino = nil
local ventaFinTick = 0

local renderHooked = false

local function estaEnMundoCoca()
    return getElementInterior(localPlayer) == (MUNDO.interior or 0)
        and getElementDimension(localPlayer) == (MUNDO.dimension or 0)
end

local function cercaDePunto(punto, dist)
    if not estaEnMundoCoca() or type(punto) ~= "table" then
        return false
    end
    local px, py, pz = getElementPosition(localPlayer)
    return getDistanceBetweenPoints3D(px, py, pz, punto.x, punto.y, punto.z) < dist
end

local function estaEnZonaCosecha()
    if not estaEnMundoCoca() then
        return false
    end
    local px, py = getElementPosition(localPlayer)
    local c = SETTINGS.COL
    return px >= c.x and px <= c.x + c.w and py >= c.y and py <= c.y + c.h
end

-- Colores de gradiente por tipo de tarjeta (superior -> inferior)
local GRADIENTES = {
    gastado = { { 145, 30, 60 }, { 235, 100, 135 } },  -- rojo/rosado
    ganado  = { { 20, 105, 55 }, { 90, 205, 125 } },   -- verde
}

-- Gradiente vertical (de oscuro arriba a claro abajo)
local function dibujarGradiente(x, y, w, h, alpha, tipo)
    local c = GRADIENTES[tipo] or GRADIENTES.gastado
    local r1, g1, b1 = c[1][1], c[1][2], c[1][3]
    local r2, g2, b2 = c[2][1], c[2][2], c[2][3]
    local pasos = 24
    local altoPaso = h / pasos
    for i = 0, pasos - 1 do
        local p = i / (pasos - 1)
        local r = r1 + (r2 - r1) * p
        local g = g1 + (g2 - g1) * p
        local b = b1 + (b2 - b1) * p
        dxDrawRectangle(x, y + i * altoPaso, w, altoPaso + 1,
            tocolor(r, g, b, math.floor(alpha * 0.82)))
    end
end

local function formatearTiempo(ms)
    local s = math.ceil(ms / 1000)
    return string.format("%02d:%02d", math.floor(s / 60), s % 60)
end

local function enCamionVenta()
    local veh = getPedOccupiedVehicle(localPlayer)
    return veh and getElementData(veh, "coca:ventaCamion") == true
end

local function hayAlgoQueDibujar()
    if progressActive or panelVisible then return true end
    if next(plantas) or next(gastados) then return true end
    if enCamionVenta() then return true end
    if estaEnZonaCosecha() then return true end
    if cercaDePunto(ENTREGA, DIST_ENTREGA) then
        return true
    end
    if cercaDePunto(VENTA.MARKER, DIST_ENTREGA) then
        return true
    end
    return false
end

local function dibujarImagenMundo(wx, wy, wz, textura, w, h, textoArriba, textoAbajo)
    local sx, sy = getScreenFromWorldPosition(wx, wy, wz, 20)
    if not sx then return end

    if textura then
        dxDrawImage(sx - w / 2, sy - h / 2, w, h, textura)
    end
    if textoArriba then
        dxDrawText(textoArriba, sx, sy - h / 2 - 22, sx, sy - h / 2 - 22,
            tocolor(255, 255, 255), 1, fontCoca, "center", "center")
    end
    if textoAbajo then
        dxDrawText(textoAbajo, sx, sy + h / 2 + 14, sx, sy + h / 2 + 14,
            tocolor(255, 255, 255), 1, fontCoca, "center", "center")
    end
end

local function cursorSobre(x, y, w, h)
    if not isCursorShowing() then return false end
    local cx, cy = getCursorPosition()
    local sw, sh = guiGetScreenSize()
    cx, cy = cx * sw, cy * sh
    return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

local function dibujarBoton(x, y, w, h, texto)
    -- Al pasar el cursor por encima cambia el alpha
    local hover = cursorSobre(x, y, w, h)
    local alpha = hover and 255 or 160

    if imgBoton then
        dxDrawImage(x, y, w, h, imgBoton, 0, 0, 0, tocolor(255, 255, 255, alpha))
    else
        dxDrawRectangle(x, y, w, h, tocolor(90, 90, 90, alpha))
    end
    dxDrawText(texto, x, y, x + w, y + h, tocolor(255, 255, 255, alpha), 1, fontCoca, "center", "center")
end

local function dibujarPanel()
    local sw, sh = guiGetScreenSize()
    local pw, ph = 560, 330
    local px, py = (sw - pw) / 2, (sh - ph) / 2

    if imgFondo then
        dxDrawImage(px, py, pw, ph, imgFondo)
    else
        dxDrawRectangle(px, py, pw, ph, tocolor(10, 10, 15, 240))
    end
    -- Borde
    dxDrawRectangle(px, py, pw, 2, tocolor(60, 130, 255, 255))
    dxDrawRectangle(px, py + ph - 2, pw, 2, tocolor(60, 130, 255, 255))
    dxDrawRectangle(px, py, 2, ph, tocolor(60, 130, 255, 255))
    dxDrawRectangle(px + pw - 2, py, 2, ph, tocolor(60, 130, 255, 255))

    dxDrawText("VENTA DE META", px, py + 18, px + pw, py + 48,
        tocolor(60, 130, 255), 1, fontCocaTitle, "center", "center")

    if imgCamion then
        dxDrawImage(px + pw / 2 - 48, py + 55, 96, 64, imgCamion)
    end

    local texto =
        "Tienes x" .. panelMetas .. " bolsas de meta. Se necesitan x" .. VENTA.META_REQUERIDA .. ".\n\n" ..
        "Al aceptar, la carga se montará en tu vehículo y\n" ..
        "deberás llevarla hasta el punto marcado. Todo el\n" ..
        "servidor verá la ubicación de tu vehículo en el mapa.\n" ..
        "Si el vehículo es destruido pierdes la carga.\n" ..
        "¡No mueras o cualquiera podrá quedarse con ella!"
    dxDrawText(texto, px + 30, py + 128, px + pw - 30, py + ph - 90,
        tocolor(230, 230, 230), 1, fontCocaSmall, "center", "top")

    dxDrawText("Destino al azar · Tiempo límite: " .. formatearTiempo(VENTA.TIEMPO_LIMITE),
        px, py + ph - 88, px + pw, py + ph - 68,
        tocolor(255, 200, 60), 1, fontCocaSmall, "center", "center")

    local bw, bh = 170, 46
    local by = py + ph - bh - 16
    panelBotones.aceptar = { x = px + pw / 2 - bw - 15, y = by, w = bw, h = bh }
    panelBotones.cerrar  = { x = px + pw / 2 + 15, y = by, w = bw, h = bh }

    dibujarBoton(panelBotones.aceptar.x, panelBotones.aceptar.y, bw, bh, "ACEPTAR")
    dibujarBoton(panelBotones.cerrar.x, panelBotones.cerrar.y, bw, bh, "CERRAR")
end

-- Linea de ruta (GPS) hacia el destino, como la del trabajo de basurero
local function dibujarRutaCamion()
    if not enCamionVenta() or not ventaDestino then return end
    local veh = getPedOccupiedVehicle(localPlayer)
    if not isElement(veh) then return end

    local vx, vy, vz = getElementPosition(veh)
    local d = ventaDestino
    dxDrawLine3D(vx, vy, vz + 0.25, d.x, d.y, d.z + 0.15, tocolor(255, 200, 0, 170), 2.2)

    -- Marca del punto de llegada
    dibujarImagenMundo(d.x, d.y, d.z + 2.0, imgCamion, IMG_W, IMG_H, "Punto de entrega", nil)

    -- Contador minimalista del tiempo de entrega
    local restante = ventaFinTick - getTickCount()
    if restante < 0 then restante = 0 end
    local sw, sh = guiGetScreenSize()
    dxDrawText("Entrega de carga", 0, sh * 0.80, sw, sh * 0.80,
        tocolor(255, 255, 255, 220), 1, fontCocaSmall, "center", "center")
    local color = restante <= VENTA.AVISO_RESTANTE and tocolor(255, 90, 90, 230) or tocolor(180, 180, 180, 200)
    dxDrawText(formatearTiempo(restante), 0, sh * 0.80 + 18, sw, sh * 0.80 + 18,
        color, 0.9, fontCocaSmall, "center", "center")
end

local function onRender()
    local px, py, pz = getElementPosition(localPlayer)

    -- Plantas
    for planta, info in pairs(plantas) do
        if not isElement(planta) then
            plantas[planta] = nil
        else
            local wx, wy, wz = getElementPosition(planta)
            if getDistanceBetweenPoints3D(px, py, pz, wx, wy, wz) < DIST_RENDER then
                if info.estado == "creciendo" then
                    local restante = info.finTick - getTickCount()
                    if restante < 0 then restante = 0 end
                    dibujarImagenMundo(wx, wy, wz + 1.4, imgCreciendo, IMG_W, IMG_H, nil, formatearTiempo(restante))
                elseif info.estado == "lista" then
                    dibujarImagenMundo(wx, wy, wz + 1.4, imgLista, IMG_W, IMG_H, "/recortar", nil)
                elseif info.estado == "recortada" then
                    dibujarImagenMundo(wx, wy, wz + 1.4, imgLista, IMG_W, IMG_H, "/recoger", nil)
                end
            end
        end
    end

    -- Punto de entrega del paquete (siempre visible; solo da la meta
    -- si llevas el paquete en la mano, eso lo valida el server)
    if cercaDePunto(ENTREGA, DIST_ENTREGA) then
        dibujarImagenMundo(ENTREGA.x, ENTREGA.y, ENTREGA.z + 1.0, imgEntrega, IMG_ENTREGA_W, IMG_ENTREGA_H, "Entrega", nil)
    end

    -- HUD minimalista de la zona de cosecha
    if estaEnZonaCosecha() then
        local sw, sh = guiGetScreenSize()
        local numPlantas = tonumber(getElementData(localPlayer, "coca:plantas")) or 0
        dxDrawText("Zona Cosecha", 0, sh * 0.855, sw, sh * 0.855,
            tocolor(255, 255, 255, 220), 1, fontCocaSmall, "center", "center")
        dxDrawText("Plantas en cosecha: " .. numPlantas .. "/" .. SETTINGS.MAX_PLANTAS,
            0, sh * 0.855 + 18, sw, sh * 0.855 + 18,
            tocolor(180, 180, 180, 200), 0.8, fontCocaSmall, "center", "center")
    end

    -- Tarjetas de items gastados (gradiente rojo, estilo inventario)
    if next(gastados) then
        local sw, sh = guiGetScreenSize()
        local now = getTickCount()

        -- Eliminar las tarjetas vencidas
        for i = #gastados, 1, -1 do
            if now - gastados[i].inicio >= GASTADO_DURACION then
                table.remove(gastados, i)
            end
        end

        local n = #gastados
        if n > 0 then
            local cw, ch, gap = 120, 156, 8
            local totalW = n * cw + (n - 1) * gap
            local startX = (sw - totalW) / 2
            -- Un poco mas arriba del texto "Zona Cosecha"
            local baseY = sh * 0.855 - ch - 20

            for i, g in ipairs(gastados) do
                local t = now - g.inicio
                local frac = t / GASTADO_DURACION

                -- Animacion: sube al aparecer y baja al desaparecer
                local desliz, alpha = 0, 255
                if frac < 0.15 then
                    local p = frac / 0.15
                    desliz = (1 - p) * 30
                    alpha = math.floor(255 * p)
                elseif frac > 0.8 then
                    local p = (frac - 0.8) / 0.2
                    desliz = p * 30
                    alpha = math.floor(255 * (1 - p))
                end

                local cx = startX + (i - 1) * (cw + gap)
                local cy = baseY + desliz

                dibujarGradiente(cx, cy, cw, ch, alpha, g.tipo)

                dxDrawText(g.tipo == "ganado" and "GANADO" or "GASTADO",
                    cx + 10, cy + 10, cx + cw - 10, cy + 24,
                    tocolor(255, 255, 255, alpha), 0.72, fontCocaSmall, "left", "top")
                dxDrawText("x" .. g.cantidad, cx + 10, cy + 26, cx + cw - 10, cy + 40,
                    tocolor(255, 255, 255, alpha), 0.72, fontCocaSmall, "left", "top")

                local ruta = exports.items:getImage(g.itemId, g.valor, g.nombre)
                if ruta then
                    dxDrawImage(cx + (cw - 64) / 2, cy + 46, 64, 64, ruta, 0, 0, 0, tocolor(255, 255, 255, alpha))
                end

                local nombre = g.nombre or exports.items:getName(g.itemId) or ""
                dxDrawText(string.upper(nombre), cx + 6, cy + ch - 30, cx + cw - 6, cy + ch - 8,
                    tocolor(255, 255, 255, alpha), 0.6, fontCocaSmall, "center", "center", true)
            end
        end
    end

    -- Punto de venta (imagen del camion sobre el marker invisible)
    if cercaDePunto(VENTA.MARKER, DIST_ENTREGA) then
        dibujarImagenMundo(VENTA.MARKER.x, VENTA.MARKER.y, VENTA.MARKER.z + 1.0, imgCamion, IMG_ENTREGA_W, IMG_ENTREGA_H, "Vender", nil)
    end

    -- Ruta del camion de venta
    dibujarRutaCamion()

    -- Panel de venta
    if panelVisible then
        dibujarPanel()
    end

    -- Barra de progreso
    if progressActive then
        local now = getTickCount()
        if now >= progressEnd then
            progressActive = false
        else
            local frac = (now - progressStart) / (progressEnd - progressStart)
            local sw, sh = guiGetScreenSize()
            local bw, bh = 320, 24
            -- Abajo del HUD de zona y de las tarjetas, para que no se crucen
            local bx, by = (sw - bw) / 2, sh * 0.92
            local borde = 2

            -- Bordes
            dxDrawRectangle(bx - borde, by - borde, bw + borde * 2, borde, tocolor(255, 255, 255, 220))
            dxDrawRectangle(bx - borde, by + bh, bw + borde * 2, borde, tocolor(255, 255, 255, 220))
            dxDrawRectangle(bx - borde, by, borde, bh, tocolor(255, 255, 255, 220))
            dxDrawRectangle(bx + bw, by, borde, bh, tocolor(255, 255, 255, 220))

            dxDrawRectangle(bx, by, bw, bh, tocolor(30, 30, 30, 220))
            dxDrawRectangle(bx, by, bw * frac, bh, tocolor(60, 130, 255, 230))
            dxDrawText(progressText, bx, by - 30, bx + bw, by - 4,
                tocolor(255, 255, 255), 1, fontCocaSmall, "center", "center")
        end
    end
end

local function syncRender()
    local need = hayAlgoQueDibujar()
    if need and not renderHooked then
        addEventHandler("onClientRender", root, onRender)
        renderHooked = true
    elseif not need and renderHooked then
        removeEventHandler("onClientRender", root, onRender)
        renderHooked = false
    end
end

setTimer(syncRender, 250, 0)

-- Refrescar el render al instante al subir/bajar del vehiculo o al
-- cambiar la marca de mision (evita que la ruta aparezca a medias)
addEventHandler("onClientVehicleEnter", root, function(player)
    if player == localPlayer then
        syncRender()
    end
end)

addEventHandler("onClientVehicleExit", root, function(player)
    if player == localPlayer then
        syncRender()
    end
end)

addEventHandler("onClientElementDataChange", root, function(dataName)
    if dataName == "coca:ventaCamion" then
        syncRender()
    end
end)

----------------------------------------------------------------
-- PANEL DE VENTA (clicks)
----------------------------------------------------------------
local function cerrarPanel()
    panelVisible = false
    showCursor(false)
    syncRender()
end

local function clickEnBoton(mx, my, b)
    return b and mx >= b.x and mx <= b.x + b.w and my >= b.y and my <= b.y + b.h
end

addEventHandler("onClientClick", root, function(button, state, mx, my)
    if not panelVisible or button ~= "left" or state ~= "down" then return end

    if clickEnBoton(mx, my, panelBotones.aceptar) then
        cerrarPanel()
        triggerServerEvent("coca:aceptarVenta", resourceRoot)
    elseif clickEnBoton(mx, my, panelBotones.cerrar) then
        cerrarPanel()
    end
end)

addEvent("coca:abrirPanel", true)
addEventHandler("coca:abrirPanel", resourceRoot, function(cantidadMetas)
    panelMetas = tonumber(cantidadMetas) or 0
    panelVisible = true
    showCursor(true)
    syncRender()
end)

----------------------------------------------------------------
-- EVENTOS DESDE EL SERVIDOR
----------------------------------------------------------------
addEvent("coca:add", true)
addEventHandler("coca:add", resourceRoot, function(planta, restanteMs, estado)
    if not isElement(planta) then return end
    plantas[planta] = {
        estado = estado or "creciendo",
        finTick = getTickCount() + (tonumber(restanteMs) or 0),
    }
    syncRender()
end)

addEvent("coca:estado", true)
addEventHandler("coca:estado", resourceRoot, function(planta, estado)
    if plantas[planta] then
        plantas[planta].estado = estado
    end
end)

addEvent("coca:remove", true)
addEventHandler("coca:remove", resourceRoot, function(planta)
    plantas[planta] = nil
    syncRender()
end)

addEvent("coca:progreso", true)
addEventHandler("coca:progreso", resourceRoot, function(ms, texto)
    progressStart = getTickCount()
    progressEnd = progressStart + (tonumber(ms) or 0)
    progressText = tostring(texto or "")
    progressActive = true
    syncRender()
end)

addEvent("coca:progresoCancelar", true)
addEventHandler("coca:progresoCancelar", resourceRoot, function()
    progressActive = false
    syncRender()
end)

-- Tarjeta de item gastado (gradiente rojo)
addEvent("coca:gastado", true)
addEventHandler("coca:gastado", resourceRoot, function(itemId, cantidad)
    table.insert(gastados, {
        itemId = tonumber(itemId),
        cantidad = tonumber(cantidad) or 1,
        inicio = getTickCount(),
        tipo = "gastado",
    })
    syncRender()
end)

-- Tarjeta de item ganado (gradiente verde, recompensa de la caja)
addEvent("coca:ganado", true)
addEventHandler("coca:ganado", resourceRoot, function(itemId, cantidad, valor, nombre)
    table.insert(gastados, {
        itemId = tonumber(itemId),
        cantidad = tonumber(cantidad) or 1,
        valor = valor,
        nombre = nombre,
        inicio = getTickCount(),
        tipo = "ganado",
    })
    syncRender()
end)

-- Sonidito al empezar a cosechar
addEvent("coca:notify", true)
addEventHandler("coca:notify", resourceRoot, function()
    playSound("notify.ogg")
end)

-- Sonido de tijeras al recortar (3D, se escucha fuerte de cerca)
addEvent("coca:sonidoTijeras", true)
addEventHandler("coca:sonidoTijeras", resourceRoot, function(x, y, z)
    local px, py, pz = getElementPosition(localPlayer)
    if getDistanceBetweenPoints3D(px, py, pz, x, y, z) > 40 then return end
    local sonido = playSound3D("tijeras.mp3", x, y, z)
    if sonido then
        setSoundVolume(sonido, 2.0)
        setSoundMaxDistance(sonido, 35)
    end
end)

-- Efecto leve de quemado en el punto de entrega
addEvent("coca:efectoEntrega", true)
addEventHandler("coca:efectoEntrega", resourceRoot, function()
    if not cercaDePunto(ENTREGA, 60) then return end
    local efecto = createEffect("fire", ENTREGA.x, ENTREGA.y, ENTREGA.z - 0.5)
    if efecto then
        setTimer(function()
            if isElement(efecto) then
                destroyElement(efecto)
            end
        end, 5000, 1)
    end
end)

-- Inicio de la venta: guarda el destino elegido al azar y el tiempo limite
addEvent("coca:ventaInicio", true)
addEventHandler("coca:ventaInicio", resourceRoot, function(destino, tiempoLimite)
    ventaDestino = destino
    ventaFinTick = getTickCount() + tiempoLimite
    syncRender()
end)

addEvent("coca:ventaFin", true)
addEventHandler("coca:ventaFin", resourceRoot, function()
    ventaDestino = nil
    ventaFinTick = 0
    syncRender()
end)

-- Pedir plantas existentes al entrar
addEventHandler("onClientResourceStart", resourceRoot, function()
    triggerServerEvent("coca:solicitarSync", resourceRoot)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if renderHooked then
        removeEventHandler("onClientRender", root, onRender)
    end
    if panelVisible then
        showCursor(false)
    end
end)
