-- 
local _getPlayerName = getPlayerName
local getPlayerName = function( x ) return _getPlayerName( x ):gsub( "_", " " ) end
local arrestado = { }

-- /duty
addCommandHandler("duty", function(thePlayer, commandName)
    if exports.players:isLoggedIn(thePlayer) then
        local characterID = exports.players:getCharacterID(thePlayer)
        -- Policía
        if exports.factions:isPlayerInFaction(thePlayer, 1) and getElementDimension(thePlayer) == 0 then
            if getElementData(thePlayer, "duty") == true then
                outputChatBox("Estás fuera de servicio agente.", thePlayer, 211, 211, 211)
                setPedArmor(thePlayer, 0)
                removeElementData(thePlayer, "duty")
                removeElementData(thePlayer, "wid")
            else
                outputChatBox("Estás de servicio agente.", thePlayer, 211, 211, 211)
                setElementData(thePlayer, "duty", true)
                setPedArmor(thePlayer, 100)
                if not exports.items:has(thePlayer, 29, 3) then
                    exports.items:give(thePlayer, 29, "3", "Arma 3", 1)
                end
            end
        -- Ejército
        elseif exports.factions:isPlayerInFaction(thePlayer, 13) then
            if getElementData(thePlayer, "duty") == true then
                outputChatBox("Estás fuera de servicio agente.", thePlayer, 211, 211, 211)
                setPedArmor(thePlayer, 0)
                removeElementData(thePlayer, "duty")
                removeElementData(thePlayer, "wid")
            else
                outputChatBox("Estás de servicio agente.", thePlayer, 211, 211, 211)
                setElementData(thePlayer, "duty", true)
                setPedArmor(thePlayer, 100)
                if not exports.items:has(thePlayer, 29, 3) then
                    exports.items:give(thePlayer, 29, "3", "Arma 3", 1)
                end
            end
        -- Tránsito
        elseif exports.factions:isPlayerInFaction(thePlayer, 21) and getElementDimension(thePlayer) == 62 then
            if getElementData(thePlayer, "dutyTr") == true then
                outputChatBox("Estás fuera de servicio agente.", thePlayer, 211, 211, 211)
                setPedArmor(thePlayer, 0)
                removeElementData(thePlayer, "dutyTr")
                removeElementData(thePlayer, "wid")
            else
                outputChatBox("Estás de servicio agente.", thePlayer, 211, 211, 211)
                setElementData(thePlayer, "dutyTr", true)
                setPedArmor(thePlayer, 100)
                if not exports.items:has(thePlayer, 29, 3) then
                    exports.items:give(thePlayer, 29, "3", "Arma 3", 1)
                end
            end
        -- Presidencia
        elseif exports.factions:isPlayerInFaction(thePlayer, 5) and getElementDimension(thePlayer) == 577 then
            if getElementData(thePlayer, "duty") == true then
                outputChatBox("Estás fuera de servicio agente.", thePlayer, 211, 211, 211)
                setPedArmor(thePlayer, 0)
                removeElementData(thePlayer, "duty")
                removeElementData(thePlayer, "wid")
            else
                outputChatBox("Estás de servicio agente.", thePlayer, 211, 211, 211)
                setElementData(thePlayer, "duty", true)
                setPedArmor(thePlayer, 100)
                if not exports.items:has(thePlayer, 29, 3) then
                    exports.items:give(thePlayer, 29, "3", "Arma 3", 1)
                end
            end
        -- Mecánico
        elseif exports.factions:isPlayerInFaction(thePlayer, 3) and getElementDimension(thePlayer) == 797 then
			-- Lógica de duty de mecánicos eliminada; debe estar solo en el sistema de mecánicos
        end
    end
end
)

--DUTY THE CRIPS
addCommandHandler( "thc",
	function( thePlayer, commandName )
		if exports.players:isLoggedIn( thePlayer ) then
            local characterID = exports.players:getCharacterID( thePlayer )
			if exports.factions:isPlayerInFaction( thePlayer, 62 ) then

			if getElementDimension(thePlayer) == 1878 then
				if getElementData( thePlayer, "dutySm" ) == true then
					outputChatBox ("Estás fuera de servicio.", thePlayer, 211, 211, 211)
					setPedArmor (thePlayer, 0)
					removeElementData(thePlayer, "dutySm")
					removeElementData(thePlayer, "wid")
				else
					outputChatBox ( "Estás de servicio.", thePlayer, 211, 211, 211 )
					setElementData( thePlayer, "dutySm", true)
					setPedArmor ( thePlayer, 100 )
					if not exports.items:has(thePlayer, 29, 3) then
						exports.items:give(thePlayer, 29, "3", "Arma 3", 1)
					end
				end
			end
		end
	end
end
)

---DUTY PRESIDENCIA---
addCommandHandler( "duty",
	function( thePlayer, commandName )
		if exports.players:isLoggedIn( thePlayer ) then
            local characterID = exports.players:getCharacterID( thePlayer )
			if exports.factions:isPlayerInFaction( thePlayer, 5 ) then

			if getElementDimension(thePlayer) == 577 then
				if getElementData( thePlayer, "duty" ) == true then
					outputChatBox ("Estás fuera de servicio agente.", thePlayer, 211, 211, 211)
					setPedArmor (thePlayer, 0)
					removeElementData(thePlayer, "duty")
					removeElementData(thePlayer, "wid")
				else
					outputChatBox ( "Estás de servicio agente.", thePlayer, 211, 211, 211 )
					setElementData( thePlayer, "duty", true)
					setPedArmor ( thePlayer, 100 )
					if not exports.items:has(thePlayer, 29, 3) then
						exports.items:give(thePlayer, 29, "3", "Arma 3", 1)
					end
				end
			end
		end
	end
end
)

addCommandHandler( "duty",
	function( thePlayer, commandName )
		if exports.players:isLoggedIn( thePlayer ) then
            local characterID = exports.players:getCharacterID( thePlayer )
			if exports.factions:isPlayerInFaction( thePlayer, 3 ) then

			if getElementDimension(thePlayer) == 797 then
				if getElementData( thePlayer, "dutym" ) == true then
					outputChatBox ("Estás fuera de servicio agente.", thePlayer, 211, 211, 211)

					removeElementData(thePlayer, "dutym")
					removeElementData(thePlayer, "meca:dutyStart")
					removeElementData(thePlayer, "wid")
				else
					outputChatBox ( "Estás de servicio agente.", thePlayer, 211, 211, 211 )
					setElementData( thePlayer, "dutym", true)
					setElementData( thePlayer, "meca:dutyStart", getRealTime().timestamp)

					if not exports.items:has(thePlayer, 29, 3) then

					end
				end
			end
		end
	end
end
)




addEvent("arrestarJugador", true)
addEventHandler("arrestarJugador", resourceRoot, function(targetPlayer, tiempo, razon)

	--outputChatBox('llagea?')
    -- Asegurarse de que el jugador que envió el evento sea un policía
    if not exports.factions:isPlayerInFaction(client, 1) then
        outputChatBox("¡No eres policía!", client, 255, 0, 0)
        return
    end

    -- Convertir el tiempo a un número
    tiempo = tonumber(tiempo)

    -- Verificar que el tiempo sea un número válido
    if not tiempo or tiempo <= 0 then
        outputChatBox("¡El tiempo de arresto es inválido!", client, 255, 0, 0)
        return
    end

    -- Verificar que la razón no esté vacía
    if not razon or razon == "" then
        outputChatBox("¡Debes proporcionar una razón para el arresto!", client, 255, 0, 0)
        return
    end

    -- Obtener el elemento del jugador objetivo
    local targetPlayerElement, targetPlayerName = exports.players:getFromName(client, targetPlayer)

    -- Verificar si el jugador objetivo está en línea
    if targetPlayerElement then
        -- Verificar si ambos el jugador que arresta y el objetivo están en la misma dimensión
        if getElementDimension(client) ~= getElementDimension(targetPlayerElement) then
            outputChatBox("¡El jugador objetivo no está en la misma dimensión!", client, 255, 0, 0)
            return
        end

        -- Lógica para arrestar al jugador
        setElementPosition(targetPlayerElement, 227.7353515625, 110.5576171875, 999.015625)
        setElementInterior(targetPlayerElement, 10)
        setElementDimension(targetPlayerElement, 6)

        -- Envía un mensaje a todos los policías informando sobre el arresto
        local agente = getPlayerName(client):gsub("_", " ")
        local mensaje = targetPlayerName .. " ha sido arrestado por " .. tostring(tiempo) .. " minutos. Razón: " .. razon
        for _, player in ipairs(getElementsByType("player")) do
            if exports.factions:isPlayerInFaction(player, 1) then
                outputChatBox(mensaje, player, 255, 0, 0)
            end
        end

        -- Informar al jugador arrestado
        outputChatBox("Has sido arrestado por " .. tostring(tiempo) .. " minutos. Razón: " .. razon, targetPlayerElement, 255, 0, 0)

        -- Guardar el tiempo de arresto en los datos del jugador
        setElementData(targetPlayerElement, "ajail", tiempo)

        -- Registrar el arresto en la base de datos
        local characterID = exports.players:getCharacterID(targetPlayerElement)
        local sql, error = exports.sql:query_insertid(
    "INSERT INTO `historiales` (`historialID`, `nombre`, `dni`, `residencia`, `profesion`, `delitos`, `agente`, `fecha`) " ..
    "VALUES (NULL, '%s', '%s', '%s', '%s', '%s', '%s', CURRENT_TIMESTAMP);",
    targetPlayerName:gsub("_", " "),
    tostring(characterID),  -- Aquí se utiliza directamente el characterID en lugar de sumarle 20000000
    "No Procede",
    "No Procede",
    razon .. " (( " .. tostring(tiempo) .. " minutos.))",
    agente
    )

        exports.sql:query_free("UPDATE characters SET ajail = " .. tiempo .. " WHERE characterID = " .. characterID)
    else
        -- El jugador objetivo no está en línea
        outputChatBox("¡El jugador objetivo no está en línea!", client, 255, 0, 0)
    end
end)


function mostrarPlaca ( player, commandName, otherPlayer )
	if exports.factions:isPlayerInFaction(player, 1) then
		if exports.items:has(player, 35,3) then
			if otherPlayer then
				target, targetName = exports.players:getFromName( player, otherPlayer )
			else
				target = player
				targetName = getPlayerName( player ):gsub( "_", " " )
			end
			if player then
				x1, y1, z1 = getElementPosition ( player )
				x2, y2, z2 = getElementPosition ( target )
				if exports.factions:isPlayerInFaction ( player, 1 ) then
					distance = getDistanceBetweenPoints3D ( x1, y1, z1, x2, y2, z2 )
					if ( distance < 5) then
						exports.chat:me( player, "le enseña su placa a " .. targetName .. "." )
						outputChatBox( " -------- PLACA POLICIAL ---------- ", target, 255, 150, 0 )
						outputChatBox( "Placa a nombre de: " .. getPlayerName( player ):gsub( "_", " " ) .. ".", target, 255, 150, 0 )
						if getElementData(player, "enc1") then
							outputChatBox( "AGENTE POLICIAL", target, 255, 150, 0 )
						else
							outputChatBox( "Policía Nacional de Antioquia", target, 255, 150, 0 )
						end
						outputChatBox( "El agente puede intervenir en cualquier acto policial.", target, 255, 150, 0 )
						outputChatBox( " ------------------------- ", target, 255, 150, 0 )
					else
					outputChatBox( "Estas muy lejos para enseñarle tu placa. ", player, 255, 50, 0 )
					end
				end
			end
		else
		outputChatBox("(( No tienes tu placa en el bolsillo ))", player, 255, 0, 0)
		end
    end
end	
addCommandHandler( "placa", mostrarPlaca ) 

