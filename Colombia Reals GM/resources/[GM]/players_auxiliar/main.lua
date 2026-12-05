--[[
Copyright (c) 2019 MTA: Paradise y DownTown RolePlay

This program is free software; you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation; either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program. If not, see <http://www.gnu.org/licenses/>.
]]

function pagarJugador(player, otherPlayer, amount)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end

	amount = tonumber(amount)
	if not amount or math.ceil(amount) ~= amount or amount <= 0 then
		outputChatBox("Cantidad inválida.", player, 255, 0, 0)
		return false
	end

	local other, name
	if isElement(otherPlayer) then
		other = otherPlayer
		if getElementType(other) ~= "player" then
			outputChatBox("Jugador inválido.", player, 255, 0, 0)
			return false
		end
		name = getPlayerName(other):gsub("_", " ")
	else
		if not otherPlayer then
			outputChatBox("Jugador inválido.", player, 255, 0, 0)
			return false
		end
		other, name = exports.players:getFromName(player, tostring(otherPlayer))
		if not other then
			return false
		end
	end

	if player == other then
		outputChatBox("No puedes pagarte a ti mismo.", player, 255, 0, 0)
		return false
	end

	local x, y, z = getElementPosition(player)
	if getDistanceBetweenPoints3D(x, y, z, getElementPosition(other)) >= 5 then
		outputChatBox("Estas demasiado lejos de " .. name .. ".", player, 255, 0, 0)
		return false
	end

	local sql = exports.sql:query_assoc_single("SELECT DATE(created) AS fecha1 FROM `characters` WHERE characterID = "..exports.players:getCharacterID(player))
	local sql2 = exports.sql:query_assoc_single("SELECT CURRENT_DATE AS fecha2")
	local sql3 = exports.sql:query_assoc_single("SELECT DATEDIFF('"..tostring(sql2.fecha2).."','"..tostring(sql.fecha1).."') AS diferencia")
	if not sql3 then
		outputChatBox("Se ha producido un error grave.", player, 255, 0, 0)
		return false
	end

	if tonumber(sql3.diferencia) < 5 then
		outputChatBox("Hola, nuevo. Si te acaban de estafar, usa F1 y abre incidencia para que te devolvamos tu dinero.", player, 0, 255, 0)
		outputChatBox("Has recibido un pago de un nuevo. Si le has estafado, DEVUELVELO O SERÁS BANEADO PERMANENTEMENTE.", other, 255, 0, 0)
	end

	if not exports.players:takeMoney(player, amount) then
		return false
	end

	if not getElementData(other, "mecaduty") == true then
		exports.players:giveMoney(other, amount)
		exports.chat:me(player, "saca unos billetes y se los da a " .. name .. ".")
		setPedAnimation(player, "DEALER", "shop_pay", 3000, false, false, false)
		outputChatBox("Has dado a " .. name .. " $" .. amount .. ".", player, 0, 255, 0)
		outputChatBox(getPlayerName(player):gsub("_", " ") .. " te ha dado $" .. amount .. ".", other, 0, 255, 0)

		local nombre1 = getPlayerName(player):gsub("_", " ")
		local nombre2 = getPlayerName(other):gsub("_", " ")
		local mensaje = "💸 El jugador **" .. nombre1 .. "** pagó **$" .. amount .. "** a **" .. nombre2 .. "**."
		sendToDiscord(mensaje, "💸 Transferencia de dinero (/pagar)")
		return true
	else
		outputChatBox("Para pagar servicios del taller te debe facturar el mecánico", player, 255, 0, 0)
		outputChatBox("Debes cobrarle usando /facturar.", other, 255, 0, 0)
		exports.players:giveMoney(player, amount)
		return false
	end
end

addCommandHandler("pagar",
	function(player, commandName, otherPlayer, amount)
		local amountNumber = tonumber(amount)
		if otherPlayer and amountNumber and math.ceil(amountNumber) == amountNumber and amountNumber > 0 then
			pagarJugador(player, otherPlayer, amountNumber)
		else
			outputChatBox("Syntax: /" .. commandName .. " [jugador] [cantidad]", player, 255, 255, 255)
		end
	end
)


