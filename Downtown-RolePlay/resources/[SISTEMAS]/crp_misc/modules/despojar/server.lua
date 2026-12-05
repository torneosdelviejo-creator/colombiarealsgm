local MAX_DISTANCE = 2
local solicitudes = {}

addCommandHandler("despojar", function(player, cmd, targetID, tipo)
    if not targetID or not tipo then
        outputChatBox("Uso correcto: /despojar [ID] [1 = plata | 2 = armas]", player, 255, 0, 0)
        return
    end

    tipo = tonumber(tipo)
    if tipo ~= 1 and tipo ~= 2 then
        outputChatBox("Tipo inválido. Usa 1 para dinero o 2 para armas.", player, 255, 0, 0)
        return
    end

    -- Buscar jugador por ID
    local target = nil
    for _, v in ipairs(getElementsByType("player")) do
        if getElementData(v, "playerid") == tonumber(targetID) then
            target = v
            break
        end
    end

    if not isElement(target) then
        exports["crp_notify"]:AddDefault(player, "error", "Información", "Jugador no encontrado")
        return
    end

    -- Verificar distancia
    local x, y, z = getElementPosition(player)
    local tx, ty, tz = getElementPosition(target)
    if getDistanceBetweenPoints3D(x, y, z, tx, ty, tz) > MAX_DISTANCE then
        exports["crp_notify"]:AddDefault(player, "error", "Información", "El jugador está demasiado lejos.")
        return
    end

-- Evitar solicitudes duplicadas
if solicitudes[target] then
    exports["crp_notify"]:AddDefault(player, "error", "Información", "Ese jugador ya tiene una solicitud pendiente.")
    return
end

-- Guardar solicitud (KEY = jugador víctima)
solicitudes[target] = {
    solicitante = player,
    tipo = tipo
}

    if tipo == 1 then
        outputChatBox(getPlayerName(player) .. " intenta despojarte de la mitad de tu dinero. Usa /aceptar o /rechazar.", target, 255, 255, 0)
    elseif tipo == 2 then
        outputChatBox(getPlayerName(player) .. " intenta despojarte de la mitad de tus armas. Usa /aceptar o /rechazar.", target, 255, 255, 0)
    end

    exports["crp_notify"]:AddDefault(player, "info", "Información", "Solicitud de despojo enviada. Espera que la víctima responda.")
end)



-- ==============================
-- ACEPTAR DESPOJO
-- ==============================



local ilegales = {
    -- 🔫 Armas
    { itemID = 29, itemValue = 22, name = "Colt 45" },
    { itemID = 29, itemValue = 23, name = "Colt 45 (Silenced)" },
    { itemID = 29, itemValue = 27, name = "Combat Shotgun" },
    { itemID = 29, itemValue = 30, name = "AK-47" },
    { itemID = 29, itemValue = 32, name = "Tec-9" },
    { itemID = 29, itemValue = 28, name = "UZI" },

    -- 🔪 Armas blancas
    { itemID = 29, itemValue = 4,  name = "Cuchillo" },
    { itemID = 29, itemValue = 5,  name = "Bate de Beisbol" },
    { itemID = 29, itemValue = 6,  name = "Pala" },
    { itemID = 29, itemValue = 15, name = "Palanca" },

    -- 🧯 Explosivos / especiales
    { itemID = 100, itemValue = 1, name = "C4" },
    { itemID = 134, itemValue = 1, name = "Inhibidor de Señal" },

    -- 🎭 Otros ilegales
    { itemID = 24, itemValue = 1, name = "Bandana" },
    { itemID = 29, itemValue = 41, name = "Spray" },

    -- 🔫 Cargadores
    { itemID = 43, itemValue = 22, name = "Cargador Colt 45" },
    { itemID = 43, itemValue = 23, name = "Cargador Colt 45 (Silenced)" },
    { itemID = 43, itemValue = 27, name = "Cargador Combat Shotgun" },
    { itemID = 43, itemValue = 30, name = "Cargador AK-47" },
    { itemID = 43, itemValue = 32, name = "Cargador Tec-9" },
    { itemID = 43, itemValue = 28, name = "Cargador UZI" },
}

