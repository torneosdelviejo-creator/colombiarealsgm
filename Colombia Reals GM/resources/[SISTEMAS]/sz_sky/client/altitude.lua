--[[
	Niebla / far clip / luna segun altura.
	Evita la franja negra: fog debe acercarse al farClip en cumbres.
]]

SzSkyAltitude = {}

function SzSkyAltitude.playerZ()
	if not localPlayer or not isElement(localPlayer) then
		return 0
	end
	local _, _, z = getElementPosition(localPlayer)
	return z or 0
end

function SzSkyAltitude.farClipFor(base)
	base = base or 1200
	local z = SzSkyAltitude.playerZ()
	if z <= 40 then
		return base
	end
	local extra = math.min(450, (z - 40) * 1.8)
	return math.min(base + extra, 1850)
end

--- Niebla acoplada al far clip (sin banda negra entre niebla y cielo).
function SzSkyAltitude.fogFor(base, farClip)
	base = base or 700
	local fc = farClip or SzSkyAltitude.farClipFor(base + 200)
	local z = SzSkyAltitude.playerZ()

	if z <= 25 then
		return math.min(math.max(base, fc * 0.86), fc * 0.92)
	end

	local ratio = 0.86 + math.min(0.1, (z - 25) * 0.00022)
	if z > 120 then
		ratio = 0.93 + math.min(0.045, (z - 120) * 0.00008)
	end

	local fog = fc * ratio
	return math.max(base, math.min(fog, fc * 0.978))
end

function SzSkyAltitude.moonDist(base)
	base = base or 520
	local _, _, cz = getCameraMatrix()
	local z = cz or SzSkyAltitude.playerZ()
	local fc = getFarClipDistance() or SzSkyAltitude.farClipFor(1200)
	local dist = base + math.max(0, z - 15) * 3.2
	return math.min(dist, fc * 0.68)
end

local lastZ = -999
local lastSync = 0

function SzSkyAltitude.syncAtmosphere(isNightish, baseFog, baseFar)
	if not isNightish then
		return
	end
	local z = SzSkyAltitude.playerZ()
	local now = getTickCount()
	if math.abs(z - lastZ) < 10 and now - lastSync < 1500 then
		return
	end
	lastZ = z
	lastSync = now
	local fc = SzSkyAltitude.farClipFor(baseFar or 1200)
	setFarClipDistance(fc)
	setFogDistance(SzSkyAltitude.fogFor(baseFog or 700, fc))
end

--- Posicion Z del skydome (cieloreal): no centrar en cam_z alto.
function SzSkyAltitude.domeZ(camZ)
	local c = (CONFIG and CONFIG.hd) or {}
	local base = c.domeBaseZ or 80
	local threshold = c.domeAltThreshold or 200
	camZ = camZ or SzSkyAltitude.playerZ()
	if camZ <= threshold then
		return base
	end
	return base + camZ - threshold
end

function SzSkyAltitude.domeSkyVis(night)
	local c = (CONFIG and CONFIG.hd) or {}
	local vis = night and (c.nightSkyVis or 0.36) or (c.skyVis or 0.34)
	local z = SzSkyAltitude.playerZ()
	if z > 150 then
		vis = vis + math.min(0.14, (z - 150) * 0.00035)
	end
	return vis
end
