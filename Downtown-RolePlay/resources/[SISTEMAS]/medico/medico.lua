local function getStaff( )
	local t = { }
	for key, value in ipairs( getElementsByType( "player" ) ) do
		if hasObjectPermissionTo( value, "command.modchat", false ) then
			--if not duty or exports.players:getOption( value, "staffduty" ) or exports.players:getOption( value, "helpduty" ) or getElementData(value, "pm") == true then
				t[ #t + 1 ] = value
			--end
		end
	end
	return t
end

-- Bloqueo completo de jugabilidad mientras está inconsciente (muerto).
local controlesMuerto = {
	"fire", "aim_weapon", "next_weapon", "previous_weapon",
	"vehicle_fire", "vehicle_secondary_fire",
	"jump", "sprint", "crouch", "walk", "action",
	"forwards", "backwards", "left", "right",
	"enter_exit", "enter_passenger",
}

function bloquearArmasMuerto(player)
	if not isElement(player) then return end
	toggleControl(player, "chatbox", true)
	for _, ctrl in ipairs(controlesMuerto) do
		toggleControl(player, ctrl, false)
	end
	setPedWeaponSlot(player, 0)
	-- Arrastrado/camilla: sin freeze para poder moverlo.
	if getElementData(player, "recogido") then
		return
	end
	toggleAllControls(player, false)
	toggleControl(player, "chatbox", true)
	for _, ctrl in ipairs(controlesMuerto) do
		toggleControl(player, ctrl, false)
	end
	setElementFrozen(player, true)
	-- Tumbarse 2 (crp_animations LDg): CRACK / crckidle4
	setPedAnimation(player, "CRACK", "crckidle4", -1, true, false, false)
end

function desbloquearArmasMuerto(player)
	if not isElement(player) then return end
	if getElementData(player, "muerto") == true then
		-- Aún inconsciente: no desbloquear completo.
		bloquearArmasMuerto(player)
		return
	end
	setElementFrozen(player, false)
	toggleAllControls(player, true)
	for _, ctrl in ipairs(controlesMuerto) do
		toggleControl(player, ctrl, true)
	end
	toggleControl(player, "chatbox", true)
end

-- Mantener el bloqueo si otro recurso Reactiva controles (anims, etc.)
addEventHandler("onElementDataChange", root, function(dataName)
	if getElementType(source) ~= "player" then
		return
	end
	if dataName == "muerto" then
		if getElementData(source, "muerto") == true then
			-- Al caer (pantalla LLAMAR MÉDICO): armas al inventario de una vez
			if not getElementData(source, "jugando") then
				pcall(function()
					exports.items:guardarArmas(source)
				end)
			end
			bloquearArmasMuerto(source)
		else
			desbloquearArmasMuerto(source)
		end
	elseif dataName == "recogido" and getElementData(source, "muerto") == true then
		bloquearArmasMuerto(source)
	end
end)

-- Cancelar disparos de jugadores muertos (server-side)
addEventHandler("onPlayerWeaponFire", root, function(weapon, ammo, ammoInClip, hitX, hitY, hitZ, hitElement)
	if getElementData(source, "muerto") == true or isPedDead(source) then
		cancelEvent()
	end
end)

-- Cancelar daño causado por jugadores muertos
addEventHandler("onPlayerDamage", root, function(attacker, weapon, bodypart, loss)
	if attacker and isElement(attacker) and getElementType(attacker) == "player" then
		if getElementData(attacker, "muerto") == true or isPedDead(attacker) then
			cancelEvent()
		end
	end
end)

SumaAvisos = {}

local function staffMessage( message )
	for key, value in ipairs( getStaff() ) do
		outputChatBox( message, value, 255, 255, 0 )
	end
end

function isElementInRange(ele, x, y, z, range)
   if isElement(ele) and type(x) == "number" and type(y) == "number" and type(z) == "number" and type(range) == "number" then
      return getDistanceBetweenPoints3D(x, y, z, getElementPosition(ele)) <= range -- returns true if it the range of the element to the main point is smaller than (or as big as) the maximum range.
   end
   return false  
end

function healPlayer(player, otro)
	if not player or not isElement(player) or getElementType(player) ~= "player" then return false end
	if not otro or not isElement(otro) or getElementType(otro) ~= "player" then
		outputChatBox("Jugador no encontrado.", player, 255, 255, 150)
		return false
	end

	local x, y, z = getElementPosition(player)
	if exports.factions:isPlayerInFaction(player, 2) then
		if player ~= otro then
			if getElementHealth(otro) == 100 then outputChatBox("No puedes curar a un jugador sano.", player, 255, 0, 0) return false end
			if getElementHealth(otro) < 1 or getElementData(otro, "muerto") or isPedDead(otro) then outputChatBox("No puedes curar a un jugador sin vida. Debes aplicar reanimación.", player, 255, 0, 0) return false end
			if getDistanceBetweenPoints3D(x, y, z, getElementPosition(otro)) < 5 then
				local healthAntes = tonumber(getElementHealth(otro)) or 0
				local vidaARestaurar = math.min(100, 100 - healthAntes)
				local fraction = vidaARestaurar / 100
				local baseTotal = 10000000
				local charge = math.floor(baseTotal * fraction + 0.5)
				local unit = math.floor(charge / 3)
				local rem = charge - (unit * 3)

				local clienteID = tostring(getElementData(otro, "playerid") or "")
				if clienteID ~= "" and charge > 0 then
					local descripcion = "Servicio de atención básica por lesiones menores."
					local s1 = { id = 0, nombre = "Limpieza de heridas superficiales", precio = unit, cantidad = 1 }
					local s2 = { id = 0, nombre = "Desinfección y vendaje", precio = unit, cantidad = 1 }
					local s3 = { id = 0, nombre = "Control de dolor leve", precio = unit + rem, cantidad = 1 }
					local seleccionados = { s1, s2, s3 }
					triggerEvent("generarFactura", player, clienteID, seleccionados, descripcion)
					-- genera vía crp_billing (handler global)
					outputChatBox("Factura enviada. Espera a que el paciente confirme el pago para completar la curación.", player, 0, 255, 0)
				else
					outputChatBox("No se pudo enviar la factura al paciente.", player, 255, 0, 0)
					return false
				end

				local nivel = exports.GMCore:getNivel(exports.players:getCharacterID(otro))
				if nivel == 2 and not exports.GMCore:isObjetivoCompletado(20, exports.players:getCharacterID(otro)) then
					exports.GMCore:addObjetivo(20, exports.players:getCharacterID(otro), otro)
				end
				return true
			end
		else
			outputChatBox("No puedes curarte a tí mismo.", player, 255, 255, 150)
		end
	end
	return false
end

function curarJugador ( player, commandName, otherPlayer )
    local otro = exports.players:getFromName(player, otherPlayer)
	healPlayer(player, otro)
end
addCommandHandler ( "curar", curarJugador )

-- Ejecutar curación cuando el paciente confirma el pago de la factura (curar)
addEvent("facturaPagada", true)
addEventHandler("facturaPagada", root, function(medico, paciente, monto, servicios)
    if not isElement(medico) or not isElement(paciente) then return end
    -- Solo curar si el paciente NO está muerto (reanimar lo maneja PanelSura)
    if getElementData(paciente, "jugando") then
        outputChatBox("No puedes tirar armas mientras estás jugando.", source, 255, 50, 50, true)
        return
    end
    if getElementData(paciente, "muerto") then return end
    -- Verificar que sea factura de curar (servicios con Limpieza de heridas)
    local esCurar = false
    if servicios then
        for _, s in ipairs(servicios) do
            local nom = tostring(s.nombre or s)
            if nom:find("Limpieza de heridas") then esCurar = true break end
        end
    end
    if not esCurar then return end
    -- Ejecutar curación
    setElementHealth(paciente, 100)
    for i = 3, 9 do
        removeElementData(paciente, "herida"..tostring(i))
    end
    exports.factions:giveFactionPresupuesto(2, 1000000)
    local nombre = getPlayerName(paciente):gsub("_", " ")
    exports.chat:me(medico, "le administra el tratamiento médico a " .. nombre .. ".")
    outputServerLog(getPlayerName(medico).." ha curado a "..nombre..".")
    outputChatBox("La facción ha ganado 1.000.000 pesos con el tratamiento médico.", medico, 0, 255, 0)
end)

--[[local firefighterPed = createPed ( 279, 1858.79, -2572.08, 80.74, 357.48, false )
setElementDimension ( firefighterPed, 10 )
setElementInterior ( firefighterPed, 3 )

function onChatFirefighter ( message )
	if (message ~= "") then
	local x, y, z = getElementPosition(firefighterPed)
	local x2, y2, z2 = getElementPosition(source)
		local distance = getDistanceBetweenPoints3D (x, y, z, x2, y2, z2)
		if ( distance <= 7.5 ) then
			if (exports.factions:isPlayerInFaction(source, 12)) then
				if (message == "extintor") then
					giveWeapon ( source, 42, 5000, true )
				elseif (message == "motosierra") then
					outputChatBox("Debido a los abusos, ya no puedes obtener una motosierra.", source, 255, 0, 0)
				end
			end
		end
	end
end
addEventHandler ("onPlayerChat", getRootElement(), onChatFirefighter)]]


function reanimarJugador ( player, commandName, otherPlayer )
    local otro, nombre = exports.players:getFromName ( player, otherPlayer )
	local x, y, z = getElementPosition( player )
	if exports.factions:isPlayerInFaction ( player, 2 ) then
		if player ~= otro then
			if otro then
				if getDistanceBetweenPoints3D( x, y, z, getElementPosition( otro ) ) < 5 then
					if getElementData(otro, "muerto") then
                        -- FASE 1: LIMPIAR TODOS LOS DATOS ASOCIADOS A MUERTE
						-- Cancelar cualquier animación inmediatamente
						setPedAnimation(otro, false)
						removeElementData(otro, "muerto")
						-- Desbloquear controles de armas al reanimar
						desbloquearArmasMuerto(otro)
						removeElementData(otro, "accidente")
						removeElementData(otro, "recogido")
						removeElementData(otro, "MDavisado")
						removeElementData(otro, "reduccNOMD")
						removeElementData(otro, "autoreanimacionTimer")
						
						-- Anular cualquier sistema de arrastre o seguimiento
						siguimientos[otro] = nil
						
						-- Asegurar que el cursor esté oculto
						showCursor(otro, false)
						
						-- FASE 2: ALMACENAR DATOS PARA RESPAWN
						local x, y, z = getElementPosition(otro)
						local rot = getPedRotation(otro)
						local skin = getElementModel(otro)
						local dim = getElementDimension(otro)
						local int = getElementInterior(otro)
						
						-- Guardar armas antes del respawn
						exports.items:guardarArmas(otro, true)
						
                        -- FASE 3: EFECTUAR RESPAWN COMPLETO
                        -- Primero notificar al cliente que ya no está muerto
                        triggerClientEvent(otro, "onClientNoMuerto", otro)
                        
                        -- Respawn real del jugador
                        spawnPlayer(otro, x, y, z, rot, skin, int, dim)
                        
                        -- Configuración de cámara
                        fadeCamera(otro, true)
                        setCameraTarget(otro, otro)
                        setCameraInterior(otro, int)
                        
                        -- Eliminar heridas
                        for i = 3, 9 do
                            removeElementData(otro, "herida"..tostring(i))
                        end
                        
                        -- FASE 4: REINICIAR COMPLETAMENTE TODOS LOS CONTROLES
                        -- A través de evento específico en cliente
                        triggerClientEvent(otro, "onClientMedicRevive", otro)
                        
                        -- FASE 5: ANIMACIÓN Y FEEDBACK
                        exports.factions:giveFactionPresupuesto(2, 1500000)
                        exports.chat:me(player, "intenta reanimar a " .. nombre .. " y lo consigue.")
                                                
                        -- FASE 6: SERIES DE VERIFICACIÓN PROGRESIVAS
                        -- Configuración mínima de salud
                        setTimer(function()
                            if otro and isElement(otro) then
                                -- Resetar estado inmediatamente
                                setElementFrozen(otro, false)
                                setElementData(otro, "congelado", nil)
                                setPedAnimation(otro, false)
                                toggleAllControls(otro, true)
                                setElementHealth(otro, 20)
                                
                                -- Intentar mover ligeramente al jugador para resetear físicas
                                local tx, ty, tz = getElementPosition(otro)
                                setElementPosition(otro, tx + 0.01, ty + 0.01, tz)
                            end
                        end, 500, 1)
                        
                        -- Segunda verificación más completa
                        setTimer(function()
                            if otro and isElement(otro) then
                                -- Asegurar que no hay físicas o controles bloqueados
                                setPedAnimation(otro, false)
                                toggleAllControls(otro, true)
                                setElementFrozen(otro, false)
                                
                                -- Intentar mover al jugador de nuevo
                                local tx, ty, tz = getElementPosition(otro)
                                setElementPosition(otro, tx - 0.01, ty - 0.01, tz)
                                
                                -- Mensaje al jugador
                                outputChatBox("Has sido reanimado. Si no puedes moverte, usa /liberarme", otro, 0, 255, 0)
                            end
                        end, 2000, 1)
                        
                        -- Verificación final
                        setTimer(function()
                            if otro and isElement(otro) then
                                setPedAnimation(otro, false)
                                toggleAllControls(otro, true)
                                
                                -- Última notificación
                                outputChatBox("Si sigues sin poder moverte, usa /liberarme, o pide que reinicien el resource (medico)", otro, 255, 255, 0)
                            end
                        end, 5000, 1)
                        
                        -- Registros
						exports.players:giveMoney(player,0)
                        outputDebugString("El médico "..getPlayerName(player):gsub("_", " ").. " ha reanimado a "..nombre..".")
                        exports.GMCore:addLogMessage("medico", "El médico "..getPlayerName(player):gsub("_", " ").. " ha reanimado a "..nombre.."\n")	
                        outputChatBox("La facción ha ganado 1.500.000 pesos con la reanimación.", player, 0, 255, 0)
                        outputChatBox("Recuerda Cobrar Despues De La Curacion!", player, 0, 255, 0)
					else
						outputChatBox("El jugador no necesita una reanimación.", player, 255, 0, 0)
					end
				else
				    outputChatBox("Estás demasiado lejos del jugador.", player, 255, 0, 0)
				end
			else
				outputChatBox("Jugador no encontrado.", player, 255, 0, 0)
			end
		else
			outputChatBox("No puedes reanimarte a tí mismo.", player, 255, 0, 0)
		end
    end
end
--addCommandHandler("reanimar", reanimarJugador)

function consultarHeridas ( player, commandName, otherPlayer )
	heridas = nil
	if not otherPlayer then
		otro = player
		nombre = getPlayerName(player):gsub("_", " ")
	else
		otro, nombre = exports.players:getFromName ( player, otherPlayer )
	end
	local x, y, z = getElementPosition( player )
	if otro then
		if getDistanceBetweenPoints3D( x, y, z, getElementPosition( otro ) ) < 20 then					
			outputChatBox("~~~~Heridas de: "..tostring(nombre).." ~~~~", player, 255, 255, 255)
			for i = 3, 9 do
				if getElementData(otro, "herida"..tostring(i)) then 
					heridas = true
					if i == 3 then -- Torso 
						outputChatBox("Tiene heridas en el torso.", player, 255, 0, 0)
					elseif i == 4 then -- Trasero
						outputChatBox("Tiene heridas en el trasero.", player, 255, 0, 0)
					elseif i == 5 then -- Brazo izquierdo
						outputChatBox("Tiene heridas en el brazo izquierdo.", player, 255, 0, 0)
					elseif i == 6 then -- Brazo derecho 
						outputChatBox("Tiene heridas en el brazo derecho.", player, 255, 0, 0)
					elseif i == 7 then -- Pierna izquierda
						outputChatBox("Tiene heridas en la pierna izquierda.", player, 255, 0, 0)
					elseif i == 8 then -- Pierna derecha
						outputChatBox("Tiene heridas en la pierna derecha.", player, 255, 0, 0)
					elseif i == 9 then -- Cabeza
						outputChatBox("Tiene heridas en la cabeza.", player, 255, 0, 0)
					end
				end
				i = i+1
			end
			if not heridas then outputChatBox("Este jugador no tiene ninguna herida.", player, 0, 255, 0) end
		end
	else
		outputChatBox ( "Sintaxis: /heridas [jugador]. Pon /heridas para ver tus heridas.", player, 255, 255, 255 )
	end
end
addCommandHandler ( "heridas", consultarHeridas )

siguimientos = {}

function sigueme(arrastrado)
	if siguimientos[arrastrado] == nil then
	else
		if not isElement(arrastrado) then return end
		arrastrador = siguimientos[arrastrado]
		local copx, copy, copz = getElementPosition ( siguimientos[arrastrado] )
		local prisonerx, prisonery, prisonerz = getElementPosition ( arrastrado )
		copangle = ( 360 - math.deg ( math.atan2 ( ( copx - prisonerx ), ( copy - prisonery ) ) ) ) % 360
		setPedRotation ( arrastrado, copangle )
		local dist = getDistanceBetweenPoints2D ( copx, copy, prisonerx, prisonery )	
		if getElementInterior(siguimientos[arrastrado]) ~= getElementInterior(arrastrado) then setElementInterior(arrastrado, getElementInterior(siguimientos[arrastrado])) end
		if getElementDimension(siguimientos[arrastrado]) ~= getElementDimension(arrastrado) then setElementDimension(arrastrado, getElementDimension(siguimientos[arrastrado])) end
		if dist >= 200 then
			local x,y,z = getElementPosition(siguimientos[arrastrado])
			setElementPosition(arrastrado, x, y, z)
		elseif dist >= 9 then
			setPedAnimation(arrastrado, "ped", "sprint_civi")
		elseif dist >= 6 then
			setPedAnimation(arrastrado, "ped", "run_player")
		elseif dist >= 3 then
			setPedAnimation(arrastrado, "ped", "WALK_player")
		else
			setPedAnimation(arrastrado, false)
		end
		if isPedInVehicle ( arrastrador ) then
			car = getPedOccupiedVehicle ( arrastrador )
			for i = 0, getVehicleMaxPassengers( car ) do
			local p = getVehicleOccupant( car, i )
				if not p then
					warpPedIntoVehicle ( arrastrado, car, i )
				end
			end
		else
			if isPedInVehicle ( arrastrado ) then
				removePedFromVehicle ( arrastrado )
			end
		end

		local zombify = setTimer ( sigueme, 750, 1, arrastrado )
	end
end

addCommandHandler("llevarse",
function(player, cmd, other)
	if not player then return end
	if other then
		target, targetName = exports.players:getFromName( player, other )
		if not target then return end
		x1, y1, z1 = getElementPosition ( player )
		x2, y2, z2 = getElementPosition ( target )
		distance = getDistanceBetweenPoints3D ( x1, y1, z1, x2, y2, z2 )	
		if target == player then return end
		if (distance < 2) then
			if not getElementData(target, "muerto") == true then outputChatBox("¡No puedes arrastrar a un jugador sin heridas graves/muerto!", player, 255, 0, 0) return end
			if siguimientos[target] == nil then
				siguimientos[target] = player
				sigueme(target)
				exports.chat:me(player, "recoge del suelo y arrastra a "..targetName)
				outputChatBox("SI NO ROLEAS EL LLEVARLO Y NO VAS DESPACIO SERÁS SANCIONADO.", player, 255, 0, 0)
				showCursor(target, true)
				toggleControl(target, "chatbox", true)
				setElementData(target, "recogido", true)
			else
					siguimientos[target] = nil
					exports.chat:me(player, "deja de arrastrar y suelta a "..targetName)
					showCursor(target, false)
					toggleAllControls(target, true)
					-- Bloquear armas al volver a estado muerto
					bloquearArmasMuerto(target)
					removeElementData(target, "recogido")
					setPedAnimation(target, "CRACK", "crckidle4", -1, true, false, false)
					setElementData(target, "muerto", true)
			end
		else
			outputChatBox("¡Estás muy lejos de este jugador!", player, 255, 0,0)
		end
	else
		outputChatBox("Sintaxis: /llevarse [jugador]. Recuerda que debe de estar gravemente herido o muerto para esto.", player, 255, 255, 255)
	end
end
)

addCommandHandler("llevarsepd",
function(player, cmd, other)
	if not player then return end
	if other then
		target, targetName = exports.players:getFromName( player, other )
		if not target then return end
		x1, y1, z1 = getElementPosition ( player )
		x2, y2, z2 = getElementPosition ( target )
		distance = getDistanceBetweenPoints3D ( x1, y1, z1, x2, y2, z2 )	
		if target == player then return end
		if (distance < 2) then
			if not getElementData(target, "esposado") == true then outputChatBox("¡No puedes arrastrar a un jugador sin que tenga esposas/preso!", player, 255, 0, 0) return end
			if siguimientos[target] == nil then
				siguimientos[target] = player
				sigueme(target)
				exports.chat:me(player, "toma al fugitivo (Nombre:) "..targetName)
				outputChatBox("Si no roleas llevarte al fugitivo podrias ser sancionado", player, 255, 0, 0)
				showCursor(target, true)
				toggleControl(target, "chatbox", true)
				setElementData(target, "recogido", true)
			else
				siguimientos[target] = nil
				exports.chat:me(player, "deja de llevar al fugitivo y lo suelta (Nombre:) "..targetName)
				showCursor(target, false)
				toggleAllControls(target, true)  
				removeElementData(target, "recogido")
			end
		else
			outputChatBox("¡Estás muy lejos de este jugador!", player, 255, 0,0)
		end
	else
		outputChatBox("Sintaxis: /llevarsepd [jugador]. Recuerda que debe de estar preso para esto.", player, 255, 255, 255)
	end
end
)

function anularLlevarse (target)
	siguimientos[target] = nil
	showCursor(target, false)
	toggleAllControls(target, true)  
	removeElementData(target, "recogido")
end

function getN(t)
	local s = 0
	for i,v in pairs(t) do
		if isElement(i) and v == true then
			s = s + 1
		end
	end
	return s
end

function entrarIngresos(player)
	if exports.factions:isPlayerInFaction(player, 2) or getElementData(player, "visita") or getElementData(player, "account:gmduty") then
		local x, y, z = getElementPosition(player)
		local dimension = getElementDimension(player)
		if dimension == 31 and getDistanceBetweenPoints3D(x, y, z, 1861.77, -2623.2, 77,42) <= 5 then
			setElementPosition(player, 1861.96, -2623.47, 77.42)
		end
	else
		outputChatBox("No eres médico y no estás de visita.", player, 255, 0, 0)
	end
end
addCommandHandler("ingresos", entrarIngresos)

function salirIngresos(player)
	if exports.factions:isPlayerInFaction(player,2) or getElementData(player, "visita") or getElementData(player, "account:gmduty") then
		local x, y, z = getElementPosition(player)
		local dimension = getElementDimension(player)
		if dimension == 31 and getDistanceBetweenPoints3D(x, y, z, 1861.77, -2623.2, 77,42) <= 5 then
			setElementPosition(player, 1861.79, -2621.07, 77.42)
		end
	else
		outputChatBox("No eres médico y no estás de visita.", player, 255, 0, 0)
	end
end
addCommandHandler("singresos", salirIngresos)

function darVisita(player, cmd, otherPlayer)
	if exports.factions:isPlayerInFaction(player, 2) then
		local other, name = exports.players:getFromName(player, otherPlayer)
		if other then
			if getElementData(other, "visita") then
				outputChatBox("Has quitado el pase de visita a "..tostring(name)..".", player, 255, 0, 0)
				outputChatBox("El médico "..getPlayerName(player):gsub("_", " ").. " te ha quitado el pase de visita.", other, 255, 0, 0)
				removeElementData(other, "visita")
			else
				outputChatBox("Has dado el pase de visita a "..tostring(name)..".", player, 0, 255, 0)
				outputChatBox("El médico "..getPlayerName(player):gsub("_", " ").. " te ha dado el pase de visita.", other, 0, 255, 0)
				setElementData(other, "visita", true)
			end
		end
	else
		outputChatBox("No eres médico.", player, 255, 0, 0)
	end
end
addCommandHandler("pase", darVisita)

local function getMedicos()
	local p = { }
	for index,value in ipairs(getElementsByType("player")) do 
		if exports.factions:isPlayerInFaction( value, 2 ) then 
			table.insert( p, value )
		end 
	end 
	return p
end


function curameJugador (player)
	if exports.players:isLoggedIn(player) then
		if not isElementInRange(player, 1238.15, 327.64, 19.76, 5) then outputChatBox("(( No estás en el hospital ))", player, 255, 0, 0) return end
		local medicos = getMedicos ()
		if #medicos > 448 then
			outputChatBox("Hay médicos conectados. ¿Por qué no avisas al 112 con tu teléfono móvil?", player, 255, 0, 0)
		else					
			setElementHealth(player, 100)
			outputChatBox("Has sido curado correctamente. Por favor, ROLÉALO!", player, 0, 255, 0)
		end
	end
end
--addCommandHandler("curame", curameJugador)

function refMedicos( player, cmd, aviso )
	if player then
		if isPedDead(player) or getElementData(player, "muerto") == true then outputChatBox("No puedes activar el botón de refuerzos una vez muerto.", player, 255, 0, 0) return end
		if exports.factions:isPlayerInFaction(player, 2) then
			if getElementDimension(player) == 448 then
				x, y, z = getElementPosition(player)					
			else
				x, y, z = exports.interiors:getPos(getElementDimension(player))
			end
			if x and y and z then
				if not getElementData(player, "ref") then
					if not aviso then
						exports.factions:sendMessageToFaction(2, "#7F7FFF(( #FF0000MD#7F7FFF )) "..getPlayerName( player ):gsub( "_", " " ).." pide más recursos en su posición, acuda.",127, 127, 255,true )
					end
					for key, value in ipairs( getElementsByType("player") ) do
						if exports.factions:isPlayerInFaction(value, 2) then
							b = createBlip ( x, y, z, 41, 2, 255, 0, 0, 255, 0, 99999.0, value )
							attachElements( b, player )
							setElementData(b, "mdref", tostring(getPlayerName(player)))
						end
					end
					setElementData(player, "ref", true)
					else
					for key, value in ipairs(getElementsByType("blip")) do
						if getElementData(value, "mdref") == getPlayerName(player) then destroyElement(value) end
					end	
					if not aviso then
						exports.factions:sendMessageToFaction(2, "#7F7FFF(( #FF0000MD#7F7FFF )) "..getPlayerName( player ):gsub( "_", " " ).." ya no necesita más asistencia.",127, 127, 255,true )
					end
					removeElementData(player, "ref")
				end
			end
		end
	end
end
addCommandHandler( "ref", refMedicos )

-- Tiempo de espera para reanimación según EMS en duty (tab:getMedicEnDuty):
-- 0 EMS: 5 min | 1-3 EMS: 6 min | >3 EMS: 7 min
-- A los 20 s restantes, si nadie tomó el llamado → médico NPC hace el proceso de /reanimar.

local NPC_MEDIC_SKIN = 274
local NPC_RCP_MS = 10000
local NPC_TRIGGER_REMAINING = 20
local autoNpcPending = {} -- [player] = { timer, npc }

local function countMedicsOnDuty()
	local count = 0
	local tabRes = getResourceFromName("tab")
	if tabRes and getResourceState(tabRes) == "running" then
		local ok, n = pcall(function()
			return exports["tab"]:getMedicEnDuty()
		end)
		if ok and tonumber(n) then
			return tonumber(n)
		end
	end
	-- Fallback local si tab no está
	for _, jugador in ipairs(getElementsByType("player")) do
		local servicio = getElementData(jugador, "dutyS")
		local idFaccion = getElementData(jugador, "faction:id") or "N/A"
		local esMedico = (idFaccion == 2 or idFaccion == "2")
			or (exports.factions and exports.factions:isPlayerInFaction(jugador, 2))
		if esMedico and servicio then
			count = count + 1
		end
	end
	return count
end

local function getTiempoEsperaReanimarSegundos()
	local count = countMedicsOnDuty()
	-- 0 → 5 min | 1-3 → 6 min | >3 → 7 min
	if count > 3 then
		return 60 * 7
	elseif count >= 1 then
		return 60 * 6
	end
	return 60 * 5
end

local function clearAutoNpcPending(player)
	local data = autoNpcPending[player]
	if not data then return end
	if data.timer and isTimer(data.timer) then
		killTimer(data.timer)
	end
	if data.rcpTimer and isTimer(data.rcpTimer) then
		killTimer(data.rcpTimer)
	end
	if isElement(data.npc) then
		destroyElement(data.npc)
	end
	autoNpcPending[player] = nil
	if isElement(player) then
		removeElementData(player, "medico:autoNpc")
		removeElementData(player, "rcp:visionClear")
	end
end

local function isMdCallTakenByRealMedic(player)
	local res = getResourceFromName("crp_avisos")
	if res and getResourceState(res) == "running" then
		local ok, taken = pcall(function()
			return exports.crp_avisos:isMDCallTaken(player)
		end)
		if ok then
			return taken == true
		end
	end
	return false
end

local function shouldSkipAutoNpc(player)
	if not isElement(player) then return true end
	if getElementData(player, "muerto") ~= true then return true end
	if getElementData(player, "recogido") then return true end
	if getElementData(player, "panelInteractivo:awaitingRcp") then return true end
	if isMdCallTakenByRealMedic(player) then return true end
	-- Solo mundo exterior (dim 0 / int 0)
	if (getElementDimension(player) or 0) ~= 0 then return true end
	if (getElementInterior(player) or 0) ~= 0 then return true end
	return false
end

local function applyReanimarComoUsuario(paciente, medicoNombre)
	if not isElement(paciente) or getElementData(paciente, "muerto") ~= true then
		return false
	end

	setPedAnimation(paciente, false)
	removeElementData(paciente, "muerto")
	desbloquearArmasMuerto(paciente)
	removeElementData(paciente, "accidente")
	removeElementData(paciente, "recogido")
	removeElementData(paciente, "MDavisado")
	removeElementData(paciente, "reduccNOMD")
	removeElementData(paciente, "autoreanimacionTimer")
	removeElementData(paciente, "panelInteractivo:awaitingRcp")
	removeElementData(paciente, "medico:autoNpc")
	removeElementData(paciente, "rcp:visionClear")

	siguimientos[paciente] = nil

	local x, y, z = getElementPosition(paciente)
	local _, _, rot = getElementRotation(paciente)
	local skin = getElementModel(paciente)
	local dim = getElementDimension(paciente)
	local int = getElementInterior(paciente)

	exports.items:guardarArmas(paciente, true)
	triggerClientEvent(paciente, "onClientNoMuerto", paciente)
	spawnPlayer(paciente, x, y, z, rot, skin, int, dim)
	fadeCamera(paciente, true)
	setCameraTarget(paciente, paciente)
	setCameraInterior(paciente, int)

	for i = 3, 9 do
		removeElementData(paciente, "herida" .. tostring(i))
	end

	triggerClientEvent(paciente, "onClientMedicRevive", paciente)

	local nombre = getPlayerName(paciente):gsub("_", " ")
	outputChatBox("Un médico de refuerzo te ha reanimado.", paciente, 0, 255, 0)
	outputDebugString("[medico] NPC reanimó a " .. nombre .. ".")
	if exports.GMCore and exports.GMCore.addLogMessage then
		exports.GMCore:addLogMessage("medico", "Médico NPC reanimó a " .. nombre .. "\n")
	end

	setTimer(function()
		if not isElement(paciente) then return end
		setElementFrozen(paciente, false)
		setElementData(paciente, "congelado", nil)
		setPedAnimation(paciente, false)
		toggleAllControls(paciente, true)
		desbloquearArmasMuerto(paciente)
		setElementHealth(paciente, 20)
		local tx, ty, tz = getElementPosition(paciente)
		setElementPosition(paciente, tx + 0.01, ty + 0.01, tz)
	end, 500, 1)

	setTimer(function()
		if not isElement(paciente) then return end
		setPedAnimation(paciente, false)
		toggleAllControls(paciente, true)
		setElementFrozen(paciente, false)
		desbloquearArmasMuerto(paciente)
		outputChatBox("Has sido reanimado. Si no puedes moverte, usa /liberarme", paciente, 0, 255, 0)
	end, 2000, 1)

	local avisos = getResourceFromName("crp_avisos")
	if avisos and getResourceState(avisos) == "running" then
		pcall(function()
			exports.crp_avisos:cancelMDCallsForClient(paciente)
		end)
	end

	return true
end

local function startAutoNpcMedic(player)
	if shouldSkipAutoNpc(player) then
		clearAutoNpcPending(player)
		return
	end

	-- Evitar doble NPC
	if autoNpcPending[player] and isElement(autoNpcPending[player].npc) then
		return
	end

	setElementData(player, "medico:autoNpc", true, false)
	triggerClientEvent(player, "medico:autoNpcStart", player)

	local px, py, pz = getElementPosition(player)
	local _, _, rz = getElementRotation(player)
	local dim = getElementDimension(player)
	local int = getElementInterior(player)
	local rad = math.rad(rz)
	local mx = px + math.cos(rad) * 1.2
	local my = py + math.sin(rad) * 1.2

	local npc = createPed(NPC_MEDIC_SKIN, mx, my, pz, rz + 180)
	if not isElement(npc) then
		-- Sin ped: reanimar directo
		applyReanimarComoUsuario(player, "Médico NPC")
		clearAutoNpcPending(player)
		return
	end

	setElementDimension(npc, dim)
	setElementInterior(npc, int)
	setElementFrozen(npc, true)
	setPedAnimation(npc, "medic", "cpr", NPC_RCP_MS, true, false, false, false)
	setPedAnimation(player, "crack", "crckdeth2", -1, true, false, false, false)
	setElementData(player, "rcp:visionClear", 0.55, false)

	outputChatBox("Un médico de refuerzo llegó a atenderte (nadie tomó el llamado a tiempo).", player, 100, 200, 255)

	local pending = autoNpcPending[player] or {}
	pending.npc = npc
	pending.rcpTimer = setTimer(function()
		if not isElement(player) then
			if isElement(npc) then destroyElement(npc) end
			autoNpcPending[player] = nil
			return
		end

		-- Si un médico real tomó el llamado durante la RCP, cancelar NPC
		if isMdCallTakenByRealMedic(player) or getElementData(player, "recogido") then
			outputChatBox("Un médico real tomó el llamado; el refuerzo se retira.", player, 255, 200, 80)
			clearAutoNpcPending(player)
			return
		end

		-- Solo reanima en dimension 0 e interior 0
		if (getElementDimension(player) or 0) ~= 0 or (getElementInterior(player) or 0) ~= 0 then
			outputChatBox("El refuerzo solo atiende en el exterior. Espera a un médico o al hospital.", player, 255, 200, 80)
			clearAutoNpcPending(player)
			return
		end

		if getElementData(player, "muerto") == true then
			applyReanimarComoUsuario(player, "Médico NPC")
		end

		if isElement(npc) then
			destroyElement(npc)
		end
		autoNpcPending[player] = nil
		removeElementData(player, "medico:autoNpc")
		removeElementData(player, "rcp:visionClear")
	end, NPC_RCP_MS, 1)

	autoNpcPending[player] = pending
end

local function scheduleAutoNpcMedic(player, totalSeconds)
	clearAutoNpcPending(player)
	if not isElement(player) then return end

	local delayMs = math.max(0, (tonumber(totalSeconds) or 300) - NPC_TRIGGER_REMAINING) * 1000
	local pending = { timer = nil, npc = nil, rcpTimer = nil }
	pending.timer = setTimer(function()
		if not isElement(player) then
			autoNpcPending[player] = nil
			return
		end
		startAutoNpcMedic(player)
	end, delayMs, 1)
	autoNpcPending[player] = pending
end

addEventHandler("onPlayerQuit", root, function()
	clearAutoNpcPending(source)
end)

addEventHandler("onElementDataChange", root, function(dataName)
	if getElementType(source) ~= "player" then return end
	if dataName == "muerto" and getElementData(source, "muerto") ~= true then
		-- Revivió por médico real u otro sistema
		if not getElementData(source, "medico:autoNpc") then
			clearAutoNpcPending(source)
		end
	end
end)

addEvent("medico:getTiempoReanimar", true)
addEventHandler("medico:getTiempoReanimar", root, function()
	local player = client or source
	if not isElement(player) then return end
	if client and client ~= player then return end

	local segundos = getTiempoEsperaReanimarSegundos()
	scheduleAutoNpcMedic(player, segundos)
	triggerClientEvent(player, "medico:tiempoReanimar", player, segundos)
end)

addEvent('vs:eventspawnrevivir', true)
addEventHandler('vs:eventspawnrevivir', root,
	function()
		local otro = client
		if not isElement(otro) then
			otro = source
		end
		if not isElement(otro) then return end
		-- No hospitalizar si un NPC/médico está reanimando
		if getElementData(otro, "medico:autoNpc") then return end
		if getElementData(otro, "muerto") then

			triggerClientEvent(otro, "onClientNoMuerto", otro)
			removeElementData(otro, "muerto")
			removeElementData(otro, "accidente")
			--
			local x, y, z = 1178, -1323.80, 14.1
			local skin = getElementModel( otro )
			--
			exports.items:guardarArmas(otro, true)
			spawnPlayer( otro, x, y, z, math.random(360), skin, 0, 0 )
			fadeCamera( otro, true )
			setCameraTarget( otro, otro )
			--
			for i = 3, 9 do
				removeElementData(otro, "herida"..tostring(i))
			end

			setTimer(setElementHealth, 1000, 1, otro, 20 )

		end
	end
)



local lastBlow = {}
local killNotedAt = {}

local WEAPON_LABELS = {
	[0] = "los puños",
	[1] = "un puño americano",
	[2] = "un palo de golf",
	[3] = "una porra",
	[4] = "un cuchillo",
	[5] = "un bate",
	[6] = "una pala",
	[7] = "un taco de billar",
	[8] = "una katana",
	[9] = "una motosierra",
	[22] = "una Colt 45",
	[23] = "una pistola silenciada",
	[24] = "una Desert Eagle",
	[25] = "una escopeta",
	[26] = "una recortada",
	[27] = "una escopeta de combate",
	[28] = "una Uzi",
	[29] = "una MP5",
	[30] = "un AK-47",
	[31] = "una M4",
	[32] = "una Tec-9",
	[33] = "un rifle",
	[34] = "un francotirador",
	[35] = "un lanzacohetes",
	[36] = "un lanzacohetes teledirigido",
	[37] = "un lanzallamas",
	[38] = "una minigun",
	[41] = "un spray",
	[42] = "un extintor",
	[43] = "una cámara",
	[49] = "un vehículo",
}

local function weaponPhrase(weapon)
	weapon = tonumber(weapon) or 0
	if WEAPON_LABELS[weapon] then
		return WEAPON_LABELS[weapon]
	end
	local name = getWeaponNameFromID(weapon)
	if name and name ~= "" and name ~= "Fist" then
		return name
	end
	return "un arma"
end

local function killerLabel(attacker, victim)
	if isElement(attacker) then
		local kind = getElementType(attacker)
		if kind == "vehicle" then
			attacker = getVehicleOccupant(attacker, 0)
			kind = isElement(attacker) and getElementType(attacker) or ""
		end
		if kind == "player" then
			return (getPlayerName(attacker) or "Desconocido"):gsub("_", " ")
		end
	end
	local stored = getElementData(victim, "muerto:killer")
	if type(stored) == "string" and stored ~= "" then
		return stored:gsub("_", " ")
	end
	return nil
end

local function rememberBlow(victim, attacker, weapon)
	if not isElement(victim) then
		return
	end
	local name = killerLabel(attacker, victim)
	if not name then
		return
	end
	local vx, vy, vz = getElementPosition(victim)
	local dist = 0
	if isElement(attacker) then
		local ax, ay, az = getElementPosition(attacker)
		dist = getDistanceBetweenPoints3D(vx, vy, vz, ax, ay, az) or 0
	end
	lastBlow[victim] = {
		name = name,
		weapon = tonumber(weapon) or 0,
		dist = dist,
		tick = getTickCount(),
	}
end

local function pushKillNotice(victim)
	if not isElement(victim) or getElementType(victim) ~= "player" then
		return
	end
	local now = getTickCount()
	if killNotedAt[victim] and now - killNotedAt[victim] < 8000 then
		return
	end
	local blow = lastBlow[victim]
	local fresh = blow and now - blow.tick < 15000
	local name = (fresh and blow.name) or killerLabel(nil, victim) or "Desconocido"
	if name == "" then
		name = "Desconocido"
	end
	local weapon = fresh and blow.weapon or 0
	local meters = fresh and math.max(1, math.floor((blow.dist or 0) + 0.5)) or nil
	local text = name .. " te mató"
	if meters then
		text = text .. " a " .. meters .. " m"
	end
	text = text .. " con " .. weaponPhrase(weapon) .. "."
	killNotedAt[victim] = now
	local inv = getResourceFromName("crp_inventory")
	if inv and getResourceState(inv) == "running" then
		triggerClientEvent(victim, "crp_inventory:notice", victim, "MUERTE", text)
	end
end

addEventHandler("onPlayerDamage", root, function(attacker, weapon)
	rememberBlow(source, attacker, weapon)
end)

addEventHandler("onPlayerWasted", root, function(_, attacker, weapon)
	rememberBlow(source, attacker, weapon)
	pushKillNotice(source)
end)

addEventHandler("onElementDataChange", root, function(dataName)
	if dataName ~= "muerto" or getElementType(source) ~= "player" then
		return
	end
	if getElementData(source, "muerto") == true then
		local blow = lastBlow[source]
		if blow and getTickCount() - (blow.tick or 0) < 15000 then
			pushKillNotice(source)
		end
	end
end)

addEventHandler("onPlayerQuit", root, function()
	lastBlow[source] = nil
	killNotedAt[source] = nil
end)

addEventHandler("onCharacterLogin", root, function()
    local player = source
    if isElement(player) then
        local vida = getElementHealth(player)
        if vida <= 2 then
            setElementData(player, "muerto", true)
            -- Bloquear armas al iniciar sesión si está muerto
            bloquearArmasMuerto(player)
            outputChatBox("Estás marcado como MUERTO al iniciar sesión.", player, 255, 0, 0)
        else
            setElementData(player, "muerto", false)
            -- Asegurar controles desbloqueados si está vivo
            desbloquearArmasMuerto(player)
            outputChatBox("Estás vivo al iniciar sesión.", player, 0, 255, 0)
        end
    end
end)


