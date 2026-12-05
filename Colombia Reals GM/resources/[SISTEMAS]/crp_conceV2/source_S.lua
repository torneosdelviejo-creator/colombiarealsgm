local db = dbConnect("sqlite", "dealer.db")
local pruebaVehicles = {}

function RGBToHex(red, green, blue)
    return string.format("#%.2X%.2X%.2X", red, green, blue)
end

function dealerCreateVehicleServer(modelID, x, y, z)
    modelID = tonumber(modelID)
    if not modelID then
        return nil
    end
    local nm = exports.newmodels_red
    if nm and nm.createVehicle then
        local veh = nm:createVehicle(modelID, x, y, z)
        if veh and isElement(veh) then
            return veh
        end
    end
    return createVehicle(modelID, x, y, z)
end

function getFreeSpawnPoint()
    if not Config.SpawnPositions then return 0, 0, 0, 0 end
    for i, pos in ipairs(Config.SpawnPositions) do
        local x, y, z = pos.x, pos.y, pos.z
        local vehiculosCerca = getElementsWithinRange(x, y, z, 2.5, "vehicle")
        if #vehiculosCerca == 0 then
            return x, y, z, pos.rot
        end
    end
    local p = Config.SpawnPositions[1]
    return p.x, p.y, p.z, p.rot
end

function getPrecioByModel(modelID)
    if not modelID then return nil end
    local mid = tonumber(modelID)
    if not mid then return nil end
    for _, v in ipairs(vehiclesTable or {}) do
        if tonumber(v.model) == mid then
            return tonumber(v.cost)
        end
    end
    return nil
end

function crearVehiculoBaseDeDatos(player, model, r, g, b)
    if not isElement(player) or not model then return false end
    local characterID = exports.players:getCharacterID(player)
    if not characterID then return false end
    local px, py, pz, rz = getFreeSpawnPoint()
    r = r or 255
    g = g or 255
    b = b or 255
    local cHex = RGBToHex(r, g, b)
    local query = string.format(
        "INSERT INTO vehicles (model, posX, posY, posZ, rotX, rotY, rotZ, color1, color2, color3, respawnPosX, respawnPosY, respawnPosZ, respawnRotX, respawnRotY, respawnRotZ, interior, dimension, respawnInterior, respawnDimension, numberplate, characterID) VALUES (%d, %.3f, %.3f, %.3f, 0, 0, %.3f, '%s', '%s', '%s', %.3f, %.3f, %.3f, 0, 0, %.3f, %d, %d, %d, %d, 'NEW', %d)",
        model, px, py, pz, rz, cHex, cHex, cHex, px, py, pz, rz, 0, 0, 0, 0, characterID
    )
    local vehicleID = exports.sql:query_insertid(query)
    if vehicleID and vehicleID > 0 then
        if exports.vehicles then
            local veh = exports.vehicles:reloadVehicle(vehicleID)
            if isElement(veh) then
                setElementData(player, "vehicleIDa", vehicleID)
                warpPedIntoVehicle(player, veh)
                return vehicleID
            end
        end
        setElementData(player, "vehicleIDa", vehicleID)
        return vehicleID
    else
        return false
    end
end

addEventHandler("onResourceStart", resourceRoot, function()
    dbExec(db, "CREATE TABLE IF NOT EXISTS dealer_stock (model INTEGER PRIMARY KEY, stock INTEGER)")
    for _, v in ipairs(vehiclesTable) do
        dbExec(db, "INSERT OR IGNORE INTO dealer_stock (model, stock) VALUES (?, ?)", v.model, v.stock or 0)
    end
end)

function getVehicleStock(model)
    local qh = dbQuery(db, "SELECT stock FROM dealer_stock WHERE model = ?", model)
    local res = dbPoll(qh, -1)
    if res and res[1] then
        return tonumber(res[1].stock) or 0
    end
    return 0
end

function decreaseVehicleStock(model)
    dbExec(db, "UPDATE dealer_stock SET stock = stock - 1 WHERE model = ? AND stock > 0", model)
end

addEvent("dealer:requestStock", true)
addEventHandler("dealer:requestStock", root, function()
    local player = client or source
    local qh = dbQuery(db, "SELECT model, stock FROM dealer_stock")
    local res = dbPoll(qh, -1)
    triggerClientEvent(player, "dealer:receiveStock", player, res or {})
end)

addEvent("requestDealerStock", true)
addEventHandler("requestDealerStock", root, function()
    local player = client or source
    local qh = dbQuery(db, "SELECT model, stock FROM dealer_stock")
    local res = dbPoll(qh, -1)
    triggerClientEvent(player, "dealer:receiveStock", player, res or {})
end)

