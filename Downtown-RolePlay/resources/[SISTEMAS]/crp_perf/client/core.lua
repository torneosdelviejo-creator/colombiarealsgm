--[[
  crp_perf — scheduler cliente compartido (SISTEMAS / GM)

  Evita que todos los systems hagan trabajo pesado en el mismo frame.
  Ver README.md.
]]

local PHASES = 6
local frameIndex = 0

local stats = {
	checks = 0,
	allowed = 0,
	denied = 0,
}

local function resolveSlot(nameOrSlot)
	if type(nameOrSlot) == "number" then
		return math.floor(nameOrSlot) % PHASES
	end
	local s = tostring(nameOrSlot or "anon")
	local h = 0
	for i = 1, #s do
		h = (h * 31 + s:byte(i)) % 2147483647
	end
	return h % PHASES
end

addEventHandler("onClientPreRender", root, function()
	frameIndex = frameIndex + 1
end, false, "high+1000")

function getPhase()
	return frameIndex % PHASES
end

function getPhaseCount()
	return PHASES
end

function getFrameIndex()
	return frameIndex
end

--[[
  shouldRun(nameOrSlot, everyN)

  everyN <= 1 → siempre true (UI crítica / cada frame).
  everyN >= 2 → solo 1 de cada N frames, desfasado por slot para no
                coincidir con otros systems (stagger).

  Ejemplos:
    shouldRun("hud", 1)        -- cada frame
    shouldRun("graffiti", 2)   -- ~30 FPS efectivo, fase distinta a markers
    shouldRun("markers", 2)    -- ~30 FPS, otra fase
]]
function shouldRun(nameOrSlot, everyN)
	everyN = tonumber(everyN) or 1
	if everyN < 1 then
		everyN = 1
	end

	stats.checks = stats.checks + 1

	if everyN <= 1 then
		stats.allowed = stats.allowed + 1
		return true
	end

	local slot = resolveSlot(nameOrSlot)
	local ok = ((frameIndex + slot) % everyN) == 0
	if ok then
		stats.allowed = stats.allowed + 1
	else
		stats.denied = stats.denied + 1
	end
	return ok
end

--- Solo throttle global (sin slot). Útil para un único handler.
function shouldRunThrottle(everyN)
	everyN = tonumber(everyN) or 1
	if everyN <= 1 then
		return true
	end
	return (frameIndex % everyN) == 0
end

function dist2ToLocal(x, y, z)
	local px, py, pz = getElementPosition(localPlayer)
	local dx, dy, dz = px - x, py - y, pz - z
	return dx * dx + dy * dy + dz * dz
end

function isNearLocal(x, y, z, maxDist)
	maxDist = tonumber(maxDist) or 50
	return dist2ToLocal(x, y, z) <= (maxDist * maxDist)
end

function getStats()
	return {
		frame = frameIndex,
		phase = frameIndex % PHASES,
		phases = PHASES,
		checks = stats.checks,
		allowed = stats.allowed,
		denied = stats.denied,
	}
end

_G.CrpPerf = {
	shouldRun = shouldRun,
	shouldRunThrottle = shouldRunThrottle,
	getPhase = getPhase,
	isNearLocal = isNearLocal,
	dist2ToLocal = dist2ToLocal,
	getStats = getStats,
}
