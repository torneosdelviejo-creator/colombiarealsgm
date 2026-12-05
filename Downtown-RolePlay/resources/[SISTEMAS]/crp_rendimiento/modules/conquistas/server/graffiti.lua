--[[
	Graffiti de conquista (server).
	Tras conquistar: borrar graffiti enemigo (si hay) y luego pintar manteniendo spray.
]]

GraffitiByArea = GraffitiByArea or {}
IncompleteByArea = IncompleteByArea or {} -- graffiti a medias (alpha) visible para todos
PendingSprayByPlayer = PendingSprayByPlayer or {}
PendingClaimByArea = PendingClaimByArea or {}
-- [player] = { areaId, text, color, factionId, mode, progress, wall, rot, scale }
ActivePainters = ActivePainters or {} -- [player] = { areaId, x,y,z, mode, factionId, name, progress }
-- Interacciones recientes por area (pintar/limpiar) para el HUD
AreaInteractions = AreaInteractions or {} -- [areaId] = { [factionId] = { name, mode, progress, lastTick } }
CleanWaitByPlayer = CleanWaitByPlayer or {} -- [player] = { areaId, endsAt }
RemoveSyncTimers = RemoveSyncTimers or {} -- [areaId] = timer
local INTERACTION_TTL = 60000 -- ms visibles tras dejar de interactuar

local function getPlayerFactionId(player)
	if type(get_player_faction) == "function" then
		return get_player_faction(player)
	end
	if not isElement(player) then
		return false
	end
	local ok, factions = pcall(function()
		return exports.factions:getPlayerFactions(player)
	end)
	if not ok or type(factions) ~= "table" then
		return false
	end
	for _, faction in ipairs(factions) do
		for _, faction_data in ipairs(settings.factions or {}) do
			if faction_data.faction_id == faction then
				return faction
			end
		end
	end
	return false
end

local function getHoldTime(mode)
	if mode == "erase" then
		return tonumber(settings.spray_erase_time) or 6
	end
	return tonumber(settings.spray_hold_time) or 8
end

local function getCleanWaitTime()
	return tonumber(settings.spray_clean_wait_time) or 3
end

local function getMaxDist()
	return tonumber(settings.spray_max_distance) or 4.5
end

local function copyWall(src)
	if type(src) ~= "table" then
		return nil
	end
	local x = tonumber(src.x)
	local y = tonumber(src.y)
	local z = tonumber(src.z)
	if not x or not y or not z then
		return nil
	end
	-- rechazar posiciones invalidas (0,0 / bajo el mapa)
	if math.abs(x) < 0.01 and math.abs(y) < 0.01 then
		return nil
	end
	local nx = tonumber(src.nx) or 0
	local ny = tonumber(src.ny) or 0
	local nz = tonumber(src.nz) or 1
	if math.abs(nx) + math.abs(ny) + math.abs(nz) < 0.01 then
		nx, ny, nz = 0, 0, 1
	end
	local nlen = math.sqrt(nx * nx + ny * ny + nz * nz)
	if nlen < 0.01 then
		return nil
	end
	-- no guardar graffiti de piso/techo
	if math.abs(nz / nlen) >= 0.62 then
		return nil
	end
	return {
		x = x, y = y, z = z,
		nx = nx, ny = ny, nz = nz,
	}
end

local function clearAreaPainters(areaId)
	areaId = tonumber(areaId)
	for p, info in pairs(ActivePainters) do
		if info and tonumber(info.areaId) == areaId then
			ActivePainters[p] = nil
		end
	end
	if AreaInteractions[areaId] then
		AreaInteractions[areaId] = nil
	end
end

local function getAreaOwnerFaction(areaId)
	areaId = tonumber(areaId)
	local data = AreasById and AreasById[areaId]
	return data and tonumber(data.faction_id) or 0
end

local function getGraffitiTarget(areaId)
	areaId = tonumber(areaId)
	-- incompleto primero: si hay pintura a medias, esa es la que se interrumpe
	local inc = IncompleteByArea[areaId]
	if inc then
		return inc
	end
	local g = GraffitiByArea[areaId]
	if g then
		return g
	end
	-- pintura a medias: usar pared del claim / pintor activo
	local claim = PendingClaimByArea and PendingClaimByArea[areaId]
	if claim and isElement(claim.player) then
		local pend = PendingSprayByPlayer[claim.player]
		if pend and pend.wall then
			local col = pend.color or { 255, 200, 70 }
			return {
				id = areaId,
				x = pend.wall.x, y = pend.wall.y, z = pend.wall.z,
				nx = pend.wall.nx, ny = pend.wall.ny, nz = pend.wall.nz,
				text = pend.text or "FAC",
				r = col[1] or 255, g = col[2] or 200, b = col[3] or 70,
				rot = pend.rot or 0,
				scale = pend.scale or 1,
				progress = tonumber(pend.progress) or 0,
				factionId = tonumber(pend.factionId),
				incomplete = true,
			}
		end
	end
	for player, info in pairs(ActivePainters) do
		if isElement(player) and tonumber(info.areaId) == areaId and info.mode == "paint" then
			local pend = PendingSprayByPlayer[player]
			local col = (pend and pend.color) or { 255, 200, 70 }
			local wall = pend and pend.wall
			return {
				id = areaId,
				x = (wall and wall.x) or info.x, y = (wall and wall.y) or info.y, z = (wall and wall.z) or info.z,
				nx = wall and wall.nx, ny = wall and wall.ny, nz = wall and wall.nz,
				text = (pend and pend.text) or "FAC",
				r = col[1] or 255, g = col[2] or 200, b = col[3] or 70,
				rot = (pend and pend.rot) or 0,
				scale = (pend and pend.scale) or 1,
				progress = tonumber(info.progress) or 0,
				factionId = tonumber(info.factionId),
				incomplete = true,
			}
		end
	end
	for player, pend in pairs(PendingSprayByPlayer) do
		if isElement(player) and tonumber(pend.areaId) == areaId and pend.mode == "paint" and pend.wall then
			local col = pend.color or { 255, 200, 70 }
			return {
				id = areaId,
				x = pend.wall.x, y = pend.wall.y, z = pend.wall.z,
				nx = pend.wall.nx, ny = pend.wall.ny, nz = pend.wall.nz,
				text = pend.text or "FAC",
				r = col[1] or 255, g = col[2] or 200, b = col[3] or 70,
				rot = pend.rot or 0,
				scale = pend.scale or 1,
				progress = tonumber(pend.progress) or 0,
				factionId = tonumber(pend.factionId),
				incomplete = true,
			}
		end
	end
	return nil
end

local function setIncompleteGraffiti(areaId, pending)
	areaId = tonumber(areaId)
	if not areaId or not pending or not pending.wall then
		return
	end
	local col = pending.color or { 255, 180, 40 }
	local r = tonumber(col[1] or col.r) or 255
	local g = tonumber(col[2] or col.g) or 180
	local b = tonumber(col[3] or col.b) or 40
	local text = tostring(pending.text or "")
	if text == "" then
		text = "FAC"
	end
	local data = {
		id = areaId,
		text = text,
		r = r,
		g = g,
		b = b,
		x = tonumber(pending.wall.x) or 0,
		y = tonumber(pending.wall.y) or 0,
		z = tonumber(pending.wall.z) or 0,
		nx = tonumber(pending.wall.nx) or 0,
		ny = tonumber(pending.wall.ny) or 0,
		nz = tonumber(pending.wall.nz) or 1,
		rot = tonumber(pending.rot) or 0,
		scale = tonumber(pending.scale) or 1,
		factionId = tonumber(pending.factionId) or 0,
		progress = tonumber(pending.progress) or 0,
		incomplete = true,
	}
	IncompleteByArea[areaId] = data
	return data
end

local function clearIncompleteGraffiti(areaId)
	areaId = tonumber(areaId)
	if not areaId then
		return false
	end
	if IncompleteByArea[areaId] then
		IncompleteByArea[areaId] = nil
		return true
	end
	return false
end

local function cancelRemoveSyncTimer(areaId)
	areaId = tonumber(areaId)
	local t = areaId and RemoveSyncTimers[areaId]
	if t and isTimer(t) then
		killTimer(t)
	end
	if areaId then
		RemoveSyncTimers[areaId] = nil
	end
end

-- publishIncomplete se define despues de broadcastUpsert (scope Lua)
local publishIncompleteGraffiti

