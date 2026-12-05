-- Cortes (ALS) only — motor de GTA se queda normal

ALS_ENABLED = true
ALS_SOUND_DISTANCE = 45
ALS_UPDATE_SKIP = 1 -- 1 de cada 2 frames
ALS_COOLDOWN_MS = 2800
ALS_CHANCE_GEAR = 10
ALS_CHANCE_LIFT = 8
ALS_CHANCE_REVLIMIT = 4

local IDLE_RPM = 800
local MAX_RPM = 7000
local SHIFT_UP_RPM = MAX_RPM * 0.91
local SHIFT_DOWN_RPM = (IDLE_RPM + MAX_RPM) / 2.5

local alsOffsets = {
	[602] = { {0.6, -2.3, -0.35}, {-0.6, -2.3, -0.35} },
	[436] = { {0.6, -2.65, -0.295}, {-0.6, -2.65, -0.295} },
	[412] = { {0.2, -2.3, 0.15}, {-0.2, -2.3, 0.15} },
	[500] = { {0.7, -2.25, -0.5} },
	[603] = { {0.2, -2.4, -0.35}, {-0.2, -2.4, -0.35} },
	[551] = { {0.73, -2.7, -0.3} },
	[526] = { {-0.37, -2.2, -0.35} },
	[420] = { {-0.5, -2.4, -0.48} },
	[566] = { {0.55, -2.55, -0.26}, {-0.55, -2.55, -0.26} },
	[445] = { {0.6, -2.4, -0.45}, {-0.6, -2.4, -0.45} },
	[580] = { {0.7, -2.3, -0.3}, {-0.7, -2.3, -0.3} },
	[518] = { {0.7, -2.15, -0.5}, {-0.7, -2.15, -0.5} },
	[585] = { {0.62, -2, -0.69} },
	[560] = { {0.4, -2.15, -0.48}, {-0.4, -2.15, -0.48} },
	[438] = { {0.62, -2.3, -0.37} },
	[458] = { {0.62, -2.43, -0.25}, {-0.62, -2.43, -0.25} },
	[410] = { {0.62, -2.13, -0.36}, {-0.62, -2.13, -0.36} },
	[479] = { {0.6, -2.7, -0.5}, {-0.6, -2.7, -0.5} },
	[533] = { {0.6, -2.7, -0.22}, {-0.6, -2.7, -0.22} },
	[549] = { {-0.6, -2.3, -0.35} },
	[559] = { {0.45, -2.4, -0.55}, {-0.45, -2.4, -0.55} },
	[546] = { {0.4, -2.4, -0.30}, {-0.4, -2.4, -0.30} },
	[402] = { {0.64, -2.2, -0.21}, {-0.64, -2.2, -0.21} },
	[429] = { {0.64, -2, -0.21}, {-0.64, -2, -0.21} },
	[419] = { {0.64, -2.5, -0.50}, {-0.64, -2.5, -0.50} },
	[534] = { {0.64, -2.5, -0.50}, {-0.64, -2.5, -0.50} },
	[467] = { {0.6, -2.7, -0.50}, {-0.6, -2.7, -0.50} },
	[565] = { {0.52, -2.3, -0.30}, {-0.52, -2.3, -0.30} },
	[562] = { {-0.5, -2.5, -0.35} },
	[496] = { {0.12, -2.3, -0.30}, {-0.12, -2.3, -0.30} },
	[503] = { {0.63, -2.35, -0.40}, {-0.63, -2.35, -0.40} },
	[492] = { {0.61, -2.32, -0.45} },
	[567] = { {0.5, -2.5, -0.30}, {-0.5, -2.5, -0.30} },
	[426] = { {0.5, -2.13, -0.25}, {-0.5, -2.13, -0.25} },
	[502] = { {0.2, -2.2, 0.4}, {-0.2, -2.2, 0.4} },
	[541] = { {0.5, -2.8, -0.25}, {-0.5, -2.8, -0.25} },
	[411] = { {0.6, -2.5, -0.45}, {-0.6, -2.5, -0.45} },
	[451] = { {0, -2.5, -0.35}, {-0.3, -2.5, -0.45} },
	[415] = { {0.72, -2.5, -0.35} },
	[401] = { {0.5, -2.1, -0.35} },
}

