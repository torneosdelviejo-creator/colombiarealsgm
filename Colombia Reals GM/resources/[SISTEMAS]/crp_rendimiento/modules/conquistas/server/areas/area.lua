--- @param drop boolean
--- @return boolean

local function getJugadoresFaccion(factionID)
	local p = { }
	for _, value in ipairs(getElementsByType("player")) do 
		if exports.factions:isPlayerInFaction(value, factionID) or getElementData(value, "enc" .. tostring(factionID)) then 
			table.insert(p, value)
		end 
	end 
	return p
end

function CreateAreasTable(drop)
	local connection = GetConnection()
	if not connection or not isElement(connection) then
		return false
	end
	if drop then
		dbExec(connection, [[DROP TABLE IF EXISTS `ConquestAreas`]])
	end
	dbExec(
		connection,
		[[CREATE TABLE IF NOT EXISTS `ConquestAreas` (
            `id` INTEGER PRIMARY KEY AUTOINCREMENT,
            `faction_id` INTEGER,
            `position` TEXT NOT NULL,
            `width` INTEGER NOT NULL,
            `depth` INTEGER NOT NULL,
            `height` INTEGER NOT NULL,
            `color` TEXT NOT NULL)
        ]]
	)
	return true
end

function ResetConquestOwnershipOnce(connection)
	connection = connection or (GetConnection and GetConnection())
	if not connection then
		return false
	end
	dbExec(connection, [[CREATE TABLE IF NOT EXISTS `ConquestMeta` (`k` TEXT PRIMARY KEY, `v` TEXT)]])
	local qh = dbQuery(connection, "SELECT `v` FROM `ConquestMeta` WHERE `k` = ? LIMIT 1", "wipe_owners_2026_10_05")
	local rows = qh and dbPoll(qh, -1)
	if rows and rows[1] then
		return false
	end
	local avail = (settings and settings.colors and settings.colors.default_available) or { 0, 255, 0 }
	local colorStr = toJSON(avail)
	if type(colorStr) == "string" then
		colorStr = colorStr:sub(2, -2)
	else
		colorStr = "[ 0, 255, 0 ]"
	end
	dbExec(connection, "UPDATE `ConquestAreas` SET `faction_id` = 0, `color` = ?", colorStr)
	local function sqliteTableExists(name)
		local qh2 = dbQuery(connection, "SELECT 1 FROM sqlite_master WHERE type='table' AND name=? LIMIT 1", name)
		local rows2 = qh2 and dbPoll(qh2, -1)
		return rows2 and rows2[1] ~= nil
	end
	if sqliteTableExists("ConquestGraffiti") then
		dbExec(connection, "DELETE FROM `ConquestGraffiti`")
	end
	if sqliteTableExists("ConquestRewards") then
		dbExec(connection, "DELETE FROM `ConquestRewards`")
	end
	dbExec(connection, "INSERT OR REPLACE INTO `ConquestMeta` (`k`, `v`) VALUES (?, ?)", "wipe_owners_2026_10_05", "1")
	outputDebugString("[conquistas] Zonas en radar, sin faccion dueña.", 3)
	return true
end

local WRAP_KEYS = {
	position = function(value)
		return toJSON(value):sub(2, -2)
	end,
	color = function(value)
		return toJSON(value):sub(2, -2)
	end,
}

local function parseStoredVec(value)
	if type(value) == "table" then
		if type(value[1]) == "number" then
			return value
		end
		if type(value[1]) == "table" then
			return value[1]
		end
	end
	if type(value) ~= "string" then
		return nil
	end
	local decoded = fromJSON(value)
	if type(decoded) ~= "table" then
		decoded = fromJSON("[" .. value .. "]")
	end
	if type(decoded) == "table" then
		if type(decoded[1]) == "table" then
			return decoded[1]
		end
		return decoded
	end
	local a, b, c = value:match("([-%d%.]+)%s*,%s*([-%d%.]+)%s*,%s*([-%d%.]+)")
	if a then
		return { tonumber(a), tonumber(b), tonumber(c) }
	end
	return nil
end

local PARSE_KEYS = {
	position = parseStoredVec,
	color = parseStoredVec,
}

--- @type table<Area, table>
AreasByElement = AreasByElement or {}

--- @type table<number, Area>
AreasById = AreasById or {}

local mapClientsReady = {}

addEventHandler("onPlayerQuit", root, function()
	mapClientsReady[source] = nil
end)

addEventHandler("onPlayerResourceStart", root, function(startedResource)
	if startedResource ~= resource then
		return
	end
	mapClientsReady[source] = true
	SyncConquestMapZones(source)
end)

function SyncConquestMapZones(targetPlayer)
	local zones = {}
	for id, data in pairs(AreasById) do
		local area = data.element
		if area and area.x then
			local flashing = false
			if isElement(area.area_radar) then
				flashing = isRadarAreaFlashing(area.area_radar)
			end
			zones[#zones + 1] = {
				id = id,
				x = area.x,
				y = area.y,
				w = area.width,
				d = area.depth,
				r = area.area_r,
				g = area.area_g,
				b = area.area_b,
				a = 100,
				flashing = flashing,
			}
		end
	end
	local function sendTo(player)
		if isElement(player) and getElementType(player) == "player" then
			triggerClientEvent(player, "crp_conquistas:syncMapZones", resourceRoot, zones)
		end
	end
	if targetPlayer and isElement(targetPlayer) then
		if mapClientsReady[targetPlayer] or targetPlayer == client then
			sendTo(targetPlayer)
		end
		return
	end
	for player in pairs(mapClientsReady) do
		sendTo(player)
	end
end

addEvent("crp_conquistas:requestMapZones", true)
addEventHandler("crp_conquistas:requestMapZones", resourceRoot, function()
	if client then
		mapClientsReady[client] = true
		SyncConquestMapZones(client)
	end
end)

--- @param area Area
--- @param key string | "id" | "faction_id" | "position" | "width" | "depth" | "height" | "color"
--- @return any
function GetAreaData(area, key)
	if not AreasByElement[area] then
		return false
	end
	return AreasByElement[area][key]
end

