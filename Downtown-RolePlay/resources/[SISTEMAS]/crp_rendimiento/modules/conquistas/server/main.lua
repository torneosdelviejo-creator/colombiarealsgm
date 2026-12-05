local RESOURCE_NAME = getResourceName(resource)

local function sqliteTableCount(conn, tableName)
    if not conn then
        return -1
    end
    local qh = dbQuery(conn, "SELECT name FROM sqlite_master WHERE type='table' AND name=? LIMIT 1", tableName)
    local rows = qh and dbPoll(qh, -1)
    if not rows or not rows[1] then
        return -1
    end
    local q2 = dbQuery(conn, "SELECT COUNT(*) AS n FROM `" .. tableName .. "`")
    local r2 = q2 and dbPoll(q2, -1)
    if not r2 or not r2[1] then
        return 0
    end
    return tonumber(r2[1].n) or tonumber(r2[1]["COUNT(*)"]) or 0
end

local function sqliteOwnedCount(conn)
    if sqliteTableCount(conn, "ConquestAreas") < 0 then
        return -1
    end
    local qh = dbQuery(conn, "SELECT COUNT(*) AS n FROM `ConquestAreas` WHERE `faction_id` IS NOT NULL AND `faction_id` != 0")
    local rows = qh and dbPoll(qh, -1)
    if not rows or not rows[1] then
        return 0
    end
    return tonumber(rows[1].n) or tonumber(rows[1]["COUNT(*)"]) or 0
end