function regularObjetivosTrasCompra(player, precio)
    if player and isElement(player) and precio and exports.GMCore then
        local characterID = exports.players:getCharacterID(player)
        if not characterID then return end
        local nivel = exports.GMCore:getNivel(characterID)
        if nivel == 2 and not exports.GMCore:isObjetivoCompletado(11, characterID) then 
            exports.GMCore:addObjetivo(11, characterID, player)
        end
        if nivel == 3 and not exports.GMCore:isObjetivoCompletado(33, characterID) then
            local sql = exports.sql:query_assoc_single("SELECT COUNT(vehicleID) AS vehs FROM vehicles WHERE characterID = "..characterID)
            if sql and tonumber(sql.vehs) >= 1 then
                exports.GMCore:addObjetivo(33, characterID, player)
            end
        end
        if nivel == 4 and not exports.GMCore:isObjetivoCompletado(36, characterID) then
            if tonumber(precio) >= 40000 then
                exports.GMCore:addObjetivo(36, characterID, player)
            end
        end
    end
end

function validarCupon(codigo)
    if not codigo or codigo == "" then return 0 end
    local codigoUpper = string.upper(codigo)
    for _, cupon in ipairs(Config.cupones) do
        if string.upper(cupon.codigo) == codigoUpper then
            return cupon.porcentaje
        end
    end
    return 0
end

addEvent("conceTrue:validarCupon", true)
addEventHandler("conceTrue:validarCupon", root, function(codigo)
    local descuento = validarCupon(codigo)
    triggerClientEvent(client, "conceTrue:cuponResultado", client, descuento)
end)

addEvent("conceTrue:buyVehicle", true)
addEventHandler("conceTrue:buyVehicle", root, function(modelID, metodoPago, codigoCupon, colorR, colorG, colorB)
    local comprador = client
    if not comprador then return end
    modelID = tonumber(modelID)
    if not modelID then return end
    local vehData = nil
    for _, v in ipairs(vehiclesTable) do
        if v.model == modelID then
            vehData = v
            break
        end
    end
    if not vehData then
        outputChatBox("Vehiculo no encontrado.", comprador, 255, 0, 0)
        return
    end
    local precioBase = vehData.cost
    local nombreVeh = vehData.name
    local stock = getVehicleStock(modelID)
    if stock <= 0 then
        outputChatBox("Este vehiculo esta AGOTADO.", comprador, 255, 80, 80)
        triggerClientEvent(comprador, "compraFallidaCliente", comprador)
        return
    end
    local descuento = validarCupon(codigoCupon)
    local precioFinal = math.floor(precioBase * (1 - descuento / 100))
    if precioFinal < 0 then precioFinal = 0 end
    if metodoPago == "prestamo" then
        local cuota = math.max(100, math.floor(precioFinal / 96))
        local entrada = math.floor(precioFinal * 0.30)
        if exports.players:getMoney(comprador) < entrada then
            outputChatBox("Necesitas al menos el 30% del valor como entrada ($" .. entrada .. ").", comprador, 255, 0, 0)
            triggerClientEvent(comprador, "compraFallidaCliente", comprador)
            return
        end
        if exports.GMCore:crearPrestamo(comprador, precioFinal, 1, 0, cuota) and exports.players:takeMoney(comprador, entrada) then
            local newVehicleID = crearVehiculoBaseDeDatos(comprador, modelID, colorR, colorG, colorB)
            if newVehicleID then
                decreaseVehicleStock(modelID)
                local newStock = getVehicleStock(modelID)
                triggerClientEvent(root, "dealer:updateStock", root, modelID, newStock)
                local prestamoID = getElementData(comprador, "prestamoID")
                if prestamoID then
                    exports.sql:query_free("UPDATE prestamos SET objetoID = " .. newVehicleID .. ", pagado = " .. entrada .. " WHERE prestamoID = " .. prestamoID)
                    removeElementData(comprador, "prestamoID")
                end
                exports.items:give(comprador, 1, newVehicleID)
                regularObjetivosTrasCompra(comprador, precioFinal)
                exports.factions:giveFactionPresupuesto(5, precioFinal * 0.25)
                if descuento > 0 then
                    outputChatBox("Has comprado el vehiculo a credito con " .. descuento .. "% de descuento. Entrada: $" .. entrada, comprador, 0, 255, 0)
                else
                    outputChatBox("Has comprado el vehiculo a credito correctamente. Entrada: $" .. entrada, comprador, 0, 255, 0)
                end
                triggerClientEvent(comprador, "compraExitosaCliente", comprador)
                setCameraTarget(comprador, comprador)
            else
                outputChatBox("Error al generar el vehiculo en la base de datos.", comprador, 255, 0, 0)
                exports.players:giveMoney(comprador, entrada)
                triggerClientEvent(comprador, "compraFallidaCliente", comprador)
            end
        else
            outputChatBox("Hubo un error al procesar el prestamo.", comprador, 255, 0, 0)
            triggerClientEvent(comprador, "compraFallidaCliente", comprador)
        end
        return
    end
    local dineroDisponible = 0
    if metodoPago == "banco" then
        dineroDisponible = exports.bank:getDinero(comprador) or 0
    else
        dineroDisponible = exports.players:getMoney(comprador) or 0
    end
    if dineroDisponible < precioFinal then
        local fuenteTxt = (metodoPago == "banco") and "cuenta bancaria" or "efectivo"
        outputChatBox("No tienes suficiente dinero en tu " .. fuenteTxt .. ".", comprador, 255, 0, 0)
        triggerClientEvent(comprador, "compraFallidaCliente", comprador)
        return
    end
    if metodoPago == "banco" then
        exports.sql:query_free("UPDATE characters SET banco = banco - " .. precioFinal .. " WHERE characterID = " .. exports.players:getCharacterID(comprador))
    else
        exports.players:takeMoney(comprador, precioFinal)
    end
    local newVehicleID = crearVehiculoBaseDeDatos(comprador, modelID, colorR, colorG, colorB)
    if newVehicleID then
        decreaseVehicleStock(modelID)
        local newStock = getVehicleStock(modelID)
        triggerClientEvent(root, "dealer:updateStock", root, modelID, newStock)
        exports.items:give(comprador, 1, newVehicleID)
        regularObjetivosTrasCompra(comprador, precioFinal)
        if descuento > 0 then
            outputChatBox("Has comprado el vehiculo con " .. descuento .. "% de descuento. Precio: $" .. precioFinal, comprador, 0, 255, 0)
        else
            outputChatBox("Has comprado el vehiculo correctamente.", comprador, 0, 255, 0)
        end
        triggerClientEvent(comprador, "compraExitosaCliente", comprador)
        setCameraTarget(comprador, comprador)
    else
        outputChatBox("Error al generar el vehiculo. Contacta a un administrador.", comprador, 255, 0, 0)
        if metodoPago == "banco" then
            exports.sql:query_free("UPDATE characters SET banco = banco + " .. precioFinal .. " WHERE characterID = " .. exports.players:getCharacterID(comprador))
        else
            exports.players:giveMoney(comprador, precioFinal)
        end
        triggerClientEvent(comprador, "compraFallidaCliente", comprador)
    end
end)