function avisarPolicia(player) 
	if getElementDimension(player) == 0 then
		local x, y, z = getElementPosition(player)
		exports.factions:createFactionBlip2(x, y, z, 1)
	else
		local x, y, z = exports.interiors:getPos(getElementDimension(player))
		exports.factions:createFactionBlip2(x, y, z, 1)
	end
	for k, v in ipairs(getElementsByType("player")) do
		if exports.factions:isPlayerInFaction(v, 1) then
		outputChatBox( "((/entorno "..getPlayerName(player)..")) Emergencia - Situacion: ¡Se requiere urgentemente a la policía en el lugar!", v, 130, 255, 130 )
		triggerClientEvent( v, "gui:hint", v, "Policía: Emergencia", "Situacion: ¡Se requiere urgentemente a la policía en el lugar!" )
		end
	end
	outputChatBox("Se ha dado el aviso por entorno correctamente a la policía.", player, 255, 0, 0)
end
addCommandHandler("avisarpd", avisarPolicia)

--[[
	Aviso por cámaras (laboratorio meta): blip en el punto del laboratorio + mensaje a facción 1.
	x,y,z = coordenadas del laboratorio (o punto de interés).
]]
function alertaFabricacionMetanfetaminaLab(player, x, y, z)
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end
	x, y, z = tonumber(x), tonumber(y), tonumber(z)
	if not x or not y then
		return
	end
	z = z or 0
	exports.factions:createFactionBlip2(x, y, z, 1)
	exports.factions:createFactionBlip2(x, y, z, 13)
	local nombre = (getPlayerName(player) or "?"):gsub("_", " ")
	local coordsTxt = string.format("%.0f, %.0f, %.0f", x, y, z)
	local msg = "((VIEJA CHISMOSA DE COMUNA)) Actividad sospechosa: posible fabricación de metanfetamina en comu."
	for _, v in ipairs(getElementsByType("player")) do
		if exports.factions:isPlayerInFaction(v, 1) or exports.factions:isPlayerInFaction(v, 13) then
			exports["crp_notify"]:AddWarning(v, "Alerta cámaras — laboratorio", msg)
		end
	end
end

function entornoPolicia(player, commandName, ...)
    if getElementDimension(player) == 0 then
        local x, y, z = getElementPosition(player)
        exports.factions:createFactionBlip2(x, y, z, 1)
        exports.factions:createFactionBlip2(x, y, z, 27)
    else
        local x, y, z = exports.interiors:getPos(getElementDimension(player))
        exports.factions:createFactionBlip2(x, y, z, 1)
        exports.factions:createFactionBlip2(x, y, z, 27)
    end

    local message = table.concat({...}, " ")
    if #message > 0 then
        for _, v in ipairs(getElementsByType("player")) do
            local pletra = string.upper(string.sub(message, 1, 1))
            local resto = string.sub(message, 2)
            local mensaje = pletra .. resto

            if exports.factions:isPlayerInFaction(v, 1) then
                outputChatBox("((/entorno " .. getPlayerName(player) .. ")) Emergencia - Situacion: " .. mensaje, v, 130, 255, 130)
                triggerClientEvent(v, "gui:hint", v, "Policía: Emergencia", "Situacion: " .. mensaje)
            end

            if exports.factions:isPlayerInFaction(v, 13) then
                outputChatBox("((/entorno " .. getPlayerName(player) .. ")) Emergencia - Situacion: " .. mensaje, v, 255, 200, 0)
                triggerClientEvent(v, "gui:hint", v, "Ejército: Emergencia", "Situacion: " .. mensaje)
            end
        end

        outputChatBox("Se ha dado el aviso por entorno correctamente a la policía y ejército.", player, 255, 0, 0)
        exports.chat:sendLocalOOC(player, "((/entorno)) Una persona ha hecho un llamado de entorno en tu zona\n((" .. getPlayerName(player) .. "))", 255, 255, 255, false, 255, 255, 255)
    else
        outputChatBox("Sintaxis: /" .. commandName .. " [Situación]", player, 255, 255, 255)
    end
end
addCommandHandler("entorno", entornoPolicia)


function nivelDeAlcohol ( thePlayer, commandName, otherPlayer )
	if exports.factions:isPlayerInFaction( thePlayer, 1 ) then	        
		if exports.players:isLoggedIn( thePlayer ) then
			if otherPlayer then
				local other, name = exports.players:getFromName( player, otherPlayer )
				if other then
					local x, y, z = getElementPosition( thePlayer )
					if getDistanceBetweenPoints3D( x, y, z, getElementPosition( other ) ) < 5 then
						local alcohol = getElementData (other, "alcohol")
						if alcohol and tonumber(alcohol) > 0 then
							exports.chat:me( thePlayer, " comprueba el nivel de alcohol de " .. name .."." )            
							outputChatBox( name .. " tiene un " .. tostring(alcohol) .. "% de alcohol.", thePlayer, 255, 0, 0 )
						else
							exports.chat:me( thePlayer, " comprueba el nivel de alcohol de " .. name .."." )
							outputChatBox( name .. " no ha bebido alcohol.", thePlayer, 0, 255, 0 )
						end
					else 
						outputChatBox( "Estás demasiado lejos de " .. name .. ".", thePlayer, 255, 0, 0 )
					end
				end
			else
				outputChatBox("Sintaxis: /"..tostring(commandName).." [jugador]", thePlayer, 255, 255, 255)
			end
		end
	else
		outputChatBox("No eres policía.", thePlayer, 255, 0, 0)
	end
end
addCommandHandler("alc", nivelDeAlcohol)
addCommandHandler("alcoholimetro", nivelDeAlcohol)
addCommandHandler("alcohol", nivelDeAlcohol)

function refPolicia( player, cmd, aviso )
	if player then
		if getElementData(player, "comms:cut") then
			outputChatBox("No puedes pedir refuerzos, tus comunicaciones están cortadas.", player, 255, 0, 0)
			return
		end
		if isPedDead(player) or getElementData(player, "muerto") == true then outputChatBox("No puedes activar el botón de refuerzos una vez muerto.", player, 255, 0, 0) return end
		if exports.factions:isPlayerInFaction(player, 1 ) then
			if getElementDimension(player) == 0 then
				x, y, z = getElementPosition(player)					
			else
				x, y, z = exports.interiors:getPos(getElementDimension(player))
			end
			if x and y and z then
				if not getElementData(player, "ref") then
					if not aviso then
						exports.factions:sendMessageToFaction(1, "#BCBCBC(( #BAFDFFPD#BCBCBC )) #FFFFFFEl agente #00FFFF"..getPlayerName( player ):gsub( "_", " " ).." #FFFFFFpide refuerzos, acuda a sus QTH.", 127, 127, 255, true )
					end
					for key, value in ipairs( getElementsByType("player") ) do
						if exports.factions:isPlayerInFaction(value, 1) then
							b = createBlip (  x, y, z, 50, 2, 255, 0, 0, 255, 0, 99999.0, value )
							attachElements( b, player )
							setElementData(b, "police", tostring(getPlayerName(player)))
							triggerClientEvent(value, "policia:setRefBlip", value, player, true, "ref_pd")
						end
					end
					setElementData(player, "ref", true)
					else
					for key, value in ipairs(getElementsByType("blip")) do
						if getElementData(value, "police") == getPlayerName(player) then destroyElement(value) end
					end	
					for _, value in ipairs(getElementsByType("player")) do
						if exports.factions:isPlayerInFaction(value, 1) then
							triggerClientEvent(value, "policia:setRefBlip", value, player, false, "ref_pd")
						end
					end
					if not aviso then
						exports.factions:sendMessageToFaction(1, "#BCBCBC(( #BAFDFFP.F.A#BCBCBC )) #FFFFFFEl agente #00FFFF"..getPlayerName( player ):gsub( "_", " " ).." #FFFFFFya no necesita refuerzos, Codigo 4.", 127, 127, 255, true )
					end
					removeElementData(player, "ref")
				end
			end
		end
	end
end
addCommandHandler( "ref", refPolicia )



function refEje( player, cmd, aviso )
	if player then
		if getElementData(player, "comms:cut") then
			outputChatBox("No puedes pedir refuerzos, tus comunicaciones están cortadas.", player, 255, 0, 0)
			return
		end
		if isPedDead(player) or getElementData(player, "muerto") == true then outputChatBox("No puedes activar el botón de refuerzos una vez muerto.", player, 255, 0, 0) return end
		if exports.factions:isPlayerInFaction(player, 13 ) then
			if getElementDimension(player) == 0 then
				x, y, z = getElementPosition(player)					
			else
				x, y, z = exports.interiors:getPos(getElementDimension(player))
			end
			if x and y and z then
				if not getElementData(player, "ref") then
					if not aviso then
						exports.factions:sendMessageToFaction(13, "#BCBCBC(( #BAFDFFP.F.A#BCBCBC )) #FFFFFFEl agente #00FFFF"..getPlayerName( player ):gsub( "_", " " ).." #FFFFFFpide refuerzos, acuda a sus QTH.", 127, 127, 255, true )
					end
					for key, value in ipairs( getElementsByType("player") ) do
						if exports.factions:isPlayerInFaction(value, 13) then
							b = createBlip (  x, y, z, 50, 2, 255, 0, 0, 255, 0, 99999.0, value )
							attachElements( b, player )
							setElementData(b, "police", tostring(getPlayerName(player)))
							triggerClientEvent(value, "policia:setRefBlip", value, player, true, "ref_ej")
						end
					end
					setElementData(player, "ref", true)
					else
					for key, value in ipairs(getElementsByType("blip")) do
						if getElementData(value, "police") == getPlayerName(player) then destroyElement(value) end
					end	
					for _, value in ipairs(getElementsByType("player")) do
						if exports.factions:isPlayerInFaction(value, 13) then
							triggerClientEvent(value, "policia:setRefBlip", value, player, false, "ref_ej")
						end
					end
					if not aviso then
						exports.factions:sendMessageToFaction(13, "#BCBCBC(( #BAFDFFP.F.A#BCBCBC )) #FFFFFFEl agente #00FFFF"..getPlayerName( player ):gsub( "_", " " ).." #FFFFFFya no necesita refuerzos, Codigo 4.", 127, 127, 255, true )
					end
					removeElementData(player, "ref")
				end
			end
		end
	end
end
addCommandHandler( "ref", refEje )

---LOS YAKUZA---
local commsTimers = {}

function refYakuza(player, cmd, aviso, targetPlayer)
    if player then
        if getElementData(player, "comms:cut") then
            outputChatBox("No puedes pedir refuerzos, tus comunicaciones están cortadas.", player, 255, 0, 0)
            return
        end

        if isPedDead(player) or getElementData(player, "muerto") == true then
            outputChatBox("No puedes activar el botón de refuerzos una vez muerto.", player, 255, 0, 0)
            return
        end
        if exports.factions:isPlayerInFaction(player, 52) then
            local x, y, z
            if getElementDimension(player) == 0 then
                x, y, z = getElementPosition(player)
            else
                x, y, z = exports.interiors:getPos(getElementDimension(player))
            end

            if x and y and z then
                if not getElementData(player, "ref") then
                    if not aviso then
                        exports.factions:sendMessageToFaction(
                            52,
                            "#BCBCBC(( #a58c1c YAKUZA#BCBCBC )) #FFFFFFEl Miembro #750000"
                            .. getPlayerName(player):gsub("_", " ")
                            .. " #FFFFFFpide refuerzos, acudan!.",
                            127, 127, 255, true
                        )
                    end

                    for _, value in ipairs(getElementsByType("player")) do
                        if exports.factions:isPlayerInFaction(value, 52) then
                            local b = createBlip ( x, y, z, 50, 2, 255, 0, 0, 255, 0, 99999.0, value)
                            attachElements(b, player)
                            setElementData(b, "police", tostring(getPlayerName(player)))
                        end
                    end

                    setElementData(player, "ref", true)
                    for _, value in ipairs(getElementsByType("player")) do
                        if exports.factions:isPlayerInFaction(value, 52) then
                            triggerClientEvent(value, "policia:setRefBlip", value, player, true, "ref_ykz")
                        end
                    end
                else
                    for _, value in ipairs(getElementsByType("blip")) do
                        if getElementData(value, "police") == getPlayerName(player) then
                            destroyElement(value)
                        end
                    end
                    for _, value in ipairs(getElementsByType("player")) do
                        if exports.factions:isPlayerInFaction(value, 52) then
                            triggerClientEvent(value, "policia:setRefBlip", value, player, false, "ref_ykz")
                        end
                    end

                    if not aviso then
                        exports.factions:sendMessageToFaction(
                            52,
                            "#BCBCBC(( #a58c1c YAKUZA#BCBCBC )) #FFFFFFEl Miembro #750000"
                            .. getPlayerName(player):gsub("_", " ")
                            .. " #FFFFFFya no necesita refuerzos.",
                            127, 127, 255, true
                        )
                    end

                    removeElementData(player, "ref")
                end
            end
        end
    end
