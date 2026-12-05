----------------------------------------------------------------
-- SISTEMA DE PRODUCCION DE COCA
-- Flujo: /cosechar -> planta crece 2 min -> /recortar -> /recoger
--        -> llevar el paquete al punto de entrega -> item meta
-- Venta: panel en el marker -> camion con remolque -> destino
--        -> cajas con dinero e items
-- Toda la configuracion esta en settings.lua
----------------------------------------------------------------

local ENTREGA = SETTINGS.ENTREGA
local VENTA   = SETTINGS.VENTA

local TIEMPO_PLANTADO    = SETTINGS.TIEMPOS.PLANTADO
local TIEMPO_CRECIMIENTO = SETTINGS.TIEMPOS.CRECIMIENTO
local TIEMPO_RECORTE     = SETTINGS.TIEMPOS.RECORTE
local TICK_CRECIMIENTO   = SETTINGS.TIEMPOS.TICK

local ITEM_SEMILLA  = SETTINGS.ITEMS.SEMILLA
local ITEM_REGADERA = SETTINGS.ITEMS.REGADERA
local ITEM_TIJERAS  = SETTINGS.ITEMS.TIJERAS
local ITEM_META     = SETTINGS.ITEMS.META
local ARMA_PALA     = SETTINGS.ARMA_PALA
local MAX_PLANTAS   = SETTINGS.MAX_PLANTAS

local MODELO_PLANTA  = SETTINGS.MODELOS.PLANTA
local MODELO_PAQUETE = SETTINGS.MODELOS.PAQUETE

local ESCALA_MIN, ESCALA_MAX = SETTINGS.ESCALA.MIN, SETTINGS.ESCALA.MAX

----------------------------------------------------------------

local colCoca = createColRectangle(SETTINGS.COL.x, SETTINGS.COL.y, SETTINGS.COL.w, SETTINGS.COL.h)

local plantas    = {} -- [planta] = { dueno, estado, finTime, timerCrecer, inicio }
local cosechando = {} -- [player] = true
local recortando = {} -- [player] = true
local cargando   = {} -- [player] = objeto paquete

local markerEntrega = createMarker(ENTREGA.x, ENTREGA.y, ENTREGA.z - 1, "cylinder", 3.5, 0, 0, 0, 0)
local markerVenta = createMarker(VENTA.MARKER.x, VENTA.MARKER.y, VENTA.MARKER.z - 1, "cylinder", 3.0, 0, 0, 0, 0)

-- Radar area roja sobre la zona de cultivo
local ra = SETTINGS.RADAR_AREA
createRadarArea(SETTINGS.COL.x, SETTINGS.COL.y, SETTINGS.COL.w, SETTINGS.COL.h, ra.r, ra.g, ra.b, ra.alpha)

-- Mesa blanca junto al punto de entrega
local mesa = SETTINGS.MESA
createObject(mesa.modelo, mesa.x, mesa.y, mesa.z, 0, 0, mesa.rot)

local function notifyInfo(player, msg)
    exports["crp_notify"]:AddInfo(player, "Producción", msg)
end

local function notifyError(player, msg)
    exports["crp_notify"]:AddError(player, "Producción", msg)
end

local function notifySuccess(player, msg)
    exports["crp_notify"]:AddSuccess(player, "Producción", msg)
end

local function estaEnCol(player)
    return isElement(player) and isElementWithinColShape(player, colCoca)
end

-- Validacion comun anti-cheat para los comandos de produccion
local function puedeActuar(player)
    if not isElement(player) then return false end
    if getElementData(player, "muerto") == true then
        notifyError(player, "No puedes hacer esto estando muerto.")
        return false
    end
    if isPedInVehicle(player) then
        notifyError(player, "No puedes hacer esto dentro de un vehículo.")
        return false
    end
    if cosechando[player] or recortando[player] then
        notifyInfo(player, "Ya estás ocupado con otra acción.")
        return false
    end
    return true
end

-- Aviso a PD/Ejercito cuando alguien cosecha (1 vez cada 5 min por jugador)
local avisoCosechaTick = {} -- [player] = tick del ultimo aviso

