--[[ Pico/bastón de evento. /pico id lo deja permanente en el personaje. ]]

local SAVE = "pico.xml"
local owners = {}
local off = {
	bone = "spine",
	x = 0.180,
	y = -0.140,
	z = 0.050,
	rx = 50,
	ry = 90,
	rz = 0,
}

local function isStaff(player)
	if not isElement(player) then
		return false
	end
	return hasObjectPermissionTo(player, "command.modchat", false)
		or hasObjectPermissionTo(player, "command.kick", false)
end

local function loadSave()
	owners = {}
	local xml = xmlLoadFile(SAVE)
	if not xml then
		return
	end
	local node = xmlFindChild(xml, "off", 0)
	if node then
		off.bone = xmlNodeGetAttribute(node, "bone") or off.bone
		off.x = tonumber(xmlNodeGetAttribute(node, "x")) or off.x
		off.y = tonumber(xmlNodeGetAttribute(node, "y")) or off.y
		off.z = tonumber(xmlNodeGetAttribute(node, "z")) or off.z
		off.rx = tonumber(xmlNodeGetAttribute(node, "rx")) or off.rx
		off.ry = tonumber(xmlNodeGetAttribute(node, "ry")) or off.ry
		off.rz = tonumber(xmlNodeGetAttribute(node, "rz")) or off.rz
	end
	local kids = xmlNodeGetChildren(xml) or {}
	for i = 1, #kids do
		if xmlNodeGetName(kids[i]) == "owner" then
			local cid = tonumber(xmlNodeGetAttribute(kids[i], "cid"))
			if cid then
				owners[cid] = true
			end
		end
	end
	xmlUnloadFile(xml)
end

local function writeSave()
	if fileExists(SAVE) then
		fileDelete(SAVE)
	end
	local xml = xmlCreateFile(SAVE, "pico")
	if not xml then
		return
	end
	local node = xmlCreateChild(xml, "off")
	xmlNodeSetAttribute(node, "bone", tostring(off.bone))
	xmlNodeSetAttribute(node, "x", string.format("%.4f", off.x))
	xmlNodeSetAttribute(node, "y", string.format("%.4f", off.y))
	xmlNodeSetAttribute(node, "z", string.format("%.4f", off.z))
	xmlNodeSetAttribute(node, "rx", string.format("%.2f", off.rx))
	xmlNodeSetAttribute(node, "ry", string.format("%.2f", off.ry))
	xmlNodeSetAttribute(node, "rz", string.format("%.2f", off.rz))
	for cid in pairs(owners) do
		local o = xmlCreateChild(xml, "owner")
		xmlNodeSetAttribute(o, "cid", tostring(cid))
	end
	xmlSaveFile(xml)
	xmlUnloadFile(xml)
end

local function findPlayer(admin, raw)
	if not exports.players or not exports.players.getFromName then
		return nil
	end
	local other = exports.players:getFromName(admin, raw)
	if other and isElement(other) then
		return other
	end
	return nil
end

local function applyTo(player, on)
	if not isElement(player) then
		return
	end
	if on then
		setElementData(player, "picoEvent", true)
	else
		removeElementData(player, "picoEvent")
	end
	triggerClientEvent(root, "pico:syncOff", resourceRoot, off)
	triggerClientEvent(root, "pico:state", resourceRoot, on == true, off)
end

function PicoGrant(player, on)
	if not isElement(player) then
		return false
	end
	local cid = tonumber(exports.players and exports.players.getCharacterID and exports.players:getCharacterID(player))
	if not cid then
		return false
	end
	if on then
		owners[cid] = true
	else
		owners[cid] = nil
	end
	writeSave()
	applyTo(player, on and true or false)
	return true
end

local function refreshOnline()
	for _, p in ipairs(getElementsByType("player")) do
		local cid = exports.players and exports.players:getCharacterID(p)
		cid = tonumber(cid)
		if cid and owners[cid] then
			applyTo(p, true)
		end
	end
	triggerClientEvent(root, "pico:syncOff", resourceRoot, off)
