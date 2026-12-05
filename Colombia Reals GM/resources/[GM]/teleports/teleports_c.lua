--[[
Copyright (c) 2010 MTA: Paradise
Copyright (c) 2020 DownTown RolePlay
]]

addEvent("onSendTablePickupTeleports", true)

local iconTexture
local fontInfo
local localPlayer = localPlayer

local DRAW_DISTANCE = 30
local DRAW_DIST_SQ = DRAW_DISTANCE * DRAW_DISTANCE
local CLOSE_DIST_SQ = 2.25
local LOS_CACHE_MS = 200
local VEHICLE_SKIP_MPH = 20

local nearbyEntries = {}
local renderAttached = false
local render3dTps

local function getVehicleVelocity(vehicle)
	local speedx, speedy, speedz = getElementVelocity(vehicle)
	local actualSpeed = (speedx ^ 2 + speedy ^ 2 + speedz ^ 2) ^ 0.5
	return math.floor(actualSpeed * 160)
end

local function setRenderActive(active)
	if active and not renderAttached then
		addEventHandler("onClientRender", root, render3dTps)
		renderAttached = true
	elseif not active and renderAttached then
		removeEventHandler("onClientRender", root, render3dTps)
		renderAttached = false
	end
end

local function clearNearby()
	nearbyEntries = {}
end

local function cacheEntryFromColshape(colshape)
	return {
		element = colshape,
		x = select(1, getElementPosition(colshape)),
		y = select(2, getElementPosition(colshape)),
		z = select(3, getElementPosition(colshape)),
		interior = getElementInterior(colshape),
		dimension = getElementDimension(colshape),
		name = getElementData(colshape, "name"),
		losTick = 0,
		losVisible = false,
	}
end

local function rebuildNearbyFromElements(elements)
	clearNearby()
	if type(elements) ~= "table" then
		setRenderActive(false)
		return
	end

	for i = 1, #elements do
		local colshape = elements[i]
		if isElement(colshape) then
			nearbyEntries[#nearbyEntries + 1] = cacheEntryFromColshape(colshape)
		end
	end

	setRenderActive(#nearbyEntries > 0)
end

local function hasLineOfSight(cx, cy, cz, px, py, pz)
	return isLineOfSightClear(cx, cy, cz, px, py, pz + 0.5, true, true, true, true, false, false, true, localPlayer)
end

render3dTps = function()
	if not isElement(localPlayer) then
		return
	end

	local vehicle = getPedOccupiedVehicle(localPlayer)
	if vehicle and isElement(vehicle) and getVehicleVelocity(vehicle) >= VEHICLE_SKIP_MPH then
		return
	end

	local cx, cy, cz = getCameraMatrix()
	local playerInterior = getElementInterior(localPlayer)
	local playerDimension = getElementDimension(localPlayer)
	local px, py, pz = getElementPosition(localPlayer)
	local now = getTickCount()
	local showIcon = iconTexture

	for i = #nearbyEntries, 1, -1 do
		local entry = nearbyEntries[i]
		local colshape = entry.element

		if not isElement(colshape) then
			table.remove(nearbyEntries, i)
		elseif entry.interior ~= playerInterior or entry.dimension ~= playerDimension then
			table.remove(nearbyEntries, i)
		else
			local dx = entry.x - px
			local dy = entry.y - py
			local dz = entry.z - pz
			if dx * dx + dy * dy + dz * dz > DRAW_DIST_SQ then
				table.remove(nearbyEntries, i)
			else
				local distCamSq = (entry.x - cx) ^ 2 + (entry.y - cy) ^ 2 + (entry.z - cz) ^ 2
				if distCamSq <= DRAW_DIST_SQ then
					local distCam = distCamSq ^ 0.5
					local showLabel = distCamSq < CLOSE_DIST_SQ
					if not showLabel then
						if now - entry.losTick >= LOS_CACHE_MS then
							entry.losVisible = hasLineOfSight(cx, cy, cz, entry.x, entry.y, entry.z)
							entry.losTick = now
						end
						showLabel = entry.losVisible
					end

					local name = entry.name
					if name and name ~= "false" then
						if showIcon then
							local imgX, imgY = getScreenFromWorldPosition(entry.x, entry.y, entry.z + 0.35)
							if imgX and imgY then
								local scale = math.max(0.65, 1 - (distCam / 38))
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
						end

						if showLabel then
							local sx, sy = getScreenFromWorldPosition(entry.x, entry.y, entry.z + 0.6)
							if sx and sy then
								dxDrawText(
									tostring(name),
									sx, sy - 40, sx, sy,
									tocolor(255, 255, 255, 255),
									1.05, fontInfo or "default-bold", "center", "center"
								)
							end
						end
					end
				end
			end
		end
	end

	if #nearbyEntries == 0 then
		setRenderActive(false)
	end
end

addEventHandler("onSendTablePickupTeleports", root, rebuildNearbyFromElements)

addEventHandler("onClientResourceStart", resourceRoot, function()
	iconTexture = dxCreateTexture("main.png")
	fontInfo = dxCreateFont("RobotoL.ttf", 10)
	triggerServerEvent("teleports:requestSync", localPlayer)
end)

addEventHandler("onClientElementDestroy", resourceRoot, function()
	for i = #nearbyEntries, 1, -1 do
		if nearbyEntries[i].element == source then
			table.remove(nearbyEntries, i)
		end
	end
	if #nearbyEntries == 0 then
		setRenderActive(false)
	end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	setRenderActive(false)
	clearNearby()
	if isElement(iconTexture) then
		destroyElement(iconTexture)
	end
	if isElement(fontInfo) then
		destroyElement(fontInfo)
	end
end)
