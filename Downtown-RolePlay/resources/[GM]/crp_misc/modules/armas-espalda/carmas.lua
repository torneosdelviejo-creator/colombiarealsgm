--[[
	Armas en espalda / cintura (optimizado + crp_attach)
	Misma estructura que el modulo de armas de crp_misc, con offsets por arma.
]]

local players = {}

--[[
	placement:
	  "back"  → hueso espalda (default bone 3)
	  "waist" → cadera (default "right-hip")
]]
local WEAPON_CONFIG = {
	-- Espalda
	[30] = { key = "ak47", name = "AK-47", model = 355, placement = "back", bone = 3,
		x = -0.06, y = -0.19, z = -0.05, rx = 38, ry = -11, rz = -4 },
	[5] = { key = "bate", name = "Bate", model = 336, placement = "back", bone = 3,
		x = 0.14, y = -0.18, z = -0.04, rx = 49, ry = -2, rz = 52 },
	[31] = { key = "m4", name = "M4", model = 356, placement = "back", bone = 3,
		x = -0.01, y = -0.14, z = 0.02, rx = 45, ry = 4, rz = 4 },
	[4] = { key = "cuchillo", name = "Cuchillo", model = 335, placement = "back", bone = 3,
		x = 0.23, y = 0.07, z = -0.17, rx = -94, ry = 14, rz = 68 },

	-- Cintura
	[28] = { key = "uzi", name = "UZI", model = 352, placement = "waist", bone = "right-hip",
		x = -0.13, y = -0.04, z = 0.02, rx = -85, ry = 5, rz = 100 },
	[22] = { key = "colt45", name = "Colt 45", model = 346, placement = "waist", bone = "right-hip",
		x = 0.28, y = 0.13, z = -0.09, rx = -20, ry = 5, rz = 11 },
	[24] = { key = "deagle", name = "Desert Eagle", model = 348, placement = "waist", bone = "right-hip",
		x = 0.20, y = -0.14, z = -0.12, rx = -59, ry = -7, rz = 0 },
	[32] = { key = "tec9", name = "Tec-9", model = 372, placement = "waist", bone = "right-hip",
		x = 0.23, y = -0.12, z = -0.04, rx = -81, ry = -50, rz = 98 },
}

local function crpAttachReady()
	local r = getResourceFromName("crp_attach")
	return r
		and getResourceState(r) == "running"
		and exports.crp_attach
		and exports.crp_attach.attach
end

local function weaponModelId(weaponId)
	local cfg = WEAPON_CONFIG[weaponId]
	return cfg and cfg.model or nil
end

local function ensurePlayer(player)
	if not isElement(player) or getElementType(player) ~= "player" then
		return nil
	end
	if not players[player] then
		players[player] = {
			objects = {},
			weapons = {},
			bones = {},
			states = {},
			alive = not isPedDead(player),
			inVehicle = isPedInVehicle(player),
		}
	end
	return players[player]
end

local function detachObject(obj)
	if not isElement(obj) or not crpAttachReady() then
		return
	end
	if exports.crp_attach.isAttached and exports.crp_attach:isAttached(obj) then
		pcall(function()
			exports.crp_attach:detach(obj)
		end)
	end
end

local function destroySlot(player, slot)
	local data = players[player]
	if not data or not data.objects[slot] then
		return
	end
	local obj = data.objects[slot]
	data.objects[slot] = nil
	data.weapons[slot] = nil
	data.bones[slot] = nil
	data.states[slot] = nil
	if isElement(obj) then
		detachObject(obj)
		destroyElement(obj)
	end
end

local function destroyAll(player)
	local data = players[player]
	if not data then
		return
	end
	for slot in pairs(data.objects) do
		destroySlot(player, slot)
	end
end

local function removePlayer(player)
	destroyAll(player)
	players[player] = nil
end

local function getAttachOffsets(weaponId, stackIndex)
	local cfg = WEAPON_CONFIG[weaponId]
	if not cfg then
		return nil
	end

	local placement = cfg.placement or "back"
	local bone = cfg.bone or (placement == "waist" and "right-hip" or 3)

	if placement == "waist" and stackIndex % 2 == 0 and bone == "right-hip" then
		bone = "left-hip"
	end

	local x, y, z = cfg.x or 0, cfg.y or 0, cfg.z or 0
	local rx, ry, rz = cfg.rx or 0, cfg.ry or 0, cfg.rz or 0

	if placement == "waist" and bone == "left-hip" then
		x = -math.abs(x)
		rz = -math.abs(rz)
	elseif placement == "back" and stackIndex > 1 then
		z = z - 0.08 * (stackIndex - 1)
		x = x + ((stackIndex % 2 == 0) and 0.04 or -0.02)
	end

	return {
		bone = bone,
		x = x, y = y, z = z,
		rx = rx, ry = ry, rz = rz,
	}
end

--[[
	El estado real lo lleva data.bones y data.states, no se le pregunta a
	crp_attach. Si ya está como toca no se llama a nada, y attach se ejecuta
	una sola vez por objeto. Ese re-anclaje repetido era el parpadeo.
]]
local function attachWeaponObject(player, data, slot, obj, stackIndex)
	if not crpAttachReady() then
		return false
	end

	local off = getAttachOffsets(data.weapons[slot], stackIndex)
	if not off then
		return false
	end

	local state = string.format(
		"%s|%.3f|%.3f|%.3f|%.1f|%.1f|%.1f",
		tostring(off.bone), off.x, off.y, off.z, off.rx, off.ry, off.rz
	)

	-- Ya está exactamente así: no se toca nada
	if data.states[slot] == state then
		return true
	end

	if data.bones[slot] == off.bone then
		-- Mismo hueso, solo cambian los offsets: se mueve sin desanclar
		exports.crp_attach:setPositionOffset(obj, off.x, off.y, off.z)
		exports.crp_attach:setRotationOffset(obj, off.rx, off.ry, off.rz)
	else
		if data.bones[slot] ~= nil then
			pcall(function()
				exports.crp_attach:detach(obj)
			end)
		end
		exports.crp_attach:attach(
			obj,
			player,
			off.bone,
			off.x,
			off.y,
			off.z,
			off.rx,
			off.ry,
			off.rz
		)
		data.bones[slot] = off.bone
	end

	data.states[slot] = state
	return true
