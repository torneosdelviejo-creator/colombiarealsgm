--[[
    Backend Adapter - Migración desde phone_html
    Usa MySQL (tlf_data, tlf_sms, tlf_contactos) y exports del servidor Colombia Reals
    Integra: mensajería, llamadas con voz, contactos, garaje, backgrounds
]]

local phonePlayerCache = {}
local activeCalls = {}
local playerCalls = {}
local incomingCalls = {}
local activeVehicleRequests = {}
local REQUEST_COST = 5000000
local REQUEST_DELAY_SEC = 15

-- Helper: obtener teléfono por número
function getPhoneByNumber(numero)
    if not numero then return nil end
    local num = tonumber(numero)
    if not num then return nil end
    local result = exports.sql:query_assoc_single("SELECT * FROM `tlf_data` WHERE `numero` = " .. num .. " AND `estado` = 0")
    return result
end

-- Helper: jugador por número de teléfono
function getPlayerByPhoneNumber(numero)
    if not numero then return nil end
    local numStr = tostring(tonumber(numero) or 0)
    local cached = phonePlayerCache[numStr]
    if cached and isElement(cached) then return cached end
    phonePlayerCache[numStr] = nil
    for _, player in ipairs(getElementsByType("player")) do
        local playerPhone = getElementData(player, "numeroTelefono")
        if playerPhone and tonumber(playerPhone) == tonumber(numero) then
            phonePlayerCache[numStr] = player
            return player
        end
    end
    return nil
end

-- Helper: nombre de contacto por número
local function contactNameByNumber(numero, contactos)
    for _, contact in ipairs(contactos or {}) do
        if tonumber(contact.tlf_contacto) == tonumber(numero) then
            return contact.nombre
        end
    end
    if tonumber(numero) == 112 or tonumber(numero) == 911 then return "Emergencias"
    elseif tonumber(numero) == 555 then return "ACU Taller"
    elseif tonumber(numero) == 666 then return "Cymaco Taller"
    elseif tonumber(numero) == 222 then return "Taxis"
    elseif tonumber(numero) == 111 then return "Policia"
    elseif tonumber(numero) == 123 then return "Ejercito"
    elseif tonumber(numero) == 124 then return "Seguridad Privada"
    end
    return tostring(numero)
end

--- Nombre para la app (sin mostrar ID de modelo GTA/custom al jugador).
local function displayNameForVehicleModel(model)
    local mid = tonumber(model)
    if not mid or mid <= 0 then
        return "Vehículo"
    end
    local n = getVehicleNameFromModel(mid)
    if type(n) == "string" and n ~= "" then
        return n
    end
    local crp = getResourceFromName("crp_vehicle_models")
    if crp and getResourceState(crp) == "running" then
        local ok, label = pcall(function()
            return exports.crp_vehicle_models:getDisplayNameForModelId(mid)
        end)
        if ok and type(label) == "string" and label ~= "" then
            return label
        end
    end
    return "Vehículo"
end

-- Helper: vehículos del garaje
local function buildGarageVehicles(player)
    if not isElement(player) or getElementType(player) ~= "player" then return {} end
    if not exports["players"]:isLoggedIn(player) then return {} end
    local character_id = exports["players"]:getCharacterID(player)
    local list = exports["sql"]:query_assoc(
        "SELECT vehicleID, model, numberplate, fuel, health, garaje FROM vehicles WHERE characterID = " .. character_id .. " ORDER BY vehicleID ASC"
    )
    if not list or type(list) ~= "table" then return {} end
    local vehicles = {}
    for _, vehicle in ipairs(list) do
        local in_garage = tonumber(vehicle.garaje) or 0
        table.insert(vehicles, {
            vehicleID = vehicle.vehicleID,
            model = vehicle.model or 0,
            vehicleName = displayNameForVehicleModel(vehicle.model),
            numberplate = vehicle.numberplate or tostring(vehicle.vehicleID or ""),
            fuel = vehicle.fuel or 100,
            health = vehicle.health or 1000,
            garaje = in_garage,
            inactivo = in_garage,
        })
    end
    return vehicles
end

