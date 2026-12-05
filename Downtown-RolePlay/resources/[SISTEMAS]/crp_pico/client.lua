--[[ Bastón de evento. No toca armas-espalda. ]]

local MODEL = 333 -- cane GTA; se reemplaza con baston.dff/txd
local DATA = "picoEvent"
local objects = {}
local attachedBone = {}
local preview = false

local DEFAULT_OFF = {
	bone = "spine",
	x = 0.180,
	y = -0.140,
	z = 0.050,
	rx = 50,
	ry = 90,
	rz = 0,
}

local off = {
	bone = DEFAULT_OFF.bone,
	x = DEFAULT_OFF.x,
	y = DEFAULT_OFF.y,
	z = DEFAULT_OFF.z,
	rx = DEFAULT_OFF.rx,
	ry = DEFAULT_OFF.ry,
	rz = DEFAULT_OFF.rz,
}

local edit = {
	on = false,
	mode = "pos",
	step = 0.01,
	rstep = 5,
	drag = nil,
	hits = {},
	hover = nil,
}

local BONES = {
	{ id = "spine", label = "Espalda" },
	{ id = "left-shoulder", label = "Hombro L" },
	{ id = "right-shoulder", label = "Hombro R" },
	{ id = "left-hip", label = "Cadera L" },
	{ id = "right-hip", label = "Cadera R" },
}

local function attachReady()
	local r = getResourceFromName("crp_attach")
	return r and getResourceState(r) == "running" and exports.crp_attach and exports.crp_attach.attach
end

local function loadModel()
	local txd = engineLoadTXD("baston.txd")
	if txd then
		engineImportTXD(txd, MODEL)
	end
	local dff = engineLoadDFF("baston.dff")
	if not dff then
		dff = engineLoadDFF("baston.dff", 0)
	end
	if dff then
		if not engineReplaceModel(dff, MODEL) then
			engineReplaceModel(dff, MODEL, true)
		end
	end
end

local function detachObj(obj)
	if isElement(obj) and attachReady() and exports.crp_attach.isAttached and exports.crp_attach:isAttached(obj) then
		pcall(function()
			exports.crp_attach:detach(obj)
		end)
	end
end

local function destroyFor(player)
	local obj = objects[player]
	objects[player] = nil
	attachedBone[player] = nil
	if isElement(obj) then
		detachObj(obj)
		destroyElement(obj)
	end
end

local function canShow(player)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	if isPedDead(player) then
		return false
	end
	if player == localPlayer and edit.on then
		return true
	end
	if isPedInVehicle(player) then
		return false
	end
	if preview and player == localPlayer then
		return true
	end
	return getElementData(player, DATA) == true
end

local function attachNow(player, obj)
	if not attachReady() or not isElement(obj) then
		return
	end
	exports.crp_attach:attach(obj, player, off.bone, off.x, off.y, off.z, off.rx, off.ry, off.rz)
	attachedBone[player] = off.bone
end

local function applyOffsets(obj)
	if not isElement(obj) or not attachReady() then
		return
	end
	exports.crp_attach:setPositionOffset(obj, off.x, off.y, off.z)
	exports.crp_attach:setRotationOffset(obj, off.rx, off.ry, off.rz)
end

local ensureFor

local function applyLive()
	ensureFor(localPlayer)
end

ensureFor = function(player)
	if not canShow(player) then
		destroyFor(player)
		return
	end
	local obj = objects[player]
	if not isElement(obj) then
		local x, y, z = getElementPosition(player)
		obj = createObject(MODEL, x, y, z)
		if not obj then
			return
		end
		setElementCollisionsEnabled(obj, false)
		setElementDoubleSided(obj, true)
		setObjectScale(obj, 1)
		objects[player] = obj
		attachedBone[player] = nil
		attachNow(player, obj)
	else
		local attached = attachReady() and exports.crp_attach.isAttached and exports.crp_attach:isAttached(obj)
		if attachedBone[player] == off.bone and attached then
			applyOffsets(obj)
		else
			if attached then
				detachObj(obj)
			end
			attachNow(player, obj)
		end
	end
	setElementInterior(obj, getElementInterior(player))
	setElementDimension(obj, getElementDimension(player))
end

local function refreshAll()
	for _, p in ipairs(getElementsByType("player")) do
		ensureFor(p)
	end
	for player, obj in pairs(objects) do
		if not isElement(player) or not isElement(obj) or not canShow(player) then
			destroyFor(player)
		end
	end
