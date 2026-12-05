function darLicenciaVuelo ( thePlayer, commandName, otherPlayer, tipoLicencia, cost )
    if not exports.factions:isPlayerInFaction(thePlayer, 20) then 
        outputChatBox("No perteneces al Departamento de Aviación Civil.", thePlayer, 255, 0, 0) 
        return 
    end
    
    local result = exports.sql:query_assoc_single("SELECT factionRank FROM character_to_factions WHERE factionID = 20 AND characterID = " .. exports.players:getCharacterID(thePlayer))
    local rango = result and result.factionRank or 0
    
    if rango < 1 then 
        outputChatBox("No tienes permiso para usar este comando.", thePlayer, 255, 0, 0) 
        return 
    end
    
    if not otherPlayer or not tipoLicencia or not tonumber(cost) or tonumber(cost) < 0 then
        outputChatBox("Sintaxis: /"..commandName.." [jugador] [tipo_licencia] [costo]", thePlayer, 255, 255, 255)
        outputChatBox("Tipos de licencia: 1=Helicóptero, 2=Avioneta, 3=Avion", thePlayer, 255, 255, 255)
        return 
    end
    
    local other, name = exports.players:getFromName(thePlayer, otherPlayer)
    if not other then 
        outputChatBox("Jugador no encontrado.", thePlayer, 255, 0, 0)
        return 
    end
    
    local x1, y1, z1 = getElementPosition(other)
    local x2, y2, z2 = getElementPosition(thePlayer)
    if getDistanceBetweenPoints3D(x1, y1, z1, x2, y2, z2) > 5 then 
        outputChatBox("Estás demasiado lejos del jugador.", thePlayer, 255, 0, 0) 
        return 
    end
    
    local tiposLicencia = {
        [1] = {nombre = "Helicóptero", itemID = 30},
        [2] = {nombre = "Avioneta", itemID = 31},
        [3] = {nombre = "Avión", itemID = 32}
    }
    
    local tipo = tonumber(tipoLicencia)
    if not tiposLicencia[tipo] then
        outputChatBox("Tipo de licencia inválido. Usa: 1=Helicóptero, 2=Avioneta, 3=Avión", thePlayer, 255, 0, 0)
        return
    end
    
    if not exports.players:takeMoney(other, tonumber(cost)) then
        outputChatBox("El solicitante no tiene los $"..tostring(cost).." necesarios para la licencia.", thePlayer, 255, 0, 0)
        outputChatBox("No tienes los $"..tostring(cost).." necesarios para la licencia de vuelo.", other, 255, 0, 0)
        return
    end
    
    -- Insertar la licencia en la base de datos
    local licenciaID = exports.sql:query_insertid(
        "INSERT INTO licencias_vuelo (characterID, tipo_licencia, costo, fecha_emision, emisor_id) "..
        "VALUES ("..exports.players:getCharacterID(other)..", "..tipo..", "..cost..", NOW(), "..exports.players:getCharacterID(thePlayer)..")"
    )
    
    if licenciaID then
        -- Actualizar la licencia en la tabla de personajes
        local success = exports.sql:query_free(
            "UPDATE characters SET airplane_license = "..tipo.." WHERE characterID = "..exports.players:getCharacterID(other)
        )
        
        if success then
            setElementData(other, "license.airplane", tipo)
            
            -- Notificaciones
            outputChatBox("Has otorgado la licencia de vuelo de "..tiposLicencia[tipo].nombre.." a "..getPlayerName(other):gsub("_", " ").." por $"..cost..".", thePlayer, 0, 255, 0, true)
            outputChatBox("Has recibido la licencia de vuelo de "..tiposLicencia[tipo].nombre.." por $"..cost..".", other, 0, 255, 0, true)
            
            -- Registrar en logs
            exports.GMCore:addLogMessage("licencias_vuelo", 
                getPlayerName(thePlayer).." ha otorgado licencia de "..tiposLicencia[tipo].nombre.." a "..getPlayerName(other)..". "..
                "Costo: $"..cost..", ID: "..licenciaID
            )
            
            -- Dar el dinero a la facción
            exports.factions:giveFactionPresupuesto(20, tonumber(cost))
        else
            -- Revertir la inserción si no se puede actualizar la tabla de personajes
            exports.sql:query_free("DELETE FROM licencias_vuelo WHERE id = "..licenciaID)
            outputChatBox("Error al actualizar la licencia del jugador.", thePlayer, 255, 0, 0)
            return
        end
    else
        outputChatBox("Error al procesar la licencia. Por favor, inténtalo de nuevo.", thePlayer, 255, 0, 0)
        outputChatBox("Error al procesar tu licencia. Por favor, contacta con un administrador.", other, 255, 0, 0)
    end