end

addEvent("pico:saveOff", true)
addEventHandler("pico:saveOff", root, function(bone, x, y, z, rx, ry, rz)
	if client ~= source or not isStaff(client) then
		return
	end
	off.bone = tostring(bone or "spine")
	off.x = tonumber(x) or off.x
	off.y = tonumber(y) or off.y
	off.z = tonumber(z) or off.z
	off.rx = tonumber(rx) or off.rx
	off.ry = tonumber(ry) or off.ry
	off.rz = tonumber(rz) or off.rz
	writeSave()
	triggerClientEvent(root, "pico:syncOff", resourceRoot, off)
	outputChatBox("#4EA6FF[Pico] #FFFFFFPosición guardada para todos.", client, 255, 255, 255, true)
end)

addCommandHandler("pico", function(player, _, a, b)
	if not isStaff(player) then
		outputChatBox("#FF5050[Pico] #FFFFFFNo tienes permiso.", player, 255, 255, 255, true)
		return
	end
	a = tostring(a or ""):lower()
	if a == "" or a == "help" then
		outputChatBox("#4EA6FF[Pico] #FFFFFF/pico [id]  — se lo deja para siempre", player, 255, 255, 255, true)
		outputChatBox("#4EA6FF[Pico] #FFFFFF/pico quitar [id]  — se lo quita", player, 255, 255, 255, true)
		outputChatBox("#4EA6FF[Pico] #FFFFFF/picoeditar  — cuadrar posición/rotación", player, 255, 255, 255, true)
		return
	end
	local remove = false
	local who = a
	if a == "quitar" or a == "off" or a == "sacar" then
		remove = true
		who = b
	end
	local target = findPlayer(player, who)
	if not target then
		outputChatBox("#FF5050[Pico] #FFFFFFJugador no encontrado.", player, 255, 255, 255, true)
		return
	end
	if not exports.players:isLoggedIn(target) then
		outputChatBox("#FF5050[Pico] #FFFFFFEse jugador no ha iniciado personaje.", player, 255, 255, 255, true)
		return
	end
	local cid = tonumber(exports.players:getCharacterID(target))
	if not cid then
		outputChatBox("#FF5050[Pico] #FFFFFFSin characterID.", player, 255, 255, 255, true)
		return
	end
	local name = getPlayerName(target):gsub("_", " ")
	if remove then
		owners[cid] = nil
		writeSave()
		applyTo(target, false)
		outputChatBox("#4EA6FF[Pico] #FFFFFFQuitado a " .. name .. ".", player, 255, 255, 255, true)
		outputChatBox("#4EA6FF[Pico] #FFFFFFTe quitaron el pico del evento.", target, 255, 255, 255, true)
		return
	end
	owners[cid] = true
	writeSave()
	applyTo(target, true)
	outputChatBox("#4EA6FF[Pico] #FFFFFF" .. name .. " queda con el pico para siempre.", player, 255, 255, 255, true)
	outputChatBox("#4EA6FF[Pico] #FFFFFFTienes el pico del evento.", target, 255, 255, 255, true)
end)

addEventHandler("onCharacterLogin", root, function()
	local cid = tonumber(exports.players:getCharacterID(source))
	if cid and owners[cid] then
		setTimer(function(p)
			if isElement(p) then
				applyTo(p, true)
			end
		end, 800, 1, source)
	end
end)

addEventHandler("onPlayerQuit", root, function()
	removeElementData(source, "picoEvent")
end)

addEventHandler("onResourceStart", resourceRoot, function()
	loadSave()
	off.bone = "spine"
	off.x, off.y, off.z = 0.180, -0.140, 0.050
	off.rx, off.ry, off.rz = 50, 90, 0
	writeSave()
	setTimer(refreshOnline, 1200, 1)
end)
