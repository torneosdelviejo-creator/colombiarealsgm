local CARTEL_POS = { x = 1481.1982421875, y = -1762.935546875, z = 18.7890625 }
local DRAW_DISTANCE = 50
local DRAW_DIST_SQ = DRAW_DISTANCE * DRAW_DISTANCE
local ACTIVATE_DISTANCE = 55
local ACTIVATE_DIST_SQ = ACTIVATE_DISTANCE * ACTIVATE_DISTANCE
local PROXIMITY_DISTANCE = 4
local PROXIMITY_DIST_SQ = PROXIMITY_DISTANCE * PROXIMITY_DISTANCE
local CHECK_INTERVAL_MS = 400

local elements = {
	{
		t = "BIENVENID@ A COLOMBIA REALS",
		f = dxCreateFont("font/WheelTurn.ttf", 12) or "default-bold",
		s = 1.0,
		c = tocolor(255, 255, 255, 255),
		normalColor = tocolor(255, 255, 255, 255),
		highlightColor = tocolor(255, 0, 0, 255),
		z = 0.7,
		p = CARTEL_POS,
		m = 0.003,
		shadow = true,
		active = false,
	},
	{
		t = "Creado el 08 de Abril de 2025",
		f = dxCreateFont("font/Roboto-Light.ttf", 10) or "default",
		s = 0.4,
		c = tocolor(200, 200, 200, 255),
		normalColor = tocolor(200, 200, 200, 255),
		highlightColor = tocolor(255, 0, 0, 255),
		z = 0.5,
		p = CARTEL_POS,
		m = 0.003,
		shadow = true,
		active = false,
	},
	{
		i = "font/logo.png",
		sz = 50,
		z = 1.3,
		p = CARTEL_POS,
		m = 0.003,
		active = false,
	},
}

local renderAttached = false
local renderCartel

local function getPlayerDistSq()
	local px, py, pz = getElementPosition(localPlayer)
	local dx = px - CARTEL_POS.x
	local dy = py - CARTEL_POS.y
	local dz = pz - CARTEL_POS.z
	return dx * dx + dy * dy + dz * dz
end

local function applyAnimation(el)
	return math.sin(getTickCount() * el.m) * 0.2
end

local function drawTxt(el, cx, cy, cz)
	local sx, sy = getScreenFromWorldPosition(el.p.x, el.p.y, el.p.z + el.z, 0.05)
	if not sx or not sy then
		return
	end

	local dist = getDistanceBetweenPoints3D(cx, cy, cz, el.p.x, el.p.y, el.p.z)
	local scale = math.max(el.s / (dist / 10), 0.5)

	if el.shadow then
		dxDrawText(el.t, sx - 101, sy - 51, sx + 101, sy + 51, tocolor(0, 0, 0, 200), scale, el.f, "center", "center")
	end
	dxDrawText(el.t, sx - 100, sy - 50, sx + 100, sy + 50, el.c, scale, el.f, "center", "center")
end

local function drawImg(el, cx, cy, cz)
	local sx, sy = getScreenFromWorldPosition(el.p.x, el.p.y, el.p.z + el.z, 0.05)
	if not sx or not sy then
		return
	end

	local dist = getDistanceBetweenPoints3D(cx, cy, cz, el.p.x, el.p.y, el.p.z)
	local size = math.max(el.sz / (dist / 10), 20)
	dxDrawImage(sx - size / 2, sy - size / 2, size, size, el.i)
end

local function updateProximity(el, distSq)
	if distSq <= PROXIMITY_DIST_SQ then
		if not el.active and el.normalColor then
			el.active = true
			el.c = el.highlightColor
		end
	else
		if el.active and el.normalColor then
			el.active = false
			el.c = el.normalColor
		end
	end
end

local function setRenderActive(active)
	if active and not renderAttached then
		addEventHandler("onClientRender", root, renderCartel)
		renderAttached = true
	elseif not active and renderAttached then
		removeEventHandler("onClientRender", root, renderCartel)
		renderAttached = false
	end
end

renderCartel = function()
	local cx, cy, cz = getElementPosition(localPlayer)
	local playerDistSq = getPlayerDistSq()

	if playerDistSq > DRAW_DIST_SQ then
		return
	end

	for i = 1, #elements do
		local el = elements[i]
		updateProximity(el, playerDistSq)

		if el.t then
			drawTxt(el, cx, cy, cz)
		elseif el.i then
			drawImg(el, cx, cy, cz)
		end
	end
end

local function checkCartelRange()
	if not isElement(localPlayer) then
		return
	end
	setRenderActive(getPlayerDistSq() <= ACTIVATE_DIST_SQ)
end

addEventHandler("onClientResourceStart", resourceRoot, function()
	checkCartelRange()
	setTimer(checkCartelRange, CHECK_INTERVAL_MS, 0)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	setRenderActive(false)
end)