end
addCommandHandler("darlicenciavuelo", darLicenciaVuelo)

function quitarLicenciaVuelo(thePlayer, commandName, targetPlayer, motivo)
    if not exports.factions:isPlayerInFaction(thePlayer, 20) then 
        outputChatBox("No perteneces al Departamento de Aviación Civil.", thePlayer, 255, 0, 0)
        return 
    end
    
    if not targetPlayer or not motivo then
        outputChatBox("Sintaxis: /"..commandName.." [jugador] [motivo]", thePlayer, 255, 255, 255)
        return
    end
    
    local other, name = exports.players:getFromName(thePlayer, targetPlayer)
    if not other then 
        outputChatBox("Jugador no encontrado.", thePlayer, 255, 0, 0)
        return 
    end
    
    -- Verificar si el jugador tiene licencias activas
    local licencias = exports.sql:query_assoc("SELECT * FROM licencias_vuelo WHERE characterID = "..exports.players:getCharacterID(other).." AND revocada = 0")
    
    if not licencias or #licencias == 0 then
        outputChatBox("El jugador no tiene licencias de vuelo activas.", thePlayer, 255, 0, 0)
        return
    end
    
    -- Revocar todas las licencias activas
    local revocadas = 0
    for _, licencia in ipairs(licencias) do
        local success = exports.sql:query_free(
            "UPDATE licencias_vuelo SET revocada = 1, motivo_revocacion = %s, revocada_por = %d, fecha_revocacion = NOW() "..
            "WHERE id = %d",
            tostring(motivo),
            exports.players:getCharacterID(thePlayer),
            licencia.id
        )
        
        if success then
            revocadas = revocadas + 1
            
-- Actualizar el estado de la licencia en la tabla de personajes
            local success = exports.sql:query_free(
                "UPDATE characters SET airplane_license = 0 WHERE characterID = "..exports.players:getCharacterID(other)
            )
            
            if success then
                setElementData(other, "license.airplane", 0)
            end
        end
    end
    
    if revocadas > 0 then
        outputChatBox("Has revocado "..revocadas.." licencia(s) de vuelo a "..getPlayerName(other):gsub("_", " ")..". Motivo: "..motivo, thePlayer, 0, 255, 0, true)
        outputChatBox("Tus licencias de vuelo han sido revocadas por "..getPlayerName(thePlayer):gsub("_", " ")..". Motivo: "..motivo, other, 255, 0, 0, true)
        
        -- Registrar en logs
        exports.GMCore:addLogMessage("licencias_vuelo",
            getPlayerName(thePlayer).." ha revocado "..revocadas.." licencia(s) de vuelo a "..getPlayerName(other)..". "..
            "Motivo: "..motivo
        )
    else
        outputChatBox("No se pudo revocar ninguna licencia. Por favor, inténtalo de nuevo.", thePlayer, 255, 0, 0)
    end
end
addCommandHandler("quitarlicenciavuelo", quitarLicenciaVuelo)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