end

addCommandHandler("ref", refYakuza)

----BARRIO ANTIOQUIA-----
local commsTimers = {}

function refYakuza(player, cmd, aviso, targetPlayer)
    if player then
        if getElementData(player, "comms:cut") then
            outputChatBox("No puedes pedir refuerzos, tus comunicaciones están cortadas.", player, 255, 0, 0)
            return
        end

        if isPedDead(player) or getElementData(player, "muerto") == true then
            outputChatBox("No puedes activar el botón de refuerzos una vez muerto.", player, 255, 0, 0)
            return
        end
        if exports.factions:isPlayerInFaction(player, 35) then
            local x, y, z
            if getElementDimension(player) == 0 then
                x, y, z = getElementPosition(player)
            else
                x, y, z = exports.interiors:getPos(getElementDimension(player))
            end

            if x and y and z then
                if not getElementData(player, "ref") then
                    if not aviso then
                        exports.factions:sendMessageToFaction(
                            35,
                            "#BCBCBC(( #0d9b00 BARRIO ANTIOQUIA#BCBCBC )) #FFFFFFEl Miembro #f70000"
                            .. getPlayerName(player):gsub("_", " ")
                            .. " #FFFFFFpide refuerzos, acudan!.",
                            127, 127, 255, true
                        )
                    end

                    for _, value in ipairs(getElementsByType("player")) do
                        if exports.factions:isPlayerInFaction(value, 52) then
                            local b = createBlip ( x, y, z, 50, 2, 255, 0, 0, 255, 0, 99999.0, value)
                            attachElements(b, player)
                            setElementData(b, "police", tostring(getPlayerName(player)))
                        end
                    end

                    setElementData(player, "ref", true)
                    for _, value in ipairs(getElementsByType("player")) do
                        if exports.factions:isPlayerInFaction(value, 35) then
                            triggerClientEvent(value, "policia:setRefBlip", value, player, true, "ref_ykz")
                        end
                    end
                else
                    for _, value in ipairs(getElementsByType("blip")) do
                        if getElementData(value, "police") == getPlayerName(player) then
                            destroyElement(value)
                        end
                    end
                    for _, value in ipairs(getElementsByType("player")) do
                        if exports.factions:isPlayerInFaction(value, 35) then
                            triggerClientEvent(value, "policia:setRefBlip", value, player, false, "ref_ykz")
                        end
                    end

                    if not aviso then
                        exports.factions:sendMessageToFaction(
                            35,
                            "#BCBCBC(( #0d9b00 BARRIO ANTIOQUIA#BCBCBC )) #FFFFFFEl Miembro #f70000"
                            .. getPlayerName(player):gsub("_", " ")
                            .. " #FFFFFFya no necesita refuerzos.",
                            127, 127, 255, true
                        )
                    end

                    removeElementData(player, "ref")
                end
            end
        end
    end
end

addCommandHandler("ref", refYakuza)

----REF THE CRIPS-----

local commsTimers = {}

function refYakuza(player, cmd, aviso, targetPlayer)
    if player then
        if getElementData(player, "comms:cut") then
            outputChatBox("No puedes pedir refuerzos, tus comunicaciones están cortadas.", player, 255, 0, 0)
            return
        end

        if isPedDead(player) or getElementData(player, "muerto") == true then
            outputChatBox("No puedes activar el botón de refuerzos una vez muerto.", player, 255, 0, 0)
            return
        end
        if exports.factions:isPlayerInFaction(player, 62) then
            local x, y, z
            if getElementDimension(player) == 0 then
                x, y, z = getElementPosition(player)
            else
                x, y, z = exports.interiors:getPos(getElementDimension(player))
            end

            if x and y and z then
                if not getElementData(player, "ref") then
                    if not aviso then
                        exports.factions:sendMessageToFaction(
                            62,
                            "#BCBCBC(( #5b00d3 THE CRIPS#BCBCBC )) #FFFFFFEl Miembro #f70000"
                            .. getPlayerName(player):gsub("_", " ")
                            .. " #FFFFFFpide refuerzos, acudan!.",
                            127, 127, 255, true
                        )
                    end

                    for _, value in ipairs(getElementsByType("player")) do
                        if exports.factions:isPlayerInFaction(value, 62) then
                            local b = createBlip ( x, y, z, 50, 2, 255, 0, 0, 255, 0, 99999.0, value)
                            attachElements(b, player)
                            setElementData(b, "police", tostring(getPlayerName(player)))
                        end
                    end

                    setElementData(player, "ref", true)
                    for _, value in ipairs(getElementsByType("player")) do
                        if exports.factions:isPlayerInFaction(value, 62) then
                            triggerClientEvent(value, "policia:setRefBlip", value, player, true, "ref_ykz")
                        end
                    end
                else
                    for _, value in ipairs(getElementsByType("blip")) do
                        if getElementData(value, "police") == getPlayerName(player) then
                            destroyElement(value)
                        end
                    end
                    for _, value in ipairs(getElementsByType("player")) do
                        if exports.factions:isPlayerInFaction(value, 62) then
                            triggerClientEvent(value, "policia:setRefBlip", value, player, false, "ref_ykz")
                        end
                    end

                    if not aviso then
                        exports.factions:sendMessageToFaction(
                            62,
                            "#BCBCBC(( #5b00d3 THE CRIPS#BCBCBC )) #FFFFFFEl Miembro #f70000"
                            .. getPlayerName(player):gsub("_", " ")
                            .. " #FFFFFFya no necesita refuerzos.",
                            127, 127, 255, true
                        )
                    end

                    removeElementData(player, "ref")
                end
            end
        end
    end
end

addCommandHandler("ref", refYakuza)

function cortarComms(player, cmd, id)
    if not hasObjectPermissionTo(player, "command.modchat", false) then
        return outputChatBox("Acceso denegado.", player, 255, 0, 0)
    end

    if not id then
        return outputChatBox("Uso: /cortarc [ID]", player, 255, 255, 0)
    end
    local target
    for _, v in ipairs(getElementsByType("player")) do
        if tonumber(getElementData(v, "playerid")) == tonumber(id) then
            target = v
            break
        end
    end

    if not target then
        return outputChatBox("Jugador no encontrado.", player, 255, 0, 0)
    end

    if getElementData(target, "comms:cut") then
        return outputChatBox("Ese jugador ya tiene las comunicaciones cortadas.", player, 255, 255, 0)
    end

    setElementData(target, "comms:cut", true)

    for _, blip in ipairs(getElementsByType("blip")) do
        if getElementData(blip, "police") == getPlayerName(target) then
            destroyElement(blip)
        end
    end
    removeElementData(target, "ref")

    commsTimers[target] = setTimer(function()
        if isElement(target) then
            removeElementData(target, "comms:cut")
            outputChatBox("Tus comunicaciones han sido restauradas automáticamente.", target, 0, 255, 255)
        end
        commsTimers[target] = nil
    end, 300000, 1)

    outputChatBox("Has cortado las comunicaciones de " .. getPlayerName(target):gsub("_", " ") .. " por 5 minutos.", player, 0, 255, 0)
    outputChatBox("tus comunicaciones han sido cortadas por 5 minutos.", target, 255, 50, 50)
end

addCommandHandler("cortarc", cortarComms)

addEventHandler("onPlayerQuit", root,
    function()
        if commsTimers[source] and isTimer(commsTimers[source]) then
            killTimer(commsTimers[source])
            commsTimers[source] = nil
        end
    end
)

function ref2( player, cmd, aviso)
	if player then
		if getElementData(player, "comms:cut") then
			outputChatBox("No puedes pedir refuerzos, tus comunicaciones están cortadas.", player, 255, 0, 0)
			return
		end
		if exports.items:has(player, 35,2) then
		if isPedDead(player) or getElementData(player, "muerto") == true then outputChatBox("No puedes activar el botón de pánico una vez muerto.", player, 255, 0, 0) return end
		if exports.factions:isPlayerInFaction(player, 1) or getElementData(player, "enc1") or exports.factions:isPlayerInFaction(player, 13) then
			if getElementDimension(player) == 0 then
				x, y, z = getElementPosition(player)					
			else
				x, y, z = exports.interiors:getPos(getElementDimension(player))
			end
			if x and y and z then
				if not getElementData(player, "ref2") then
				for key, value in ipairs( getElementsByType("player") ) do
					if exports.factions:isPlayerInFaction(value, 1) or getElementData(value, "enc1") then
						if not aviso then
							outputChatBox("#BCBCBC(( #BAFDFFP.F.A#BCBCBC )) #FFFFFFEl agente #ff0000ff"..getPlayerName( player ):gsub( "_", " " ).." #FFFFFFha enviado una #FF0000SEÑAL DE SOCORRO#FFFFFF.", value, 255, 0, 0,true)
						end
						b = createBlip ( x, y, z, 49, 2, 0, 0, 255, 255, 0, 99999.0, value )
						attachElements( b, player )
						setElementData(b, "police2", tostring(getPlayerName(player)))
					end
				end
				setElementData(player, "ref2", true)
				else
				for key, value in ipairs(getElementsByType("blip")) do
					if getElementData(value, "police2") == getPlayerName(player) then destroyElement(value) end
				end
					for k2, v2 in ipairs (getElementsByType("player")) do
						if exports.factions:isPlayerInFaction(v2, 13) or hasObjectPermissionTo(v2, "command.encubierto", false) then
							if not aviso then
								outputChatBox("#BCBCBC(( #BAFDFFP.F.A#BCBCBC )) #FFFFFFEl agente #00FFFF"..getPlayerName( player ):gsub( "_", " " ).." #FFFFFFha desactivado su #FF0000SEÑAL DE SOCORRO#FFFFFF.", v2, 255, 255, 0,true)
							end
							removeElementData(v2, "ref2")
						end
					end
					if not aviso then
						outputChatBox("Has apagado tu botón de pánico.", player, 255, 0, 0)
					end
				end
			end
		end
	else
	outputChatBox("(( No tienes tu botón de panico en el bolsillo ))", player, 255, 0, 0)
	end
	end
end
addCommandHandler( "pan", ref2 )
addCommandHandler( "panico", ref2 )


