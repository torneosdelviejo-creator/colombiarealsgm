--[[ Halloween Temporada 1 — progreso, skins y recolecta. ]]

local SAVE = "halloween.xml"
local data = {}

local function cidOf(player)
	if not isElement(player) or not exports.players or not exports.players.getCharacterID then
		return nil
	end
	return tonumber(exports.players:getCharacterID(player))
end

local function logged(player)
	return exports.players and exports.players.isLoggedIn and exports.players:isLoggedIn(player)
end

local function row(cid)
	cid = tonumber(cid)
	if not cid then
		return nil
	end
	if not data[cid] then
		data[cid] = { n = 0, seen = false, col = {}, skin = 0 }
	end
	return data[cid]
end

local function loadSave()
	data = {}
	local xml = xmlLoadFile(SAVE)
	if not xml then
		return
	end
	local kids = xmlNodeGetChildren(xml) or {}
	for i = 1, #kids do
		if xmlNodeGetName(kids[i]) == "p" then
			local cid = tonumber(xmlNodeGetAttribute(kids[i], "cid"))
			if cid then
				local col = {}
				local raw = xmlNodeGetAttribute(kids[i], "col") or ""
				for id in string.gmatch(raw, "%d+") do
					col[tonumber(id)] = true
				end
				data[cid] = {
					n = tonumber(xmlNodeGetAttribute(kids[i], "n")) or 0,
					seen = xmlNodeGetAttribute(kids[i], "seen") == "1",
					col = col,
					skin = tonumber(xmlNodeGetAttribute(kids[i], "skin")) or 0,
				}
			end
		end
	end
	xmlUnloadFile(xml)
end

