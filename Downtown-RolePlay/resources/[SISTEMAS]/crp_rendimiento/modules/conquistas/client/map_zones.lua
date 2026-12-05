local function pushZonesToMaximap(zones)
	local res = getResourceFromName("maximap")
	if not res or getResourceState(res) ~= "running" then
		return false
	end
	local ok, err = pcall(function()
		exports.maximap:setCustomMapZones(zones or {})
	end)
	if not ok then
		outputDebugString("[crp_conquistas] maximap:setCustomMapZones fallo: " .. tostring(err), 2)
		return false
	end
	return true
end

addEvent("crp_conquistas:syncMapZones", true)
addEventHandler("crp_conquistas:syncMapZones", resourceRoot, function(zones)
	if not pushZonesToMaximap(zones) then
		setTimer(function()
			pushZonesToMaximap(zones)
		end, 1000, 1)
	end
end)

local function requestMapZones()
	triggerServerEvent("crp_conquistas:requestMapZones", resourceRoot)
end

addEventHandler("onClientResourceStart", resourceRoot, function()
	setTimer(requestMapZones, 500, 1)
end)

addEventHandler("onClientResourceStart", root, function(startedResource)
	if startedResource == getResourceFromName("maximap") then
		setTimer(requestMapZones, 500, 1)
	end
end)