function ref2Ej( player, cmd, aviso)
	if player then
		if getElementData(player, "comms:cut") then
			outputChatBox("No puedes pedir refuerzos, tus comunicaciones están cortadas.", player, 255, 0, 0)
			return
		end
		if exports.items:has(player, 35,2) then
		if isPedDead(player) or getElementData(player, "muerto") == true then outputChatBox("No puedes activar el botón de pánico una vez muerto.", player, 255, 0, 0) return end
		if exports.factions:isPlayerInFaction(player, 13) or getElementData(player, "enc1") then
			if getElementDimension(player) == 0 then
				x, y, z = getElementPosition(player)					
			else
				x, y, z = exports.interiors:getPos(getElementDimension(player))
			end
			if x and y and z then
				if not getElementData(player, "ref2") then
				for key, value in ipairs( getElementsByType("player") ) do
					if exports.factions:isPlayerInFaction(value, 13) or getElementData(value, "enc1") then
						if not aviso then
							outputChatBox("#BCBCBC(( #BAFDFFP.F.A#BCBCBC )) #FFFFFFEl agente #00FFFF"..getPlayerName( player ):gsub( "_", " " ).." #FFFFFFha enviado una #FF0000SEÑAL DE SOCORRO#FFFFFF.", value, 255, 0, 0,true)
						end
						b = createBlip ( x, y, z, 49, 2, 0, 0, 255, 255, 0, 99999.0, value )
						attachElements( b, player )
						setElementData(b, "police2", tostring(getPlayerName(player)))
					end
				end
				setElementData(player, "ref2", true)
				else
				for key, value in ipairs(getElementsByType("blip")) do
					if getElementData(value, "police2") == getPlayerName(player) then destroyElement(value) end
				end
					for k2, v2 in ipairs (getElementsByType("player")) do
						if exports.factions:isPlayerInFaction(v2, 13) or hasObjectPermissionTo(v2, "command.encubierto", false) then
							if not aviso then
								outputChatBox("#BCBCBC(( #BAFDFFP.F.A#BCBCBC )) #FFFFFFEl agente #00FFFF"..getPlayerName( player ):gsub( "_", " " ).." #FFFFFFha desactivado su #FF0000SEÑAL DE SOCORRO#FFFFFF.", v2, 255, 255, 0,true)
							end
							removeElementData(v2, "ref2")
						end
					end
					if not aviso then
						outputChatBox("Has apagado tu botón de pánico.", player, 255, 0, 0)
					end
				end
			end
		end
	else
	outputChatBox("(( No tienes tu botón de panico en el bolsillo ))", player, 255, 0, 0)
	end
	end
end
addCommandHandler( "pan", ref2Ej )



function ref_departamento( player, cmd, aviso)
	if player then
		if isPedDead(player) or getElementData(player, "muerto") == true then outputChatBox("No puedes activar el botón de refuerzos una vez muerto.", player, 255, 0, 0) return end
		if exports.factions:isPlayerInFaction(player, 1) or exports.factions:isPlayerInFaction(player, 2) or exports.factions:isPlayerInFaction(player, 5) or exports.factions:isPlayerInFaction(player, 6) or exports.factions:isPlayerInFaction(player, 13)  or exports.factions:isPlayerInFaction(player, 3) then
			if getElementDimension(player) == 0 then
				x, y, z = getElementPosition(player)					
			else
				x, y, z = exports.interiors:getPos(getElementDimension(player))
			end
			if x and y and z then
				if not getElementData(player, "dref") then
					if not aviso then
						exports.factions:sendMessageToFaction(1, "[DEPARTAMENTO] "..getPlayerName( player ):gsub( "_", " " ).." ha mandado su posición.", 0, 153, 0)
						exports.factions:sendMessageToFaction(2, "[DEPARTAMENTO] "..getPlayerName( player ):gsub( "_", " " ).." ha mandado su posición.", 0, 153, 0)
						exports.factions:sendMessageToFaction(5, "[DEPARTAMENTO] "..getPlayerName( player ):gsub( "_", " " ).." ha mandado su posición.", 0, 153, 0)
						exports.factions:sendMessageToFaction(6, "[DEPARTAMENTO] "..getPlayerName( player ):gsub( "_", " " ).." ha mandado su posición.", 0, 153, 0)
						exports.factions:sendMessageToFaction(13, "[DEPARTAMENTO] "..getPlayerName( player ):gsub( "_", " " ).." ha mandado su posición.", 0, 153, 0)

						exports.factions:sendMessageToFaction(1, "[DEPARTAMENTO] MUÑECO VERDE", 0, 153, 0)
						exports.factions:sendMessageToFaction(2, "[DEPARTAMENTO] MUÑECO VERDE", 0, 153, 0)
						exports.factions:sendMessageToFaction(5, "[DEPARTAMENTO] MUÑECO VERDE", 0, 153, 0)
						exports.factions:sendMessageToFaction(6, "[DEPARTAMENTO] MUÑECO VERDE", 0, 153, 0)
						exports.factions:sendMessageToFaction(13, "[DEPARTAMENTO] MUÑECO VERDE", 0, 153, 0)
					end
					for key, value in ipairs( getElementsByType("player") ) do
						if exports.factions:isPlayerInFaction(value, 1) or exports.factions:isPlayerInFaction(value, 2) or exports.factions:isPlayerInFaction(value, 5) or exports.factions:isPlayerInFaction(value, 6)  or exports.factions:isPlayerInFaction(value, 13)  or exports.factions:isPlayerInFaction(value, 3)then
							b = createBlip ( x, y, z, 62, 2, 255, 0, 0, 255, 0, 99999.0, value )
							attachElements( b, player )
							setElementData(b, "dpolice", tostring(getPlayerName(player)))
							triggerClientEvent(value, "policia:setRefBlip", value, player, true, "dref")
						end
					end
					setElementData(player, "dref", true)
					else
					for key, value in ipairs(getElementsByType("blip")) do
						if getElementData(value, "dpolice") == getPlayerName(player) then destroyElement(value) end
					end	
					for _, value in ipairs(getElementsByType("player")) do
						if exports.factions:isPlayerInFaction(value, 1) or exports.factions:isPlayerInFaction(value, 2) or exports.factions:isPlayerInFaction(value, 5) or exports.factions:isPlayerInFaction(value, 6)  or exports.factions:isPlayerInFaction(value, 13)  or exports.factions:isPlayerInFaction(value, 3)then
							triggerClientEvent(value, "policia:setRefBlip", value, player, false, "dref")
						end
					end
					if not aviso then
						exports.factions:sendMessageToFaction(1, "[DEPARTAMENTO] "..getPlayerName( player ):gsub( "_", " " ).." ha retirado su posición.", 0, 153, 0)
						exports.factions:sendMessageToFaction(2, "[DEPARTAMENTO] "..getPlayerName( player ):gsub( "_", " " ).." ha retirado su posición.", 0, 153, 0)
						exports.factions:sendMessageToFaction(5, "[DEPARTAMENTO] "..getPlayerName( player ):gsub( "_", " " ).." ha retirado su posición.", 0, 153, 0)
						exports.factions:sendMessageToFaction(6, "[DEPARTAMENTO] "..getPlayerName( player ):gsub( "_", " " ).." ha retirado su posición.", 0, 153, 0)
						exports.factions:sendMessageToFaction(13, "[DEPARTAMENTO] "..getPlayerName( player ):gsub( "_", " " ).." ha retirado su posición.", 0, 153, 0)
					end
					removeElementData(player, "dref")
				end
			end
		end
	end
end
addCommandHandler( "refg", ref_departamento )





local cacheRequests = {} -- cacheRequests[target] = { source = player }



function cachearJugador (p, cmd, o)
	if o and p then
		target, targetName = exports.players:getFromName( p, o )
		if not target then return end
		x1, y1, z1 = getElementPosition ( p )
		x2, y2, z2 = getElementPosition ( target )
		distance = getDistanceBetweenPoints3D ( x1, y1, z1, x2, y2, z2 )
		local vehicle = getPedOccupiedVehicle(p)
		local vehicle2 = getPedOccupiedVehicle(target)
		local tieneArmas = false
			if ( distance < 2.5) or (vehicle and vehicle2 and vehicle == vehicle2) then
				exports.chat:me(p, "empieza a cachear a ".. targetName)
				outputChatBox( "Dinero: "..(getPlayerMoney(target)) , p, 255, 150, 0 )
				for slot = 0, 6 do
					local weapon = getPedWeapon( target, slot )
					local balas = getPedTotalAmmo( target, slot )
					if weapon ~= 0 and (balas >= 1 and balas) then
						tieneArmas = true
					end
				end
				if tieneArmas == true then
					outputChatBox( "Armas: Tiene armas sacadas." , p, 255, 150, 0 )
				else
					outputChatBox( "Armas: No tiene armas sacadas." , p, 255, 150, 0 )
				end
				triggerClientEvent(p, "inventory->show_target_items", getResourceRootElement(getResourceFromName("crp_inventory")), target, exports.items:get(target))
			else
				outputChatBox( "Estas demasiado lejos de ".. targetName, p, 255, 255, 255 )
			end
	else
		outputChatBox( "Sintaxis: /" .. cmd .. " [otro jugador]", p, 255, 255, 255 )
	end
end
addCommandHandler( "cachear" , cachearJugador)

-- Evento que la víctima ejecuta al aceptar cacheo
addEvent("onAcceptCacheRequest", true)
addEventHandler("onAcceptCacheRequest", root,
    function()
        local request = cacheRequests[source] -- source es la víctima
        if not request then return end
        local p = request.source -- quien pidió cachear
        local target = source
        -- Enviar inventario al jugador que cachea
        triggerClientEvent(p, "inventory->show_target_items", getResourceRootElement(getResourceFromName("crp_inventory")), target, exports.items:get(target))
        cacheRequests[source] = nil -- Limpiar solicitud
    end
)

-- Evento que la víctima ejecuta al rechazar
addEvent("onRejectCacheRequest", true)
addEventHandler("onRejectCacheRequest", root,
    function()
        local request = cacheRequests[source]
        if not request then return end
        local p = request.source
        outputChatBox(getPlayerName(source).." ha rechazado ser cacheado.", p, 255,0,0)
        cacheRequests[source] = nil
    end
)


function cachearJugador(p, cmd, targetName)
    if not targetName or not p then
        outputChatBox("Sintaxis: /"..cmd.." [otro jugador]", p, 255,255,255)
        return
    end
	if not getElementData(p, "account:gmduty") then
		return
	end
    local target, tName = exports.players:getFromName(p, targetName)
    if not target then return end

    local x1, y1, z1 = getElementPosition(p)
    local x2, y2, z2 = getElementPosition(target)
    local distance = getDistanceBetweenPoints3D(x1, y1, z1, x2, y2, z2)
    local vehicle = getPedOccupiedVehicle(p)
    local vehicle2 = getPedOccupiedVehicle(target)

    if (distance < 2.5) or (vehicle and vehicle2 and vehicle == vehicle2) then
        exports.chat:me(p, "cachea a "..tName)
        outputChatBox("Dinero: "..getPlayerMoney(target), p, 255, 150, 0)

        -- Armas sacadas
        local tieneArmas = false
        for slot = 0, 6 do
            local weapon = getPedWeapon(target, slot)
            local balas = getPedTotalAmmo(target, slot)
            if weapon ~= 0 and (balas >= 1 and balas) then
                tieneArmas = true
            end
        end
        if tieneArmas then
            outputChatBox("Armas: Tiene armas sacadas.", p, 255, 150, 0)
        else
            outputChatBox("Armas: No tiene armas sacadas.", p, 255, 150, 0)
        end

        -- Mostrar inventario directamente
        triggerClientEvent(p, "inventory->show_target_items", getResourceRootElement(getResourceFromName("crp_inventory")), target, exports.items:get(target))
    else
        outputChatBox("Estás demasiado lejos de "..tName, p, 255,255,255)
    end
end
addCommandHandler("cachears", cachearJugador)



function quitFreno (player)
	local oveh = getVehicleTowedByVehicle(getPedOccupiedVehicle(player))
	if oveh then
		setElementFrozen(oveh, false)
		outputChatBox("Has quitado el freno correctamente.", player, 0, 255, 0)
	else
		outputChatBox("¡Debes de estar subido en una grúa y tener el coche enganchado!", player, 255, 0, 0)
	end