function darlicenciaArmas ( thePlayer, commandName, otherPlayer, weaponID, cost )
if not exports.factions:isPlayerInFaction(thePlayer, 55 ) then outputChatBox("No perteneces a la facción de la INLA.", thePlayer, 255, 0, 0) return end
		local result = exports.sql:query_assoc_single( "SELECT factionRank FROM character_to_factions WHERE factionID = 55 AND characterID = " .. exports.players:getCharacterID(thePlayer))
		local rango = result.factionRank
		if not rango or not result or rango < 2 then outputChatBox("No tienes suficiente rango como para acceder a este comando.", thePlayer, 255, 0, 0) return end
		if weaponID and tonumber(weaponID) and cost and tonumber(cost) and tonumber(cost) >= 0 and tonumber(weaponID) <= 46 and tonumber(weaponID) >= 0 then
		if not otherPlayer then outputChatBox("Sintaxis: /"..commandName.." [jugador] [ID arma] [coste]", thePlayer, 255, 255, 255) return end
		local other, name = exports.players:getFromName( thePlayer, otherPlayer )
		local x1, y1, z1 = getElementPosition ( other )
		local x2, y2, z2 = getElementPosition ( thePlayer )
		if ( getDistanceBetweenPoints3D ( x1, y1, z1, x2, y2, z2 ) > 5) then outputChatBox("Estás demasiado lejos.", thePlayer, 255, 0, 0) return end
		if exports.players:takeMoney(other, tonumber(cost) ) then
			local licenciaID, error = exports.sql:query_insertid("INSERT INTO `licencias_armas` (`licenciaID`, `cID`, `cIDJusticia`, `cost`, `weapon`, `status`, `time`) VALUES (NULL, '"..tostring(exports.players:getCharacterID(other)).."', '"..tostring(exports.players:getCharacterID(thePlayer)).."', '"..tostring(cost).."', '"..tostring(weaponID).."', '0', CURRENT_TIMESTAMP);")
			if licenciaID then
				outputChatBox("Has autorizado portar el arma tipo "..tostring(getWeaponNameFromID(tonumber(weaponID)).." - "..tostring(weaponID)).." a #FF0000"..getPlayerName(other):gsub("_", " ").."", thePlayer, 0, 255, 0,true)
				outputChatBox("El departamento de la INLA (#FF0000"..getPlayerName(thePlayer):gsub("_", " ").."#00FF00) te ha autorizado a llevar armas tipo "..tostring(getWeaponNameFromID(tonumber(weaponID)).." - "..tostring(weaponID)), other, 0, 255, 0,true)
				outputChatBox("Se te ha entregado un arma de la licencia indicada, acude a la Policia Nacional para obtener munición.", other, 0, 255, 0)
				exports.items:give(other, 29, tostring(weaponID), "Arma "..tostring(weaponID), 1)
				exports.GMCore:addLogMessage("licenciaarmas", getPlayerName(thePlayer).." ha autorizado la licencia de armas ("..tostring(getWeaponNameFromID(tonumber(weaponID)).." - "..tostring(weaponID))..") a "..getPlayerName(other)..".")
				exports.factions:giveFactionPresupuesto(55, cost)
			else
				outputChatBox("Se ha producido un error grave, el interesado deberá acudir al CAU.", thePlayer, 255, 0, 0)
				outputChatBox("Se ha producido un error grave, acuda al CAU por favor (c-1-"..tostring(cost)..")", other, 255, 0, 0)
			end
			-- local nivel = exports.GMCore:getNivel(exports.players:getCharacterID(other))
		--if nivel == 19 and not exports.GMCore:isObjetivoCompletado(30, exports.players:getCharacterID(other)) then
			--   exports.GMCore:addObjetivo(30, exports.players:getCharacterID(other), other)
		  --  end
		else
			outputChatBox("El interesado no tiene los "..tostring(cost).." pesos necesarios.", thePlayer, 255, 0, 0)
			outputChatBox("No tienes los "..tostring(cost).." pesos necesarios.", other, 255, 0, 0)
		end
	else
		outputChatBox("Sintaxis: /"..commandName.." [jugador] [ID arma] [coste]", thePlayer, 255, 255, 255)
	end	
