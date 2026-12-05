--[[
Copyright (c) 2010 MTA: Paradise
Copyright (c) 2020 DownTown RolePlay
]]

addEvent("onSendTablePickupInts", true)

local iconTexture = dxCreateTexture("main.png")
local fontInfo = dxCreateFont("RobotoL.ttf", 10)
local localPlayer = localPlayer

local DRAW_DISTANCE = 20
local DRAW_DIST_SQ = DRAW_DISTANCE * DRAW_DISTANCE
local CLOSE_DIST_SQ = 1
local LOS_CACHE_MS = 200
local VEHICLE_SKIP_MPH = 20

local nearbyEntries = {}
local renderAttached = false
local render3dInts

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
		addEventHandler("onClientRender", root, render3dInts)
		renderAttached = true
	elseif not active and renderAttached then
		removeEventHandler("onClientRender", root, render3dInts)
		renderAttached = false
	end
end

local function cacheEntryFromColshape(colshape)
	local intType = tonumber(getElementData(colshape, "type"))
	return {
		element = colshape,
		x = select(1, getElementPosition(colshape)),
		y = select(2, getElementPosition(colshape)),
		z = select(3, getElementPosition(colshape)),
		interior = getElementInterior(colshape),
		dimension = getElementDimension(colshape),
		name = getElementData(colshape, "name"),
		owner = getElementData(colshape, "characterName"),
		id = getElementData(colshape, "interiorID"),
		intType = intType,
		price = getElementData(colshape, "price"),
		losTick = 0,
		losVisible = false,
	}
end

local function buildOwnerText(entry, gmDuty)
	local owner = entry.owner
	local id = entry.id
	local intType = entry.intType

	if owner == false and id and (intType == 1 or intType == 2) then
		return "Sin dueño. Está a la venta. ( ID: " .. id .. " )"
	elseif owner == false and id and intType == 0 then
		return "Dueño: desconocido ( ID: " .. id .. " )"
	elseif owner == false and intType == 3 and not id then
		return "(Alquiler) Dueño: Motel Renta."
	elseif owner == false and intType == 3 and id then
		return "(Alquiler) Dueño: Motel Renta ( ID: " .. id .. " )"
	elseif gmDuty and owner then
		return "Dueño: " .. owner .. "( ID: " .. id .. " )"
	elseif id then
		return "Dueño: desconocido ( ID: " .. id .. " )"
	end
	return "Dueño: desconocido"
end

local function buildDisplayText(entry)
	local text = entry.name
	if not text then
		return nil
	end

	local price = entry.price
	local intType = entry.intType
	if price and intType ~= 3 then
		text = text .. "\nPresiona 'P' para obtener más información sobre su compra."
	elseif price and intType == 3 then
		text = text .. "\nPresiona 'P' para alquilar por $" .. price .. " cada payday."
	end
	return text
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

local function drawMarkerIcon(entry, distCam)
	if not iconTexture then
		return
	end

	local imgX, imgY = getScreenFromWorldPosition(entry.x, entry.y, entry.z + 0.35)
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

render3dInts = function()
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
	local gmDuty = getElementData(localPlayer, "account:gmduty") == true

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
					drawMarkerIcon(entry, distCam)

					local showLabel = distCamSq < CLOSE_DIST_SQ
					if not showLabel then
						if now - entry.losTick >= LOS_CACHE_MS then
							entry.losVisible = hasLineOfSight(cx, cy, cz, entry.x, entry.y, entry.z)
							entry.losTick = now
						end
						showLabel = entry.losVisible
					end

					if showLabel then
						local displayText = buildDisplayText(entry)
						if displayText then
							local sx, sy = getScreenFromWorldPosition(entry.x, entry.y, entry.z + 0.6)
							if sx and sy then
								local ownerText = buildOwnerText(entry, gmDuty)

								dxDrawText(
									displayText,
									sx, sy - 55, sx, sy,
									tocolor(255, 0, 0, 255),
									1.05, fontInfo, "center", "center"
								)

								dxDrawText(
									ownerText,
									sx, sy - 15, sx, sy,
									tocolor(255, 255, 255, 255),
									1, fontInfo, "center", "center"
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

local function sendTablePickupInts(tabl)
	rebuildNearbyFromElements(tabl)
end

addEventHandler("onSendTablePickupInts", root, sendTablePickupInts)

addEventHandler("onClientResourceStart", resourceRoot, function()
	triggerServerEvent("interiors:requestSync", localPlayer)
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

local function shouldSkipCameraSync()
	if getElementData(localPlayer, "selector:visible") then
		return true
	end
	if getElementData(localPlayer, "propiedades:preview") then
		return true
	end
	if getElementData(localPlayer, "isSpectating") or getElementData(localPlayer, "spec") then
		return true
	end
	if getElementData(localPlayer, "jugando") then
		return true
	end
	return false
end

addEventHandler("onClientElementInteriorChange", localPlayer, function()
	if shouldSkipCameraSync() then
		return
	end
	setCameraInterior(getElementInterior(localPlayer) or 0)
end)

setTimer(function()
	if not isElement(localPlayer) or shouldSkipCameraSync() then
		return
	end
	setCameraInterior(getElementInterior(localPlayer) or 0)
end, 2000, 0)