end	 
addCommandHandler("quitarfreno", quitFreno)

local function callback() end

-- Tabla para guardar la skin original del jugador
local skinsOriginales = {}
-- Tabla para verificar si el jugador está en prisión
local jugadoresEnPrision = {}

function arrestar (player, commandName, otherPlayer, tiempo, ...)
	local razon = table.concat({...}, " ")
	local other, name = exports.players:getFromName(player, otherPlayer)
	if other and razon and tiempo and tonumber(tiempo) then
		if exports.factions:isPlayerInFaction(player, 1) then
			if (getElementDimension(player) ~= 1) or (getElementDimension(other) ~= 1) then outputChatBox("(( No puedes arrestar a alguien estando fuera de comisaria ))", player, 255, 0, 0) return end
			for k, v in ipairs(getElementsByType("player")) do
				if exports.factions:isPlayerInFaction(v, 1) then
					outputChatBox(name.." ha sido arrestado.", v, 255, 0, 0)
					outputChatBox("Tiempo: (("..tostring(tiempo).." minutos)) Razón:"..razon, v, 255, 0, 0)
				end
			end
			if getElementDimension(other) == 1 then
				setElementPosition(other, 227.34765625, 110.953125, 999.015625)
				setElementInterior(other, 10)
				setElementDimension(other, 1)

                local skinActual = getElementModel(other)
                skinsOriginales[other] = skinActual
                jugadoresEnPrision[other] = true

                --setElementModel(other, 17)
				
				 setTimer(liberar, tonumber(tiempo) * 60000, 1, other)
			else
				outputChatBox("¡Sólo puedes arrestar a alguien en comisaria!.", player, 255, 0, 0)
				return
			end
			local nivel = exports.GMCore:getNivel(exports.players:getCharacterID(other))
			if nivel == 3 and not exports.GMCore:isObjetivoCompletado(32, exports.players:getCharacterID(other)) then
				exports.GMCore:addObjetivo(32, exports.players:getCharacterID(other), other)
			end
			outputChatBox("Has sido arrestado durante "..tostring(tiempo).." minutos.", other, 255, 0, 0)
			outputChatBox("Razón: "..tostring(razon), other, 255, 0, 0)
			setElementData(other, "ajail", tonumber(tiempo))
			takeAllWeapons(other)
			local agente = tostring(getPlayerName(player):gsub("_", " "))
			local sql, error = exports.sql:query_insertid("INSERT INTO `historiales` (`historialID`, `nombre`, `dni`, `residencia`, `profesion`, `delitos`, `agente`, `fecha`) VALUES (NULL, '%s', '%s', '%s', '%s', '%s', '%s', CURRENT_TIMESTAMP);", getPlayerName(other):gsub("_", " "), tostring(20000000+exports.players:getCharacterID(other)), "No Procede", "No Procede", tostring(razon).." (( "..tostring(tiempo).." minutos.))", agente)
			exports.sql:query_free("UPDATE characters SET ajail = "..tiempo.." WHERE characterID = "..exports.players:getCharacterID(other))
			local message = string.format("**Fecha:** %s\n**Agente:** %s\n**Nombre:** %s\n**Razón:** %s\n**Tiempo:** %s mes(es).", os.date("%Y/%m/%d"), agente, getPlayerName(other), razon, tiempo)
            sendDiscordLogMessage(message, player)
        else
            outputChatBox("No eres policia.", player, 255, 0, 0)
        end
    else
        outputChatBox("Syntax: /arrestar [jugador] [tiempo] [razón]", player, 255, 255, 255)
    end
end
addCommandHandler("arrestar", arrestar)

-- Función para liberar al jugador y restaurar su skin original
function liberar(other)
    if skinsOriginales[other] then
        -- Restaurar la skin original
        setElementModel(other, skinsOriginales[other])
        skinsOriginales[other] = nil -- Limpiar el registro de la skin
        jugadoresEnPrision[other] = nil -- Limpiar el estado de prisión
    else
        -- Si no se encuentra la skin original, se asigna la skin 0
        setElementModel(other, 0)
        outputChatBox("Has sido liberado de la prisión, pero se ha asignado la skin por defecto.", other, 0, 255, 0)
    end
end

-- Comando /qpreso para liberar al jugador de la prisión
function qpreso(player)
    if jugadoresEnPrision[player] then
        liberar(player)
        outputChatBox("Has salido de la prisión antes de tiempo.", player, 0, 255, 0)
    else
        outputChatBox("No estás en prisión.", player, 255, 0, 0)
    end
end
addCommandHandler("qpreso", qpreso)


siguimientos = {}
local followTimer = nil
local FOLLOW_INTERVAL = 1000
local lastVehicleWarpTick = {}
-- Al costado derecho, pegado al brazo (como si lo llevara de una mano)
local CUFF_ATTACH_X, CUFF_ATTACH_Y, CUFF_ATTACH_Z = 0.55, 0.10, 0.0

-- lockMove: true = escolta activa (se mueve por animación); false = puede caminar esposado
local function applyCuffedState(target, isCuffed, lockMove)
	if lockMove == nil then
		lockMove = isCuffed
	end

	setElementData(target, "esposado", isCuffed)
	setElementData(target, "player.Cuffed", isCuffed)
	setElementData(target, "cuffCanWalk", isCuffed and not lockMove or false)

	toggleControl(target, "sprint", not isCuffed)
	toggleControl(target, "fire", not isCuffed)
	toggleControl(target, "jump", not isCuffed)
	toggleControl(target, "action", not isCuffed)
	toggleControl(target, "aim_weapon", not isCuffed)
	toggleControl(target, "next_weapon", not isCuffed)
	toggleControl(target, "previous_weapon", not isCuffed)
	toggleControl(target, "accelerate", not isCuffed)
	toggleControl(target, "brake_reverse", not isCuffed)

	local allowWalk = (not isCuffed) or (not lockMove)
	toggleControl(target, "forwards", allowWalk)
	toggleControl(target, "backwards", allowWalk)
	toggleControl(target, "left", allowWalk)
	toggleControl(target, "right", allowWalk)
	toggleControl(target, "walk", allowWalk)

	if isCuffed then
		setPedWeaponSlot(target, 0)
		if allowWalk then
			setElementFrozen(target, false)
		end
	else
		setElementFrozen(target, false)
		removeElementData(target, "cuffCanWalk")
	end
end

-- Teclas 1-9 no se bloquean con next/previous_weapon; forzar puños si está esposado
addEventHandler("onPlayerWeaponSwitch", root, function(_, _)
	if getElementData(source, "esposado") or getElementData(source, "player.Cuffed") then
		setPedWeaponSlot(source, 0)
		toggleControl(source, "fire", false)
		toggleControl(source, "aim_weapon", false)
	end
end)

local function playCuffSoundNear(x, y, z)
	for _, players in ipairs(getElementsByType("player")) do
		local x1, y1, z1 = getElementPosition(players)
		if getDistanceBetweenPoints3D(x, y, z, x1, y1, z1) < 20 then
			triggerClientEvent(players, "ejecutarSonidoPolicia", players, "esposas", x, y, z)
		end
	end
end

local function detachCuffedPrisoner(prisoner)
	if not isElement(prisoner) then
		return
	end
	if isElementAttached(prisoner) then
		detachElements(prisoner)
	end
	setElementCollisionsEnabled(prisoner, true)
	setElementFrozen(prisoner, false)
end

local function attachCuffedToCop(prisoner, cop)
	if not isElement(prisoner) or not isElement(cop) then
		return
	end
	if isPedInVehicle(cop) then
		return
	end
	if isPedInVehicle(prisoner) then
		removePedFromVehicle(prisoner)
	end
	if isElementAttached(prisoner) then
		detachElements(prisoner)
	end
	setPedAnimation(prisoner, false)
	setElementFrozen(prisoner, false)
	setElementCollisionsEnabled(prisoner, true)
	attachElements(prisoner, cop, CUFF_ATTACH_X, CUFF_ATTACH_Y, CUFF_ATTACH_Z, 0, 0, 0)
end

-- Escolta cae/sale: sigue esposado (sin armas) pero puede irse caminando
local function holdCuffedWithoutEscort(prisoner, notify)
	detachCuffedPrisoner(prisoner)
	if not isElement(prisoner) then
		siguimientos[prisoner] = nil
		arrestado[prisoner] = nil
		lastVehicleWarpTick[prisoner] = nil
		return
	end
	siguimientos[prisoner] = nil
	lastVehicleWarpTick[prisoner] = nil
	if not arrestado[prisoner] then
		arrestado[prisoner] = true
	end
	applyCuffedState(prisoner, true, false)
	setPedAnimation(prisoner, false)
	setElementFrozen(prisoner, false)
	if notify then
		outputChatBox("Tu escolta ha caído. Puedes irte, pero sigues esposado.", prisoner, 255, 180, 80)
	end
end

local function isEscortUnavailable(policia)
	if not isElement(policia) then
		return true
	end
	if isPedDead(policia) then
		return true
	end
	if getElementData(policia, "muerto") then
		return true
	end
	return false
end

local function processCuffedFollow()
	for theprisoner, policia in pairs(siguimientos) do
		if not isElement(theprisoner) then
			siguimientos[theprisoner] = nil
			arrestado[theprisoner] = nil
			lastVehicleWarpTick[theprisoner] = nil
		elseif isEscortUnavailable(policia) then
			holdCuffedWithoutEscort(theprisoner, false)
		else
			local copx, copy, copz = getElementPosition(policia)
			local prisonerx, prisonery, prisonerz = getElementPosition(theprisoner)

			if isPedInVehicle(policia) then
				if isElementAttached(theprisoner) then
					detachCuffedPrisoner(theprisoner)
				end
				local car = getPedOccupiedVehicle(policia)
				local prisonerCar = getPedOccupiedVehicle(theprisoner)
				setPedAnimation(theprisoner, false)

				if prisonerCar ~= car then
					local distVeh = getDistanceBetweenPoints2D(copx, copy, prisonerx, prisonery)
					if distVeh <= 12 then
						local now = getTickCount()
						if now - (lastVehicleWarpTick[theprisoner] or 0) >= 1500 then
							for i = 0, getVehicleMaxPassengers(car) do
								if not getVehicleOccupant(car, i) then
									warpPedIntoVehicle(theprisoner, car, i)
									lastVehicleWarpTick[theprisoner] = now
									break
								end
							end
						end
					elseif distVeh >= 20 then
						setElementPosition(theprisoner, copx + 0.8, copy, copz)
					end
				end
			else
				if isPedInVehicle(theprisoner) then
					removePedFromVehicle(theprisoner)
				end
				if not isElementAttached(theprisoner) then
					attachCuffedToCop(theprisoner, policia)
				end
			end
		end
	end

	if not next(siguimientos) and isTimer(followTimer) then
		killTimer(followTimer)
		followTimer = nil
	end
end

local function ensureFollowTimer()
	if not isTimer(followTimer) then
		followTimer = setTimer(processCuffedFollow, FOLLOW_INTERVAL, 0)
	end
end

local function handleEscortLost(player)
	-- Oficial escolta cae o sale
	for prisoner, cop in pairs(siguimientos) do
		if cop == player then
			holdCuffedWithoutEscort(prisoner, true)
		end
	end
	-- Preso muere/sale: limpiar estado
	if siguimientos[player] or arrestado[player] or getElementData(player, "esposado") or getElementData(player, "player.Cuffed") then
		detachCuffedPrisoner(player)
		siguimientos[player] = nil
		arrestado[player] = nil
		lastVehicleWarpTick[player] = nil
		if isElement(player) then
			applyCuffedState(player, false)
			setElementFrozen(player, false)
			setPedAnimation(player, false)
		end
	end
end

addEventHandler("onPlayerWasted", root, function()
	handleEscortLost(source)
end)

