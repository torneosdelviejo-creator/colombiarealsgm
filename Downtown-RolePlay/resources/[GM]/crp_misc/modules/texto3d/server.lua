--[[
Copyright (c) 2010 MTA: Paradise
Copyright (c) 2020 DownTown RolePlay
Copyright (c) 2016 DownTown County Roleplay
]]

local elements = {}
local textsByRealm = {}
local playerNearbySent = {}
local clientReady = {}
local SYNC_RADIUS = 15
local SYNC_RADIUS_SQ = SYNC_RADIUS * SYNC_RADIUS
local SYNC_INTERVAL_MS = 4000

local function realmKey(interior, dimension)
	return interior .. ":" .. dimension
end

local function rebuildRealmIndex()
	textsByRealm = {}
	for _, element in pairs(elements) do
		if isElement(element) then
			local interior = getElementInterior(element)
			local dimension = getElementDimension(element)
			local key = realmKey(interior, dimension)
			if not textsByRealm[key] then
				textsByRealm[key] = {}
			end
			local x, y, z = getElementPosition(element)
			textsByRealm[key][#textsByRealm[key] + 1] = {
				element = element,
				x = x,
				y = y,
				z = z,
			}
		end
	end
end

local function listsEqual(a, b)
	if not a or not b or #a ~= #b then
		return false
	end
	for i = 1, #a do
		if a[i] ~= b[i] then
			return false
		end
	end
	return true
end

local function getNearbyElementsForPlayer(player)
	local px, py, pz = getElementPosition(player)
	local interior = getElementInterior(player)
	local dimension = getElementDimension(player)
	local pool = textsByRealm[realmKey(interior, dimension)]
	if not pool then
		return {}
	end

	local nearby = {}
	for i = 1, #pool do
		local entry = pool[i]
		if isElement(entry.element) then
			local dx = entry.x - px
			local dy = entry.y - py
			local dz = entry.z - pz
			if dx * dx + dy * dy + dz * dz <= SYNC_RADIUS_SQ then
				nearby[#nearby + 1] = entry.element
			end
		end
	end
	return nearby
end

local function syncPlayer3DTexts(player)
	if not isElement(player) then
		return
	end
	-- Esperar a que el cliente registre onSendTablePickup3DText (crp_misc tarda en descargar).
	if not clientReady[player] then
		return
	end

	local nearby = getNearbyElementsForPlayer(player)
	local last = playerNearbySent[player]

	if listsEqual(nearby, last) then
		return
	end

	playerNearbySent[player] = nearby
	triggerClientEvent(player, "onSendTablePickup3DText", player, nearby)
end

function createTableAndSend3DText()
	for _, player in ipairs(getElementsByType("player")) do
		syncPlayer3DTexts(player)
	end
end

local function syncPlayersInRealm(interior, dimension)
	for _, player in ipairs(getElementsByType("player")) do
		if getElementInterior(player) == interior and getElementDimension(player) == dimension then
			playerNearbySent[player] = nil
			syncPlayer3DTexts(player)
		end
	end
end

local function loadText(id, text, x, y, z, interior, dimension, deferIndex)
	local element = createElement("3dtext")
	setElementPosition(element, x, y, z)
	setElementInterior(element, interior)
	setElementDimension(element, dimension)
	setElementData(element, "text", tostring(text))

	elements[id] = element
	if not deferIndex then
		rebuildRealmIndex()
		syncPlayersInRealm(interior, dimension)
	end
end

addEventHandler("onResourceStart", resourceRoot, function()
	local result = exports.sql:query_assoc("SELECT * FROM 3dtext ORDER BY textID ASC")
	if result then
		for _, data in ipairs(result) do
			loadText(data.textID, data.text, data.x, data.y, data.z, data.interior, data.dimension, true)
		end
	end
	rebuildRealmIndex()
	-- No forzar broadcast al arrancar: cada cliente pide sync al estar listo.
	setTimer(createTableAndSend3DText, SYNC_INTERVAL_MS, 0)
end)

addEvent("3dtext:requestSync", true)
addEventHandler("3dtext:requestSync", root, function()
	if client and isElement(client) then
		clientReady[client] = true
		playerNearbySent[client] = nil
		syncPlayer3DTexts(client)
	end
end)

addEventHandler("onPlayerJoin", root, function()
	playerNearbySent[source] = nil
	clientReady[source] = nil
end)

addEventHandler("onPlayerQuit", root, function()
	playerNearbySent[source] = nil
	clientReady[source] = nil
end)

addEventHandler("onElementInteriorChange", root, function()
	if getElementType(source) == "player" then
		playerNearbySent[source] = nil
		syncPlayer3DTexts(source)
	end
end)

addEventHandler("onElementDimensionChange", root, function()
	if getElementType(source) == "player" then
		playerNearbySent[source] = nil
		syncPlayer3DTexts(source)
	end
end)

addCommandHandler("createtext",
	function(player, commandName, ...)
		if (...) then
			local text = table.concat({ ... }, " ")
			local x, y, z = getElementPosition(player)
			local interior = getElementInterior(player)
			local dimension = getElementDimension(player)
			local insertid = exports.sql:query_insertid(
				"INSERT INTO 3dtext (`text`, x, y, z, interior, dimension) VALUES ("
					.. table.concat({ "'%s'", x, y, z, interior, dimension }, ", ")
					.. ")",
				text
			)
			if insertid then
				loadText(insertid, text, x, y, z, interior, dimension)
				outputChatBox("Texto creado. (ID " .. insertid .. ")", player, 0, 255, 0)
			else
				outputChatBox("MySQL-Query failed.", player, 255, 0, 0)
			end
		else
			outputChatBox("Sintaxis: /" .. commandName .. " [texto]", player, 255, 255, 255)
		end
	end,
	true
)

addCommandHandler("deletetext",
	function(player, commandName, textID)
		textID = tonumber(textID)
		if textID then
			local element = elements[textID]
			if element then
				local interior = getElementInterior(element)
				local dimension = getElementDimension(element)
				if exports.sql:query_free("DELETE FROM 3dtext WHERE textID = " .. textID) then
					outputChatBox("Has eliminado el texto con ID " .. textID .. ".", player, 0, 255, 153)
					destroyElement(element)
					elements[textID] = nil
					rebuildRealmIndex()
					syncPlayersInRealm(interior, dimension)
				else
					outputChatBox("MySQL-Query failed.", player, 255, 0, 0)
				end
			else
				outputChatBox("El texto no ha sido encontrado.", player, 255, 0, 0)
			end
		else
			outputChatBox("Syntax: /" .. commandName .. " [id]", player, 255, 255, 255)
		end
	end,
	true
)

addCommandHandler("nearbytexts",
	function(player, commandName)
		if hasObjectPermissionTo(player, "command.createtext", false) or hasObjectPermissionTo(player, "command.modchat", false) then
			local x, y, z = getElementPosition(player)
			local dimension = getElementDimension(player)
			local interior = getElementInterior(player)

			outputChatBox("Textos cercanos:", player, 255, 255, 0)
			for key, element in pairs(elements) do
				if isElement(element) and getElementDimension(element) == dimension and getElementInterior(element) == interior then
					local ex, ey, ez = getElementPosition(element)
					local distance = getDistanceBetweenPoints3D(x, y, z, ex, ey, ez)
					if distance < 20 then
						outputChatBox("  Texto " .. key .. ": " .. tostring(getElementData(element, "text")), player, 255, 255, 0)
					end
				end
			end
		end
	end
)