--- @param area Area
--- @param key string | "id" | "faction_id" | "position" | "width" | "depth" | "height" | "color"
--- @param value any
--- @return boolean
function SetAreaData(area, key, value)
	local connection = GetConnection()
	if not connection then
		outputDebugString("[crp_conquistas] SetAreaData: sin conexion DB", 1)
		return false
	end
	if not AreasByElement[area] then
		return false
	end
	local wrapped_value = value
	if WRAP_KEYS[key] then
		wrapped_value = WRAP_KEYS[key](value)
	end
	AreasByElement[area][key] = value
	local id = AreasByElement[area].id
	if AreasById[id] then
		AreasById[id][key] = value
	end
	-- Actualizar el objeto Area en memoria
	local areaObj = AreasByElement[area].element
	if areaObj then
		if key == "faction_id" and type(areaObj.set_faction_id) == "function" then
			areaObj.faction_id = tonumber(value) or 0
		elseif key == "color" and type(value) == "table" then
			areaObj.area_r = tonumber(value[1]) or 255
			areaObj.area_g = tonumber(value[2]) or 255
			areaObj.area_b = tonumber(value[3]) or 255
		end
	end
	dbExec(
		connection,
		"UPDATE `ConquestAreas` SET `" .. key .. "` = ? WHERE `id` = ?",
		wrapped_value,
		id
	)
	return true
end

function LoadAreas()
	local connection = GetConnection()
	if not connection or not isElement(connection) then
		outputDebugString("[conquistas] LoadAreas: sin conexion DB", 1)
		return false
	end
	CreateAreasTable()
	ResetConquestOwnershipOnce(connection)
	local current_tick = getTickCount()
	local qh = dbQuery(connection, "SELECT * FROM `ConquestAreas`")
	local result = qh and dbPoll(qh, -1)
	if not result or type(result) ~= "table" then
		outputDebugString("[conquistas] LoadAreas: sin filas", 2)
		return false
	end
	local loaded, skipped = 0, 0
	for i = 1, #result do
		local data = result[i]
		local pos = parseStoredVec(data.position) or data.position
		local col = parseStoredVec(data.color) or data.color
		local x, y, z = tonumber(pos and pos[1]), tonumber(pos and pos[2]), tonumber(pos and pos[3])
		local r, g, b = tonumber(col and col[1]), tonumber(col and col[2]), tonumber(col and col[3])
		local w = tonumber(data.width)
		local d = tonumber(data.depth)
		local h = tonumber(data.height)
		if not (x and y and z and w and d and h) then
			skipped = skipped + 1
		else
			if not r or not g or not b then
				r, g, b = 0, 255, 0
			end
			local area = Area.new(x, y, z, w, d, h)
			if area then
				area:create()
				local fid = tonumber(data.faction_id) or 0
				if fid ~= 0 then
					area:set_faction_id(fid)
				else
					area.faction_id = 0
				end
				area:set_color(r, g, b)
				local new_data = {
					id = data.id,
					faction_id = fid,
					position = { x, y, z },
					width = w,
					depth = d,
					height = h,
					element = area,
					color = { r, g, b },
				}
				AreasById[data.id] = new_data
				if isElement(area.area_collision) then
					AreasByElement[area.area_collision] = new_data
				end
				loaded = loaded + 1
			else
				skipped = skipped + 1
			end
		end
	end
	outputDebugString("[conquistas] radar zonas=" .. loaded .. " omitidas=" .. skipped .. " en " .. (getTickCount() - current_tick) .. " ms", 3)
	SyncConquestMapZones()
	return true
end
addEventHandler("onResourceStart", resourceRoot, LoadAreas)

function SaveAreas()
	local connection = GetConnection()
	if not connection or not isElement(connection) then
		return false
	end
	local current_tick = getTickCount()
	for area, data in pairs(AreasByElement) do
		local query = {}
		for key, value in pairs(data) do
			if key ~= "id" and key ~= "element" then
				local wrapped_value = value
				if WRAP_KEYS[key] then
					wrapped_value = WRAP_KEYS[key](value)
				end
				table.insert(query, dbPrepareString(connection, "`" .. key .. "` = ?", wrapped_value))
			end
		end
		dbExec(
			connection,
			dbPrepareString(
				connection,
				"UPDATE `ConquestAreas` SET " .. table.concat(query, ", ") .. " WHERE `id` = ?",
				data.id
			)
		)
	end
	outputDebugString(string.format("Areas saved in %d ms", getTickCount() - current_tick))
end
addEventHandler("onResourceStop", resourceRoot, SaveAreas)

--- @param position table: {number, number, number}
--- @param width number
--- @param depth number
--- @param height number
--- @param faction_id number | nil
--- @return boolean
function CreateArea(position, width, depth, height, faction_id, adminPlayer)
	local connection = GetConnection()
	if not connection or not isElement(connection) then
		return false
	end
	local x, y, z = unpack(position)
	local area = Area.new(x, y, z, width, depth, height)
	if not area then
		return false
	end
	area:create()
	if faction_id and faction_id ~= 0 then
		area:set_faction_id(faction_id)
	end
	return dbQuery(
		function(query)
			local result, _, area_id = dbPoll(query, 0)
			if not area_id then
				return false
			end
			local new_data = {
				id = area_id,
				faction_id = faction_id,
				position = position,
				width = width,
				depth = depth,
				height = height,
				element = area,
				color = { area.area_r, area.area_g, area.area_b },
			}
			AreasById[area_id] = new_data
			AreasByElement[area.area_collision] = new_data
			if isElement(adminPlayer) then
				outputChatBox("Area con ID " .. area_id .. " creada.", adminPlayer, 0, 255, 0)
			end
			SyncConquestMapZones()
		end,
		connection,
		dbPrepareString(
			connection,
			"INSERT INTO `ConquestAreas` (`faction_id`, `position`, `width`, `depth`, `height`, `color`) VALUES (?, ?, ?, ?, ?, ?)",
			faction_id,
			toJSON(position):sub(2, -2),
			width,
			depth,
			height,
			toJSON({ area.area_r, area.area_g, area.area_b }):sub(2, -2)
		)
	)
end

--- @param id number
--- @param adminPlayer player | nil
--- @return boolean
function DeleteArea(id, adminPlayer)
	local connection = GetConnection()
	if not connection or not isElement(connection) then
		return false
	end
	if not id or type(id) ~= "number" then
		return false
	end
	local area_data = AreasById[id]
	if not area_data then
		return false
	end
	local area = area_data.element
	if not area then
		return false
	end
	local col = area.area_collision
	dbExec(connection, dbPrepareString(connection, "DELETE FROM `ConquestAreas` WHERE `id` = ?", id))
	area:destroy()
	AreasById[id] = nil
	if col then
		AreasByElement[col] = nil
	end
	if isElement(adminPlayer) then
		outputChatBox("Area con ID " .. id .. " eliminada.", adminPlayer, 0, 255, 0)
	end
	SyncConquestMapZones()
	return true
