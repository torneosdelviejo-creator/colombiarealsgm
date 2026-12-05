local CFG = ParkourConfig
local TABLE = "crp_parkour_times"
local runs = {}
local ignoreUntilLeave = {}
local cols = {}

local function logged(player)
	return isElement(player) and exports.players and exports.players:isLoggedIn(player)
end

local function charId(player)
	if not logged(player) then
		return nil
	end
	return tonumber(exports.players:getCharacterID(player))
end

local function charName(player)
	local n = getPlayerName(player) or "Jugador"
	return n:gsub("_", " "):gsub("'", "")
end

local function notify(player, kind, msg)
	local res = getResourceFromName("crp_notify")
	if res and getResourceState(res) == "running" and exports.crp_notify and exports.crp_notify.AddDefault then
		exports.crp_notify:AddDefault(player, kind or "info", "Parkour", msg)
		return
	end
	outputChatBox("[Parkour] " .. tostring(msg), player, 255, 90, 150)
end

local function setupSql()
	local res = getResourceFromName("sql")
	if not res or getResourceState(res) ~= "running" or not exports.sql then
		return false
	end
	return exports.sql:query_free([[
		CREATE TABLE IF NOT EXISTS ]] .. TABLE .. [[ (
			character_id INT NOT NULL PRIMARY KEY,
			name VARCHAR(64) NOT NULL,
			time_ms INT NOT NULL,
			updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
		)
	]])
end

local function topTimes(limit)
	limit = tonumber(limit) or 10
	local res = getResourceFromName("sql")
	if not res or getResourceState(res) ~= "running" then
		return {}
	end
	return exports.sql:query_assoc(
		"SELECT name, time_ms FROM " .. TABLE .. " ORDER BY time_ms ASC LIMIT " .. limit
	) or {}
end

local function saveTime(player, timeMs)
	timeMs = math.floor(tonumber(timeMs) or 0)
	local cid = charId(player)
	if not cid or timeMs <= 0 then
		return false, nil
	end
	local name = charName(player)
	local row = exports.sql:query_assoc_single(
		"SELECT time_ms FROM " .. TABLE .. " WHERE character_id = " .. cid
	)
	if row and tonumber(row.time_ms) and tonumber(row.time_ms) <= timeMs then
		return true, tonumber(row.time_ms)
	end
	if row then
		exports.sql:query_free(
			"UPDATE " .. TABLE .. " SET name = '" .. name .. "', time_ms = " .. timeMs .. " WHERE character_id = " .. cid
		)
	else
		exports.sql:query_free(
			"INSERT INTO " .. TABLE .. " (character_id, name, time_ms) VALUES (" .. cid .. ", '" .. name .. "', " .. timeMs .. ")"
		)
	end
	return true, timeMs
end

local function formatMs(ms)
	ms = math.max(0, math.floor(tonumber(ms) or 0))
	local m = math.floor(ms / 60000)
	local s = math.floor((ms % 60000) / 1000)
	local c = math.floor((ms % 1000) / 10)
	return string.format("%02d:%02d.%02d", m, s, c)
end

local function worldDim()
	return tonumber(CFG.worldDim) or 81
end

local function lobbyDim()
	return tonumber(CFG.lobbyDim) or 0
end

local function teleport(player, x, y, z, dim, int)
	if isPedInVehicle(player) then
		removePedFromVehicle(player)
	end
	setElementInterior(player, tonumber(int) or 0)
	setElementDimension(player, tonumber(dim) or lobbyDim())
	setElementPosition(player, x, y, z)
	setElementRotation(player, 0, 0, 180)
end

local function clearRun(player)
	runs[player] = nil
	if isElement(player) then
		removeElementData(player, "parkour:run")
		triggerClientEvent(player, "parkour:stopRun", player)
	end
end

local function setIgnore(player, kind)
	ignoreUntilLeave[player] = ignoreUntilLeave[player] or {}
	ignoreUntilLeave[player][kind] = true
end

local function isIgnored(player, kind)
	return ignoreUntilLeave[player] and ignoreUntilLeave[player][kind] == true
end

