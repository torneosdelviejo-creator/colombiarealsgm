--[[
	Atmosfera / vision: niebla realista, cielo nocturno con profundidad, montana mas clara.
]]

SzSkyVision = {}

local function cfg()
	return (CONFIG and CONFIG.vision) or {}
end

--- Cielo nocturno: azul profundo (no negro plano). Mas luz en cumbres.
function SzSkyVision.applySky(state, isNightish)
	if not isNightish or not state then
		return
	end
	local top, bot = state.skyTop, state.skyBottom
	if not top or not bot then
		return
	end

	local z = (SzSkyAltitude and SzSkyAltitude.playerZ()) or 0
	local v = cfg()
	local boost = 0
	local botBoost = 0
	if z > 80 then
		boost = math.min(v.maxSkyBoost or 24, (z - 80) * (v.skyBoostPerMeter or 0.038))
	end
	if z > 120 then
		botBoost = math.min(28, (z - 120) * 0.055)
	end

	setSkyGradient(
		math.min(255, top[1] + boost * 0.7),
		math.min(255, top[2] + boost * 0.85),
		math.min(255, top[3] + boost * 1.1),
		math.min(255, bot[1] + boost + botBoost),
		math.min(255, bot[2] + boost * 1.05 + botBoost * 1.1),
		math.min(255, bot[3] + boost * 1.25 + botBoost * 1.35)
	)
end

function SzSkyVision.applyEffects(isNightish)
	local v = cfg()
	setHeatHaze(isNightish and 0 or (v.heatHaze or 0))
	setRainLevel(0)
	if v.birdsOff ~= false then
		setBirdsEnabled(false)
	end
end