local function avisarFacciones(player)
    local cfg = SETTINGS.AVISO_COSECHA
    local now = getTickCount()
    if avisoCosechaTick[player] and now - avisoCosechaTick[player] < cfg.cooldown then
        return
    end
    avisoCosechaTick[player] = now

    for _, p in ipairs(getElementsByType("player")) do
        for _, fid in ipairs(cfg.facciones) do
            if exports.factions:isPlayerInFaction(p, fid) then
                outputChatBox("[ALERTA] Se reporta actividad de cultivo ilegal en la zona roja del mapa.", p, 255, 60, 60)
                break
            end
        end
    end
end

local function contarPlantas(player)
    local n = 0
    for _, info in pairs(plantas) do
        if info.dueno == player then
            n = n + 1
        end
    end
    return n
end

-- Mantiene la data para el HUD de "Zona Cosecha"
local function actualizarContadorPlantas(player)
    if isElement(player) then
        setElementData(player, "coca:plantas", contarPlantas(player))
    end
end

-- Planta mas cercana del jugador con cierto estado (max 4m)
local function buscarPlantaCercana(player, estado)
    local x, y, z = getElementPosition(player)
    local mejor, mejorDist = nil, 4
    for planta, info in pairs(plantas) do
        if isElement(planta) and info.dueno == player and info.estado == estado then
            local px, py, pz = getElementPosition(planta)
            local dist = getDistanceBetweenPoints3D(px, py, pz, x, y, z)
            if dist < mejorDist then
                mejor, mejorDist = planta, dist
            end
        end
    end
    return mejor
end

local function limpiarPlanta(planta)
    local info = plantas[planta]
    local dueno = info and info.dueno
    if info then
        if info.timerCrecer and isTimer(info.timerCrecer) then
            killTimer(info.timerCrecer)
        end
        plantas[planta] = nil
    end
    if isElement(planta) then
        triggerClientEvent(root, "coca:remove", resourceRoot, planta)
        destroyElement(planta)
    end
    if dueno then
        actualizarContadorPlantas(dueno)
    end
end

local function quitarPaquete(player)
    local paquete = cargando[player]
    if paquete and isElement(paquete) then
        exports.pAttach:detach(paquete)
        destroyElement(paquete)
    end
    cargando[player] = nil
    if isElement(player) then
        setElementData(player, "coca:cargando", false)
    end
end

----------------------------------------------------------------
-- /cosechar
----------------------------------------------------------------
addCommandHandler("cosechar", function(player)
    if not puedeActuar(player) then return end
    if cargando[player] then
        notifyError(player, "Ya llevas un paquete, ve al punto de entrega.")
        return
    end
    if contarPlantas(player) >= MAX_PLANTAS then
        notifyError(player, "Ya tienes el máximo de " .. MAX_PLANTAS .. " plantas.")
        return
    end
    if not estaEnCol(player) then
        notifyError(player, "Debes estar dentro de la zona de cultivo.")
        return
    end
    if getPedWeapon(player) ~= ARMA_PALA then
        notifyError(player, "Necesitas tener la pala en la mano.")
        return
    end

    local tieneSemilla = exports.items:has(player, ITEM_SEMILLA)
    local tieneRegadera = exports.items:has(player, ITEM_REGADERA)
    if not (tieneSemilla and tieneRegadera) then
        notifyError(player, "Necesitas una Semilla de Meta y una Regadera de Plantas con agua.")
        return
    end

    -- Se consumen la semilla y la regadera
    -- (se busca el slot antes de cada take porque los indices cambian)
    local _, slotSemilla = exports.items:has(player, ITEM_SEMILLA)
    exports.items:take(player, slotSemilla)
    local hayRegadera, slotRegadera = exports.items:has(player, ITEM_REGADERA)
    if hayRegadera then
        exports.items:take(player, slotRegadera)
    end
    triggerClientEvent(player, "coca:gastado", resourceRoot, ITEM_SEMILLA, 1)
    triggerClientEvent(player, "coca:gastado", resourceRoot, ITEM_REGADERA, 1)

    cosechando[player] = true
    setElementFrozen(player, true)
    setPedAnimation(player, "BOMBER", "BOM_Plant_Loop", -1, true)
    triggerClientEvent(player, "coca:progreso", resourceRoot, TIEMPO_PLANTADO, "Cosechando...")
    triggerClientEvent(player, "coca:notify", resourceRoot)
    avisarFacciones(player)

    setTimer(function(plr)
        if not isElement(plr) then return end
        cosechando[plr] = nil
        setElementFrozen(plr, false)
        setPedAnimation(plr)

        -- Si salio del col durante el proceso se cancela
        if not estaEnCol(plr) then
            notifyError(plr, "Saliste de la zona, la cosecha fue cancelada.")
            return
        end

        local px, py, pz = getElementPosition(plr)
        local planta = createObject(MODELO_PLANTA, px, py, pz - 0.95)
        setObjectScale(planta, ESCALA_MIN)

        local info = {
            dueno = plr,
            estado = "creciendo",
            inicio = getTickCount(),
            finTime = getTickCount() + TIEMPO_CRECIMIENTO,
        }
        plantas[planta] = info
        actualizarContadorPlantas(plr)

        -- Crecimiento progresivo usando la escala
        info.timerCrecer = setTimer(function()
            if not isElement(planta) or not plantas[planta] then return end
            local transcurrido = getTickCount() - info.inicio
            local progreso = math.min(1, transcurrido / TIEMPO_CRECIMIENTO)
            setObjectScale(planta, ESCALA_MIN + (ESCALA_MAX - ESCALA_MIN) * progreso)

            if progreso >= 1 then
                if isTimer(info.timerCrecer) then
                    killTimer(info.timerCrecer)
                end
                info.timerCrecer = nil
                info.estado = "lista"
                triggerClientEvent(root, "coca:estado", resourceRoot, planta, "lista")
                if isElement(info.dueno) then
                    notifyInfo(info.dueno, "Una de tus plantas terminó de crecer. Usa /recortar cerca de ella.")
                end
            end
        end, TICK_CRECIMIENTO, 0)

        triggerClientEvent(root, "coca:add", resourceRoot, planta, TIEMPO_CRECIMIENTO, "creciendo")
        notifyInfo(plr, "Planta sembrada, crecerá en 2 minutos. No salgas de la zona.")
    end, TIEMPO_PLANTADO, 1, player)
end)

