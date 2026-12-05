local active = false
local cfg = config or {}
local setWallActive
local renderAttached = false

-- F7 lo gestiona el recurso ventanas (panel vehículo / menú staff).

local function getPlayerDisplayId(player)
	local idKey = cfg.IDSystem
	if type(idKey) == "string" and idKey ~= "" then
		local v = getElementData(player, idKey)
		if v then
			return tostring(v)
		end
	end
	local v = getElementData(player, "playerid")
	if v then
		return tostring(v)
	end
	return tostring(getElementID(player) or "?")
end

local function getPlayerLabel(player)
	return getPlayerName(player) .. " [" .. getPlayerDisplayId(player) .. "]"
end

--- En freecam el ped queda anclado; las líneas deben salir de la cámara, no del ped.
local function getViewerPosition()
	if isElement(localPlayer) and getElementData(localPlayer, "freecam.enabled") == true then
		local cx, cy, cz = getCameraMatrix()
		return cx, cy, cz
	end
	return getElementPosition(localPlayer)
end

local function isOnStaffDutyClient()
	return getElementData(localPlayer, "account:gmduty") == true
end

-- Huesos GTA SA (getPedBonePosition) → figura tipo skeleton ESP
local SKEL_LINKS = {
	{ 8, 4 }, { 4, 3 }, { 3, 1 },
	{ 3, 22 }, { 22, 23 }, { 23, 24 },
	{ 3, 32 }, { 32, 33 }, { 33, 34 },
	{ 1, 41 }, { 41, 42 }, { 42, 43 },
	{ 1, 51 }, { 51, 52 }, { 52, 53 },
}

-- Silueta aproximada (cuando el ped no está streameado) — solo si FakeSkeleton = true
local FAKE_POINTS = {
	head = { 0, 0, 1.72 },
	neck = { 0, 0, 1.52 },
	spine = { 0, 0, 1.22 },
	pelvis = { 0, 0, 0.92 },
	rShoulder = { 0.22, 0, 1.38 },
	rElbow = { 0.30, 0, 1.10 },
	rHand = { 0.28, 0, 0.82 },
	lShoulder = { -0.22, 0, 1.38 },
	lElbow = { -0.30, 0, 1.10 },
	lHand = { -0.28, 0, 0.82 },
	rHip = { 0.10, 0, 0.90 },
	rKnee = { 0.11, 0, 0.48 },
	rFoot = { 0.11, 0, 0.06 },
	lHip = { -0.10, 0, 0.90 },
	lKnee = { -0.11, 0, 0.48 },
	lFoot = { -0.11, 0, 0.06 },
}

local FAKE_LINKS = {
	{ "head", "neck" }, { "neck", "spine" }, { "spine", "pelvis" },
	{ "spine", "rShoulder" }, { "rShoulder", "rElbow" }, { "rElbow", "rHand" },
	{ "spine", "lShoulder" }, { "lShoulder", "lElbow" }, { "lElbow", "lHand" },
	{ "pelvis", "rHip" }, { "rHip", "rKnee" }, { "rKnee", "rFoot" },
	{ "pelvis", "lHip" }, { "lHip", "lKnee" }, { "lKnee", "lFoot" },
}

local function worldToScreen(x, y, z)
	local sx, sy = getScreenFromWorldPosition(x, y, z, 12000, false)
	if sx and sy then
		return sx, sy
	end
end

local function getBoneScreen(ped, bone)
	local x, y, z = getPedBonePosition(ped, bone)
	if not x then
		return
	end
	return worldToScreen(x, y, z)
end

local function applyOffset(px, py, pz, ox, oy, oz, m)
	if m then
		return px + m[1][1] * ox + m[2][1] * oy + m[3][1] * oz,
			py + m[1][2] * ox + m[2][2] * oy + m[3][2] * oz,
			pz + m[1][3] * ox + m[2][3] * oy + m[3][3] * oz
	end
	return px + ox, py + oy, pz + oz
end