-- PCU -- 

function aceptarPCU ( player )
	if client then player = client end
	if player then
		IDa = getElementData(player, "data.userid")
		IDa = tonumber(IDa)
		if not IDa then return end
		exports.sql:query_free( "UPDATE wcf1_user SET activationCode = 0 WHERE activationCode = 1 AND userID = " .. IDa )
        --redirectPlayer(player,"",0)
	end
end
addEvent( "onPCUAceptada", true )
addEventHandler( "onPCUAceptada", getRootElement(), aceptarPCU )

function rechazarPCU ( player )
	if client then player = client end
	if player then
		kickPlayer(player, "Servicio Test", "Test fallido, visita fc-mta.com y conéctate para inténtarlo de nuevo.")
	end
end
addEvent( "onPCURechazada", true )
addEventHandler( "onPCURechazada", getRootElement(), rechazarPCU )

-- PCU --

function conectarse ()
setElementData ( source, "data.intentos", 0 )
end
addEventHandler ( "onPlayerJoin", root, conectarse )

local function getStaff( duty )
	local t = { }
	for key, value in ipairs( getElementsByType( "player" ) ) do
		if hasObjectPermissionTo( value, "command.modchat", false ) then
			if not duty or exports.players:getOption( value, "staffduty" ) or exports.players:getOption( value, "helpduty" ) or getElementData(value, "pm") == true then
				t[ #t + 1 ] = value
			end
		end
	end
	return t
end

local function staffMessage( message )
	for key, value in ipairs( getStaff( true ) ) do
		outputChatBox( message, value, 255, 127, 127 )
	end
end

function asignaruserID ()
	setElementData(source, "operador", 2)
	setElementData(source, "data.userid", exports.players:getUserID(source))
	local sql = exports.sql:query_assoc_single("SELECT tjail FROM wcf1_user WHERE userID = "..exports.players:getUserID(source))
	if sql.tjail and sql.tjail > 0 then
		setElementData(source, "tjail", sql.tjail)
	end
	removeElementData(source, "wid")
	for i,wep in ipairs(getPedWeapons(source)) do
		if wep and wep ~= 0 then
			setElementData(source, "wid", true)
		end
	end
	setElementData(source, "pm", true)
	local x, y, z = getElementPosition(source)
	if getElementDimension(source) == 0 then
		setElementPosition(source, x, y, z+2)
	end
	if getElementData(source, "bs") then -- Usuario de BS detectado.
		exports.sql:query_free("UPDATE wcf1_user SET bs = bs + 1 WHERE userID = "..exports.players:getUserID(source))
	end
	local userID = exports.players:getUserID(source)
	local charID = exports.players:getCharacterID(source)
	local sql = exports.sql:query_assoc_single("SELECT edad, genero FROM characters WHERE characterID = " .. charID)
	setPlayerBlurLevel(source, 0)
	if sql.edad == 0 or sql.genero == 0 then
		outputChatBox("¡ALERTA! Su PJ no tiene definido género ni edad.", source, 0, 255, 0)
		outputChatBox("Hemos dado el aviso a un staff de servicio para que lo solucione ;)", source, 0, 255, 0)
		staffMessage("ATENCIÓN: ["..getElementData(source, "playerid").."] "..getPlayerName(source):gsub("_", " ").. " no tiene género ni edad. Use /genero y /edad")
	end
end
addEventHandler ( "onCharacterLogin", root, asignaruserID )

-- Sed / hambre: ajuste central (players_auxiliar es el único timer automático)
local NEEDS_TICK_MS = 300000   -- cada 5 minutos
local NEEDS_DROP_MIN = 1       -- % que baja por tick (sed y hambre por separado)
local NEEDS_DROP_MAX = 1

local function writeNeedPair(player, primary, secondary, value)
	value = math.max(0, math.min(100, math.floor(value + 0.5)))
	setElementData(player, primary, value)
	setElementData(player, secondary, value)
	return value
end

-- Desmayo por hambre/sed: no matar (evita cámara/vuelo al cielo); tele a Pizza.
local PIZZA_SPAWN = { x = 2096.9541015625, y = -1807.244140625, z = 13.553047180176 }

local function aplicarDesmayoPorHambre(player, motivo)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	if getElementData(player, "desmayoPorHambre") then
		return false
	end
	if getElementData(player, "muerto") or isPedDead(player) then
		return false
	end

	setElementData(player, "desmayoPorHambre", true)

	if isPedInVehicle(player) then
		removePedFromVehicle(player)
	end

	setElementVelocity(player, 0, 0, 0)
	setElementInterior(player, 0)
	setElementDimension(player, 0)
	setElementPosition(player, PIZZA_SPAWN.x, PIZZA_SPAWN.y, PIZZA_SPAWN.z)
	setElementFrozen(player, true)
	setPedAnimation(player, "crack", "crckidle4", -1, true, false, false, true)

	local hp = getElementHealth(player)
	if hp < 5 or hp > 25 then
		setElementHealth(player, 20)
	end

	if motivo == "sed" then
		outputChatBox("Te has desmayado de sed. Te llevaron a Pizza; un médico debe aplicarte suero.", player, 255, 255, 0)
	else
		outputChatBox("Te has desmayado de hambre. Te llevaron a Pizza; un médico debe aplicarte suero.", player, 255, 255, 0)
	end

	triggerClientEvent(player, "desmayoPorHambre:empezarSecuencia", player)
	return true
end

-- Si aún mueren por hambre/sed, no dejar el vuelo al cielo: revivir en Pizza desmayado
addEventHandler("onPlayerWasted", root, function()
	local player = source
	if not exports.players:isLoggedIn(player) then
		return
	end
	local sed = tonumber(getElementData(player, "sed")) or tonumber(getElementData(player, "sede")) or 100
	local hambre = tonumber(getElementData(player, "hambre")) or tonumber(getElementData(player, "hunger")) or 100
	if sed > 0 and hambre > 0 then
		return
	end
	if getElementData(player, "desmayoPorHambre") then
		return
	end

	setTimer(function(p)
		if not isElement(p) then
			return
		end
		local skin = getElementModel(p)
		spawnPlayer(p, PIZZA_SPAWN.x, PIZZA_SPAWN.y, PIZZA_SPAWN.z, 0, skin, 0, 0)
		setCameraTarget(p, p)
		setElementHealth(p, 20)
		setElementData(p, "desmayoPorHambre", true)
		removeElementData(p, "muerto")
		setElementFrozen(p, true)
		setPedAnimation(p, "crack", "crckidle4", -1, true, false, false, true)
		outputChatBox("Te desmayaste por hambre/sed. Estás en Pizza; un médico debe aplicarte suero.", p, 255, 255, 0)
	end, 50, 1, player)
end)

function BarrasUpdate2()
	for key, value in ipairs( getElementsByType( "player" ) ) do
		if not exports.players:isLoggedIn(value) or getElementData(value, "ajail") or getElementData(value, "tjail") then
			-- Skip: no logueado o en jail
		elseif getElementData(value, "desmayoPorHambre") or getElementData(value, "muerto") then
			-- Skip: ya desmayado/muerto
		elseif getElementData(value, "account:gmduty") or exports.players:getOption(value, "staffduty") then
			-- Skip: staff en servicio (/staffduty o gmduty)
		else
			-- Flag legado: si quedara, no debe bloquear el descenso
			if getElementData(value, "crp_hud_pro:needs") ~= nil then
				removeElementData(value, "crp_hud_pro:needs")
			end

			local drop = math.random(NEEDS_DROP_MIN, NEEDS_DROP_MAX)
			local sed = tonumber(getElementData(value, "sed")) or tonumber(getElementData(value, "sede")) or 100
			local hambre = tonumber(getElementData(value, "hambre")) or tonumber(getElementData(value, "hunger")) or 100
			local desmayado = false

			if sed <= 0 then
				aplicarDesmayoPorHambre(value, "sed")
				desmayado = true
			else
				writeNeedPair(value, "sed", "sede", sed - drop)
			end

			if not desmayado and hambre <= 0 then
				aplicarDesmayoPorHambre(value, "hambre")
				desmayado = true
			elseif not desmayado then
				writeNeedPair(value, "hambre", "hunger", hambre - drop)
			end

			if not desmayado then
				local cansancio = tonumber(getElementData(value, "cansancio")) or 100
				setElementData(value, "cansancio", math.max(0, cansancio - math.random(1, 3)))
			end
		end
	end
end
-- Cada NEEDS_TICK_MS baja NEEDS_DROP_MIN–MAX % de sed y hambre (~8 h de 100 a 0 con valores actuales).
setTimer(BarrasUpdate2, NEEDS_TICK_MS, 0)

addEventHandler("onResourceStart", resourceRoot, function()
	for _, player in ipairs(getElementsByType("player")) do
		if getElementData(player, "crp_hud_pro:needs") then
			removeElementData(player, "crp_hud_pro:needs")
		end
	end
end)

--[[addEventHandler( "onPlayerDamage", root, Headshot
	function( attacker, weapon, bodypart, loss )
		if attacker then
			if bodypart == 9 and weapon >= 22 and weapon <= 38 and not getElementData(attacker, "tazerOn") and not getElementData(attacker, "gomaOn") then
				setPedHeadless( source, true )
				killPed( source, attacker, weapon, bodypart )
			end
		end
	end
)]]

addEventHandler( "onPlayerSpawn", root,
	function( )
		if isPedHeadless( source ) then
			setPedHeadless( source, false )
		end
	end
)

function syncTime() -- Hora del server UTC. Sin variacion horaria.
	-- tiempo (s_weather_system) es la fuente de verdad del reloj in-game
	local tiempoRes = getResourceFromName("tiempo")
	if tiempoRes and getResourceState(tiempoRes) == "running" then
		return
	end

    local realTime = getRealTime ( )
    local hour = realTime.hour - 5 
    local minute = realTime.minute
    setMinuteDuration ( 60000 )

    if hour < 0 then
    	hour = 24 - hour
    end

	if hour == 24 then
		setTime( 0 , minute )
	else
		setTime( hour , minute )
	end
end
setTimer ( syncTime, 60000, 0 ) 

function SyncTime2()
	setTimer ( syncTime, 2000, 1 )
end
addEventHandler ( "onResourceStart", getRootElement(), SyncTime2 )

function getPedWeapons(ped) 
	local playerWeapons = {}
	if ped and isElement(ped) and getElementType(ped) == "ped" or getElementType(ped) == "player" then
		for i=2,9 do
			local wep = getPedWeapon(ped,i)
			if wep and wep ~= 0 then
				table.insert(playerWeapons,wep)
			end
		end
	else
		return false
	end
	return playerWeapons
end

function verYo (thePlayer)
	outputChatBox("Usa /eyo [Nuevo /yo] para editar la descripción física de tu PJ.", thePlayer, 0, 255, 0)
	outputChatBox("/yo actual: "..getElementData(thePlayer, "yo"), thePlayer, 0, 255, 0)
end
addCommandHandler ( "yo", verYo )

function modificarYo(thePlayer, command, ...)
	if ( ... ) then
		if exports.GMCore:getNivel(exports.players:getCharacterID(thePlayer)) < 2 then outputChatBox("Necesitas nivel 2 para utilizar /eyo. Usa /objetivos.", thePlayer, 255, 0, 0) return end
		local yo = table.concat( {...}, " " )
        setElementData ( thePlayer, "yo", yo )
		local sql, error = exports.sql:query_free("UPDATE characters SET yo = '%s' WHERE characterID = "..exports.players:getCharacterID(thePlayer), tostring(yo))
		if sql and not error then
			outputChatBox("/yo actualizado: "..tostring(yo), thePlayer, 0, 255, 0)
			local nivel = exports.GMCore:getNivel(exports.players:getCharacterID(thePlayer))
			if nivel == 2 and not exports.GMCore:isObjetivoCompletado(18, exports.players:getCharacterID(thePlayer)) then
				exports.GMCore:addObjetivo(18, exports.players:getCharacterID(thePlayer), thePlayer)
			end
		else
			outputDebugString(error)
		end
	else
		outputChatBox("Sintaxis: /eyo [Nuevo /yo, descripción física de tu PJ]", thePlayer, 255, 255, 255)
	end	
end
addCommandHandler ( "eyo", modificarYo )

addEventHandler( "onPlayerNetworkStatus", root,
	function( status, ticks )
		if status == 1 then
			if ticks > 3000 then
				outputChatBox("Hemos detectado un problema con tu conexión. Por favor, revísala.", source, 255, 0, 0)
			end
		end
	end
)

--------- Sistema de Gordura ---------------------------------------------------------------------------
function gestionarPeso(gordura,peso)
	if not isElement(client) or client ~= source then
		return
	end
	gordura, peso = tonumber(gordura), tonumber(peso)
	if not gordura or not peso then
		return
	end
	if gordura < 0 or gordura > 1000 or peso < 0 or peso > 1000 then
		return
	end
	setPedStat(source, gordura, peso)
	-- Hacer que estas stats se guarden vía SQL en cuanto esta función se llame.
end
addEvent("onGestionarPeso",true) 
addEventHandler("onGestionarPeso",root,gestionarPeso)
---------------------------------------------------------------------------------------------------------

local commandSpam = {}

addEventHandler("onPlayerCommand", root,
	function(cmd)
		if getElementData(source, "muTemp") then
			cancelEvent()
			outputChatBox("Sigues muteado, y no puedes usar este comando.", source, 255, 0, 0)
			return
		end
		if (not commandSpam[source]) then
			commandSpam[source] = 1
		elseif (commandSpam[source] >= 4) and (commandSpam[source] < 8)then
			cancelEvent()
			outputChatBox("Para de hacer flood o serás muteado.", source, 255, 0, 0)
			commandSpam[source] = commandSpam[source]+1
		elseif (commandSpam[source] >= 8) then
			cancelEvent()
			commandSpam[source] = nil
			setElementData(source, "muTemp", true)
			outputChatBox("Has sido muteado durante 15 segundos por flood.", source, 255, 0, 0)
			outputChatBox("Se te notificará cuando puedas volver a usar comandos.", source, 255, 255, 255)
			setTimer(function(source)
				removeElementData(source, "muTemp")
				outputChatBox("Ya puedes volver a hablar. ¡No hagas flood de nuevo!", source, 0, 255, 0)
				end, 15000, 1, source)
		else
			commandSpam[source] = commandSpam[source]+1
		end
	end
)
setTimer(function() commandSpam = {} end, 1000, 0)

function sendToDiscord(mensaje, titulo)
    local webhook = "https://discord.com/api/webhooks/1390420089710575829/vGGAZb74oUF4kxs4svGKqyTh5-46GXCAZgoqFCgQTmO8NTBwBjyPntsJDNrgFJIspUro"
    local json = [[
    {
        "username": "SISTEMA DE LOGS BY DIDIER",
        "embeds": [
            {
                "title": "]] .. (titulo or "Comando de staff") .. [[",
                "description": "]] .. mensaje .. [[",
                "color": 16753920
            }
        ]
    }]]

    fetchRemote(webhook, {
        method = "POST",
        headers = {
            ["Content-Type"] = "application/json"
        },
        postData = json
    },
    function(responseData, errnoOrInfo)
        -- MTA nuevo: 2o arg = tabla info { success, statusCode, ... }
        -- MTA viejo: 2o arg = numero errno
        local ok = false
        local detail = ""

        if type(errnoOrInfo) == "table" then
            local code = tonumber(errnoOrInfo.statusCode)
            ok = errnoOrInfo.success == true or code == 204 or code == 200
            detail = tostring(errnoOrInfo.statusCode or errnoOrInfo.error or "desconocido")
        else
            ok = tonumber(errnoOrInfo) == 0
            detail = tostring(errnoOrInfo)
        end

        if not ok then
            outputDebugString("Error al enviar a Discord (HTTP/errno: " .. detail .. ")", 2)
        end
    end)
end