local tracked = {}
local frameToggle = false
local updateAls

local function getPositionFromElementOffset(element, offX, offY, offZ)
	local m = getElementMatrix(element)
	if not m then return getElementPosition(element) end
	return offX * m[1][1] + offY * m[2][1] + offZ * m[3][1] + m[4][1],
	       offX * m[1][2] + offY * m[2][2] + offZ * m[3][2] + m[4][2],
	       offX * m[1][3] + offY * m[2][3] + offZ * m[3][3] + m[4][3]
end

local function vehicleHasALS(vehicle)
	local upgrades = getElementData(vehicle, "vehicle:upgrades")
	return type(upgrades) == "table" and upgrades.als == true
end

local function calculateGearRatios(vehicle, maxRPM)
	local ratios = {}
	local handling = getVehicleHandling(vehicle)
	local gears = math.max(4, handling.numberOfGears)
	local maxVelocity = handling.maxVelocity
	local curGear, curRatio = 1, 0
	local mRPM = ((maxRPM * gears) / (maxVelocity * 100)) * maxRPM

	repeat
		if mRPM / curGear > maxRPM * curRatio then
			curRatio = curRatio + 0.1 / curGear
		else
			ratios[curGear] = curRatio * 0.95
			curGear = curGear + 1
			curRatio = 0
		end
	until #ratios == gears

	ratios[0] = 0
	ratios[-1] = ratios[1]
	return ratios
end

local function destroyEffects(data)
	if not data.effects then return end
	for ef in pairs(data.effects) do
		if isElement(ef) then destroyElement(ef) end
	end
	data.effects = {}
end

local function stopAlsSound(data)
	if isElement(data.alsSound) then
		destroyElement(data.alsSound)
	end
	data.alsSound = nil
end

local alsPreRenderAttached = false

local function syncAlsPreRender()
	local need = ALS_ENABLED and next(tracked) ~= nil
	if need and not alsPreRenderAttached then
		addEventHandler("onClientPreRender", root, updateAls)
		alsPreRenderAttached = true
	elseif not need and alsPreRenderAttached then
		removeEventHandler("onClientPreRender", root, updateAls)
		alsPreRenderAttached = false
	end
end

function streamOutVehicle(vehicle)
	local data = tracked[vehicle]
	if not data then return end
	stopAlsSound(data)
	destroyEffects(data)
	tracked[vehicle] = nil
	syncAlsPreRender()
end

function streamInVehicle(vehicle)
	if tracked[vehicle] then return end
	if not isElement(vehicle) or not vehicleHasALS(vehicle) then return end
	tracked[vehicle] = {
		gear = 1,
		currentGear = 1,
		previousGear = 1,
		rpm = IDLE_RPM,
		lastAlsTick = 0,
		effects = {},
	}
	addEventHandler("onClientElementDestroy", vehicle, function()
		streamOutVehicle(source)
	end)
	syncAlsPreRender()
end

local function playAls(vehicle, data, x, y, z)
	if isElement(data.alsSound) then return end

	data.alsSound = playSound3D((NeonRoot or "") .. "sounds/als" .. math.random(1, 13) .. ".wav", x, y, z, false)
	setSoundVolume(data.alsSound, 0.65)
	setSoundSpeed(data.alsSound, 1.05)
	setSoundMaxDistance(data.alsSound, ALS_SOUND_DISTANCE)
	setSoundEffectEnabled(data.alsSound, "compressor", true)

	local offsets = alsOffsets[getElementModel(vehicle)]
	if offsets and offsets[1] then
		local ox, oy, oz = offsets[1][1], offsets[1][2], offsets[1][3]
		local ef = createEffect("gunflash", x, y, z, 0, 0, 0)
		setEffectSpeed(ef, 0.25)
		setEffectDensity(ef, 1.2)
		data.effects[ef] = { ox, oy, oz, 90, 0, 180 }
		setTimer(function()
			if data.effects then data.effects[ef] = nil end
			if isElement(ef) then destroyElement(ef) end
		end, 700, 1)
	end

	data.activeALS = false
end