local function drawPlayerSkeleton(player, color, thickness, streamed, allowFake)
	if streamed then
		local pts = {}
		local drew = false
		for i = 1, #SKEL_LINKS do
			local a, b = SKEL_LINKS[i][1], SKEL_LINKS[i][2]
			if pts[a] == nil then
				local sx, sy = getBoneScreen(player, a)
				pts[a] = sx and { sx, sy } or false
			end
			if pts[b] == nil then
				local sx, sy = getBoneScreen(player, b)
				pts[b] = sx and { sx, sy } or false
			end
			local pa, pb = pts[a], pts[b]
			if pa and pb then
				dxDrawLine(pa[1], pa[2], pb[1], pb[2], color, thickness, false)
				drew = true
			end
		end
		if drew then
			return
		end
	end

	if not allowFake then
		return
	end

	local px, py, pz = getElementPosition(player)
	local m = getElementMatrix(player)
	local pts = {}
	for name, off in pairs(FAKE_POINTS) do
		local wx, wy, wz = applyOffset(px, py, pz, off[1], off[2], off[3], m)
		local sx, sy = worldToScreen(wx, wy, wz)
		pts[name] = sx and { sx, sy } or false
	end
	for i = 1, #FAKE_LINKS do
		local pa, pb = pts[FAKE_LINKS[i][1]], pts[FAKE_LINKS[i][2]]
		if pa and pb then
			dxDrawLine(pa[1], pa[2], pb[1], pb[2], color, thickness, false)
		end
	end
end

local function drawBox(x, y, w, h, color, thickness)
	dxDrawLine(x, y, x + w, y, color, thickness, false)
	dxDrawLine(x + w, y, x + w, y + h, color, thickness, false)
	dxDrawLine(x + w, y + h, x, y + h, color, thickness, false)
	dxDrawLine(x, y + h, x, y, color, thickness, false)
end

local function getPlayerHeadPos(player, px, py, pz, streamed)
	if streamed then
		local hx, hy, hz = getPedBonePosition(player, 8)
		if hx then
			return hx, hy, hz
		end
	end
	return px, py, pz + 0.95
end

local function getPlayerBox(player, px, py, pz, streamed, sw, sh)
	local hx, hy, hz = getPlayerHeadPos(player, px, py, pz, streamed)
	local hsx, hsy = worldToScreen(hx, hy, hz + 0.12)
	local fsx, fsy = worldToScreen(px, py, pz)
	if not hsx or not fsx then
		return
	end
	local height = math.abs(fsy - hsy)
	if height < 6 then
		height = 10
	end
	local width = math.max(6, height * 0.42)
	local cx = (hsx + fsx) * 0.5
	local top = math.min(hsy, fsy)
	local left = cx - width * 0.5
	left = math.max(-40, math.min(sw - 2, left))
	top = math.max(2, math.min(sh - 2, top))
	return left, top, width, height, cx, top
end

local function drawAntenna(originX, originY, targetX, targetY, color)
	dxDrawLine(originX, originY, targetX, targetY, color, 0.8, false)
end

