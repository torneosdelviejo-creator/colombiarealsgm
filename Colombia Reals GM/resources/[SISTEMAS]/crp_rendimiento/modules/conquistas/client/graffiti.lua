--[[
	Graffiti 3D:
	1) Tras conquista: si hay graffiti enemigo -> borrar manteniendo spray.
	2) Panel derecha: rotacion/tamano sin tapar la preview.
	3) Mantener spray cerca de la pared; progreso persistente si se aleja.
]]

local SPRAY_WEAPON = 41

local sw, sh = guiGetScreenSize()
local scale = math.max(0.65, sh / 1080)
local floor = math.floor
local ceil = math.ceil
local sin, cos = math.sin, math.cos
local rad = math.rad

local fontUI = dxCreateFont("files/fonts/Roboto-Bold.ttf", ceil(scale * 14), false, "cleartype_natural") or "default-bold"
local fontBody = dxCreateFont("files/fonts/Roboto-Regular.ttf", ceil(scale * 12), false, "cleartype_natural") or "default"
local fontSmall = dxCreateFont("files/fonts/Roboto-Medium.ttf", ceil(scale * 11), false, "cleartype_natural") or "default"
local fontGraffiti = nil
local loadingTex = nil
local skullTex = nil
local pinTex = nil
local zonePins = {}

local cfg = {
	holdTime = 10,
	eraseTime = 15,
	cleanWait = 3,
	maxDist = 4.5,
	scaleMin = 0.6,
	scaleMax = 2.5,
	pinDist = 10,
}

local graffitis = {}
local pendingSpray = nil
local placeMode = false
local placeWall = nil
local placeRot = 0
local placeScale = 1.0
local SCALE_STEP = 0.15
local holding = false
local lastHoldTick = 0
local lastSyncTick = 0
local lastSprayAt = 0
local hits = {}
local threat = nil -- { graffiti, painters, ownerFaction, areaId, canClean, ... }
local cleanWait = nil -- { areaId, endsAt, waitSec, x,y,z }
local inZoneWeapons = false
local allowedWeapons = { [0] = true, [3] = true, [4] = true, [5] = true, [6] = true, [41] = true }

local function clampScale(v)
	v = tonumber(v) or 1
	return math.max(cfg.scaleMin, math.min(cfg.scaleMax, v))
end

local function ensureLoadingTex()
	if isElement(loadingTex) then
		return loadingTex
	end
	if fileExists("files/assets/loading.png") then
		loadingTex = dxCreateTexture("files/assets/loading.png")
	end
	return loadingTex
end

local function ensurePin()
	if isElement(pinTex) then
		return pinTex
	end
	if fileExists("files/assets/zone_pin.png") then
		pinTex = dxCreateTexture("files/assets/zone_pin.png", "argb", true, "clamp")
	end
	return pinTex
end

local function ensureSkull()
	if isElement(skullTex) then
		return skullTex
	end
	if fileExists("files/assets/skull.png") then
		skullTex = dxCreateTexture("files/assets/skull.png")
	end
	return skullTex
end

local function isVerticalWall(nx, ny, nz)
	nx, ny, nz = tonumber(nx) or 0, tonumber(ny) or 0, tonumber(nz) or 0
	local len = math.sqrt(nx * nx + ny * ny + nz * nz)
	if len < 0.01 then
		return false
	end
	-- piso/techo: normal casi vertical; pared: |nz| bajo
	return math.abs(nz / len) < 0.62
end