end

local function unpackAreaPos(pos)
	if type(pos) ~= "table" then
		return nil
	end
	if type(pos[1]) == "table" then
		pos = pos[1]
	end
	local x, y, z = tonumber(pos[1]), tonumber(pos[2]), tonumber(pos[3])
	if not x or not y or not z then
		return nil
	end
	return x, y, z
end

function GetAreasEditorSnapshot()
	local list = {}
	for id, data in pairs(AreasById or {}) do
		local x, y, z = unpackAreaPos(data.position)
		if x then
			list[#list + 1] = {
				id = tonumber(id),
				x = x,
				y = y,
				z = z,
				width = tonumber(data.width) or 1,
				depth = tonumber(data.depth) or 1,
				height = tonumber(data.height) or 1,
				faction_id = tonumber(data.faction_id) or 0,
			}
		end
	end
	table.sort(list, function(a, b)
		return (a.id or 0) < (b.id or 0)
	end)
	return list
end

function UpdateAreaGeometry(id, position, width, depth, height, faction_id, adminPlayer)
	id = tonumber(id)
	width = tonumber(width)
	depth = tonumber(depth)
	height = tonumber(height)
	faction_id = tonumber(faction_id) or 0
	if not id or not width or not depth or not height or width < 1 or depth < 1 or height < 1 then
		return false
	end
	local x, y, z = unpack(position or {})
	x, y, z = tonumber(x), tonumber(y), tonumber(z)
	if not x or not y or not z then
		return false
	end
	local data = AreasById[id]
	if not data or not data.element then
		return false
	end
	local area = data.element
	local oldCol = area.area_collision
	area.x, area.y, area.z = x, y, z
	area.width, area.depth, area.height = width, depth, height
	area:create()
	if faction_id and faction_id ~= 0 then
		area:set_faction_id(faction_id)
	else
		area.faction_id = faction_id
	end
	local newCol = area.area_collision
	local pos = { x, y, z }
	data.position = pos
	data.width = width
	data.depth = depth
	data.height = height
	data.faction_id = faction_id
	data.element = area
	if oldCol and AreasByElement[oldCol] and oldCol ~= newCol then
		AreasByElement[oldCol] = nil
	end
	if newCol then
		AreasByElement[newCol] = data
	end
	AreasById[id] = data
	if newCol and SetAreaData then
		SetAreaData(newCol, "position", pos)
		SetAreaData(newCol, "width", width)
		SetAreaData(newCol, "depth", depth)
		SetAreaData(newCol, "height", height)
		SetAreaData(newCol, "faction_id", faction_id)
	end
	if isElement(adminPlayer) then
		outputChatBox("#00FF88[Areas] #FFFFFFArea #" .. tostring(id) .. " actualizada.", adminPlayer, 255, 255, 255, true)
	end
	SyncConquestMapZones()
	return true
end

local function isStaffOnDuty(player)
	if not isElement(player) then
		return false
	end
	if not exports["players"]:isLoggedIn(player) then
		return false
	end
	return getElementData(player, "account:gmduty") and true or false
end

addEvent("crp_conquistas->areaEditorConfirm", true)
addEventHandler("crp_conquistas->areaEditorConfirm", resourceRoot, function(payload)
	local player = client
	if not isStaffOnDuty(player) or type(payload) ~= "table" then
		return
	end
	local mode = tostring(payload.mode or "create")
	local width = math.max(1, math.min(500, tonumber(payload.width) or 0))
	local depth = math.max(1, math.min(500, tonumber(payload.depth) or 0))
	local height = math.max(1, math.min(200, tonumber(payload.height) or 0))
	local faction_id = tonumber(payload.faction_id) or 0
	local x = tonumber(payload.x)
	local y = tonumber(payload.y)
	local z = tonumber(payload.z)
	if width < 1 or depth < 1 or height < 1 or not x or not y or not z then
		outputChatBox("#FF6B6B[Areas] #FFFFFFDatos invalidos.", player, 255, 255, 255, true)
		return
	end
	local pos = { x, y, z }
	if mode == "edit" then
		local id = tonumber(payload.id)
		if not id or not AreasById[id] then
			outputChatBox("#FF6B6B[Areas] #FFFFFFArea no encontrada.", player, 255, 255, 255, true)
			return
		end
		UpdateAreaGeometry(id, pos, width, depth, height, faction_id, player)
	else
		CreateArea(pos, width, depth, height, faction_id, player)
	end
	triggerClientEvent(player, "crp_conquistas->areaEditorClose", resourceRoot)
end)

addEvent("crp_conquistas->areaEditorRequestRefresh", true)
addEventHandler("crp_conquistas->areaEditorRequestRefresh", resourceRoot, function()
	local player = client
	if not isStaffOnDuty(player) then
		return
	end
	triggerClientEvent(player, "crp_conquistas->areaEditorAreas", resourceRoot, GetAreasEditorSnapshot())
end)

--- @param player player
--- @return number | boolean
function get_player_faction(player)
	if not exports["players"]:isLoggedIn(player) then
		return false
	end
	local factions = exports["factions"]:getPlayerFactions(player)
	for _, faction in ipairs(factions) do
		for _, faction_data in ipairs(settings.factions) do
			if faction_data.faction_id == faction then
				return faction
			end
		end
	end
	return false
end

local function notifyFaction(factionID, message)
    if not factionID or factionID == 0 then return end

    for _, p in ipairs(getElementsByType("player")) do
        if exports.factions:isPlayerInFaction(p, factionID) then
            outputChatBox(message, p, 255, 80, 80)
        end
    end
end

PlayerConquesting = PlayerConquesting or {}
PendingWallConquest = PendingWallConquest or {} -- [player] = { col, wall, faction_id, color }
ActiveZoneWall = ActiveZoneWall or {} -- [col] = { wall, color, faction_id, name }
local ZONE_COOLDOWN = 40 * 60 * 1000 -- 40 minutos

function getFactionDisplayColor(factionID)
	factionID = tonumber(factionID)
	if not factionID then
		return { 255, 180, 40 }
	end
	for _, data in pairs(AreasById or {}) do
		if tonumber(data.faction_id) == factionID and type(data.color) == "table" then
			return {
				tonumber(data.color[1]) or 255,
				tonumber(data.color[2]) or 180,
				tonumber(data.color[3]) or 40,
			}
		end
	end
	return { 255, 180, 40 }
