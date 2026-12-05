function multar ( thePlayer, commandName, otherPlayer, precio, ... )
 if exports.factions:isPlayerInFaction( thePlayer, 1 ) or exports.factions:isPlayerInFaction( thePlayer, 21 ) then
     if thePlayer and otherPlayer and precio and ... then
     local razon = table.concat({...}, " ")
     local otro, nombre = exports.players:getFromName(thePlayer, otherPlayer)
	 if not otro then return end
	 local characterID = exports.players:getCharacterID(otro)
	 local precio = tonumber(precio)
	 local agente = tostring(getPlayerName(thePlayer):gsub("_", " "))
	 local x, y, z = getElementPosition(thePlayer)
	 local x2, y2, z2 = getElementPosition(otro)
	 if getDistanceBetweenPoints3D(x, y, z, x2, y2, z2) > 10 then outputChatBox("Estás demasiado lejos para multar a " .. nombre, thePlayer, 255, 0, 0) return end
	 outputChatBox("Has multado a " ..nombre.. " la cantidad de " ..tostring(precio).. "$.", thePlayer, 0, 255, 0)
	 outputChatBox("Razón: "..razon..".", thePlayer, 0, 255, 0)
	 exports.chat:me(thePlayer, "saca su libreta, redacta una multa y se la entrega al sujeto", "(/multar)") 
	 outputChatBox( "#ffffff---#FF9B00Has sido multado por un oficial de policia#ffffff---", otro, 255, 155, 0, true )
	 outputChatBox( "#ffffff- #FF9B00Motivo: #ffffff"..razon, otro, 255, 255, 255, true )
	 outputChatBox( "#ffffff- #FF9B00Cantidad: #ffffff"..precio.."$", otro, 255, 255, 255, true )
	 outputChatBox( "#ffffff- #FF9B00Agente: #ffffff"..agente, otro, 255, 255, 255, true )
	 outputChatBox( "#ffffff- #FF9B00Fecha: #ffffff"..os.date( "%d-%m-%Y | %H:%M", getRealTime().timestamp ), otro, 255, 255, 255, true )
	 
	 local sql, error = exports.sql:query_insertid( "INSERT INTO multas (characterID, cantidad, agente, estado, razon) VALUES (" .. table.concat( { characterID, precio, '"%s"', 1, '"%s"' }, ", " ) .. ")", agente, razon )
	 if error then
	 outputDebugString(error)
	 end
	 else
	 outputChatBox("Síntaxis: /multar [id] [cantidad] [razon]", thePlayer, 255, 255, 255)
	 end
 else
    outputChatBox("No eres policia ni miembro de una gubernamental.", thePlayer, 255, 0, 0)
 end
end

addCommandHandler("multar", multar)


function addMulta (characterID, cantidad, agente, estado, razon)
	if characterID and cantidad and agente and estado and razon then
		local sql, error = exports.sql:query_insertid( "INSERT INTO multas (characterID, cantidad, agente, estado, razon) VALUES (" .. table.concat( { characterID, cantidad, '"%s"', estado, '"%s"' }, ", " ) .. ")", agente, razon )
		if sql and not error then
			return true
		else
			return false
		end	
	end	
end	
	
function multarveh ( thePlayer, commandName, idveh, precio, ... )
	if exports.factions:isPlayerInFaction( thePlayer, 1 ) or getElementData(thePlayer, "enc1") == true then
		if thePlayer and idveh and precio and (...) then
			local razon = table.concat({...}, " ")
			local vehicle = exports.vehicles:getVehicle(tonumber(idveh))
			local characterID = exports.vehicles:getOwner(vehicle)
			local precio = tonumber(precio)
			local agente = tostring(getPlayerName(thePlayer):gsub("_", " "))
			if tostring(characterID) == "nil" then outputChatBox("ID del vehículo incorrecto, o el vehículo ha sido desguazado.", thePlayer, 255, 0, 0) return end
			outputChatBox("Has multado al titular del vehículo y se ha subido en la base de datos" ..tostring(idveh).. " la cantidad de " ..precio.. "$.", thePlayer, 0, 255, 0)
			outputChatBox("Razón: "..razon..".", thePlayer, 0, 255, 0)
			exports.sql:query_insertid( "INSERT INTO multas (characterID, cantidad, agente, estado, razon) VALUES (" .. table.concat( { characterID, precio, '"%s"', 1, '"%s"' }, ", " ) .. ")", agente, razon )
		else
			outputChatBox("Síntaxis: /multarveh [idveh] [cantidad] [razon]", thePlayer, 255, 255, 255)
		end
	else
		outputChatBox("¡No eres miembro de una gubernamental!", thePlayer, 255, 0, 0)
	end
end
addCommandHandler("multarveh", multarveh)


local multas = createPed( 194, 246.5166015625, 120.3876953125, 1003.2645874023)
setElementRotation( multas, 0, 0, 180 ) 
setElementFrozen( multas, true )
setElementInterior( multas, 10 )
setElementDimension( multas, 1 )

function multasPed()
cancelEvent()
setElementHealth( multas, 100 )
end
addEventHandler("onPedWasted", multas, multasPed)
 
 
addEventHandler("onElementClicked", multas,
function(button, state, thePlayer)
	if button == "left" and state == "down" then
		exports["crp_notify"]:AddDefault(thePlayer, "info", "Información", "Ingresando a la base de datos...")
		setTimer(function()
			outputChatBox(" ----------- TUS MULTAS ----------- ", thePlayer, 255, 155, 0)
			local charID = exports.players:getCharacterID(thePlayer)
			local multas = exports.sql:query_assoc( "SELECT * FROM multas WHERE characterID = " .. charID .." ORDER BY ind DESC LIMIT 3" )
			if not next(multas) then outputChatBox("No tienes multas.", thePlayer, 255, 0, 0) return end
			for key, value in ipairs (multas) do
				if value.estado == 1 then
					estado2 = "Impagada. Faltan "..value.cantidad-value.pagado.."$"
				elseif value.estado == 0 then
					estado2 = "Pagada" 
				end
				outputChatBox( "#ffffff- #FF9B00Multa: #ffffff"..tonumber(value.ind), thePlayer, 255, 155, 0, true )
				outputChatBox( "#ffffff- #FF9B00Motivo: #ffffff"..tostring(value.razon), thePlayer, 255, 155, 0, true )
				outputChatBox( "#ffffff- #FF9B00Cantidad: #ffffff"..tonumber(value.cantidad).."$", thePlayer, 255, 155, 0, true )
				outputChatBox( "#ffffff- #FF9B00Agente: #ffffff"..tostring(value.agente), thePlayer, 255, 155, 0, true )
				outputChatBox( "#ffffff- #FF9B00Estado: #ffffff"..tostring(estado2), thePlayer, 255, 155, 0, true )
				outputChatBox( "#ffffff- #FF9B00Fecha: #ffffff"..value.fecha, thePlayer, 255, 155, 0, true )
				outputChatBox("--------------------------------------------------------------------------------------", thePlayer, 255, 255, 255)
			end
		end, 1000, 1)
	end
end)