-- Al entrar a la zona: recordar el comando y el uso de entorno
local avisoZonaTick = {} -- [player] = tick (anti-spam entrando y saliendo)

addEventHandler("onColShapeHit", colCoca, function(el, matchingDimension)
    if not matchingDimension then return end
    if getElementType(el) ~= "player" then return end
    local now = getTickCount()
    if avisoZonaTick[el] and now - avisoZonaTick[el] < 30000 then return end
    avisoZonaTick[el] = now
    notifyInfo(el, "Zona de cultivo: el comando es /cosechar. No olvides el uso de entorno (/entorno).")
end)

-- Si el dueño sale del col mientras sus plantas crecen, se pierden
addEventHandler("onColShapeLeave", colCoca, function(el)
    if getElementType(el) ~= "player" then return end
    local perdidas = 0
    for planta, info in pairs(plantas) do
        if info.dueno == el and info.estado == "creciendo" then
            limpiarPlanta(planta)
            perdidas = perdidas + 1
        end
    end
    if perdidas > 0 then
        notifyError(el, "Saliste de la zona, perdiste " .. perdidas .. " planta(s) en crecimiento.")
    end
end)

----------------------------------------------------------------
-- /recortar
----------------------------------------------------------------
addCommandHandler("recortar", function(player)
    if not puedeActuar(player) then return end

    -- Se piden las tijeras al momento de hacer el comando
    if not exports.items:has(player, ITEM_TIJERAS) then
        notifyError(player, "Necesitas una tijera para recortar.")
        return
    end

    local planta = buscarPlantaCercana(player, "lista")
    if not planta then
        notifyError(player, "No hay ninguna planta tuya lista cerca.")
        return
    end

    -- Se consume la tijera
    local hayTijeras, slotTijeras = exports.items:has(player, ITEM_TIJERAS)
    if hayTijeras then
        exports.items:take(player, slotTijeras)
        triggerClientEvent(player, "coca:gastado", resourceRoot, ITEM_TIJERAS, 1)
    end

    recortando[player] = true
    setElementFrozen(player, true)
    setPedAnimation(player, "BOMBER", "BOM_Plant_Loop", -1, true) -- animacion agachado
    triggerClientEvent(player, "coca:progreso", resourceRoot, TIEMPO_RECORTE, "Recortando...")
    -- Sonido de tijeras para los jugadores cercanos
    local x, y, z = getElementPosition(player)
    triggerClientEvent(root, "coca:sonidoTijeras", resourceRoot, x, y, z)

    setTimer(function(plr, obj)
        recortando[plr] = nil
        if isElement(plr) then
            setElementFrozen(plr, false)
            setPedAnimation(plr)
        end
        if isElement(obj) and plantas[obj] then
            plantas[obj].estado = "recortada"
            triggerClientEvent(root, "coca:estado", resourceRoot, obj, "recortada")
            if isElement(plr) then
                notifySuccess(plr, "Planta recortada. Usa /recoger para llevarte el paquete.")
            end
        end
    end, TIEMPO_RECORTE, 1, player, planta)
end)

