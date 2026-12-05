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
	-- Espalda (AK y M4: la skin se aplica desde ak_skins al objeto)
	[5] = { key = "bate", name = "Bate", model = 336, placement = "back", bone = 3,
		x = 0.14, y = -0.18, z = -0.04, rx = 49, ry = -2, rz = 52 },
	[30] = { key = "ak", name = "AK-47", model = 355, placement = "back", bone = 3,
		x = 0.15, y = -0.15, z = 0.34, rx = 205, ry = 189, rz = 4 },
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
	local weaponId = data.weapons[slot]
	data.objects[slot] = nil
	data.weapons[slot] = nil
	data.bones[slot] = nil
	data.states[slot] = nil
	if isElement(obj) then
		if weaponId == 30 or weaponId == 31 then
			triggerEvent("ArmasEspalda.weaponObjectGone", localPlayer, player, obj)
		end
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

	-- Ya está exactamente así y sigue anclada: no se toca nada
	local attached = false
	if crpAttachReady() and exports.crp_attach.isAttached then
		attached = exports.crp_attach:isAttached(obj) == true
	end
	if not attached then
		data.bones[slot] = nil
		data.states[slot] = nil
	end
	if attached and data.states[slot] == state then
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
	setElementAlpha(obj, 0)
	setElementFrozen(obj, true)

	data.objects[slot] = obj
	data.weapons[slot] = weaponId
	data.bones[slot] = nil
	data.states[slot] = nil
	attachWeaponObject(player, data, slot, obj, 1)
	setElementAlpha(obj, getElementAlpha(player))
	if weaponId == 30 or weaponId == 31 then
		triggerEvent("ArmasEspalda.weaponObject", localPlayer, player, obj, weaponId)
	end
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
				setElementInterior(obj, getElementInterior(player))
				setElementDimension(obj, getElementDimension(player))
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

local function lockWeaponWheel()
	toggleControl("next_weapon", false)
	toggleControl("previous_weapon", false)
end

addEventHandler("onClientResourceStart", resourceRoot, function()
	bootstrapAllPlayers()
	lockWeaponWheel()
end)
setTimer(lockWeaponWheel, 1000, 0)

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

addEventHandler("onClientElementInteriorChange", root, function()
	if getElementType(source) == "player" and players[source] then
		local data = players[source]
		for slot in pairs(data.objects) do
			data.states[slot] = nil
			data.bones[slot] = nil
		end
		refreshAttachments(source)
	end
end)

addEventHandler("onClientElementDimensionChange", root, function()
	if getElementType(source) == "player" and players[source] then
		local data = players[source]
		for slot in pairs(data.objects) do
			data.states[slot] = nil
			data.bones[slot] = nil
		end
		refreshAttachments(source)
	end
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
end, 500, 0)

addEventHandler("onClientResourceStop", resourceRoot, function()
	for player in pairs(players) do
		removePlayer(player)
	end
end)

