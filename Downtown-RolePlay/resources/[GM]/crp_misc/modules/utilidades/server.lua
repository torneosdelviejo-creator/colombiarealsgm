--radio Didier

local EMISOR_SERIAL = "209F71150ABE689160BF003FBBA22433"
local STREAM_URL = "http://s1.free-shoutcast.com:18110/"

local radioOn = false

addCommandHandler("emitir", function(player, _, arg)
    if getPlayerSerial(player) ~= EMISOR_SERIAL then
        outputChatBox("No tienes permiso para emitir.", player, 255, 0, 0)
        return
    end

    if arg == "off" then
        radioOn = false
        triggerClientEvent(root, "radio:updateState", root, false)
        outputChatBox("[Radio] EmisiÃ³n finalizada.", root, 255, 100, 100)
        return
    end

    radioOn = true
    triggerClientEvent(root, "radio:updateState", root, true)
    outputChatBox("[Radio] La emisora estÃ¡ EN VIVO.", root, 100, 255, 100)
end)

addEventHandler("onPlayerJoin", root, function()
    triggerClientEvent(source, "radio:updateState", source, radioOn)
end)

addEventHandler("onPlayerQuit", root, function()
    if getPlayerSerial(source) == EMISOR_SERIAL then
        radioOn = false
        triggerClientEvent(root, "radio:updateState", root, false)
        outputChatBox("[Radio] EmisiÃ³n finalizada (emisor desconectado).", root, 255, 100, 100)
    end
end)

addEvent("radio:requestURL", true)
addEventHandler("radio:requestURL", root, function()
    triggerClientEvent(client, "radio:receiveURL", client, STREAM_URL)
end)


---- c4




-- 📦 Buscar slot del C4
function getC4Slot(player)
    local items = getElementsByType("item", player)
    for _, item in ipairs(items) do
        if getElementData(item, "id") == 100 and getElementData(item, "value") == 1 then
            return getElementData(item, "slot")
        end
    end
    return false
end


-- 🔒 Anticheat: permitir solo explosiones de C4
addEventHandler("onExplosion", root, function(x, y, z, theType, attacker)
    -- ✅ Permitir si fue marcada como explosión del C4
    if getElementData(resourceRoot, "C4_ExplosionAllowed") then
        outputDebugString("[C4] 💣 Explosión del sistema C4 permitida.")
        return
    end

    -- 🚫 Bloquear todas las demás explosiones
    cancelEvent()

    local tipoTexto = tostring(theType)
    if attacker and isElement(attacker) and getElementType(attacker) == "player" then
        outputDebugString("[ANTICHEAT] 🚫 Jugador " .. getPlayerName(attacker) .. " intentó crear una explosión no autorizada (tipo " .. tipoTexto .. ")")
        outputChatBox("⚠️ No puedes generar explosiones sin un C4.", attacker, 255, 80, 80)
    else
        outputDebugString("[ANTICHEAT] 🚫 Explosión bloqueada sin atacante (tipo " .. tipoTexto .. ")")
    end
end)

--- Contar

countdRunning = false
function conteoTick(thePlayer)
	if remaining == 0 then
		killTimer(conteoTimer)
		playSoundFrontEnd(root, 45)
		outputChatBox("GO GO GO!",root,0,188,0)
		countdRunning = false
	else
		playSoundFrontEnd(root, 44)
		local factorGreen= 255/(countdStart-1)
		local resultadoGreen = factorGreen*remaining-factorGreen
		local factorSpaces = 12/(countdStart-1)
		local resultSpaces = math.floor(factorSpaces*remaining-factorSpaces)
		local remainingStr = ""
		for i=0,resultSpaces do
			remainingStr = remainingStr .. " "
		end
		remainingStr = remainingStr .. remaining
		outputChatBox(remainingStr,root,255,resultadoGreen,0)
		remaining = remaining - 1
	end
end
addCommandHandler("contar", function(thePlayer,cmd,startArg)
--addCommandHandler("countd", function(thePlayer,cmd,startArg)
--addCommandHandler("countdown", function(thePlayer,cmd,startArg)
--addCommandHandler("conteo", function(thePlayer,cmd,startArg)
	if countdRunning then
		outputChatBox("Ya hay una cuenta regresiva actualmente", thePlayer)
		return
	else
		if startArg and tonumber(startArg) then
			countdStart = tonumber(startArg)
		else
			countdStart = 3
		end
		if countdStart ~= 3 and countdStart ~= 4 then
			outputChatBox("Sólo disponible: 3 a 4", thePlayer, 255,0,0)
			return
		end
		remaining = countdStart
		outputChatBox(getPlayerName(thePlayer).." #FF8C00Comenzó la cuenta regresiva",root, 255,255,255 ,true)
		conteoTick(thePlayer)
		conteoTimer = setTimer(conteoTick,1000,0,thePlayer)
		countdRunning = true
	end
end)

-- avisartaxi

-- 
local _getPlayerName = getPlayerName
local getPlayerName = function( x ) return _getPlayerName( x ):gsub( "_", " " ) end

--
-- /duty

local avisarCooldown = {} -- ⏳ tabla para controlar cooldowns individuales

function avisarPolicia(player)
    local playerName = getPlayerName(player)
    local tick = getTickCount()

    -- ⏳ Verificar cooldown (2 minutos)
    if avisarCooldown[player] and tick - avisarCooldown[player] < 120000 then
        local tiempoRestante = math.ceil((120000 - (tick - avisarCooldown[player])) / 1000)
        outputChatBox("Debes esperar " .. tiempoRestante .. " segundos para volver a usar este comando.", player, 255, 100, 100)
        return
    end

    -- 📍 Obtener posición actual o posición del interior
    local x, y, z
    if getElementDimension(player) == 0 then
        x, y, z = getElementPosition(player)
    else
        x, y, z = exports.interiors:getPos(getElementDimension(player))
    end

    local blipX, blipY, blipZ = x, y, z -- Guardar posición exacta para el blip

    -- 📢 Avisar solo a los MECÁNICOS en servicio
    local avisoEnviado = false
    for _, v in ipairs(getElementsByType("player")) do
        if exports.factions:isPlayerInFaction(v, 19) then
            -- Crear blip solo para mecánicos en servicio
            exports.factions:createFactionBlip2(blipX, blipY, blipZ, 19)

            -- Enviar mensaje e hint
            outputChatBox("((/avisartaxi " .. playerName .. ")) Camello - Situación: ¡Se requiere urgentemente al taxi en el lugar!", v, 130, 1, 130)
            triggerClientEvent(v, "gui:hint", v, "Taxis", "Situación:  ¡Se requiere urgentemente al taxi en el lugar!")
            avisoEnviado = true
        end
    end

    if avisoEnviado then
        outputChatBox("Se ha dado el aviso correctamente al taxi en servicio.", player, 1, 200, 1)
    else
        outputChatBox("No hay taxi en servicio para recibir el aviso.", player, 255, 100, 100)
    end

    -- 🔒 Registrar cooldown
    avisarCooldown[player] = tick
end

addCommandHandler("avisartaxi", avisarPolicia)

-- AK-47: precisión/recoil → crp_tactical_recoil (no forzar accuracy=1.0 aquí)
