--[[ crp_chat ↔ crp_perf (soft-fail) ]]
CrpChatPerf = CrpChatPerf or {}

function CrpChatPerf.shouldRun(name, everyN)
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