function getPlayerBackObjects(player)
	local data = players[player]
	if not data then
		return {}
	end
	local list = {}
	for slot, obj in pairs(data.objects) do
		if isElement(obj) then
			list[#list + 1] = { obj = obj, weapon = data.weapons[slot] }
		end
	end
	return list
end

--[[
	/akespalda — editor completo por click (arrastrar arma + botones + paso).
	Archivo: [SISTEMAS]/armas-espalda/carmas.lua
]]
local DEFAULT_OFF = {
	[30] = { x = 0.15, y = -0.15, z = 0.34, rx = 205, ry = 189, rz = 4 },
	[31] = { x = -0.01, y = -0.14, z = 0.02, rx = 45, ry = 4, rz = 4 },
}

local edit = {
	on = false,
	weap = 30,
	step = 0.01,
	rstep = 5,
	mode = "pos",
	hover = nil,
	drag = nil,
	hits = {},
}

local function editCfg()
	return WEAPON_CONFIG[edit.weap]
end

local function applyEditLive()
	local data = players[localPlayer]
	if not data then return end
	for slot, weaponId in pairs(data.weapons) do
		if weaponId == edit.weap then
			data.states[slot] = nil
		end
	end
	refreshAttachments(localPlayer)
end

local function loadSavedOffsets()
	if not fileExists((EspaldaRoot or "") .. "offsets.xml") then return end
	local xml = xmlLoadFile((EspaldaRoot or "") .. "offsets.xml")
	if not xml then return end
	for _, node in ipairs(xmlNodeGetChildren(xml) or {}) do
		local id = tonumber(xmlNodeGetAttribute(node, "id"))
		local cfg = id and WEAPON_CONFIG[id]
		if cfg then
			cfg.x = tonumber(xmlNodeGetAttribute(node, "x")) or cfg.x
			cfg.y = tonumber(xmlNodeGetAttribute(node, "y")) or cfg.y
			cfg.z = tonumber(xmlNodeGetAttribute(node, "z")) or cfg.z
			cfg.rx = tonumber(xmlNodeGetAttribute(node, "rx")) or cfg.rx
			cfg.ry = tonumber(xmlNodeGetAttribute(node, "ry")) or cfg.ry
			cfg.rz = tonumber(xmlNodeGetAttribute(node, "rz")) or cfg.rz
		end
	end
	xmlUnloadFile(xml)
end

addEventHandler("onClientResourceStart", resourceRoot, function()
	loadSavedOffsets()
end)

local function roundN(v, n)
	local m = 10 ^ (n or 3)
	return math.floor(v * m + 0.5) / m
end

local function setAxis(axis, value)
	local cfg = editCfg()
	if not cfg then return end
	cfg[axis] = value
	if axis == "x" or axis == "y" or axis == "z" then
		cfg[axis] = roundN(cfg[axis], 4)
	else
		cfg[axis] = roundN(cfg[axis], 2)
	end
	applyEditLive()
end

local function nudgeAxis(axis, dir, big)
	local cfg = editCfg()
	if not cfg then return end
	local rot = (axis == "rx" or axis == "ry" or axis == "rz")
	local st = rot and edit.rstep or edit.step
	if big then st = st * 5 end
	setAxis(axis, (cfg[axis] or 0) + st * dir)
end

local function inBox(px, py, x, y, w, h)
	return px >= x and py >= y and px <= x + w and py <= y + h
end

local function cursorXY()
	if not isCursorShowing() then return -1, -1 end
	local cx, cy = getCursorPosition()
	if not cx then return -1, -1 end
	local sw, sh = guiGetScreenSize()
	return cx * sw, cy * sh
end

local function hit(id, x, y, w, h)
	edit.hits[#edit.hits + 1] = { id = id, x = x, y = y, w = w, h = h }
end

local function drawBtn(x, y, w, h, label, id, on)
	local mx, my = cursorXY()
	local hot = inBox(mx, my, x, y, w, h)
	if hot then edit.hover = id end
	hit(id, x, y, w, h)
	local bg = on and tocolor(22, 98, 210, 255) or (hot and tocolor(40, 80, 150, 240) or tocolor(16, 40, 90, 230))
	dxDrawRectangle(x, y, w, h, bg, false)
	dxDrawText(label, x, y, x + w, y + h, tocolor(255, 255, 255, 255), 1, "default-bold", "center", "center")
end

local function saveEdit()
	local cfg = editCfg()
	if not cfg then return end
	outputChatBox(string.format("#4EA6FF[Espalda] %s #FFFFFFx=%.3f y=%.3f z=%.3f rx=%.1f ry=%.1f rz=%.1f",
		cfg.name or "arma", cfg.x, cfg.y, cfg.z, cfg.rx, cfg.ry, cfg.rz), 255, 255, 255, true)
	triggerServerEvent("ArmasEspalda.saveOffsets", localPlayer, edit.weap, cfg.x, cfg.y, cfg.z, cfg.rx, cfg.ry, cfg.rz)
end

local function resetEdit()
	local d = DEFAULT_OFF[edit.weap]
	local cfg = editCfg()
	if not d or not cfg then return end
	cfg.x, cfg.y, cfg.z = d.x, d.y, d.z
	cfg.rx, cfg.ry, cfg.rz = d.rx, d.ry, d.rz
	applyEditLive()
end

local function setEditor(on)
	edit.on = on and true or false
	edit.drag = nil
	if edit.on then
		showCursor(true)
		outputChatBox("#4EA6FF[Espalda] #FFFFFFClick en botones o arrastra el arma. Click derecho = rotar.", 255, 255, 255, true)
	else
		showCursor(false)
		outputChatBox("#4EA6FF[Espalda] #FFFFFFEditor OFF.", 255, 255, 255, true)
	end
end

local function drawEditHud()
	if not edit.on then return end
	local cfg = editCfg()
	if not cfg then return end
	edit.hover = nil
	edit.hits = {}
	local sw, sh = guiGetScreenSize()
	local x, y, w = 16, sh * 0.14, 392
	local rowH, gap = 28, 6
	local h = 468
	dxDrawRectangle(x, y, w, h, tocolor(8, 16, 36, 240), false)
	dxDrawRectangle(x, y, w, 6, tocolor(22, 98, 210, 255), false)
	dxDrawText("EDITOR ESPALDA", x + 12, y + 10, x + w - 12, y + 32, tocolor(255, 255, 255, 255), 1, "default-bold", "left", "center")

	local ty = y + 40
	drawBtn(x + 12, ty, 90, 26, "AK-47", "weap_ak", edit.weap == 30)
	drawBtn(x + 108, ty, 70, 26, "M4", "weap_m4", edit.weap == 31)
	drawBtn(x + 188, ty, 88, 26, "MOVER", "mode_pos", edit.mode == "pos")
	drawBtn(x + 282, ty, 96, 26, "ROTAR", "mode_rot", edit.mode == "rot")

	ty = ty + 36
	dxDrawText("Cuánto se corre (pos)", x + 12, ty, x + w, ty + 18, tocolor(180, 200, 230, 255), 1, "default", "left", "center")
	ty = ty + 20
	local steps = { 0.001, 0.005, 0.01, 0.05, 0.1 }
	for i, v in ipairs(steps) do
		drawBtn(x + 12 + (i - 1) * 74, ty, 70, 24, tostring(v), "step_" .. v, math.abs(edit.step - v) < 0.0001)
	end

	ty = ty + 32
	dxDrawText("Cuánto se corre (rot)", x + 12, ty, x + w, ty + 18, tocolor(180, 200, 230, 255), 1, "default", "left", "center")
	ty = ty + 20
	local rsteps = { 1, 5, 15, 45 }
	for i, v in ipairs(rsteps) do
		drawBtn(x + 12 + (i - 1) * 92, ty, 86, 24, tostring(v) .. "°", "rstep_" .. v, math.abs(edit.rstep - v) < 0.01)
	end

	local function axisRow(label, axis, fmt, yy)
		dxDrawText(label, x + 12, yy, x + 48, yy + rowH, tocolor(255, 255, 255, 255), 1, "default-bold", "left", "center")
		drawBtn(x + 48, yy + 2, 36, 24, "<<", "n_" .. axis .. "_bb")
		drawBtn(x + 88, yy + 2, 36, 24, "<", "n_" .. axis .. "_b")
		dxDrawRectangle(x + 128, yy + 2, 120, 24, tocolor(12, 28, 64, 255), false)
		dxDrawText(string.format(fmt, cfg[axis] or 0), x + 128, yy + 2, x + 248, yy + 26, tocolor(255, 220, 90, 255), 1, "default-bold", "center", "center")
		drawBtn(x + 252, yy + 2, 36, 24, ">", "n_" .. axis .. "_a")
		drawBtn(x + 292, yy + 2, 36, 24, ">>", "n_" .. axis .. "_aa")
		drawBtn(x + 334, yy + 2, 44, 24, "0", "n_" .. axis .. "_0")
	end

	ty = ty + 36
	dxDrawText("Posición", x + 12, ty, x + w, ty + 18, tocolor(120, 190, 255, 255), 1, "default-bold", "left", "center")
	ty = ty + 20
	axisRow("X", "x", "%.3f", ty)
	ty = ty + rowH + gap
	axisRow("Y", "y", "%.3f", ty)
	ty = ty + rowH + gap
	axisRow("Z", "z", "%.3f", ty)

	ty = ty + rowH + 10
	dxDrawText("Rotación", x + 12, ty, x + w, ty + 18, tocolor(120, 190, 255, 255), 1, "default-bold", "left", "center")
	ty = ty + 20
	axisRow("RX", "rx", "%.1f", ty)
	ty = ty + rowH + gap
	axisRow("RY", "ry", "%.1f", ty)
	ty = ty + rowH + gap
	axisRow("RZ", "rz", "%.1f", ty)

	ty = ty + rowH + 14
	drawBtn(x + 12, ty, 118, 32, "GUARDAR", "save")
	drawBtn(x + 138, ty, 118, 32, "RESET", "reset")
	drawBtn(x + 264, ty, 114, 32, "CERRAR", "close")

	dxDrawText("Click izq + arrastrar = mover   |   Click der + arrastrar = rotar   |   Rueda = Z / RX",
		x + 12, y + h - 22, x + w - 12, y + h - 6, tocolor(170, 190, 220, 220), 1, "default", "left", "center")
end

addEventHandler("onClientRender", root, drawEditHud)

local function hitAt(mx, my)
	for i = #edit.hits, 1, -1 do
		local h = edit.hits[i]
		if inBox(mx, my, h.x, h.y, h.w, h.h) then
			return h.id
		end
	end
	return nil
end

local function onHit(id)
	if id == "weap_ak" then edit.weap = 30 return end
	if id == "weap_m4" then edit.weap = 31 return end
	if id == "mode_pos" then edit.mode = "pos" return end
	if id == "mode_rot" then edit.mode = "rot" return end
	if id == "save" then saveEdit() return end
	if id == "reset" then resetEdit() return end
	if id == "close" then setEditor(false) return end
	local s = id:match("^step_(.+)$")
	if s then edit.step = tonumber(s) or edit.step return end
	local rs = id:match("^rstep_(.+)$")
	if rs then edit.rstep = tonumber(rs) or edit.rstep return end
	local axis, kind = id:match("^n_([%w]+)_(.+)$")
	if axis and kind then
		if kind == "b" then nudgeAxis(axis, -1, false)
		elseif kind == "bb" then nudgeAxis(axis, -1, true)
		elseif kind == "a" then nudgeAxis(axis, 1, false)
		elseif kind == "aa" then nudgeAxis(axis, 1, true)
		elseif kind == "0" then
			local d = DEFAULT_OFF[edit.weap]
			if d then setAxis(axis, d[axis] or 0) end
		end
	end
end

addEventHandler("onClientClick", root, function(btn, state)
	if not edit.on then return end
	local mx, my = cursorXY()
	if state == "up" then
		edit.drag = nil
		return
	end
	if state ~= "down" then return end
	local id = hitAt(mx, my)
	if id then
		onHit(id)
		cancelEvent()
		return
	end
	edit.drag = { btn = btn, mx = mx, my = my }
	cancelEvent()
end)

addEventHandler("onClientCursorMove", root, function(_, _, ax, ay)
	if not edit.on or not edit.drag then return end
	local dx, dy = ax - edit.drag.mx, ay - edit.drag.my
	if math.abs(dx) < 1 and math.abs(dy) < 1 then return end
	edit.drag.mx, edit.drag.my = ax, ay
	local cfg = editCfg()
	if not cfg then return end
	local rot = (edit.drag.btn == "right") or (edit.mode == "rot" and edit.drag.btn == "left")
	if rot then
		cfg.rz = roundN(cfg.rz + dx * edit.rstep * 0.12, 2)
		cfg.rx = roundN(cfg.rx - dy * edit.rstep * 0.12, 2)
	else
		cfg.x = roundN(cfg.x + dx * edit.step * 0.35, 4)
		cfg.z = roundN(cfg.z - dy * edit.step * 0.35, 4)
		if getKeyState("lshift") or getKeyState("rshift") then
			cfg.y = roundN(cfg.y - dy * edit.step * 0.35, 4)
		end
	end
	applyEditLive()
end)

addEventHandler("onClientKey", root, function(key, down)
	if not edit.on or not down then return end
	if key == "mouse_wheel_up" or key == "mouse_wheel_down" then
		local dir = (key == "mouse_wheel_up") and 1 or -1
		if edit.mode == "rot" then
			nudgeAxis("rx", dir, false)
		else
			nudgeAxis("z", dir, false)
		end
		cancelEvent()
	elseif key == "escape" then
		setEditor(false)
		cancelEvent()
	end
end)

addCommandHandler("akespalda", function(_, cmd, a)
	cmd = tostring(cmd or ""):lower()
	if cmd == "" then
		if getPedWeapon(localPlayer, 5) == 31 or getPedWeapon(localPlayer) == 31 then
			edit.weap = 31
		else
			edit.weap = 30
		end
		setEditor(not edit.on)
		return
	end
	if cmd == "ak" then edit.weap = 30 setEditor(true) return end
	if cmd == "m4" then edit.weap = 31 setEditor(true) return end
	if cmd == "save" then saveEdit() return end
	if cmd == "reset" then resetEdit() return end
	outputChatBox("#4EA6FF[Espalda] #FFFFFF/akespalda  — editor por click", 255, 255, 255, true)
end)
