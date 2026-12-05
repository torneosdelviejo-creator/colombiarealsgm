local transactions = {}
local lastTransaction = {}
local lastRobbery = 0

addEventHandler("onResourceStart", resourceRoot, function()
    local file = fileOpen("transactions.json")
    if file then
        local content = fileRead(file, fileGetSize(file))
        fileClose(file)
        transactions = fromJSON(content) or {}
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    local file = fileCreate("transactions.json")
    if file then
        fileWrite(file, toJSON(transactions))
        fileClose(file)
    end
end)

local function getPlayerBalance(player)
    local charID = exports.players:getCharacterID(player)
    if not charID then return 0 end
    local col = Config.Datos.DineroBanco
    local q = exports.sql:query_assoc("SELECT " .. col .. " FROM characters WHERE characterID = " .. charID .. " LIMIT 1")
    if q and q[1] then return tonumber(q[1][col]) or 0 end
    return 0
end

local function contarPolicias()
    local count = 0
    for _, player in ipairs(getElementsByType("player")) do
        if exports.players:isLoggedIn(player) then
            for _, policeID in ipairs(Config.Robo.FaccionesPolicia) do
                if exports.factions:isPlayerInFaction(player, policeID) then
                    count = count + 1
                    break
                end
            end
        end
    end
    return count
end

local function validarTransaccion(player, cantidad)
    if not player or not isElement(player) then return false, "Jugador inválido" end
    if not cantidad or type(cantidad) ~= "number" then return false, "Cantidad inválida" end
    if cantidad < Config.Seguridad.MontoMinimoTransaccion then return false, "Cantidad muy pequeña" end
    if cantidad > Config.Seguridad.MontoMaximoTransaccion then return false, "Cantidad muy grande" end
    if math.floor(cantidad) ~= cantidad then return false, "Solo números enteros" end
    local now = getTickCount()
    local lastTime = lastTransaction[player] or 0
    if (now - lastTime) < Config.Seguridad.TiempoEntreTransacciones then
        return false, "Espera un momento antes de hacer otra transacción"
    end
    lastTransaction[player] = now
    return true
end

local function syncAtmToClient(player)
    local account = getPlayerAccount(player)
    if isGuestAccount(account) then return end
    local accName = getAccountName(account)
    local balance = getPlayerBalance(player)
    local tx = transactions[accName] or {}
    local lastLogin = getAccountData(account, "atm:lastLogin") or "Primera vez"
    triggerClientEvent(player, "Crp:ReceiveAtmSync", player, balance, tx, lastLogin)
end

addEvent("Crp:RequestAtmSync", true)
addEventHandler("Crp:RequestAtmSync", root, function()
    syncAtmToClient(client)
end)

function addTransaction(player, type, amount, label)
    local account = getPlayerAccount(player)
    if isGuestAccount(account) then return end
    local accName = getAccountName(account)
    if not transactions[accName] then transactions[accName] = {} end
    local data = {
        type = type,
        label = label or type,
        amount = amount,
        time = getRealTime().timestamp,
        dateStr = os.date("%d/%m/%Y %H:%M")
    }
    table.insert(transactions[accName], 1, data)
    if #transactions[accName] > 20 then table.remove(transactions[accName], 21) end
end

local function formatMoney(amount)
    if not amount then return "0" end
    local num = tonumber(amount) or 0
    local s = tostring(num)
    if #s <= 3 then return s end
    return s:reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '')
end