-- Cargar datos del teléfono desde MySQL y convertir al formato [DG]Phone
function loadPhoneDataFromMySQL(player)
    if not isElement(player) then return nil end
    local numero = getElementData(player, "numeroTelefono")
    if not numero then return nil end

    local phoneInfo = getPhoneByNumber(numero)
    if not phoneInfo then return nil end

    local numStr = tostring(tonumber(numero) or 0)
    phonePlayerCache[numStr] = player

    exports.sql:query_free("UPDATE `tlf_data` SET `apagado` = 0 WHERE `numero` = " .. tonumber(numero))

    local sms = exports.sql:query_assoc("SELECT * FROM `tlf_sms` WHERE `tlf_receptor` = " .. tonumber(numero) .. " OR `tlf_emisor` = " .. tonumber(numero) .. " ORDER BY `fecha` DESC LIMIT 50") or {}
    local contactsRaw = exports.sql:query_assoc("SELECT * FROM `tlf_contactos` WHERE `tlf_titular` = " .. tonumber(numero) .. " ORDER BY `nombre` ASC") or {}

    local characterID = exports.players:getCharacterID(player)
    local balance = 0
    if characterID then
        local result = exports.sql:query_assoc_single("SELECT `banco` FROM `characters` WHERE `characterID` = " .. characterID)
        if result then balance = tonumber(result.banco) or 0 end
    end

    local vehicles = buildGarageVehicles(player)

    -- Convertir contactos al formato [DG]Phone: {icon, name, number, deleted, id}
    local contact = {}
    for _, c in ipairs(contactsRaw) do
        table.insert(contact, {
            icon = "contact",
            name = tostring(c.nombre),
            number = tostring(c.tlf_contacto),
            deleted = false,
            id = tonumber(c.contacto_ID)
        })
    end

    -- Wallpapers y extractos bancarios desde agenda (JSON) o por defecto
    local wallpapers = {"01", "01"}
    local bankExtract = {}
    if phoneInfo.agenda and phoneInfo.agenda ~= "" then
        local agenda = fromJSON(phoneInfo.agenda)
        if agenda then
            if agenda.wallpaper then wallpapers = agenda.wallpaper end
            if agenda.bank_extract and type(agenda.bank_extract) == "table" then bankExtract = agenda.bank_extract end
        end
    end

    return {
        wallpaper = wallpapers,
        apps = {
            settings = {
                strange = true,
                number = tostring(numero),
                sound = true
            },
            bank = {
                view = true,
                balance = balance,
                extract = bankExtract
            },
            contact = contact,
            sms = sms,
            vehicles = vehicles
        }
    }
end

-- Guardar extractos bancarios en tlf_data.agenda (JSON)
function saveBankExtractToMySQL(numero, extract)
    if not numero or not extract then return end
    local agenda = "{}"
    local phoneInfo = getPhoneByNumber(numero)
    if phoneInfo and phoneInfo.agenda and phoneInfo.agenda ~= "" then
        agenda = phoneInfo.agenda
    end
    local data = fromJSON(agenda) or {}
    data.bank_extract = extract
    exports.sql:query_free("UPDATE `tlf_data` SET `agenda` = '" .. exports.sql:escape_string(toJSON(data)) .. "' WHERE `numero` = " .. tonumber(numero))
end

-- Guardar wallpapers en tlf_data.agenda
function saveWallpapersToMySQL(numero, wallpapers)
    if not numero then return end
    local agenda = "{}"
    local phoneInfo = getPhoneByNumber(numero)
    if phoneInfo and phoneInfo.agenda and phoneInfo.agenda ~= "" then
        agenda = phoneInfo.agenda
    end
    local data = fromJSON(agenda) or {}
    data.wallpaper = wallpapers
    exports.sql:query_free("UPDATE `tlf_data` SET `agenda` = '" .. exports.sql:escape_string(toJSON(data)) .. "' WHERE `numero` = " .. tonumber(numero))
end

