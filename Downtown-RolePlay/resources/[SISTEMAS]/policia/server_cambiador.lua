
local zonaPolicia = createMarker(269.322265625, 119.6630859375, 1004.6171875 - 0.5, "cylinder", 5, 255, 255, 0, 0)
setElementInterior(zonaPolicia, 10)
setElementDimension(zonaPolicia, 1)


-- Abrir panel al ejecutar el comando
function abrirPanelPolicia(player)
    if exports.players:isLoggedIn(player) then
        if exports.factions:isPlayerInFaction(player, 1) then
            if isElementWithinMarker(player, zonaPolicia) then
                local characterID = exports.players:getCharacterID(player)
                local result = exports.sql:query_assoc_single( "SELECT factionRank FROM character_to_factions WHERE factionID = 1 AND characterID = " .. exports.players:getCharacterID(player))
                local result2 = exports.sql:query_assoc_single( "SELECT genero FROM characters WHERE characterID = " .. exports.players:getCharacterID(player))
                local genero = result2.genero
				local rangoPolicia = result.factionRank
                if rangoPolicia then
                    setElementData(player, "policia:FaccionRango", tonumber(rangoPolicia))
                end
                if genero then
                    if tonumber(genero) == 1 then
                        setElementData(player, "policia:FaccionGenero", 1)
                    else
                        setElementData(player, "policia:FaccionGenero", 2)
                    end
                end
                triggerClientEvent(player, "policia:abrirPanelServicio", player)
            else
                outputChatBox("Estás demasiado lejos de la comisaría.", player, 255, 0, 0)
            end
        end
    end
end
addCommandHandler("policia", abrirPanelPolicia)

-- Evento toggle servicio policia
function toggleServicioPolicia(player)
	if exports.factions:isPlayerInFaction(player, 1) then
		if isElementWithinMarker(player, zonaPolicia) then
			if getElementData(player, "duty") == true then
                outputChatBox("#59A7FF[PFA] #FFFFFFAhora estás #FFFF52fuera de servicio #FFFFFFde agente de policía.", player, 255, 255, 255, true)
				removeElementData(player, "duty")
                triggerClientEvent(player, "policia:abrirPanelServicio", player)
			else
                outputChatBox("#59A7FF[PFA] #FFFFFFAhora estás #FFFF52de servicio #FFFFFFde agente de policía.", player, 255, 255, 255, true)
				setElementData(player, "duty", true)
                triggerClientEvent(player, "policia:abrirPanelServicio", player)
			end
		else
			outputChatBox("Estás demasiado lejos de la comisaría.", player, 255, 0, 0)
		end
	end
end
addEvent("policia:ToggleServicio", true)
addEventHandler("policia:ToggleServicio", root, toggleServicioPolicia)


local antiSpamQuitarRopa = {}
-- Evento quitar ropa de policia
function quitarRopaPolicia(player)
    if isTimer(antiSpamQuitarRopa[player]) then
        cancelEvent()
    else
        antiSpamQuitarRopa[player] = setTimer(function(player) antiSpamQuitarRopa[player] = nil end, 1000, 1, player)
        if isElementInWater(player) then outputChatBox("No puedes usar esto en el agua.", player, 255, 0, 0) return end
        local s = exports.sql:query_assoc_single("SELECT skin FROM characters WHERE characterID = "..exports.players:getCharacterID(player))
        exports.nuevosModelos_GTARG:setElementModel(player, tonumber(s.skin))
    end
end
addEvent("policia:QuitarRopaPolicia", true)
addEventHandler("policia:QuitarRopaPolicia", root, quitarRopaPolicia)


local function setElementModelSafe(element, id)
	local elementType = getElementType(element)

	local baseModel, isCustom = exports.nuevosModelos_GTARG:checkModelID(id, elementType)
	if not tonumber(baseModel) then
		return baseModel
	end
	
	local currModel = getElementModel(element)
	if currModel ~= baseModel then
		exports.nuevosModelos_GTARG:setElementModel(element, baseModel)
	end

	if isCustom then
		setElementData(element, "baseID", baseModel)
		setElementData(element, "skinID", id)
	
	else
		setElementData(element, "baseID", nil)
		setElementData(element, "skinID", nil)
	end

	return "OK"