local function getPaintingFactionId(areaId)
	areaId = tonumber(areaId)
	for player, info in pairs(ActivePainters) do
		if isElement(player) and tonumber(info.areaId) == areaId and info.mode == "paint" then
			return tonumber(info.factionId)
		end
	end
	for player, pend in pairs(PendingSprayByPlayer) do
		if isElement(player) and tonumber(pend.areaId) == areaId and pend.mode == "paint" then
			return tonumber(pend.factionId)
		end
	end
	local claim = PendingClaimByArea and PendingClaimByArea[areaId]
	if claim and isElement(claim.player) then
		local pend = PendingSprayByPlayer[claim.player]
		if pend then
			return tonumber(pend.factionId)
		end
	end
	return nil
end

local INTERRUPT_PAINTER_DIST = 5 -- metros: si el pintor esta mas lejos, se puede interrumpir

local function getActivePainterPlayer(areaId)
	areaId = tonumber(areaId)
	if not areaId then
		return nil
	end
	for player, info in pairs(ActivePainters) do
		if isElement(player) and tonumber(info.areaId) == areaId and info.mode == "paint" then
			return player
		end
	end
	for player, pend in pairs(PendingSprayByPlayer) do
		if isElement(player) and tonumber(pend.areaId) == areaId and pend.mode == "paint" then
			return player
		end
	end
	local claim = PendingClaimByArea and PendingClaimByArea[areaId]
	if claim and isElement(claim.player) then
		local pend = PendingSprayByPlayer[claim.player]
		if pend and pend.mode == "paint" then
			return claim.player
		end
	end
	return nil
end

local function canInterruptPainter(painter, graffitiPos, cleaner)
	if not isElement(painter) then
		return true -- no hay pintor activo
	end
	if isPedDead(painter) then
		return true
	end
	local px, py, pz = getElementPosition(painter)
	local ref = graffitiPos
	if (not ref or not ref.x) then
		local pend = PendingSprayByPlayer[painter]
		if pend and pend.wall and pend.wall.x then
			ref = pend.wall
		end
	end
	-- >5m de la pared del graffiti
	if ref and ref.x then
		local distWall = getDistanceBetweenPoints3D(px, py, pz, ref.x, ref.y, ref.z)
		if distWall > INTERRUPT_PAINTER_DIST then
			return true
		end
	end
	-- >5m de quien quiere interrumpir (pintor se alejo del spot)
	if cleaner and isElement(cleaner) then
		local cx, cy, cz = getElementPosition(cleaner)
		local distCleaner = getDistanceBetweenPoints3D(px, py, pz, cx, cy, cz)
		if distCleaner > INTERRUPT_PAINTER_DIST then
			return true
		end
	end
	-- sin referencia de pared: permitir (AFK / estado raro)
	if not ref or not ref.x then
		return true
	end
	return false
end

local function hasActiveIncompletePaint(areaId)
	areaId = tonumber(areaId)
	if not areaId then
		return false
	end
	if IncompleteByArea[areaId] then
		return true
	end
	for player, info in pairs(ActivePainters) do
		if isElement(player) and tonumber(info.areaId) == areaId and info.mode == "paint" then
			return true
		end
	end
	for player, pend in pairs(PendingSprayByPlayer) do
		if isElement(player) and tonumber(pend.areaId) == areaId and pend.mode == "paint" and pend.wall then
			return true
		end
	end
	return false
end

local function getTargetFactionId(areaId, target)
	areaId = tonumber(areaId)
	local fac = target and tonumber(target.factionId)
	if fac and fac ~= 0 then
		return fac
	end
	local g = GraffitiByArea[areaId]
	fac = g and tonumber(g.factionId)
	if fac and fac ~= 0 then
		return fac
	end
	local inc = IncompleteByArea[areaId]
	fac = inc and tonumber(inc.factionId)
	if fac and fac ~= 0 then
		return fac
	end
	local claim = PendingClaimByArea and PendingClaimByArea[areaId]
	fac = claim and (tonumber(claim.faction_id) or tonumber(claim.factionId))
	if fac and fac ~= 0 then
		return fac
	end
	local painter = getActivePainterPlayer(areaId)
	if painter then
		fac = tonumber(getPlayerFactionId(painter))
		if fac and fac ~= 0 then
			return fac
		end
	end
	return getAreaOwnerFaction(areaId) or 0
end

local function canPlayerCleanArea(player, areaId)
	areaId = tonumber(areaId)
	if not areaId or not isElement(player) then
		return false
	end
	local myFac = tonumber(getPlayerFactionId(player))
	if not myFac then
		return false
	end
	local target = getGraffitiTarget(areaId)
	if not target then
		return false
	end
	-- quien esta pintando NO puede borrar su propio progreso
	local pend = PendingSprayByPlayer[player]
	if pend and tonumber(pend.areaId) == areaId and pend.mode == "paint" then
		return false
	end
	-- solo graffiti / pintura de OTRA faccion (misma fac: no mostrar LIMPIAR)
	local targetFac = getTargetFactionId(areaId, target)
	if targetFac ~= 0 and myFac == targetFac then
		return false
	end
	local owner = getAreaOwnerFaction(areaId)
	if (not targetFac or targetFac == 0) and owner ~= 0 and myFac == owner then
		return false
	end
	-- quien ya esta en erase por conquista no usa el boton enemigo (usa spray erase)
	if pend and tonumber(pend.areaId) == areaId and pend.mode == "erase" and not pend.enemyClean then
		return false
	end
	local isIncomplete = target.incomplete or hasActiveIncompletePaint(areaId)
	-- pintura incompleta enemiga: solo si pintor muerto o >5m
	if isIncomplete then
		local painter = getActivePainterPlayer(areaId)
		if painter == player then
			return false
		end
		if painter and not canInterruptPainter(painter, target, player) then
			return false
		end
	end
	local px, py, pz = getElementPosition(player)
	local dist = getDistanceBetweenPoints3D(px, py, pz, target.x, target.y, target.z)
	return dist <= (getMaxDist() + 8)
end

local function ensureGraffitiTable()
	local connection = GetConnection and GetConnection()
	if not connection then
		return false
	end
	dbExec(
		connection,
		[[CREATE TABLE IF NOT EXISTS `ConquestGraffiti` (
			`area_id` INTEGER PRIMARY KEY,
			`text` TEXT NOT NULL,
			`r` INTEGER NOT NULL,
			`g` INTEGER NOT NULL,
			`b` INTEGER NOT NULL,
			`x` REAL NOT NULL,
			`y` REAL NOT NULL,
			`z` REAL NOT NULL,
			`nx` REAL NOT NULL,
			`ny` REAL NOT NULL,
			`nz` REAL NOT NULL,
			`rot` REAL DEFAULT 0,
			`scale` REAL DEFAULT 1,
			`faction_id` INTEGER DEFAULT 0
		)]]
	)
	-- Migraciones solo si la columna no existe (evita spam "duplicate column name")
	local function ensureColumn(col, ddl)
		local qh = dbQuery(connection, "PRAGMA table_info(`ConquestGraffiti`)")
		if not qh then
			return
		end
		local rows = dbPoll(qh, -1) or {}
		for _, row in ipairs(rows) do
			if tostring(row.name or "") == col then
				return
			end
		end
		dbExec(connection, ddl)
	end
	ensureColumn("rot", "ALTER TABLE `ConquestGraffiti` ADD COLUMN `rot` REAL DEFAULT 0")
	ensureColumn("scale", "ALTER TABLE `ConquestGraffiti` ADD COLUMN `scale` REAL DEFAULT 1")
	ensureColumn("faction_id", "ALTER TABLE `ConquestGraffiti` ADD COLUMN `faction_id` INTEGER DEFAULT 0")
	return true
end

local function loadGraffitiFromDB()
	GraffitiByArea = {}
	local connection = GetConnection and GetConnection()
	if not connection then
		return
	end
	local qh = dbQuery(connection, "SELECT * FROM `ConquestGraffiti`")
	if not qh then
		return
	end
	local rows = dbPoll(qh, -1) or {}
	for _, row in ipairs(rows) do
		local id = tonumber(row.area_id)
		if id then
			GraffitiByArea[id] = {
				id = id,
				text = tostring(row.text or ""),
				r = tonumber(row.r) or 255,
				g = tonumber(row.g) or 255,
				b = tonumber(row.b) or 255,
				x = tonumber(row.x) or 0,
				y = tonumber(row.y) or 0,
				z = tonumber(row.z) or 0,
				nx = tonumber(row.nx) or 0,
				ny = tonumber(row.ny) or 0,
				nz = tonumber(row.nz) or 1,
				rot = tonumber(row.rot) or 0,
				scale = tonumber(row.scale) or 1,
				factionId = tonumber(row.faction_id) or 0,
			}
		end
	end
end

