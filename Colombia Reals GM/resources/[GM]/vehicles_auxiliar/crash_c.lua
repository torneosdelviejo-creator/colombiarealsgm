local c_root = getRootElement()
local c_player = localPlayer
local c_lastspeed = 0
local c_speed = 0
local isplayernotjumpaway = true
local srvRoot = getRootElement()
local c_veh = nil
local crashTimer = nil
local CRASH_INTERVAL_MS = 50

-----------------------------
function getActualVelocity(element, x, y, z)
	return (x ^ 2 + y ^ 2 + z ^ 2) ^ 0.5
end

local function triggerCrashThrow(vehicle, ex, ey, ez, impactSpeedKmh)
	if not isElement(vehicle) then
		return
	end
	triggerServerEvent("crashThrowPlayerFromVehicle", srvRoot, ex, ey, ez, vehicle, impactSpeedKmh)
end

local function getCrashProbeTarget(vehicle, px, py, pz)
	local vx, vy = getElementVelocity(vehicle)
	local vh = math.sqrt(vx * vx + vy * vy)
	local dist = 3
	if vh > 0.02 then
		local fx, fy = vx / vh, vy / vh
		return px + fx * dist, py + fy * dist, pz
	end
	local rz = getPedRotation(c_player)
	return px + math.sin(math.rad(rz)) * 2, py + math.cos(math.rad(rz)) * 2, pz
end

-----------------------------
function updateDamage()
	if not isElement(c_veh) then
		return
	end
	c_speed = getActualVelocity(c_veh, getElementVelocity(c_veh))

	local lim1, lim2, lim3
	local isBike = getVehicleType(c_veh) == "Bike" or getVehicleType(c_veh) == "BMX" or getVehicleType(c_veh) == "Quad"
	if isBike then
		lim1 = 0.07
		lim2 = 0.18
		lim3 = 240
	else
		lim1 = 0.18
		lim2 = 0.28
		lim3 = 160
	end

	local vehicle = getPedOccupiedVehicle(c_player)
	if not vehicle then
		return
	end
	c_veh = vehicle

	local x, y, z = getElementPosition(c_player)
	local nx, ny, nz = getCrashProbeTarget(vehicle, x, y, z)
	nz = getGroundPosition(nx, ny, z)

	if c_lastspeed - c_speed < lim1 or isElementFrozen(c_veh) then
		c_lastspeed = c_speed
		return
	end

	local speedApprox = math.floor(c_lastspeed * lim3)
	local hardHit = (c_lastspeed - c_speed >= lim2) and speedApprox >= 38

	if hardHit then
		if getVehicleType(vehicle) == "Boat" then
			c_lastspeed = c_speed
			return
		end
		local bcollision, ex, ey, ez = processLineOfSight(x, y, z + 1, nx, ny, nz + 1, true, true, true, true, true, false, false, false, vehicle)
		if bcollision then
			ez = getGroundPosition(ex, ey, ez)
			triggerCrashThrow(vehicle, ex, ey, ez + 1, speedApprox)
		else
			triggerCrashThrow(vehicle, nx, ny, nz + 1, speedApprox)
		end
		c_lastspeed = c_speed
		return
	end

	local cascoPuesto = getElementData(c_player, "player.casco") == true or getElementData(c_player, "Cascos") == true
	local cinturonPuesto = getElementData(c_player, "player.cinturon") == true

	local dmgBike, dmgCar
	if isBike then
		local sp = math.floor(c_lastspeed * lim3)
		local pct
		if sp >= 180 then
			pct = 0.50
		elseif sp >= 160 then
			pct = 0.40
		elseif sp >= 140 then
			pct = 0.30
		elseif sp >= 120 then
			pct = 0.20
		elseif sp >= 100 then
			pct = 0.10
		elseif sp >= 40 then
			pct = 0.04
		else
			pct = nil
		end
		if pct and cascoPuesto then
			pct = math.max(0.02, pct - 0.02)
		end
		local hp = getElementHealth(c_player)
		dmgBike = (pct and hp > 0) and math.max(1, math.floor(hp * pct)) or 0
	else
		if cinturonPuesto then
			dmgCar = math.min(25, 5 + math.floor(35 * c_lastspeed))
		else
			dmgCar = math.min(75, 15 + math.floor(95 * c_lastspeed))
		end
	end

	if isBike then
		local speedApproxSoft = math.floor(c_lastspeed * lim3)
		if dmgBike > 0 and speedApproxSoft >= 40 and 18 * c_lastspeed > 7 then
			if getElementData(c_player, "antiSPAMCaida") == true then
				c_lastspeed = c_speed
				return
			end
			outputChatBox(cascoPuesto and "Has sufrido daños por la colisión (casco puesto mitiga un poco)." or "¡Choque fuerte sin casco! Te haces mucho daño.", 255, 0, 0)
			setElementData(c_player, "antiSPAMCaida", true)
			setTimer(setElementData, 1100, 1, c_player, "antiSPAMCaida", false)
			local hp = getElementHealth(c_player)
			local newHp = hp - dmgBike
			if newHp > 15 then
				setElementHealth(c_player, newHp)
			else
				local sp = math.floor(c_lastspeed * lim3)
				local bcollision, ex, ey, ez = processLineOfSight(x, y, z + 1, nx, ny, nz + 1, true, true, true, true, true, false, false, false, vehicle)
				if bcollision then
					ez = getGroundPosition(ex, ey, ez)
					triggerCrashThrow(vehicle, ex, ey, ez + 1, sp)
				else
					triggerCrashThrow(vehicle, nx, ny, nz + 1, sp)
				end
			end
		end
	else
		if 8 * c_lastspeed > 4 and not cinturonPuesto then
			outputChatBox("Has sufrido daños por la colisión. ¡Abróchate el cinturón!", 255, 0, 0)
			local hp = getElementHealth(c_player)
			local newHp = hp - dmgCar
			if newHp > 15 then
				setElementHealth(c_player, newHp)
			else
				local sp = math.floor(c_lastspeed * lim3)
				local bcollision, ex, ey, ez = processLineOfSight(x, y, z + 1, nx, ny, nz + 1, true, true, true, true, true, false, false, false, vehicle)
				if bcollision then
					ez = getGroundPosition(ex, ey, ez)
					triggerCrashThrow(vehicle, ex, ey, ez + 1, sp)
				else
					triggerCrashThrow(vehicle, nx, ny, nz + 1, sp)
				end
			end
		end
	end

	c_lastspeed = c_speed