local function collectDbCandidates()
    local list = {
        "modules/conquistas/areas.db",
        "areas.db",
    }
    local old = getResourceFromName("crp_conquistas")
    if old then
        local org = ""
        if getResourceOrganizationalPath then
            org = getResourceOrganizationalPath(old) or ""
        end
        if org ~= "" then
            list[#list + 1] = "../../" .. org .. "/crp_conquistas/areas.db"
            list[#list + 1] = "../" .. org .. "/crp_conquistas/areas.db"
        end
        list[#list + 1] = "../crp_conquistas/areas.db"
    end
    return list
end

local function openBestAreasDb()
    local bestConn, bestPath, bestScore = nil, nil, -2
    local opened = {}
    for _, path in ipairs(collectDbCandidates()) do
        local conn = dbConnect("sqlite", path)
        if conn then
            opened[#opened + 1] = { conn = conn, path = path }
            local total = sqliteTableCount(conn, "ConquestAreas")
            local owned = total >= 0 and sqliteOwnedCount(conn) or -1
            local score = (total > 0 and (owned * 1000 + total) or total)
            outputDebugString("[conquistas] DB " .. path .. " zonas=" .. tostring(total) .. " con_fac=" .. tostring(owned), 3)
            if score > bestScore then
                bestScore = score
                bestConn = conn
                bestPath = path
            end
        end
    end
    for i = 1, #opened do
        if opened[i].conn ~= bestConn then
            destroyElement(opened[i].conn)
        end
    end
    if not bestConn then
        bestPath = "modules/conquistas/areas.db"
        bestConn = dbConnect("sqlite", bestPath)
    end
    if bestPath then
        outputDebugString("[conquistas] usando " .. bestPath, 3)
    end
    return bestConn
end

local connection = openBestAreasDb()

function GetConnection()
    return connection
end

addEventHandler("onResourceStart", resourceRoot, function()
    if not connection then
        outputDebugString(string.format("SERVER [%s] Failed to get database's connection", RESOURCE_NAME))
    else
        outputDebugString(string.format("SERVER [%s] Successfully connected to the database", RESOURCE_NAME))
        CreateAreasTable() -- En caso de querer reiniciar la tabla de la base de datos, utilizar CreateAreasTable(true), esto eliminará todo de la tabla y la volverá a crear vacía
    end
end)

--- @class Area
--- @field faction_id number | nil
--- @field x number
--- @field y number
--- @field z number
--- @field width number
--- @field depth number
--- @field height number
--- @field area_collision colshape | nil
--- @field area_player player | nil
--- @field area_timer timer | nil
--- @field area_last_time number | nil
--- @field area_radar radararea | nil
--- @field area_r number
--- @field area_g number
--- @field area_b number
--- @field area_time_to_capture number
--- @field func_on_hit function
--- @field func_on_leave function
--- @field new fun(x: number, y: number, z: number, width: number, depth: number, height: number): Area | boolean
--- @field create fun()
--- @field on_hit fun(source: player, matching_dimension: boolean)
--- @field on_leave fun(source: player, matching_dimension: boolean)
--- @field set_faction_id fun(faction_id: number): boolean
--- @field set_color fun(r: number, g: number, b: number): boolean
--- @field start_dominating fun(player: player, faction_id: number): boolean
--- @field finish_dominating fun(player: player, faction_id: number)
--- @field pause_dominating fun(): boolean
--- @field resume_dominating fun(player: player, faction_id: number): boolean
--- @field stop_dominating fun()
--- @field destroy fun(): boolean
Area = {}
Area.__index = Area

--- @param x number
--- @param y number
--- @param z number
--- @param width number
--- @param depth number
--- @param height number
--- @return Area | boolean
function Area.new(x, y, z, width, depth, height)
	if not x or type(x) ~= "number" then
		outputDebugString("Area.new - Invalid argument 'x' (number expected, got " .. type(x) .. ")", 1)
		return false
	end
	if not y or type(y) ~= "number" then
		outputDebugString("Area.new - Invalid argument 'y' (number expected, got " .. type(y) .. ")", 1)
		return false
	end
	if not z or type(z) ~= "number" then
		outputDebugString("Area.new - Invalid argument 'z' (number expected, got " .. type(z) .. ")", 1)
		return false
	end
	if not width or type(width) ~= "number" then
		outputDebugString("Area.new - Invalid argument 'width' (number expected, got " .. type(width) .. ")", 1)
		return false
	end
	if not depth or type(depth) ~= "number" then
		outputDebugString("Area.new - Invalid argument 'depth' (number expected, got " .. type(depth) .. ")", 1)
		return false
	end
	if not height or type(height) ~= "number" then
		outputDebugString("Area.new - Invalid argument 'height' (number expected, got " .. type(height) .. ")", 1)
		return false
	end
	local self = setmetatable({}, Area)

	self.faction_id = nil

	self.x, self.y, self.z = x, y, z
	self.width, self.depth, self.height = width, depth, height

	self.area_collision = nil
	self.area_player = nil
	self.area_timer = nil
	self.area_last_time = nil
	self.area_radar = nil
	self.area_r, self.area_g, self.area_b = settings.colors.default_available[1], settings.colors.default_available[2], settings.colors.default_available[3]
	self.area_time_to_capture = settings.time_to_capture

	self.func_on_hit = function(player, matching_dimension)
		self:on_hit(player, matching_dimension)
	end

	self.func_on_leave = function(player, matching_dimension)
		self:on_leave(player, matching_dimension)
	end

	return self
end

function Area:create()
	if isElement(self.area_collision) then
		removeEventHandler("onColShapeHit", self.area_collision, self.func_on_hit)
		removeEventHandler("onColShapeLeave", self.area_collision, self.func_on_leave)
		destroyElement(self.area_collision)
	end
	if isElement(self.area_radar) then
		destroyElement(self.area_radar)
	end
	self.area_collision = createColCuboid(self.x, self.y, self.z, self.width, self.depth, self.height)
	self.area_radar = createRadarArea(self.x, self.y, self.width, self.depth, self.area_r, self.area_g, self.area_b, 180)
	addEventHandler("onColShapeHit", self.area_collision, self.func_on_hit)
	addEventHandler("onColShapeLeave", self.area_collision, self.func_on_leave)
end

function Area:on_hit(player, matching_dimension)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
	if not exports["players"]:isLoggedIn(player) then
		return
	end
    if not matching_dimension then
        return
    end
	triggerEvent("crp_conquistas->onPlayerEnterArea", resourceRoot, player, self.area_collision)
end

function Area:on_leave(player, matching_dimension)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
	if not exports["players"]:isLoggedIn(player) then
		return
	end
    if not matching_dimension then
        return
    end
	triggerEvent("crp_conquistas->onPlayerLeaveArea", resourceRoot, player, self.area_collision)
end

--- @param faction_id number
--- @return boolean
function Area:set_faction_id(faction_id)
    if not faction_id or type(faction_id) ~= "number" then
        outputDebugString("Area.set_faction_id - Invalid argument 'faction_id' (number expected, got " .. type(faction_id) .. ")", 1)
        return false
    end
    self.faction_id = faction_id
    return true
end

--- @param r number
--- @param g number
--- @param b number
--- @return boolean
function Area:set_color(r, g, b)
	if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then
		outputDebugString("Area.set_color - RGB deben ser números", 1)
		return false
	end

	self.area_r, self.area_g, self.area_b = r, g, b

	if not isElement(self.area_radar) then
		self.area_radar = createRadarArea(self.x, self.y, self.width, self.depth, r, g, b, 180)
	end
	if not isElement(self.area_radar) then
		outputDebugString("Area.set_color - no se pudo crear/restaurar radararea", 1)
		return false
	end

	-- Si quedó en modo parpadeo (captura), el color puede no verse estable hasta desactivarlo.
	setRadarAreaFlashing(self.area_radar, false)
	setRadarAreaColor(self.area_radar, r, g, b, 180)

	if type(SyncConquestMapZones) == "function" then
		SyncConquestMapZones()
	end
	return true
end

--- @param player player
--- @param faction_id number
--- @return boolean, string | boolean
function Area:start_dominating(player, faction_id)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	if not exports["players"]:isLoggedIn(player) then
		return false
	end
	if not faction_id or type(faction_id) ~= "number" then
		return false
	end
	if isTimer(self.area_timer) then
		return false, "Esta área ya está siendo capturada"
	end
	if self.area_player == player then
		return false, "Ya estás capturando esta área"
	end
	if self.faction_id == faction_id then
		return false, "Esta área ya ha sido capturada por tu facción"
	end

	-------------------------------------------------
	-- 🔥 DATA ACTIVADA
	-------------------------------------------------
	setElementData(player, "conquistandoZona", true)

	-- Leer siempre el tiempo actual del settings
	self.area_time_to_capture = tonumber(settings.time_to_capture) or self.area_time_to_capture or 180

	self.area_timer = setTimer(function()
		self:finish_dominating(player, faction_id)
	end, self.area_time_to_capture * 1000, 1)

	self.area_player = player

	setRadarAreaFlashing(self.area_radar, true)
	setRadarAreaColor(self.area_radar, settings.colors.default_capturing[1], settings.colors.default_capturing[2], settings.colors.default_capturing[3], 100)

	if type(SyncConquestMapZones) == "function" then
		SyncConquestMapZones()
	end
	return true
end

--- @param player player
--- @param faction_id number
--- @return boolean
function Area:finish_dominating(player, faction_id)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	if not exports["players"]:isLoggedIn(player) then
		return false
	end
	if not faction_id or type(faction_id) ~= "number" then
		return false
	end

	removeElementData(player, "conquistandoZona")

	if isTimer(self.area_timer) then
		killTimer(self.area_timer)
	end
	self.area_timer = nil
	self.area_player = nil
	self.area_last_time = nil

	-- Timer listo: conquista inmediata (sin graffiti).
	return self:complete_conquest(player, faction_id)
end

--- Completa la conquista al terminar el timer (comando /conquistarzona).
function Area:complete_conquest(player, faction_id)
	if not faction_id or type(faction_id) ~= "number" then
		return false
	end

	self.lastConquestTick = getTickCount()

	local fr, fg, fb = settings.colors.default_captured[1], settings.colors.default_captured[2], settings.colors.default_captured[3]
	if getFactionDisplayColor then
		local c = getFactionDisplayColor(faction_id)
		if type(c) == "table" then
			fr, fg, fb = tonumber(c[1]) or fr, tonumber(c[2]) or fg, tonumber(c[3]) or fb
		end
	end

	self:set_faction_id(faction_id)
	self:set_color(fr, fg, fb)
	self:stop_dominating()

	if self.area_collision and AreasByElement[self.area_collision] then
		local col = self.area_collision
		AreasByElement[col].faction_id = faction_id
		AreasByElement[col].color = { fr, fg, fb }
		local id = AreasByElement[col].id
		if id and AreasById[id] then
			AreasById[id].faction_id = faction_id
			AreasById[id].color = { fr, fg, fb }
		end
		if SetAreaData then
			SetAreaData(col, "faction_id", faction_id)
			SetAreaData(col, "color", { fr, fg, fb })
		end
	end

	triggerEvent("crp_conquistas->onAreaCaptured", resourceRoot, player, self.area_collision, faction_id)

	if SyncConquestMapZones then
		SyncConquestMapZones()
	end
	return true
end

function Area:pause_dominating()
	if not isTimer(self.area_timer) then
		return false
	end
	local remaining_time = getTimerDetails(self.area_timer)
	killTimer(self.area_timer)
	self.area_last_time = remaining_time
	self.area_player = nil
	setRadarAreaFlashing(self.area_radar, false)
	if type(SyncConquestMapZones) == "function" then
		SyncConquestMapZones()
	end
	return true
end

--- @param player player
--- @param faction_id number
--- @return boolean, string | boolean
function Area:resume_dominating(player, faction_id)
	if not self.area_last_time then
		return false
	end
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	if not exports["players"]:isLoggedIn(player) then
		return false
	end
	if isTimer(self.area_timer) then
		return false, "Esta área ya está siendo capturada"
	end
	if self.area_player == player then
		return false, "Ya estás capturando esta área"
	end
	if self.faction_id == faction_id then
		return false, "Esta área ya ha sido capturada por tu facción"
	end
	self.area_timer = setTimer(function()
		self:finish_dominating(player, faction_id)
	end, self.area_last_time, 1)
	self.area_player = player
	self.area_last_time = nil
	setRadarAreaFlashing(self.area_radar, true)
	setRadarAreaColor(self.area_radar, settings.colors.default_capturing[1], settings.colors.default_capturing[2], settings.colors.default_capturing[3], 100)
	if type(SyncConquestMapZones) == "function" then
		SyncConquestMapZones()
	end
	return true
end

function Area:stop_dominating()
	if isTimer(self.area_timer) then
		killTimer(self.area_timer)
	end
	self.area_player = nil
	self.area_last_time = nil
	setRadarAreaFlashing(self.area_radar, false)
	if type(SyncConquestMapZones) == "function" then
		SyncConquestMapZones()
	end
end

function Area:destroy()
    if isElement(self.area_collision) then
        removeEventHandler("onColShapeHit", self.area_collision, self.func_on_hit)
        removeEventHandler("onColShapeLeave", self.area_collision, self.func_on_leave)
        destroyElement(self.area_collision)
    end
	if isElement(self.area_radar) then
		destroyElement(self.area_radar)
	end
    setmetatable(self, nil)
    return true
end