local function writeSave()
	if fileExists(SAVE) then
		fileDelete(SAVE)
	end
	local xml = xmlCreateFile(SAVE, "hw")
	if not xml then
		return
	end
	for cid, r in pairs(data) do
		local node = xmlCreateChild(xml, "p")
		xmlNodeSetAttribute(node, "cid", tostring(cid))
		xmlNodeSetAttribute(node, "n", tostring(r.n or 0))
		xmlNodeSetAttribute(node, "seen", r.seen and "1" or "0")
		xmlNodeSetAttribute(node, "skin", tostring(r.skin or 0))
		local ids = {}
		for id in pairs(r.col or {}) do
			ids[#ids + 1] = tostring(id)
		end
		table.sort(ids, function(a, b)
			return tonumber(a) < tonumber(b)
		end)
		xmlNodeSetAttribute(node, "col", table.concat(ids, ","))
	end
	xmlSaveFile(xml)
	xmlUnloadFile(xml)
end

local function payload(player)
	local cid = cidOf(player)
	local r = cid and row(cid) or { n = 0, seen = false, col = {}, skin = 0 }
	local collected = {}
	for id in pairs(r.col or {}) do
		collected[#collected + 1] = id
	end
	return {
		n = r.n or 0,
		seen = r.seen and true or false,
		skin = r.skin or 0,
		collected = collected,
		total = #HalloweenHW.POS,
		left = HalloweenHW.secondsLeft(),
	}
end

local function send(player, openPanel)
	if not isElement(player) then
		return
	end
	triggerClientEvent(player, "hw:sync", player, payload(player), openPanel and true or false)
end

local function notify(player, tipo, titulo, mensaje)
	local res = getResourceFromName("crp_notify")
	if res and getResourceState(res) == "running" then
		if tipo == "success" then
			exports["crp_notify"]:AddSuccess(player, titulo, mensaje)
		else
			exports["crp_notify"]:AddInfo(player, titulo, mensaje)
		end
		return
	end
	outputChatBox("#FF7A22[Halloween] #FFFFFF" .. tostring(mensaje), player, 255, 255, 255, true)
end

local function setCharSkin(player, skin)
	if not isElement(player) then
		return false
	end
	skin = tonumber(skin)
	if not skin then
		return false
	end
	setElementModel(player, skin)
	local cid = cidOf(player)
	if cid and exports.sql and exports.sql.query_free then
		exports.sql:query_free("UPDATE characters SET skin = " .. skin .. " WHERE characterID = " .. cid)
	end
	local r = row(cid)
	if r then
		r.skin = skin
		writeSave()
	end
	return true
end

addEvent("hw:pedir", true)
addEventHandler("hw:pedir", root, function()
	if client ~= source or not logged(client) then
		return
	end
	send(client, true)
end)

addEvent("hw:visto", true)
addEventHandler("hw:visto", root, function()
	if client ~= source or not logged(client) then
		return
	end
	local r = row(cidOf(client))
	if r and not r.seen then
		r.seen = true
		writeSave()
	end
end)

addEvent("hw:equipar", true)
addEventHandler("hw:equipar", root, function(kind)
	if client ~= source or not logged(client) then
		return
	end
	local r = row(cidOf(client))
	if not r then
		return
	end
	if kind == "pico" then
		if (r.n or 0) < HalloweenHW.NEED_PICO then
			notify(client, "info", "Halloween", "Te faltan calabazas para el pico.")
			return
		end
		if PicoGrant then
			PicoGrant(client, true)
		end
		notify(client, "success", "Halloween", "Equipaste el pico ceremonial.")
		send(client, false)
		return
	end
	local skin = tonumber(kind)
	if skin == HalloweenHW.SKIN_CIVIL then
		setCharSkin(client, HalloweenHW.SKIN_CIVIL)
		notify(client, "info", "Halloween", "Volviste a la skin 7.")
		send(client, false)
		return
	end
	if skin == HalloweenHW.SKIN_FANTASMA then
		if (r.n or 0) < HalloweenHW.NEED_FANTASMA then
			notify(client, "info", "Halloween", "Te faltan calabazas para el Fantasma.")
			return
		end
		setCharSkin(client, HalloweenHW.SKIN_FANTASMA)
		notify(client, "success", "Halloween", "Te pusiste la skin Fantasma.")
		send(client, false)
		return
	end
	if skin == HalloweenHW.SKIN_GHOSTFACE then
		if (r.n or 0) < HalloweenHW.NEED_GHOSTFACE then
			notify(client, "info", "Halloween", "Te faltan calabazas para Ghostface.")
			return
		end
		setCharSkin(client, HalloweenHW.SKIN_GHOSTFACE)
		notify(client, "success", "Halloween", "Te pusiste la skin Ghostface.")
		send(client, false)
		return
	end
end)

local lastCollect = {}

addEvent("hw:recoger", true)
addEventHandler("hw:recoger", root, function(index)
	if client ~= source or not logged(client) then
		return
	end
	if not HalloweenHW.eventActive() then
		notify(client, "info", "Halloween", "El evento ya terminó.")
		return
	end
	index = tonumber(index)
	local pos = index and HalloweenHW.POS[index]
	if not pos then
		return
	end
	local now = getTickCount()
	if lastCollect[client] and now - lastCollect[client] < 700 then
		return
	end
	lastCollect[client] = now
	local x, y, z = getElementPosition(client)
	local dx, dy, dz = x - pos.x, y - pos.y, z - pos.z
	if (dx * dx + dy * dy + dz * dz) > (3.6 * 3.6) then
		return
	end
	if getElementDimension(client) ~= 0 or getElementInterior(client) ~= 0 then
		return
	end
	local r = row(cidOf(client))
	if not r then
		return
	end
	if r.col[index] then
		return
	end
	r.col[index] = true
	r.n = (r.n or 0) + 1
	writeSave()
	local n = r.n
	notify(client, "success", "Halloween", "Calabaza " .. n .. "/" .. HalloweenHW.NEED_PICO .. ".")
	if n == HalloweenHW.NEED_FANTASMA then
		notify(client, "success", "Halloween", "Desbloqueaste la skin Fantasma.")
	end
	if n == HalloweenHW.NEED_GHOSTFACE then
		notify(client, "success", "Halloween", "Desbloqueaste la skin Ghostface.")
	end
	if n == HalloweenHW.NEED_PICO then
		if PicoGrant then
			PicoGrant(client, true)
		end
		notify(client, "success", "Halloween", "Desbloqueaste el pico ceremonial.")
	end
	send(client, false)
	triggerClientEvent(client, "hw:ocultar", client, index)
end)

addCommandHandler("halloween", function(player)
	if not logged(player) then
		return
	end
	send(player, true)
end, false, false)

addCommandHandler("vertodascalabazas", function(player)
	if not isElement(player) then
		return
	end
	if not (hasObjectPermissionTo(player, "command.modchat", false) or hasObjectPermissionTo(player, "command.kick", false)) then
		return
	end
	triggerClientEvent(player, "hw:verTodas", player)
end, false, false)

addEventHandler("onCharacterLogin", root, function()
	local player = source
	setTimer(function()
		if not isElement(player) or not logged(player) then
			return
		end
		local r = row(cidOf(player))
		send(player, r and not r.seen)
	end, 2800, 1)
end)

addEventHandler("onPlayerQuit", root, function()
	lastCollect[source] = nil
end)

addEventHandler("onResourceStart", resourceRoot, function()
	loadSave()
	for _, p in ipairs(getElementsByType("player")) do
		if logged(p) then
			send(p, false)
		end
	end
end)