end
addCommandHandler ( "darlicenciaarmas", darlicenciaArmas )

function quitarLicenciaArmas ( thePlayer, commandName, licenseID )
if not exports.factions:isPlayerInFaction(thePlayer, 55) then outputChatBox("No perteneces a la facción de la INLA.", thePlayer, 255, 0, 0) return end
	if licenseID and tonumber(licenseID) then
		local sql = exports.sql:query_assoc_single("SELECT licenciaID FROM licencias_armas WHERE status = 0 AND licenciaID = "..tostring(licenseID))
		if sql then
			exports.sql:query_free("UPDATE licencias_armas SET status = 55 WHERE licenciaID = "..tostring(licenseID))
			exports.sql:query_free("UPDATE licencias_armas SET cIDJusticiaNull = "..tostring(exports.players:getCharacterID(thePlayer)).. " WHERE licenciaID = "..tostring(licenseID))
			outputChatBox("Has anulado la licencia Nº "..tostring(licenseID).." correctamente.", thePlayer, 255, 0, 0)
		else
			outputChatBox("Licencia no encontrada. Usa /panel. Sintaxis: /"..commandName.." [ID licencia]", thePlayer, 255, 255, 255)
		end
	else
		outputChatBox("Sintaxis: /"..commandName.." [ID licencia]", thePlayer, 255, 255, 255)
	end	
end
addCommandHandler ( "quitarlicenciaarmas", quitarLicenciaArmas )

------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

addEvent("acceptLicense", true)
addEventHandler("acceptLicense", getRootElement(), function(license, cost)
    local shouldProcessServerCode = exports["Help"]:processServerEventData(client, source, eventName, {
        checkEventData = {
            {eventData = source, equalTo = client, debugData = "source"},
            {eventData = license, allowedDataTypes = {["number"] = true}, debugData = "license"},
            {eventData = cost, allowedDataTypes = {["number"] = true}, debugData = "cost"}
        }
    })

    if (not shouldProcessServerCode) then
        return false
    end

    if (license == 1) then
        exports.sql:query_free("UPDATE characters SET car_license = '15' WHERE characterID = " .. exports.players:getCharacterID(client))
        outputChatBox("Has aprobado la prueba de conducir, así que ya estás capacitado para conducir.", client, 255, 194, 14)
        setElementData(client, "license.car", 15)
        removeElementData(client, "player.cinturon")
        exports.GMCore:addObjetivo(1, exports.players:getCharacterID(client), client)
    elseif (license == 2) then
        exports.sql:query_free("UPDATE characters SET camion_license = '15' WHERE characterID = " .. exports.players:getCharacterID(client))
        outputChatBox("Has aprobado la prueba de conducir camiones, así que ya estás capacitado para conducirlos.", client, 255, 194, 14)
        setElementData(client, "license.camion", 15)
    end

    local theVehicle = getPedOccupiedVehicle(client)
    removePedFromVehicle(client)
    respawnVehicle(theVehicle)
    setElementFrozen(theVehicle, true)
    exports.players:takeMoney(client, cost)
end)

addEvent("payFee", true)
addEventHandler("payFee", getRootElement(), function(amount)
    local shouldProcessServerCode = exports["Help"]:processServerEventData(client, source, eventName, {
        checkEventData = {
            {eventData = source, equalTo = client, debugData = "source"},
            {eventData = amount, allowedDataTypes = {["number"] = true}, debugData = "amount"}
        }
    })

    if (not shouldProcessServerCode) then
        return false
    end

    exports.players:takeMoney(client, amount)
end)

function passTheory(licencia)
	if getElementData(source, "autoPractica") == true then return end
	if tonumber(licencia) == 1 then
		exports.sql:query_free("UPDATE characters SET car_license = '16' WHERE characterID = " .. exports.players:getCharacterID(source))
		setElementData(source, "license.car", 16 )
		setElementData(source, "autoPractica", true)
	elseif tonumber(licencia) == 2 then
		exports.sql:query_free("UPDATE characters SET car_license = '-1' WHERE characterID = " .. exports.players:getCharacterID(source))
		setElementData(source, "license.camion", -1 )
	end
