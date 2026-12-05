

local zonaPoliciaArmeria = createMarker(1571.7783203125, 1323.97265625, 10.965624809265- 0.5, "cylinder", 5, 255, 255, 0, 0)
setElementInterior(zonaPoliciaArmeria, 18)
setElementDimension(zonaPoliciaArmeria, 9)


-- Abrir panel al ejecutar el comando
function abrirPanelPolicia(player)
    if exports.players:isLoggedIn(player) then
        if exports.factions:isPlayerInFaction(player, 1) then
            if isElementWithinMarker(player, zonaPoliciaArmeria) then
                local characterID = exports.players:getCharacterID(player)
                local result = exports.sql:query_assoc_single( "SELECT factionRank FROM character_to_factions WHERE factionID = 1 AND characterID = " .. exports.players:getCharacterID(player))
				local rangoPolicia = result.factionRank
                if rangoPolicia then
                    setElementData(player, "policia:FaccionRango", tonumber(rangoPolicia))
                end
                triggerClientEvent(player, "policia:abrirPanelArmeria", player)
            else
                outputChatBox("Estás demasiado lejos de la comisaría.", player, 255, 0, 0)
            end
        end
    end
end
addCommandHandler("armeria", abrirPanelPolicia)

local antiSpamGuardarArmas = {}
-- Evento guardar todas las armas
function guardarTodasArmas(player)
    if isTimer(antiSpamGuardarArmas[player]) then
        cancelEvent()
    else
        antiSpamGuardarArmas[player] = setTimer(function(player) antiSpamGuardarArmas[player] = nil end, 1000, 1, player)
        if exports.factions:isPlayerInFaction(player, 1) then
            if isElementWithinMarker(player, zonaPoliciaArmeria) then
                for i=0,9 do
                    local wep = getPedWeapon(player, i)
                    if wep and wep ~= 0 and not getElementData(player, "policia:TieneArmas") then
                        setElementData(player, "policia:TieneArmas", true)
                    end
                end
                if getElementData(player, "policia:TieneArmas") then
                    outputChatBox("#59A7FF[PFA] #FFFFFFHas guardado todas #FFFF52tus armas #FFFFFFen la armería policial.", player, 255, 255, 255, true)
                    takeAllWeapons(player)
                    removeElementData(player, "policia:TieneArmas")
                    triggerEvent("destroyWepObjects", source)
                else
                    outputChatBox("#59A7FF[PFA] #FFFFFFNo tienes ningún #FFFF52arma #FFFFFFpara guardar.", player, 255, 255, 255, true)
                end
            else
                outputChatBox("Estás demasiado lejos de la comisaría.", player, 255, 0, 0)
            end
        end
    end
end
addEvent("policia:GuardarTodasLasArmas", true)
addEventHandler("policia:GuardarTodasLasArmas", root, guardarTodasArmas)


local antiSpamRetirarArma = {}
-- Evento poner ropa policia
function armeriaSacarArma(player, idarma, nombreArma)
	if idarma then
        if isTimer(antiSpamRetirarArma[player]) then
            cancelEvent()
        else
            antiSpamRetirarArma[player] = setTimer(function(player) antiSpamRetirarArma[player] = nil end, 1000, 1, player)
            if idarma and nombreArma then
                local isChaleco = false
                local balasSacada = 0

                if tonumber(idarma) == 3 then
                    balasSacada = 1
                    --giveWeapon(player, tonumber(idarma))
                elseif tonumber(idarma) == 24 then
                    balasSacada = 21
                    --giveWeapon(player, tonumber(idarma), 21)
                elseif tonumber(idarma) == 25 then
                    balasSacada = 12
                    --giveWeapon(player, tonumber(idarma), 12)
                elseif tonumber(idarma) == 29 then
                    balasSacada = 120
                    --giveWeapon(player, tonumber(idarma), 120)
                elseif tonumber(idarma) == 31 then
                    balasSacada = 120
                    --giveWeapon(player, tonumber(idarma), 120)
                elseif tonumber(idarma) == 17 then
                    balasSacada = 5
                    --giveWeapon(player, tonumber(idarma), 5)
                elseif tonumber(idarma) == 34 then
                    balasSacada = 10
                    --giveWeapon(player, tonumber(idarma), 10)
                elseif tonumber(idarma) == 65 then
                    isChaleco = true
                end

                if (isChaleco == true) then
                    setPedArmor(player, 100)
                else
                    giveWeapon(player, tonumber(idarma), balasSacada)
                end
 
                outputChatBox("#59A7FF[PFA] #FFFFFFHas retirado un/a #FFFF52"..tostring(nombreArma).." #FFFFFFde la armería.", player, 255, 255, 255, true)
            

                local dia = obtenerFecha()

                enviarLogDiscordArmeria("["..dia.."]\n\nEl oficial "..tostring(getPlayerName(player)).." ha retirado un/a "..tostring(nombreArma).." con "..tostring(balasSacada).." balas de la armería policial.")
            end
        end
    end
end
--addEvent("policia:ArmeriaSacarArma", true)
--addEventHandler("policia:ArmeriaSacarArma", root, armeriaSacarArma)

-- Funcion fecha
function obtenerFecha ()
	local time = getRealTime()
	local hours = time.hour
	local minutes = time.minute
	local seconds = time.second
      local monthday = time.monthday
	local month = time.month
	local year = time.year
      local formattedTime = string.format("%04d-%02d-%02d %02d:%02d:%02d", year + 1900, month + 1, monthday, hours, minutes, seconds)
	return formattedTime
end