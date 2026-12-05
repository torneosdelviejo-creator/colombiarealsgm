--[[
Copyright (c) 2010 MTA: Paradise
Copyright (c) 2020 DownTown RolePlay
Copyright (c) 2017 DownTown RolePlay
]]

addEvent("onSendTablePickup3DText", true)

local localPlayer = getLocalPlayer()
local render3dText
local DRAW_DISTANCE = 15
local DRAW_DIST_SQ = DRAW_DISTANCE * DRAW_DISTANCE
local LOS_CACHE_MS = 200
local VEHICLE_SKIP_MPH = 20

local nearbyEntries = {}
local renderAttached = false

local function getVehicleVelocity(vehicle)
	local speedx, speedy, speedz = getElementVelocity(vehicle)
	local actualSpeed = (speedx ^ 2 + speedy ^ 2 + speedz ^ 2) ^ 0.5
	return math.floor(actualSpeed * 160)
end

local function clearNearby()
	nearbyEntries = {}
end

local function setRenderActive(active)
	if active and not renderAttached then
		addEventHandler("onClientRender", root, render3dText)
		renderAttached = true
	elseif not active and renderAttached then
		removeEventHandler("onClientRender", root, render3dText)
		renderAttached = false
	end
end

local function rebuildNearbyFromElements(elements)
	clearNearby()
	if type(elements) ~= "table" then
		setRenderActive(false)
		return
	end

	local interior = getElementInterior(localPlayer)
	local dimension = getElementDimension(localPlayer)

	for i = 1, #elements do
		local element = elements[i]
		if isElement(element) then
			local x, y, z = getElementPosition(element)
			nearbyEntries[#nearbyEntries + 1] = {
				element = element,
				text = tostring(getElementData(element, "text") or ""),
				x = x,
				y = y,
				z = z,
				interior = getElementInterior(element),
				dimension = getElementDimension(element),
				losTick = 0,
				losVisible = false,
			}
		end
	end

	setRenderActive(#nearbyEntries > 0)
end

local function hasLineOfSight(cx, cy, cz, px, py, pz)
	return isLineOfSightClear(cx, cy, cz, px, py, pz + 0.5, true, true, true, true, false, false, true, localPlayer)
end

render3dText = function()
	if not isElement(localPlayer) then
		return
	end
	if getElementData(localPlayer, "nohud") then
		return
	end

	local vehicle = getPedOccupiedVehicle(localPlayer)
	if vehicle and isElement(vehicle) and getVehicleVelocity(vehicle) >= VEHICLE_SKIP_MPH then
		return
	end

	local cx, cy, cz = getCameraMatrix()
	local interior = getElementInterior(localPlayer)
	local dimension = getElementDimension(localPlayer)
	local now = getTickCount()
	local px, py, pz = getElementPosition(localPlayer)

	for i = #nearbyEntries, 1, -1 do
		local entry = nearbyEntries[i]
		local element = entry.element

		if not isElement(element) then
			table.remove(nearbyEntries, i)
		else
			if entry.interior ~= interior or entry.dimension ~= dimension then
				table.remove(nearbyEntries, i)
			else
				local dx = entry.x - px
				local dy = entry.y - py
				local dz = entry.z - pz
				if dx * dx + dy * dy + dz * dz > DRAW_DIST_SQ then
					table.remove(nearbyEntries, i)
				else
					local distCam = (entry.x - cx) ^ 2 + (entry.y - cy) ^ 2 + (entry.z - cz) ^ 2
					if distCam <= DRAW_DIST_SQ then
						if now - entry.losTick >= LOS_CACHE_MS then
							entry.losVisible = hasLineOfSight(cx, cy, cz, entry.x, entry.y, entry.z)
							entry.losTick = now
						end

						if entry.losVisible then
							local sx, sy = getScreenFromWorldPosition(entry.x, entry.y, entry.z + 0.4)
							if sx and sy then
								local text = entry.text
								dxDrawText(text, sx + 2, sy + 2, sx, sy, tocolor(0, 0, 0, 255), 1, "default-bold", "center", "center")
								dxDrawText(text, sx, sy, sx, sy, tocolor(255, 255, 255, 255), 1, "default-bold", "center", "center")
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

local function sendTablePickup3DText(tabl)
	rebuildNearbyFromElements(tabl)
end

addEventHandler("onSendTablePickup3DText", root, sendTablePickup3DText)

addEventHandler("onClientResourceStart", resourceRoot, function()
	triggerServerEvent("3dtext:requestSync", localPlayer)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	setRenderActive(false)
	clearNearby()
end)