addEvent("probarVehiculo", true)
addEventHandler("probarVehiculo", root, function(model, r, g, b)
    local player = client
    if not isElement(player) or not model then return end
    if pruebaVehicles[player] and isElement(pruebaVehicles[player]) then
        destroyElement(pruebaVehicles[player])
    end
    local randomDim = math.random(20000, 30000)
    local x, y, z = 1938.23, -2395.07, 13.55
    local veh = dealerCreateVehicleServer(model, x, y, z)
    if not veh or not isElement(veh) then
        outputChatBox("No se pudo generar el vehiculo de prueba.", player, 255, 80, 80)
        return
    end
    setElementDimension(veh, randomDim)
    setElementDimension(player, randomDim)
    warpPedIntoVehicle(player, veh)
    setVehicleEngineState(veh, true)
    r = tonumber(r) or 255
    g = tonumber(g) or 255
    b = tonumber(b) or 255
    setVehicleColor(veh, r, g, b, r, g, b)
    pruebaVehicles[player] = veh
    outputChatBox("PRUEBA DE VEHICULO INICIADA", player, 0, 255, 0)
    outputChatBox("Tienes 20 segundos para probarlo.", player, 255, 255, 255)
    triggerClientEvent(player, "startTestDriveTimer", player, 20)
    setTimer(function(p)
        if isElement(p) then
            if isPedInVehicle(p) then removePedFromVehicle(p) end
            setElementDimension(p, 0)
            if Config.Marker then
                setElementPosition(p, Config.Marker.x, Config.Marker.y, Config.Marker.z)
            else
                setElementPosition(p, 1425.39, -2788.72, 13.1)
            end 
            if pruebaVehicles[p] and isElement(pruebaVehicles[p]) then
                destroyElement(pruebaVehicles[p])
            end
            pruebaVehicles[p] = nil
            outputChatBox("Prueba finalizada.", p, 255, 100, 0)
            triggerClientEvent(p, "abrirPanelVehiculos", p)
        end
    end, 20000, 1, player)
end)