end

local function broadcastZoneUI(area_collision, status, factionName, color)
	if not isElement(area_collision) then
		return
	end
	for _, element in ipairs(getElementsWithinColShape(area_collision, "player") or {}) do
		if isElement(element) and getElementType(element) == "player" then
			triggerClientEvent(
				element,
				"crp_conquistas->showZoneUI",
				resourceRoot,
				status,
				factionName,
				color
			)
		end
	end
end

local function canStartConquest(player, area_collision)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	local area_data = AreasByElement[area_collision]
	if not area_data then
		outputChatBox("No se pudo encontrar el área.", player, 255, 0, 0)
		return false
	end
	local area = area_data.element
	if not area then
		return false
	end
	local faction_id = get_player_faction(player)
	if not faction_id then
		outputChatBox("No puedes capturar esta área.", player, 255, 0, 0)
		return false
	end
	if getElementData(player, "muerto") then
		outputChatBox("No puedes capturar áreas si estás muerto.", player, 255, 0, 0)
		return false
	end
	local playersAttacking = getJugadoresFaccion(faction_id)
	local minMembers = tonumber(settings.members_to_capture) or 4
	if #playersAttacking < minMembers then
		local facName = exports.factions:getFactionName(faction_id) or "Tu faccion"
		outputChatBox(
			"Tu faccion (" .. facName .. ") necesita al menos " .. minMembers .. " miembros conectados para iniciar una conquista.",
			player,
			255,
			0,
			0
		)
		return false
	end
	local currentFaction = area_data.faction_id
	if currentFaction and currentFaction ~= 0 and currentFaction == faction_id then
		local facName = exports.factions:getFactionName(currentFaction) or "Tu facción"
		outputChatBox("El área ya pertenece a tu facción (" .. facName .. ").", player, 255, 0, 0)
		return false
	end
	local now = getTickCount()
	if area.lastConquestTick then
		local elapsed = now - area.lastConquestTick
		if elapsed < ZONE_COOLDOWN then
			local remaining = math.ceil((ZONE_COOLDOWN - elapsed) / 60000)
			outputChatBox(
				"Esta zona fue conquistada recientemente. Espera " .. remaining .. " minutos.",
				player,
				255,
				0,
				0
			)
			return false
		end
	end
	return true, area_data, area, faction_id, currentFaction
end

local function TryConquest(player, _, _, _, area_collision)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end

    local area_data = AreasByElement[area_collision]
    if not area_data then
        outputChatBox("No se pudo encontrar el área.", player, 255, 0, 0)
        return false
    end

    local area = area_data.element
    if not area then return false end

    local faction_id = get_player_faction(player)
    if not faction_id then
        outputChatBox("No puedes capturar esta área.", player, 255, 0, 0)
        return false
    end

    if getElementData(player, "muerto") then
        outputChatBox("No puedes capturar áreas si estás muerto.", player, 255, 0, 0)
        return false
    end

	local playersAttacking = getJugadoresFaccion(faction_id)
	local minMembers = tonumber(settings.members_to_capture) or 4
	if #playersAttacking < minMembers then
		local facName = exports.factions:getFactionName(faction_id) or "Tu faccion"
		outputChatBox(
			"Tu faccion (" .. facName .. ") necesita al menos " .. minMembers .. " miembros conectados para iniciar una conquista.",
			player,
			255,
			0,
			0
		)
		return false
	end

    local currentFaction = area_data.faction_id

    -- mismo dueño
    if currentFaction and currentFaction ~= 0 and currentFaction == faction_id then
        local facName = exports.factions:getFactionName(currentFaction) or "Tu facción"
        outputChatBox("El área ya pertenece a tu facción ("..facName..").", player, 255, 0, 0)
        return false
    end



    -- ⏱ COOLDOWN POR ZONA
    local now = getTickCount()
    if area.lastConquestTick then
        local elapsed = now - area.lastConquestTick
        if elapsed < ZONE_COOLDOWN then
            local remaining = math.ceil((ZONE_COOLDOWN - elapsed) / 60000)
            outputChatBox(
                "Esta zona fue conquistada recientemente. Espera "..remaining.." minutos.",
                player, 255, 0, 0
            )
            return false
        end
    end

    -- Aviso único a la facción defensora
    if not area.alertSent and currentFaction and currentFaction ~= 0 and currentFaction ~= faction_id then
        local facName = exports.factions:getFactionName(faction_id) or "Desconocida"
        notifyFaction(
            currentFaction,
            "ALERTA: La facción " .. facName .. " está intentando conquistar una de tus zonas."
        )
        area.alertSent = true
    end

    local success, err
    if area.area_last_time and not isTimer(area.area_timer) then
        success, err = area:resume_dominating(player, faction_id)
        --area.lastConquestTick = getTickCount()
        if not success then
            if err then outputChatBox(err, player, 255, 0, 0) end
            return
        end
        outputChatBox("Has reanudado la captura del área.", player, 0, 255, 0)
        local remMs = isTimer(area.area_timer) and getTimerDetails(area.area_timer) or (area.area_time_to_capture * 1000)
        triggerClientEvent(player, "crp_conquistas->startTimer", resourceRoot, math.max(1, math.ceil(remMs / 1000)))
    else
        success, err = area:start_dominating(player, faction_id)
        if not success then
            if err then outputChatBox(err, player, 255, 0, 0) end
            return
        end
        --area.lastConquestTick = getTickCount()

        outputChatBox("Has comenzado a capturar el área.", player, 0, 255, 0)

        local px, py, pz = getElementPosition(player)
        local zona = getZoneName(px, py, pz, false)
        local atacante = exports.factions:getFactionName(faction_id) or "Desconocida"
        local defensora = exports.factions:getFactionName(currentFaction) or "Sin dueño"
        local msg = "La facción " .. atacante .. " está atacando a " .. defensora .. " en (" .. tostring(zona) .. ")"
        for _, p in ipairs(getElementsByType("player")) do
            if isElement(p) then
                pcall(function()
                    exports.crp_notify:AddDefault(p, "info", "Conquista", msg)
                end)
            end
        end

        if type(SendConquestDiscordLog) == "function" then
            SendConquestDiscordLog(
                "Conquista iniciada",
                "**" .. atacante .. "** inició una conquista contra **" .. defensora .. "**.",
                15158332,
                {
                    { name = "Zona", value = tostring(zona), inline = true },
                    { name = "Atacante", value = getPlayerName(player):gsub("_", " "), inline = true },
                    { name = "Tiempo", value = tostring(area.area_time_to_capture) .. "s", inline = true },
                }
            )
        end

        triggerClientEvent(player, "crp_conquistas->startTimer", resourceRoot, area.area_time_to_capture)
    end

    local pending = PendingWallConquest[player]
    local color = (pending and pending.color) or getFactionDisplayColor(faction_id)
    local zone_faction = exports["factions"]:getFactionName(faction_id) or "Desconocida"
    ActiveZoneWall[area.area_collision] = {
        wall = pending and pending.wall or nil,
        color = color,
        faction_id = faction_id,
        name = zone_faction,
    }
    if isElement(area.area_collision) then
        broadcastZoneUI(area.area_collision, "En conquista", zone_faction, color)
    end
    PendingWallConquest[player] = nil

    if isTimer(PlayerConquesting[player]) then
        killTimer(PlayerConquesting[player])
        PlayerConquesting[player] = nil
    end

    PlayerConquesting[player] = setTimer(function(pl, ar)
        if not isElement(pl) then
            if ar and type(ar.stop_dominating) == "function" then
                pcall(ar.stop_dominating, ar)
            end
            if PlayerConquesting[pl] and isTimer(PlayerConquesting[pl]) then
                killTimer(PlayerConquesting[pl])
            end
            PlayerConquesting[pl] = nil
            return
        end

        if getElementData(pl, "muerto") then
            if ar and type(ar.stop_dominating) == "function" then
                pcall(ar.stop_dominating, ar)
            end
            outputChatBox("Has muerto, has dejado de capturar el área.", pl, 255, 0, 0)
            triggerClientEvent(pl, "crp_conquistas->stopTimer", resourceRoot)

            if PlayerConquesting[pl] and isTimer(PlayerConquesting[pl]) then
                killTimer(PlayerConquesting[pl])
            end
            PlayerConquesting[pl] = nil
            return
        end
    end, 2500, 0, player, area)