local function drawWall()
	if not active then
		return
	end

	local lp = localPlayer
	if not isElement(lp) then
		return
	end

	if not isOnStaffDutyClient() then
		setWallActive(false)
		return
	end

	local maxDist = tonumber(cfg.Distance) or 200
	local skelDist = tonumber(cfg.SkeletonDistance) or math.min(70, maxDist)
	local boxDist = tonumber(cfg.BoxDistance) or math.min(140, maxDist)
	local skyDist = tonumber(cfg.SkyLineDistance) or maxDist
	local allowFake = cfg.FakeSkeleton == true
	local skelOnlyStreamed = cfg.SkeletonOnlyStreamed ~= false

	local elementType = cfg.ElementType or "player"
	local color = cfg.Color or { 255, 255, 255, 255 }
	local r, g, b, a = color[1] or 255, color[2] or 255, color[3] or 255, color[4] or 255
	local textColor = tocolor(r, g, b, a)
	local textShadow = tocolor(0, 0, 0, 200)
	local skelCfg = cfg.SkeletonColor or { 255, 40, 40, 220 }
	local skelColor = tocolor(skelCfg[1] or 255, skelCfg[2] or 40, skelCfg[3] or 40, skelCfg[4] or 220)
	local boxNear = tocolor(40, 220, 80, 230)
	local drawSkel = cfg.Skeleton ~= false
	local drawSky = cfg.SkyLine ~= false
	local lpx, lpy, lpz = getViewerPosition()
	local sw, sh = guiGetScreenSize()
	local originX, originY = sw * 0.5, 1
	local maxDistSq = maxDist * maxDist

	-- false = todos los jugadores del servidor (necesario para ver fuera de stream),
	-- pero el filtro de distancia evita dibujar el mapa entero.
	local players = getElementsByType(elementType, root, false)
	for i = 1, #players do
		local player = players[i]
		if player ~= lp and isElement(player) then
			local px, py, pz = getElementPosition(player)
			local dx = px - lpx
			local dy = py - lpy
			local dz = pz - lpz
			local distSq = dx * dx + dy * dy + dz * dz
			if distSq <= maxDistSq then
				local dist = math.sqrt(distSq)
				local streamed = isElementStreamedIn(player)
				local label = getPlayerLabel(player)
				local distText = math.floor(dist) .. " metros"
				local labelFull = label .. "\n" .. distText

				if drawSky and dist <= skyDist then
					local hx, hy, hz = getPlayerHeadPos(player, px, py, pz, streamed)
					local sx, sy = worldToScreen(hx, hy, hz)
					if sx and sy then
						sx = math.max(0, math.min(sw, sx))
						sy = math.max(2, math.min(sh, sy))
						drawAntenna(originX, originY, sx, sy, skelColor)
					end
				end

				if dist <= boxDist then
					local bx, by, bw, bh = getPlayerBox(player, px, py, pz, streamed, sw, sh)
					if bx then
						local boxColor = streamed and boxNear or skelColor
						drawBox(bx, by, bw, bh, boxColor, dist < 40 and 1.2 or 0.9)
					end
				end

				if drawSkel and dist <= skelDist then
					local canSkel = streamed or (not skelOnlyStreamed)
					if canSkel or allowFake then
						local thick = dist < 20 and 1.0 or (dist < 50 and 0.75 or 0.55)
						drawPlayerSkeleton(player, skelColor, thick, streamed, allowFake)
					end
				end

				local sx, sy = worldToScreen(px, py, pz + 1.1)
				if sx and sy then
					dxDrawText(labelFull, sx + 1, sy + 1, sx + 1, sy + 1, textShadow, 1, "default-bold", "center", "bottom")
					dxDrawText(labelFull, sx, sy, sx, sy, textColor, 1, "default-bold", "center", "bottom")
				end
			end
		end
	end
end

setWallActive = function(state)
	state = state == true
	if state == active then
		return
	end
	active = state
	if active then
		if not renderAttached then
			addEventHandler("onClientRender", root, drawWall)
			renderAttached = true
		end
		local d = tonumber(cfg.Distance) or 200
		outputChatBox("#00ff00Localizar jugadores: #ffffffactivado (#ffff00" .. d .. "m#ffffff).", 255, 255, 255, true)
	else
		if renderAttached then
			removeEventHandler("onClientRender", root, drawWall)
			renderAttached = false
		end
		outputChatBox("#ff0000Localizar jugadores: #ffffffdesactivado.", 255, 255, 255, true)
	end
end

addEvent("LocalizarPlayers:toggle", true)
addEventHandler("LocalizarPlayers:toggle", root, function()
	setWallActive(not active)
end)

addEvent("LocalizarPlayers:forceOff", true)
addEventHandler("LocalizarPlayers:forceOff", root, function()
	if active then
		setWallActive(false)
	end
end)

addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
	if dataName == "account:gmduty" and getElementData(localPlayer, "account:gmduty") ~= true then
		setWallActive(false)
	end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	if renderAttached then
		removeEventHandler("onClientRender", root, drawWall)
		renderAttached = false
	end
	active = false
end)