addEvent("Crp:IngresarDinero", true)
addEventHandler("Crp:IngresarDinero", root, function(cantidad)
    local player = client
    if not player or not exports.players:isLoggedIn(player) then return end
    local characterID = exports.players:getCharacterID(player)
    local nivel = exports.GMCore:getNivel(characterID)
    cantidad = tonumber(cantidad)
    local valido, mensaje = validarTransaccion(player, cantidad)
    if not valido then
        outputChatBox(mensaje, player, 255, 0, 0)
        outputDebugString("[ATM-AC] " .. getPlayerName(player) .. " intentó depositar cantidad inválida: " .. tostring(cantidad))
        return
    end
    cantidad = math.floor(cantidad)
    if nivel < 2 then 
        outputChatBox("No puedes usar el banco porque necesitas nivel 2. Usa /objetivos.", player, 255, 0, 0) 
        return 
    end
    local playerMoney = getPlayerMoney(player)
    if playerMoney < cantidad then
        outputChatBox("No tienes tanto dinero para ingresar.", player, 255, 0, 0)
        outputDebugString("[ATM-AC] " .. getPlayerName(player) .. " intentó depositar más dinero del que tiene")
        return
    end
    if exports.players:takeMoney(player, cantidad) then
        local actualBalance = getPlayerBalance(player)
        local nuevoBalance = actualBalance + cantidad
        local col = Config.Datos.DineroBanco
        if exports.sql:query_free("UPDATE characters SET " .. col .. " = " .. nuevoBalance .. " WHERE characterID = " .. characterID) then
            -- Actualizamos el saldo tanto en el sistema de ATM como en los datos usados por el HUD
            setElementData(player, "banco", nuevoBalance)
            setElementData(player, "bankmoney", nuevoBalance)
            setElementData(player, "AlveSCR:Bank", nuevoBalance)
            triggerClientEvent(player, "bank:sync", player, nuevoBalance)

            exports.chat:me(player, "ingresa dinero en su cuenta bancaria.")
            outputChatBox("Has ingresado $" .. cantidad .. " en tu cuenta.", player, 0, 255, 0)
            addTransaction(player, "Deposit", cantidad, "Depósito")
            syncAtmToClient(player)
            if nivel == 2 then
                if not exports.GMCore:isObjetivoCompletado(15, characterID) then exports.GMCore:addObjetivo(15, characterID, player) end
                if nuevoBalance >= 10000 and not exports.GMCore:isObjetivoCompletado(17, characterID) then exports.GMCore:addObjetivo(17, characterID, player) end
            elseif nivel == 3 then
                if nuevoBalance >= 50000 and not exports.GMCore:isObjetivoCompletado(22, characterID) then exports.GMCore:addObjetivo(22, characterID, player) end
                if nuevoBalance >= 100000 and not exports.GMCore:isObjetivoCompletado(31, characterID) then exports.GMCore:addObjetivo(31, characterID, player) end
            elseif nivel == 4 then
                if nuevoBalance >= 200000 and not exports.GMCore:isObjetivoCompletado(34, characterID) then exports.GMCore:addObjetivo(34, characterID, player) end
                if nuevoBalance >= 300000 and not exports.GMCore:isObjetivoCompletado(35, characterID) then exports.GMCore:addObjetivo(35, characterID, player) end
            end
        else
            exports.players:giveMoney(player, cantidad)
            outputChatBox("Error al actualizar la base de datos.", player, 255, 0, 0)
        end
    else
        outputChatBox("No tienes tanto dinero para ingresar.", player, 255, 0, 0)
    end
end)

