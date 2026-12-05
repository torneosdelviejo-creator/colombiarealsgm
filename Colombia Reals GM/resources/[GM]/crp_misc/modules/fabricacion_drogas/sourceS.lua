local posicionesMarkers = {  --  818.22265625, -1098.5341796875, 25.793300628662
    { x =  815.46484375, y = -1107.072265625, z = 25.789934158325, dimension = 0, interior = 0 },

    { x = 818.22265625, y = -1098.5341796875, z = 25.793300628662, dimension = 0, interior = 0 }
}

local cooldownFabricacion = {}
local TIEMPO_COOLDOWN = 120000 -- 2 minutos
local markersFabricacion = {}
local policiasRequeridos = 0
local temporizadoresFabricacion = {}

function obtenerPolicias()
    local cantidad = 0
    local jugadores = getElementsByType("player")
    for i = 1, #jugadores do
        local jugador = jugadores[i]
        if exports.factions and exports.factions:isPlayerInFaction(jugador, 1) then
            cantidad = cantidad + 1
        end
    end
    return cantidad
end

function esFaccionIlegal(jugador)
    if not isElement(jugador) then
        return false
    end
    if not exports.factions or not exports.factions.isPlayerInFactionType then
        return false
    end
    local tiposIlegales = { 3, 4, 5 }
    for i = 1, #tiposIlegales do
        local tipo = tiposIlegales[i]
        local exito, enFaccion = pcall(function()
            return exports.factions:isPlayerInFactionType(jugador, tipo)
        end)
        if exito and enFaccion then
            return true
        end
    end
    return false
end

function quitarMaterial(jugador, itemId, cantidad)
    local itemsJugador = exports.items:get(jugador)
    if not itemsJugador then
        return false
    end
    local quitados = 0
    for i = #itemsJugador, 1, -1 do
        if itemsJugador[i].item == itemId then
            exports.items:take(jugador, i)
            quitados = quitados + 1
            if quitados >= cantidad then
                break
            end
        end
    end
    return quitados >= cantidad
end

function alEntrarMarker(elemento, mismoDimension)
    if mismoDimension and isElement(elemento) and getElementType(elemento) == "player" then
        if not esFaccionIlegal(elemento) then
            exports.crp_notify:AddError(elemento, "Fabricacion", "Solo miembros de facciones ilegales pueden usar esta mesa.")
            return
        end
        local cantidadPolicias = obtenerPolicias()
        if cantidadPolicias < policiasRequeridos then
            exports.crp_notify:AddError(elemento, "Fabricacion", "No hay suficientes policias conectados.")
            return
        end
        triggerClientEvent(elemento, "fabricarDrogas:abrirPanel", elemento)
    end
end

function alSalirMarker(elemento, mismoDimension)
    if mismoDimension and isElement(elemento) and getElementType(elemento) == "player" then
        triggerClientEvent(elemento, "fabricarDrogas:cerrarPanel", elemento)
    end
end

function inicializarMarkers()
    for i = 1, #posicionesMarkers do
        local pos = posicionesMarkers[i]
        local marker = createMarker(pos.x, pos.y, pos.z - 1.0, "cylinder", 1.5, 0, 120, 255, 150)
        setElementDimension(marker, pos.dimension)
        setElementInterior(marker, pos.interior)
        addEventHandler("onMarkerHit", marker, alEntrarMarker)
        addEventHandler("onMarkerLeave", marker, alSalirMarker)
        table.insert(markersFabricacion, marker)
    end
end
inicializarMarkers()
local function avisarAutoridades(jugador, droga)

    local x, y, z = getElementPosition(jugador)

    local mensaje = string.format(
        "[CENTRAL] Posible fabricación de %s detectada. Ubicación aproximada: (Cementerio Ls).",
        droga,
        x,
        y
    )

    for _, player in ipairs(getElementsByType("player")) do

        if exports.factions:isPlayerInFaction(player, 1)
        or exports.factions:isPlayerInFaction(player, 13) then

            outputChatBox(mensaje, player, 255, 60, 60)


        end
    end

end
addEvent("fabricarDrogas:iniciar", true)
addEventHandler("fabricarDrogas:iniciar", root, function(idReceta)
    local jugador = client
    if not isElement(jugador) or jugador ~= source then
        return
    end
    if not esFaccionIlegal(jugador) then
        exports.crp_notify:AddError(jugador, "Fabricacion", "No perteneces a una faccion ilegal.")
        return
    end
if isTimer(temporizadoresFabricacion[jugador]) then
    exports.crp_notify:AddError(jugador, "Fabricacion", "Ya estas fabricando un objeto.")
    return
end

local ahora = getTickCount()

if cooldownFabricacion[jugador] and cooldownFabricacion[jugador] > ahora then

    local restante = math.ceil((cooldownFabricacion[jugador] - ahora) / 1000)

    exports.crp_notify:AddError(
        jugador,
        "Fabricacion",
        "Debes esperar " .. restante .. " segundos para volver a fabricar."
    )

    return
end
    local cantidadPolicias = obtenerPolicias()
    if cantidadPolicias < policiasRequeridos then
        exports.crp_notify:AddError(jugador, "Fabricacion", "No hay suficientes policias conectados.")
        return
    end
    
    local item1 = nil
    local item2 = nil
    local resultadoItem = nil
    local nombreReceta = ""
    
    if idReceta == 1 then
        item1 = 75
        item2 = 41
        resultadoItem = 20
        nombreReceta = "Tussi"
    elseif idReceta == 2 then
        item1 = 119
        item2 = 74
        resultadoItem = 21
        nombreReceta = "Cocaina"
    else
        return
    end
    
    local tieneItem1 = exports.items:count(jugador, item1) >= 1
    local tieneItem2 = exports.items:count(jugador, item2) >= 1
    if not tieneItem1 or not tieneItem2 then
        exports.crp_notify:AddError(jugador, "Fabricacion", "No tienes los materiales requeridos.")
        return
    end
    
    quitarMaterial(jugador, item1, 1)
    quitarMaterial(jugador, item2, 1)
    
    setElementFrozen(jugador, true)
    setPedAnimation(jugador, "BD_FIRE", "wash_up", -1, true)
    avisarAutoridades(jugador, nombreReceta)
    triggerClientEvent(jugador, "fabricarDrogas:iniciarProgreso", jugador, nombreReceta, 60000)
    
    temporizadoresFabricacion[jugador] = setTimer(function(p, res, nom)
        if isElement(p) then
            setElementFrozen(p, false)
            setPedAnimation(p)
            exports.items:give(p, res, 1, nom)
            exports.crp_notify:AddSuccess(p, "Fabricacion", "Has fabricado " .. nom .. ".")
        end
        temporizadoresFabricacion[p] = nil
    end, 60000, 1, jugador, resultadoItem, nombreReceta)
end)

addEventHandler("onPlayerQuit", root, function()
    if isTimer(temporizadoresFabricacion[source]) then
        killTimer(temporizadoresFabricacion[source])
        temporizadoresFabricacion[source] = nil
    end
end)

addEventHandler("onPlayerWasted", root, function()
    if isTimer(temporizadoresFabricacion[source]) then
        killTimer(temporizadoresFabricacion[source])
        temporizadoresFabricacion[source] = nil
        setElementFrozen(source, false)
        setPedAnimation(source)
        triggerClientEvent(source, "fabricarDrogas:cancelarProgreso", source)
    end
end)