end

-- limpiar timers si un jugador se va
addEventHandler("onPlayerQuit", root, function()
    local t = PlayerConquesting[source]
    if t and isTimer(t) then
        killTimer(t)
    end
    PlayerConquesting[source] = nil
    PendingWallConquest[source] = nil
end)

-- opcional: limpiar al parar resource
addEventHandler("onResourceStop", resourceRoot, function()
    for pl, t in pairs(PlayerConquesting) do
        if isTimer(t) then killTimer(t) end
        PlayerConquesting[pl] = nil
    end
end)

local function BindPlayerConquestKey(player, area_collision)
end

local function UnbindPlayerConquestKey(player)
	local t = PlayerConquesting[player]
	if t and isTimer(t) then
		killTimer(t)
	end
	PlayerConquesting[player] = nil
end

local function SendMessageToPlayersInArea(area, msg)
	for _, player in ipairs(getElementsWithinColShape(area.area_collision, "player")) do
		outputChatBox(msg, player, 255, 255, 0)
	end
end

function getPlayerConquestedAreas(player)
	local player_faction = get_player_faction(player)
	if not player_faction then
		return false
	end
	local areas = {}
	for id, data in pairs(AreasById) do
		if tonumber(data.faction_id) == tonumber(player_faction) then
			local faction_name = exports["factions"]:getFactionName(player_faction)
			local new_data = {
				id = id,
				faction_name = faction_name,
				position = data.position,
				color = data.color
			}
			table.insert(areas, new_data)
		end
	end
	return #areas > 0 and areas or false
end

-- Solo staff en servicio; el cliente ya no puede llamar al evento antiguo sin comprobación.
addEvent("crp_conquistas->requestUpdateAreaColor", true)
addEventHandler("crp_conquistas->requestUpdateAreaColor", resourceRoot, function(id, color)
	local player = client
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end
	if not exports["players"]:isLoggedIn(player) then
		return
	end
	if not getElementData(player, "account:gmduty") then
		return
	end
	id = tonumber(id)
	if not id then
		return
	end
	if not color or type(color) ~= "table" or #color < 3 then
		return
	end
	local r, g, b = tonumber(color[1]), tonumber(color[2]), tonumber(color[3])
	if r == nil or g == nil or b == nil then
		return
	end
	r = math.floor(math.max(0, math.min(255, r)))
	g = math.floor(math.max(0, math.min(255, g)))
	b = math.floor(math.max(0, math.min(255, b)))
	if not AreasById[id] then
		return
	end
	local area_data = AreasById[id]
	local area = area_data.element
	if not area then
		return
	end
	local safeColor = { r, g, b }
	area:set_color(r, g, b)
	SetAreaData(area.area_collision, "color", safeColor)
end)

PendingClaimByArea = PendingClaimByArea or {} -- [areaId] = { player, faction_id, color, text }

addEvent("crp_conquistas->onAreaAwaitingGraffiti")
addEventHandler("crp_conquistas->onAreaAwaitingGraffiti", resourceRoot, function(player, area_collision, faction_id)
	if not AreasByElement[area_collision] then
		return
	end
	local area_data = AreasByElement[area_collision]
	local area = area_data.element
	faction_id = tonumber(faction_id)
	if isElement(player) then
		removeElementData(player, "conquistandoZona")
	end
	triggerClientEvent(player, "crp_conquistas->stopTimer", resourceRoot)
	UnbindPlayerConquestKey(player)

	local zone_faction = exports["factions"]:getFactionName(faction_id) or "Faccion"
	local color = getFactionDisplayColor(faction_id)
	local areaId = area_data.id
	PendingClaimByArea[areaId] = {
		player = player,
		faction_id = faction_id,
		color = color,
		text = zone_faction,
	}

	outputChatBox("#FFD700[Conquista] #FFFFFFTimer listo. #FFFFFFLa zona se completa al #00FF88terminar el graffiti#FFFFFF.", player, 255, 255, 255, true)
	if areaId and type(SetPlayerPendingSpray) == "function" then
		SetPlayerPendingSpray(player, areaId, zone_faction, color, faction_id)
		pcall(function()
			if exports.items and exports.items.give then
				exports.items:give(player, 29, "41", "Spray", 100)
			end
		end)
		outputChatBox("Usa la LATA DE SPRAY: limpia si hay graffiti enemigo y luego pinta el tuyo.", player, 255, 200, 60)
	end
	broadcastZoneUI(area.area_collision, "Pendiente graffiti", zone_faction, color)
	if type(BroadcastAreaThreat) == "function" then
		BroadcastAreaThreat(areaId)
	end
	if type(SyncConquestMapZones) == "function" then
		SyncConquestMapZones()
	end
end)