addEvent("Crp:RetirarDinero", true)
addEventHandler("Crp:RetirarDinero", root, function(cantidad)
    local player = client
    if not player or not exports.players:isLoggedIn(player) then return end
    local characterID = exports.players:getCharacterID(player)
    cantidad = tonumber(cantidad)
    local valido, mensaje = validarTransaccion(player, cantidad)
    if not valido then
        outputChatBox(mensaje, player, 255, 0, 0)
        outputDebugString("[ATM-AC] " .. getPlayerName(player) .. " intentó retirar cantidad inválida: " .. tostring(cantidad))
        return
    end
    cantidad = math.floor(cantidad)
    local actualBalance = getPlayerBalance(player)
    if actualBalance < cantidad then 
        outputChatBox("No tienes tanto dinero en tu cuenta bancaria.", player, 255, 0, 0)
        outputDebugString("[ATM-AC] " .. getPlayerName(player) .. " intentó retirar más dinero del que tiene en banco")
        return 
    end
    local nuevoBalance = actualBalance - cantidad
    local col = Config.Datos.DineroBanco
    if exports.sql:query_free("UPDATE characters SET " .. col .. " = " .. nuevoBalance .. " WHERE characterID = " .. characterID) then
        if exports.players:giveMoney(player, cantidad) then
            -- Actualizamos el saldo tanto en el sistema de ATM como en los datos usados por el HUD
            setElementData(player, "banco", nuevoBalance)
            setElementData(player, "bankmoney", nuevoBalance)
            setElementData(player, "AlveSCR:Bank", nuevoBalance)
            triggerClientEvent(player, "bank:sync", player, nuevoBalance)

            exports.chat:me(player, "retira dinero de su cuenta bancaria.")
            outputChatBox("Has retirado $" .. cantidad .. " de tu cuenta.", player, 0, 255, 0)
            addTransaction(player, "Withdraw", cantidad, "Retiro")
            syncAtmToClient(player)
        else 
            outputChatBox("Error al entregar el dinero.", player, 255, 0, 0)
        end
    end
end)

addEventHandler("onPlayerLogin", root, function(_, account)
    local now = os.date("%d/%m/%Y %H:%M")
    setAccountData(account, "atm:lastLogin", now)
end)

local itemId = 141

addEvent("atm:startRobbery", true)
addEventHandler("atm:startRobbery", root, function()
    local player = client
    if not player or not exports.players:isLoggedIn(player) then return end
    local now = getRealTime().timestamp
    if now - lastRobbery < (Config.Robo.TiempoEspera / 1000) then 
        outputChatBox("El sistema está en cooldown.", player, 255, 0, 0)
        outputDebugString("[ATM-AC] " .. getPlayerName(player) .. " intentó robar durante cooldown")
        return 
    end
    local policiasOnline = contarPolicias()
    local tem, quant = exports.items:has(player, itemId)
    if not tem then
        outputChatBox("Necesitas la tableta para robar el cajero.", player, 255, 50, 50)
        return
    end

    if policiasOnline < Config.Robo.PoliciaRequerida then
        outputChatBox("Se requieren al menos " .. Config.Robo.PoliciaRequerida .. " policías online para robar el cajero.", player, 255, 0, 0)
        outputDebugString("[ATM-AC] " .. getPlayerName(player) .. " intentó robar sin suficientes policías")
        return
    end
    triggerClientEvent(player, "atm:allowHacking", player)
    exports.items:take(player, quant or 1)
end)

addEvent("atm:finishRobbery", true)
addEventHandler("atm:finishRobbery", root, function()
    local player = client
    if not player or not exports.players:isLoggedIn(player) then return end
    local now = getRealTime().timestamp
    lastRobbery = now
    local reward = math.random(Config.Robo.RecompensaMinima, Config.Robo.RecompensaMaxima)
    givePlayerMoney(player, reward)
    outputChatBox("¡Hacking exitoso! Has obtenido $" .. formatMoney(reward) .. " del cajero.", player, 0, 255, 0)
    for _, policia in ipairs(getElementsByType("player")) do
        if exports.players:isLoggedIn(policia) then
            for _, policeID in ipairs(Config.Robo.FaccionesPolicia) do
                if exports.factions:isPlayerInFaction(policia, policeID) then
                    outputChatBox("[ALERTA] ¡Robo de cajero en progreso! Ubicación marcada en el mapa.", policia, 255, 0, 0)
                    break
                end
            end
        end
    end
    triggerClientEvent(root, "atm:syncCooldown", root, lastRobbery)
end)

addEvent("atm:requestRobberyStatus", true)
addEventHandler("atm:requestRobberyStatus", root, function()
    triggerClientEvent(client, "atm:syncCooldown", root, lastRobbery)
end)

addEvent("atm:requestPoliceCount", true)
addEventHandler("atm:requestPoliceCount", root, function()
    local count = contarPolicias()
    triggerClientEvent(client, "atm:receivePoliceCount", client, count)
end)