-- SMS
addEvent("DGPhone:sendSMS", true)
addEventHandler("DGPhone:sendSMS", root, function(senderNumber, targetNumber, message)
    if not client or not senderNumber or not targetNumber or not message then return end
    local targetPhone = getPhoneByNumber(targetNumber)
    if not targetPhone then
        outputChatBox("Error: Ese número no existe.", client, 255, 100, 100)
        return
    end
    exports.sql:query_insertid("INSERT INTO `tlf_sms` (`sms_ID`, `tlf_receptor`, `tlf_emisor`, `msg`, `fecha`) VALUES (NULL, '" .. tostring(targetNumber) .. "', '" .. tostring(senderNumber) .. "', '" .. exports.sql:escape_string(message) .. "', NOW());")
    outputChatBox("SMS enviado a " .. targetNumber, client, 130, 255, 130)
    local targetPlayer = getPlayerByPhoneNumber(targetNumber)
    if targetPlayer and isElement(targetPlayer) then
        local targetContacts = exports.sql:query_assoc("SELECT * FROM `tlf_contactos` WHERE `tlf_titular` = " .. tonumber(targetNumber)) or {}
        local senderName = contactNameByNumber(senderNumber, targetContacts)
        triggerClientEvent(targetPlayer, "DGPhone:newSMS", resourceRoot, senderNumber, senderName, message)
    end
end)

addEvent("DGPhone:deleteSMS", true)
addEventHandler("DGPhone:deleteSMS", root, function(smsID)
    if not client or not smsID then return end
    local id = tonumber(smsID)
    if not id then return end
    exports.sql:query_free("DELETE FROM `tlf_sms` WHERE `sms_ID` = " .. id)
end)

-- Contactos
addEvent("DGPhone:addContact", true)
addEventHandler("DGPhone:addContact", root, function(phoneNumber, name, contactNumber)
    local player = client or source
    if not player or not isElement(player) or not phoneNumber or not name or not contactNumber then return end
    local query = "INSERT INTO `tlf_contactos` (`contacto_ID`, `tlf_titular`, `nombre`, `tlf_contacto`) VALUES (NULL, '" .. tostring(phoneNumber) .. "', '" .. exports.sql:escape_string(name) .. "', '" .. exports.sql:escape_string(tostring(contactNumber)) .. "');"
    local result = exports.sql:query_insertid(query)
    if result and result > 0 then
        outputChatBox("✓ Contacto " .. name .. " guardado correctamente.", player, 0, 255, 0)
        triggerClientEvent(player, "DGPhone:dataUpdated", resourceRoot)
    else
        outputChatBox("✗ Error al guardar el contacto.", client, 255, 0, 0)
    end
end)

addEvent("DGPhone:deleteContact", true)
addEventHandler("DGPhone:deleteContact", root, function(contactID)
    if not client or not contactID then return end
    local id = tonumber(contactID)
    if not id then return end
    exports.sql:query_free("DELETE FROM `tlf_contactos` WHERE `contacto_ID` = " .. id)
    triggerClientEvent(client, "DGPhone:dataUpdated", resourceRoot)
end)

-- Garaje
addEvent("DGPhone:requestVehicles", true)
addEventHandler("DGPhone:requestVehicles", root, function()
    if not client then return end
    local vehicles = buildGarageVehicles(client)
    triggerClientEvent(client, "DGPhone:receiveVehicles", resourceRoot, vehicles)
end)

addEvent("DGPhone:spawnVehicle", true)
addEventHandler("DGPhone:spawnVehicle", root, function(vehicleID)
    if not client or not vehicleID then return end
    local player = client
    if not exports["players"]:isLoggedIn(player) then return end
    local character_id = exports["players"]:getCharacterID(player)
    local vid = tonumber(vehicleID)
    if not vid then return end
    local vehicle = exports["sql"]:query_assoc_single("SELECT vehicleID, garaje FROM vehicles WHERE vehicleID = " .. vid .. " AND characterID = " .. character_id)
    if not vehicle then
        outputChatBox("Este vehículo no te pertenece.", player, 255, 0, 0)
        return
    end
    if tonumber(vehicle.garaje) == 1 then
        outputChatBox("Este vehículo está en el garaje. Usa Solicitar para sacarlo.", player, 255, 200, 0)
        return
    end
    local worldVehicle = nil
    if exports.vehicles and exports.vehicles.getVehicle then
        worldVehicle = exports.vehicles:getVehicle(vid)
    end
    if not worldVehicle then
        for _, veh in ipairs(getElementsByType("vehicle")) do
            local vehIdData = getElementData(veh, "idveh") or getElementData(veh, "vehicleID")
            if vehIdData and tonumber(vehIdData) == vid then
                worldVehicle = veh
                break
            end
        end
    end
    if not worldVehicle and exports.vehicles and exports.vehicles.reloadVehicle then
        exports.vehicles:reloadVehicle(vid)
        if exports.vehicles.getVehicle then worldVehicle = exports.vehicles:getVehicle(vid) end
    end
    if not worldVehicle or not isElement(worldVehicle) then
        outputChatBox("No se pudo encontrar tu vehículo en el mundo.", player, 255, 0, 0)
        return
    end
    if getElementData(worldVehicle, "cepo") == 1 then
        outputChatBox("Este vehículo está en el depósito policial por un cepo. No puedes traerlo.", player, 255, 80, 80)
        return
    end
    local x, y, z = getElementPosition(player)
    local _, _, rz = getElementRotation(player)
    local spawnX = x + 3 * math.cos(math.rad(rz))
    local spawnY = y + 3 * math.sin(math.rad(rz))
    setElementFrozen(worldVehicle, true)
    setElementPosition(worldVehicle, spawnX, spawnY, z + 0.5)
    setElementRotation(worldVehicle, 0, 0, rz)
    setElementInterior(worldVehicle, getElementInterior(player))
    setElementDimension(worldVehicle, getElementDimension(player))
    setElementCollisionsEnabled(worldVehicle, true)
    setElementVelocity(worldVehicle, 0, 0, 0)
    setElementAngularVelocity(worldVehicle, 0, 0, 0)
    setElementFrozen(worldVehicle, false)
    outputChatBox("Vehículo traído al sitio.", player, 130, 255, 130)
end)