--- Finaliza conquista cuando el graffiti queda pintado
function CompleteAreaConquestFromGraffiti(player, areaId, factionIdOverride)
	areaId = tonumber(areaId)
	local claim = PendingClaimByArea and PendingClaimByArea[areaId]
	local faction_id = tonumber(factionIdOverride)
		or (claim and tonumber(claim.faction_id))
	if not faction_id and isElement(player) and type(get_player_faction) == "function" then
		faction_id = tonumber(get_player_faction(player))
	end
	if not faction_id then
		outputDebugString("[crp_conquistas] CompleteAreaConquestFromGraffiti: sin faction_id area=" .. tostring(areaId), 2)
		return false
	end
	local area_data = AreasById and AreasById[areaId]
	if not area_data or not area_data.element then
		if PendingClaimByArea then
			PendingClaimByArea[areaId] = nil
		end
		return false
	end
	local area = area_data.element
	if PendingClaimByArea then
		PendingClaimByArea[areaId] = nil
	end
	faction_id = tonumber(faction_id)
	-- forzar dueño en memoria + DB siempre
	if AreasById[areaId] then
		AreasById[areaId].faction_id = faction_id
	end
	if area.area_collision and AreasByElement[area.area_collision] then
		AreasByElement[area.area_collision].faction_id = faction_id
	end
	area.faction_id = faction_id
	if SetAreaData and area.area_collision then
		SetAreaData(area.area_collision, "faction_id", faction_id)
	end
	if type(area.complete_conquest) == "function" then
		area:complete_conquest(isElement(player) and player or (claim and claim.player), faction_id)
	else
		triggerEvent("crp_conquistas->onAreaCaptured", resourceRoot, player, area.area_collision, faction_id)
	end
	-- forzar UI de zona con la faccion NUEVA
	local zone_faction = "Faccion"
	pcall(function()
		zone_faction = exports.factions:getFactionName(faction_id) or zone_faction
	end)
	local color = { 255, 180, 40 }
	pcall(function()
		if getFactionDisplayColor then
			color = getFactionDisplayColor(faction_id) or color
		end
	end)
	if AreasById[areaId] then
		AreasById[areaId].color = color
	end
	local col = area.area_collision
	if isElement(col) then
		for _, p in ipairs(getElementsWithinColShape(col, "player") or {}) do
			if isElement(p) then
				triggerClientEvent(p, "crp_conquistas->showZoneUI", resourceRoot, "Conquistada", zone_faction, color)
			end
		end
	end
	if type(SyncConquestMapZones) == "function" then
		SyncConquestMapZones()
	end
	return true
end

addEvent("crp_conquistas->onAreaCaptured")
addEventHandler("crp_conquistas->onAreaCaptured", resourceRoot, function(player, area_collision, faction_id)
	if not AreasByElement[area_collision] then
		print("No area found")
		return
	end
	local area_data = AreasByElement[area_collision]
	local area = area_data.element
	faction_id = tonumber(faction_id)
	SetAreaData(area.area_collision, "faction_id", faction_id)
	if AreasById[area_data.id] then
		AreasById[area_data.id].faction_id = faction_id
	end
	if area then
		area.faction_id = faction_id
	end
	area.alertSent = false
	if isElement(player) then
		removeElementData(player, "conquistandoZona")
	end
	pcall(function()
		exports.factions:giveFactionPresupuesto(faction_id, 16000000)
	end)
	outputChatBox("Tu faccion ha capturado el area.", player, 0, 255, 0)
	outputChatBox("Por la conquista recibieron un total de $16.000.000 en presupuesto.", player, 0, 255, 255)
	local zone_status = "Conquistada"
	local zone_faction = exports["factions"]:getFactionName(faction_id) or "Faccion"
	local color = getFactionDisplayColor(faction_id)
	if MiscV2 and MiscV2.conquistas and MiscV2.conquistas.announce_capture ~= false then
		local zona = "zona"
		if isElement(player) then
			local px, py, pz = getElementPosition(player)
			zona = getZoneName(px, py, pz, false)
		end
		local msg = zone_faction .. " conquistó (" .. tostring(zona) .. ")"
		for _, p in ipairs(getElementsByType("player")) do
			if isElement(p) then
				pcall(function()
					exports.crp_notify:AddDefault(p, "success", "Conquista", msg)
				end)
			end
		end
	end
	broadcastZoneUI(area.area_collision, zone_status, zone_faction, color)
	if type(SyncConquestMapZones) == "function" then
		SyncConquestMapZones()
	end
end)

addEvent("crp_conquistas->onUpdateAreaColor", true)
addEventHandler("crp_conquistas->onUpdateAreaColor", resourceRoot, function(id, color)
	local player = client
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end
	if not exports["players"]:isLoggedIn(player) then
		return
	end
	id = tonumber(id)
	if not id or not color or type(color) ~= "table" then
		return
	end
	if not AreasById[id] then
		triggerClientEvent(player, "crp_conquistas->onAreaColorUpdateFailed", resourceRoot, "Área no encontrada.")
		return
	end
	local area_data = AreasById[id]
	local area = area_data.element
	if not area then
		triggerClientEvent(player, "crp_conquistas->onAreaColorUpdateFailed", resourceRoot, "Datos del área inválidos.")
		return
	end
	local player_faction = get_player_faction(player)
	local area_faction = tonumber(area_data.faction_id)
	if not player_faction or not area_faction or area_faction ~= tonumber(player_faction) then
		triggerClientEvent(
			player,
			"crp_conquistas->onAreaColorUpdateFailed",
			resourceRoot,
			"Solo la facción dueña del área puede cambiar el color."
		)
		return
	end
	local r = tonumber(color[1])
	local g = tonumber(color[2])
	local b = tonumber(color[3])
	if r == nil or g == nil or b == nil then
		triggerClientEvent(player, "crp_conquistas->onAreaColorUpdateFailed", resourceRoot, "Color RGB inválido.")
		return
	end
	r = math.floor(math.max(0, math.min(255, r)))
	g = math.floor(math.max(0, math.min(255, g)))
	b = math.floor(math.max(0, math.min(255, b)))
	local safe = { r, g, b }
	area:set_color(r, g, b)
	SetAreaData(area.area_collision, "color", safe)
	if AreasById[id] then
		AreasById[id].color = safe
	end
	if type(UpdateAreaGraffitiColor) == "function" then
		UpdateAreaGraffitiColor(id, r, g, b)
	end
	triggerClientEvent(root, "crp_conquistas->onAreaColorUpdated", resourceRoot, id, r, g, b)
	if type(SyncConquestMapZones) == "function" then
		SyncConquestMapZones()
	end
end)
local notifyCooldown = {}

