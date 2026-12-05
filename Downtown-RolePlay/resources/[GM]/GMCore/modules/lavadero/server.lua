addEvent("requestCleanVehicle", true)
addEventHandler("requestCleanVehicle", root, function()
    local player = client
    if not isElement(player) then return end

    local veh = getPedOccupiedVehicle(player)
    if not veh then
        outputChatBox("Debes estar dentro de un vehículo.", player, 255, 0, 0)
        return
    end

    local precio = 2500000

    if not exports.players then
        outputChatBox("Error de sistema de dinero.", player, 255, 0, 0)
        return
    end

    if exports.players:takeMoney(player, precio) then
        -- Limpieza en simulación (no usa Direct3D en cliente); evita depender solo del shader.
        setVehicleDirtLevel(veh, 0)
        triggerClientEvent(player, "cleanVehicleClient", player, veh)
    else
        outputChatBox("No tienes dinero para lavar el vehículo ($2.500.000).", player, 255, 80, 80)
    end
end)
