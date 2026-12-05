--[[
  Bridge cliente crp_misc ↔ crp_perf (soft-fail si crp_perf no corre).
  Cargar primero en meta.xml.
]]
CrpMiscPerf = CrpMiscPerf or {}

function CrpMiscPerf.shouldRun(name, everyN)
	local res = getResourceFromName("crp_perf")
	if res and getResourceState(res) == "running" then
		local ok, result = pcall(function()
			return exports.crp_perf:shouldRun(name, everyN)
		end)
		if ok then
			return result and true or false
		end
	end
	return true
end

function CrpMiscPerf.near(x, y, z, maxDist)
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
