addCommandHandler("requisa", function(player, cmd, id)
    if not tonumber(id) then
        exports.crp_notify:AddDefault(player, "info", "Requisa", "Uso: /requisa [ID del jugador]")
        return
    end

    if not (exports.factions:isPlayerInFaction(player, 1)
        or exports.factions:isPlayerInFaction(player, 13)) then
        outputChatBox("No tienes permisos para usar este comando.", player, 255, 0, 0)
        return
    end

    -- Buscar jugador por ID
    local target
    for _, v in ipairs(getElementsByType("player")) do
        if getElementData(v, "playerid") == tonumber(id) then
            target = v
            break
        end
    end

    if not isElement(target) then
        outputChatBox("No se encontró un jugador con ese ID.", player, 255, 0, 0)
        return
    end

    local px, py, pz = getElementPosition(player)
    local tx, ty, tz = getElementPosition(target)

    local distancia = getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz)

    if distancia > 3 then
        exports.crp_notify:AddDefault(
            player,
            "error",
            "Requisa",
            "Debes estar más cerca del jugador para requisarlo."
        )
        return
    end

    ------------------------------------------------
    -- LISTA DE ITEMS ILEGALES (POR itemID)
    ------------------------------------------------
    local ilegales = {
        [29]  = "armas ilegales",
        [43]  = "cargadores",
        [24]  = "bandanas",
        [100] = "explosivos C4",
        [134] = "inhibidores de señal"
    }

    local totalQuitados = 0
    local detalle = {}

    ------------------------------------------------
    -- REQUISA REAL (MISMO MÉTODO QUE FUNCIONA)
    ------------------------------------------------
    for itemID, nombre in pairs(ilegales) do
        local cantidad = 0

        while true do
            local tiene, slot = exports.items:has(target, itemID)
            if tiene and slot then
                exports.items:take(target, slot)
                cantidad = cantidad + 1
                totalQuitados = totalQuitados + 1
            else
                break
            end
        end

        if cantidad > 0 then
            table.insert(detalle, cantidad .. " " .. nombre)
        end
    end

    ------------------------------------------------
    -- RESULTADOS
    ------------------------------------------------
    if totalQuitados == 0 then
        outputChatBox("El jugador no tenía objetos ilegales.", player, 255, 255, 0)
        return
    end

    exports.crp_notify:AddDefault(
        player,
        "success",
        "Requisa",
        "Confiscado: " .. table.concat(detalle, ", ")
    )

    exports.crp_notify:AddDefault(
        target,
        "warning",
        "Requisa",
        "Te confiscaron objetos ilegales."
    )

    outputChatBox(
        "Requisa completada. Total de objetos confiscados: " .. totalQuitados,
        player, 0, 255, 0
    )

    outputDebugString(
        "[REQUISA] "..getPlayerName(player)..
        " confiscó "..totalQuitados.." objetos a "..getPlayerName(target)
    )
end)


addCommandHandler("testrequisa", function(player)
    local ITEM_ID = 29 -- armas
    local quitados = 0
    local seguir = true

    while seguir do
        local tiene, slot, data = exports.items:has(player, ITEM_ID)

        if tiene and slot then
            exports.items:take(player, slot)
            quitados = quitados + 1
        else
            seguir = false
        end
    end

    if quitados == 0 then
        outputChatBox("❌ No se quitó ningún arma (item 29).", player, 255, 0, 0)
    else
        outputChatBox("✅ Se quitaron "..quitados.." armas (item 29).", player, 0, 255, 0)
    end
end)