end
addEvent("theoryComplete", true)
addEventHandler("theoryComplete", getRootElement(), passTheory)


function showLicenses(thePlayer, otherPlayer)
    if not isElement(thePlayer) or getElementType(thePlayer) ~= "player" then return false end
    if not isElement(otherPlayer) or getElementType(otherPlayer) ~= "player" then return false end
    if exports.players:isLoggedIn(thePlayer) ~= true then return false end

    local x, y, z = getElementPosition(thePlayer)
    local tx, ty, tz = getElementPosition(otherPlayer)
    local name = getPlayerName(otherPlayer):gsub("_", " ")

    if getDistanceBetweenPoints3D(x, y, z, tx, ty, tz) >= 6 then
        outputChatBox("Estás demasiado lejos de '" .. name .. "'.", thePlayer, 255, 0, 0)
        return false
    end

    outputChatBox("Has enseñado tus licencias a " .. name .. ".", thePlayer, 255, 194, 14)
    outputChatBox(getPlayerName(thePlayer):gsub("_", " ") .. " te ha enseñado sus licencias", otherPlayer, 255, 194, 14)
    exports.chat:me(thePlayer, "enseña sus licencias a " .. name .. ".")

    local carlicense = tonumber(getElementData(thePlayer, "license.car")) or 0
    local camionlicense = tonumber(getElementData(thePlayer, "license.camion")) or 0

    local cars = "No"
    if carlicense == 16 then
        cars = "Teórico aprobado, pero no práctico"
    elseif carlicense > 1 then
        cars = carlicense .. " puntos."
    elseif carlicense == 1 then
        cars = carlicense .. " punto."
    end

    local camion = "No"
    if camionlicense == -1 then
        camion = "Teórico aprobado, pero no práctico"
    elseif camionlicense > 1 then
        camion = camionlicense .. " puntos."
    elseif camionlicense == 1 then
        camion = camionlicense .. " punto."
    end

    local haveLicenciaArmas = false
    local sql = exports.sql:query_assoc("SELECT * FROM licencias_armas WHERE status = 0 AND cID = " .. exports.players:getCharacterID(thePlayer))
    outputChatBox("---------- Licencias de " .. getPlayerName(thePlayer):gsub("_", " ") .. " ----------", otherPlayer, 69, 255, 204)
    if sql then
        for _, v in ipairs(sql) do
            outputChatBox("        Licencia de armas: Nº " .. tostring(v.licenciaID) .. ", " .. tostring(getWeaponNameFromID(tonumber(v.weapon))) .. " concedida por la INLA.", otherPlayer, 255, 194, 14)
            haveLicenciaArmas = true
        end
    end

    if not haveLicenciaArmas then
        outputChatBox("        Licencia de armas: no tiene ninguna licencia de armas en vigor.", otherPlayer, 255, 194, 14)
    end

    outputChatBox("        Licencia de conducir (coches, camiones y motos): " .. cars, otherPlayer, 255, 194, 14)
    --outputChatBox("        Licencia de conducir (camiones): " .. camion, otherPlayer, 255, 194, 14)
    return true
end

local function showLicensesCommand(thePlayer, commandName, otherPlayerName)
    if exports.players:isLoggedIn(thePlayer) ~= true then return end
    if not otherPlayerName then
        outputChatBox("Sintaxis: /" .. commandName .. " [jugador]", thePlayer, 255, 255, 255)
        return
    end

    local other = exports.players:getFromName(thePlayer, otherPlayerName)
    if not other then return end
    showLicenses(thePlayer, other)
end
addCommandHandler("licencias", showLicensesCommand)