addEvent("crp_conquistas->onPlayerEnterArea")
addEventHandler("crp_conquistas->onPlayerEnterArea", resourceRoot, function(player, area_collision)
	if not AreasByElement[area_collision] then
		print("No area found")
		return
	end
	local area_data = AreasByElement[area_collision]
	local area = area_data.element
	BindPlayerConquestKey(player, area.area_collision)
	if isTimer(area.area_timer) then
		local faction_id = get_player_faction(player)
		if faction_id then
			if area.faction_id ~= faction_id then
				area:pause_dominating()
				SendMessageToPlayersInArea(area, "La conquista del área ha sido pausada.")
				for _, element in ipairs(getElementsWithinColShape(area.area_collision, "player")) do
					local ct = PlayerConquesting[element]
					if ct and isTimer(ct) then
						killTimer(ct)
					end
					PlayerConquesting[element] = nil
				end
			end
		end
	end
	local zone_status = (area.faction_id and area.faction_id ~= 0 and "Conquistada") or isTimer(area.area_timer) and "En conquista" or "Disponible"
	local zone_faction = area.faction_id and area.faction_id ~= 0 and exports["factions"]:getFactionName(area.faction_id) or ""
	local active = ActiveZoneWall[area.area_collision]
	local color
	if active then
		color = active.color
		if zone_status == "En conquista" and active.name then
			zone_faction = active.name
		end
	elseif area.faction_id and area.faction_id ~= 0 then
		color = area_data.color or getFactionDisplayColor(area.faction_id)
	else
		color = { 200, 200, 200 }
	end
	triggerClientEvent(player, "crp_conquistas->showZoneUI", resourceRoot, zone_status, zone_faction, color)
	triggerClientEvent(player, "crp_conquistas->setZoneWeaponRestrict", resourceRoot, true)
	if area_data.id and type(BroadcastAreaThreat) == "function" then
		BroadcastAreaThreat(area_data.id)
	end
	--exports["Infobox-ByToto"]:AddInfo(player, "Info", "/conquistarzona (Para tomar poder de la zona.)")

local now = getTickCount()

if not notifyCooldown[player] or (now - notifyCooldown[player]) > 180000 then
	notifyCooldown[player] = now

	pcall(function()
		exports.crp_notify:AddDefault(
			player,
			"info",
			"Conquista",
			"/conquistarzona para tomar la zona. Mantén el timer hasta completar la conquista."
		)
	end)

	pcall(function()
		exports.crp_notify:AddDefault(
			player,
			"info",
			"Sistema - Conquista",
			"Con /areas ves tus zonas, colores y recompensas."
		)
	end)

	outputChatBox(
		"#FFD700[Conquista] #FFFFFFUsa #00FF88/conquistarzona#FFFFFF y espera el timer para tomar la zona.",
		player,
		255,
		255,
		255,
		true
	)
end
end)

addEvent("crp_conquistas->onPlayerLeaveArea")
addEventHandler("crp_conquistas->onPlayerLeaveArea", resourceRoot, function(player, area_collision)

	UnbindPlayerConquestKey(player)

	if not AreasByElement[area_collision] then
		print("No area found")
		return
	end

	local area_data = AreasByElement[area_collision]
	local area = area_data.element

	-------------------------------------------------
	-- SI ESTABA CONQUISTANDO (timer en curso)
	-------------------------------------------------
	if getElementData(player, "conquistandoZona") then
		if area.area_player and isElement(area.area_player) then
			if area.area_player == player and isTimer(area.area_timer) then
				area:pause_dominating()
				outputChatBox("Has pausado la conquista por salir del area.", player, 255, 0, 0)
			end
		end
		removeElementData(player, "conquistandoZona")
	end

	-------------------------------------------------
	-- UI
	-------------------------------------------------
	triggerClientEvent(player, "crp_conquistas->hideZoneUI", resourceRoot)
	triggerClientEvent(player, "crp_conquistas->stopTimer", resourceRoot)
	triggerClientEvent(player, "crp_conquistas->setZoneWeaponRestrict", resourceRoot, false)
	triggerClientEvent(player, "crp_conquistas->threatHUD", resourceRoot, false)
end)

addCommandHandler("creararea", function(source, _, width, depth, height, faction_id)
	if not exports["players"]:isLoggedIn(source) then
		return
	end
	local staff_duty = getElementData(source, "account:gmduty") or false
	if not staff_duty then
		outputChatBox("No tienes permisos para ejecutar este comando.", source, 255, 0, 0)
		return
	end
	width = tonumber(width) or 30
	depth = tonumber(depth) or 30
	height = tonumber(height) or 15
	faction_id = tonumber(faction_id) or 0
	local x, y, z = getElementPosition(source)
	-- panel de edicion (preview de cols + ajustar pos/tamano)
	triggerClientEvent(source, "crp_conquistas->areaEditorOpen", resourceRoot, {
		mode = "create",
		x = x - width / 2,
		y = y - depth / 2,
		z = z - 0.5,
		width = width,
		depth = depth,
		height = height,
		faction_id = faction_id,
		areas = GetAreasEditorSnapshot(),
	})
	outputChatBox("#00FF88[Areas] #FFFFFFPanel de crear area abierto. Ajusta y confirma.", source, 255, 255, 255, true)
end)