function GetGraffitiList()
	local list = {}
	for id, g in pairs(GraffitiByArea) do
		id = tonumber(id)
		if g and id then
			local owner = getAreaOwnerFaction(id)
			local fac = tonumber(g.factionId) or 0
			g.ownerFactionId = owner
			if owner == 0 or fac == 0 or fac == owner then
				list[#list + 1] = g
			end
		end
	end
	for id, g in pairs(IncompleteByArea) do
		id = tonumber(id)
		if g and id and not GraffitiByArea[id] then
			g.ownerFactionId = getAreaOwnerFaction(id)
			list[#list + 1] = g
		end
	end
	return list
end

function GetZonePinList()
	local list = {}
	local seen = {}
	for _, g in ipairs(GetGraffitiList()) do
		local id = tonumber(g.id)
		if id and g.x and not seen[id] then
			seen[id] = true
			list[#list + 1] = {
				id = id,
				x = tonumber(g.x), y = tonumber(g.y), z = tonumber(g.z),
				nx = tonumber(g.nx) or 0, ny = tonumber(g.ny) or 0, nz = tonumber(g.nz) or 0,
			}
		end
	end
	return list
end

function SyncZonePinsToPlayer(player)
	if isElement(player) then
		triggerClientEvent(player, "crp_conquistas->syncZonePins", resourceRoot, GetZonePinList())
	end
end

function SyncZonePinsToAll()
	local list = GetZonePinList()
	for _, p in ipairs(getElementsByType("player")) do
		if isElement(p) then
			triggerClientEvent(p, "crp_conquistas->syncZonePins", resourceRoot, list)
		end
	end
end

function SyncGraffitiToPlayer(player)
	if isElement(player) then
		triggerClientEvent(player, "crp_conquistas->syncGraffitis", resourceRoot, GetGraffitiList())
		triggerClientEvent(player, "crp_conquistas->spraySettings", resourceRoot, GetSprayClientSettings())
		SyncZonePinsToPlayer(player)
	end
end

function SyncGraffitiToAll()
	local list = GetGraffitiList()
	local cfg = GetSprayClientSettings()
	local pins = GetZonePinList()
	for _, p in ipairs(getElementsByType("player")) do
		if isElement(p) then
			triggerClientEvent(p, "crp_conquistas->syncGraffitis", resourceRoot, list)
			triggerClientEvent(p, "crp_conquistas->spraySettings", resourceRoot, cfg)
			triggerClientEvent(p, "crp_conquistas->syncZonePins", resourceRoot, pins)
		end
	end
end

local function broadcastRemoveGraffiti(areaId)
	areaId = tonumber(areaId)
	if not areaId then
		return
	end
	for _, p in ipairs(getElementsByType("player")) do
		if isElement(p) then
			triggerClientEvent(p, "crp_conquistas->removeGraffiti", resourceRoot, areaId)
		end
	end
end

local function purgeMismatchedGraffiti()
	local connection = GetConnection and GetConnection()
	local removed = {}
	for id, g in pairs(GraffitiByArea) do
		id = tonumber(id)
		local owner = getAreaOwnerFaction(id)
		local fac = tonumber(g and g.factionId) or 0
		if id and owner ~= 0 and fac ~= 0 and fac ~= owner then
			GraffitiByArea[id] = nil
			removed[#removed + 1] = id
			if connection then
				dbExec(connection, "DELETE FROM `ConquestGraffiti` WHERE `area_id`=?", id)
			end
		elseif id and g and owner ~= 0 and fac == 0 then
			g.factionId = owner
			g.ownerFactionId = owner
		end
	end
	for i = 1, #removed do
		broadcastRemoveGraffiti(removed[i])
	end
	return #removed
end

local function broadcastUpsertGraffiti(data)
	if type(data) ~= "table" then
		return
	end
	-- copiar tabla plana para evitar rarezas de serializacion
	local payload = {
		id = tonumber(data.id),
		text = tostring(data.text or ""),
		r = tonumber(data.r) or 255,
		g = tonumber(data.g) or 255,
		b = tonumber(data.b) or 255,
		x = tonumber(data.x) or 0,
		y = tonumber(data.y) or 0,
		z = tonumber(data.z) or 0,
		nx = tonumber(data.nx) or 0,
		ny = tonumber(data.ny) or 0,
		nz = tonumber(data.nz) or 1,
		rot = tonumber(data.rot) or 0,
		scale = tonumber(data.scale) or 1,
		factionId = tonumber(data.factionId) or 0,
		ownerFactionId = tonumber(data.ownerFactionId) or getAreaOwnerFaction(tonumber(data.id)) or 0,
		progress = tonumber(data.progress) or (data.incomplete and 0 or 1),
		incomplete = data.incomplete and true or false,
		erasing = data.erasing and true or false,
		forceRebuild = data.forceRebuild and true or false,
	}
	for _, p in ipairs(getElementsByType("player")) do
		if isElement(p) then
			triggerClientEvent(p, "crp_conquistas->upsertGraffiti", resourceRoot, payload)
		end
	end
end

EraseFactionWarnTick = EraseFactionWarnTick or {} -- [areaId] = lastTick

local function getGraffitiOwnerFactionId(areaId)
	areaId = tonumber(areaId)
	if not areaId then
		return 0
	end
	local g = GraffitiByArea[areaId] or IncompleteByArea[areaId]
	local fac = g and tonumber(g.factionId)
	if fac and fac ~= 0 then
		return fac
	end
	local claim = PendingClaimByArea and PendingClaimByArea[areaId]
	if claim then
		fac = tonumber(claim.faction_id) or tonumber(claim.factionId)
		if fac and fac ~= 0 then
			return fac
		end
	end
	local painter = getActivePainterPlayer(areaId)
	if painter then
		fac = tonumber(getPlayerFactionId(painter))
		if fac and fac ~= 0 then
			return fac
		end
	end
	return getAreaOwnerFaction(areaId) or 0
end

local function notifyFactionPlayers(factionId, message, exceptPlayer)
	factionId = tonumber(factionId)
	if not factionId or factionId == 0 or not message then
		return
	end
	for _, p in ipairs(getElementsByType("player")) do
		if isElement(p) and p ~= exceptPlayer then
			local inFac = false
			pcall(function()
				inFac = exports.factions:isPlayerInFaction(p, factionId) and true or false
			end)
			if inFac then
				outputChatBox(message, p, 255, 255, 255, true)
			end
		end
	end
end

local function notifyOwnersBeingErased(areaId, remainPct, cleaner)
	areaId = tonumber(areaId)
	remainPct = math.floor(math.max(0, math.min(100, remainPct or 0)))
	local msg = "#FF6B6B[Conquistas] #FFFFFF¡Estan borrando el graffiti de tu faccion! Queda ~" .. tostring(remainPct) .. "% visible."
	local now = getTickCount()
	local last = EraseFactionWarnTick[areaId] or 0
	if (now - last) < 2500 then
		return
	end
	EraseFactionWarnTick[areaId] = now

	local claimed = {}
	for p, pend in pairs(PendingSprayByPlayer) do
		if isElement(p) and p ~= cleaner and pend and tonumber(pend.areaId) == areaId then
			outputChatBox(msg, p, 255, 255, 255, true)
			claimed[p] = true
		end
	end
	local claim = PendingClaimByArea and PendingClaimByArea[areaId]
	if claim and isElement(claim.player) and claim.player ~= cleaner and not claimed[claim.player] then
		outputChatBox(msg, claim.player, 255, 255, 255, true)
		claimed[claim.player] = true
	end
	-- avisar a TODOS los miembros conectados de la faccion dueña / que pintaba
	local ownerFac = getGraffitiOwnerFactionId(areaId)
	local cleanerFac = cleaner and tonumber(getPlayerFactionId(cleaner)) or 0
	if ownerFac ~= 0 and ownerFac ~= cleanerFac then
		for _, p in ipairs(getElementsByType("player")) do
			if isElement(p) and p ~= cleaner and not claimed[p] then
				local inFac = false
				pcall(function()
					inFac = exports.factions:isPlayerInFaction(p, ownerFac) and true or false
				end)
				if inFac then
					outputChatBox(msg, p, 255, 255, 255, true)
				end
			end
		end
	end
end

local function notifyFactionCleanStarted(areaId, cleaner)
	areaId = tonumber(areaId)
	if not areaId then
		return
	end
	local ownerFac = getGraffitiOwnerFactionId(areaId)
	local cleanerFac = cleaner and tonumber(getPlayerFactionId(cleaner)) or 0
	if ownerFac == 0 or ownerFac == cleanerFac then
		return
	end
	local zone = "?"
	pcall(function()
		local target = getGraffitiTarget(areaId)
		if target and target.x then
			zone = getZoneName(target.x, target.y, target.z, false) or zone
		end
	end)
	local cleanerName = isElement(cleaner) and (getPlayerName(cleaner):gsub("#%x%x%x%x%x%x", "") or "?") or "?"
	local msg = "#FF6B6B[Conquistas] #FFFFFF¡" .. cleanerName .. " esta limpiando el graffiti de tu faccion en " .. tostring(zone) .. "!"
	notifyFactionPlayers(ownerFac, msg, cleaner)
end

-- Mientras borran: graffiti se desvanece + baja progreso de quien pintaba
local function applyEraseVisual(areaId, eraseProgress, cleaner)
	areaId = tonumber(areaId)
	eraseProgress = math.max(0, math.min(1, tonumber(eraseProgress) or 0))
	local remain = 1 - eraseProgress
	local src = GraffitiByArea[areaId] or IncompleteByArea[areaId]
	if not src then
		return
	end
	local fade = {
		id = areaId,
		text = tostring(src.text or "FAC"),
		r = tonumber(src.r) or 255,
		g = tonumber(src.g) or 255,
		b = tonumber(src.b) or 255,
		x = tonumber(src.x) or 0,
		y = tonumber(src.y) or 0,
		z = tonumber(src.z) or 0,
		nx = tonumber(src.nx) or 0,
		ny = tonumber(src.ny) or 0,
		nz = tonumber(src.nz) or 1,
		rot = tonumber(src.rot) or 0,
		scale = tonumber(src.scale) or 1,
		factionId = tonumber(src.factionId) or 0,
		incomplete = true,
		erasing = true,
		progress = remain,
	}
	-- si era pintura incompleta, reflejar progreso bajando
	if IncompleteByArea[areaId] then
		IncompleteByArea[areaId].progress = remain
		IncompleteByArea[areaId].erasing = true
	end
	broadcastUpsertGraffiti(fade)

	for p, pend in pairs(PendingSprayByPlayer) do
		if isElement(p) and p ~= cleaner and pend and tonumber(pend.areaId) == areaId and pend.mode == "paint" then
			pend.progress = remain
			triggerClientEvent(p, "crp_conquistas->sprayProgress", resourceRoot, remain, "paint")
		end
	end
	notifyOwnersBeingErased(areaId, remain * 100, cleaner)
end

publishIncompleteGraffiti = function(areaId, pending)
	if pending then
		local t = tostring(pending.text or "")
		if t == "" or t == "LIMPIAR" then
			local facId = tonumber(pending.factionId)
			local facName = "Faccion"
			pcall(function()
				if facId then
					facName = exports.factions:getFactionName(facId) or facName
				end
			end)
			pending.text = facName
		end
	end
	local data = setIncompleteGraffiti(areaId, pending)
	if not data then
		return
	end
	data.erasing = false
	data.incomplete = true
	data.forceRebuild = true
	cancelRemoveSyncTimer(areaId)
	-- quitar resto viejo y poner nombre nuevo
	broadcastRemoveGraffiti(areaId)
	broadcastUpsertGraffiti(data)
	IncompleteByArea[areaId] = data
	return data
end

local function registerInteraction(areaId, factionId, mode, progress)
	areaId = tonumber(areaId)
	factionId = tonumber(factionId)
	if not areaId or not factionId then
		return
	end
	if not AreaInteractions[areaId] then
		AreaInteractions[areaId] = {}
	end
	local facName = "Fac " .. tostring(factionId)
	pcall(function()
		facName = exports.factions:getFactionName(factionId) or facName
	end)
	local prev = AreaInteractions[areaId][factionId]
	-- si ya limpia, no bajar a solo pintar; erase tiene prioridad visual
	local keepMode = mode
	if prev and prev.mode == "erase" and mode == "paint" and (getTickCount() - (prev.lastTick or 0)) < 5000 then
		keepMode = "erase"
	end
	AreaInteractions[areaId][factionId] = {
		name = facName,
		mode = keepMode,
		progress = math.max(tonumber(progress) or 0, (prev and tonumber(prev.progress)) or 0),
		lastTick = getTickCount(),
	}
end

local function collectInteractions(areaId)
	local now = getTickCount()
	local list = {}
	local bag = AreaInteractions[areaId]
	if not bag then
		return list
	end
	for fid, info in pairs(bag) do
		if now - (info.lastTick or 0) > INTERACTION_TTL then
			bag[fid] = nil
		else
			list[#list + 1] = {
				name = info.name,
				factionId = fid,
				mode = info.mode,
				progress = tonumber(info.progress) or 0,
				-- pintar = alpha bajo; limpiar = alpha alto
				alpha = info.mode == "erase" and 230 or 120,
			}
		end
	end
	table.sort(list, function(a, b)
		if a.mode == b.mode then
			return (a.progress or 0) > (b.progress or 0)
		end
		-- limpiar primero
		return a.mode == "erase" and b.mode ~= "erase"
	end)
	return list
end

function GetSprayClientSettings()
	return {
		holdTime = tonumber(settings.spray_hold_time) or 8,
		eraseTime = tonumber(settings.spray_erase_time) or 6,
		cleanWait = getCleanWaitTime(),
		maxDist = getMaxDist(),
		scaleMin = tonumber(settings.graffiti_scale_min) or 0.6,
		scaleMax = tonumber(settings.graffiti_scale_max) or 2.5,
		pinDist = tonumber(settings.graffiti_pin_distance) or 10,
		allowedWeapons = settings.allowed_zone_weapons or { 0, 3, 4, 5, 6, 41 },
	}
end

local function pendingPayload(pending)
	local g = GraffitiByArea[pending.areaId] or IncompleteByArea[pending.areaId]
	local target = nil
	if g then
		target = {
			x = g.x, y = g.y, z = g.z,
			nx = g.nx, ny = g.ny, nz = g.nz,
			text = g.text,
			rot = g.rot, scale = g.scale,
		}
	elseif pending.wall then
		target = {
			x = pending.wall.x, y = pending.wall.y, z = pending.wall.z,
			nx = pending.wall.nx, ny = pending.wall.ny, nz = pending.wall.nz,
			text = pending.text,
			rot = pending.rot, scale = pending.scale,
		}
	elseif pending._eraseSnapshot then
		local s = pending._eraseSnapshot
		target = {
			x = s.x, y = s.y, z = s.z,
			nx = s.nx, ny = s.ny, nz = s.nz,
			text = pending.text,
			rot = s.rot, scale = s.scale,
		}
	end
	local col = pending.color or { 255, 180, 40 }
	return {
		areaId = pending.areaId,
		text = pending.text,
		r = tonumber(col[1] or col.r) or 255,
		g = tonumber(col[2] or col.g) or 180,
		b = tonumber(col[3] or col.b) or 40,
		factionId = pending.factionId,
		mode = pending.mode or "paint",
		progress = tonumber(pending.progress) or 0,
		wall = pending.wall,
		rot = pending.rot or 0,
		scale = pending.scale or 1,
		holdTime = getHoldTime(pending.mode or "paint"),
		maxDist = getMaxDist(),
		target = target,
		enemyClean = pending.enemyClean and true or false,
	}
end

function BroadcastAreaThreat(areaId)
	areaId = tonumber(areaId)
	if not areaId or not AreasById or not AreasById[areaId] then
		return
	end
	local area_data = AreasById[areaId]
	local col = area_data.element and area_data.element.area_collision
	if not isElement(col) then
		return
	end
	local g = GraffitiByArea[areaId]
	local painters = {}
	local bestProgress = 0
	local bestMode = nil
	local targetX, targetY, targetZ = g and g.x, g and g.y, g and g.z

	local function pushPainter(player, factionId, mode, progress, x, y, z)
		local px, py, pz = getElementPosition(player)
		local tx, ty, tz = x or targetX or px, y or targetY or py, z or targetZ or pz
		if not targetX then
			targetX, targetY, targetZ = tx, ty, tz
		end
		local facName = "?"
		pcall(function()
			facName = exports.factions:getFactionName(factionId) or ("Fac " .. tostring(factionId))
		end)
		local prog = tonumber(progress) or 0
		if prog > bestProgress then
			bestProgress = prog
			bestMode = mode
		end
		painters[#painters + 1] = {
			name = getPlayerName(player):gsub("#%x%x%x%x%x%x", "") or "?",
			factionId = factionId,
			factionName = facName,
			mode = mode,
			progress = prog,
			alpha = mode == "erase" and 230 or 120,
			dist = getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz),
			x = tx, y = ty, z = tz,
		}
		registerInteraction(areaId, factionId, mode, prog)
	end

	for player, info in pairs(ActivePainters) do
		if isElement(player) and tonumber(info.areaId) == areaId then
			pushPainter(player, info.factionId, info.mode, info.progress, info.x, info.y, info.z)
		elseif not isElement(player) then
			ActivePainters[player] = nil
		end
	end

	for player, pending in pairs(PendingSprayByPlayer) do
		if isElement(player) and tonumber(pending.areaId) == areaId then
			local already = false
			local pname = getPlayerName(player):gsub("#%x%x%x%x%x%x", "") or "?"
			for _, p in ipairs(painters) do
				if p.name == pname then
					already = true
					break
				end
			end
			if not already then
				local w = pending.wall
				if not w and pending.mode == "erase" then
					w = GraffitiByArea[areaId]
				end
				pushPainter(
					player,
					pending.factionId,
					pending.mode,
					pending.progress,
					w and w.x,
					w and w.y,
					w and w.z
				)
			end
		end
	end

	local factions = collectInteractions(areaId)
	local claim = PendingClaimByArea and PendingClaimByArea[areaId]
	local target = getGraffitiTarget(areaId)
	if target and not targetX then
		targetX, targetY, targetZ = target.x, target.y, target.z
	end
	local incompleteActive = hasActiveIncompletePaint(areaId) or (target and target.incomplete)
	local graffitiPayload = nil
	if incompleteActive and target then
		graffitiPayload = {
			x = target.x, y = target.y, z = target.z,
			nx = target.nx, ny = target.ny, nz = target.nz,
			text = target.text or "",
			r = target.r or 255, g = target.g or 200, b = target.b or 70,
			rot = target.rot or 0,
			scale = target.scale or 1,
			progress = tonumber(target.progress) or bestProgress,
			factionId = target.factionId,
			incomplete = true,
		}
	elseif g then
		graffitiPayload = { x = g.x, y = g.y, z = g.z, text = g.text, r = g.r, g = g.g, b = g.b, factionId = g.factionId, incomplete = false }
	elseif target then
		graffitiPayload = {
			x = target.x, y = target.y, z = target.z,
			nx = target.nx, ny = target.ny, nz = target.nz,
			text = target.text or "",
			r = target.r or 255, g = target.g or 200, b = target.b or 70,
			rot = target.rot or 0,
			scale = target.scale or 1,
			progress = tonumber(target.progress) or bestProgress,
			factionId = target.factionId,
			incomplete = target.incomplete and true or false,
		}
	elseif targetX then
		-- sin texto "En progreso": solo ubicacion para el HUD
		graffitiPayload = { x = targetX, y = targetY, z = targetZ, text = "", incomplete = true }
	end
	if incompleteActive and graffitiPayload then
		graffitiPayload.incomplete = true
		if bestProgress > 0 then
			graffitiPayload.progress = math.max(tonumber(graffitiPayload.progress) or 0, bestProgress)
		end
	end

	local basePayload = {
		areaId = areaId,
		graffiti = graffitiPayload,
		painters = painters,
		factions = factions,
		progress = bestProgress,
		mode = bestMode,
		pendingClaim = claim and true or false,
		ownerFaction = tonumber(area_data.faction_id) or 0,
		cleanWait = getCleanWaitTime(),
		eraseTime = getHoldTime("erase"),
		incomplete = incompleteActive and true or false,
	}
	for _, p in ipairs(getElementsWithinColShape(col, "player")) do
		local payload = {}
		for k, v in pairs(basePayload) do
			payload[k] = v
		end
		payload.canClean = canPlayerCleanArea(p, areaId)
		-- info para HUD: distancia del pintor activo (a la pared y a ti)
		local painter = getActivePainterPlayer(areaId)
		if painter and isElement(painter) then
			local ppx, ppy, ppz = getElementPosition(painter)
			local gx = targetX or (graffitiPayload and graffitiPayload.x)
			local gy = targetY or (graffitiPayload and graffitiPayload.y)
			local gz = targetZ or (graffitiPayload and graffitiPayload.z)
			if gx then
				payload.painterDist = getDistanceBetweenPoints3D(ppx, ppy, ppz, gx, gy, gz)
			end
			local cx, cy, cz = getElementPosition(p)
			payload.painterDistToYou = getDistanceBetweenPoints3D(ppx, ppy, ppz, cx, cy, cz)
			payload.painterDead = isPedDead(painter)
			payload.painterName = getPlayerName(painter):gsub("#%x%x%x%x%x%x", "") or "?"
			payload.interruptReady = canInterruptPainter(painter, target or graffitiPayload, p)
		elseif incompleteActive then
			-- pintor desconectado / sin sesión: se puede interrumpir
			payload.interruptReady = true
			payload.painterDead = true
		end
		local cw = CleanWaitByPlayer[p]
		if cw and tonumber(cw.areaId) == areaId then
			payload.cleanWaitEndsAt = cw.endsAt
		end
		triggerClientEvent(p, "crp_conquistas->threatHUD", resourceRoot, payload)
	end
end

function SaveAreaGraffiti(areaId, text, color, wall, factionId)
	areaId = tonumber(areaId)
	local w = copyWall(wall)
	if not areaId or not w then
		outputDebugString("[crp_conquistas] SaveAreaGraffiti: pared invalida area=" .. tostring(areaId), 2)
		return false
	end
	local r = tonumber(color and (color[1] or color.r)) or 255
	local g = tonumber(color and (color[2] or color.g)) or 180
	local b = tonumber(color and (color[3] or color.b)) or 40
	local rot = tonumber(wall and wall.rot) or 0
	local scale = tonumber(wall and wall.scale) or (settings and settings.graffiti_scale_default) or 1
	local minS = (settings and tonumber(settings.graffiti_scale_min)) or 0.6
	local maxS = (settings and tonumber(settings.graffiti_scale_max)) or 2.5
	scale = math.max(minS, math.min(maxS, scale))
	factionId = tonumber(factionId) or getAreaOwnerFaction(areaId) or 0
	clearIncompleteGraffiti(areaId)
	cancelRemoveSyncTimer(areaId)
	local data = {
		id = areaId,
		text = tostring(text or ""),
		r = r, g = g, b = b,
		x = w.x, y = w.y, z = w.z,
		nx = w.nx, ny = w.ny, nz = w.nz,
		rot = rot,
		scale = scale,
		factionId = factionId,
		incomplete = false,
		progress = 1,
	}
	GraffitiByArea[areaId] = data
	local connection = GetConnection and GetConnection()
	if connection then
		dbExec(
			connection,
			[[INSERT OR REPLACE INTO `ConquestGraffiti`
			(`area_id`,`text`,`r`,`g`,`b`,`x`,`y`,`z`,`nx`,`ny`,`nz`,`rot`,`scale`,`faction_id`)
			VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?)]],
			areaId, data.text, r, g, b, data.x, data.y, data.z, data.nx, data.ny, data.nz, rot, scale, factionId
		)
	end
	broadcastUpsertGraffiti(data)
	SyncGraffitiToAll()
	BroadcastAreaThreat(areaId)
	return true
end

local function cancelIncompletePaint(areaId, cleaner)
	areaId = tonumber(areaId)
	clearIncompleteGraffiti(areaId)
	-- Al terminar de limpiar: el que pintaba pierde progreso y vuelve a empezar (sigue con pending)
	for p, pend in pairs(PendingSprayByPlayer) do
		if pend and tonumber(pend.areaId) == areaId and pend.mode == "paint" and p ~= cleaner then
			pend.progress = 0
			pend.wall = nil
			pend._finishing = nil
			pend._lastIncSync = nil
			pend._eraseWarnTick = nil
			ActivePainters[p] = nil
			if isElement(p) then
				triggerClientEvent(p, "crp_conquistas->removeGraffiti", resourceRoot, areaId)
				triggerClientEvent(p, "crp_conquistas->setPendingSpray", resourceRoot, pendingPayload(pend))
				outputChatBox(
					"#FF6B6B[Conquistas] #FFFFFFTe borraron el graffiti. Coloca de nuevo y pinta (progreso reiniciado).",
					p, 255, 255, 255, true
				)
			end
		end
	end
	local claim = PendingClaimByArea and PendingClaimByArea[areaId]
	if claim and isElement(claim.player) and claim.player ~= cleaner then
		local stillPending = PendingSprayByPlayer[claim.player]
		if not stillPending or tonumber(stillPending.areaId) ~= areaId then
			outputChatBox(
				"#FF6B6B[Conquistas] #FFFFFFTe borraron el graffiti de la zona.",
				claim.player, 255, 255, 255, true
			)
		end
	end
end

function RemoveAreaGraffiti(areaId, cleaner)
	areaId = tonumber(areaId)
	if not areaId then
		return false
	end
	local ownerFac = getGraffitiOwnerFactionId(areaId)
	local cleanerFac = cleaner and tonumber(getPlayerFactionId(cleaner)) or 0
	cancelRemoveSyncTimer(areaId)
	GraffitiByArea[areaId] = nil
	clearIncompleteGraffiti(areaId)
	clearAreaPainters(areaId)
	local connection = GetConnection and GetConnection()
	if connection then
		dbExec(connection, "DELETE FROM `ConquestGraffiti` WHERE `area_id`=?", areaId)
	end
	cancelIncompletePaint(areaId, cleaner)
	-- Destruir YA para todos (2 veces: remove + sync vacio)
	broadcastRemoveGraffiti(areaId)
	SyncGraffitiToAll()
	broadcastRemoveGraffiti(areaId)
	if ownerFac ~= 0 and ownerFac ~= cleanerFac then
		local who = isElement(cleaner) and (getPlayerName(cleaner):gsub("#%x%x%x%x%x%x", "") or "?") or "Alguien"
		notifyFactionPlayers(
			ownerFac,
			"#FF6B6B[Conquistas] #FFFFFF" .. who .. " borro el graffiti de tu faccion en una zona.",
			cleaner
		)
	end
	EraseFactionWarnTick[areaId] = nil
	BroadcastAreaThreat(areaId)
	return true
end

function UpdateAreaGraffitiColor(areaId, r, g, b)
	areaId = tonumber(areaId)
	if not areaId then
		return false
	end
	local data = GraffitiByArea[areaId]
	if not data then
		return false
	end
	r = math.floor(math.max(0, math.min(255, tonumber(r) or 255)))
	g = math.floor(math.max(0, math.min(255, tonumber(g) or 255)))
	b = math.floor(math.max(0, math.min(255, tonumber(b) or 255)))
	data.r, data.g, data.b = r, g, b
	GraffitiByArea[areaId] = data
	local connection = GetConnection and GetConnection()
	if connection then
		dbExec(connection, "UPDATE `ConquestGraffiti` SET `r`=?, `g`=?, `b`=? WHERE `area_id`=?", r, g, b, areaId)
	end
	broadcastUpsertGraffiti(data)
	for player, pending in pairs(PendingSprayByPlayer) do
		if pending and tonumber(pending.areaId) == areaId and isElement(player) then
			pending.color = { r, g, b }
			triggerClientEvent(player, "crp_conquistas->setPendingSpray", resourceRoot, pendingPayload(pending))
		end
	end
	return true
end

function SetPlayerPendingSpray(player, areaId, text, color, factionId)
	if not isElement(player) then
		return
	end
	areaId = tonumber(areaId)
	local existing = GraffitiByArea[areaId] or IncompleteByArea[areaId]
	local mode = existing and "erase" or "paint"
	local eraseWall = nil
	local eraseRot, eraseScale = 0, tonumber(settings.graffiti_scale_default) or 1
	if mode == "erase" and existing then
		eraseWall = copyWall(existing)
		eraseRot = tonumber(existing.rot) or 0
		eraseScale = tonumber(existing.scale) or eraseScale
	end
	PendingSprayByPlayer[player] = {
		areaId = areaId,
		text = tostring(text or ""),
		color = color or { 255, 180, 40 },
		factionId = tonumber(factionId),
		mode = mode,
		progress = 0,
		wall = eraseWall, -- erase: ya apunta al graffiti enemigo
		rot = eraseRot,
		scale = eraseScale,
		_eraseSnapshot = eraseWall and {
			x = eraseWall.x, y = eraseWall.y, z = eraseWall.z,
			nx = eraseWall.nx, ny = eraseWall.ny, nz = eraseWall.nz,
			rot = eraseRot,
			scale = eraseScale,
		} or nil,
	}
	triggerClientEvent(player, "crp_conquistas->setPendingSpray", resourceRoot, pendingPayload(PendingSprayByPlayer[player]))
	if mode == "erase" then
		outputChatBox(
			"#FFD700[Conquistas] #FFFFFFHay graffiti enemigo. Primero #FF6B6Bborralo#FFFFFF manteniendo el spray, luego pinta el tuyo.",
			player,
			255,
			255,
			255,
			true
		)
		notifyFactionCleanStarted(areaId, player)
	end
	BroadcastAreaThreat(areaId)
end

local function getFactionPaintInfo(player, factionId)
	factionId = tonumber(factionId) or tonumber(getPlayerFactionId(player))
	if not factionId then
		return nil
	end
	local facName = "Faccion"
	pcall(function()
		facName = exports.factions:getFactionName(factionId) or facName
	end)
	local color = { 255, 180, 40 }
	pcall(function()
		if getFactionDisplayColor then
			color = getFactionDisplayColor(factionId) or color
		end
	end)
	return factionId, facName, color
end

-- Tras borrar: preparar pintura libre del nombre de la faccion (y claim para conquista)
local function beginPaintAfterErase(player, areaId, factionId)
	if not isElement(player) then
		return false
	end
	areaId = tonumber(areaId)
	local facId, facName, color = getFactionPaintInfo(player, factionId)
	if not areaId or not facId then
		return false
	end
	-- claim para que CompleteAreaConquestFromGraffiti funcione
	PendingClaimByArea = PendingClaimByArea or {}
	PendingClaimByArea[areaId] = {
		player = player,
		faction_id = facId,
		color = color,
		text = facName,
	}
	PendingSprayByPlayer[player] = {
		areaId = areaId,
		text = facName,
		color = color,
		factionId = facId,
		mode = "paint",
		progress = 0,
		wall = nil,
		rot = 0,
		scale = tonumber(settings.graffiti_scale_default) or 1,
		enemyClean = false,
		_finishing = nil,
		_lastIncSync = nil,
		_lastFullSync = nil,
		_eraseSnapshot = nil,
	}
	-- graffiti viejo fuera
	IncompleteByArea[areaId] = nil
	GraffitiByArea[areaId] = nil
	broadcastRemoveGraffiti(areaId)
	SyncGraffitiToAll()
	broadcastRemoveGraffiti(areaId)
	triggerClientEvent(player, "crp_conquistas->removeGraffiti", resourceRoot, areaId)
	triggerClientEvent(player, "crp_conquistas->setPendingSpray", resourceRoot, pendingPayload(PendingSprayByPlayer[player]))
	pcall(function()
		if exports.items and exports.items.give then
			exports.items:give(player, 29, "41", "Spray", 100)
		end
	end)
	outputChatBox(
		"#00FF88[Conquistas] #FFFFFFGraffiti borrado. Coloca el nombre de #FFFFFF" .. tostring(facName) .. "#00FF88 en la pared y mantén el spray para conquistar.",
		player, 255, 255, 255, true
	)
	BroadcastAreaThreat(areaId)
	return true
end

local function clearPainter(player)
	local info = ActivePainters[player]
	ActivePainters[player] = nil
	if info then
		BroadcastAreaThreat(info.areaId)
	end
end

addEventHandler("onResourceStart", resourceRoot, function()
	setTimer(function()
		ensureGraffitiTable()
		loadGraffitiFromDB()
		purgeMismatchedGraffiti()
		SyncGraffitiToAll()
	end, 1800, 1)
end)

addEvent("crp_conquistas->requestGraffitiSync", true)
addEventHandler("crp_conquistas->requestGraffitiSync", resourceRoot, function()
	SyncGraffitiToPlayer(client)
	local pending = PendingSprayByPlayer[client]
	if pending then
		triggerClientEvent(client, "crp_conquistas->setPendingSpray", resourceRoot, pendingPayload(pending))
	end
end)

local function trySyncOnLogin(player)
	if not isElement(player) then
		return
	end
	setTimer(function(p)
		if isElement(p) then
			SyncGraffitiToPlayer(p)
		end
	end, 1500, 1, player)
	setTimer(function(p)
		if isElement(p) then
			SyncGraffitiToPlayer(p)
		end
	end, 5000, 1, player)
end

addEventHandler("onPlayerJoin", root, function()
	trySyncOnLogin(source)
end)

-- Varios gamemodes marcan login distinto; cubrir los mas comunes
addEventHandler("onElementDataChange", root, function(dataName, oldValue)
	if dataName ~= "loggedin" and dataName ~= "account:loggedin" and dataName ~= "jugador:logueado" then
		return
	end
	if getElementType(source) ~= "player" then
		return
	end
	local v = getElementData(source, dataName)
	if v and v ~= oldValue and v ~= false and v ~= 0 then
		trySyncOnLogin(source)
	end
end)

addEvent("onPlayerLogin")
addEventHandler("onPlayerLogin", root, function()
	trySyncOnLogin(source)
end)

addEvent("accounts:character:spawn", true)
addEventHandler("accounts:character:spawn", root, function()
	trySyncOnLogin(client or source)
end)

addEvent("onCharacterLogin", true)
addEventHandler("onCharacterLogin", root, function()
	trySyncOnLogin(client or source)
end)

-- Cliente confirma pared / empieza a pintar o borrar
addEvent("crp_conquistas->lockSprayTarget", true)
addEventHandler("crp_conquistas->lockSprayTarget", resourceRoot, function(x, y, z, nx, ny, nz, rot, scale)
	local player = client
	local pending = PendingSprayByPlayer[player]
	if not pending then
		return
	end
	if pending.mode == "erase" then
		local g = GraffitiByArea[pending.areaId] or IncompleteByArea[pending.areaId]
		if not g then
			g = getGraffitiTarget(pending.areaId)
		end
		if g then
			pending.wall = {
				x = g.x, y = g.y, z = g.z,
				nx = g.nx or 0, ny = g.ny or 0, nz = g.nz or 1,
			}
		elseif pending.enemyClean then
			if not pending.wall then
				return
			end
		else
			pending.mode = "paint"
			pending.progress = 0
			pending.wall = nil
		end
	else
		x, y, z = tonumber(x), tonumber(y), tonumber(z)
		if not x then
			return
		end
		local px, py, pz = getElementPosition(player)
		if getDistanceBetweenPoints3D(px, py, pz, x, y, z) > getMaxDist() + 2 then
			outputChatBox("Acercate mas a la pared.", player, 255, 80, 80)
			return
		end
		local nlen = math.sqrt((tonumber(nx) or 0)^2 + (tonumber(ny) or 0)^2 + (tonumber(nz) or 0)^2)
		if nlen > 0.01 and math.abs((tonumber(nz) or 0) / nlen) >= 0.62 then
			outputChatBox("Solo puedes graffitear en paredes, no en el piso.", player, 255, 80, 80)
			return
		end
		local w = copyWall({
			x = x, y = y, z = z,
			nx = tonumber(nx) or 0,
			ny = tonumber(ny) or 0,
			nz = tonumber(nz) or 1,
		})
		if not w then
			outputChatBox("Posicion de pared invalida. Intenta de nuevo.", player, 255, 80, 80)
			return
		end
		pending.wall = w
		pending.rot = tonumber(rot) or 0
		pending.scale = tonumber(scale) or 1
		pending._finishing = nil
		registerInteraction(pending.areaId, pending.factionId, "paint", tonumber(pending.progress) or 0)
		publishIncompleteGraffiti(pending.areaId, pending)
	end
	if pending.mode == "erase" then
		registerInteraction(pending.areaId, pending.factionId, "erase", tonumber(pending.progress) or 0)
	end
	triggerClientEvent(player, "crp_conquistas->setPendingSpray", resourceRoot, pendingPayload(pending))
	BroadcastAreaThreat(pending.areaId)
end)

-- Progreso mientras mantiene spray (dt en ms)
addEvent("crp_conquistas->sprayHoldTick", true)
addEventHandler("crp_conquistas->sprayHoldTick", resourceRoot, function(dt)
	local player = client
	local pending = PendingSprayByPlayer[player]
	if not pending or not pending.wall or pending._finishing then
		return
	end
	dt = tonumber(dt) or 0
	if dt <= 0 or dt > 500 then
		return
	end
	if getPedWeapon(player) ~= 41 then
		return
	end
	local px, py, pz = getElementPosition(player)
	local dist = getDistanceBetweenPoints3D(px, py, pz, pending.wall.x, pending.wall.y, pending.wall.z)
	if dist > getMaxDist() then
		return
	end

	local need = getHoldTime(pending.mode) * 1000
	pending.progress = math.min(1, (tonumber(pending.progress) or 0) + (dt / need))

	-- si limpia pintura incompleta y el pintor volvio cerca vivo, cancelar
	if pending.mode == "erase" and pending.enemyClean then
		local painter = getActivePainterPlayer(pending.areaId)
		local target = getGraffitiTarget(pending.areaId)
		if painter and target and (target.incomplete or hasActiveIncompletePaint(pending.areaId)) then
			if not canInterruptPainter(painter, target, player) then
				pending.progress = 0
				pending._finishing = nil
				PendingSprayByPlayer[player] = nil
				clearPainter(player)
				triggerClientEvent(player, "crp_conquistas->clearPendingSpray", resourceRoot)
				outputChatBox("#FF6B6B[Conquistas] #FFFFFFLimpieza cancelada: el pintor volvio (vivo y <5m).", player, 255, 255, 255, true)
				BroadcastAreaThreat(pending.areaId)
				return
			end
		end
	end

	ActivePainters[player] = {
		areaId = pending.areaId,
		x = pending.wall.x,
		y = pending.wall.y,
		z = pending.wall.z,
		mode = pending.mode,
		factionId = pending.factionId,
		progress = pending.progress,
	}
	registerInteraction(pending.areaId, pending.factionId, pending.mode, pending.progress)
	if pending.mode == "paint" then
		-- asegurar nombre de faccion en incompleto
		if tostring(pending.text or "") == "" or tostring(pending.text) == "LIMPIAR" then
			local _, facName, color = getFactionPaintInfo(player, pending.factionId)
			if facName then pending.text = facName end
			if color then pending.color = color end
		end
		setIncompleteGraffiti(pending.areaId, pending)
		if not pending._lastIncSync or (getTickCount() - pending._lastIncSync) > 500 then
			pending._lastIncSync = getTickCount()
			local inc = IncompleteByArea[pending.areaId]
			if inc then
				inc.erasing = false
				inc.forceRebuild = not pending._paintedOnce
				pending._paintedOnce = true
				broadcastUpsertGraffiti(inc)
			end
		end
	elseif pending.mode == "erase" then
		-- desvanecer graffiti + bajar progreso del que pintaba
		if not pending._lastIncSync or (getTickCount() - pending._lastIncSync) > 200 then
			pending._lastIncSync = getTickCount()
			applyEraseVisual(pending.areaId, pending.progress, player)
		end
	end
	if not pending._lastThreat or (getTickCount() - pending._lastThreat) > 500 then
		pending._lastThreat = getTickCount()
		BroadcastAreaThreat(pending.areaId)
	end

	triggerClientEvent(player, "crp_conquistas->sprayProgress", resourceRoot, pending.progress, pending.mode)

	if pending.progress >= 1 then
		pending._finishing = true
		if pending.mode == "erase" then
			local areaId = pending.areaId
			local facId = tonumber(pending.factionId) or tonumber(getPlayerFactionId(player))
			pending.wall = nil
			RemoveAreaGraffiti(areaId, player)
			clearPainter(player)
			-- Siempre: tras borrar, pintar nombre de SU faccion y conquistar al terminar
			beginPaintAfterErase(player, areaId, facId)
		else
			local areaId = pending.areaId
			local wall = pending.wall
			local paintWall = copyWall(wall)
			if paintWall then
				paintWall.rot = pending.rot or 0
				paintWall.scale = pending.scale or 1
			end
			-- asegurar texto = nombre de faccion (nunca LIMPIAR)
			local facId, facName, color = getFactionPaintInfo(player, pending.factionId)
			if facName and facName ~= "" then
				pending.text = facName
			end
			if color then
				pending.color = color
			end
			if facId then
				pending.factionId = facId
			end
			pending.wall = nil
			local ok = paintWall and SaveAreaGraffiti(areaId, pending.text, pending.color, paintWall, pending.factionId)
			if ok then
				facId = tonumber(pending.factionId)
				-- asegurar claim antes de completar
				PendingClaimByArea = PendingClaimByArea or {}
				if not PendingClaimByArea[areaId] then
					PendingClaimByArea[areaId] = {
						player = player,
						faction_id = facId,
						color = pending.color,
						text = pending.text,
					}
				else
					PendingClaimByArea[areaId].faction_id = facId
					PendingClaimByArea[areaId].player = player
					PendingClaimByArea[areaId].text = pending.text
					PendingClaimByArea[areaId].color = pending.color
				end
				PendingSprayByPlayer[player] = nil
				CleanWaitByPlayer[player] = nil
				clearPainter(player)
				triggerClientEvent(player, "crp_conquistas->clearPendingSpray", resourceRoot)
				if GraffitiByArea[areaId] then
					GraffitiByArea[areaId].incomplete = false
					GraffitiByArea[areaId].erasing = false
					GraffitiByArea[areaId].progress = 1
					broadcastUpsertGraffiti(GraffitiByArea[areaId])
				end
				SyncGraffitiToAll()
				outputChatBox("#00FF88[Conquistas] #FFFFFFGraffiti de " .. tostring(pending.text) .. " estampado.", player, 255, 255, 255, true)
				local done = false
				if type(CompleteAreaConquestFromGraffiti) == "function" then
					done = CompleteAreaConquestFromGraffiti(player, areaId, facId)
				end
				if not done then
					outputChatBox("#FF6B6B[Conquistas] #FFFFFFGraffiti guardado pero la conquista no se aplico. Revisa la zona.", player, 255, 255, 255, true)
					outputDebugString("[crp_conquistas] CompleteAreaConquestFromGraffiti fallo area=" .. tostring(areaId) .. " fac=" .. tostring(facId), 2)
				end
				BroadcastAreaThreat(areaId)
			else
				pending._finishing = nil
				pending.wall = wall
				outputChatBox("#FF6B6B[Conquistas] #FFFFFFNo se pudo guardar el graffiti (posicion invalida). Coloca de nuevo.", player, 255, 255, 255, true)
			end
		end
	end
end)

addEvent("crp_conquistas->sprayPause", true)
addEventHandler("crp_conquistas->sprayPause", resourceRoot, function()
	local player = client
	local info = ActivePainters[player]
	local areaId = info and tonumber(info.areaId)
	clearPainter(player)
	if not areaId then
		local pend = PendingSprayByPlayer[player]
		areaId = pend and tonumber(pend.areaId)
	end
	if areaId then
		BroadcastAreaThreat(areaId)
	end
end)

-- Refrescar canClean mientras hay pintura incompleta (pintor se aleja/muere)
setTimer(function()
	local seen = {}
	for areaId, _ in pairs(IncompleteByArea) do
		areaId = tonumber(areaId)
		if areaId and not seen[areaId] then
			seen[areaId] = true
			BroadcastAreaThreat(areaId)
		end
	end
	for player, pend in pairs(PendingSprayByPlayer) do
		if pend and pend.mode == "paint" and pend.wall then
			local areaId = tonumber(pend.areaId)
			if areaId and not seen[areaId] then
				seen[areaId] = true
				BroadcastAreaThreat(areaId)
			end
		end
	end
end, 1500, 0)

-- Enemigo click LIMPIAR en la ubi del graffiti
addEvent("crp_conquistas->startEnemyClean", true)
addEventHandler("crp_conquistas->startEnemyClean", resourceRoot, function(areaId)
	local player = client
	areaId = tonumber(areaId)
	if not isElement(player) or not areaId then
		return
	end
	if not canPlayerCleanArea(player, areaId) then
		local target = getGraffitiTarget(areaId)
		if target and (target.incomplete or hasActiveIncompletePaint(areaId)) then
			local painter = getActivePainterPlayer(areaId)
			local extra = ""
			if painter and isElement(painter) and not isPedDead(painter) then
				local ppx, ppy, ppz = getElementPosition(painter)
				local cx, cy, cz = getElementPosition(player)
				local d = getDistanceBetweenPoints3D(ppx, ppy, ppz, cx, cy, cz)
				extra = string.format(" (pintor a %.0fm de ti)", d)
			end
			outputChatBox("#FF6B6B[Conquistas] #FFFFFFSolo puedes interrumpir si el pintor esta muerto o a mas de 5m." .. extra, player, 255, 255, 255, true)
		else
			outputChatBox("#FF6B6B[Conquistas] #FFFFFFNo puedes limpiar este graffiti ahora.", player, 255, 255, 255, true)
		end
		BroadcastAreaThreat(areaId)
		return
	end
	local target = getGraffitiTarget(areaId)
	if not target then
		return
	end
	local waitSec = getCleanWaitTime()
	-- endsAt solo en server (tick server != tick client)
	local endsAt = getTickCount() + waitSec * 1000
	CleanWaitByPlayer[player] = { areaId = areaId, endsAt = endsAt }
	triggerClientEvent(player, "crp_conquistas->cleanWaitStart", resourceRoot, areaId, waitSec, {
		x = target.x, y = target.y, z = target.z,
	})
	local isInc = target.incomplete or hasActiveIncompletePaint(areaId)
	outputChatBox(
		"#FFD700[Conquistas] #FFFFFFEspera " .. tostring(waitSec) .. "s y luego mantén el spray " .. tostring(getHoldTime("erase")) .. "s para "
			.. (isInc and "interrumpir (baja su progreso y luego pintas tú)." or "limpiar."),
		player, 255, 255, 255, true
	)
	-- avisar a la faccion dueña / que pintaba (todos los miembros conectados)
	notifyFactionCleanStarted(areaId, player)
	-- si es pintura incompleta, avisar al pintor
	local painter = getActivePainterPlayer(areaId)
	if painter and isElement(painter) and painter ~= player then
		outputChatBox("#FF6B6B[Conquistas] #FFFFFF¡Alguien va a limpiar tu graffiti en progreso!", painter, 255, 255, 255, true)
	end
	BroadcastAreaThreat(areaId)
end)

addEvent("crp_conquistas->finishCleanWait", true)
addEventHandler("crp_conquistas->finishCleanWait", resourceRoot, function(areaId)
	local player = client
	areaId = tonumber(areaId)
	local cw = CleanWaitByPlayer[player]
	if not cw or tonumber(cw.areaId) ~= areaId then
		return
	end
	if getTickCount() + 200 < (cw.endsAt or 0) then
		return -- aún no termina la espera
	end
	CleanWaitByPlayer[player] = nil
	if not getGraffitiTarget(areaId) then
		outputChatBox("#FF6B6B[Conquistas] #FFFFFFYa no hay graffiti para limpiar.", player, 255, 255, 255, true)
		return
	end
	if not canPlayerCleanArea(player, areaId) then
		outputChatBox("#FF6B6B[Conquistas] #FFFFFFNo puedes limpiar ahora (el pintor esta vivo y a menos de 5m).", player, 255, 255, 255, true)
		return
	end
	local target = getGraffitiTarget(areaId)
	if not target then
		return
	end
	local myFac = getPlayerFactionId(player)
	local color = { 255, 90, 90 }
	pcall(function()
		if getFactionDisplayColor then
			color = getFactionDisplayColor(myFac) or color
		end
	end)
	PendingSprayByPlayer[player] = {
		areaId = areaId,
		text = "LIMPIAR",
		color = color,
		factionId = tonumber(myFac) or 0,
		mode = "erase",
		progress = 0,
		enemyClean = true,
		wall = {
			x = target.x, y = target.y, z = target.z,
			nx = target.nx or 0, ny = target.ny or 0, nz = target.nz or 1,
		},
		rot = tonumber(target.rot) or 0,
		scale = tonumber(target.scale) or 1,
		_eraseSnapshot = copyWall(target),
	}
	if PendingSprayByPlayer[player]._eraseSnapshot then
		PendingSprayByPlayer[player]._eraseSnapshot.rot = tonumber(target.rot) or 0
		PendingSprayByPlayer[player]._eraseSnapshot.scale = tonumber(target.scale) or 1
	end
	registerInteraction(areaId, myFac, "erase", 0)
	triggerClientEvent(player, "crp_conquistas->setPendingSpray", resourceRoot, pendingPayload(PendingSprayByPlayer[player]))
	outputChatBox("#00FF88[Conquistas] #FFFFFFAhora mantén el spray sobre el graffiti para limpiarlo.", player, 255, 255, 255, true)
	BroadcastAreaThreat(areaId)
end)

-- Compat: viejo place directo (bloqueado si no completo)
addEvent("crp_conquistas->placeSprayGraffiti", true)
addEventHandler("crp_conquistas->placeSprayGraffiti", resourceRoot, function()
	outputChatBox("Debes mantener el spray hasta completar la barra.", client, 255, 80, 80)
end)

addEventHandler("onPlayerQuit", root, function()
	PendingSprayByPlayer[source] = nil
	CleanWaitByPlayer[source] = nil
	clearPainter(source)
end)

addEventHandler("onPlayerWasted", root, function()
	local pend = PendingSprayByPlayer[source]
	local areaId = pend and tonumber(pend.areaId)
	if not areaId then
		local info = ActivePainters[source]
		areaId = info and tonumber(info.areaId)
	end
	if areaId then
		BroadcastAreaThreat(areaId)
	end
end)

