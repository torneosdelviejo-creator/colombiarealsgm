addEventHandler("onClientPlayerWasted", getRootElement(),
function(attacker, weapon, bodypart)
	if getElementModel(source) == 279 and weapon == 53 then return end
	if (not attacker or getElementType(attacker) ~= "player" or not weapon) then return end
	if (getElementData(attacker, "tazerOn") and weapon == 24) or (getElementData(attacker, "gomaOn") and weapon == 25) then
		triggerServerEvent("onPlayerTazed", source, attacker, weapon, bodypart, 0)
	end
end)

local DURACION = 30000
local taserPairs = {}
local taserRenderOn = false
local localTazeStart, localTazeMs = 0, 0
local sw, sh = guiGetScreenSize()

local function taserRenderNeeded()
	for vic in pairs(taserPairs) do
		if isElement(vic) then
			return true
		end
		taserPairs[vic] = nil
	end
	return localTazeMs > 0
end

local function drawCable(x1, y1, z1, x2, y2, z2, phase)
	local mx = (x1 + x2) * 0.5
	local my = (y1 + y2) * 0.5
	local mz = (z1 + z2) * 0.5 - 0.18 + math.sin(phase) * 0.04
	local col = tocolor(210, 200, 170, 210)
	dxDrawLine3D(x1, y1, z1, mx, my, mz, col, 1.15, false)
	dxDrawLine3D(mx, my, mz, x2, y2, z2, col, 1.15, false)
end

local function drawTaserFx()
	local now = getTickCount()
	local px, py, pz = getElementPosition(localPlayer)
	local any = false
	local phase = now * 0.012

	for vic, att in pairs(taserPairs) do
		if not isElement(vic) or not getElementData(vic, "tazed") then
			taserPairs[vic] = nil
		elseif not isElement(att) then
			taserPairs[vic] = nil
		else
			local vx, vy, vz = getElementPosition(vic)
			if getDistanceBetweenPoints3D(px, py, pz, vx, vy, vz) < 72 then
				any = true
				local ax, ay, az = getPedWeaponMuzzlePosition(att)
				if not ax then
					ax, ay, az = getElementPosition(att)
					az = az + 0.45
				end
				local c1x, c1y, c1z = getPedBonePosition(vic, 3)
				local c2x, c2y, c2z = getPedBonePosition(vic, 22)
				if not c1x then
					c1x, c1y, c1z = vx, vy, vz + 0.55
				end
				if not c2x then
					c2x, c2y, c2z = vx + 0.08, vy, vz + 0.42
				end
				drawCable(ax, ay, az, c1x, c1y, c1z, phase)
				drawCable(ax, ay, az, c2x, c2y, c2z, phase + 1.7)
			end
		end
	end

	if localTazeMs > 0 and getElementData(localPlayer, "tazed") then
		any = true
		local elapsed = now - localTazeStart
		local left = 1 - (elapsed / localTazeMs)
		if left < 0 then left = 0 end
		local bw, bh = 168, 7
		local bx = (sw - bw) * 0.5
		local by = sh * 0.78
		dxDrawRectangle(bx - 1, by - 1, bw + 2, bh + 2, tocolor(0, 0, 0, 160), false)
		dxDrawRectangle(bx, by, bw, bh, tocolor(18, 22, 28, 200), false)
		dxDrawRectangle(bx, by, bw * left, bh, tocolor(70, 210, 255, 220), false)
	else
		localTazeMs = 0
	end

	if not any then
		removeEventHandler("onClientPreRender", root, drawTaserFx)
		taserRenderOn = false
	end
end

local function ensureTaserRender()
	if taserRenderOn then
		return
	end
	if not taserRenderNeeded() then
		return
	end
	addEventHandler("onClientPreRender", root, drawTaserFx, false, "low-5")
	taserRenderOn = true
end

addEventHandler("onClientElementDataChange", root, function(dataName)
	if dataName ~= "tazed" then
		return
	end
	if getElementType(source) ~= "player" then
		return
	end

	local on = getElementData(source, "tazed")
	if on then
		taserPairs[source] = getElementData(source, "tazedBy")
		if source == localPlayer then
			localTazeStart = getTickCount()
			localTazeMs = tonumber(getElementData(localPlayer, "tazedMs")) or DURACION
			toggleControl("jump", false)
			toggleControl("fire", false)
			toggleControl("sprint", false)
			toggleControl("aim_weapon", false)
			toggleControl("crouch", false)
			toggleControl("next_weapon", false)
			toggleControl("previous_weapon", false)
			setPedWeaponSlot(localPlayer, 0)
			setPedAnimation(localPlayer, "crack", "crckidle1", localTazeMs, true, true, false)
		end
		ensureTaserRender()
		return
	end

	taserPairs[source] = nil
	if source == localPlayer then
		localTazeMs = 0
		local cuffed = getElementData(localPlayer, "esposado") or getElementData(localPlayer, "player.Cuffed")
		if not cuffed then
			toggleControl("jump", true)
			toggleControl("fire", true)
			toggleControl("sprint", true)
			toggleControl("aim_weapon", true)
			toggleControl("next_weapon", true)
			toggleControl("previous_weapon", true)
		else
			toggleControl("jump", false)
			toggleControl("fire", false)
			toggleControl("sprint", false)
			toggleControl("aim_weapon", false)
			toggleControl("next_weapon", false)
			toggleControl("previous_weapon", false)
			setPedWeaponSlot(localPlayer, 0)
		end
		toggleControl("crouch", true)
		setPedAnimation(localPlayer, false)
	end
end)

addEventHandler("onClientKey", root, function(key, state)
	if key == "space" and state and getElementData(localPlayer, "tazed") then
		cancelEvent()
		setPedAnimation(localPlayer, "crack", "crckidle1", localTazeMs > 0 and localTazeMs or DURACION, true, true, false)
	end
end)

addEventHandler("onClientPlayerQuit", root, function()
	taserPairs[source] = nil
end)