local function tryChargeGarageRequest(player, amount)
    if amount <= 0 then return true end
    if exports["players"]:takeMoney(player, amount) then return true end
    if not (exports.bank and exports.bank.getDinero) then return false end
    local bankBalance = exports.bank:getDinero(player)
    if not bankBalance then return false end
    bankBalance = tonumber(bankBalance) or 0
    if bankBalance < amount then return false end
    local character_id = exports["players"]:getCharacterID(player)
    if not character_id then return false end
    local newBalance = bankBalance - amount
    if exports["sql"]:query_free("UPDATE characters SET banco = " .. newBalance .. " WHERE characterID = " .. character_id) then
        setElementData(player, "Banco", newBalance)
        return true
    end
    return false
end

addEvent("DGPhone:requestVehicleFromGarage", true)
addEventHandler("DGPhone:requestVehicleFromGarage", root, function(vehicleID)
    if not client or not vehicleID then return end
    local player = client
    if not exports["players"]:isLoggedIn(player) then return end
    local id = tonumber(vehicleID)
    if not id then return end
    if activeVehicleRequests[player] then
        outputChatBox("⏳ Ya tienes un vehículo en camino, espera.", player, 255, 150, 0)
        return
    end
    local character_id = exports["players"]:getCharacterID(player)
    local query = exports["sql"]:query_assoc_single("SELECT vehicleID FROM vehicles WHERE characterID = " .. character_id .. " AND garaje = 1 AND vehicleID = " .. id)
    if not query then
        outputChatBox("No tienes ese vehículo en el garaje.", player, 255, 0, 0)
        return
    end
    if REQUEST_COST > 0 and not tryChargeGarageRequest(player, REQUEST_COST) then
        outputChatBox("No tienes suficiente dinero. Costo: $" .. REQUEST_COST, player, 255, 0, 0)
        return
    end
    outputChatBox("⏳ Tu vehículo llegará en " .. REQUEST_DELAY_SEC .. " segundos...", player, 255, 255, 0)
    activeVehicleRequests[player] = true
    setTimer(function()
        if not isElement(player) then activeVehicleRequests[player] = nil return end
        local stillInGarage = exports["sql"]:query_assoc_single("SELECT vehicleID FROM vehicles WHERE characterID = " .. character_id .. " AND garaje = 1 AND vehicleID = " .. id)
        if not stillInGarage then activeVehicleRequests[player] = nil return end
        exports["sql"]:query_free("UPDATE vehicles SET garaje = 0 WHERE vehicleID = " .. id .. " AND characterID = " .. character_id)
        local spawned = exports["vehicles"]:SpawnVehicleFromGarage(player, id)
        if not spawned then
            outputChatBox("Error al spawnear el vehículo.", player, 255, 0, 0)
        else
            outputChatBox("Vehículo sacado del garaje con éxito.", player, 0, 255, 0)
        end
        activeVehicleRequests[player] = nil
        local vehicles = buildGarageVehicles(player)
        triggerClientEvent(player, "DGPhone:receiveVehicles", resourceRoot, vehicles)
    end, REQUEST_DELAY_SEC * 1000, 1)
end)