local function applyWorldSize(g)
	if not g then
		return
	end
	local s = clampScale(g.scale or 1)
	g.scale = s
	local baseW = math.max(1.8, math.min(6.0, #tostring(g.text or "") * 0.28))
	g.worldW = baseW * s
	g.worldH = g.worldW * (g._aspect or 0.35)
	g._drawDirty = true
end

local function applyPreviewSize(preview)
	if not preview then
		return
	end
	preview.scale = placeScale
	applyWorldSize(preview)
end

local function ensureFont()
	if isElement(fontGraffiti) then
		return fontGraffiti
	end
	fontGraffiti = dxCreateFont("files/fonts/Roboto-Bold.ttf", 48, false, "cleartype_natural") or "default-bold"
	return fontGraffiti
end

local function destroyGraffitiTexture(g)
	if g and isElement(g.texture) then
		destroyElement(g.texture)
		g.texture = nil
	end
end

local function buildGraffitiTexture(g)
	destroyGraffitiTexture(g)
	local font = ensureFont()
	local text = tostring(g.text or "FACCION")
	local tw = dxGetTextWidth(text, 1, font) or 200
	local th = isElement(font) and dxGetFontHeight(1, font) or 48
	local pad = 16
	local w = math.min(1024, math.max(128, math.ceil(tw + pad * 2)))
	local h = math.min(256, math.max(64, math.ceil(th + pad * 2)))
	local rt = dxCreateRenderTarget(w, h, true)
	if not isElement(rt) then
		return
	end
	dxSetRenderTarget(rt, true)
	dxDrawText(text, 2, 2, w + 2, h + 2, tocolor(0, 0, 0, 180), 1, font, "center", "center", false, false, false, true)
	dxDrawText(text, 0, 0, w, h, tocolor(g.r or 255, g.g or 255, g.b or 255, 255), 1, font, "center", "center", false, false, false, true)
	dxSetRenderTarget()
	local tex = rt
	local pixels = dxGetTexturePixels(rt)
	if pixels then
		local baked = dxCreateTexture(pixels)
		if isElement(baked) then
			destroyElement(rt)
			tex = baked
		end
	end
	g.texture = tex
	g._aspect = h / w
	applyWorldSize(g)
end

local function normalize(x, y, z)
	local len = math.sqrt(x * x + y * y + z * z)
	if len < 0.0001 then
		return 0, 0, 1
	end
	return x / len, y / len, z / len
end

local function cross(ax, ay, az, bx, by, bz)
	return ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
end

local function cacheDrawVerts(g)
	if not g._drawDirty and g._x1 then
		return
	end
	local nx, ny, nz = normalize(g.nx or 0, g.ny or 0, g.nz or 1)
	-- un poco más separado de la pared para no z-fight (parpadeo)
	local ox = (g.x or 0) + nx * 0.11
	local oy = (g.y or 0) + ny * 0.11
	local oz = (g.z or 0) + nz * 0.11
	local hx, hy, hz = -ny, nx, 0
	local hlen = math.sqrt(hx * hx + hy * hy)
	if hlen < 0.001 then
		hx, hy, hz = 1, 0, 0
	else
		hx, hy, hz = hx / hlen, hy / hlen, 0
	end
	local vx, vy, vz = cross(nx, ny, nz, hx, hy, hz)
	local ang = rad(tonumber(g.rot) or 0)
	local c, s = cos(ang), sin(ang)
	local rx = hx * c + vx * s
	local ry = hy * c + vy * s
	local rz = hz * c + vz * s
	local ux = -hx * s + vx * c
	local uy = -hy * s + vy * c
	local uz = -hz * s + vz * c
	local halfW = (g.worldW or 2.5) * 0.5
	local halfH = (g.worldH or 0.7) * 0.5
	g._x1 = ox - rx * halfW + ux * halfH
	g._y1 = oy - ry * halfW + uy * halfH
	g._z1 = oz - rz * halfW + uz * halfH
	g._x2 = ox + rx * halfW - ux * halfH
	g._y2 = oy + ry * halfW - uy * halfH
	g._z2 = oz + rz * halfW - uz * halfH
	g._fx, g._fy, g._fz = ox + nx, oy + ny, oz + nz
	g._px, g._py, g._pz = ox, oy, oz + 0.55
	g._drawDirty = false
end

local function graffitiAlpha(g)
	if g.erasing then
		local remain = math.max(0, math.min(1, tonumber(g.progress) or 0))
		return math.floor(remain * 255)
	end
	if g.incomplete or g.isPreview then
		local prog = math.max(0, math.min(1, tonumber(g.progress) or 0))
		return math.floor(55 + prog * 200)
	end
	return 255
end

local function isOwnerGraffiti(g)
	if not g or g.incomplete or g.isPreview or g.erasing then
		return true
	end
	local owner = tonumber(g.ownerFactionId) or 0
	local fac = tonumber(g.factionId) or 0
	if owner == 0 or fac == 0 then
		return true
	end
	return owner == fac
end

local function drawOne(g)
	if not g or not isElement(g.texture) then
		return
	end
	if not isOwnerGraffiti(g) then
		return
	end
	cacheDrawVerts(g)
	dxDrawMaterialLine3D(
		g._x1, g._y1, g._z1,
		g._x2, g._y2, g._z2,
		g.texture,
		g.worldW or 2.5,
		tocolor(255, 255, 255, graffitiAlpha(g)),
		g._fx, g._fy, g._fz
	)
end

local nearbyList = {}
local nearbyTick = 0
local DRAW_DIST2 = 48 * 48
local OVERLAP2 = 1.6 * 1.6

local function refreshNearby(px, py, pz)
	local now = getTickCount()
	if now - nearbyTick < 220 then
		return
	end
	nearbyTick = now
	local raw = {}
	for id, g in pairs(graffitis) do
		if g and g.x and isOwnerGraffiti(g) then
			local dx, dy, dz = px - (g.x or 0), py - (g.y or 0), pz - (g.z or 0)
			local d2 = dx * dx + dy * dy + dz * dz
			if d2 <= DRAW_DIST2 then
				raw[#raw + 1] = { g = g, d2 = d2, id = tonumber(id) or id }
			end
		end
	end
	-- Un graffiti por pared: si hay dos muy juntos, gana el del dueño (completo).
	table.sort(raw, function(a, b)
		return a.d2 < b.d2
	end)
	local kept = {}
	for i = 1, #raw do
		local a = raw[i]
		local overlap = false
		for k = 1, #kept do
			local b = kept[k]
			local dx = (a.g.x or 0) - (b.g.x or 0)
			local dy = (a.g.y or 0) - (b.g.y or 0)
			local dz = (a.g.z or 0) - (b.g.z or 0)
			if dx * dx + dy * dy + dz * dz <= OVERLAP2 then
				overlap = true
				local aOwner = not a.g.incomplete and not a.g.erasing
				local bOwner = not b.g.incomplete and not b.g.erasing
				if aOwner and not bOwner then
					kept[k] = a
				end
				break
			end
		end
		if not overlap then
			kept[#kept + 1] = a
		end
	end
	nearbyList = kept
end

local function drawZonePins(px, py, pz)
	local tex = ensurePin()
	if not isElement(tex) then
		return
	end
	local maxDist = tonumber(cfg.pinDist) or 10
	local max2 = maxDist * maxDist
	local pinSize = math.max(22, math.floor(scale * 32))
	for i = 1, #nearbyList do
		local item = nearbyList[i]
		local g = item and item.g
		if g and item.d2 <= max2 then
			cacheDrawVerts(g)
			local sx, sy = getScreenFromWorldPosition(g._px or g.x, g._py or g.y, g._pz or ((g.z or 0) + 0.55), 0.12, false)
			if sx then
				dxDrawImage(sx - pinSize * 0.5, sy - pinSize, pinSize, pinSize, tex, 0, 0, 0, tocolor(255, 255, 255, 235), true)
			end
		end
	end
end

local function drawRoundRect(x, y, w, h, color, radius)
	radius = radius or floor(scale * 10)
	if type(dxDrawRoundedRectangle) == "function" then
		dxDrawRoundedRectangle(x, y, w, h, {
			bitExtract(color, 16, 8),
			bitExtract(color, 8, 8),
			bitExtract(color, 0, 8),
			bitExtract(color, 24, 8),
		}, { radius, radius, radius, radius }, false)
		return
	end
	dxDrawRectangle(x, y, w, h, color)
end

local function findWallInFront(maxDist)
	maxDist = maxDist or 4.0
	local px, py, pz = getElementPosition(localPlayer)
	pz = pz + 0.55
	local _, _, rz = getElementRotation(localPlayer)
	local ang = rad(rz)
	local fx, fy = -sin(ang), cos(ang)
	local hit, x, y, z, _, nx, ny, nz = processLineOfSight(
		px, py, pz,
		px + fx * maxDist, py + fy * maxDist, pz,
		true, true, false, true, false,
		false, false, false, localPlayer
	)
	if not hit then
		hit, x, y, z, _, nx, ny, nz = processLineOfSight(
			px, py, pz + 0.3,
			px + fx * maxDist, py + fy * maxDist, pz + 0.3,
			true, true, false, true, false,
			false, false, false, localPlayer
		)
	end
	if not hit or not x then
		return false
	end
	nx, ny, nz = tonumber(nx) or 0, tonumber(ny) or 0, tonumber(nz) or 0
	if math.abs(nx) + math.abs(ny) + math.abs(nz) < 0.01 then
		nx, ny, nz = -fx, -fy, 0
	end
	if not isVerticalWall(nx, ny, nz) then
		return false, x, y, z, nx, ny, nz, "floor"
	end
	return true, x, y, z, nx, ny, nz
end

local function distTo(x, y, z)
	local px, py, pz = getElementPosition(localPlayer)
	return getDistanceBetweenPoints3D(px, py, pz, x, y, z)
end

local function startPlacement()
	if not pendingSpray or placeMode or holding then
		return
	end
	if pendingSpray.mode == "erase" then
		return
	end
	if pendingSpray.wall and (tonumber(pendingSpray.progress) or 0) > 0 then
		-- ya tiene pared y progreso: seguir pintando
		placeWall = pendingSpray.wall
		placeRot = pendingSpray.rot or 0
		placeScale = pendingSpray.scale or 1
		return
	end
	if getPedWeapon(localPlayer) ~= SPRAY_WEAPON then
		outputChatBox("#FF6B6B[Conquistas] #FFFFFFEquipa la lata de spray primero.", 255, 255, 255, true)
		return
	end
	local ok, x, y, z, nx, ny, nz, reason = findWallInFront(4.0)
	if not ok then
		if reason == "floor" then
			outputChatBox("#FF6B6B[Conquistas] #FFFFFFSolo puedes graffitear en paredes, no en el piso.", 255, 255, 255, true)
		else
			outputChatBox("#FF6B6B[Conquistas] #FFFFFFApunta a una pared cercana.", 255, 255, 255, true)
		end
		return
	end
	placeWall = { x = x, y = y, z = z, nx = nx, ny = ny, nz = nz }
	placeRot = pendingSpray.rot or 0
	placeScale = pendingSpray.scale or 1
	placeMode = true
	showCursor(true)
	local preview = {
		text = pendingSpray.text,
		r = pendingSpray.r, g = pendingSpray.g, b = pendingSpray.b,
		x = x, y = y, z = z,
		nx = nx, ny = ny, nz = nz,
		rot = placeRot,
		scale = placeScale,
	}
	buildGraffitiTexture(preview)
	placeWall._preview = preview
	syncGraffitiRender()
end

local function confirmPlacement()
	if not placeMode or not placeWall or not pendingSpray then
		return
	end
	placeMode = false
	showCursor(false)
	pendingSpray.wall = {
		x = placeWall.x, y = placeWall.y, z = placeWall.z,
		nx = placeWall.nx, ny = placeWall.ny, nz = placeWall.nz,
	}
	pendingSpray.rot = placeRot
	pendingSpray.scale = placeScale
	if placeWall._preview then
		-- keep preview while painting so they see result
		placeWall._preview.rot = placeRot
		applyPreviewSize(placeWall._preview)
	end
	triggerServerEvent(
		"crp_conquistas->lockSprayTarget",
		resourceRoot,
		placeWall.x, placeWall.y, placeWall.z,
		placeWall.nx, placeWall.ny, placeWall.nz,
		placeRot, placeScale
	)
	outputChatBox("#00FF88[Conquistas] #FFFFFFMantén el spray cerca de la pared hasta completar la barra.", 255, 255, 255, true)
end

local function drawPlacementUI()
	if not placeMode or not pendingSpray then
		return
	end
	hits = {}
	local w, h = floor(scale * 280), floor(scale * 340)
	local x = sw - w - floor(scale * 24)
	local y = (sh - h) / 2
	local r = pendingSpray.r or 255
	local g = pendingSpray.g or 180
	local b = pendingSpray.b or 40

	drawRoundRect(x, y, w, h, tocolor(22, 22, 26, 230), floor(scale * 14))
	dxDrawText("Ajustar graffiti", x + 12, y + 12, x + w - 12, y + 36, tocolor(255, 255, 255, 240), 1, fontUI, "left", "center")
	dxDrawText(tostring(pendingSpray.text), x + 12, y + 38, x + w - 12, y + 60, tocolor(r, g, b, 255), 1, fontBody, "left", "center")
	dxDrawText("Rotacion " .. tostring(floor(placeRot)) .. "°", x + 12, y + 70, x + w - 12, y + 90, tocolor(190, 190, 200, 230), 1, fontSmall, "left", "center")

	local btnW, btnH = floor(scale * 56), floor(scale * 30)
	local by = y + 95
	drawRoundRect(x + 12, by, btnW, btnH, tocolor(255, 255, 255, 35), 8)
	dxDrawText("-15", x + 12, by, x + 12 + btnW, by + btnH, tocolor(255, 255, 255, 240), 1, fontSmall, "center", "center")
	hits[#hits + 1] = { x = x + 12, y = by, w = btnW, h = btnH, action = "rot_m" }
	drawRoundRect(x + w - 12 - btnW, by, btnW, btnH, tocolor(255, 255, 255, 35), 8)
	dxDrawText("+15", x + w - 12 - btnW, by, x + w - 12, by + btnH, tocolor(255, 255, 255, 240), 1, fontSmall, "center", "center")
	hits[#hits + 1] = { x = x + w - 12 - btnW, y = by, w = btnW, h = btnH, action = "rot_p" }

	dxDrawText("Tamano " .. string.format("%.0f%%", placeScale * 100), x + 12, by + 40, x + w - 12, by + 58, tocolor(190, 190, 200, 230), 1, fontSmall, "left", "center")
	local sy = by + 62
	drawRoundRect(x + 12, sy, btnW, btnH, tocolor(255, 255, 255, 35), 8)
	dxDrawText("-", x + 12, sy, x + 12 + btnW, sy + btnH, tocolor(255, 255, 255, 240), 1, fontUI, "center", "center")
	hits[#hits + 1] = { x = x + 12, y = sy, w = btnW, h = btnH, action = "size_m" }
	drawRoundRect(x + w - 12 - btnW, sy, btnW, btnH, tocolor(255, 255, 255, 35), 8)
	dxDrawText("+", x + w - 12 - btnW, sy, x + w - 12, sy + btnH, tocolor(255, 255, 255, 240), 1, fontUI, "center", "center")
	hits[#hits + 1] = { x = x + w - 12 - btnW, y = sy, w = btnW, h = btnH, action = "size_p" }

	local confY = sy + btnH + 20
	drawRoundRect(x + 12, confY, w - 24, floor(scale * 38), tocolor(r, g, b, 220), 10)
	dxDrawText("CONFIRMAR", x + 12, confY, x + w - 12, confY + floor(scale * 38), tocolor(15, 15, 18, 255), 1, fontUI, "center", "center")
	hits[#hits + 1] = { x = x + 12, y = confY, w = w - 24, h = floor(scale * 38), action = "confirm" }

	dxDrawText("Q/E rotar · R/F tamano\nEsc cancelar", x + 12, y + h - 48, x + w - 12, y + h - 10, tocolor(140, 145, 155, 200), 1, fontSmall, "left", "center")

	if placeWall and placeWall._preview then
		placeWall._preview.rot = placeRot
		applyPreviewSize(placeWall._preview)
		drawOne(placeWall._preview)
	end
end

local function drawHoldBar()
	if not pendingSpray then
		return
	end
	local mode = pendingSpray.mode or "paint"
	local wall = pendingSpray.wall
	if mode == "paint" and not wall and not placeMode then
		return
	end
	if placeMode then
		return
	end

	local progress = tonumber(pendingSpray.progress) or 0
	local near = false
	local target = wall
	if mode == "erase" and pendingSpray.target then
		target = pendingSpray.target
	end
	if target then
		near = distTo(target.x, target.y, target.z) <= (cfg.maxDist + 0.2)
	end

	local barW = floor(scale * 260)
	local barH = floor(scale * 10)
	local bx = (sw - barW) / 2
	local by = sh - floor(scale * 100)
	local label = mode == "erase" and "Borrando graffiti" or "Pintando graffiti"
	if not near and target then
		label = label .. " · acercate (" .. tostring(floor(distTo(target.x, target.y, target.z))) .. "m)"
	elseif holding and near then
		label = label .. " · manteniendo..."
	elseif progress > 0 then
		label = label .. " · progreso guardado"
	else
		label = label .. " · mantén click spray"
	end

	drawRoundRect(bx - 8, by - 28, barW + 16, floor(scale * 54), tocolor(20, 20, 24, 200), 10)
	dxDrawText(label, bx, by - 24, bx + barW, by - 4, tocolor(230, 230, 235, 230), 1, fontSmall, "center", "center")
	drawRoundRect(bx, by, barW, barH, tocolor(45, 48, 55, 220), 4)
	local r = pendingSpray.r or 255
	local g = pendingSpray.g or 180
	local b = pendingSpray.b or 40
	if mode == "erase" then
		r, g, b = 255, 90, 90
	end
	if progress > 0 then
		drawRoundRect(bx, by, barW * progress, barH, tocolor(r, g, b, 240), 4)
	end
	dxDrawText(tostring(floor(progress * 100)) .. "%", bx, by + 14, bx + barW, by + 32, tocolor(200, 200, 210, 220), 1, fontSmall, "center", "center")

	if isElement(ensureLoadingTex()) and holding and near then
		local size = floor(scale * 28)
		local rot = (getTickCount() / 6) % 360
		dxDrawImage(bx + barW + 12, by - 8, size, size, loadingTex, rot, 0, 0, tocolor(255, 255, 255, 220))
	end
end

local function drawThreatHUD()
	local localProgress = pendingSpray and tonumber(pendingSpray.progress) or 0
	local localMode = pendingSpray and pendingSpray.mode
	local hasThreat = threat and (threat.graffiti or (threat.painters and #threat.painters > 0) or (threat.factions and #threat.factions > 0) or (tonumber(threat.progress) or 0) > 0 or threat.canClean)
	local hasLocal = pendingSpray and (pendingSpray.wall or pendingSpray.target or localMode == "erase")
	local hasCleanWait = cleanWait ~= nil
	if not hasThreat and not hasLocal and not hasCleanWait then
		return
	end

	local g = threat and threat.graffiti
	local painters = (threat and threat.painters) or {}
	local factions = (threat and threat.factions) or {}
	local progress = math.max(tonumber(threat and threat.progress) or 0, localProgress)
	local mode = localMode or (threat and threat.mode)

	local px, py, pz = getElementPosition(localPlayer)
	local tx, ty, tz
	if pendingSpray and pendingSpray.wall then
		tx, ty, tz = pendingSpray.wall.x, pendingSpray.wall.y, pendingSpray.wall.z
	elseif pendingSpray and pendingSpray.target then
		tx, ty, tz = pendingSpray.target.x, pendingSpray.target.y, pendingSpray.target.z
	elseif cleanWait then
		tx, ty, tz = cleanWait.x, cleanWait.y, cleanWait.z
	elseif g then
		tx, ty, tz = g.x, g.y, g.z
	elseif painters[1] then
		tx, ty, tz = painters[1].x, painters[1].y, painters[1].z
	end
	if not tx then
		return
	end
	local meters = floor(getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz) + 0.5)

	local boxW = floor(scale * 190)
	local facLines = math.max(#factions, math.min(4, #painters), 1)
	local boxH = floor(scale * (56 + facLines * 16 + (progress > 0 and 16 or 0)))
	local x = floor(scale * 12) -- registro a la izquierda
	local y = floor(sh * 0.40)

	drawRoundRect(x, y, boxW, boxH, tocolor(18, 18, 22, 200), 8)
	local icon = floor(scale * 20)
	if isElement(ensureSkull()) then
		dxDrawImage(x + 8, y + 8, icon, icon, skullTex, 0, 0, 0, tocolor(255, 200, 70, 230))
	end
	local title = (g and g.incomplete) and ("Pintando " .. tostring(meters) .. "m") or ("Graffiti " .. tostring(meters) .. "m")
	dxDrawText(title, x + 8 + icon + 6, y + 6, x + boxW - 8, y + 6 + icon, tocolor(240, 240, 245, 235), 1, fontSmall, "left", "center")

	local row = y + 8 + icon + 2
	if progress > 0 then
		local barW = boxW - 16
		local barH = floor(scale * 7)
		drawRoundRect(x + 8, row, barW, barH, tocolor(45, 48, 55, 220), 3)
		local pr, pg, pb = 255, 200, 70
		if mode == "erase" then
			pr, pg, pb = 255, 90, 90
		elseif pendingSpray then
			pr, pg, pb = pendingSpray.r or 255, pendingSpray.g or 180, pendingSpray.b or 40
		end
		drawRoundRect(x + 8, row, barW * math.min(1, progress), barH, tocolor(pr, pg, pb, 240), 3)
		dxDrawText(tostring(floor(progress * 100)) .. "%", x + 8, row + barH + 1, x + boxW - 8, row + barH + 14, tocolor(210, 210, 220, 220), 1, fontSmall, "left", "center")
		row = row + barH + 16
	end

	dxDrawText("Facciones:", x + 8, row, x + boxW - 8, row + 12, tocolor(150, 155, 165, 200), 1, fontSmall, "left", "center")
	row = row + 13
	local shown = 0
	if #factions > 0 then
		for _, f in ipairs(factions) do
			if shown >= 4 then break end
			local tag = f.mode == "erase" and "limpia" or "pinta"
			local a = tonumber(f.alpha) or (f.mode == "erase" and 230 or 110)
			local col = f.mode == "erase" and tocolor(255, 140, 140, a) or tocolor(160, 200, 255, a)
			dxDrawText((f.name or "?") .. " · " .. tag, x + 10, row, x + boxW - 8, row + 14, col, 1, fontSmall, "left", "center")
			row = row + 15
			shown = shown + 1
		end
	else
		for _, p in ipairs(painters) do
			if shown >= 3 then break end
			local tag = p.mode == "erase" and "limpia" or "pinta"
			local a = tonumber(p.alpha) or (p.mode == "erase" and 230 or 110)
			dxDrawText((p.factionName or p.name or "?") .. " · " .. tag, x + 10, row, x + boxW - 8, row + 14, tocolor(200, 170, 170, a), 1, fontSmall, "left", "center")
			row = row + 15
			shown = shown + 1
		end
		if shown == 0 then
			dxDrawText("Nadie interactuando", x + 10, row, x + boxW - 8, row + 14, tocolor(120, 125, 135, 180), 1, fontSmall, "left", "center")
		end
	end

	local cy = y + boxH + floor(scale * 8)
	local ch = floor(scale * 46)

	-- Espera tras pulsar BORRAR
	if cleanWait then
		local left = math.max(0, (cleanWait.endsAt - getTickCount()) / 1000)
		drawRoundRect(x, cy, boxW, ch, tocolor(50, 35, 10, 220), 8)
		dxDrawText("ESPERA LIMPIAR", x + 8, cy + 4, x + boxW - 8, cy + 20, tocolor(255, 200, 80, 245), 1, fontUI, "left", "center", false, false, false, true)
		dxDrawText(string.format("%.1fs · luego spray %ds", left, tonumber(cfg.eraseTime) or 15), x + 8, cy + 22, x + boxW - 8, cy + ch - 4, tocolor(230, 210, 160, 220), 1, fontSmall, "left", "center", false, false, false, true)
		if left <= 0 and not cleanWait.sent then
			cleanWait.sent = true
			triggerServerEvent("crp_conquistas->finishCleanWait", resourceRoot, cleanWait.areaId)
		end
		return
	end

	-- Ya limpiando con spray
	if localMode == "erase" then
		drawRoundRect(x, cy, boxW, ch, tocolor(40, 16, 16, 220), 8)
		dxDrawText("LIMPIANDO", x + 8, cy + 4, x + boxW - 8, cy + 20, tocolor(255, 100, 100, 245), 1, fontUI, "left", "center", false, false, false, true)
		dxDrawText("Mantén spray en el graffiti", x + 8, cy + 22, x + boxW - 8, cy + ch - 4, tocolor(220, 180, 180, 210), 1, fontSmall, "left", "center", false, false, false, true)
		return
	end

	-- Solo si el server dice canClean (graffiti/zona de OTRA fac)
	local showClean = threat and threat.canClean
	if showClean and meters <= ((cfg.maxDist or 4.5) + 8) and localMode ~= "paint" then
		drawRoundRect(x, cy, boxW, ch, tocolor(40, 16, 16, 220), 8)
		dxDrawText("LIMPIAR", x + 8, cy + 4, x + boxW - 8, cy + 20, tocolor(255, 100, 100, 245), 1, fontUI, "left", "center", false, false, false, true)
		local hint = "BORRAR · luego spray"
		local pd = threat and (tonumber(threat.painterDistToYou) or tonumber(threat.painterDist))
		if threat and threat.painterDead then
			hint = "Pintor muerto · BORRAR"
		elseif pd then
			hint = string.format("A %.0fm · BORRAR", pd)
		elseif threat.incomplete then
			hint = "Interrumpir · BORRAR"
		end
		dxDrawText(hint, x + 8, cy + 22, x + boxW - 8, cy + ch - 4, tocolor(220, 180, 180, 210), 1, fontSmall, "left", "center", false, false, false, true)
	end
end

local function processHold(dt)
	if not pendingSpray or placeMode then
		return
	end
	local mode = pendingSpray.mode or "paint"
	local target = pendingSpray.wall
	if mode == "erase" then
		target = pendingSpray.target or pendingSpray.wall
		if not pendingSpray.wall and pendingSpray.target then
			triggerServerEvent("crp_conquistas->lockSprayTarget", resourceRoot)
			pendingSpray.wall = {
				x = pendingSpray.target.x,
				y = pendingSpray.target.y,
				z = pendingSpray.target.z,
				nx = pendingSpray.target.nx or 0,
				ny = pendingSpray.target.ny or 0,
				nz = pendingSpray.target.nz or 1,
			}
			target = pendingSpray.wall
		end
	end
	if not target then
		return
	end
	if getPedWeapon(localPlayer) ~= SPRAY_WEAPON then
		if holding then
			holding = false
			triggerServerEvent("crp_conquistas->sprayPause", resourceRoot)
		end
		return
	end
	local firing = getPedControlState(localPlayer, "fire") or getPedControlState(localPlayer, "action")
	local near = distTo(target.x, target.y, target.z) <= cfg.maxDist
	if firing and near then
		if not holding then
			holding = true
			lastHoldTick = getTickCount()
			lastSyncTick = 0
		end
		local now = getTickCount()
		-- progreso local fluido
		local need = (mode == "erase" and cfg.eraseTime or cfg.holdTime) * 1000
		pendingSpray.progress = math.min(1, (tonumber(pendingSpray.progress) or 0) + (dt / need))
		-- sync server cada 100ms
		if now - lastSyncTick >= 100 then
			local sendDt = now - (lastSyncTick > 0 and lastSyncTick or now - 100)
			lastSyncTick = now
			triggerServerEvent("crp_conquistas->sprayHoldTick", resourceRoot, math.min(sendDt, 250))
		end
	else
		if holding then
			holding = false
			triggerServerEvent("crp_conquistas->sprayPause", resourceRoot)
		end
	end
end

-- Weapon restrict in zone
local function isWeaponAllowed(w)
	return allowedWeapons[tonumber(w) or -1] == true
end

local function enforceWeapons()
	if not inZoneWeapons then
		return
	end
	local w = getPedWeapon(localPlayer)
	if not isWeaponAllowed(w) then
		setPedWeaponSlot(localPlayer, 0)
	end
end

local graffitiRenderOn = false
local graffitiPreOn = false

local function graffitiNeedsDraw()
	if placeMode or pendingSpray or threat or cleanWait or holding then
		return true
	end
	return #nearbyList > 0
end

local function graffitiPreRender()
	if not holding and not pendingSpray and not placeMode then
		return
	end
	local now = getTickCount()
	local dt = now - lastDtTick
	lastDtTick = now
	if dt > 100 then
		dt = 100
	end
	processHold(dt)
end

local function graffitiRender()
	local px, py, pz = getElementPosition(localPlayer)
	refreshNearby(px, py, pz)

	local skipId = nil
	if placeWall and placeWall._preview and pendingSpray and pendingSpray.mode == "paint" and pendingSpray.areaId then
		skipId = tonumber(pendingSpray.areaId)
	end

	for i = 1, #nearbyList do
		local item = nearbyList[i]
		local g = item and item.g
		if g and skipId ~= tonumber(item.id) then
			drawOne(g)
		end
	end

	drawZonePins(px, py, pz)

	if placeWall and placeWall._preview and not placeMode and pendingSpray and pendingSpray.mode == "paint" then
		placeWall._preview.rot = pendingSpray.rot or placeRot
		placeWall._preview.progress = tonumber(pendingSpray.progress) or 0
		placeWall._preview.isPreview = true
		placeWall._preview.incomplete = true
		placeWall._preview._drawDirty = true
		applyPreviewSize(placeWall._preview)
		drawOne(placeWall._preview)
	end
	if pendingSpray and not placeMode then
		local mode = pendingSpray.mode or "paint"
		if mode == "paint" and not pendingSpray.wall then
			dxDrawText(
				"Spray en pared para colocar \"" .. tostring(pendingSpray.text) .. "\"",
				0, sh - 48, sw, sh - 24,
				tocolor(255, 200, 70, 220), 1, fontSmall, "center", "center"
			)
		elseif mode == "erase" then
			dxDrawText(
				"Mantén spray sobre el graffiti enemigo para borrarlo (" .. tostring(cfg.eraseTime) .. "s)",
				0, sh - 48, sw, sh - 24,
				tocolor(255, 120, 120, 220), 1, fontSmall, "center", "center"
			)
		end
	end
	if placeMode or pendingSpray or threat or cleanWait then
		drawPlacementUI()
		drawHoldBar()
		drawThreatHUD()
	end
	if pendingSpray and (not placeMode) and pendingSpray.mode ~= "erase" and (not pendingSpray.wall) then
		if getPedWeapon(localPlayer) == SPRAY_WEAPON then
			if getPedControlState(localPlayer, "fire") or getPedControlState(localPlayer, "action") then
				local now = getTickCount()
				if now - lastSprayAt >= 600 then
					lastSprayAt = now
					startPlacement()
				end
			end
		end
	end
end

function syncGraffitiRender()
	local need = graffitiNeedsDraw()
	if need and not graffitiRenderOn then
		addEventHandler("onClientRender", root, graffitiRender, false, "low-5")
		graffitiRenderOn = true
	elseif not need and graffitiRenderOn then
		removeEventHandler("onClientRender", root, graffitiRender)
		graffitiRenderOn = false
	end
	local pre = holding or pendingSpray or placeMode
	if pre and not graffitiPreOn then
		lastDtTick = getTickCount()
		addEventHandler("onClientPreRender", root, graffitiPreRender)
		graffitiPreOn = true
	elseif not pre and graffitiPreOn then
		removeEventHandler("onClientPreRender", root, graffitiPreRender)
		graffitiPreOn = false
	end
end

local lastDtTick = getTickCount()

addEventHandler("onClientClick", root, function(btn, state, cx, cy)
	if btn ~= "left" or state ~= "down" or not placeMode then
		return
	end
	for i = #hits, 1, -1 do
		local h = hits[i]
		if cx >= h.x and cx <= h.x + h.w and cy >= h.y and cy <= h.y + h.h then
			if h.action == "rot_m" then
				placeRot = (placeRot - 15) % 360
			elseif h.action == "rot_p" then
				placeRot = (placeRot + 15) % 360
			elseif h.action == "size_m" then
				placeScale = clampScale(placeScale - SCALE_STEP)
			elseif h.action == "size_p" then
				placeScale = clampScale(placeScale + SCALE_STEP)
			elseif h.action == "confirm" then
				confirmPlacement()
			end
			return
		end
	end
end)

local function tryStartCleanByKey()
	if cleanWait or (pendingSpray and pendingSpray.mode == "erase") or placeMode then
		return
	end
	-- quien pinta no puede borrar
	if pendingSpray and pendingSpray.mode == "paint" then
		return
	end
	if not threat or not threat.areaId or not threat.canClean then
		return
	end
	local g = threat.graffiti
	local tx, ty, tz = g and g.x, g and g.y, g and g.z
	if not tx and threat.painters and threat.painters[1] then
		tx, ty, tz = threat.painters[1].x, threat.painters[1].y, threat.painters[1].z
	end
	if not tx then
		return
	end
	local px, py, pz = getElementPosition(localPlayer)
	local meters = getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz)
	if meters > ((cfg.maxDist or 4.5) + 8) then
		return
	end
	triggerServerEvent("crp_conquistas->startEnemyClean", resourceRoot, threat.areaId)
end

addEventHandler("onClientKey", root, function(key, pressed)
	if not pressed then
		return
	end
	-- Tecla Borrar / Backspace / Delete para iniciar limpieza
	if key == "backspace" or key == "delete" then
		tryStartCleanByKey()
	end
	if not placeMode then
		return
	end
	if key == "q" then
		placeRot = (placeRot - 15) % 360
	elseif key == "e" then
		placeRot = (placeRot + 15) % 360
	elseif key == "r" then
		placeScale = clampScale(placeScale + SCALE_STEP)
	elseif key == "f" then
		placeScale = clampScale(placeScale - SCALE_STEP)
	elseif key == "escape" then
		placeMode = false
		showCursor(false)
		if placeWall and placeWall._preview then
			destroyGraffitiTexture(placeWall._preview)
		end
		placeWall = nil
	elseif key == "enter" then
		confirmPlacement()
	end
end)

addEventHandler("onClientPlayerWeaponFire", localPlayer, function(weapon)
	if weapon ~= SPRAY_WEAPON or not pendingSpray or placeMode then
		return
	end
	if pendingSpray.mode == "erase" then
		return
	end
	if pendingSpray.wall then
		return
	end
	local now = getTickCount()
	if now - lastSprayAt < 600 then
		return
	end
	lastSprayAt = now
	startPlacement()
end)

addEventHandler("onClientPlayerWeaponSwitch", localPlayer, function(_, cur)
	if inZoneWeapons and not isWeaponAllowed(cur) then
		cancelEvent()
		setPedWeaponSlot(localPlayer, 0)
		outputChatBox("#FF6B6B[Zona] #FFFFFFSolo melee/spray en areas de conquista.", 255, 255, 255, true)
	end
end)

local function upsert(data)
	if type(data) ~= "table" or data.id == nil then
		return
	end
	local id = tonumber(data.id)
	if not id then
		return
	end
	if graffitis[tostring(id)] and graffitis[tostring(id)] ~= graffitis[id] then
		destroyGraffitiTexture(graffitis[tostring(id)])
		graffitis[tostring(id)] = nil
	end
	local incomplete = data.incomplete and true or false
	local erasing = data.erasing and true or false
	local text = tostring(data.text or "")
	if text == "" and (incomplete or erasing) then
		if graffitis[id] then
			destroyGraffitiTexture(graffitis[id])
			graffitis[id] = nil
		end
		return
	end
	-- update rapido de progreso (sin rebuild) para alpha suave
	local prev = graffitis[id]
	local forceRebuild = data.forceRebuild and true or false
	if prev and not forceRebuild and prev.text == text
		and prev.r == (tonumber(data.r) or 255)
		and prev.g == (tonumber(data.g) or 255)
		and prev.b == (tonumber(data.b) or 255)
	then
		local moved = (tonumber(data.x) and tonumber(data.x) ~= prev.x)
			or (tonumber(data.y) and tonumber(data.y) ~= prev.y)
			or (tonumber(data.z) and tonumber(data.z) ~= prev.z)
			or (tonumber(data.rot) and tonumber(data.rot) ~= prev.rot)
		prev.x = tonumber(data.x) or prev.x
		prev.y = tonumber(data.y) or prev.y
		prev.z = tonumber(data.z) or prev.z
		prev.nx = tonumber(data.nx) or prev.nx
		prev.ny = tonumber(data.ny) or prev.ny
		prev.nz = tonumber(data.nz) or prev.nz
		prev.rot = tonumber(data.rot) or prev.rot
		local newScale = clampScale(data.scale or prev.scale)
		prev.progress = tonumber(data.progress) or prev.progress
		prev.incomplete = incomplete
		prev.erasing = erasing
		prev.factionId = tonumber(data.factionId) or prev.factionId
		prev.ownerFactionId = tonumber(data.ownerFactionId) or prev.ownerFactionId
		if moved or newScale ~= prev.scale then
			prev.scale = newScale
			prev._drawDirty = true
			applyWorldSize(prev)
			nearbyTick = 0
		end
		return
	end
	if prev then
		destroyGraffitiTexture(prev)
	end
	local g = {
		id = id,
		text = text,
		r = tonumber(data.r) or 255,
		g = tonumber(data.g) or 255,
		b = tonumber(data.b) or 255,
		x = tonumber(data.x) or 0,
		y = tonumber(data.y) or 0,
		z = tonumber(data.z) or 0,
		nx = tonumber(data.nx) or 0,
		ny = tonumber(data.ny) or 0,
		nz = tonumber(data.nz) or 1,
		rot = tonumber(data.rot) or 0,
		scale = clampScale(data.scale or 1),
		incomplete = incomplete,
		erasing = erasing,
		factionId = tonumber(data.factionId) or 0,
		ownerFactionId = tonumber(data.ownerFactionId) or 0,
		progress = tonumber(data.progress) or ((incomplete or erasing) and 0 or 1),
		_drawDirty = true,
	}
	buildGraffitiTexture(g)
	graffitis[id] = g
	nearbyTick = 0
end

addEvent("crp_conquistas->removeGraffiti", true)
addEventHandler("crp_conquistas->removeGraffiti", resourceRoot, function(id)
	id = tonumber(id)
	if not id then
		return
	end
	if graffitis[id] then
		destroyGraffitiTexture(graffitis[id])
		graffitis[id] = nil
		nearbyTick = 0
	end
	-- limpiar CUALQUIER preview local de ese area
	if pendingSpray and tonumber(pendingSpray.areaId) == id then
		if placeWall and placeWall._preview then
			destroyGraffitiTexture(placeWall._preview)
			placeWall._preview = nil
		end
		-- solo limpiar wall si seguimos en erase (al pasar a paint el setPending trae pared nueva)
		if pendingSpray.mode == "erase" then
			placeWall = nil
			placeMode = false
			holding = false
			showCursor(false)
			pendingSpray.wall = nil
			pendingSpray.progress = 0
		elseif pendingSpray.mode == "paint" and (not pendingSpray.wall) then
			if placeWall and placeWall._preview then
				destroyGraffitiTexture(placeWall._preview)
			end
			placeWall = nil
			pendingSpray.progress = 0
		end
	end
end)

addEvent("crp_conquistas->upsertGraffiti", true)
addEventHandler("crp_conquistas->upsertGraffiti", resourceRoot, function(data)
	upsert(data)
end)

addEvent("crp_conquistas->sprayProgress", true)
addEventHandler("crp_conquistas->sprayProgress", resourceRoot, function(progress, mode)
	progress = tonumber(progress)
	if pendingSpray then
		pendingSpray.progress = progress or pendingSpray.progress
		if mode then
			pendingSpray.mode = mode
		end
		local id = tonumber(pendingSpray.areaId)
		if id and graffitis[id] then
			if graffitis[id].incomplete or graffitis[id].erasing then
				graffitis[id].progress = progress or graffitis[id].progress
			end
		end
		if placeWall and placeWall._preview then
			placeWall._preview.progress = progress or 0
		end
	end
end)

addEvent("crp_conquistas->syncGraffitis", true)
addEventHandler("crp_conquistas->syncGraffitis", resourceRoot, function(list)
	for id, g in pairs(graffitis) do
		destroyGraffitiTexture(g)
	end
	graffitis = {}
	if type(list) == "table" then
		for _, data in ipairs(list) do
			upsert(data)
		end
	end
	nearbyTick = 0
end)

addEvent("crp_conquistas->syncZonePins", true)
addEventHandler("crp_conquistas->syncZonePins", resourceRoot, function(list)
	zonePins = type(list) == "table" and list or {}
end)

addEvent("crp_conquistas->spraySettings", true)
addEventHandler("crp_conquistas->spraySettings", resourceRoot, function(data)
	if type(data) ~= "table" then
		return
	end
	cfg.holdTime = tonumber(data.holdTime) or cfg.holdTime
	cfg.eraseTime = tonumber(data.eraseTime) or cfg.eraseTime
	cfg.cleanWait = tonumber(data.cleanWait) or cfg.cleanWait or 3
	cfg.maxDist = tonumber(data.maxDist) or cfg.maxDist
	cfg.scaleMin = tonumber(data.scaleMin) or cfg.scaleMin
	cfg.scaleMax = tonumber(data.scaleMax) or cfg.scaleMax
	cfg.pinDist = tonumber(data.pinDist) or cfg.pinDist
	if type(data.allowedWeapons) == "table" then
		allowedWeapons = {}
		for _, w in ipairs(data.allowedWeapons) do
			allowedWeapons[tonumber(w)] = true
		end
	end
end)

addEvent("crp_conquistas->cleanWaitStart", true)
addEventHandler("crp_conquistas->cleanWaitStart", resourceRoot, function(areaId, waitSec, pos)
	waitSec = tonumber(waitSec) or cfg.cleanWait or 3
	-- usar tick LOCAL (el endsAt del server no sirve: clocks distintos)
	cleanWait = {
		areaId = tonumber(areaId),
		waitSec = waitSec,
		endsAt = getTickCount() + waitSec * 1000,
		x = pos and pos.x,
		y = pos and pos.y,
		z = pos and pos.z,
		sent = false,
	}
end)

addEvent("crp_conquistas->setPendingSpray", true)
addEventHandler("crp_conquistas->setPendingSpray", resourceRoot, function(data)
	if type(data) == "table" and data.areaId then
		cleanWait = nil
		local prevMode = pendingSpray and pendingSpray.mode
		local same = pendingSpray and tonumber(pendingSpray.areaId) == tonumber(data.areaId)
		-- si reinician progreso (sin pared), limpiar preview local
		if not data.wall and placeWall and placeWall._preview then
			destroyGraffitiTexture(placeWall._preview)
			placeWall = nil
			placeMode = false
			showCursor(false)
		end
		pendingSpray = {
			areaId = tonumber(data.areaId),
			text = tostring(data.text or "FACCION"),
			r = tonumber(data.r) or 255,
			g = tonumber(data.g) or 180,
			b = tonumber(data.b) or 40,
			factionId = tonumber(data.factionId),
			mode = data.mode or "paint",
			progress = tonumber(data.progress) or 0,
			wall = data.wall,
			rot = tonumber(data.rot) or 0,
			scale = tonumber(data.scale) or 1,
			target = data.target,
			holdTime = tonumber(data.holdTime) or cfg.holdTime,
			maxDist = tonumber(data.maxDist) or cfg.maxDist,
			enemyClean = data.enemyClean and true or false,
		}
		if data.holdTime then cfg.holdTime = data.holdTime end
		if data.maxDist then cfg.maxDist = data.maxDist end
		if data.holdTime and data.mode == "erase" then
			cfg.eraseTime = tonumber(data.holdTime) or cfg.eraseTime
		end
		if pendingSpray.wall then
			-- siempre reconstruir preview al (re)asignar pared (tras borrar -> pintar)
			if placeWall and placeWall._preview then
				destroyGraffitiTexture(placeWall._preview)
			end
			placeWall = {
				x = pendingSpray.wall.x,
				y = pendingSpray.wall.y,
				z = pendingSpray.wall.z,
				nx = pendingSpray.wall.nx or 0,
				ny = pendingSpray.wall.ny or 0,
				nz = pendingSpray.wall.nz or 1,
			}
			placeRot = pendingSpray.rot or 0
			placeScale = pendingSpray.scale or 1
			placeMode = false
			showCursor(false)
			if pendingSpray.mode == "paint" then
				local preview = {
					text = pendingSpray.text,
					r = pendingSpray.r, g = pendingSpray.g, b = pendingSpray.b,
					x = placeWall.x, y = placeWall.y, z = placeWall.z,
					nx = placeWall.nx, ny = placeWall.ny, nz = placeWall.nz,
					rot = placeRot, scale = placeScale,
					isPreview = true,
					incomplete = true,
					progress = pendingSpray.progress,
				}
				buildGraffitiTexture(preview)
				applyPreviewSize(preview)
				placeWall._preview = preview
			end
		end
		if (not same) or (prevMode and prevMode ~= pendingSpray.mode) then
			if pendingSpray.mode == "erase" then
				outputChatBox("#FFD700[Conquistas] #FFFFFFMantén el spray para limpiar el graffiti.", 255, 255, 255, true)
			elseif pendingSpray.wall then
				outputChatBox("#00FF88[Conquistas] #FFFFFFMantén el spray para pintar \"" .. tostring(pendingSpray.text) .. "\".", 255, 255, 255, true)
			else
				outputChatBox("#00FF88[Conquistas] #FFFFFFEquipa spray, coloca en pared y mantén para pintar.", 255, 255, 255, true)
			end
		end
	else
		pendingSpray = nil
	end
	syncGraffitiRender()
end)

addEvent("crp_conquistas->clearPendingSpray", true)
addEventHandler("crp_conquistas->clearPendingSpray", resourceRoot, function()
	if placeWall and placeWall._preview then
		destroyGraffitiTexture(placeWall._preview)
	end
	local areaId = pendingSpray and tonumber(pendingSpray.areaId)
	pendingSpray = nil
	placeMode = false
	holding = false
	placeWall = nil
	cleanWait = nil
	showCursor(false)
	syncGraffitiRender()
	if areaId and graffitis[areaId] and graffitis[areaId].incomplete then
		-- no borrar graffiti FINAL; solo incompleto se limpia por remove/sync
	end
end)

addEvent("crp_conquistas->threatHUD", true)
addEventHandler("crp_conquistas->threatHUD", resourceRoot, function(payload)
	if type(payload) == "table" then
		threat = payload
	else
		threat = nil
	end
	syncGraffitiRender()
end)

addEvent("crp_conquistas->setZoneWeaponRestrict", true)
addEventHandler("crp_conquistas->setZoneWeaponRestrict", resourceRoot, function(state)
	inZoneWeapons = state and true or false
	if inZoneWeapons then
		enforceWeapons()
	end
	syncGraffitiRender()
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	local function ask()
		triggerServerEvent("crp_conquistas->requestGraffitiSync", resourceRoot)
	end
	setTimer(ask, 1000, 1)
	setTimer(ask, 4000, 1)
	setTimer(ask, 10000, 1)
	setTimer(function()
		if inZoneWeapons then
			enforceWeapons()
		end
		local px, py, pz = getElementPosition(localPlayer)
		refreshNearby(px, py, pz)
		syncGraffitiRender()
	end, 400, 0)
end)

-- Al loguear / spawn, pedir graffiti guardado otra vez
addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
	if dataName == "loggedin" or dataName == "account:loggedin" or dataName == "jugador:logueado" then
		local v = getElementData(localPlayer, dataName)
		if v and v ~= false and v ~= 0 then
			setTimer(function()
				triggerServerEvent("crp_conquistas->requestGraffitiSync", resourceRoot)
			end, 2000, 1)
		end
	end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	for _, g in pairs(graffitis) do
		destroyGraffitiTexture(g)
	end
	if isElement(loadingTex) then
		destroyElement(loadingTex)
	end
	if isElement(skullTex) then
		destroyElement(skullTex)
	end
	if isElement(pinTex) then
		destroyElement(pinTex)
	end
end)