----------------------------------------------------------------
-- /recoger
----------------------------------------------------------------
addCommandHandler("recoger", function(player)
    if not puedeActuar(player) then return end
    if cargando[player] then
        notifyError(player, "Ya llevas un paquete encima.")
        return
    end

    local planta = buscarPlantaCercana(player, "recortada")
    if not planta then
        notifyError(player, "No hay ninguna planta tuya recortada cerca.")
        return
    end

    limpiarPlanta(planta)

    -- Animacion de recoger y luego el paquete en la mano derecha
    setPedAnimation(player, "CARRY", "liftup", 1200, false, false, false)

    setTimer(function(plr)
        if not isElement(plr) or cargando[plr] then return end

        local x, y, z = getElementPosition(plr)
        local paquete = createObject(MODELO_PAQUETE, x, y, z)
        setObjectScale(paquete, 0.6)
        exports.pAttach:attach(paquete, plr, "right-hand", 0.02, 0.05, 0.08, 0, 0, 0)
        cargando[plr] = paquete
        setElementData(plr, "coca:cargando", true)

        setPedAnimation(plr)
        notifyInfo(plr, "Lleva el paquete al punto de entrega marcado en la zona.")
    end, 1200, 1, player)
end)

----------------------------------------------------------------
-- ENTREGA DEL PAQUETE
----------------------------------------------------------------
addEventHandler("onMarkerHit", markerEntrega, function(el, matchingDimension)
    if not matchingDimension then return end
    if getElementType(el) ~= "player" then return end
    if not cargando[el] then return end
    if getElementData(el, "muerto") == true then return end
    if isPedInVehicle(el) then return end

    quitarPaquete(el)

    -- El efecto de quemado se crea en el cliente
    triggerClientEvent(root, "coca:efectoEntrega", resourceRoot)

    exports.items:give(el, ITEM_META, 1)
    notifySuccess(el, "Entregaste el paquete y recibiste 1 Bolsa de meta(5rayas).")
end)

----------------------------------------------------------------
-- VENTA DE META (mision del camion)
----------------------------------------------------------------
local venta = nil -- { vendedor, vehiculo, blip, timer, publico, fase, caja, esperando }

-- El vehiculo es del jugador, no se destruye: solo se le quita la marca de mision
local function desmarcarVehiculo()
    if venta and isElement(venta.vehiculo) then
        setElementData(venta.vehiculo, "coca:ventaCamion", false)
    end
end

local function limpiarVenta()
    if not venta then return end
    if venta.timer and isTimer(venta.timer) then
        killTimer(venta.timer)
    end
    if isElement(venta.blip) then destroyElement(venta.blip) end
    if isElement(venta.blipDestino) then destroyElement(venta.blipDestino) end
    desmarcarVehiculo()
    if venta.caja and isElement(venta.caja.obj) then
        destroyElement(venta.caja.obj)
    end
    venta = nil
    triggerClientEvent(root, "coca:ventaFin", resourceRoot)
end

-- Requisito de facciones en linea (basta con que una cumpla su cantidad)
local function hayFaccionesSuficientes()
    for _, req in ipairs(VENTA.REQUISITO_FACCIONES) do
        local n = 0
        for _, p in ipairs(getElementsByType("player")) do
            if exports.factions:isPlayerInFaction(p, req.id) then
                n = n + 1
            end
        end
        if n >= req.cantidad then
            return true
        end
    end
    return false
end

local function textoRequisitoFacciones()
    local partes = {}
    for _, req in ipairs(VENTA.REQUISITO_FACCIONES) do
        table.insert(partes, req.cantidad .. " de " .. req.nombre)
    end
    return table.concat(partes, " o ")
