-- Soft bridge: usa crp_perf si corre; si no, no bloquea el resource.
local function crpPerfShouldRun(name, everyN)
	local res = getResourceFromName("crp_perf")
	if res and getResourceState(res) == "running" then
		local ok, result = pcall(function()
			return exports.crp_perf:shouldRun(name, everyN)
		end)
		if ok then
			return result and true or false
		end
	end
	if CrpPerf and CrpPerf.shouldRun then
		return CrpPerf.shouldRun(name, everyN)
	end
	return true
end

local function crpPerfNear(x, y, z, maxDist)
	local res = getResourceFromName("crp_perf")
	if res and getResourceState(res) == "running" then
		local ok, result = pcall(function()
			return exports.crp_perf:isNearLocal(x, y, z, maxDist)
		end)
		if ok then
			return result and true or false
		end
	end
	local px, py, pz = getElementPosition(localPlayer)
	local dx, dy, dz = px - x, py - y, pz - z
	maxDist = tonumber(maxDist) or 50
	return (dx * dx + dy * dy + dz * dz) <= (maxDist * maxDist)
end