-- Llamadas con voz MTA (broadcast solo a pareja + cercanos vía voice; NUNCA root)
local function setupCallVoice(call)
    if not call or not isElement(call.caller) or not isElement(call.receiver) then return end
    setPlayerVoiceIgnoreFrom(call.caller, {})
    setPlayerVoiceIgnoreFrom(call.receiver, {})
    setElementData(call.caller, "phone:inCall", true)
    setElementData(call.caller, "phone:callPartner", call.receiver)
    setElementData(call.caller, "phone:callPartnerName", getPlayerName(call.receiver))
    setElementData(call.receiver, "phone:inCall", true)
    setElementData(call.receiver, "phone:callPartner", call.caller)
    setElementData(call.receiver, "phone:callPartnerName", getPlayerName(call.caller))
    -- Pareja directa; voice refresh añade proximidad si el resource está up
    setPlayerVoiceBroadcastTo(call.caller, { call.receiver })
    setPlayerVoiceBroadcastTo(call.receiver, { call.caller })
    local voiceRes = getResourceFromName("voice")
    if voiceRes and getResourceState(voiceRes) == "running" and exports.voice.refreshPlayerVoiceBroadcast then
        exports.voice:refreshPlayerVoiceBroadcast(call.caller)
        exports.voice:refreshPlayerVoiceBroadcast(call.receiver)
    end
end

local function endCallVoice(call)
    if not call then return end
    local voiceRes = getResourceFromName("voice")
    local canRefresh = voiceRes and getResourceState(voiceRes) == "running" and exports.voice.refreshPlayerVoiceBroadcast
    if isElement(call.caller) then
        setElementData(call.caller, "phone:inCall", false)
        setElementData(call.caller, "phone:callPartner", nil)
        setElementData(call.caller, "phone:callPartnerName", nil)
        if canRefresh then
            exports.voice:refreshPlayerVoiceBroadcast(call.caller)
        else
            setPlayerVoiceBroadcastTo(call.caller, {})
        end
    end
    if isElement(call.receiver) then
        setElementData(call.receiver, "phone:inCall", false)
        setElementData(call.receiver, "phone:callPartner", nil)
        setElementData(call.receiver, "phone:callPartnerName", nil)
        if canRefresh then
            exports.voice:refreshPlayerVoiceBroadcast(call.receiver)
        else
            setPlayerVoiceBroadcastTo(call.receiver, {})
        end
    end
end

addEvent("DGPhone:makeCall", true)
addEventHandler("DGPhone:makeCall", root, function(callerNumber, targetNumber)
    local caller = client or source
    if not caller or not isElement(caller) or not callerNumber or not targetNumber then return end
    if playerCalls[caller] then
        outputChatBox("Ya tienes una llamada activa.", caller, 255, 0, 0)
        return
    end
    local targetPhone = getPhoneByNumber(targetNumber)
    if not targetPhone then
        outputChatBox("El número no existe.", caller, 180, 255, 180)
        return
    end
    local receiver = getPlayerByPhoneNumber(targetNumber)
    if not receiver then
        outputChatBox("El número no está disponible.", caller, 180, 255, 180)
        return
    end
    if receiver == caller then
        outputChatBox("No puedes llamarte a ti mismo.", caller, 255, 0, 0)
        return
    end
    if playerCalls[receiver] then
        outputChatBox("El número está comunicando.", caller, 180, 255, 180)
        return
    end
    local callId = "call_" .. getTickCount() .. "_" .. getPlayerName(caller)
    activeCalls[callId] = { caller = caller, receiver = receiver, startTime = nil, speaker = { caller = false, receiver = false } }
    playerCalls[caller] = callId
    playerCalls[receiver] = callId
    local targetContacts = exports.sql:query_assoc("SELECT * FROM `tlf_contactos` WHERE `tlf_titular` = " .. tonumber(targetNumber)) or {}
    local callerName = contactNameByNumber(callerNumber, targetContacts)
    incomingCalls[receiver] = { caller = caller, number = callerNumber, name = callerName, callId = callId }
    local receiverSettings = loadPhoneDataFromMySQL(receiver) or {}
    triggerClientEvent(receiver, "Phone System >> Received call from player", resourceRoot, { name = callerName, number = tostring(callerNumber) }, receiverSettings)
    outputChatBox("📞 Llamada entrante de " .. callerName .. " (" .. callerNumber .. ")", receiver, 0, 255, 0)
    local callerContacts = exports.sql:query_assoc("SELECT * FROM `tlf_contactos` WHERE `tlf_titular` = " .. tonumber(callerNumber)) or {}
    local targetName = contactNameByNumber(targetNumber, callerContacts)
    triggerClientEvent(caller, "Phone System >> Sending call to player", resourceRoot, { name = targetName, number = tostring(targetNumber) })
    outputChatBox("Llamando a " .. targetNumber .. "...", caller, 130, 255, 130)
end)