addEventHandler("onPlayerQuit", root, function()
	-- Solo escolta/preso de esposas (el otro onPlayerQuit del resource es de comms)
	for prisoner, cop in pairs(siguimientos) do
		if cop == source then
			holdCuffedWithoutEscort(prisoner, true)
		elseif prisoner == source then
			detachCuffedPrisoner(source)
			siguimientos[source] = nil
			arrestado[source] = nil
			lastVehicleWarpTick[source] = nil
		end
	end
	if arrestado[source] and not siguimientos[source] then
		-- preso ya sin escolta que se desconecta
		arrestado[source] = nil
		lastVehicleWarpTick[source] = nil
	end
end)

function toggleCuff(player, other)
	if not player or not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	if not other or not isElement(other) or getElementType(other) ~= "player" then
		outputChatBox("Jugador inválido.", player, 255, 0, 0, true)
		return false
	end

	if isPedDead(player) then return false end
	if not exports.items:has(player, 35, 4) then
		outputChatBox("No tienes las esposas en tu mochila.", player, 255, 0, 0, true)
		return false
	end
	if isPedInVehicle(player) then
		outputChatBox("No puedes esposar a alguien si estás en un vehículo.", player, 255, 0, 0)
		return false
	end
	if not other or isPedDead(other) or getElementData(other, "muerto", true) then
		outputChatBox("No puedes esposar al jugador si está muerto.", player, 255, 0, 0, true)
		return false
	end
	if isPedInVehicle(other) then
		outputChatBox("No puedes esposar a alguien que está en un vehículo.", player, 255, 0, 0)
		return false
	end
	if other == player then
		outputChatBox("No puedes hacer eso.", player, 255, 0, 0, true)
		return false
	end
	if arrestado[player] then
		outputChatBox("Estás esposado, no puedes utilizar este comando.", player, 255, 0, 0, true)
		return false
	end

	local x, y, z = getElementPosition(player)
	local int1, dim1 = getElementInterior(player), getElementDimension(player)
	local int2, dim2 = getElementInterior(other), getElementDimension(other)
	if getDistanceBetweenPoints3D(x, y, z, unpack({getElementPosition(other)})) >= 3 or int1 ~= int2 or dim1 ~= dim2 then
		outputChatBox("Estás demasiado lejos de "..getPlayerName(other):gsub("_", " ")..".", player, 255, 0, 0, true)
		return false
	end

	local otherName = getPlayerName(other):gsub("_", " ")
	if arrestado[other] then
		detachCuffedPrisoner(other)
		applyCuffedState(other, false)
		siguimientos[other] = nil
		lastVehicleWarpTick[other] = nil
		setPedAnimation(player, "bd_fire", "wash_up", 3000, false, false, false, false)
		setPedAnimation(other)
		exports.chat:me(player, "le quita las esposas a "..otherName.." y las guarda en su CT.")
		arrestado[other] = nil
		playCuffSoundNear(x, y, z)
		return true
	else
		arrestado[other] = player
		applyCuffedState(other, true)
		setElementFrozen(other, false)
		siguimientos[other] = player
		ensureFollowTimer()
		attachCuffedToCop(other, player)
		exports.chat:me(player, "saca las esposas de su CT y se las coloca a "..otherName..".")
		setPedAnimation(player, "bd_fire", "wash_up", 3000, false, false, false, false)
		playCuffSoundNear(x, y, z)
		return true
	end
end

addCommandHandler("esposar",
	function(p, cmd, otro)
		if otro then
			if not p or isPedDead(p) then return end 
			local other = exports.players:getFromName(p, otro)
			if not other then return end
			toggleCuff(p, other)
		else
			outputChatBox("Syntax: /"..cmd.." [Jugador]", p, 255, 0, 0, true)
		end
	end
)


local IDs =
    {
		[ 3 ] = true,
		[ 24 ] = true,
		[ 25 ] = true,
		[ 29 ] = true,
		[ 31 ] = true,
    }
	
local balasCargador =
{
    [ 22 ] = 12,
    [ 23 ] = 12,
	[ 24 ] = 7,
	[ 25 ] = 1,
	[ 26 ] = 2,
	[ 27 ] = 4,
	[ 28 ] = 50,
	[ 29 ] = 45,
	[ 32 ] = 50,
	[ 30 ] = 30,
	[ 31 ] = 30,
	[ 33 ] = 1,
	[ 34 ] = 1,
}

function getChaleco (player)
	if not exports.factions:isPlayerInFaction(player, 1) then outputChatBox("No eres policía.", player, 255, 0, 0) return end
	if getElementDimension(player) ~= 1 then outputChatBox("No estás en comisaria.", player, 255, 0, 0) return end
	if getPedArmor(player) < 100 then
		setPedArmor(player, 100)
		outputChatBox("Se ha renovado tu chaleco. Usa /chaleco de nuevo para quitártelo.", player, 0, 255, 0)
	else
		setPedArmor(player, 0)
		outputChatBox("Se te ha retirado tu chaleco. Usa /chaleco de nuevo para ponértelo.", player, 255, 0, 0)
	end
end
addCommandHandler("chaleco", getChaleco)

function elementClicked( theButton, theState, thePlayer )
	if getPedOccupiedVehicle(thePlayer) and source then
		if theButton == "left" and theState == "down" and getPedOccupiedVehicle(thePlayer) and getElementModel(getPedOccupiedVehicle(thePlayer)) == 525 and getVehicleType(source) == "Bike" and getVehicleController(source) == false then
			local vehicle = getPedOccupiedVehicle(thePlayer)
			attachElements(source, vehicle, 0, -3, 0.6, 0, 0, 90)
			outputChatBox("Se soltará al bajar de la grúa.", thePlayer, 0, 255, 0)
		end
	end
end
addEventHandler( "onElementClicked", getRootElement(), elementClicked )

function soltarMoto (player)
	if source and getElementModel(source) == 525 then 
		local attachedElements = getAttachedElements ( source )
		for i,v in ipairs ( attachedElements ) do
			if isElement(v) and getElementType(v) == "vehicle" then
				detachElements ( v, vehicle )
			end
		end
	end
end
addEventHandler("onVehicleExit", getRootElement(), soltarMoto)
markerParkPDC = createMarker( 1825.29, 337.04, 21, "cylinder", 60, 255, 0, 0, 0)

function regularizarMultasFacciones(player)

	if not exports.factions:isPlayerInFaction(player, 1) then outputChatBox("No eres policía.", player, 255, 0, 0) return end
	local result = exports.sql:query_assoc_single( "SELECT factionRank FROM character_to_factions WHERE factionID = 1 AND characterID = " .. exports.players:getCharacterID(player))
	local rango = result.factionRank
	if not rango or not result or rango < 9 then outputChatBox("No tienes suficiente rango como para acceder a este comando.", player, 255, 0, 0) return end

	local sql = exports.sql:query_assoc("SELECT * FROM multas WHERE estado = 1 AND characterID < 0")
	for k, v in ipairs(sql) do
		if exports.factions:takeFactionPresupuesto(math.abs(v.characterID), v.cantidad) then
			exports.sql:query_free("UPDATE multas SET pagado = cantidad WHERE ind = "..v.ind)
			exports.sql:query_free("UPDATE multas SET estado = 0 WHERE ind = "..v.ind)
		else
			outputChatBox("Facción ID "..tostring(v.characterID).." no ha podido saldar sus deudas.", player, 255, 0, 0)
		end
	end
end
addCommandHandler("pagofac", regularizarMultasFacciones)


function getArmamento (player, cmd, wid)
	if not exports.factions:isPlayerInFaction(player, 1) or exports.factions:isPlayerInFaction(player, 37) then outputChatBox("No perteneces a ninguna institucion de seguridad.", player, 255, 0, 0) return end
	if not getElementDimension(player) == 366 then outputChatBox("No estás en comisaria.", player, 255, 0, 0) return end
	local result = exports.sql:query_assoc_single( "SELECT factionRank FROM character_to_factions WHERE factionID = 1 AND characterID = " .. exports.players:getCharacterID(player))
	local rango = result.factionRank
	--if not rango or not result or rango < 9 then outputChatBox("No tienes suficiente rango como para acceder a este comando.", player, 255, 0, 0) return end
	if not wid then outputChatBox("Sintaxis: /armaspd [arma ID]", player, 255, 255, 255) return end
	if not IDs[tonumber(wid)] then outputChatBox("Solo puedes usar las siguientes IDs: 3, 24, 25, 29, 31", player, 255, 0, 0) return end
	exports.items:give(player, 29, tostring(wid), "Arma "..tostring(wid), 1)
	outputChatBox("Has adquirido un arma "..tostring(wid).." sin munición.", player, 0, 255, 0)
	outputChatBox("Utiliza /cargadorespd para obtener cargadores de cada arma.", player, 255, 0, 0)
	print("[Armas PD]", getPlayerName(player):gsub("_", " ").." ha obtenido un arma "..tostring(wid)..".\n")
end
addCommandHandler("armaspd", getArmamento)

---GOBIERNO---
function getArmamentoGobierno (player, cmd, wid)
	if not exports.factions:isPlayerInFaction(player, 5) then outputChatBox("No perteneces a ninguna institucion de seguridad.", player, 255, 0, 0) return end
	if not getElementDimension(player) == 577 then outputChatBox("No estás en la armeria del gobierno.", player, 255, 0, 0) return end

	--if not rango or not result or rango < 9 then outputChatBox("No tienes suficiente rango como para acceder a este comando.", player, 255, 0, 0) return end
	if not wid then outputChatBox("Sintaxis: /armasgobierno [arma ID]", player, 255, 255, 255) return end
	if not IDs[tonumber(wid)] then outputChatBox("Solo puedes usar las siguientes IDs: 3, 24, 25, 29, 31", player, 255, 0, 0) return end
	exports.items:give(player, 29, tostring(wid), "Arma "..tostring(wid), 1)
	outputChatBox("Has adquirido un arma "..tostring(wid).." sin munición.", player, 0, 255, 0)
	outputChatBox("Utiliza /cargadoresgobierno para obtener cargadores de cada arma.", player, 255, 0, 0)
	print("[Armas GOB]", getPlayerName(player):gsub("_", " ").." ha obtenido un arma "..tostring(wid)..".\n")
end
addCommandHandler("armasgobierno", getArmamentoGobierno)



function getArmamentoej (player, cmd, wid)
	if not exports.factions:isPlayerInFaction(player, 13) then outputChatBox("No perteneces al Ejército.", player, 255, 0, 0) return end

	--if not rango or not result or rango < 9 then outputChatBox("No tienes suficiente rango como para acceder a este comando.", player, 255, 0, 0) return end
	if not wid then outputChatBox("Sintaxis: /armasej [arma ID]", player, 255, 255, 255) return end
	if not IDs[tonumber(wid)] then outputChatBox("Solo puedes usar las siguientes IDs: 3, 24, 25, 29, 31", player, 255, 0, 0) return end
	exports.items:give(player, 29, tostring(wid), "Arma "..tostring(wid), 1)
	outputChatBox("Has adquirido un arma "..tostring(wid).." sin munición.", player, 0, 255, 0)
	outputChatBox("Utiliza /cargadoresej para obtener cargadores de cada arma.", player, 255, 0, 0)
	print("[Armas EJ]", getPlayerName(player):gsub("_", " ").." ha obtenido un arma "..tostring(wid)..".\n")
end
addCommandHandler("armasej", getArmamentoej)