addCommandHandler("editararea", function(source, _, id)
	if not exports["players"]:isLoggedIn(source) then
		return
	end
	local staff_duty = getElementData(source, "account:gmduty") or false
	if not staff_duty then
		outputChatBox("No tienes permisos para ejecutar este comando.", source, 255, 0, 0)
		return
	end
	id = tonumber(id)
	if not id then
		outputChatBox("Sintaxis: /editararea [id]", source, 255, 0, 0)
		return
	end
	local data = AreasById[id]
	if not data then
		outputChatBox("No existe un area con ID " .. tostring(id) .. ".", source, 255, 0, 0)
		return
	end
	local x, y, z = unpackAreaPos(data.position)
	if not x then
		outputChatBox("Posicion invalida del area " .. tostring(id) .. ".", source, 255, 0, 0)
		return
	end
	triggerClientEvent(source, "crp_conquistas->areaEditorOpen", resourceRoot, {
		mode = "edit",
		id = id,
		x = x,
		y = y,
		z = z,
		width = tonumber(data.width) or 30,
		depth = tonumber(data.depth) or 30,
		height = tonumber(data.height) or 15,
		faction_id = tonumber(data.faction_id) or 0,
		areas = GetAreasEditorSnapshot(),
	})
	outputChatBox("#00FF88[Areas] #FFFFFFEditando area #" .. tostring(id) .. ".", source, 255, 255, 255, true)
end)

addCommandHandler("borrararea", function(source, _, id)
	if not exports["players"]:isLoggedIn(source) then
		return
	end
	local staff_duty = getElementData(source, "account:gmduty") or false
	if not staff_duty then
		outputChatBox("No tienes permisos para ejecutar este comando.", source, 255, 0, 0)
		return
	end
	id = tonumber(id)
	if not id then
		outputChatBox("Sintaxis: /borrararea [id]", source, 255, 0, 0)
		return
	end
	if not AreasById[id] then
		outputChatBox("No existe un área con ID " .. id .. ".", source, 255, 0, 0)
		return
	end
	DeleteArea(id, source)
end)

addCommandHandler("obtenerareas", function(source)
	if not exports["players"]:isLoggedIn(source) then
		return
	end
	local staff_duty = getElementData(source, "account:gmduty") or false
	if not staff_duty then
		outputChatBox("No tienes permisos para ejecutar este comando.", source, 255, 0, 0)
		return
	end
	if not next(AreasById) then
		outputChatBox("No hay áreas registradas.", source, 255, 0, 0)
		return
	end
	for id, data in pairs(AreasById) do
		local faction_name = data.faction_id and data.faction_id ~= 0 and exports["factions"]:getFactionName(data.faction_id) or "Ninguna"
		outputChatBox("Area ID: " .. id .. " | Nombre Facción: " .. faction_name, source, 0, 255, 0)
	end
	outputChatBox("utiliza /infoarea [id] para obtener información de un área.", source, 0, 255, 0)
end)

addCommandHandler("infoarea", function(source, _, id)
	if not exports["players"]:isLoggedIn(source) then
		return
	end
	local staff_duty = getElementData(source, "account:gmduty") or false
	if not staff_duty then
		outputChatBox("No tienes permisos para ejecutar este comando.", source, 255, 0, 0)
		return
	end
	id = tonumber(id)
	if not id then
		outputChatBox("Sintaxis: /infoarea [id]", source, 255, 0, 0)
		return
	end
	if not AreasById[id] then
		outputChatBox("No existe un área con ID " .. id .. ".", source, 255, 0, 0)
		return
	end
	local data = AreasById[id]
	outputChatBox(
		"ID: "
			.. id
			.. " | Posición: "
			.. toJSON(data.position):sub(2, -2)
			.. " | Ancho: "
			.. data.width
			.. " | Profundidad: "
			.. data.depth
			.. " | Altura: "
			.. data.height
			.. " | Faction ID: "
			.. data.faction_id,
		source,
		0,
		255,
		0
	)
end)

local function openAreasPanel(player)
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end
	if not exports["players"]:isLoggedIn(player) then
		outputChatBox("#FF6B6B[Areas] #FFFFFFDebes estar logueado.", player, 255, 255, 255, true)
		return
	end

	local conquested_areas = getPlayerConquestedAreas(player)
	if type(conquested_areas) ~= "table" then
		conquested_areas = {}
	end

	outputChatBox(
		"#FFD700[Areas] #FFFFFFAbriendo panel... (" .. tostring(#conquested_areas) .. " zonas)",
		player,
		255,
		255,
		255,
		true
	)

	triggerClientEvent(player, "crp_conquistas->onReceiveConquestedAreas", resourceRoot, conquested_areas)

	if type(GetFactionRewardState) == "function" then
		triggerClientEvent(player, "crp_conquistas->receiveRewards", resourceRoot, GetFactionRewardState(player) or false)
	end
end

addCommandHandler("areas", function(player)
	outputChatBox("#FFD700[Areas] #FFFFFFComando recibido en server.", player, 255, 255, 255, true)
	openAreasPanel(player)
end)

addEvent("crp_conquistas->requestAreasPanel", true)
addEventHandler("crp_conquistas->requestAreasPanel", resourceRoot, function()
	local player = client
	if not player then
		return
	end
	outputChatBox("#FFD700[Areas] #FFFFFFPedido cliente recibido.", player, 255, 255, 255, true)
	openAreasPanel(player)
end)

addCommandHandler("conquistarzona", function(player)
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end
	if not exports["players"]:isLoggedIn(player) then
		return
	end

	local foundCol = nil
	for col in pairs(AreasByElement) do
		if isElementWithinColShape(player, col) then
			foundCol = col
			break
		end
	end
	if not foundCol then
		outputChatBox("No estas dentro de un area capturable.", player, 255, 0, 0)
		return
	end

	-- Inicia conquista por comando + timer
	PendingWallConquest[player] = {
		col = foundCol,
		faction_id = get_player_faction(player),
		color = getFactionDisplayColor(get_player_faction(player)),
		wall = nil,
	}
	TryConquest(player, nil, nil, nil, foundCol)
	if PendingWallConquest[player] then
		PendingWallConquest[player] = nil
	end
end)
--- @return table | boolean
function getFactionsConquestRanking()
    local factionCounts = {}
    local factionNames = {}

    for _, factionData in ipairs(settings.factions) do
        local fid = factionData.faction_id
        if fid and type(fid) == "number" then
            factionCounts[fid] = 0
            factionNames[fid] = factionData.name or ("Facción " .. fid)
        end
    end

    for _, areaData in pairs(AreasById or {}) do
        local fid = tonumber(areaData.faction_id)
        if fid and factionCounts[fid] ~= nil then
            factionCounts[fid] = factionCounts[fid] + 1
        end
    end

    local ranking = {}
    for fid, areas in pairs(factionCounts) do
        table.insert(ranking, {
            faction_id = fid,
            faction_name = factionNames[fid],
            areas = areas
        })
    end

    table.sort(ranking, function(a, b) return a.areas > b.areas end)

    return ranking
end
