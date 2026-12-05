DURACION = 30 -- En segundos.
function toggleTazer(player)
	if exports.factions:isPlayerInFaction(player, 1) or exports.factions:isPlayerInFaction(player, 13) or exports.factions:isPlayerInFaction(player, 5) then
		setElementData(player, "tazerOn", not getElementData(player, "tazerOn"))
		outputChatBox("Has "..(getElementData(player, "tazerOn") and "activado" or "desactivado").." el tazer.", player, 255, 255, 0)
	end
end
addCommandHandler("tazer", toggleTazer)

function toggleGoma(player)
	if exports.factions:isPlayerInFaction(player, 1) or exports.factions:isPlayerInFaction(player, 13) then
		setElementData(player, "gomaOn", not getElementData(player, "gomaOn"))
		outputChatBox("Has "..(getElementData(player, "gomaOn") and "cargado" or "descargado").." los cartuchos de goma.", player, 255, 255, 0)
	end
end
addCommandHandler("goma", toggleGoma)

function ejecutarTazer(attacker, weapon, parte)
	if not attacker or not weapon or getElementType(attacker) ~= "player" then return end
	if not (exports.factions:isPlayerInFaction(attacker, 1) or exports.factions:isPlayerInFaction(attacker, 13)) then return end
	if (getElementData(attacker, "tazerOn") and weapon == 24) or (getElementData(attacker, "gomaOn") and weapon == 25) then
		if not getElementData(source, "tazed") then
			setElementData(source, "tazedBy", attacker)
			setElementData(source, "tazedMs", DURACION * 1000)
			setElementData(source, "tazed", true)
			setElementFrozen(source, true)
			setPedAnimation(source, "crack", "crckidle1", DURACION * 1000, true, true, false)
			setTimer(function(p)
				if not isElement(p) then return end
				local cuffed = getElementData(p, "esposado") or getElementData(p, "player.Cuffed")

				if cuffed then
					toggleControl(p, "sprint", false)
					toggleControl(p, "fire", false)
					toggleControl(p, "jump", false)
					toggleControl(p, "action", false)
					toggleControl(p, "aim_weapon", false)
					toggleControl(p, "next_weapon", false)
					toggleControl(p, "previous_weapon", false)
					toggleControl(p, "accelerate", false)
					toggleControl(p, "brake_reverse", false)
					setPedWeaponSlot(p, 0)
				end

				removeElementData(p, "tazed")
				removeElementData(p, "tazedBy")
				removeElementData(p, "tazedMs")
				setElementFrozen(p, false)

				if cuffed then
					setPedWeaponSlot(p, 0)
					toggleControl(p, "fire", false)
					toggleControl(p, "aim_weapon", false)
				end
			end, DURACION * 1000, 1, source)
		end
	end
end
addEvent("onPlayerTazed", true)
addEventHandler("onPlayerTazed", getRootElement(), ejecutarTazer)