function getCargadores (player, cmd, wid)
	if not exports.factions:isPlayerInFaction(player, 1) then outputChatBox("No eres policía.", player, 255, 0, 0) return end
	if getElementDimension(player) == 19 then outputChatBox("No estás en comisaria.", player, 255, 0, 0) return end
	local result = exports.sql:query_assoc_single( "SELECT factionRank FROM character_to_factions WHERE factionID = 1 AND characterID = " .. exports.players:getCharacterID(player))
	local rango = result.factionRank
	--if not rango or not result or rango < 9 then outputChatBox("No tienes suficiente rango como para acceder a este comando.", player, 255, 0, 0) return end
	if not wid then outputChatBox("Sintaxis: /cargadorespd [arma ID]", player, 255, 255, 255) return end
	if not IDs[tonumber(wid)] then outputChatBox("Solo puedes usar las siguientes IDs: 3, 24, 25, 29, 31", player, 255, 0, 0) return end
	exports.items:give(player, 43, tostring(wid), "Cargador Arma PD["..getPlayerName(player):gsub("_", " ").."]", balasCargador[tonumber(wid)])
	outputChatBox("Has adquirido un cargador para un arma "..tostring(wid)..".", player, 0, 255, 0)
	print("[Cargadores PD]", getPlayerName(player):gsub("_", " ").." ha obtenido cargador de un arma "..tostring(wid)..".\n")
end
addCommandHandler("cargadorespd", getCargadores)


---GOBIERNO---
function getCargadoresGob (player, cmd, wid)
	if not exports.factions:isPlayerInFaction(player, 5) then outputChatBox("No eres del gobierno.", player, 255, 0, 0) return end

	--if not rango or not result or rango < 9 then outputChatBox("No tienes suficiente rango como para acceder a este comando.", player, 255, 0, 0) return end
	if not wid then outputChatBox("Sintaxis: /cargadoresgobierno [arma ID]", player, 255, 255, 255) return end
	if not IDs[tonumber(wid)] then outputChatBox("Solo puedes usar las siguientes IDs: 3, 24, 25, 29, 31", player, 255, 0, 0) return end
	exports.items:give(player, 43, tostring(wid), "Cargador Arma Gobierno["..getPlayerName(player):gsub("_", " ").."]", balasCargador[tonumber(wid)])
	outputChatBox("Has adquirido un cargador para un arma "..tostring(wid)..".", player, 0, 255, 0)
	print("[Cargadores Gobierno]", getPlayerName(player):gsub("_", " ").." ha obtenido cargador de un arma "..tostring(wid)..".\n")
end
addCommandHandler("cargadoresgobierno", getCargadoresGob)

---EJÉRCITO (facción 13)---
function getCargadoresEj (player, cmd, wid)
	if not exports.factions:isPlayerInFaction(player, 13) then outputChatBox("No eres del Ejército.", player, 255, 0, 0) return end
	if not wid then outputChatBox("Sintaxis: /cargadoresej [arma ID]", player, 255, 255, 255) return end
	if not IDs[tonumber(wid)] then outputChatBox("Solo puedes usar las siguientes IDs: 3, 24, 25, 29, 31", player, 255, 0, 0) return end
	exports.items:give(player, 43, tostring(wid), "Cargador Arma EJ["..getPlayerName(player):gsub("_", " ").."]", balasCargador[tonumber(wid)])
	outputChatBox("Has adquirido un cargador para un arma "..tostring(wid)..".", player, 0, 255, 0)
	print("[Cargadores EJ]", getPlayerName(player):gsub("_", " ").." ha obtenido cargador de un arma "..tostring(wid)..".\n")
end
addCommandHandler("cargadoresej", getCargadoresEj)

---SANTA MAFIA---
local CARGADORES_VALIDOS = {
    [30] = { nombre = "Cargador AK-47", balas = 30, precio = 150 },
    [28] = { nombre = "Cargador UZI", balas = 32, precio = 1000 },
}

function getCargadoresEspeciales(player, cmd, wid)
    -- Verificar facción Santa Mafia (46)
    if not exports.factions:isPlayerInFaction(player, 46) then
        return outputChatBox("No perteneces a la facción.", player, 255, 0, 0)
    end

    -- Verificar que esté dentro de la armería
    if getElementDimension(player) ~= 1193 then
        return outputChatBox("No estás en la armería.", player, 255, 0, 0)
    end

    -- Obtener rango dentro de la facción
    local cid = exports.players:getCharacterID(player)
    local result = exports.sql:query_assoc_single(
        "SELECT factionRank FROM character_to_factions WHERE factionID = 46 AND characterID = " .. cid
    )
    local rango = result and result.factionRank or 0

    -- SOLO DIRECTIVOS (aquí el número del rango necesario)
    if rango < 13 then
        return outputChatBox("Solo loco rich puede retirar estos cargadores.", player, 255, 0, 0)
    end

    -- Validación del comando
    if not wid then
        return outputChatBox("Sintaxis: /cargadoressm [28/30]", player, 255, 255, 255)
    end

    wid = tonumber(wid)

    -- Validar tipo de cargador permitido
    local data = CARGADORES_VALIDOS[wid]
    if not data then
        return outputChatBox("IDs válidas: 30 (AK-47), 28 (UZI)", player, 255, 0, 0)
    end

    -- Entregar el ítem
    exports.items:give(
        player,
        43,   -- itemID cargadores
        wid,  -- itemValue
        data.nombre,
        data.balas
    )

    outputChatBox("Has adquirido un "..data.nombre..".", player, 0, 255, 0)
    print("[Cargadores SM]", getPlayerName(player).." obtuvo "..data.nombre)
end
--addCommandHandler("cargadoressm", getCargadoresEspeciales)

--- SANTA MAFIA ARMAS ---
local ARMAS_VALIDAS = {
    [30] = { nombre = "AK-47", balas = 1 },
    [28] = { nombre = "UZI", balas = 1 },
}

function getArmasEspeciales(player, cmd, wid)
    -- Verificar facción Santa Mafia (46)
    if not exports.factions:isPlayerInFaction(player, 46) then
        return outputChatBox("No perteneces a la facción.", player, 255, 0, 0)
    end

    -- Verificar que esté dentro de la armería
    if getElementDimension(player) ~= 1418 then
        return outputChatBox("No estás en la armería.", player, 255, 0, 0)
    end

    -- Obtener rango dentro de la facción
    local cid = exports.players:getCharacterID(player)
    local result = exports.sql:query_assoc_single(
        "SELECT factionRank FROM character_to_factions WHERE factionID = 46 AND characterID = " .. cid
    )
    local rango = result and result.factionRank or 0

    -- SOLO DIRECTIVOS
    if rango < 13 then
        return outputChatBox("Solo loco rich puede retirar estas armas.", player, 255, 0, 0)
    end

    -- Validación del comando
    if not wid then
        return outputChatBox("Sintaxis: /armassm [28/30]", player, 255, 255, 255)
    end

    wid = tonumber(wid)

    -- Validar arma permitida
    local data = ARMAS_VALIDAS[wid]
    if not data then
        return outputChatBox("IDs válidas: 30 (AK-47), 28 (UZI)", player, 255, 0, 0)
    end

    -- Dar el arma
    giveWeapon(player, wid, data.balas, true)

    outputChatBox("Has recibido un(a) "..data.nombre..".", player, 0, 255, 0)
    print("[Armas SM]", getPlayerName(player).." obtuvo "..data.nombre)
end
--addCommandHandler("armassm", getArmasEspeciales)


---LOS YAKUZA CARGADORES---
local CARGADORES_VALIDOS = {
    [30] = { nombre = "Cargador AK-47", balas = 30, precio = 150 },
    [28] = { nombre = "Cargador UZI", balas = 32, precio = 1000 },
}

function getCargadoresEspeciales(player, cmd, wid)
    -- Verificar facción Santa Mafia (46)
    if not exports.factions:isPlayerInFaction(player, 52) then
        return outputChatBox("No perteneces a la facción.", player, 255, 0, 0)
    end

    -- Verificar que esté dentro de la armería
    if getElementDimension(player) ~= 1445 then
        return outputChatBox("No estás en la armería.", player, 255, 0, 0)
    end

    -- Obtener rango dentro de la facción
    local cid = exports.players:getCharacterID(player)
    local result = exports.sql:query_assoc_single(
        "SELECT factionRank FROM character_to_factions WHERE factionID = 52 AND characterID = " .. cid
    )
    local rango = result and result.factionRank or 0

    -- SOLO DIRECTIVOS (aquí el número del rango necesario)
    if rango < 6 then
        return outputChatBox("Solo patriarca puede retirar estos cargadores.", player, 255, 0, 0)
    end

    -- Validación del comando
    if not wid then
        return outputChatBox("Sintaxis: /cargadoresc [28/30]", player, 255, 255, 255)
    end

    wid = tonumber(wid)

    -- Validar tipo de cargador permitido
    local data = CARGADORES_VALIDOS[wid]
    if not data then
        return outputChatBox("IDs válidas: 30 (AK-47), 28 (UZI)", player, 255, 0, 0)
    end

    -- Entregar el ítem
    exports.items:give(
        player,
        43,   -- itemID cargadores
        wid,  -- itemValue
        data.nombre,
        data.balas
    )

    outputChatBox("Has adquirido un "..data.nombre..".", player, 0, 255, 0)
    print("[Cargadores YAKUZA]", getPlayerName(player).." obtuvo "..data.nombre)
end
addCommandHandler("cargadoresc", getCargadoresEspeciales)

--- LOS YAKUZA ARMAS ---
local ARMAS_VALIDAS = {
    [30] = { nombre = "AK-47", balas = 1 },
    [28] = { nombre = "UZI", balas = 1 },
}

function getArmasEspeciales(player, cmd, wid)
    -- Verificar facción Santa Mafia (46)
    if not exports.factions:isPlayerInFaction(player, 52) then
        return outputChatBox("No perteneces a la facción.", player, 255, 0, 0)
    end

    -- Verificar que esté dentro de la armería
    if getElementDimension(player) ~= 1445 then
        return outputChatBox("No estás en la armería.", player, 255, 0, 0)
    end

    -- Obtener rango dentro de la facción
    local cid = exports.players:getCharacterID(player)
    local result = exports.sql:query_assoc_single(
        "SELECT factionRank FROM character_to_factions WHERE factionID = 52 AND characterID = " .. cid
    )
    local rango = result and result.factionRank or 0

    -- SOLO DIRECTIVOS
    if rango < 6 then
        return outputChatBox("Solo patriarca puede retirar estas armas.", player, 255, 0, 0)
    end

    -- Validación del comando
    if not wid then
        return outputChatBox("Sintaxis: /armasc [28/30]", player, 255, 255, 255)
    end

    wid = tonumber(wid)

    -- Validar arma permitida
    local data = ARMAS_VALIDAS[wid]
    if not data then
        return outputChatBox("IDs válidas: 30 (AK-47), 28 (UZI)", player, 255, 0, 0)
    end

    -- Dar el arma
    giveWeapon(player, wid, data.balas, true)

    outputChatBox("Has recibido un(a) "..data.nombre..".", player, 0, 255, 0)
    print("[Armas YAKUZA]", getPlayerName(player).." obtuvo "..data.nombre)
end
addCommandHandler("armasc", getArmasEspeciales)

function getCargadoreseh (player, cmd, wid)
	if not exports.factions:isPlayerInFaction(player, 13) then outputChatBox("No eres policía.", player, 255, 0, 0) return end

	--if not rango or not result or rango < 9 then outputChatBox("No tienes suficiente rango como para acceder a este comando.", player, 255, 0, 0) return end
	if not wid then outputChatBox("Sintaxis: /cargadorespd [arma ID]", player, 255, 255, 255) return end
	if not IDs[tonumber(wid)] then outputChatBox("Solo puedes usar las siguientes IDs: 3, 24, 25, 29, 31", player, 255, 0, 0) return end
	exports.items:give(player, 43, tostring(wid), "Cargador Arma PD["..getPlayerName(player):gsub("_", " ").."]", balasCargador[tonumber(wid)])
	outputChatBox("Has adquirido un cargador para un arma "..tostring(wid)..".", player, 0, 255, 0)
	print("[Cargadores PD]", getPlayerName(player):gsub("_", " ").." ha obtenido cargador de un arma "..tostring(wid)..".\n")