end

local function roundN(n, d)
	local m = 10 ^ (d or 2)
	return math.floor(n * m + 0.5) / m
end

local function inBox(px, py, x, y, w, h)
	return px >= x and py >= y and px <= x + w and py <= y + h
end

local function cursorXY()
	if not isCursorShowing() then
		return -1, -1
	end
	local cx, cy = getCursorPosition()
	if not cx then
		return -1, -1
	end
	local sw, sh = guiGetScreenSize()
	return cx * sw, cy * sh
end

local function hit(id, x, y, w, h)
	edit.hits[#edit.hits + 1] = { id = id, x = x, y = y, w = w, h = h }
end

local HUD_FONT = "default"
local HUD_SCALE = 1

local function hudH()
	return dxGetFontHeight(HUD_SCALE, HUD_FONT)
end

local function hudW(text)
	return dxGetTextWidth(tostring(text or ""), HUD_SCALE, HUD_FONT)
end

local function drawTok(x, y, label, id, on)
	local h = hudH()
	local w = hudW(label)
	local mx, my = cursorXY()
	local hot = id and inBox(mx, my, x, y, w, h)
	if hot then
		edit.hover = id
	end
	if id then
		hit(id, x, y, w, h)
	end
	local col = tocolor(255, 255, 255, 255)
	if on then
		col = tocolor(160, 220, 255, 255)
	elseif hot then
		col = tocolor(255, 230, 120, 255)
	end
	dxDrawText(label, x, y, x + w, y + h, col, HUD_SCALE, HUD_FONT, "left", "top", false, false, true)
	return x + w
end

local function drawLineRight(right, y, parts)
	local total = 0
	local widths = {}
	for i = 1, #parts do
		widths[i] = hudW(parts[i][1])
		total = total + widths[i]
	end
	local x = right - total
	for i = 1, #parts do
		local p = parts[i]
		if p[2] then
			drawTok(x, y, p[1], p[2], p[3])
		else
			dxDrawText(p[1], x, y, x + widths[i], y + hudH(), tocolor(255, 255, 255, 255), HUD_SCALE, HUD_FONT, "left", "top", false, false, true)
		end
		x = x + widths[i]
	end
end

local function fmtAxis(axis)
	if axis == "rx" or axis == "ry" or axis == "rz" then
		return string.format("%.1f", off[axis])
	end
	return string.format("%.3f", off[axis])
end

local function axisParts(axis, label)
	return {
		{ "  " .. label .. ": " },
		{ fmtAxis(axis) },
		{ " " },
		{ "<<", axis .. "_ll" },
		{ " " },
		{ "<", axis .. "_l" },
		{ " " },
		{ ">", axis .. "_a" },
		{ " " },
		{ ">>", axis .. "_aa" },
		{ " " },
		{ "0", axis .. "_0" },
	}
end

local function drawEditHud()
	if not edit.on then
		return
	end
	edit.hover = nil
	edit.hits = {}
	local sw, sh = guiGetScreenSize()
	local lh = hudH()
	local right = sw - 8
	-- Misma franja que PING/FPS/MTA:SA 1.6: justo encima, misma fuente y tamaño.
	local yMta = sh - lh - 3
	local y3 = yMta - lh
	local y2 = y3 - lh
	local y1 = y2 - lh

	local bones = {}
	for i, b in ipairs(BONES) do
		if i == 1 then
			bones[#bones + 1] = { "PICO  " }
			bones[#bones + 1] = { b.label, "bone_" .. b.id, off.bone == b.id }
		else
			bones[#bones + 1] = { "  " }
			bones[#bones + 1] = { b.label, "bone_" .. b.id, off.bone == b.id }
		end
	end
	bones[#bones + 1] = { "  " }
	bones[#bones + 1] = { "MOVER", "mode_pos", edit.mode == "pos" }
	bones[#bones + 1] = { "  " }
	bones[#bones + 1] = { "ROTAR", "mode_rot", edit.mode == "rot" }
	bones[#bones + 1] = { "  " }
	bones[#bones + 1] = { "RESET", "reset" }
	bones[#bones + 1] = { "  " }
	bones[#bones + 1] = { "GUARDAR", "save" }
	bones[#bones + 1] = { "  " }
	bones[#bones + 1] = { "CERRAR", "close" }
	drawLineRight(right, y1, bones)

	local pos = { { "X/Y/Z" } }
	for _, a in ipairs({ "x", "y", "z" }) do
		local extra = axisParts(a, a:upper())
		for i = 1, #extra do
			pos[#pos + 1] = extra[i]
		end
	end
	pos[#pos + 1] = { "  " }
	for _, v in ipairs({ 0.001, 0.005, 0.01, 0.05, 0.1 }) do
		pos[#pos + 1] = { " " }
		pos[#pos + 1] = { tostring(v), "step_" .. v, math.abs(edit.step - v) < 0.0001 }
	end
	drawLineRight(right, y2, pos)

	local rot = { { "RX/RY/RZ" } }
	for _, a in ipairs({ "rx", "ry", "rz" }) do
		local extra = axisParts(a, a:upper())
		for i = 1, #extra do
			rot[#rot + 1] = extra[i]
		end
	end
	rot[#rot + 1] = { "  " }
	for _, v in ipairs({ 1, 5, 15, 45 }) do
		rot[#rot + 1] = { " " }
		rot[#rot + 1] = { tostring(v) .. "°", "rstep_" .. v, math.abs(edit.rstep - v) < 0.01 }
	end
	drawLineRight(right, y3, rot)
end

local function setEditor(on)
	edit.on = on and true or false
	edit.drag = nil
	preview = edit.on
	showCursor(edit.on)
	if edit.on then
		applyLive()
		outputChatBox("#4EA6FF[Pico] #FFFFFFEditor ON. Vas viendo el cambio. RESET vuelve a la pos inicial.", 255, 255, 255, true)
	else
		if getElementData(localPlayer, DATA) ~= true then
			destroyFor(localPlayer)
		else
			ensureFor(localPlayer)
		end
		outputChatBox("#4EA6FF[Pico] #FFFFFFEditor OFF.", 255, 255, 255, true)
	end
end

local function saveEdit()
	triggerServerEvent("pico:saveOff", localPlayer, off.bone, off.x, off.y, off.z, off.rx, off.ry, off.rz)
	outputChatBox(string.format("#4EA6FF[Pico] #FFFFFFbone=%s x=%.3f y=%.3f z=%.3f rx=%.1f ry=%.1f rz=%.1f",
		off.bone, off.x, off.y, off.z, off.rx, off.ry, off.rz), 255, 255, 255, true)
end

local function resetEdit()
	off.bone = DEFAULT_OFF.bone
	off.x, off.y, off.z = DEFAULT_OFF.x, DEFAULT_OFF.y, DEFAULT_OFF.z
	off.rx, off.ry, off.rz = DEFAULT_OFF.rx, DEFAULT_OFF.ry, DEFAULT_OFF.rz
	applyLive()
	outputChatBox("#4EA6FF[Pico] #FFFFFFPosición inicial restaurada.", 255, 255, 255, true)
end

local function nudge(axis, dir, big)
	local rot = axis == "rx" or axis == "ry" or axis == "rz"
	local step = rot and (big and edit.rstep * 3 or edit.rstep) or (big and edit.step * 5 or edit.step)
	off[axis] = roundN(off[axis] + dir * step, rot and 2 or 4)
	applyLive()
end

local function onHit(id)
	if id == "mode_pos" then
		edit.mode = "pos"
	elseif id == "mode_rot" then
		edit.mode = "rot"
	elseif id == "save" then
		saveEdit()
	elseif id == "reset" then
		resetEdit()
	elseif id == "close" then
		setEditor(false)
	elseif tostring(id):sub(1, 5) == "bone_" then
		off.bone = tostring(id):sub(6)
		applyLive()
	elseif tostring(id):sub(1, 5) == "step_" then
		edit.step = tonumber(tostring(id):sub(6)) or edit.step
	elseif tostring(id):sub(1, 6) == "rstep_" then
		edit.rstep = tonumber(tostring(id):sub(7)) or edit.rstep
	else
		local axis, kind = tostring(id):match("^(r?[xyz])_(.+)$")
		if axis == "x" or axis == "y" or axis == "z" or axis == "rx" or axis == "ry" or axis == "rz" then
			if kind == "ll" then
				nudge(axis, -1, true)
			elseif kind == "l" then
				nudge(axis, -1, false)
			elseif kind == "a" then
				nudge(axis, 1, false)
			elseif kind == "aa" then
				nudge(axis, 1, true)
			elseif kind == "0" then
				off[axis] = DEFAULT_OFF[axis] or 0
				applyLive()
			end
		end
	end
end

addEventHandler("onClientRender", root, function()
	if edit.on then
		drawEditHud()
	end
end, true, "low-4")

addEventHandler("onClientClick", root, function(btn, state)
	if not edit.on then
		return
	end
	local mx, my = cursorXY()
	if state == "up" then
		edit.drag = nil
		return
	end
	if state ~= "down" then
		return
	end
	for i = #edit.hits, 1, -1 do
		local h = edit.hits[i]
		if inBox(mx, my, h.x, h.y, h.w, h.h) then
			onHit(h.id)
			cancelEvent()
			return
		end
	end
	edit.drag = { btn = btn, mx = mx, my = my }
	cancelEvent()
end)

addEventHandler("onClientCursorMove", root, function(_, _, ax, ay)
	if not edit.on or not edit.drag then
		return
	end
	local dx, dy = ax - edit.drag.mx, ay - edit.drag.my
	if math.abs(dx) < 1 and math.abs(dy) < 1 then
		return
	end
	edit.drag.mx, edit.drag.my = ax, ay
	local rot = (edit.drag.btn == "right") or (edit.mode == "rot" and edit.drag.btn == "left")
	if rot then
		off.rz = roundN(off.rz + dx * edit.rstep * 0.12, 2)
		off.rx = roundN(off.rx - dy * edit.rstep * 0.12, 2)
	else
		off.x = roundN(off.x + dx * edit.step * 0.35, 4)
		off.z = roundN(off.z - dy * edit.step * 0.35, 4)
		if getKeyState("lshift") or getKeyState("rshift") then
			off.y = roundN(off.y - dy * edit.step * 0.35, 4)
		end
	end
	applyLive()
end)

addEventHandler("onClientKey", root, function(key, down)
	if not edit.on or not down then
		return
	end
	if key == "mouse_wheel_up" or key == "mouse_wheel_down" then
		local dir = (key == "mouse_wheel_up") and 1 or -1
		if edit.mode == "rot" then
			nudge("rx", dir, false)
		else
			nudge("z", dir, false)
		end
		cancelEvent()
	elseif key == "escape" then
		setEditor(false)
		cancelEvent()
	end
end)

addCommandHandler("picoeditar", function()
	setEditor(not edit.on)
end)

addEvent("pico:state", true)
addEventHandler("pico:state", resourceRoot, function(on, newOff)
	if edit.on then
		return
	end
	if type(newOff) == "table" then
		off.bone = newOff.bone or off.bone
		off.x = tonumber(newOff.x) or off.x
		off.y = tonumber(newOff.y) or off.y
		off.z = tonumber(newOff.z) or off.z
		off.rx = tonumber(newOff.rx) or off.rx
		off.ry = tonumber(newOff.ry) or off.ry
		off.rz = tonumber(newOff.rz) or off.rz
	end
	refreshAll()
end)

addEvent("pico:syncOff", true)
addEventHandler("pico:syncOff", resourceRoot, function(newOff)
	if type(newOff) ~= "table" or edit.on then
		return
	end
	off.bone = newOff.bone or off.bone
	off.x = tonumber(newOff.x) or off.x
	off.y = tonumber(newOff.y) or off.y
	off.z = tonumber(newOff.z) or off.z
	off.rx = tonumber(newOff.rx) or off.rx
	off.ry = tonumber(newOff.ry) or off.ry
	off.rz = tonumber(newOff.rz) or off.rz
	refreshAll()
end)

addEventHandler("onClientElementDataChange", root, function(name)
	if name == DATA and getElementType(source) == "player" then
		ensureFor(source)
	end
end)

addEventHandler("onClientPlayerVehicleEnter", root, function()
	if edit.on and source == localPlayer then
		return
	end
	destroyFor(source)
end)

addEventHandler("onClientPlayerVehicleExit", root, function()
	ensureFor(source)
end)

addEventHandler("onClientPlayerWasted", root, function()
	destroyFor(source)
end)

addEventHandler("onClientPlayerSpawn", root, function()
	setTimer(ensureFor, 400, 1, source)
end)

addEventHandler("onClientPlayerQuit", root, function()
	destroyFor(source)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	loadModel()
	setTimer(refreshAll, 500, 1)
	setTimer(refreshAll, 2500, 1)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	for player in pairs(objects) do
		destroyFor(player)
	end
end)
