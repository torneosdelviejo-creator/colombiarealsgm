--[[ Validación de eventos, rate-limit y carga por bloques. ]]

addEvent("vehmods:req", true)
addEvent("vehmods:done", true)

local players = {}
local BATCH_SIZE = 4
local BATCH_MS = 400
local BATCH_WAIT = 8000
local REQ_GAP = 120
local BURST_MAX = 14
local BURST_WIN = 2000

local function now()
	return getTickCount()
end

local function state(player)
	local s = players[player]
	if not s then
		s = {
			lastReq = 0,
			burst = {},
			queue = nil,
			pending = {},
		}
		players[player] = s
	end
	return s
end

local function burstOk(s)
	local t = now()
	local fresh = {}
	for i = 1, #s.burst do
		if t - s.burst[i] < BURST_WIN then
			fresh[#fresh + 1] = s.burst[i]
		end
	end
	s.burst = fresh
	if #s.burst >= BURST_MAX then
		return false
	end
	s.burst[#s.burst + 1] = t
	return true
end

local function fileBytes(resName, rel)
	local path = ":" .. resName .. "/" .. rel
	local fh = fileOpen(path, true)
	if not fh then
		return 0
	end
	local size = fileGetSize(fh) or 0
	fileClose(fh)
	return size
end

local function refreshSizes()
	for i = 1, #VehMods.list do
		local e = VehMods.list[i]
		local res = getResourceFromName(e.res)
		if res and getResourceState(res) == "running" then
			e.bytes = fileBytes(e.res, e.txd) + fileBytes(e.res, e.dff)
		else
			e.bytes = 0
		end
	end
end

local function packSizes()
	local out = {}
	for i = 1, #VehMods.list do
		local e = VehMods.list[i]
		out[e.key] = e.bytes
	end
	return out
end

local function sendSizes(player)
	triggerClientEvent(player, "vehmods:sizes", resourceRoot, packSizes())
end

local function stopQueue(player)
	local s = players[player]
	if not s then
		return
	end
	if isTimer(s.qTimer) then
		killTimer(s.qTimer)
	end
	s.qTimer = nil
	s.queue = nil
end

local function dispatch(player, action, entry)
	local pack = getResourceFromName(entry.res)
	if not pack or getResourceState(pack) ~= "running" then
		triggerClientEvent(player, "vehmods:ui", resourceRoot, "fail", entry.key, "El resource " .. tostring(entry.res) .. " no está iniciado. Sube vehmods_pack.lua y reinicia ese pack.")
		return false
	end
	local root = getResourceRootElement(pack)
	if action == "on" then
		triggerClientEvent(player, "vehmods:ui", resourceRoot, "loading", entry.key)
		triggerClientEvent(player, "vehmods:packLoad", root, entry.model)
	else
		triggerClientEvent(player, "vehmods:ui", resourceRoot, "off", entry.key)
		triggerClientEvent(player, "vehmods:packUnload", root, entry.model)
	end
	return true
end

local function queueNext(player)
	local s = players[player]
	if not s or not s.queue then
		return
	end
	if not isElement(player) then
		stopQueue(player)
		return
	end
	if s.queue.waiting > 0 and (now() - s.queue.last) < BATCH_WAIT then
		return
	end
	local sent = 0
	s.queue.waiting = 0
	while sent < BATCH_SIZE and s.queue.i <= #s.queue.keys do
		local key = s.queue.keys[s.queue.i]
		s.queue.i = s.queue.i + 1
		local entry = VehMods.get(key)
		if entry and dispatch(player, "on", entry) then
			sent = sent + 1
			s.queue.waiting = s.queue.waiting + 1
		end
	end
	s.queue.last = now()
	local total = #s.queue.keys
	if (sent == 0 and s.queue.i > total) or (s.queue.i > total and s.queue.waiting == 0) then
		stopQueue(player)
		triggerClientEvent(player, "vehmods:ui", resourceRoot, "batch", false, total, total)
		return
	end
	triggerClientEvent(player, "vehmods:ui", resourceRoot, "batch", true, math.max(0, s.queue.i - 1), total)
end

local function startQueue(player, keys)
	if type(keys) ~= "table" or #keys == 0 then
		return
	end
	local s = state(player)
	stopQueue(player)
	local clean = {}
	local seen = {}
	for i = 1, math.min(#keys, #VehMods.list + 8) do
		local key = keys[i]
		if type(key) == "string" and VehMods.get(key) and not seen[key] then
			seen[key] = true
			clean[#clean + 1] = key
		end
	end
	if #clean == 0 then
		return
	end
	s.queue = { keys = clean, i = 1, waiting = 0, last = 0 }
	triggerClientEvent(player, "vehmods:ui", resourceRoot, "batch", true, 0, #clean)
	queueNext(player)
	s.qTimer = setTimer(function()
		if not isElement(player) then
			return
		end
		queueNext(player)
	end, BATCH_MS, 0)
end

local function startAll(player)
	local keys = {}
	for i = 1, #VehMods.list do
		keys[i] = VehMods.list[i].key
	end
	startQueue(player, keys)
end

addEventHandler("vehmods:req", root, function(action, key)
	if not client or client ~= source then
		return
	end
	if getElementType(client) ~= "player" then
		return
	end
	if type(action) ~= "string" then
		return
	end

	local s = state(client)
	local t = now()
	-- Cola completa y desactivar no se bloquean: el burst tragaba "all" y el restore.
	if action ~= "off" and action ~= "all" and action ~= "restore" then
		if t - s.lastReq < REQ_GAP then
			return
		end
		if not burstOk(s) then
			return
		end
		s.lastReq = t
	end

	if action == "all" then
		startAll(client)
		return
	end
	if action == "restore" then
		startQueue(client, key)
		return
	end
	if action ~= "on" and action ~= "off" then
		return
	end
	if type(key) ~= "string" or #key > 64 or not VehMods.get(key) then
		return
	end
	dispatch(client, action, VehMods.get(key))
end)

addEventHandler("vehmods:done", root, function(resName, model, on, ok)
	if not client or client ~= source then
		return
	end
	model = tonumber(model)
	if type(resName) ~= "string" or not model then
		return
	end
	local key = resName .. ":" .. tostring(model)
	if not VehMods.get(key) then
		return
	end
	-- Solo se usa para avanzar la cola; no otorga dinero ni spawns.
	local s = players[client]
	if s and s.queue and (on or ok == false) then
		s.queue.waiting = math.max(0, (s.queue.waiting or 1) - 1)
		s.queue.last = now()
		triggerClientEvent(client, "vehmods:ui", resourceRoot, "batch", true, math.max(0, s.queue.i - 1), #s.queue.keys)
		if s.queue.waiting <= 0 then
			queueNext(client)
		end
	end
end)

addEventHandler("onPlayerJoin", root, function()
	setTimer(function(p)
		if isElement(p) then
			sendSizes(p)
		end
	end, 1500, 1, source)
end)

addEventHandler("onPlayerQuit", root, function()
	stopQueue(source)
	players[source] = nil
end)

addEventHandler("onResourceStart", resourceRoot, function()
	setTimer(refreshSizes, 800, 1)
	setTimer(function()
		refreshSizes()
		for _, p in ipairs(getElementsByType("player")) do
			sendSizes(p)
		end
	end, 2500, 1)
end)

addEventHandler("onResourceStart", root, function(res)
	if res ~= resource and VehMods.byRes[getResourceName(res)] then
		setTimer(function()
			refreshSizes()
			for _, p in ipairs(getElementsByType("player")) do
				sendSizes(p)
			end
		end, 400, 1)
	end
end)