end

local function enVehiculoPermitido(player)
    local veh = getPedOccupiedVehicle(player)
    if not veh or getPedOccupiedVehicleSeat(player) ~= 0 then
        return nil
    end
    if not VENTA.VEHICULOS[getElementModel(veh)] then
        return nil
    end
    return veh
end

local function notificarTodos(msg)
    for _, p in ipairs(getElementsByType("player")) do
        exports["crp_notify"]:AddInfo(p, "Venta de Droga", msg)
    end
end

local function hacerVentaPublica(motivo)
    if not venta or venta.publico then return end
    venta.publico = true
    if venta.esperando and isElement(venta.esperando.player) then
        triggerClientEvent(venta.esperando.player, "coca:progresoCancelar", resourceRoot)
    end
    venta.esperando = nil
    -- Al morir el vendedor se quitan los blips
    if isElement(venta.blip) then
        destroyElement(venta.blip)
        venta.blip = nil
    end
    if isElement(venta.blipDestino) then
        destroyElement(venta.blipDestino)
        venta.blipDestino = nil
    end
    outputChatBox("[VENTA] " .. motivo .. " La carga queda libre, cualquiera puede reclamarla.", root, 255, 120, 0)
end

local function entregarCaja(player)
    local cfg = VENTA.CAJA
    if cfg.dinero and cfg.dinero > 0 then
        exports.players:giveMoney(player, cfg.dinero)
        notifySuccess(player, "Encontraste $" .. cfg.dinero .. " en la caja.")
    end
    for _, it in ipairs(cfg.items or {}) do
        -- Cantidad al azar entre min y max
        local cantidad = math.random(it.min or it.cantidad or 1, it.max or it.cantidad or 1)
        for _ = 1, cantidad do
            -- Mismo formato que la fabrica: give(player, id, value, nombre, value2)
            exports.items:give(player, it.id, it.value or 1, it.nombre or "Item", it.value2 or 1)
        end
        triggerClientEvent(player, "coca:ganado", resourceRoot, it.id, cantidad, it.value, it.nombre)
    end
end

local function crearCaja()
    venta.fase = "cajas"
    local pos = venta.cajaPos
    venta.caja = {
        obj = createObject(VENTA.CAJA_MODELO, pos.x, pos.y, pos.z),
    }
    venta.esperando = nil

    if isElement(venta.vendedor) then
        notifySuccess(venta.vendedor, "Llegaste con la carga. Espera " ..
            math.ceil(VENTA.CAJA.espera / 60000) .. " minuto(s) junto a la caja para recibir la recompensa.")
    end
end

-- Devuelve el jugador que puede reclamar la caja y esta junto a ella
local function buscarReclamante()
    local pos = venta.cajaPos
    for _, p in ipairs(getElementsByType("player")) do
        if getElementData(p, "muerto") ~= true and (venta.publico or p == venta.vendedor) then
            local x, y, z = getElementPosition(p)
            if getDistanceBetweenPoints3D(x, y, z, pos.x, pos.y, pos.z) <= VENTA.CAJA.radio then
                return p
            end
        end
    end
    return nil
end

local function tickCajas()
    local cfg = VENTA.CAJA
    local reclamante = buscarReclamante()

    if not reclamante then
        -- Se fue de la caja: se cancela la espera
        if venta.esperando then
            if isElement(venta.esperando.player) then
                notifyError(venta.esperando.player, "Te alejaste de la caja, la espera se canceló.")
                triggerClientEvent(venta.esperando.player, "coca:progresoCancelar", resourceRoot)
            end
            venta.esperando = nil
        end
        return
    end

    if not venta.esperando or venta.esperando.player ~= reclamante then
        -- Empieza la espera de este jugador
        venta.esperando = { player = reclamante, inicio = getTickCount() }
        notifyInfo(reclamante, "Espera junto a la caja para asegurar la carga...")
        triggerClientEvent(reclamante, "coca:progreso", resourceRoot, cfg.espera, "Asegurando la carga...")
        return
    end

    -- Espera cumplida
    if getTickCount() - venta.esperando.inicio >= cfg.espera then
        local player = venta.esperando.player
        entregarCaja(player)
        triggerEvent("f3logros:progress", player, "coca", 1)
        limpiarVenta()
    end
