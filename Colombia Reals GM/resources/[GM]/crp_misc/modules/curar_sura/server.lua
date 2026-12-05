--[[
	Hospital SURA — NPC + validación servidor (sin marker).
	Tratamiento: vivo, vida < 100. Reanimación: muerto (elementData "muerto" o ped muerto).
]]
local NPC_X, NPC_Y, NPC_Z =1179.50390625, -1332.755859375, 14.147603034973
local MAX_INTERACT_DIST = 4

local ValorCurar = 12500000
local ValorReanimar = 12500000

local BED_TRATAMIENTO = { 1153.9189453125, -1319.6953125, 15.943307876587 }
local BED_REANIMACION = { 1165.423828125, -1347.76171875, 16.505945205688 }
-- x, y, z, rotZ (de pie junto a la cama)
local SALIDA_TRATAMIENTO = { 1168.01953125, -1293.484375, 15.484375, 90 }
local SALIDA_REANIMACION = { 1165.1884765625, -1344.068359375, 15.299121856689, 0 }

local DUR_TRATAMIENTO_MS = 20000
local DUR_REANIM_MS = 30000

local npcMedico = createPed(276, NPC_X, NPC_Y, NPC_Z, 270)
setElementFrozen(npcMedico, true)
setElementData(npcMedico, "name", "Enfermero Angel")

local function distToNpc(player)
	local x, y, z = getElementPosition(player)
	return getDistanceBetweenPoints3D(x, y, z, NPC_X, NPC_Y, NPC_Z)
end

local function getCharacterIdSafe(player)
	if exports.players and exports.players.getCharacterID then
		return tonumber(exports.players:getCharacterID(player)) or 0
	end
	return tonumber(getElementData(player, "characterID")) or 0
end

local function getPlayerBankBalance(player)
	local cid = getCharacterIdSafe(player)
	if cid <= 0 then
		return tonumber(getElementData(player, "banco")) or tonumber(getElementData(player, "bankmoney")) or 0
	end
	local row = exports.sql:query_assoc_single("SELECT banco FROM characters WHERE characterID = " .. cid)
	return row and tonumber(row.banco) or 0
end

local function takePlayerBank(player, amount)
	local cid = getCharacterIdSafe(player)
	if cid <= 0 then
		return false
	end
	amount = math.floor(tonumber(amount) or 0)
	if amount <= 0 then
		return true
	end
	local bal = getPlayerBankBalance(player)
	if bal < amount then
		return false
	end
	local newb = bal - amount
	local ok = exports.sql:query_free("UPDATE characters SET banco = " .. newb .. " WHERE characterID = " .. cid)
	return ok ~= false
end

local function costoTratamiento(vida)
	vida = tonumber(vida) or 100
	if vida >= 100 then
		return 0
	end
	local falta = 100 - vida
	local costo = math.floor((falta / 100) * ValorCurar)
	if costo < 1 then
		costo = 1
	end
	return costo
end

local function broadcastNpcAnim(players, animBlock)
	if type(players) ~= "table" or #players == 0 then
		return
	end
	triggerClientEvent(players, "suraMed:npcLocalAnim", resourceRoot, animBlock)
end

local function playersNearNpc(maxDist)
	local t = {}
	maxDist = maxDist or 85
	for _, pl in ipairs(getElementsByType("player")) do
		if isElement(pl) and getElementDimension(pl) == getElementDimension(npcMedico) then
			local x, y, z = getElementPosition(pl)
			if getDistanceBetweenPoints3D(x, y, z, NPC_X, NPC_Y, NPC_Z) <= maxDist then
				table.insert(t, pl)
			end
		end
	end
	return t
end

local function isPlayerDeadState(player)
	if getElementData(player, "muerto") then
		return true
	end
	return isPedDead(player)
end

local NOTIFY_TITLE = "Hospital SURA"

local function suraNotify(player, kind, text)
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end
	pcall(function()
		if kind == "success" then
			exports["crp_notify"]:AddSuccess(player, NOTIFY_TITLE, text)
		elseif kind == "error" then
			exports["crp_notify"]:AddError(player, NOTIFY_TITLE, text)
		elseif kind == "warning" then
			exports["crp_notify"]:AddWarning(player, NOTIFY_TITLE, text)
		else
			exports["crp_notify"]:AddInfo(player, NOTIFY_TITLE, text)
		end
	end)
end

local function tryPay(player, amount, payMethod)
	amount = math.floor(tonumber(amount) or 0)
	if amount < 1 then
		return false
	end
	local cash = tonumber(getPlayerMoney(player)) or 0
	local bank = getPlayerBankBalance(player)
	if payMethod == "debito" then
		if bank >= amount then
			return takePlayerBank(player, amount)
		end
		if cash >= amount then
			return exports.players:takeMoney(player, amount)
		end
		return false
	end
	if cash >= amount then
		return exports.players:takeMoney(player, amount)
	end
	if bank >= amount then
		return takePlayerBank(player, amount)
	end
	return false
end