addCommandHandler("aceptar", function(player)
    local solicitud = solicitudes[player]
    if not solicitud then
        exports["crp_notify"]:AddDefault(player, "error", "Información", "No te están despojando.")
        return
    end

    local tipo   = solicitud.tipo
    local ladron = solicitud.solicitante

    if not isElement(ladron) then
        exports["crp_notify"]:AddDefault(player, "error", "Información", "El despojador ya no está cerca.")
        solicitudes[player] = nil
        return
    end

    -- =========================
    -- 🔫 DESPOJO DE ARMAS (50%)
    -- =========================
-- =========================
-- 🔫 DESPOJO DE ARMAS (50%)
-- =========================
if tipo == 2 then
    local totalRobado = 0
    local detalle = {}
    local itemsDisponibles = {}

    for _, item in ipairs(ilegales) do
        local itemID    = item.itemID
        local itemValue = item.itemValue
        local nombre    = item.name

        local slots = {}

        -- 🔍 Sacar todos los ítems de ese tipo
        while true do
            local tiene, slot = exports.items:has(player, itemID, itemValue)
            if tiene and slot then
                table.insert(slots, slot)
                exports.items:take(player, slot)
            else
                break
            end
        end

        local cantidad = #slots
        if cantidad > 0 then
            table.insert(itemsDisponibles, {
                itemID = itemID,
                itemValue = itemValue,
                name = nombre,
                cantidad = cantidad
            })

            local mitad = math.floor(cantidad / 2)

            -- 🔁 Devolver lo que no se roba
            for i = 1, (cantidad - mitad) do
                exports.items:give(player, itemID, itemValue, nombre)
            end

            -- 🎒 Dar lo robado
            for i = 1, mitad do
                exports.items:give(ladron, itemID, itemValue, nombre)
            end

            if mitad > 0 then
                totalRobado = totalRobado + mitad
                table.insert(detalle, nombre .. " x" .. mitad)
            end
        end
    end

    -- 🔁 FALLBACK: tenía armas pero ninguna llegó a 50%
    if totalRobado == 0 and #itemsDisponibles > 0 then
        local elegido = itemsDisponibles[math.random(#itemsDisponibles)]

        exports.items:give(ladron, elegido.itemID, elegido.itemValue, elegido.name)

        -- devolver el resto al jugador
        for i = 1, (elegido.cantidad - 1) do
            exports.items:give(player, elegido.itemID, elegido.itemValue, elegido.name)
        end

        totalRobado = 1
        detalle = { elegido.name .. " x1" }
    end

    if totalRobado == 0 then
        exports["crp_notify"]:AddDefault(ladron, "error", "Información", "El jugador no tenía armas ilegales.")
    else
        exports.crp_notify:AddDefault(
            player,
            "warning",
            "Despojo",
            "Te quitaron: " .. table.concat(detalle, ", ")
        )

        exports.crp_notify:AddDefault(
            ladron,
            "success",
            "Despojo",
            "Robaste: " .. table.concat(detalle, ", ")
        )
    end
end


    solicitudes[player] = nil
if tipo == 1 then
    local dinero = exports.players:getMoney(player) or 0

    if dinero <= 0 then
        exports["crp_notify"]:AddDefault(ladron, "error", "Información", "El jugador no tenía dinero.")
    else
        local mitad = math.floor(dinero / 2)

        if mitad > 0 then
            exports.players:takeMoney(player, mitad)
            exports.players:giveMoney(ladron, mitad)

            exports.crp_notify:AddDefault(
                player,
                "warning",
                "Despojo",
                "Te quitaron $" .. mitad
            )

            exports.crp_notify:AddDefault(
                ladron,
                "success",
                "Despojo",
                "Robaste $" .. mitad
            )
        end
    end
end
end)


-- ❌ Rechazar despojo
addCommandHandler("rechazar", function(player)
    local solicitud = solicitudes[player]
    if not solicitud then
        exports["crp_notify"]:AddDefault(player, "error", "Información", "No te están despojando.")
        return
    end

    local ladron = solicitud.solicitante
    if isElement(ladron) then
        outputChatBox("El jugador " .. getPlayerName(player) .. " rechazó el despojo.", ladron, 255, 50, 50)
    end

    solicitudes[player] = nil
end)

addCommandHandler("debugsol", function(player)
    outputChatBox("Solicitudes activas:", player, 255,255,0)
    for victima, data in pairs(solicitudes) do
        if isElement(victima) and isElement(data.solicitante) then
            outputChatBox(
                "Victima: "..getPlayerName(victima)..
                " | Ladrón: "..getPlayerName(data.solicitante),
                player, 200,200,200
            )
        end
    end
end)
