--[[
	Tiro a la cabeza → muerte RP (igual que la GM).

	No deja al jugador andando con 1 HP. Activa "muerto" con el mismo
	evento onSufrirAtaque que el resto de muertes (players_auxiliar).
]]

local pendingKill = {} -- [player] = { attacker, weapon, at }
local WATCH_MS = 400
local PENDING_TTL = 8000

local function isPlayerOk(player)
	return isElement(player) and getElementType(player) == "player"
end

local function isProtected(player)
	if getElementData(player, "account:gmduty") == true then
		return true
	end
	if getElementData(player, "jugando") then
		return true
	end
	if getElementData(player, "inPaintball") then
		return true
	end
	local stormRes = getResourceFromName("crp_tormenta")
	if stormRes and getResourceState(stormRes) == "running" and exports.crp_tormenta:isPlayerInStorm(player) then
		return true
	end
	return false
end

local function rememberPending(player, attacker, weapon)
	pendingKill[player] = {
		attacker = (isElement(attacker) and attacker) or false,
		weapon = tonumber(weapon) or 0,
		at = getTickCount(),
	}
end

local function takePending(player)
	local data = pendingKill[player]
	pendingKill[player] = nil
	if not data then
		return nil, 0
	end
	local attacker = data.attacker
	if attacker and not isElement(attacker) then
		attacker = nil
	end
	return attacker, data.weapon or 0
end

-- Mismo lock que players_auxiliar/respawn.lua (applyServerDeadLock)
local function forceRpDeath(player)
	if not isPlayerOk(player) then
		return
	end
	if isPedInVehicle(player) then
		removePedFromVehicle(player)
	end
	if isPedDead(player) then
		local x, y, z = getElementPosition(player)
		spawnPlayer(player, x, y, z, 0, getElementModel(player), 0, 0)
		fadeCamera(player, true)
		setCameraTarget(player, player)
	end
	toggleAllControls(player, false)
	toggleControl(player, "chatbox", true)
	toggleControl(player, "fire", false)
	toggleControl(player, "aim_weapon", false)
	toggleControl(player, "next_weapon", false)
	toggleControl(player, "previous_weapon", false)
	toggleControl(player, "vehicle_fire", false)
	toggleControl(player, "vehicle_secondary_fire", false)
	toggleControl(player, "jump", false)
	toggleControl(player, "sprint", false)
	toggleControl(player, "enter_exit", false)
	toggleControl(player, "enter_passenger", false)
	toggleControl(player, "action", false)
	toggleControl(player, "forwards", false)
	toggleControl(player, "backwards", false)
	toggleControl(player, "left", false)
	toggleControl(player, "right", false)
	toggleControl(player, "walk", false)
	toggleControl(player, "crouch", false)
	setElementFrozen(player, true)
	setPedAnimation(player, "crack", "crckidle4", -1, true, false, false, true)
	setElementData(player, "muerto", true, true)
	-- La GM usa 1 HP (0 dispara onPlayerWasted nativo y rompe el RP)
	setElementHealth(player, 1)
	pcall(triggerClientEvent, player, "voice:DesactivarVozAlMorir", player, player)
end

local function finishHeadshotDeath(player, attacker, weapon)
	if not isPlayerOk(player) then
		return
	end
	if getElementData(player, "muerto") == true then
		if not isPedHeadless(player) then
			setPedHeadless(player, true)
		end
		return
	end
	if isProtected(player) then
		return
	end

	weapon = tonumber(weapon) or 0
	if not isElement(attacker) or getElementType(attacker) ~= "player" then
		attacker = nil
	end

	setPedHeadless(player, true)
	setElementData(player, "tiroCabeza:headshot", true, true)

	-- Fuera del handler de onGameOver para que `client` no bloquee onSufrirAtaque
	triggerEvent("onSufrirAtaque", player, attacker, weapon, 9, true)

	if getElementData(player, "muerto") ~= true then
		forceRpDeath(player)
	else
		setPedHeadless(player, true)
		if getElementHealth(player) > 1 then
			setElementHealth(player, 1)
		end
	end
end

local function applyHeadshotDeath(player, attacker, weapon)
	if not isPlayerOk(player) then
		return false
	end
	if isProtected(player) then
		return false
	end

	setElementData(player, "tiroCabeza:headshot", true, true)
	setPedHeadless(player, true)
	rememberPending(player, attacker, weapon)

	if getElementData(player, "muerto") == true then
		return true
	end

	-- Timer 0: el evento actual termina, `client` se limpia, y onSufrirAtaque corre como la GM
	setTimer(function()
		local a, w = takePending(player)
		finishHeadshotDeath(player, a or attacker, w or weapon)
	end, 50, 1)

	return true
end

function gameOver(attacker, weapon)
	local player = client
	if not isPlayerOk(player) then
		return
	end
	if source ~= player and source ~= resourceRoot and source ~= root then
		return
	end

	if isProtected(player) then
		return
	end

	if getElementData(player, "muerto") == true then
		setPedHeadless(player, true)
		return
	end

	applyHeadshotDeath(player, attacker, weapon)
end
addEvent("onGameOver", true)
addEventHandler("onGameOver", root, gameOver)

addEvent("TiroCabeza:notifyAttacker", true)
addEventHandler("TiroCabeza:notifyAttacker", root, function(target, msg)
	if not isPlayerOk(client) then
		return
	end
	if not isPlayerOk(target) then
		return
	end
	if type(msg) ~= "string" or #msg > 180 then
		return
	end
	if getElementData(client, "tiroCabeza:headshot") ~= true
		and getElementData(client, "muerto") ~= true
		and not isPedHeadless(client) then
		return
	end
	outputChatBox(msg, target, 255, 255, 255, true)
end)

setTimer(function()
	local now = getTickCount()
	for player, data in pairs(pendingKill) do
		if not isPlayerOk(player) or (now - (data.at or 0)) > PENDING_TTL then
			pendingKill[player] = nil
		end
	end

	for _, player in ipairs(getElementsByType("player")) do
		if isPedHeadless(player)
			and getElementData(player, "muerto") ~= true
			and not isPedDead(player)
			and not isProtected(player) then

			local attacker, weapon = takePending(player)
			applyHeadshotDeath(player, attacker, weapon)
		end
	end
end, WATCH_MS, 0)

addEventHandler("onPlayerSpawn", root, function()
	pendingKill[source] = nil
	removeElementData(source, "tiroCabeza:headshot")
	if isPedHeadless(source) then
		setPedHeadless(source, false)
	end
end)

addEventHandler("onPlayerQuit", root, function()
	pendingKill[source] = nil
end)

addEventHandler("onElementDataChange", root, function(dataName)
	if dataName ~= "muerto" or getElementType(source) ~= "player" then
		return
	end
	if getElementData(source, "muerto") ~= true then
		pendingKill[source] = nil
		removeElementData(source, "tiroCabeza:headshot")
		if isPedHeadless(source) then
			setPedHeadless(source, false)
		end
	end
end)