addEvent("DGPhone:answerCall", true)
addEventHandler("DGPhone:answerCall", root, function()
    local player = client or source
    if not player or not isElement(player) then return end
    local callId = playerCalls[player]
    if not callId then return end
    local call = activeCalls[callId]
    if not call or call.receiver ~= player then return end
    call.startTime = getTickCount()
    setupCallVoice(call)
    incomingCalls[player] = nil
    triggerClientEvent(call.caller, "Phone System >> Accept player call", resourceRoot)
    triggerClientEvent(call.receiver, "Phone System >> Accept player call", resourceRoot)
    outputChatBox("Llamada conectada. Presiona Z para hablar.", call.caller, 0, 255, 0)
    outputChatBox("Llamada conectada. Presiona Z para hablar.", call.receiver, 0, 255, 0)
end)

addEvent("DGPhone:rejectCall", true)
addEventHandler("DGPhone:rejectCall", root, function()
    local player = client or source
    if not player or not isElement(player) then return end
    if incomingCalls[player] then
        local call = incomingCalls[player]
        if call.caller and isElement(call.caller) then
            triggerClientEvent(call.caller, "DGPhone:callEnded", resourceRoot)
            playerCalls[call.caller] = nil
        end
        incomingCalls[player] = nil
    end
    local callId = playerCalls[player]
    if callId then
        local call = activeCalls[callId]
        if call then
            local otherPlayer = (call.caller == player) and call.receiver or call.caller
            endCallVoice(call)
            activeCalls[callId] = nil
            playerCalls[call.caller] = nil
            playerCalls[call.receiver] = nil
            incomingCalls[call.caller] = nil
            incomingCalls[call.receiver] = nil
            if otherPlayer and isElement(otherPlayer) then
                triggerClientEvent(otherPlayer, "DGPhone:callEnded", resourceRoot)
            end
        end
    end
    triggerClientEvent(player, "DGPhone:callEnded", resourceRoot)
end)

addEvent("DGPhone:hangupCall", true)
addEventHandler("DGPhone:hangupCall", root, function()
    local player = client or source
    if not player or not isElement(player) then return end
    local callId = playerCalls[player]
    if not callId then return end
    local call = activeCalls[callId]
    if not call then return end
    endCallVoice(call)
    local otherPlayer = (call.caller == player) and call.receiver or call.caller
    if isElement(otherPlayer) then triggerClientEvent(otherPlayer, "DGPhone:callEnded", resourceRoot) end
    triggerClientEvent(player, "DGPhone:callEnded", resourceRoot)
    activeCalls[callId] = nil
    playerCalls[call.caller] = nil
    playerCalls[call.receiver] = nil
    incomingCalls[call.caller] = nil
    incomingCalls[call.receiver] = nil
end)

addEventHandler("onPlayerQuit", root, function()
    local player = source
    local playerPhone = getElementData(player, "numeroTelefono")
    if playerPhone then phonePlayerCache[tostring(tonumber(playerPhone) or 0)] = nil end
    activeVehicleRequests[player] = nil
    local callId = playerCalls[player]
    if callId then
        local call = activeCalls[callId]
        if call then
            local otherPlayer = (call.caller == player) and call.receiver or call.caller
            if isElement(otherPlayer) then
                triggerClientEvent(otherPlayer, "DGPhone:callEnded", resourceRoot)
            end
            endCallVoice(call)
            activeCalls[callId] = nil
            playerCalls[call.caller] = nil
            playerCalls[call.receiver] = nil
        end
    end
    incomingCalls[player] = nil
end)