end


local antiSpamColocarRopa = {}
-- Evento poner ropa policia
function cambiarRopaPolicia(player, idskin)
	if idskin then
        if isTimer(antiSpamColocarRopa[player]) then
            cancelEvent()
        else
            antiSpamColocarRopa[player] = setTimer(function(player) antiSpamColocarRopa[player] = nil end, 1000, 1, player)
            if getElementData(player, "policia:FaccionGenero") == 1 then
                if tonumber(idskin) == 01 then
                    setElementModelSafe(player, 50510)
                elseif tonumber(idskin) == 02 then
                    setElementModelSafe(player, 50511)
                elseif tonumber(idskin) == 03 then
                    setElementModelSafe(player, 50512)
                elseif tonumber(idskin) == 04 then
                    setElementModelSafe(player, 50513)
                elseif tonumber(idskin) == 05 then
                    setElementModelSafe(player, 50514)
                elseif tonumber(idskin) == 06 then
                    setElementModelSafe(player, 50515)
                elseif tonumber(idskin) == 07 then
                    setElementModelSafe(player, 50516)
                elseif tonumber(idskin) == 08 then
                    setElementModelSafe(player, 50517)
                elseif tonumber(idskin) == 09 then
                    setElementModelSafe(player, 50518)
                elseif tonumber(idskin) == 10 then
                    setElementModelSafe(player, 50519)
                elseif tonumber(idskin) == 11 then
                    setElementModelSafe(player, 20509)
                elseif tonumber(idskin) == 12 then
                    setElementModelSafe(player, 287)
                elseif tonumber(idskin) == 13 then
                    setElementModelSafe(player, 288)
                elseif tonumber(idskin) == 14 then
                    setElementModelSafe(player, 279)
                elseif tonumber(idskin) == 15 then
                    setElementModelSafe(player, 20503)
                elseif tonumber(idskin) == 16 then
                    setElementModelSafe(player, 20505)
                elseif tonumber(idskin) == 17 then
                    setElementModelSafe(player, 286)
                elseif tonumber(idskin) == 18 then
                    setElementModelSafe(player, 20500)
                elseif tonumber(idskin) == 19 then
                    setElementModelSafe(player, 20504)
                end
            else
                if tonumber(idskin) == 01 then
                    setElementModelSafe(player, 50200)
                elseif tonumber(idskin) == 02 then
                    setElementModelSafe(player, 50201)
                elseif tonumber(idskin) == 03 then
                    setElementModelSafe(player, 50202)
                elseif tonumber(idskin) == 04 then
                    setElementModelSafe(player, 50203)
                elseif tonumber(idskin) == 05 then
                    setElementModelSafe(player, 50204)
                elseif tonumber(idskin) == 06 then
                    setElementModelSafe(player, 50205)
                elseif tonumber(idskin) == 07 then
                    setElementModelSafe(player, 50206)
                elseif tonumber(idskin) == 08 then
                    setElementModelSafe(player, 50207)
                elseif tonumber(idskin) == 09 then
                    setElementModelSafe(player, 50208)
                elseif tonumber(idskin) == 10 then
                    setElementModelSafe(player, 50209)
                elseif tonumber(idskin) == 11 then
                    setElementModelSafe(player, 20508)
                elseif tonumber(idskin) == 12 then
                    setElementModelSafe(player, 245)
                elseif tonumber(idskin) == 13 then
                    setElementModelSafe(player, 20506)
                elseif tonumber(idskin) == 14 then
                    setElementModelSafe(player, 191)
                elseif tonumber(idskin) == 15 then
                    setElementModelSafe(player, 20501)
                elseif tonumber(idskin) == 16 then
                    setElementModelSafe(player, 20502)
                elseif tonumber(idskin) == 17 then
                    setElementModelSafe(player, 20507)
                end
            end
        end
    end
end
addEvent("policia:PanelCambiarRopa", true)
addEventHandler("policia:PanelCambiarRopa", root, cambiarRopaPolicia)