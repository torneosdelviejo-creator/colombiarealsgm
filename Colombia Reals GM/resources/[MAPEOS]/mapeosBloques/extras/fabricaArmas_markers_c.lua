--[[
  Iconos de entrada/salida estilo interiors (main.png)
]]

local iconTexture = dxCreateTexture("main.png")
local fontInfo = dxCreateFont("RobotoL.ttf", 10) or "default-bold"

local DRAW_DISTANCE = 20
local DRAW_DIST_SQ = DRAW_DISTANCE * DRAW_DISTANCE

local pickups = {} -- { x, y, z, interior, dimension, name, hint }
local renderAttached = false

local function setRenderActive(active)
	if active and not renderAttached then
		addEventHandler("onClientRender", root, drawFabricaPickups)
		renderAttached = true
	elseif not active and renderAttached then
		removeEventHandler("onClientRender", root, drawFabricaPickups)
		renderAttached = false
	end
end

local function drawMarkerIcon(x, y, z, distCam)
	if not iconTexture then
		return
	end
	local imgX, imgY = getScreenFromWorldPosition(x, y, z + 0.35)
	if not imgX or not imgY then
		return
	end
	local scale = math.max(0.7, 1 - (distCam / 28))
	local width = 180 * scale
	local height = 90 * scale
	dxDrawImage(
		imgX - width / 2,
		imgY - height / 2 + 18,
		width, height,
		iconTexture,
		0, 0, 0,
		tocolor(255, 255, 255, 255)
	)
end

function drawFabricaPickups()
	if not isElement(localPlayer) or #pickups == 0 then
		setRenderActive(false)
		return
	end

	local cx, cy, cz = getCameraMatrix()
	local px, py, pz = getElementPosition(localPlayer)
	local pInt = getElementInterior(localPlayer)
	local pDim = getElementDimension(localPlayer)

	for i = 1, #pickups do
		local e = pickups[i]
		if e.interior == pInt and e.dimension == pDim then
			local dx = e.x - px
			local dy = e.y - py
			local dz = e.z - pz
			local distPlayerSq = dx * dx + dy * dy + dz * dz
			if distPlayerSq <= DRAW_DIST_SQ then
				local distCamSq = (e.x - cx) ^ 2 + (e.y - cy) ^ 2 + (e.z - cz) ^ 2
				if distCamSq <= DRAW_DIST_SQ then
					local distCam = distCamSq ^ 0.5
					drawMarkerIcon(e.x, e.y, e.z, distCam)

					local sx, sy = getScreenFromWorldPosition(e.x, e.y, e.z + 0.6)
					if sx and sy and distCam < 8 then
						dxDrawText(e.name or "", sx, sy - 40, sx, sy, tocolor(255, 0, 0, 255), 1.05, fontInfo, "center", "center")
						if e.hint then
							dxDrawText(e.hint, sx, sy - 18, sx, sy, tocolor(255, 255, 255, 255), 1, fontInfo, "center", "center")
						end
					end
				end
			end
		end
	end
end

addEvent("MapsPack:fabricaPickups", true)
addEventHandler("MapsPack:fabricaPickups", resourceRoot, function(list)
	pickups = type(list) == "table" and list or {}
	setRenderActive(#pickups > 0)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	triggerServerEvent("MapsPack:requestFabricaPickups", localPlayer)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	setRenderActive(false)
	pickups = {}
	if isElement(iconTexture) then
		destroyElement(iconTexture)
	end
	if isElement(fontInfo) then
		destroyElement(fontInfo)
	end
end)