function checkDMVCars(player, seat)
	if exports.vehicles:getOwner( source ) == false and getElementModel(source) == 436 then
		if getElementData(player,"license.car") == 16 and getElementData(player, "tryPractico") == true then
			if getElementData(player, "autoPractica") == true then
				fixVehicle(source)
				setElementHealth(source, 1000)
				removeElementData(player, "autoPractica")
			end
			outputChatBox("Usa la tecla  J para arrancar el motor y N para quitar o poner el freno de mano.", player, 255, 255, 255)
			outputChatBox("¡Recuerda usar /cinturon o tecla C para ponerte el cinturón o suspenderás!", player, 255, 255, 255)
		else
			if not getElementData(player, "account:gmduty") == true then
				outputChatBox("(( Este vehículo es sólo para el examen práctico ))", player, 255, 0, 0)
				if getElementData(player,"license.car") == 16 then
					outputChatBox("Acude dentro de la autoescuela para solicitar un nuevo exámen práctico.", player, 255, 255, 255)
				end
				cancelEvent()
			end
		end
	end
end
addEventHandler( "onVehicleStartEnter", getRootElement(), checkDMVCars)

addEventHandler( "onElementClicked", resourceRoot,
	function( button, state, player )
		if button == "left" and state == "up" then
			local x, y, z = getElementPosition( player )
			local distance = getDistanceBetweenPoints3D( x, y, z, getElementPosition( source ) )
			local minDistance = 5
			if distance < minDistance and not getElementData(player, "vlicencia") == true then
				if getElementData(player, "license.car") and getElementData(player, "license.car") > 2 and getElementData(player, "license.car") ~= 16 then outputChatBox("No hay licencias disponibles para ti.", player, 255, 0, 0) return end
				triggerClientEvent ( player, "onLicense", player )
				setElementData(player, "vlicencia", true)
			end
		end
	end
)


-- El comando de dar licencias de armas a una persona estába obsoleto y no realizaba el guardado , lo he fixeado con nuevas funciones
-- Cobro del dinero , directamente en el cmd y al presupuesto
-- Log registro de quien da las licencias a quien para evitar problemas que ya nos conocemos
-- Fixeado el guardado de la consulta anteriormente no realizaba la consulta.

-- COMANDO PARA LICENCIAR UNA PERSONA CON LICENCIA DE ARMAS


function retirarpuntos ( thePlayer, commandName, otherPlayer, puntos )
	if exports.factions:isPlayerInFaction( thePlayer, 1 ) then
		if not puntos then outputChatBox("Sintaxis: /"..commandName.." [jugador] [puntos]", thePlayer, 255, 255, 255) return end
		local other, name = exports.players:getFromName( thePlayer, otherPlayer )
		if not other then return end
		local puntosActual = tonumber(getElementData(other, "license.car"))
		outputChatBox("El agente "..getPlayerName(thePlayer):gsub("_", " ").." te ha retirado "..tostring(puntos).." puntos de la licencia de conducir.", other, 255, 0, 0)
		outputChatBox("Has retirado "..tostring(puntos).." puntos de la licencia de conducir a "..name..".", thePlayer, 255, 0, 0)
		if (puntosActual-puntos) > 0 then
			exports.sql:query_free("UPDATE characters SET car_license = '" .. tonumber(puntosActual-tonumber(puntos)) .. "' WHERE characterID = " .. exports.players:getCharacterID(other))
			setElementData(other, "license.car", puntosActual-puntos )
		else
			exports.sql:query_free("UPDATE characters SET car_license = 0 WHERE characterID = " .. exports.players:getCharacterID(other))
			setElementData(other, "license.car", 0 )
			outputChatBox("Has perdido la licencia de conducir debido a que te has quedado sin puntos. Sácala de nuevo.", other, 255, 0, 0)
		end
	else
		outputChatBox("¡No perteneces al cuerpo de policía!", thePlayer, 255, 0, 0)
	end
end
addCommandHandler ( "retirarpuntos", retirarpuntos )
addCommandHandler ( "rp", retirarpuntos )