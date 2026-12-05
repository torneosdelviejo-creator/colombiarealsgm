--[[
	F9 — Rankings (millonarios / organizaciones).
	Validación: solo jugador válido + anti-spam de peticiones.
]]

local REQUEST_COOLDOWN_MS = 750
local lastRequest = {}

local function allowRequest(player)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	local now = getTickCount()
	local last = lastRequest[player]
	if last and now - last < REQUEST_COOLDOWN_MS then
		return false
	end
	lastRequest[player] = now
	return true
end

addEventHandler("onPlayerQuit", root, function()
	lastRequest[source] = nil
end)

local function getTopMillonarios()
	return exports.sql:query_assoc("SELECT charactername, banco FROM characters ORDER BY banco DESC LIMIT 25")
end

addEvent("requestRankingMillonarios", true)
addEventHandler("requestRankingMillonarios", resourceRoot, function()
	local player = client
	if not allowRequest(player) then
		return
	end
	local ranking = getTopMillonarios() or {}
	triggerClientEvent(player, "f9t:rankingPersonas", resourceRoot, ranking)
end)

local function getTopOrganizaciones()
	local res = getResourceFromName("crp_rendimiento")
	if not res or getResourceState(res) ~= "running" then
		outputDebugString("[f9t] crp_rendimiento no está corriendo (ranking de conquistas)", 2)
		return {}
	end
	local ok, ranking = pcall(function()
		return exports.crp_rendimiento:getFactionsConquestRanking()
	end)
	return (ok and type(ranking) == "table") and ranking or {}
end

addEvent("requestRankingOrganizaciones", true)
addEventHandler("requestRankingOrganizaciones", resourceRoot, function()
	local player = client
	if not allowRequest(player) then
		return
	end
	local ranking = getTopOrganizaciones() or {}
	triggerClientEvent(player, "f9t:rankingOrg", resourceRoot, ranking)
end)