updateAls = function(dt)
	if not ALS_ENABLED then return end

	frameToggle = not frameToggle
	if ALS_UPDATE_SKIP == 1 and frameToggle then return end
	dt = dt * (ALS_UPDATE_SKIP + 1)

	local cx, cy, cz = getCameraMatrix()
	local now = getTickCount()
	local maxDistSq = (ALS_SOUND_DISTANCE * 1.5) ^ 2

	for vehicle, data in pairs(tracked) do
		if not isElement(vehicle) then
			tracked[vehicle] = nil
		elseif not vehicleHasALS(vehicle) or not getVehicleEngineState(vehicle) then
			stopAlsSound(data)
			destroyEffects(data)
			data.rpm = 0
			data.gear = 1
		else
			local x, y, z = getElementPosition(vehicle)
			local dx, dy, dz = x - cx, y - cy, z - cz
			local distSq = dx * dx + dy * dy + dz * dz

			if distSq >= maxDistSq then
				stopAlsSound(data)
			else
				local rx, ry, rz = getElementRotation(vehicle)
				local velocity = Vector3(getElementVelocity(vehicle)).length * 180
				local controller = getVehicleController(vehicle)
				local throttle = controller and getPedControlState(controller, "accelerate") or false
				local isSkidding = controller and (
					((getPedControlState(controller, "accelerate") and getPedControlState(controller, "brake_reverse"))
						or getPedControlState(controller, "handbrake")) and velocity < 40
				) or false

				local forceNeutral = isSkidding
					or (isLineOfSightClear(x, y, z, x, y, z - (getElementDistanceFromCentreOfMassToBaseOfModel(vehicle) * 1.25), true, false, false, true, true, false, false, vehicle) and throttle)
					or isElementFrozen(vehicle) or isElementInWater(vehicle)
					or (rx > 110 and rx < 250)

				data.prevThrottle = data.throttle
				data.throttle = throttle
				data.throttlingRPM = data.throttlingRPM or 0
				data.changingRPM = data.changingRPM or 0
				data.effects = data.effects or {}

				local gearRatios = calculateGearRatios(vehicle, MAX_RPM)
				local wheelRpm = velocity * 100
				local rpm = controller and (wheelRpm * (gearRatios[data.gear] or 0)) or IDLE_RPM

				if not forceNeutral then
					data.throttlingRPM = math.max(0, data.throttlingRPM - (MAX_RPM * 0.0012) * dt)
				else
					if throttle then
						data.throttlingRPM = data.throttlingRPM + (MAX_RPM * 0.0012) * dt
					else
						data.throttlingRPM = math.max(0, data.throttlingRPM - (MAX_RPM * 0.0012) * dt)
					end
					data.throttlingRPM = math.min(data.throttlingRPM, MAX_RPM)
				end
				rpm = rpm + data.throttlingRPM + data.changingRPM

				local changedGear = false
				if data.changingGear and data.changingTargetRPM then
					local progress = (now - data.changingTargetRPM.time) / 300
					data.changingRPM = interpolateBetween(data.changingTargetRPM.target, 0, 0, 0, 0, 0, progress, "InQuad")
					if progress >= 1 then
						data.changingGear = false
						data.changingRPM = 0
						data.changingTargetRPM = false
					end
				end

				if data.previousGear ~= data.currentGear then
					changedGear = (data.currentGear < data.previousGear) and "down" or "up"
					data.changingGear = data.currentGear
					local nextrpm = wheelRpm * (gearRatios[data.currentGear] or 0)
					data.changingRPM = rpm - nextrpm
					data.changingTargetRPM = { target = data.changingRPM, time = now }
					data.gear = data.currentGear
				end
				data.previousGear = data.currentGear

				if not data.changingGear and data.throttlingRPM == 0 and wheelRpm > 200 then
					if rpm > SHIFT_UP_RPM and throttle then
						data.currentGear = math.min(data.currentGear + 1, math.max(4, getVehicleHandling(vehicle).numberOfGears))
					elseif rpm < SHIFT_DOWN_RPM then
						data.currentGear = math.max(1, data.currentGear - 1)
					end
				end

				if rpm < IDLE_RPM then
					rpm = IDLE_RPM + math.random(0, 100)
				elseif rpm > MAX_RPM then
					rpm = MAX_RPM - math.random(0, 100)
					data.wasRevLimited = true
				end

				local alsReady = (now - (data.lastAlsTick or 0)) >= ALS_COOLDOWN_MS
				if alsReady then
					if data.wasRevLimited then
						if (data.rpm or 0) < MAX_RPM * 0.98 then
							data.wasRevLimited = false
							if math.random(1, ALS_CHANCE_REVLIMIT) == 1 then
								data.activeALS = true
								data.lastAlsTick = now
							end
						end
					elseif changedGear == "up" and math.random(1, ALS_CHANCE_GEAR) == 1 then
						data.activeALS = true
						data.lastAlsTick = now
					elseif data.prevThrottle and not throttle and (data.rpm or 0) > MAX_RPM * 0.62 and math.random(1, ALS_CHANCE_LIFT) == 1 then
						data.activeALS = true
						data.lastAlsTick = now
					end
				elseif data.wasRevLimited and (data.rpm or 0) < MAX_RPM * 0.98 then
					data.wasRevLimited = false
				end

				data.rpm = rpm

				if data.activeALS then
					playAls(vehicle, data, x, y, z)
				end

				if isElement(data.alsSound) then
					setElementPosition(data.alsSound, x, y, z)
				end

				for ef, offset in pairs(data.effects) do
					if isElement(ef) then
						local ox, oy, oz = getPositionFromElementOffset(vehicle, offset[1], offset[2], offset[3])
						setElementPosition(ef, ox, oy, oz)
						setElementRotation(ef, offset[4] - rx, offset[5] - ry, offset[6] - rz)
					end
				end
			end
		end
	end
