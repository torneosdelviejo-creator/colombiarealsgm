--[[
  Peaje texts 3D — optimizado:
  - Sin texto de aeropuerto (eso activaba render lejos del peaje)
  - Timer 500ms + cache de cercanos (no re-scan en cada frame)
  - Render solo mientras hay algo visible
]]
local fuente = dxCreateFont("modules/peaje/font.ttf", 12)
local VIEW_DIST = 22
local VIEW_DIST_SQ = VIEW_DIST * VIEW_DIST
local CHECK_MS = 500
local DRAW_SCALE = 1.7

local pickups_infos = {
	{ info = "#FF8F00¡Precaución, zona de peajes!\n#FF0000¡Disminuye tu velocidad!", 96.8271484375, -1538.369140625, 5.9703030586243 + 0.5, r = 255, g = 255, b = 255 },
	{ info = "#FF8F00¡Precaución, zona de peajes!\n#FF0000¡Disminuye tu velocidad!", -9.9658203125, -1519.302734375, 2.4044380187988 + 0.5, r = 255, g = 255, b = 255 },
	{ info = "#00FF9BLista de precios actualizada:\n#FFFFFFCarros, camiones, buses y trailers:#0DD300$170,000 COL.\n#FFFFFFMotocicletas: #0DD300Servicio gratuito.", 57.76171875, -1532.7763671875, 5.2326073646545 + 0.5, r = 255, g = 255, b = 255 },
	{ info = "#00FF9BLista de precios actualizada:\n#FFFFFFCarros, camiones, buses y trailers:#0DD300$170,000 COL.\n#FFFFFFMotocicletas: #0DD300Servicio gratuito.", 29.8359375, -1527.9873046875, 5.1069622039795 + 0.5, r = 255, g = 255, b = 255 },
}

local font = (isElement(fuente) and fuente) or "default-bold"
for i = 1, #pickups_infos do
	local v = pickups_infos[i]
	v.plain = v.info:gsub("#%x%x%x%x%x%x", "")
	v.color = tocolor(v.r, v.g, v.b, 255)
	v.zDraw = v[3] + 0.5
end

local renderActive = false
local nearby = {}

local function drawPeajeInfos()
	local list = nearby
	local n = #list
	if n == 0 then
		return
	end
	for i = 1, n do
		local v = list[i]
		local sx, sy = getScreenFromWorldPosition(v[1], v[2], v.zDraw)
		if sx and sy then
			dxDrawText(v.plain, sx + 1, sy + 1, sx + 1, sy + 1, tocolor(0, 0, 0, 255), DRAW_SCALE, font, "center", "center", false, false, false, true)
			dxDrawText(v.info, sx, sy, sx, sy, v.color, DRAW_SCALE, font, "center", "center", false, false, false, true)
		end
	end
end

local function setPeajeRender(active)
	if active and not renderActive then
		renderActive = true
		addEventHandler("onClientRender", root, drawPeajeInfos, false, "low")
	elseif not active and renderActive then
		renderActive = false
		removeEventHandler("onClientRender", root, drawPeajeInfos)
	end
end

local function checkPeajeProximity()
	local px, py, pz = getElementPosition(localPlayer)
	local out = {}
	local n = 0
	for i = 1, #pickups_infos do
		local v = pickups_infos[i]
		local dx = px - v[1]
		local dy = py - v[2]
		local dz = pz - v[3]
		if (dx * dx + dy * dy + dz * dz) < VIEW_DIST_SQ then
			n = n + 1
			out[n] = v
		end
	end
	nearby = out
	setPeajeRender(n > 0)
end

setTimer(checkPeajeProximity, CHECK_MS, 0)