addEvent("suraMed:confirm", true)
addEventHandler("suraMed:confirm", resourceRoot, function(serviceType, payMethod)
	if not isElement(client) or getElementType(client) ~= "player" then
		return
	end
	local player = client
	if distToNpc(player) > MAX_INTERACT_DIST then
		suraNotify(player, "warning", "Acércate al enfermero.")
		return
	end

	serviceType = serviceType == "reanimacion" and "reanimacion" or "tratamiento"
	payMethod = payMethod == "debito" and "debito" or "efectivo"

	local dead = isPlayerDeadState(player)
	local vida = tonumber(getElementHealth(player)) or 0

	if serviceType == "reanimacion" then
		if not dead then
			suraNotify(player, "error", "La reanimación solo aplica si estás inconsciente (muerto).")
			return
		end
		if not tryPay(player, ValorReanimar, payMethod) then
			suraNotify(player, "error", "Fondos insuficientes para la reanimación.")
			return
		end

		pcall(function()
			exports.factions:giveFactionPresupuesto(5, ValorReanimar)
		end)

		removeElementData(player, "muerto")
		removeElementData(player, "accidente")
		local x, y, z = getElementPosition(player)
		local rot = getElementRotation(player)
		local skin = getElementModel(player)
		local dim = getElementDimension(player)
		local int = getElementInterior(player)
		pcall(function()
			exports.items:guardarArmas(player, true)
		end)
		spawnPlayer(player, x, y, z, rot, skin, int, dim)
		fadeCamera(player, true)
		setCameraTarget(player, player)
		setCameraInterior(player, int)
		for i = 3, 9 do
			removeElementData(player, "herida" .. tostring(i))
		end

		setElementPosition(player, BED_REANIMACION[1], BED_REANIMACION[2], BED_REANIMACION[3])
		setElementHealth(player, 10)
		toggleAllControls(player, false)
		setElementFrozen(player, true)
		setElementData(player, "ST:Curando", true)

		local audience = playersNearNpc(85)
		broadcastNpcAnim(audience, { dur = DUR_REANIM_MS, loop = true })

		triggerClientEvent(player, "suraMed:procedureStart", resourceRoot, {
			mode = "reanimacion",
			duration = DUR_REANIM_MS,
			bed = BED_REANIMACION,
		})

		setTimer(function()
			if not isElement(player) then
				return
			end
			setElementData(player, "ST:Curando", false)
			toggleAllControls(player, true)
			setElementFrozen(player, false)
			setElementHealth(player, 100)
			setElementPosition(player, SALIDA_REANIMACION[1], SALIDA_REANIMACION[2], SALIDA_REANIMACION[3])
			setElementRotation(player, 0, 0, SALIDA_REANIMACION[4] or 0)
			triggerClientEvent(player, "suraMed:procedureEnd", resourceRoot)
			broadcastNpcAnim(playersNearNpc(85), false)
			suraNotify(player, "success", "Reanimación completada. Bienvenido de nuevo.")
		end, DUR_REANIM_MS, 1)

		suraNotify(player, "info", "Reanimación en curso. Costo cobrado.")
		return
	end

	-- Tratamiento
	if dead then
		suraNotify(player, "error", "Si estás inconsciente, debes elegir reanimación.")
		return
	end
	if vida >= 100 then
		suraNotify(player, "warning", "No requieres tratamiento médico urgente.")
		return
	end

	local costo = costoTratamiento(vida)
	if not tryPay(player, costo, payMethod) then
		suraNotify(player, "error", "No tienes fondos suficientes ($" .. tostring(costo) .. ").")
		return
	end

	pcall(function()
		exports.factions:giveFactionPresupuesto(5, costo)
	end)

	setElementPosition(player, BED_TRATAMIENTO[1], BED_TRATAMIENTO[2], BED_TRATAMIENTO[3])
	toggleAllControls(player, false)
	setElementFrozen(player, true)
	setElementData(player, "ST:Curando", true)

	local audience = playersNearNpc(85)
	broadcastNpcAnim(audience, { dur = DUR_TRATAMIENTO_MS, loop = true })

	triggerClientEvent(player, "suraMed:procedureStart", resourceRoot, {
		mode = "tratamiento",
		duration = DUR_TRATAMIENTO_MS,
		bed = BED_TRATAMIENTO,
	})

	setTimer(function()
		if not isElement(player) then
			return
		end
		setElementData(player, "ST:Curando", false)
		toggleAllControls(player, true)
		setElementFrozen(player, false)
		setElementHealth(player, 100)
		setElementPosition(player, SALIDA_TRATAMIENTO[1], SALIDA_TRATAMIENTO[2], SALIDA_TRATAMIENTO[3])
		setElementRotation(player, 0, 0, SALIDA_TRATAMIENTO[4] or 90)
		triggerClientEvent(player, "suraMed:procedureEnd", resourceRoot)
		broadcastNpcAnim(playersNearNpc(85), false)
		suraNotify(player, "success", "Tratamiento finalizado. Costo: $" .. tostring(costo) .. ".")
	end, DUR_TRATAMIENTO_MS, 1)

	suraNotify(player, "info", "Tratamiento en curso…")
end)