end

local function getGTARPM(vehicle)
	if not vehicle then return 0 end
	local velocity = Vector3(getElementVelocity(vehicle)).length * 180
	if not getVehicleEngineState(vehicle) then return 0 end

	local rpm
	if isVehicleOnGround(vehicle) then
		local gear = getVehicleCurrentGear(vehicle)
		if gear > 0 then
			rpm = math.floor((velocity / gear) * 150 + 0.5)
		else
			rpm = math.floor(velocity * 220 + 0.5)
		end
	else
		rpm = (tracked[vehicle] and tracked[vehicle].rpm or 2000) - 150
	end

	if rpm < 650 then
		return math.random(650, 750)
	elseif rpm >= 8000 then
		return 8000
	end
	return rpm
end

function getVehicleRPM(vehicle)
	if tracked[vehicle] and tracked[vehicle].rpm then
		return tracked[vehicle].rpm
	end
	return getGTARPM(vehicle)
end

function getVehicleGear(vehicle)
	if tracked[vehicle] and tracked[vehicle].gear then
		return tracked[vehicle].gear
	end
	return getVehicleCurrentGear(vehicle)
end

function toggleEngines(bool)
	ALS_ENABLED = bool and true or false
	if not ALS_ENABLED then
		for vehicle in pairs(tracked) do
			streamOutVehicle(vehicle)
		end
	else
		for _, v in ipairs(getElementsByType("vehicle", root, true)) do
			streamInVehicle(v)
		end
	end
end

addEvent("onClientRefreshEngineSounds", true)
addEventHandler("onClientRefreshEngineSounds", root, function()
	for vehicle in pairs(tracked) do
		streamOutVehicle(vehicle)
	end
	for _, v in ipairs(getElementsByType("vehicle", root, true)) do
		streamInVehicle(v)
	end
end)

addEventHandler("onClientElementStreamIn", root, function()
	if getElementType(source) == "vehicle" then
		streamInVehicle(source)
	end
end)

addEventHandler("onClientElementStreamOut", root, function()
	if tracked[source] then
		streamOutVehicle(source)
	end
end)

addEventHandler("onClientVehicleEnter", root, function(_, seat)
	if seat == 0 then
		setTimer(streamInVehicle, 200, 1, source)
	end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	for _, v in ipairs(getElementsByType("vehicle", root, true)) do
		streamInVehicle(v)
	end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	for vehicle in pairs(tracked) do
		streamOutVehicle(vehicle)
	end
end)
