function getStaff( duty ) 
	local t = { }
	for key, value in ipairs( getElementsByType( "player" ) ) do
		if hasObjectPermissionTo( value, "command.acceptreport", false ) then
			if not duty or exports.players:getOption( value, "staffduty" ) then
				t[ #t + 1 ] = value
			end
		end
	end
	return t
end

function staffMessageAdmin( message )
	for key, value in ipairs( getStaff( true ) ) do
		outputChatBox( message, value, 255, 0, 0 )
	end
end 

function aplicarBan(tipo, cadena, horas, razon, banner)
	if tipo == 1 then -- IP
		local sqlr = exports.sql:query_assoc("SELECT * FROM `wcf1_user` WHERE `lastIP` LIKE '"..tostring(cadena).."' OR `regIP` LIKE '"..tostring(cadena).."'")
		for k, v in ipairs (sqlr) do
			ipBanL = false
			ipBanR = false
			serialBanL = false
			serialBanR = false
			for banID, ban in ipairs ( getBans() ) do
				local ip = getBanIP ( ban )
				local serial = getBanSerial ( ban )
				if ip then
					if ip == v.lastIP then
						ipBanL = true
					end
					if ip == v.regIP then
						ipBanR = true
					end
				end
				if serial then
					if serial == v.lastSerial then
						serialBanL = true
					end
					if serial == v.regSerial then
						serialBanR = true
					end
				end
			end
			if ipBanL == false then
				addBan( v.lastIP, nil, nil, banner, razon, math.ceil( horas*60*60 ) )
			end
			if ipBanR == false then
				addBan( v.regIP, nil, nil, banner, razon, math.ceil( horas*60*60 ) )
			end
			if serialBanL == false then
				aplicarBan(2, tostring(v.lastSerial), horas, tostring(razon), banner)
			end
			if serialBanR == false then
				aplicarBan(2, tostring(v.regSerial), horas, tostring(razon), banner)
			end
			exports.sql:query_free("UPDATE `wcf1_user` SET `banned` = '1', `banReason` = '"..tostring(razon).."', `banUser` = '"..tostring(exports.players:getUserID(banner)).."' WHERE `userID` = "..v.userID)
			outputChatBox("Cuenta baneada: "..tostring(v.username), banner, 0, 255, 0)
		end
	elseif tipo == 2 then -- Serial
		local sqlr = exports.sql:query_assoc("SELECT * FROM `wcf1_user` WHERE `lastSerial` LIKE '"..tostring(cadena).."' OR `regSerial` LIKE '"..tostring(cadena).."'")
		for k, v in ipairs (sqlr) do
			ipBanL = false
			ipBanR = false
			serialBanL = false
			serialBanR = false
			for banID, ban in ipairs ( getBans() ) do
				local ip = getBanIP ( ban )
				local serial = getBanSerial ( ban )
				if ip then
					if ip == v.lastIP then
						ipBanL = true
					end
					if ip == v.regIP then
						ipBanR = true
					end
				end
				if serial then
					if serial == v.lastSerial then
						serialBanL = true
					end
					if serial == v.regSerial then
						serialBanR = true
					end
				end
			end
			if ipBanL == false then
				aplicarBan(1, tostring(v.lastIP), horas, tostring(razon), banner)
			end
			if ipBanR == false then
				aplicarBan(1, tostring(v.regIP), horas, tostring(razon), banner)
			end
			if serialBanL == false then
				addBan( nil, nil, v.lastSerial, banner, razon, math.ceil( horas*60*60 ) )
			end
			if serialBanR == false then
				addBan( nil, nil, v.regSerial, banner, razon, math.ceil( horas*60*60 ) )
			end
			exports.sql:query_free("UPDATE `wcf1_user` SET `banned` = '1', `banReason` = '"..tostring(razon).."', `banUser` = '"..tostring(exports.players:getUserID(banner)).."' WHERE `userID` = "..v.userID)
			outputChatBox("Cuenta baneada: "..tostring(v.username), banner, 0, 255, 0)
		end
	end
end

function banearSerial ( thePlayer, commandName, serial, horas, ... )
	if hasObjectPermissionTo(thePlayer, 'command.ban', false) then
		if ( serial ) and ( horas ) and ( ... ) then
			local horas = tonumber(horas)
			local razon = table.concat( { ... }, " " )
			if horas == 0 then
				staffMessageAdmin(getPlayerName(thePlayer):gsub("_", " ")..  " ha baneado el serial " ..serial.. " permanentemente.")
			else
				staffMessageAdmin(getPlayerName(thePlayer):gsub("_", " ")..  " ha baneado el serial " ..serial.. " durante "..tostring(horas).." horas.")
			end
			staffMessageAdmin("Razón: "..razon)
			aplicarBan(2, tostring(serial), horas, tostring(razon), thePlayer)
		else
			outputChatBox("Síntaxis: /banserial [serial] [horas] [razón]", thePlayer, 255, 255, 255)
		end
	else
		outputChatBox("Acceso denegado.", thePlayer, 255, 0, 0)
	end
end
addCommandHandler ("banserial", banearSerial)

function banearIP ( thePlayer, commandName, ip, horas, ... )
	if hasObjectPermissionTo(thePlayer, 'command.ban', false) then
		if ( ip ) and ( horas ) and ( ... ) then
			local horas = tonumber(horas)
			local razon = table.concat( { ... }, " " )
			if horas == 0 then
				staffMessageAdmin(getPlayerName(thePlayer):gsub("_", " ")..  " ha baneado la IP " ..ip.. " permanentemente.")
			else
				staffMessageAdmin(getPlayerName(thePlayer):gsub("_", " ")..  " ha baneado la IP " ..ip.. " durante "..tostring(horas).." horas.")
			end
			staffMessageAdmin("Razón: "..razon)
			aplicarBan(1, tostring(ip), horas, tostring(razon), thePlayer)
		else
			outputChatBox("Síntaxis: /banip [ip] [horas] [razón]", thePlayer, 255, 255, 255)
		end
	else
		outputChatBox("Acceso denegado.", thePlayer, 255, 0, 0)
	end
end
addCommandHandler ( "banip", banearIP )

local WEBHOOK_RBS  = "https://discord.com/api/webhooks/1485992811701473412/8ysg0zSXI-oakfP0yPgwopmF8Z6baKBD9PfQ81oCgurw9VZvHT6OOmR2eIKLmcxbsDJo"
local WEBHOOK_RBIP = "https://discord.com/api/webhooks/1485992492758470763/E9S4knc_HWrnrhTtNQiks54Lu_JIQMp6W_GO6L6U4dbwyIN7g1GMnyYErGGBNd4tAxAK"

local function sendDiscordWebhookLog(url, title, lines)
	if not url or url == "" then return end
	local text = table.concat(lines or {}, "\n")
	local payload = toJSON({
		username = "Logs Admin",
		embeds = {
			{
				title = title or "Log",
				description = text,
				color = 16753920,
				footer = { text = "Colombia Reals" },
				timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ")
			}
		}
	})
	payload = string.sub(payload, 2, -2)
	fetchRemote(url, {
		method = "POST",
		postData = payload,
		headers = { ["Content-Type"] = "application/json" }
	}, function() end)
end

function removeBanSerial (player, cmd, serial)
	local serial = tostring(serial)
	local banquitado = false
	if hasObjectPermissionTo(player, 'command.adminchat', false) then
		for k, v in ipairs(getBans()) do
			if getBanSerial(v) == serial then
				removeBan(v)
				banquitado = true
				outputChatBox("Has removido el ban al serial "..getBanSerial(v)..".", player, 0, 255, 0)
			end
		end
		if banquitado == true then
			local sqlr = exports.sql:query_assoc("SELECT username, lastSerial, regSerial, userID FROM wcf1_user")
			for k, v in ipairs (sqlr) do
				if v.regSerial == serial or v.lastSerial == serial then
					exports.sql:query_free("UPDATE wcf1_user SET banned = 0 WHERE userID = "..v.userID)
					outputChatBox("Has removido el ban a la cuenta "..tostring(v.username)..".", player, 0, 255, 0)
				end
			end	
		end
		sendDiscordWebhookLog(WEBHOOK_RBS, "rbs ejecutado", {
			"**Admin:** "..tostring(getPlayerName(player):gsub("_", " ")),
			"**Serial:** `"..tostring(serial).."`",
			"**Resultado:** "..(banquitado and "Ban removido" or "No se encontró ban activo")
		})
	else
		outputChatBox("Acceso denegado.", player, 255, 0, 0)
	end
end
addCommandHandler("rbs", removeBanSerial)	

function removeBanIP (player, cmd, ip)
	local ip = tostring(ip)
	local banquitado = false
	if hasObjectPermissionTo(player, 'command.adminchat', false) then
		for k, v in ipairs(getBans()) do
			if getBanIP(v) == ip then
				removeBan(v)
				banquitado = true
				outputChatBox("Has removido el ban a la IP "..getBanIP(v)..".", player, 0, 255, 0)
			end
		end
		if banquitado == true then
			local sqlr = exports.sql:query_assoc("SELECT username, lastIP, regIP, userID FROM wcf1_user")
			for k, v in ipairs (sqlr) do
				if v.regIP == ip or v.lastIP == ip then
					exports.sql:query_free("UPDATE wcf1_user SET banned = 0 WHERE userID = "..v.userID)
					outputChatBox("Has removido el ban a la cuenta "..tostring(v.username)..".", player, 0, 255, 0)
				end
			end	
		end
		sendDiscordWebhookLog(WEBHOOK_RBIP, "rbip ejecutado", {
			"**Admin:** "..tostring(getPlayerName(player):gsub("_", " ")),
			"**IP:** `"..tostring(ip).."`",
			"**Resultado:** "..(banquitado and "Ban removido" or "No se encontró ban activo")
		})
	else
		outputChatBox("Acceso denegado.", player, 255, 0, 0)
	end
end
addCommandHandler("rbip", removeBanIP)

function obtenerVehiculos(player, cmd, other)
	if hasObjectPermissionTo(player, "command.acceptreport", false) then
	--if not other then outputChatBox("Síntaxis: /"..tostring(cmd).." [jugador]", player, 255, 255, 255) return end
		local otro, nombre = exports.players:getFromName(player, other)
		if otro then
			outputChatBox("Vehículos de "..nombre, player, 0, 255, 0)
			local sql = exports.sql:query_assoc("SELECT vehicleID, model, color1, color2, inactivo, cepo FROM vehicles WHERE characterID = "..exports.players:getCharacterID(otro))
			for k, v in ipairs(sql) do
				if v.inactivo == 0 then inactivo = "#FFFFFFN/A" else inactivo = "#FF0000Embargado, en mano de concesionarios por no renovar el vehículo." end
				if v.cepo == 1 then inactivo = "#FF0000Tiene cepo." end
				outputChatBox("ID "..tostring(v.vehicleID).." - "..getVehicleNameFromModel(v.model).." - Color 1: "..tostring(v.color1).."###### - #00FF00Color 2:"..tostring(v.color2).."###### - #00FF00Llave: ".. ( exports.items:has(otro, 1, tonumber(v.vehicleID)) and "#00FF00Sí" or "#FF0000NO" ) .. " - #00FF00Otro: " ..tostring(inactivo), player, 0, 255, 0, true)
			end
		end
	end
end
addCommandHandler("vehs", obtenerVehiculos)
addCommandHandler("vehiculos", obtenerVehiculos)

function obtenerInteriores(player, cmd, other)
	if hasObjectPermissionTo(player, "command.acceptreport", false) then
	if not other then outputChatBox("Síntaxis: /"..tostring(cmd).." [jugador]", player, 255, 255, 255) return end
		local otro, nombre = exports.players:getFromName(player, other)
		if otro then
			outputChatBox("Interiores de "..nombre, player, 0, 255, 0)
			local sql = exports.sql:query_assoc("SELECT interiorID, interiorName, interiorType FROM interiors WHERE characterID = "..exports.players:getCharacterID(otro))
			for k, v in ipairs(sql) do
				outputChatBox("ID "..tostring(v.interiorID).." - Nombre: "..tostring(v.interiorName).." - #00FF00Llave: ".. ( exports.items:has(otro, 2, tonumber(v.interiorID)) and "#00FF00Sí" or "#FF0000NO" ), player, 0, 255, 0, true)
			end
		end
	end
end
addCommandHandler("ints", obtenerInteriores)
addCommandHandler("interiores", obtenerInteriores)

function LineaConIMEI(imei)
	if imei then
		local imeiok = string.format("%13.0f",imei)
		local consulta = exports.sql:query_assoc_single("SELECT `numero` FROM `tlf_data` WHERE `estado` = 0 AND `imei` = "..tostring(imeiok))
		if consulta then
			return consulta.numero
		else
			return -1
		end
	end
end

function obtenerTitular(player, cmd, id, tipo)
	if hasObjectPermissionTo(player, "command.acceptreport", false) or exports.factions:isPlayerInFaction(player, 1) then
	if not id or not tipo then outputChatBox("Síntaxis: /"..tostring(cmd).." [ID/numero] [1=vehiculo, 2=interior, 3=numero telefono]", player, 255, 255, 255) return end
		local tipo = tonumber(tipo)
		if tipo == 1 then
			local sql = exports.sql:query_assoc_single("SELECT characterID FROM vehicles WHERE vehicleID = " .. tostring(id))
			if not sql or not sql.characterID then outputChatBox("Este ID de vehículo no tiene ningún titular o no existe.", player, 255, 0, 0) return end
			if sql.characterID > 0 then
				local sql2 = exports.sql:query_assoc_single("SELECT characterName FROM characters WHERE characterID = " .. tostring(sql.characterID))
				if sql2 and sql2.characterName then
					titular = sql2.characterName
				else
					titular = "(( Error Grave. Revisa el ID ))"
				end
			else
				titular = exports.factions:getFactionName(math.abs(sql.characterID))
			end
			if exports.factions:isPlayerInFaction(player, 1) and not exports.players:getOption(player, "staffduty") == true then
				local message = "Aquí "..getPlayerName(player):gsub("_", " ")..", solicito el propietario del vehículo con matrícula "..tostring(id).."."
				exports.factions:sendMessageToFaction( 1, "(( " .. exports.factions:getFactionTag( 1 ) .. " )) " .. getPlayerName( player ):gsub("_", " ") .. ": " .. message, 127, 127, 255 )
				exports.factions:sendMessageToFaction( 1, "(( " .. exports.factions:getFactionTag( 1 ) .. " )) Central: Central para Agente " .. getPlayerName( player ):gsub("_", " ") .. ", el titular con matrícula "..tostring(id).." es "..tostring(titular)..".", 127, 127, 255 )
			else
				outputChatBox("El dueño del vehículo con el ID " .. id .. " es " ..tostring(titular), player, 0, 255, 0)
			end
		elseif tipo == 2 then
			local sql = exports.sql:query_assoc_single("SELECT characterID FROM interiors WHERE interiorID = " .. tostring(id))
			if not sql or not sql.characterID then outputChatBox("Este ID de interior no tiene ningún titular o no existe.", player, 255, 0, 0) return end
			if sql.characterID > 0 then
				local sql2 = exports.sql:query_assoc_single("SELECT characterName FROM characters WHERE characterID = " .. tostring(sql.characterID))
				if not sql2 then titular = "((PJ borrado))" end
				titular = sql2.characterName
			else
				titular = exports.factions:getFactionName(math.abs(sql.characterID))
			end
			if exports.factions:isPlayerInFaction(player, 1) and not exports.players:getOption(player, "staffduty") == true then
				local message = "Aquí "..getPlayerName(player):gsub("_", " ")..", solicito el propietario del interior ID "..tostring(id).."."
				exports.factions:sendMessageToFaction( 1, "(( " .. exports.factions:getFactionTag( 1 ) .. " )) " .. getPlayerName( player ):gsub("_", " ") .. ": " .. message, 127, 127, 255 )
				exports.factions:sendMessageToFaction( 1, "(( " .. exports.factions:getFactionTag( 1 ) .. " )) Central: Central para Agente " .. getPlayerName( player ):gsub("_", " ") .. ", el titular del interior "..tostring(id).." es "..tostring(titular)..".", 127, 127, 255 )
			else
				outputChatBox("El dueño del interior con el ID " .. id .. " es " ..tostring(titular), player, 0, 255, 0)
			end
		elseif tipo == 3 then
			local sql = exports.sql:query_assoc_single("SELECT titular FROM tlf_data WHERE numero = " .. id)
			if not sql or not sql.titular then outputChatBox("Este ID de interior no tiene ningún titular o no existe.", player, 255, 0, 0) return end
			if sql.titular > 0 then
				local sql2 = exports.sql:query_assoc_single("SELECT characterName FROM characters WHERE characterID = " .. tostring(sql.titular))
				titular = sql2.characterName
			else
				titular = exports.factions:getFactionName(math.abs(sql.titular))
			end
			if exports.factions:isPlayerInFaction(player, 1) and not exports.players:getOption(player, "staffduty") == true then
				local message = "Aquí "..getPlayerName(player):gsub("_", " ")..", solicito el propietario del número "..tostring(id).."."
				exports.factions:sendMessageToFaction( 1, "(( " .. exports.factions:getFactionTag( 1 ) .. " )) " .. getPlayerName( player ):gsub("_", " ") .. ": " .. message, 127, 127, 255 )
				exports.factions:sendMessageToFaction( 1, "(( " .. exports.factions:getFactionTag( 1 ) .. " )) Central: Central para Agente " .. getPlayerName( player ):gsub("_", " ") .. ", el titular del número "..tostring(id).." es "..tostring(titular)..".", 127, 127, 255 )
			else
				outputChatBox("El dueño del número " .. id .. " es " ..tostring(titular), player, 0, 255, 0)
			end
		end
	end
end
addCommandHandler("titular", obtenerTitular)

function obtenerTitularFac(player, cmd, fac)
	if hasObjectPermissionTo(player, "command.acceptreport", false) then
	if not fac then outputChatBox("Síntaxis: /"..tostring(cmd).." [factionID]", player, 255, 255, 255) return end
		local titular = exports.sql:query_assoc("SELECT vehicleID, model FROM vehicles WHERE characterID = -"..tonumber(fac))
		for k, v in ipairs(titular) do
			if v then
			outputChatBox("Vehiculo ID "..tostring(v.vehicleID)..". Modelo:"..getVehicleNameFromModel(v.model)..".",player, 0, 255, 0)	
			end
		end
	end
end
addCommandHandler("vehsf", obtenerTitularFac)

function setPassword(username, password)
	local username = tostring(username)
	local password = tostring(password)
	if username and password then
		local salt = ''
		local chars = { 'a', 'b', 'c', 'd', 'e', 'f', 0, 1, 2, 3, 4, 5, 6, 7, 8, 9 }
		for i = 1, 40 do
			salt = salt .. chars[ math.random( 1, #chars ) ]
		end
		local d = exports.sql:query_assoc_single( "SELECT userID FROM wcf1_user WHERE LOWER(`username`) = LOWER('%s')", username )
		local newpass = hash("sha1", tostring(salt)..tostring(hash("sha1", tostring(salt)..tostring(hash("sha1", password)))))
		local sql, error = exports.sql:query_free( "UPDATE wcf1_user SET salt = '%s' WHERE userID = " .. d.userID, salt )
		local sql2, error2 = exports.sql:query_free( "UPDATE wcf1_user SET password = '%s' WHERE userID = " .. d.userID, newpass )
		if sql and sql2 and not error and not error2 then
			return true
		else
			return false
		end
	end
end

function borrarMiPJ(player, cmd, con)
	if not con or tostring(con) ~= "ok" then
		outputChatBox("Estás a punto de eliminar tu personaje "..getPlayerName(player):gsub("_", " ")..".Ten en cuenta:", player, 255, 255, 255)
		outputChatBox("- Todas tus pertenencias serán eliminadas. No se podrán recuperar.", player, 0, 255, 0)
		outputChatBox("- El coste es de 700$, que deberás de tener encima.", player, 0, 255, 0)
		outputChatBox("- Si tienes un vehículo/interior asociado a un préstamo, se eliminará.", player, 0, 255, 0)
		outputChatBox("- Si tienes condena IC, NO puedes eliminar tu personaje.", player, 0, 255, 0)
		outputChatBox("- Por seguridad, quedará registrada IP, serial, nombre del PJ, fecha y hora.", player, 0, 255, 0)
		outputChatBox("Usa /borrarmipj ok para borrar definitivamente tu personaje.", player, 255, 255, 0)
	else
		-- Primero, realizar comprobaciones de seguridad para evitar malentendidos.
		local datos = exports.sql:query_assoc_single("SELECT regSerial FROM wcf1_user WHERE userID = ".. exports.players:getUserID(player))
		if datos and datos.regSerial then
			if tostring(datos.regSerial) ~= getPlayerSerial(player) then
				outputChatBox("No se ha podido eliminar este personaje. Estás desde un PC distinto del que registró la cuenta.", player, 255, 0, 0)
				return
			end
		else
			outputChatBox("Se ha producido un error grave. Inténtalo de nuevo más tarde.", player, 255, 0, 0)
			return
		end
		local ajail = tonumber(getElementData(player, "ajail"))
		if ajail and ajail >= 1 then outputChatBox("Estás cumpliendo condena IC. Eliminación cancelada.", player, 255, 0, 0) return end
		if not exports.players:takeMoney(player, 700) then
			outputChatBox("No tienes encima los 700$ necesarios. Eliminación cancelada.", player, 255, 0, 0)
			return
		end
		-- Segundo, solicitar datos de los interiores/vehículos con prestamos, para proceder a su eliminación.
		local prestamos = exports.sql:query_assoc("SELECT * FROM prestamos WHERE characterID = "..exports.players:getCharacterID(player))
		for k, v in ipairs(prestamos) do
			if tonumber(v.tipo) == 1 then -- Es un vehículo
				--local vehicle = exports.vehicles:getVehicle(tonumber(v.objetoID))
				--if vehicle then
					--exports.vehicles:deleteVehicle(vehicle)
				--end
			elseif tonumber(v.tipo) == 2 then -- Es un interior
				exports.interiors:solicitarVentaInterior(v.objetoID)
			end
		end
		local charID = tonumber(exports.players:getCharacterID(player))
		outputChatBox("Tu personaje "..getPlayerName(player):gsub("_", " ").. " ha sido eliminado. Reconexión en 5 segundos.", player, 0, 255, 0)
		exports.logs:addLogMessage("/pj/"..getPlayerName(player):gsub("_", " "), "PJ Eliminado - cID: "..tostring(exports.players:getCharacterID(player)).." - IP: "..tostring(getPlayerIP(player)).." - Serial: "..tostring(getPlayerSerial(player))..".")
		setTimer(redirectPlayer, 5000, 1, player, "", 0)
		setTimer(function ()
		exports.sql:query_free("DELETE FROM prestamos WHERE characterID = "..charID)
		exports.sql:query_free("DELETE FROM characters WHERE characterID = "..charID)
		exports.sql:query_free("DELETE FROM armas_suelo WHERE characterID = "..charID)
		exports.sql:query_free("DELETE FROM items WHERE owner = "..charID)
		exports.sql:query_free("DELETE FROM multas WHERE characterID = "..charID)
		end, 7000, 1, charID)
	end
end
--addCommandHandler("borrarmipj", borrarMiPJ)

function inactivoVehiculo(player, c, vehicleID)
	if hasObjectPermissionTo(player, "command.modchat", false) then
		if not vehicleID then outputChatBox("Sintaxis: /inactivo [vehicleID]", player, 255, 255, 255) return end
		local vehicle = exports.vehicles:getVehicle(tonumber(vehicleID))
		if vehicle then
			outputChatBox("Has marcado como inactivo el vehículo con ID "..tostring(vehicleID), player, 255, 0, 0)
			exports.sql:query_free("UPDATE vehicles SET inactivo = 1 WHERE vehicleID = ".. vehicleID)
			destroyElement(vehicle)
		end
	else
		outputChatBox("Acceso denegado.", player, 255, 0, 0)
	end
	outputChatBox("Comando desactivado, el sistema ha sido removido.", player, 255, 0, 0)
end
addCommandHandler("inactivo", inactivoVehiculo)

function activoVehiculo(player, c, vehicleID)
	if hasObjectPermissionTo(player, "command.modchat", false) then
		if not vehicleID then outputChatBox("Sintaxis: /activo [vehicleID]", player, 255, 255, 255) return end
		local vehicle = exports.vehicles:getVehicle(tonumber(vehicleID))
		if not vehicle then
			local sql = exports.sql:query_assoc_single("SELECT cepo FROM vehicles WHERE vehicleID = "..tostring(vehicleID))
			if sql then
				if tonumber(sql.cepo) == 1 then outputChatBox("¡Ups! Este vehículo tiene cepo. Avisa al usuario.", player, 255, 0, 0) return end
				outputChatBox("Has marcado como activo el vehículo con ID "..tostring(vehicleID), player, 0, 255, 0)
				exports.sql:query_free("UPDATE vehicles SET inactivo = 0 WHERE vehicleID = ".. vehicleID)
				exports.vehicles:reloadVehicle(tonumber(vehicleID))
			else
				outputChatBox("¡Ups! Este vehículo no existe. Revisa el ID especificado.", player, 255, 0, 0)
			end
		end
	else
		outputChatBox("Acceso denegado.", player, 255, 0, 0)
	end
end
addCommandHandler("activo", activoVehiculo)

function avisoATitulares()
	local charID = exports.players:getCharacterID(source)
	if charID then
		local sql = exports.sql:query_assoc("SELECT vehicleID FROM vehicles WHERE inactivo = 1 AND characterID = "..charID)
		for k, v in ipairs(sql) do
			outputChatBox("Tu vehículo ID "..tostring(v.vehicleID).." ha sido embargado por impago de impuestos.", source, 255, 0, 0)
		end
	end
end
addEventHandler("onCharacterLogin", getRootElement(), avisoATitulares)

function inactivoMasivo ( player, c )
	if hasObjectPermissionTo( player, "command.modchat", false ) then
		local x, y, z = getElementPosition( player )
		local dimension = getElementDimension( player )
		local interior = getElementInterior( player )
		for index, vehicle in ipairs ( getElementsByType ( "vehicle" ) ) do
			local px, py, pz = getElementPosition( vehicle )
			if getDistanceBetweenPoints3D( x, y, z, px, py, pz ) <= 5 then
				local idveh = tonumber(getElementData ( vehicle, "idveh" ))
				inactivoVehiculo(player, c, idveh)
			end
		end
	end
end
addCommandHandler("inactivoMasivo", inactivoMasivo)

function sacarVehiculo(player, c, vehicleID)
    if not vehicleID then 
        outputChatBox("Sintaxis: /sacarveh [ID Del Vehiculo]", player, 255, 255, 255)
        return
    end

    local id = tonumber(vehicleID)
    local sql = exports.sql:query_assoc_single(
        "SELECT inactivo FROM vehicles WHERE vehicleID = "..tostring(id)
    )

    if not sql then
        outputChatBox("El vehículo no existe. Revisa el ID.", player, 255, 0, 0)
        return
    end

    if tonumber(sql.inactivo) == 0 then
        outputChatBox("Este vehículo no está inactivo.", player, 255, 255, 0)
        return
    end

    if getPlayerMoney(player) < 500000 then
        outputChatBox("No tienes suficiente dinero. Necesitas $500.000.", player, 255, 0, 0)
        return
    end

    takePlayerMoney(player, 500000)
    exports.sql:query_free("UPDATE vehicles SET inactivo = 0 WHERE vehicleID = "..id)
    exports.vehicles:reloadVehicle(id)

    local vehicle = exports.vehicles:getVehicle(id)
    if vehicle then
        local x, y, z = getElementPosition(player)
        local rot = getPedRotation(player)
        local offsetX = math.cos(math.rad(rot - 90)) * 2
        local offsetY = math.sin(math.rad(rot - 90)) * 2
        setElementPosition(vehicle, x + offsetX, y + offsetY, z)
        setElementRotation(vehicle, 0, 0, rot)
    end

    exports["crp_notify"]:AddSuccess(player, "Exito", "Has activado tu vehiculo con ID "..tostring(id).." Por Un Total De $500,000.")
end
addCommandHandler("sacarveh", sacarVehiculo)

local function getJugadoresFaccion( factionID )
	local p = { }
	for index,value in ipairs(getElementsByType("player")) do 
		if exports.factions:isPlayerInFaction( value, factionID ) or getElementData(value, "enc"..tostring(factionID)) then 
			table.insert( p, value )
		end 
	end 
	return p
end

function utilesDeServicio(player)
	if hasObjectPermissionTo( player, "command.modchat", false ) then
		local policias = getJugadoresFaccion(1)
		local poliDuty = {}
		for _, v in ipairs(policias) do
			if getElementData(v, "duty") then
				poliDuty[#poliDuty+1] = exports.players:getID(v)
			end
		end
		local idsPoli = #poliDuty > 0 and " ("..table.concat(poliDuty, ", ")..")" or ""

		local medicos = getJugadoresFaccion(2)
		local medDuty = {}
		for _, v in ipairs(medicos) do
			if getElementData(v, "dutyS") then
				medDuty[#medDuty+1] = exports.players:getID(v)
			end
		end
		local idsMed = #medDuty > 0 and " ("..table.concat(medDuty, ", ")..")" or ""

		local m1 = getJugadoresFaccion(3)
		local m2 = getJugadoresFaccion(11)
		local m3 = getJugadoresFaccion(14)
		local m4 = getJugadoresFaccion(12)
		local todosMec = {}
		for _, v in ipairs(m1) do todosMec[#todosMec+1] = v end
		for _, v in ipairs(m2) do todosMec[#todosMec+1] = v end
		for _, v in ipairs(m3) do todosMec[#todosMec+1] = v end
		for _, v in ipairs(m4) do todosMec[#todosMec+1] = v end
		local mecDuty = {}
		for _, v in ipairs(todosMec) do
			if getElementData(v, "dutym") then
				mecDuty[#mecDuty+1] = exports.players:getID(v)
			end
		end
		local idsMec = #mecDuty > 0 and " ("..table.concat(mecDuty, ", ")..")" or ""

		local gobierno = getJugadoresFaccion(5)
		local govDuty = {}
		for _, v in ipairs(gobierno) do
			if getElementData(v, "account:gmduty") then
				govDuty[#govDuty+1] = exports.players:getID(v)
			end
		end
		local idsGov = #govDuty > 0 and " ("..table.concat(govDuty, ", ")..")" or ""

		outputChatBox("~~Listado de Agentes/Medicos y demas conectados~~", player, 255, 0, 0)
		outputChatBox("Agentes de Policia: "..tostring(#policias)..idsPoli..".", player, 0, 255, 0)
		outputChatBox("Medicos/Bomberos: "..tostring(#medicos)..idsMed..".", player, 0, 255, 0)
		outputChatBox("Mecanicos: "..tostring(#todosMec)..idsMec..".", player, 0, 255, 0)
		outputChatBox("Gobierno: "..tostring(#gobierno)..idsGov..".", player, 0, 255, 0)
	end
end
addCommandHandler("conectados", utilesDeServicio)
addCommandHandler("agentes", utilesDeServicio)
addCommandHandler("medicos", utilesDeServicio)
addCommandHandler("mecanicos", utilesDeServicio)
addCommandHandler("operativos", utilesDeServicio)

local WEBHOOK_CK2 = "https://discord.com/api/webhooks/1532410808758304999/uC_lDuZPL-rrJzwsVATRMxtdg8qlPVXQKoyzeLBiB7THktB0Y1h0a8wdtXRM7KuJCunX"

function enviarLogDiscordCK2(adminNombre, usuarioNombre, serialUsuario, fechaStr, horaStr, razonStr)
    local payload = {
        embeds = {{
            title = "APLICACION DE CK2",
            color = 15158332,
            fields = {
                { name = "Admin", value = tostring(adminNombre), inline = true },
                { name = "User", value = tostring(usuarioNombre), inline = true },
                { name = "Serial", value = tostring(serialUsuario), inline = true },
                { name = "Fecha", value = tostring(fechaStr), inline = true },
                { name = "Horario", value = tostring(horaStr), inline = true },
                { name = "Razon", value = tostring(razonStr), inline = false }
            },
            footer = { text = "Sistema de Logs CK2" }
        }}
    }
    local jsonData = toJSON(payload, true)
    if string.sub(jsonData, 1, 1) == "[" then
        jsonData = string.sub(jsonData, 2, -2)
    end
    fetchRemote(WEBHOOK_CK2, {
        method = "POST",
        headers = {
            ["Content-Type"] = "application/json"
        },
        postData = jsonData,
        connectionAttempts = 2,
        connectTimeout = 10000
    }, function(responseData, responseInfo) end)
end

function aplicarCK(player, cmd, otherPlayer, ...)
	if hasObjectPermissionTo( player, "command.modchat", false ) then
		if not otherPlayer then
			triggerClientEvent(player, "admin:abrirPanelCK2", player)
			return
		end
		local other, name = exports.players:getFromName( player, otherPlayer )
		if other then
			local razon = table.concat( { ... }, " " ):gsub( "_", " " )
			if #razon < 1 then
				triggerClientEvent(player, "admin:abrirPanelCK2", player)
				return
			end
			local charID = exports.players:getCharacterID(other)
			exports.sql:query_free("UPDATE characters SET ck2 = 1, CKuIDStaff = '"..tostring(exports.players:getUserID(player)).."' WHERE characterID = "..tostring(charID))
			outputChatBox("Has aplicado el CK2 a "..name..".", player, 0, 255, 0)
			outputChatBox("Razon: "..tostring(razon), player, 0, 255, 0)
			outputChatBox("El staff "..tostring(getPlayerName(player):gsub("_", " ")).." te ha aplicado CK2 a tu personaje.", other, 0, 255, 0)
			outputChatBox("Razon: "..tostring(razon), other, 0, 255, 0)
			outputChatBox("Puedes acudir al foro si no estas de acuerdo. Reconexion en 5 segundos.", other, 0, 255, 0)

			local tsColombia = getRealTime().timestamp - 5 * 3600
			local tColombia = getRealTime(tsColombia)
			local fechaStr = string.format("%02d/%02d/%04d", tColombia.monthday, tColombia.month + 1, tColombia.year + 1900)
			local horaStr = string.format("%02d:%02d:%02d", tColombia.hour, tColombia.minute, tColombia.second)
			local adminNombre = getPlayerName(player):gsub("_", " ")
			local serialUsuario = getPlayerSerial(other) or "Desconocido"

			enviarLogDiscordCK2(adminNombre, name, serialUsuario, fechaStr, horaStr, razon)
			exports.logs:addLogMessage("listado_ck", "PJ Ckeado: "..name..". Staff: "..exports.players:getUserName(player)..". Razon: "..tostring(razon))
			local razonKick = "Se te ha aplicado CK2. Razon: " .. tostring(razon)
			setTimer(kickPlayer, 1500, 1, other, player, razonKick)
		end
	end
end
addCommandHandler("aplicarck", aplicarCK)

addEvent("admin:aplicarCK2DesdePanel", true)
addEventHandler("admin:aplicarCK2DesdePanel", root, function(targetPlayerStr, razonStr)
    if not client or not hasObjectPermissionTo(client, "command.modchat", false) then return end
    aplicarCK(client, "aplicarck", targetPlayerStr, razonStr)
end)