end

local function crashTick()
	if isplayernotjumpaway and isPedInVehicle(c_player) then
		c_veh = getPedOccupiedVehicle(c_player)
		if c_veh then
			updateDamage()
		end
	else
		c_speed = 0
		c_lastspeed = 0
		c_veh = nil
	end
end

local function setCrashMonitoring(active)
	if active then
		if not crashTimer then
			c_speed = 0
			c_lastspeed = 0
			crashTimer = setTimer(crashTick, CRASH_INTERVAL_MS, 0)
		end
	elseif crashTimer then
		if isTimer(crashTimer) then
			killTimer(crashTimer)
		end
		crashTimer = nil
		c_speed = 0
		c_lastspeed = 0
		c_veh = nil
	end
end

function onJumpOut()
	isplayernotjumpaway = false
end

function onJumpFinished()
	isplayernotjumpaway = true
end

-----------------------------
addEventHandler("onClientVehicleStartExit", c_root, onJumpOut)
addEventHandler("onClientVehicleExit", c_root, onJumpFinished)

addEventHandler("onClientPlayerVehicleEnter", c_player, function()
	setCrashMonitoring(true)
end)

addEventHandler("onClientPlayerVehicleExit", c_player, function()
	setCrashMonitoring(false)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	if isPedInVehicle(c_player) then
		setCrashMonitoring(true)
	end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	setCrashMonitoring(false)
end)
