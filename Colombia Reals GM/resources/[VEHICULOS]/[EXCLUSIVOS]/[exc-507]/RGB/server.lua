local vehicleColors = {}

-- Evento para actualizar el color del neón (solo quien dispara el evento = client)
addEvent("neon:updateColor", true)
addEventHandler("neon:updateColor", root, function(r, g, b)
    local player = client or source
    if not isElement(player) or getElementType(player) ~= "player" then return end
    r, g, b = tonumber(r) or 0, tonumber(g) or 0, tonumber(b) or 0
    r = math.max(0, math.min(255, r))
    g = math.max(0, math.min(255, g))
    b = math.max(0, math.min(255, b))

    local veh = getPedOccupiedVehicle(player)
    if not veh then return end

    vehicleColors[veh] = { r = r, g = g, b = b, owner = player }
    
    -- Todos los clientes (incluido el conductor) actualizan el mismo color
    triggerClientEvent(root, "neon:applyColorToVehicle", resourceRoot, veh, r, g, b)
    
    -- outputDebugString(string.format("[Neon Server] Color aplicado al vehículo %s - RGB(%d,%d,%d) por %s", 
        -- tostring(veh), r, g, b, getPlayerName(player)), 3)
end)

-- 🔥 EVENTO CORREGIDO: Ahora limpia correctamente el neón para TODOS
addEvent("neon:clearColor", true)
addEventHandler("neon:clearColor", root, function(vehicle)
    local player = client or source
    if not isElement(player) or getElementType(player) ~= "player" then return end
    
    -- Si no se especifica vehículo, usar el del jugador
    if not vehicle then
        vehicle = getPedOccupiedVehicle(player)
    end
    
    if not isElement(vehicle) then 
        -- outputDebugString("[Neon Server] Error: Vehículo no válido al intentar limpiar", 1)
        return 
    end
    
    -- Limpiar del registro del servidor
    vehicleColors[vehicle] = nil
    
    -- 🔥 CLAVE: Notificar a TODOS los clientes (root) para que eliminen el shader
    triggerClientEvent(root, "neon:removeColorFromVehicle", resourceRoot, vehicle)
    
    -- outputDebugString(string.format("[Neon Server] Neón desactivado del vehículo %s por %s", 
        -- tostring(vehicle), getPlayerName(player)), 3)
end)

-- Limpiar neones cuando un jugador se desconecta
addEventHandler("onPlayerQuit", root, function()
    local player = source
    for veh, info in pairs(vehicleColors) do
        if info.owner == player then
            vehicleColors[veh] = nil
            -- 🔥 Notificar a TODOS que se eliminó el neón
            triggerClientEvent(root, "neon:removeColorFromVehicle", resourceRoot, veh)
            -- outputDebugString(string.format("[Neon Server] Neón eliminado del vehículo %s (jugador desconectado)", tostring(veh)), 3)
        end
    end
end)

-- Limpiar neones cuando un vehículo es destruido
addEventHandler("onElementDestroy", root, function()
    if getElementType(source) == "vehicle" then
        if vehicleColors[source] then
            vehicleColors[source] = nil
            -- outputDebugString(string.format("[Neon Server] Neón eliminado del vehículo %s (vehículo destruido)", tostring(source)), 3)
        end
    end
end)

-- 🆕 Comando para verificar neones activos (debug)
addCommandHandler("listneones", function(player)
    local count = 0
    for veh, info in pairs(vehicleColors) do
        if isElement(veh) then
            count = count + 1
            -- outputChatBox(string.format("Vehículo %s - RGB(%d,%d,%d) - Dueño: %s", 
                -- tostring(veh), info.r, info.g, info.b, 
                -- isElement(info.owner) and getPlayerName(info.owner) or "Desconocido"), player)
        end
    end
    -- outputChatBox(string.format("Total de neones activos: %d", count), player, 0, 255, 0)
end)

-- 🆕 Sincronización al entrar al servidor (para jugadores que se conectan)
addEventHandler("onPlayerJoin", root, function()
    setTimer(function(player)
        if not isElement(player) then return end
        
        local count = 0
        -- Enviar todos los neones activos al jugador recién conectado
        for veh, info in pairs(vehicleColors) do
            if isElement(veh) and info.r and info.g and info.b then
                triggerClientEvent(player, "neon:applyColorToVehicle", resourceRoot, veh, info.r, info.g, info.b)
                count = count + 1
                -- outputDebugString(string.format("[Neon Server] Sincronizado neón del vehículo %s RGB(%d,%d,%d) con %s", 
                    -- tostring(veh), info.r, info.g, info.b, getPlayerName(player)), 3)
            end
        end
        
        --outputChatBox(string.format("✅ Sincronizados %d neones activos en el servidor", count), player, 0, 255, 0)
        ---- outputDebugString(string.format("[Neon Server] Total sincronizados: %d neones con %s", count, getPlayerName(player)), 3)
    end, 2000, 1, source)
end)

-- 🆕 EVENTO: Cliente solicita sincronización de neones
addEvent("neon:requestSync", true)
addEventHandler("neon:requestSync", root, function()
    local player = source
    if not isElement(player) then return end
    
    local count = 0
    for veh, info in pairs(vehicleColors) do
        if isElement(veh) and info.r and info.g and info.b then
            triggerClientEvent(player, "neon:applyColorToVehicle", resourceRoot, veh, info.r, info.g, info.b)
            count = count + 1
        end
    end
    
    ---- outputDebugString(string.format("[Neon Server] %s solicitó sincronización. Enviados %d neones", 
       -- getPlayerName(player), count), 3)
end)

-- 🆕 Sincronización manual (comando para forzar sincronización)
addCommandHandler("syncneon", function(player)
    local count = 0
    for veh, info in pairs(vehicleColors) do
        if isElement(veh) and info.r and info.g and info.b then
            triggerClientEvent(player, "neon:applyColorToVehicle", resourceRoot, veh, info.r, info.g, info.b)
            count = count + 1
        end
    end
    --outputChatBox(string.format("✅ Sincronizados %d neones activos", count), player, 0, 255, 0)
end)