end

local function tickVenta()
    if not venta then return end

    -- Verificar constantemente si el vendedor murio (data "muerto")
    if not isElement(venta.vendedor) then
        hacerVentaPublica("El vendedor se desconectó.")
    elseif getElementData(venta.vendedor, "muerto") == true then
        hacerVentaPublica("El vendedor ha muerto.")
    end

    if venta.fase == "cajas" then
        tickCajas()
        return
    end

    if venta.fase ~= "conduciendo" then return end

    -- Vehiculo destruido = venta fallida
    if not isElement(venta.vehiculo) then
        outputChatBox("[VENTA] El vehículo de la carga fue destruido, la venta fracasó.", root, 255, 60, 60)
        limpiarVenta()
        return
    end

    -- Tiempo limite de entrega
    local transcurrido = getTickCount() - venta.inicio
    if transcurrido >= VENTA.TIEMPO_LIMITE then
        outputChatBox("[VENTA] Se acabó el tiempo, la carga se perdió.", root, 255, 60, 60)
        if isElement(venta.vendedor) then
            notifyError(venta.vendedor, "No llegaste a tiempo, perdiste la carga.")
        end
        limpiarVenta()
        return
    end

    -- Aviso cuando queden 3 minutos
    if not venta.aviso3min and VENTA.TIEMPO_LIMITE - transcurrido <= VENTA.AVISO_RESTANTE then
        venta.aviso3min = true
        local minutos = math.ceil(VENTA.AVISO_RESTANTE / 60000)
        outputChatBox("[VENTA] Le quedan " .. minutos .. " minutos al conductor para llegar al punto.", root, 255, 160, 0)
    end

    -- Llegada al destino
    local cx, cy, cz = getElementPosition(venta.vehiculo)
    local d = venta.destino
    if getDistanceBetweenPoints3D(cx, cy, cz, d.x, d.y, d.z) <= d.radio then
        desmarcarVehiculo()
        venta.vehiculo = nil

        -- El blip pasa del vehiculo a la caja y se mantiene hasta
        -- que reclamen la caja o el vendedor muera
        if isElement(venta.blip) then destroyElement(venta.blip) end
        venta.blip = createBlip(venta.cajaPos.x, venta.cajaPos.y, venta.cajaPos.z, VENTA.BLIP_ICONO)
        if isElement(venta.blipDestino) then
            destroyElement(venta.blipDestino)
            venta.blipDestino = nil
        end
        triggerClientEvent(root, "coca:ventaFin", resourceRoot)

        crearCaja()
    end
end

addEventHandler("onMarkerHit", markerVenta, function(el, matchingDimension)
    if not matchingDimension then return end
    if getElementType(el) ~= "player" then return end

    if venta then
        notifyError(el, "Ya hay una venta en curso, espera a que termine.")
        return
    end

    -- Hay que llegar conduciendo un vehiculo permitido
    if not enVehiculoPermitido(el) then
        notifyError(el, "Necesitas llegar conduciendo un vehículo de carga válido.")
        return
    end

    if not hayFaccionesSuficientes() then
        notifyError(el, "Se necesitan al menos " .. textoRequisitoFacciones() .. " en línea para vender.")
        return
    end

    local cantidad = exports.items:count(el, ITEM_META)
    if cantidad < VENTA.META_REQUERIDA then
        notifyError(el, "Necesitas x" .. VENTA.META_REQUERIDA .. " de meta para vender (tienes x" .. cantidad .. ").")
        return
    end

    triggerClientEvent(el, "coca:abrirPanel", resourceRoot, cantidad)
end)