end

local function createSlot(player, slot, weaponId)
	local data = ensurePlayer(player)
	local model = weaponModelId(weaponId)
	if not data or not model or not crpAttachReady() then
		return
	end

	destroySlot(player, slot)

	local px, py, pz = getElementPosition(player)
	local obj = createObject(model, px, py, pz)
	if not isElement(obj) then
		return
	end

	setElementCollisionsEnabled(obj, false)
	setElementInterior(obj, getElementInterior(player))
	setElementDimension(obj, getElementDimension(player))
	setElementAlpha(obj, getElementAlpha(player))

	data.objects[slot] = obj
	data.weapons[slot] = weaponId
	data.bones[slot] = nil
	data.states[slot] = nil
end

local function canShowWeapons(player)
	local data = players[player]
	return data and data.alive and not data.inVehicle and crpAttachReady()
end

local function refreshAttachments(player)
	local data = players[player]
	if not data or not next(data.objects) then
		return
	end

	local backOrder, waistOrder = {}, {}
	for slot = 1, 7 do
		if isElement(data.objects[slot]) then
			local cfg = WEAPON_CONFIG[data.weapons[slot]]
			if cfg and cfg.placement == "waist" then
				waistOrder[#waistOrder + 1] = slot
			else
				backOrder[#backOrder + 1] = slot
			end
		end
	end

	local alpha = getElementAlpha(player)

	local function applyList(list)
		for stackIndex, slot in ipairs(list) do
			local obj = data.objects[slot]
			if isElement(obj) then
				attachWeaponObject(player, data, slot, obj, stackIndex)
				if getElementAlpha(obj) ~= alpha then
					setElementAlpha(obj, alpha)
				end
			end
		end
	end

	applyList(backOrder)
	applyList(waistOrder)
end

local function syncWeapons(player)
	local data = ensurePlayer(player)
	if not data then
		return
	end
	if not canShowWeapons(player) then
		destroyAll(player)
		return
	end

	local activeSlot = getPedWeaponSlot(player)
	for slot = 1, 7 do
		local weaponId = getPedWeapon(player, slot) or 0
		local model = weaponModelId(weaponId)
		if model and slot ~= activeSlot then
			local current = data.objects[slot]
			if not current or not isElement(current) or getElementModel(current) ~= model then
				createSlot(player, slot, weaponId)
			else
				data.weapons[slot] = weaponId
			end
		else
			destroySlot(player, slot)
		end
	end

	refreshAttachments(player)
end

local function onPlayerReady(player)
	ensurePlayer(player)
	syncWeapons(player)
end

local function bootstrapAllPlayers()
	for _, player in ipairs(getElementsByType("player", root, true)) do
		onPlayerReady(player)
	end
end

addEventHandler("onClientResourceStart", resourceRoot, bootstrapAllPlayers)

addEventHandler("onClientResourceStart", root, function(res)
	if getResourceName(res) == "crp_attach" then
		bootstrapAllPlayers()
	end
end)

addEventHandler("onClientElementStreamIn", root, function()
	if getElementType(source) == "player" then
		onPlayerReady(source)
	end
end)

addEventHandler("onClientElementStreamOut", root, function()
	if getElementType(source) == "player" then
		removePlayer(source)
	end
end)

addEventHandler("onClientPlayerQuit", root, function()
	removePlayer(source)
end)

addEventHandler("onClientPlayerSpawn", root, function()
	local data = ensurePlayer(source)
	if data then
		data.alive = true
		syncWeapons(source)
	end
end)

addEventHandler("onClientPlayerWasted", root, function()
	local data = ensurePlayer(source)
	if data then
		data.alive = false
		destroyAll(source)
	end
end)

addEventHandler("onClientPlayerVehicleEnter", root, function()
	local data = ensurePlayer(source)
	if data then
		data.inVehicle = true
		destroyAll(source)
	end
end)

addEventHandler("onClientPlayerVehicleExit", root, function()
	local data = ensurePlayer(source)
	if data then
		data.inVehicle = false
		syncWeapons(source)
	end
end)

addEventHandler("onClientPlayerWeaponSwitch", root, function()
	syncWeapons(source)
end)

-- Fallback sync fuera de PreRender (no hace falta cada frame)
setTimer(function()
	for player in pairs(players) do
		if isElement(player) then
			syncWeapons(player)
		else
			removePlayer(player)
		end
	end
end, 750, 0)

setTimer(function()
	for player, data in pairs(players) do
		if isElement(player) and next(data.objects) then
			local alpha = getElementAlpha(player)
			for _, obj in pairs(data.objects) do
				if isElement(obj) and getElementAlpha(obj) ~= alpha then
					setElementAlpha(obj, alpha)
				end
			end
		end
	end
end, 200, 0)

addEventHandler("onClientResourceStop", resourceRoot, function()
	for player in pairs(players) do
		removePlayer(player)
	end
end)