end
addCommandHandler("cargadoreseh", getCargadoreseh)

function getCargadoreseh (player, cmd, wid)
	if not exports.factions:isPlayerInFaction(player, 21) then outputChatBox("No eres Transito.", player, 255, 0, 0) return end

	--if not rango or not result or rango < 9 then outputChatBox("No tienes suficiente rango como para acceder a este comando.", player, 255, 0, 0) return end
	if not wid then outputChatBox("Sintaxis: /cargadorestst [arma ID]", player, 255, 255, 255) return end
	if not IDs[tonumber(wid)] then outputChatBox("Solo puedes usar las siguientes IDs: 3 y 24", player, 255, 0, 0) return end
	exports.items:give(player, 43, tostring(wid), "Cargador Arma TST["..getPlayerName(player):gsub("_", " ").."]", balasCargador[tonumber(wid)])
	outputChatBox("Has adquirido un cargador para un arma "..tostring(wid)..".", player, 0, 255, 0)
	print("[Cargadores TST]", getPlayerName(player):gsub("_", " ").." ha obtenido cargador de un arma "..tostring(wid)..".\n")
end
addCommandHandler("cargadorestst", getCargadoreseh)

function getCargadores (player, cmd, wid)
	if not exports.factions:isPlayerInFaction(player, 23) then outputChatBox("No eres policía.", player, 255, 0, 0) return end
	--if getElementDimension(player) == 72 then outputChatBox("No estás en comisaria.", player, 255, 0, 0) return end
	--local result = exports.sql:query_assoc_single( "SELECT factionRank FROM character_to_factions WHERE factionID = 1 AND characterID = " .. exports.players:getCharacterID(player))
	--local rango = result.factionRank
	--if not rango or not result or rango < 9 then outputChatBox("No tienes suficiente rango como para acceder a este comando.", player, 255, 0, 0) return end
	if not wid then outputChatBox("Sintaxis: /cargadorespd [arma ID]", player, 255, 255, 255) return end
	if not IDs[tonumber(wid)] then outputChatBox("Solo puedes usar las siguientes IDs: 3, 24, 25, 29, 31", player, 255, 0, 0) return end
	exports.items:give(player, 43, tostring(wid), "Cargador Arma PD["..getPlayerName(player):gsub("_", " ").."]", balasCargador[tonumber(wid)])
	outputChatBox("Has adquirido un cargador para un arma "..tostring(wid)..".", player, 0, 255, 0)
	print("[Cargadores PD]", getPlayerName(player):gsub("_", " ").." ha obtenido cargador de un arma "..tostring(wid)..".\n")
end
addCommandHandler("cargadoresd", getCargadores)

function giveUtiles (player, cmd, otherPlayer)
	if not exports.factions:isPlayerInFaction(player, 1) then outputChatBox("No eres policía.", player, 255, 0, 0) return end
	if getElementDimension(player) ~= 1 then outputChatBox("No estás en comisaria.", player, 255, 0, 0) return end
	if otherPlayer then
	local other, name = exports.players:getFromName(player, otherPlayer)
	if other then
		local result = exports.sql:query_assoc_single( "SELECT factionRank FROM character_to_factions WHERE factionID = 1 AND characterID = " .. exports.players:getCharacterID(player))
		local rango = result.factionRank
		if not rango or not result or rango < 9 then outputChatBox("No tienes suficiente rango como para acceder a este comando.", player, 255, 0, 0) return end
		if exports.factions:isPlayerInFaction(other, 1) and getElementDimension(other) == 1 then
			exports.items:give(other, 35, 1)
			exports.items:give(other, 35, 2)
			exports.items:give(other, 35, 3)
			exports.items:give(other, 35, 4)
			outputChatBox("Has dado los útiles de PD a "..name..".", player, 0, 255, 0)
			outputChatBox(getPlayerName(player):gsub("_", " ").. " te ha dado los útiles de PD.", other, 0, 255, 0)
			print("[Utiles PD]", getPlayerName(player):gsub("_", " ").." ha dado utiles de PD a "..name..".")
		else
			outputChatBox("Error grave, asegúrate de que "..name.." está en la facción y en comisaria.", player, 255, 0, 0)
		end
	end
	else 
		outputChatBox("Sintaxis: /utilespd [agente]", player, 255, 255, 255)
	end
end
addCommandHandler("utilespd", giveUtiles)
function giveUtilesDijin(player, cmd, id)
    if not exports.factions:isPlayerInFaction(player, 16) then 
        outputChatBox("No eres policía.", player, 255, 0, 0) 
        return 
    end

    if getElementDimension(player) ~= 313 then 
        outputChatBox("No estás en comisaría.", player, 255, 0, 0) 
        return 
    end

    local id = tonumber(id)
    if not id then 
        outputChatBox("Sintaxis: /"..cmd.." [id]", player, 255, 255, 255)
        return
    end

    -- Buscar jugador por su playerid
    local other, name = nil, nil
    for _, plr in ipairs(getElementsByType("player")) do
        if getElementData(plr, "playerid") == id then
            other = plr
            name = getPlayerName(plr):gsub("_", " ")
            break
        end
    end

    if not other or not isElement(other) then
        outputChatBox("No se encontró ningún jugador con el ID "..id, player, 255, 0, 0)
        return
    end

    local charID = exports.players:getCharacterID(player)
    if not charID then
        outputChatBox("No tienes personaje cargado.", player, 255, 0, 0)
        return
    end

    local result = exports.sql:query_assoc_single("SELECT factionRank FROM character_to_factions WHERE factionID = 1 AND characterID = "..charID)
    local rango = result and result.factionRank or 0

    -- if rango < 9 then
    --     outputChatBox("No tienes suficiente rango para acceder a este comando.", player, 255, 0, 0)
    --     return
    -- end

    if exports.factions:isPlayerInFaction(other, 16) and getElementDimension(other) == 313 then
        exports.items:give(other, 35, 1)
        exports.items:give(other, 35, 2)
        exports.items:give(other, 35, 3)
        exports.items:give(other, 35, 4)

        outputChatBox("Has dado los útiles de PD a "..name..".", player, 0, 255, 0)
        outputChatBox(getPlayerName(player):gsub("_", " ").." te ha dado los útiles de PD.", other, 0, 255, 0)
        outputDebugString("[Utiles PD] "..getPlayerName(player):gsub("_", " ").." ha dado utiles de PD a "..name..".")
    else
        outputChatBox("Error: "..name.." no está en la facción o no está en la comisaría.", player, 255, 0, 0)
    end
end
addCommandHandler("utilesmarina", giveUtilesDijin)


function giveUtilesDijin (player, cmd, otherPlayer)
	if not exports.factions:isPlayerInFaction(player, 23) then outputChatBox("No eres policía.", player, 255, 0, 0) return end
	if getElementDimension(player) ~= 1 then outputChatBox("No estás en comisaria.", player, 255, 0, 0) return end
	if otherPlayer then
	local other, name = exports.players:getFromName(player, otherPlayer)
	if other then
		local result = exports.sql:query_assoc_single( "SELECT factionRank FROM character_to_factions WHERE factionID = 1 AND characterID = " .. exports.players:getCharacterID(player))
		local rango = result.factionRank
		if not rango or not result or rango < 9 then outputChatBox("No tienes suficiente rango como para acceder a este comando.", player, 255, 0, 0) return end
		if exports.factions:isPlayerInFaction(other, 23) and getElementDimension(other) == 1 then
			exports.items:give(other, 35, 1)
			exports.items:give(other, 35, 2)
			exports.items:give(other, 35, 3)
			exports.items:give(other, 35, 4)
			outputChatBox("Has dado los útiles de PD a "..name..".", player, 0, 255, 0)
			outputChatBox(getPlayerName(player):gsub("_", " ").. " te ha dado los útiles de PD.", other, 0, 255, 0)
			print("[Utiles PD]", getPlayerName(player):gsub("_", " ").." ha dado utiles de PD a "..name..".")
		else
			outputChatBox("Error grave, asegúrate de que "..name.." está en la facción y en comisaria.", player, 255, 0, 0)
		end
	end
	else 
		outputChatBox("Sintaxis: /utilespd [agente]", player, 255, 255, 255)
	end
end
addCommandHandler("utilesdijin", giveUtilesDijin)


function giveUtilesEj(player, cmd, otherPlayer)
	if not exports.factions:isPlayerInFaction(player, 13) then
		outputChatBox("No eres policía.", player, 255, 0, 0)
		return
	end

	if not otherPlayer then
		outputChatBox("Sintaxis: /utilesej [jugador]", player, 255, 255, 255)
		return
	end

	local other, name = exports.players:getFromName(player, otherPlayer)
	if not other then
		outputChatBox("Ese jugador no está conectado.", player, 255, 0, 0)
		return
	end

	exports.items:give(other, 35, 4)

	outputChatBox("Has dado el útil a " .. name .. ".", player, 0, 255, 0)
	outputChatBox("Has recibido un útil de " .. getPlayerName(player):gsub("_", " ") .. ".", other, 0, 255, 0)
end
addCommandHandler("utilesej", giveUtilesEj)


function getMunicionPD (player)
	if not exports.factions:isPlayerInFaction(player, 1) then outputChatBox("No eres policía.", player, 255, 0, 0) return end
	if getElementDimension(player) ~= 1 then outputChatBox("No estás en comisaria.", player, 255, 0, 0) return end
	local wid = 24
	exports.items:give(player, 43, tostring(wid), "Cargador Arma PD["..getPlayerName(player):gsub("_", " ").."]", 7)
	outputChatBox("Has adquirido un cargador para un arma "..tostring(wid)..".", player, 0, 255, 0)
	print("[Municion PD]", getPlayerName(player):gsub("_", " ").." ha obtenido cargador de un arma "..tostring(wid)..".\n")
end

function liberarJugador ( player, commandName, otherPlayer )
	if not otherPlayer then outputChatBox("Sintaxis: /liberar [jugador]", player, 255, 255, 255) return end
	local otro = exports.players:getFromName(player, otherPlayer)
	local charID = exports.players:getCharacterID(otro)
	if hasObjectPermissionTo(player, 'command.modchat', false) or exports.factions:isPlayerInFaction(player, 1) then
		if getElementData( otro, "ajail") and tonumber(getElementData( otro, "ajail")) > 0 then
			if getElementDimension(otro) == 1 then
				setElementPosition(otro, 246.578125, 112.60546875, 1003.21875)
				setElementDimension(otro, 10 )
				setElementInterior(otro, 1 )
			end
			if getElementData(player, "enc") then
				outputChatBox('Alguien te ha sacado de la celda.', otro, 0, 255, 0)
			else
				outputChatBox('El agente/staff '..getPlayerName(player):gsub("_", " ").. ' te ha sacado de la celda.', otro, 0, 255, 0)
			end
			outputChatBox('Has sacado de la celda a '..getPlayerName(otro):gsub("_", " ").. '.', player, 0, 255, 0)
			removeElementData(otro, "ajail")
			exports.sql:query_free( "UPDATE characters SET ajail = 0 WHERE characterID = " .. charID )
			local mapRes = getResourceFromName("carcel-celdas-la-modelo")
			if mapRes and getResourceState(mapRes) == "running" then
				exports["carcel-celdas-la-modelo"]:releasePlayerCell(otro)
			end
			setPedAnimation(otro, false)
		else
			outputChatBox("El jugador seleccionado no está arrestado a la espera de juicio.", player, 0, 255, 0)
		end
	else
		outputChatBox("Acceso denegado.", player, 0, 255, 0)
	end
end 
addCommandHandler("liberar", liberarJugador)