local function makePoint(kind, x, y, z, r, g, b, dim)
	dim = tonumber(dim) or 0
	local marker = createMarker(x, y, z - 1.0, "cylinder", CFG.markerRadius, r, g, b, 70)
	local col = createColSphere(x, y, z + 0.4, CFG.markerRadius + 0.35)
	setElementDimension(marker, dim)
	setElementDimension(col, dim)
	setElementInterior(marker, 0)
	setElementInterior(col, 0)
	setElementData(col, "parkour:kind", kind)
	setElementData(marker, "parkour:kind", kind)
	setElementParent(marker, col)
	cols[col] = kind
	return col, marker
end

local function hayCheckpoints()
	local list = {}
	for _, obj in ipairs(getElementsByType("object", resourceRoot)) do
		if getElementModel(obj) == CFG.hayModel then
			local x, y, z = getElementPosition(obj)
			list[#list + 1] = { x = x, y = y, z = z, obj = obj }
		end
	end
	if #list == 0 then
		list = {
			{ x = 3426.6001, y = -716.70001, z = 92.7 },
			{ x = 3360.0, y = -813.0, z = 112.9 },
			{ x = 3456.8999, y = -773.0, z = 140.60001 },
		}
	end
	local sx, sy, sz = CFG.spawn.x, CFG.spawn.y, CFG.spawn.z
	table.sort(list, function(a, b)
		return getDistanceBetweenPoints3D(sx, sy, sz, a.x, a.y, a.z)
			< getDistanceBetweenPoints3D(sx, sy, sz, b.x, b.y, b.z)
	end)
	return list
end

addEventHandler("onResourceStart", resourceRoot, function()
	setupSql()
	makePoint("start", CFG.lobby.x, CFG.lobby.y, CFG.lobby.z, 239, 28, 49, lobbyDim())
	makePoint("finish", CFG.finish.x, CFG.finish.y, CFG.finish.z, 34, 219, 119, worldDim())

	setTimer(function()
		for _, obj in ipairs(getElementsByType("object", resourceRoot)) do
			setElementDimension(obj, worldDim())
			setElementInterior(obj, 0)
		end
		for i, hay in ipairs(hayCheckpoints()) do
			local col = createColSphere(hay.x, hay.y, hay.z + 1.0, CFG.hayRadius)
			setElementDimension(col, worldDim())
			setElementInterior(col, 0)
			setElementData(col, "parkour:kind", "hay")
			setElementData(col, "parkour:cp", i)
			setElementData(col, "parkour:x", hay.x)
			setElementData(col, "parkour:y", hay.y)
			setElementData(col, "parkour:z", hay.z)
			if isElement(hay.obj) then
				setElementParent(col, hay.obj)
			end
			cols[col] = "hay"
		end
	end, 400, 1)
end)

addEventHandler("onColShapeHit", resourceRoot, function(hit, matching)
	if not matching or not isElement(hit) or getElementType(hit) ~= "player" then
		return
	end
	local kind = getElementData(source, "parkour:kind")
	if not kind then
		return
	end
	if isIgnored(hit, kind) then
		return
	end
	if kind == "hay" then
		local run = runs[hit]
		if not run then
			return
		end
		run.cp = {
			x = tonumber(getElementData(source, "parkour:x")),
			y = tonumber(getElementData(source, "parkour:y")),
			z = tonumber(getElementData(source, "parkour:z")),
			n = tonumber(getElementData(source, "parkour:cp")) or 0,
		}
		run.grace = getTickCount() + CFG.respawnGraceMs
		notify(hit, "success", "Checkpoint " .. tostring(run.cp.n) .. " guardado.")
		triggerClientEvent(hit, "parkour:checkpoint", hit, run.cp)
		return
	end
	if not logged(hit) then
		return
	end
	if kind == "start" then
		triggerClientEvent(hit, "parkour:panel", hit, "hub", {
			running = runs[hit] ~= nil,
			top = topTimes(10),
		})
	elseif kind == "finish" then
		if not runs[hit] then
			return
		end
		triggerClientEvent(hit, "parkour:panel", hit, "finish", {
			timeMs = getTickCount() - runs[hit].started,
		})
	end
end)

addEventHandler("onColShapeLeave", resourceRoot, function(hit, matching)
	if getElementType(hit) ~= "player" then
		return
	end
	local kind = getElementData(source, "parkour:kind")
	if kind and ignoreUntilLeave[hit] then
		ignoreUntilLeave[hit][kind] = nil
	end
end)

addEvent("parkour:close", true)
addEventHandler("parkour:close", root, function(kind)
	if client ~= source then
		return
	end
	setIgnore(client, kind)
end)

addEvent("parkour:start", true)
addEventHandler("parkour:start", root, function()
	if client ~= source or not logged(client) then
		return
	end
	setIgnore(client, "start")
	local now = getTickCount()
	runs[client] = {
		started = now,
		homeDim = getElementDimension(client),
		homeInt = getElementInterior(client),
		cp = { x = CFG.spawn.x, y = CFG.spawn.y, z = CFG.spawn.z, n = 0 },
		grace = now + CFG.respawnGraceMs,
	}
	setElementData(client, "parkour:run", true)
	teleport(client, CFG.spawn.x, CFG.spawn.y, CFG.spawn.z, worldDim())
	triggerClientEvent(client, "parkour:begin", client, CFG.spawn)
	notify(client, "info", "Parkour iniciado. F10 para salir. Si caes, vuelves al último checkpoint.")
end)

addEvent("parkour:respawn", true)
addEventHandler("parkour:respawn", root, function()
	if client ~= source then
		return
	end
	local run = runs[client]
	if not run or not run.cp then
		return
	end
	local now = getTickCount()
	if run.grace and now < run.grace then
		return
	end
	run.grace = now + CFG.respawnGraceMs
	local z = (run.cp.z or CFG.spawn.z) + (run.cp.n == 0 and 0 or 1.15)
	teleport(client, run.cp.x, run.cp.y, z, worldDim())
end)

addEvent("parkour:finish", true)
addEventHandler("parkour:finish", root, function()
	if client ~= source then
		return
	end
	local run = runs[client]
	if not run then
		return
	end
	setIgnore(client, "finish")
	setIgnore(client, "start")
	local timeMs = math.max(1, getTickCount() - run.started)
	local ok, best = saveTime(client, timeMs)
	local dim = run.homeDim or lobbyDim()
	local int = run.homeInt or 0
	clearRun(client)
	teleport(client, CFG.lobby.x, CFG.lobby.y, CFG.lobby.z, dim, int)
	local msg = "Tiempo: " .. formatMs(timeMs)
	if ok and best and best == timeMs then
		msg = msg .. "  ·  ¡Nuevo récord personal!"
	elseif best then
		msg = msg .. "  ·  Mejor: " .. formatMs(best)
	end
	notify(client, "success", msg)
end)

addEvent("parkour:abandon", true)
addEventHandler("parkour:abandon", root, function()
	if client ~= source then
		return
	end
	if not runs[client] then
		return
	end
	local dim = runs[client].homeDim or lobbyDim()
	local int = runs[client].homeInt or 0
	setIgnore(client, "start")
	clearRun(client)
	teleport(client, CFG.lobby.x, CFG.lobby.y, CFG.lobby.z, dim, int)
	notify(client, "info", "Has abandonado el parkour.")
end)

addCommandHandler("salirparkour", function(player)
	if not runs[player] then
		return
	end
	local dim = runs[player].homeDim or lobbyDim()
	local int = runs[player].homeInt or 0
	setIgnore(player, "start")
	clearRun(player)
	teleport(player, CFG.lobby.x, CFG.lobby.y, CFG.lobby.z, dim, int)
	notify(player, "info", "Has abandonado el parkour.")
end)

addEventHandler("onPlayerQuit", root, function()
	runs[source] = nil
	ignoreUntilLeave[source] = nil
end)

addEventHandler("onPlayerWasted", root, function()
	local run = runs[source]
	if not run then
		return
	end
	local player = source
	setTimer(function()
		if isElement(player) and runs[player] and not isPedDead(player) then
			local cp = runs[player].cp
			local z = (cp.z or CFG.spawn.z) + (cp.n == 0 and 0 or 1.15)
			teleport(player, cp.x, cp.y, z, worldDim())
			runs[player].grace = getTickCount() + CFG.respawnGraceMs
		end
	end, 3000, 1)
end)