addEvent("coca:aceptarVenta", true)
addEventHandler("coca:aceptarVenta", resourceRoot, function()
    if not client then return end
    local player = client

    if venta then
        notifyError(player, "Ya hay una venta en curso.")
        return
    end

    -- Anti-cheat: el evento solo es valido junto al marker de venta y vivo
    if getElementData(player, "muerto") == true then return end
    local px, py, pz = getElementPosition(player)
    if getDistanceBetweenPoints3D(px, py, pz, VENTA.MARKER.x, VENTA.MARKER.y, VENTA.MARKER.z) > 15 then
        return
    end

    local cantidad = exports.items:count(player, ITEM_META)
    if cantidad < VENTA.META_REQUERIDA then
        notifyError(player, "Necesitas x" .. VENTA.META_REQUERIDA .. " de meta para vender.")
        return
    end

    -- Debe seguir conduciendo un vehiculo permitido
    local vehiculo = enVehiculoPermitido(player)
    if not vehiculo then
        notifyError(player, "Debes estar conduciendo un vehículo de carga válido para aceptar.")
        return
    end

    if not hayFaccionesSuficientes() then
        notifyError(player, "Se necesitan al menos " .. textoRequisitoFacciones() .. " en línea para vender.")
        return
    end

    -- Quitar las metas
    for i = 1, VENTA.META_REQUERIDA do
        local hay, slot = exports.items:has(player, ITEM_META)
        if hay then
            exports.items:take(player, slot)
        end
    end

    -- La carga va en el vehiculo del jugador
    setElementData(vehiculo, "coca:ventaCamion", true)

    -- Ruta al azar
    local ruta = VENTA.RUTAS[math.random(#VENTA.RUTAS)]

    -- Blip 51 que sigue al vehiculo, visible para todos
    local blip = createBlipAttachedTo(vehiculo, VENTA.BLIP_ICONO)
    -- Blip 41 fijo en el punto de llegada (GPS)
    local blipDestino = createBlip(ruta.destino.x, ruta.destino.y, ruta.destino.z, VENTA.BLIP_DESTINO)

    venta = {
        vendedor = player,
        vehiculo = vehiculo,
        blip = blip,
        blipDestino = blipDestino,
        destino = ruta.destino,
        cajaPos = ruta.caja,
        inicio = getTickCount(),
        aviso3min = false,
        publico = false,
        fase = "conduciendo",
        caja = nil,
        esperando = nil,
    }
    venta.timer = setTimer(tickVenta, 1000, 0)

    -- El cliente necesita el destino elegido para la linea de ruta y el contador
    triggerClientEvent(root, "coca:ventaInicio", resourceRoot, ruta.destino, VENTA.TIEMPO_LIMITE)

    -- Notificacion global de inicio de mision
    notificarTodos("¡Iniciaron la misión de venta de droga! Sigan el blip del vehículo en el mapa.")
    outputChatBox("[VENTA] Un cargamento de droga está en movimiento, sigan el blip.", root, 255, 120, 0)
    notifyInfo(player, "Lleva tu vehículo con la carga hasta el punto marcado. ¡No mueras!")
end)

----------------------------------------------------------------
-- SINCRONIZACION / LIMPIEZA
----------------------------------------------------------------
local syncTick = {} -- [player] = tick (anti-spam del sync)

addEvent("coca:solicitarSync", true)
addEventHandler("coca:solicitarSync", resourceRoot, function()
    if not client then return end
    local now = getTickCount()
    if syncTick[client] and now - syncTick[client] < 5000 then return end
    syncTick[client] = now
    for planta, info in pairs(plantas) do
        if isElement(planta) then
            local restante = math.max(0, info.finTime - getTickCount())
            triggerClientEvent(client, "coca:add", resourceRoot, planta, restante, info.estado)
        end
    end
    -- Si hay una venta en curso, mandar el destino y el tiempo restante
    if venta and venta.fase == "conduciendo" then
        local restante = math.max(0, VENTA.TIEMPO_LIMITE - (getTickCount() - venta.inicio))
        triggerClientEvent(client, "coca:ventaInicio", resourceRoot, venta.destino, restante)
    end
end)

addEventHandler("onPlayerQuit", root, function()
    cosechando[source] = nil
    recortando[source] = nil
    avisoCosechaTick[source] = nil
    avisoZonaTick[source] = nil
    syncTick[source] = nil
    quitarPaquete(source)
    for planta, info in pairs(plantas) do
        if info.dueno == source then
            limpiarPlanta(planta)
        end
    end
end)

addEventHandler("onPlayerWasted", root, function()
    if cargando[source] then
        quitarPaquete(source)
        notifyError(source, "Perdiste el paquete al morir.")
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for planta in pairs(plantas) do
        if isElement(planta) then
            destroyElement(planta)
        end
    end
    for player in pairs(cargando) do
        quitarPaquete(player)
    end
    limpiarVenta()
end)
