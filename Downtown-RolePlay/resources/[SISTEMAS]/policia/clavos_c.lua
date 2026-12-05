local stingers = {}
local renderActive = false
local wheelCheckTimer = nil

function getPointFrontOfElement(element, distance)
	local x, y, z = getElementPosition(element)
	local rx, ry, rz = getElementRotation(element)
	x = x + (distance * (math.sin(math.rad(-rz))))
	y = y + (distance * (math.cos(math.rad(-rz))))
	return x, y, z
end

function getPositionFromElementAtOffset(element, x, y, z)
	if not x or not y or not z then
		return x, y, z
	end
	local matrix = getElementMatrix(element)
	local offX = x * matrix[1][1] + y * matrix[2][1] + z * matrix[3][1] + matrix[4][1]
	local offY = x * matrix[1][2] + y * matrix[2][2] + z * matrix[3][2] + matrix[4][2]
	local offZ = x * matrix[1][3] + y * matrix[2][3] + z * matrix[3][3] + matrix[4][3]
	return offX, offY, offZ
end

function getVehicleWheelPosition(vehicle, wheel)
	if not vehicle then return end
	local x, y, z = 0, 0, 0
	local minX, minY, minZ, maxX, maxY, maxZ = getElementBoundingBox(vehicle)
	if wheel == 1 then
		x, y, z = getPositionFromElementAtOffset(vehicle, minX, maxY, minZ)
	elseif wheel == 2 then
		x, y, z = getPositionFromElementAtOffset(vehicle, minX, -maxY, minZ)
	elseif wheel == 3 then
		x, y, z = getPositionFromElementAtOffset(vehicle, maxX, maxY, minZ)
	elseif wheel == 4 then
		x, y, z = getPositionFromElementAtOffset(vehicle, maxX, -maxY, minZ)
	end
	return x, y, z
end

function plantStingerCommand()
	local x, y, z = getPointFrontOfElement(getLocalPlayer(), 3)
	local rx, ry, rz = getElementRotation(getLocalPlayer())
	z = getGroundPosition(x, y, z)
	triggerServerEvent("onCreateStinger", getLocalPlayer(), x, y, z, rx, ry, rz)
end
addCommandHandler("tirarclavos", plantStingerCommand)

local function trackStinger(el)
	if isElement(el) and getElementType(el) == "object" and getElementData(el, "isStinger") then
		stingers[el] = true
	end
end

local function untrackStinger(el)
	stingers[el] = nil
end

local function refreshStingerCache()
	stingers = {}
	for _, obj in ipairs(getElementsByType("object", root, true)) do
		trackStinger(obj)
	end
end

local function checkWheelsVsStingers()
	if not isPedInVehicle(localPlayer) then
		return
	end
	local vehicle = getPedOccupiedVehicle(localPlayer)
	if not vehicle or next(stingers) == nil then
		return
	end

	local wx1, wy1, wz1 = getVehicleWheelPosition(vehicle, 1)
	local wx2, wy2, wz2 = getVehicleWheelPosition(vehicle, 2)
	local wx3, wy3, wz3 = getVehicleWheelPosition(vehicle, 3)
	local wx4, wy4, wz4 = getVehicleWheelPosition(vehicle, 4)

	for v in pairs(stingers) do
		if not isElement(v) then
			stingers[v] = nil
		else
			local vx, vy, vz = getElementPosition(v)
			if getDistanceBetweenPoints3D(wx1, wy1, wz1, vx, vy, vz) <= 2.0 then
				setVehicleWheelStates(vehicle, 1, -1, -1, -1)
			end
			if getDistanceBetweenPoints3D(wx2, wy2, wz2, vx, vy, vz) <= 2.0 then
				setVehicleWheelStates(vehicle, -1, 1, -1, -1)
			end
			if getDistanceBetweenPoints3D(wx3, wy3, wz3, vx, vy, vz) <= 2.0 then
				setVehicleWheelStates(vehicle, -1, -1, 1, -1)
			end
			if getDistanceBetweenPoints3D(wx4, wy4, wz4, vx, vy, vz) <= 2.0 then
				setVehicleWheelStates(vehicle, -1, -1, -1, 1)
			end
		end
	end

	local r1, r2, r3, r4 = getVehicleWheelStates(vehicle)
	local pinchado = getElementData(vehicle, "pinchado")
	local nRueda = 0
	if r1 > 0 then nRueda = nRueda + 1 end
	if r2 > 0 then nRueda = nRueda + 1 end
	if r3 > 0 then nRueda = nRueda + 1 end
	if r4 > 0 then nRueda = nRueda + 1 end
	if nRueda >= 2 and not pinchado then
		triggerServerEvent("onLimitarCoche", localPlayer, vehicle)
		setElementData(vehicle, "pinchado", true)
	end
end

local function refreshWheelCheck()
	local need = isPedInVehicle(localPlayer) and next(stingers) ~= nil
	if need and not wheelCheckTimer then
		wheelCheckTimer = setTimer(checkWheelsVsStingers, 150, 0)
	elseif not need and wheelCheckTimer then
		if isTimer(wheelCheckTimer) then
			killTimer(wheelCheckTimer)
		end
		wheelCheckTimer = nil
	end
end

addEventHandler("onClientElementStreamIn", root, function()
	trackStinger(source)
	refreshWheelCheck()
end)

addEventHandler("onClientElementStreamOut", root, function()
	untrackStinger(source)
	refreshWheelCheck()
end)

addEventHandler("onClientElementDestroy", root, function()
	untrackStinger(source)
	refreshWheelCheck()
end)

addEventHandler("onClientElementDataChange", root, function(dataName)
	if dataName ~= "isStinger" then
		return
	end
	if getElementData(source, "isStinger") then
		trackStinger(source)
	else
		untrackStinger(source)
	end
	refreshWheelCheck()
end)

addEventHandler("onClientPlayerVehicleEnter", localPlayer, refreshWheelCheck)
addEventHandler("onClientPlayerVehicleExit", localPlayer, refreshWheelCheck)

addEventHandler("onClientResourceStart", resourceRoot, function()
	refreshStingerCache()
	refreshWheelCheck()
end)

function onCreateStinger(x, y, z)
	if getDistanceBetweenPoints3D(x, y, z, getElementPosition(localPlayer)) <= 10 then
		local sound = playSound3D("plant.wav", x, y, z)
		setSoundMaxDistance(sound, 10)
	end
end
addEvent("onCreateStinger", true)
addEventHandler("onCreateStinger", root, onCreateStinger)
