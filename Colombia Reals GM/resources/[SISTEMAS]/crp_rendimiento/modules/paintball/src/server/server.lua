local equipos = {
    rojo = {},
    azul = {}
}
local rondaActual = 1
local maxRondas = 6
local modoJuego = "elim"
local puntosObjetivo = 20
local puntos = {
	rojo = 0,
	azul = 0,
}
local COUNTDOWN_MS = 4000
local killsPaintball = {}
local victorias = {
    rojo = 0,
    azul = 0
}

local partidaIniciada = false

local PAINTBALL_NOTIFY_EVENT = "crp_notify:push"
local PAINTBALL_NOTIFY_EXTRA = { anchor = "left-center" }

local function paintballNotifyPlayer(player, notifyType, message, title)
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end
	title = title or "Paintball"
	notifyType = tostring(notifyType or "info"):lower()
	message = tostring(message or "")
	local res = getResourceFromName("crp_notify")
	if res and getResourceState(res) == "running" then
		triggerClientEvent(player, PAINTBALL_NOTIFY_EVENT, player, notifyType, title, message, PAINTBALL_NOTIFY_EXTRA)
		return
	end
	outputChatBox("[" .. title .. "] " .. message, player, 255, 255, 255, true)
end

local function paintballPlayerInMatch(player)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	if getElementData(player, "jugando") == true or getElementData(player, "inPaintball") == true then
		return true
	end
	local nombre = getPlayerName(player)
	return equipos.rojo[nombre] ~= nil or equipos.azul[nombre] ~= nil
end

local function paintballPlayerSeesMatch(player)
	if paintballPlayerInMatch(player) then
		return true
	end
	return isElement(player) and getElementData(player, "paintballLobbySpect") == true
end

local function triggerMatchClients(eventName, ...)
	for _, plr in ipairs(getElementsByType("player")) do
		if paintballPlayerSeesMatch(plr) then
			triggerClientEvent(plr, eventName, resourceRoot, ...)
		end
	end
end

local function clamp(n, a, b)
	n = tonumber(n) or a
	if n < a then
		return a
	end
	if n > b then
		return b
	end
	return math.floor(n + 0.5)
end

local function awardWinsToTeam(teamName)
	local tabla = equipos[teamName]
	if type(tabla) ~= "table" then
		return
	end
	for nombre in pairs(tabla) do
		local plr = getPlayerFromName(nombre)
		if isElement(plr) and paintballRankingAddWin then
			paintballRankingAddWin(plr)
		end
	end
end

function isPlayerInPaintballMatch(player)
	return paintballPlayerInMatch(player)
end

local function paintballNotifyMatch(notifyType, message, title)
	for _, plr in ipairs(getElementsByType("player")) do
		if paintballPlayerInMatch(plr) then
			paintballNotifyPlayer(plr, notifyType, message, title)
		end
	end
end

local SKIN_ROJO_ID = 14
local SKIN_AZUL_ID = 16
local SALIDA_X = 1462.185546875
local SALIDA_Y = -2248.1162109375
local SALIDA_Z = 13.546875
local SPAWN_SPREAD_RADIUS = 2.25
local SALIDA_SPREAD_RADIUS = 1.85
local PAINTBALL_INTERIOR_DIM = 81

local MAPAS = {
	pvp = {
		id = "pvp",
		name = "Campo PVP",
		interior = 0,
		dimension = 0,
		rotRojo = 270,
		rotAzul = 90,
		spawnRojo = { 2913.70703, 564.59509, 7.10000 },
		spawnAzul = { 2976.20483, 561.45654, 7.10000 },
	},
	rushland = {
		id = "rushland",
		name = "Rushland",
		interior = 10,
		dimension = PAINTBALL_INTERIOR_DIM,
		rotRojo = 270,
		rotAzul = 90,
		spawnRojo = { -1129.8909, 1057.5424, 1346.42 },
		spawnAzul = { -975.577, 1061.131, 1345.68 },
	},
	arena = {
		id = "arena",
		name = "Arena",
		interior = 14,
		dimension = PAINTBALL_INTERIOR_DIM,
		rotRojo = 0,
		rotAzul = 180,
		spawnRojo = { -1464.536, 1557.690, 1052.531 },
		spawnAzul = { -1420.428, 1616.922, 1052.531 },
	},
}

local MAPA_ORDEN = { "pvp", "rushland", "arena" }
local mapaSeleccionado = "pvp"
local mapaHostNombre = nil
local listosOrden = {}

local function getSettingsPayload()
	return {
		modo = modoJuego,
		maxRondas = maxRondas,
		puntosObjetivo = puntosObjetivo,
		puntosRojo = puntos.rojo,
		puntosAzul = puntos.azul,
		partidaIniciada = partidaIniciada,
		mapa = mapaSeleccionado,
		host = mapaHostNombre,
	}
end

local function broadcastSettings()
	triggerClientEvent(root, "sistema-paintball:syncSettings", resourceRoot, getSettingsPayload())
end

local function getPaintballSpreadPosition(baseX, baseY, baseZ, slot, totalSlots, radius, spreadMode)
	totalSlots = math.max(1, tonumber(totalSlots) or 1)
	slot = tonumber(slot) or 1
	if slot < 1 then
		slot = 1
	elseif slot > totalSlots then
		slot = totalSlots
	end

	if totalSlots <= 1 then
		return baseX, baseY, baseZ
	end

	spreadMode = spreadMode or "line_y"
	local spacing = (radius * 2) / math.max(totalSlots - 1, 1)
	local centeredSlot = slot - ((totalSlots + 1) / 2)

	if spreadMode == "line_x" then
		return baseX + centeredSlot * spacing, baseY, baseZ
	end

	-- line_y: fila lateral, sin empujar hacia el equipo contrario
	return baseX, baseY + centeredSlot * spacing, baseZ
end

local function resolverJugadorPorNombre(nombre)
	local player = getPlayerFromName(nombre)
	if isElement(player) then
		return player
	end

	for _, plr in ipairs(getElementsByType("player")) do
		if getPlayerName(plr) == nombre then
			return plr
		end
	end

	return nil
end

local function obtenerJugadoresEquipo(equipoTabla)
	local players = {}

	for nombre in pairs(equipoTabla) do
		local player = resolverJugadorPorNombre(nombre)
		if isElement(player) then
			table.insert(players, player)
		end
	end

	table.sort(players, function(a, b)
		return getPlayerName(a) < getPlayerName(b)
	end)

	return players
end

local function getCharacterId(player)
	if not isElement(player) then
		return nil
	end
	if exports.players and exports.players.getCharacterID then
		local cid = tonumber(exports.players:getCharacterID(player))
		if cid and cid > 0 then
			return cid
		end
	end
	return tonumber(getElementData(player, "characterID"))
end

local function getSpreadSlotForPlayer(player, totalSlots)
	totalSlots = math.max(1, tonumber(totalSlots) or 8)
	local hash = tonumber(getCharacterId(player)) or 0
	local name = getPlayerName(player) or ""

	for i = 1, #name do
		hash = hash + string.byte(name, i)
	end

	return (hash % totalSlots) + 1, totalSlots
end

local restaurarSpectPaintball
local limpiarSpectPaintball
local cancelarTimerSpectPaintball
local procesarSpectTrasMuerte
local iniciarSpectParaJugador
local cambiarSpectPaintball
local asegurarSpectPaintball
local terminarPartidaPorGanador
local respawnJugadorEnPuntos

local function getEquipoJugador(player)
	local nombre = getPlayerName(player)
	if equipos.rojo[nombre] then
		return "rojo"
	end
	if equipos.azul[nombre] then
		return "azul"
	end
	return nil
end

local function getSkinIdEquipo(equipo)
	return (equipo == "rojo") and SKIN_ROJO_ID or SKIN_AZUL_ID
end

local function aplicarSkinEquipo(player, equipo)
	if not isElement(player) then
		return
	end

	setElementModel(player, getSkinIdEquipo(equipo))
end

local function mantenerSkinEquipoPaintball(player, equipo)
	if not isElement(player) or not equipo then
		return
	end
	aplicarSkinEquipo(player, equipo)
	if getElementData(player, "paintballCaido") == true then
		setPedAnimation(player, "crack", "crckidle4", -1, true, false, false, true)
	end
end

local function limpiarEstadoMuertoPaintball(player)
	if not isElement(player) then
		return
	end

	setPedAnimation(player)
	setElementFrozen(player, false)
	toggleAllControls(player, true)
	toggleControl(player, "chatbox", true)
	setElementData(player, "paintballCaido", false)
	setElementData(player, "muerto", false)
	removeElementData(player, "muerto")
	removeElementData(player, "paintball:killer")
	setElementData(player, "inPaintball", false)

	if restaurarSpectPaintball then
		restaurarSpectPaintball(player)
	end

	triggerClientEvent(player, "sistema-paintball:detenerSpect", resourceRoot)
	triggerClientEvent(player, "sistema-paintball:revivirCliente", resourceRoot)
end

local function resolverAtacantePaintball(attacker)
	if not isElement(attacker) then
		return nil
	end
	if getElementType(attacker) == "player" then
		return attacker
	end
	if getElementType(attacker) == "vehicle" then
		return getVehicleController(attacker)
	end
	return nil
end

local function notifyAtaquePaintball(victim, attacker, weapon, isKill)
	local atacante = resolverAtacantePaintball(attacker)
	if not atacante or not isElement(victim) or atacante == victim then
		return
	end
	if getElementData(atacante, "jugando") ~= true or getElementData(victim, "jugando") ~= true then
		return
	end

	local attackerName = getPlayerName(atacante):gsub("_", " ")
	local victimName = getPlayerName(victim):gsub("_", " ")
	local weaponName = getWeaponNameFromID(tonumber(weapon) or 0) or "Paintball"

	if isKill then
		triggerMatchClients("sistema-paintball:killfeed", attackerName, victimName)
		return
	else
		outputChatBox(
			"El jugador " .. attackerName .. " te ha atacado con un/una " .. weaponName .. ".",
			victim,
			177,
			177,
			177
		)
		outputChatBox(
			"Has atacado a " .. victimName .. " con un/una " .. weaponName .. ".",
			atacante,
			177,
			177,
			177
		)
	end
end

local function marcarMuertePaintball(player, killer, weapon)
	if not isElement(player) then
		return
	end
	if getElementData(player, "jugando") ~= true then
		return
	end
	if getElementData(player, "paintballCaido") == true then
		return
	end

	local equipo = getEquipoJugador(player)
	if not equipo then
		return
	end

	setElementHealth(player, 2)
	setPedArmor(player, 0)
	mantenerSkinEquipoPaintball(player, equipo)

	toggleAllControls(player, false)
	toggleControl(player, "chatbox", true)
	setPedAnimation(player, "crack", "crckidle4", -1, true, false, false, true)

	for _, delay in ipairs({ 50, 200, 500, 1000 }) do
		setTimer(function(p, eq)
			if isElement(p) and getElementData(p, "paintballCaido") == true then
				mantenerSkinEquipoPaintball(p, eq)
			end
		end, delay, 1, player, equipo)
	end

	if isElement(killer) and getElementType(killer) == "player" and killer ~= player then
		killsPaintball[killer] = (killsPaintball[killer] or 0) + 1
		triggerClientEvent(
			killer,
			"sistema-paintball:updateKills",
			resourceRoot,
			killsPaintball[killer]
		)
		if paintballRankingAddKill then
			paintballRankingAddKill(killer)
		end
		if modoJuego == "elim" then
			setElementHealth(killer, 100)
		end
	end

	local killerName = "Desconocido/A"
	if isElement(killer) then
		if getElementType(killer) == "player" then
			killerName = getPlayerName(killer):gsub("_", " ")
		elseif getElementType(killer) == "vehicle" then
			local controller = getVehicleController(killer)
			if controller then
				killerName = getPlayerName(controller):gsub("_", " ")
			end
		end
	end
	setElementData(player, "paintball:killer", killerName, true)

	notifyAtaquePaintball(player, killer, weapon, true)

	triggerClientEvent(player, "sistema-paintball:resetKillState", resourceRoot)

	setElementData(player, "paintballCaido", true)

	if modoJuego == "puntos" then
		local killerTeam = isElement(killer) and getElementType(killer) == "player" and getEquipoJugador(killer) or nil
		if killerTeam and killerTeam ~= equipo then
			puntos[killerTeam] = (puntos[killerTeam] or 0) + 1
			broadcastSettings()
			if puntos[killerTeam] >= puntosObjetivo then
				if terminarPartidaPorGanador then
					terminarPartidaPorGanador(killerTeam)
				end
				return
			end
		end
		triggerClientEvent(player, "sistema-paintball:aplicarCaidaCliente", resourceRoot)
		setTimer(function(p)
			if isElement(p) and partidaIniciada and modoJuego == "puntos" and respawnJugadorEnPuntos then
				respawnJugadorEnPuntos(p)
			end
		end, 1800, 1, player)
		return
	end

	local vivosAlMorir = getCompanerosVivos(player)
	if #vivosAlMorir > 0 then
		procesarSpectTrasMuerte(player)
	else
		triggerClientEvent(player, "sistema-paintball:aplicarCaidaCliente", resourceRoot)
	end
end

local function teleportarSalidaPaintball(player, spreadSlot, spreadTotal)
	if not isElement(player) then
		return
	end

	if not spreadSlot or not spreadTotal then
		spreadSlot, spreadTotal = getSpreadSlotForPlayer(player, 8)
	end

	local x, y, z = getPaintballSpreadPosition(
		SALIDA_X,
		SALIDA_Y,
		SALIDA_Z,
		spreadSlot,
		spreadTotal,
		SALIDA_SPREAD_RADIUS,
		"line_x"
	)

	setElementPosition(player, x, y, z)
	setElementInterior(player, 0)
	setElementDimension(player, 0)
	triggerClientEvent(player, "sistema-paintball:setCamaraInterior", resourceRoot, 0)
	fadeCamera(player, true)
	setCameraTarget(player, player)
end

local function precargarModelosPaintballJugador(player)
	if not isElement(player) then
		return
	end
	triggerClientEvent(player, "sistema-paintball:precargarModelos", resourceRoot)
end

local function spawnJugadorPaintball(player, x, y, z, equipo, rot, interior, dimension)
	if not isElement(player) then
		return false
	end

	local skinId = getSkinIdEquipo(equipo)
	rot = tonumber(rot) or 0
	interior = tonumber(interior) or 0
	dimension = tonumber(dimension) or 0
	spawnPlayer(player, x, y, z, rot, skinId, interior, dimension)
	setElementInterior(player, interior)
	setElementDimension(player, dimension)
	triggerClientEvent(player, "sistema-paintball:setCamaraInterior", resourceRoot, interior)
	return true
end

local prepararJugadorEnRonda

local PAINTBALL_SESSION_TABLE = "paintball_sessions"

local ARENA_MIN = { x = 2880, y = 500, z = 0 }
local ARENA_MAX = { x = 3020, y = 650, z = 30 }

local function sqlReady()
	local res = getResourceFromName("sql")
	return res
		and getResourceState(res) == "running"
		and exports.sql
		and exports.sql.query_free
		and exports.sql.query_assoc_single
end

local function setupPaintballDatabase()
	if not sqlReady() then
		return false
	end
	return exports.sql:query_free([[
		CREATE TABLE IF NOT EXISTS ]] .. PAINTBALL_SESSION_TABLE .. [[ (
			character_id INT NOT NULL PRIMARY KEY,
			skin INT,
			health FLOAT,
			armor FLOAT,
			accessories TEXT,
			updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
		)
	]])
end

addEventHandler("onResourceStart", resourceRoot, function()
	setupPaintballDatabase()
end)

local function savePaintballSession(player)
	if not sqlReady() then
		return false
	end
	local cid = getCharacterId(player)
	if not cid then
		return false
	end

	local skin = getElementData(player, "paintballSkin")
	local health = getElementData(player, "paintballHealth")
	local armor = getElementData(player, "paintballArmor")
	local accessories = getElementData(player, "paintballAccessories")

	if skin == nil and health == nil and armor == nil and not accessories then
		return false
	end

	local accessoriesStr = accessories and tostring(accessories) or ""
	return exports.sql:query_free(
		"INSERT INTO " .. PAINTBALL_SESSION_TABLE .. " (character_id, skin, health, armor, accessories) VALUES ("
			.. cid .. ", "
			.. (tonumber(skin) or "NULL") .. ", "
			.. (tonumber(health) or "NULL") .. ", "
			.. (tonumber(armor) or "NULL") .. ", '%s') "
			.. "ON DUPLICATE KEY UPDATE skin = VALUES(skin), health = VALUES(health), armor = VALUES(armor), accessories = VALUES(accessories)",
		accessoriesStr
	)
end

local function loadPaintballSession(characterId)
	if not sqlReady() then
		return nil
	end
	local cid = tonumber(characterId)
	if not cid or cid <= 0 then
		return nil
	end
	local row = exports.sql:query_assoc_single(
		"SELECT skin, health, armor, accessories FROM " .. PAINTBALL_SESSION_TABLE .. " WHERE character_id = " .. cid .. " LIMIT 1"
	)
	if not row then
		return nil
	end
	return row
end

local function clearPaintballSession(playerOrId)
	if not sqlReady() then
		return false
	end
	local cid = type(playerOrId) == "number" and playerOrId or getCharacterId(playerOrId)
	if not cid then
		return false
	end
	return exports.sql:query_free("DELETE FROM " .. PAINTBALL_SESSION_TABLE .. " WHERE character_id = " .. cid)
end

local function estaDentroArenaPaintball(player)
	if not isElement(player) then
		return false
	end
	local dim = getElementDimension(player) or 0
	local interior = getElementInterior(player) or 0
	if dim == PAINTBALL_INTERIOR_DIM and (interior == 10 or interior == 14) then
		return true
	end
	local px, py, pz = getElementPosition(player)
	return px >= ARENA_MIN.x and px <= ARENA_MAX.x
		and py >= ARENA_MIN.y and py <= ARENA_MAX.y
		and pz >= ARENA_MIN.z and pz <= ARENA_MAX.z
end

local function aplicarSesionPaintball(player, session, force)
	if type(session) ~= "table" then
		return
	end
	if session.skin and (force or not getElementData(player, "paintballSkin")) then
		setElementData(player, "paintballSkin", tonumber(session.skin))
	end
	if session.health and (force or not getElementData(player, "paintballHealth")) then
		setElementData(player, "paintballHealth", tonumber(session.health))
	end
	if session.armor and (force or not getElementData(player, "paintballArmor")) then
		setElementData(player, "paintballArmor", tonumber(session.armor))
	end
	if session.accessories and (force or not getElementData(player, "paintballAccessories")) then
		setElementData(player, "paintballAccessories", tostring(session.accessories))
	end
end

local function tieneEstadoPaintballPendiente(player)
	if not isElement(player) then
		return false
	end
	if getElementData(player, "jugando") == true then
		return true
	end
	if getElementData(player, "paintballSkin") then
		return true
	end
	local cid = getCharacterId(player)
	if cid and loadPaintballSession(cid) then
		return true
	end
	return estaDentroArenaPaintball(player)
end

local function fijarPosicionSalidaEnDb(player)
	local cid = getCharacterId(player)
	if not cid or not sqlReady() then
		return false
	end

	local x, y, z = getElementPosition(player)
	return exports.sql:query_free(
		"UPDATE characters SET x = " .. x .. ", y = " .. y .. ", z = " .. z
			.. ", interior = 0, dimension = 0, weapons = NULL WHERE characterID = " .. cid
	)
end

-- Slots de crp_accesorios (accesorio:slot:<nombre>)
local ACCESORIO_SLOTS = { "torso", "head", "neck", "face", "misc_versace" }

local function accesorioDataKey(slotName)
	return "accesorio:slot:" .. tostring(slotName)
end

local function accesoriosExportReady()
	local r = getResourceFromName("crp_accesorios")
	return r
		and getResourceState(r) == "running"
		and exports.crp_accesorios
		and exports.crp_accesorios.setPlayerSyncedAccessory
end

local function setAccesorioJugador(player, variantKey, slotName)
	if accesoriosExportReady() then
		local ok = pcall(function()
			exports.crp_accesorios:setPlayerSyncedAccessory(player, variantKey, slotName, { skipExclusion = true })
		end)
		if ok then
			return
		end
	end

	if variantKey == "quitar" or variantKey == "" then
		pcall(function()
			removeElementData(player, accesorioDataKey(slotName))
		end)
	else
		setElementData(player, accesorioDataKey(slotName), tostring(variantKey), true)
	end
end

local function tomarSnapshotAccesorios(player)
	local snap = {}
	for _, slotName in ipairs(ACCESORIO_SLOTS) do
		local value = getElementData(player, accesorioDataKey(slotName), true)
		if value ~= nil and value ~= false and tostring(value) ~= "" then
			snap[slotName] = tostring(value)
		end
	end
	return snap
end

local function quitarAccesoriosJugador(player)
	for _, slotName in ipairs(ACCESORIO_SLOTS) do
		setAccesorioJugador(player, "quitar", slotName)
	end
end

local function restaurarSnapshotAccesorios(player, snap)
	if type(snap) ~= "table" then
		return
	end
	for _, slotName in ipairs(ACCESORIO_SLOTS) do
		local value = snap[slotName]
		if value == nil or value == false or tostring(value) == "" then
			setAccesorioJugador(player, "quitar", slotName)
		else
			setAccesorioJugador(player, tostring(value), slotName)
		end
	end
end

local function esSkinPaintball(skinId)
	skinId = tonumber(skinId)
	return skinId == SKIN_ROJO_ID or skinId == SKIN_AZUL_ID
end

local function limpiarSnapshotPaintball(player)
	if not isElement(player) then
		return
	end
	removeElementData(player, "paintballSkin")
	removeElementData(player, "paintballHealth")
	removeElementData(player, "paintballArmor")
	removeElementData(player, "paintballAccessories")
end

local function obtenerSkinOriginalJugador(player)
	local skin = getElementModel(player)
	if exports.newmodels_red and exports.newmodels_red.getElementModel then
		skin = exports.newmodels_red:getElementModel(player) or skin
	end
	if skin and not esSkinPaintball(skin) then
		return skin
	end

	local cid = getCharacterId(player)
	if cid and sqlReady() then
		local row = exports.sql:query_assoc_single(
			"SELECT skin FROM characters WHERE characterID = " .. cid .. " LIMIT 1"
		)
		skin = row and tonumber(row.skin)
		if skin and not esSkinPaintball(skin) then
			return skin
		end
	end

	return nil
end

local function snapshotPaintballValido(player)
	if not isElement(player) then
		return false
	end

	local skin = getElementData(player, "paintballSkin")
	if not skin or esSkinPaintball(skin) then
		return false
	end

	return tonumber(getElementData(player, "paintballHealth")) ~= nil
end

local function guardarSnapshotPaintball(player, force)
	if not isElement(player) then
		return false
	end
	if getElementData(player, "jugando") == true then
		return false
	end
	if not force and snapshotPaintballValido(player) then
		savePaintballSession(player)
		return true
	end

	local skin = obtenerSkinOriginalJugador(player)
	if not skin then
		return false
	end

	setElementData(player, "paintballSkin", skin)
	setElementData(player, "paintballHealth", getElementHealth(player))
	setElementData(player, "paintballArmor", getPedArmor(player))

	local snap = tomarSnapshotAccesorios(player)
	setElementData(player, "paintballAccessories", toJSON(snap))
	savePaintballSession(player)
	return true
end

local function asegurarSnapshotPaintball(player)
	if snapshotPaintballValido(player) then
		savePaintballSession(player)
		return true
	end
	return guardarSnapshotPaintball(player, true)
end

prepararJugadorEnRonda = function(player, x, y, z, equipo, firstEntry, rot, interior, dimension)
	if not isElement(player) then
		return
	end

	if firstEntry then
		asegurarSnapshotPaintball(player)
	end

	quitarAccesoriosJugador(player)
	limpiarEstadoMuertoPaintball(player)

	spawnJugadorPaintball(player, x, y, z, equipo, rot, interior, dimension)
	fadeCamera(player, true)
	setCameraTarget(player, player)

	setElementData(player, "paintballCaido", false)
	setElementData(player, "muerto", false)
	removeElementData(player, "muerto")
	removeElementData(player, "paintball:killer")
	setElementData(player, "jugando", true)
	setElementData(player, "inPaintball", true)

	takeAllWeapons(player)
	giveWeapon(player, 30, 500, true)
	giveWeapon(player, 23, 500, true)

	setElementHealth(player, 100)
	setPedArmor(player, 0)

	triggerClientEvent(player, "sistema-paintball:resetKillState", resourceRoot)
end

respawnJugadorEnPuntos = function(player)
	if not isElement(player) or not partidaIniciada then
		return
	end
	local equipo = getEquipoJugador(player)
	if not equipo then
		return
	end
	local mapa = MAPAS[mapaSeleccionado] or MAPAS.pvp
	local base = (equipo == "azul") and mapa.spawnAzul or mapa.spawnRojo
	local rot = (equipo == "azul") and mapa.rotAzul or mapa.rotRojo
	local x, y, z = getPaintballSpreadPosition(base[1], base[2], base[3], 1, 1, SPAWN_SPREAD_RADIUS)
	prepararJugadorEnRonda(player, x, y, z, equipo, false, rot, mapa.interior, mapa.dimension)
	triggerClientEvent(player, "sistema-paintball:revivirCliente", resourceRoot)
end

local function spawnEquipoEnRonda(equipoTabla, baseX, baseY, baseZ, equipoNombre, firstEntry, rot, interior, dimension)
	local players = obtenerJugadoresEquipo(equipoTabla)
	local total = #players

	for i, player in ipairs(players) do
		local x, y, z = getPaintballSpreadPosition(baseX, baseY, baseZ, i, total, SPAWN_SPREAD_RADIUS)
		prepararJugadorEnRonda(player, x, y, z, equipoNombre, firstEntry, rot, interior, dimension)
	end
end

local function restaurarAparienciaPaintball(player)
	if not isElement(player) then
		return
	end

	local skin = getElementData(player, "paintballSkin")
	local health = getElementData(player, "paintballHealth")
	local armor = getElementData(player, "paintballArmor")
	local accessoriesJson = getElementData(player, "paintballAccessories")

	if skin and not esSkinPaintball(skin) then
		if exports.newmodels_red and exports.newmodels_red.setElementModel then
			exports.newmodels_red:setElementModel(player, skin)
		else
			setElementModel(player, skin)
		end
	end

	setElementHealth(player, health or 100)
	setPedArmor(player, armor or 0)

	if accessoriesJson then
		local snap = fromJSON(accessoriesJson)
		restaurarSnapshotAccesorios(player, snap)
	end

	if not skin then
		local cid = getCharacterId(player)
		if cid and sqlReady() then
			local row = exports.sql:query_assoc_single(
				"SELECT skin FROM characters WHERE characterID = " .. cid .. " LIMIT 1"
			)
			local dbSkin = row and tonumber(row.skin)
			if dbSkin and dbSkin > 0 then
				if exports.newmodels_red and exports.newmodels_red.setElementModel then
					exports.newmodels_red:setElementModel(player, dbSkin)
				else
					setElementModel(player, dbSkin)
				end
			end
		end
	end

	limpiarSnapshotPaintball(player)
	clearPaintballSession(player)
end

local function limpiarArmasPaintball(player)
	if not isElement(player) then
		return
	end

	for slot = 0, 12 do
		local weapon = getPedWeapon(player, slot)
		if weapon and weapon > 0 then
			takeWeapon(player, weapon)
		end
	end

	takeAllWeapons(player)
end

local function expulsarJugadorPaintball(player, opts)
	opts = opts or {}

	if not isElement(player) then
		return false
	end
	if not tieneEstadoPaintballPendiente(player) then
		return false
	end

	cancelarTimerSpectPaintball()

	local cid = getCharacterId(player)
	local session = cid and loadPaintballSession(cid)

	local savedSkin = getElementData(player, "paintballSkin")
	local savedHealth = tonumber(getElementData(player, "paintballHealth"))
	local savedArmor = tonumber(getElementData(player, "paintballArmor"))
	local savedAccessories = getElementData(player, "paintballAccessories")

	if savedSkin and esSkinPaintball(savedSkin) then
		savedSkin = nil
	end

	if session then
		if (not savedSkin) and session.skin and not esSkinPaintball(session.skin) then
			savedSkin = tonumber(session.skin)
		end
		if not savedHealth and session.health then
			savedHealth = tonumber(session.health)
		end
		if savedArmor == nil and session.armor then
			savedArmor = tonumber(session.armor)
		end
		if not savedAccessories and session.accessories then
			savedAccessories = tostring(session.accessories)
		end
	end

	if not savedSkin then
		savedSkin = obtenerSkinOriginalJugador(player)
	end

	savedHealth = savedHealth or 100
	savedArmor = savedArmor or 0

	if savedSkin and not esSkinPaintball(savedSkin) then
		setElementData(player, "paintballSkin", savedSkin)
	end
	setElementData(player, "paintballHealth", savedHealth)
	setElementData(player, "paintballArmor", savedArmor)
	if savedAccessories then
		setElementData(player, "paintballAccessories", savedAccessories)
	end

	limpiarEstadoMuertoPaintball(player)
	limpiarArmasPaintball(player)

	restaurarAparienciaPaintball(player)

	setPedAnimation(player)
	setElementFrozen(player, false)
	toggleAllControls(player, true)
	toggleControl(player, "chatbox", true)
	setElementHealth(player, math.max(savedHealth, 50))
	setPedArmor(player, savedArmor)

	if savedSkin and not esSkinPaintball(savedSkin) then
		if exports.newmodels_red and exports.newmodels_red.setElementModel then
			exports.newmodels_red:setElementModel(player, tonumber(savedSkin))
		else
			setElementModel(player, tonumber(savedSkin))
		end
	end

	setElementData(player, "jugando", false)
	setElementData(player, "paintballCaido", false)
	setElementData(player, "muerto", false)
	removeElementData(player, "muerto")
	removeElementData(player, "paintball:killer")
	setElementData(player, "inPaintball", false)

	if opts.teleport ~= false then
		teleportarSalidaPaintball(player, opts.spreadSlot, opts.spreadTotal)
	end

	triggerClientEvent(player, "sistema-paintball:revivirCliente", resourceRoot)
	triggerClientEvent(player, "sistema-paintball:finalizarPartida", resourceRoot)

	local nombre = getPlayerName(player)
	equipos.rojo[nombre] = nil
	equipos.azul[nombre] = nil

	showCursor(player, false)

	if opts.fixDbPosition then
		fijarPosicionSalidaEnDb(player)
	end

	cancelarTimerSpectPaintball()
	limpiarSpectPaintball(player, false)
	triggerClientEvent(player, "sistema-paintball:detenerSpect", resourceRoot)
	triggerClientEvent(player, "sistema-paintball:restaurarVisibilidad", resourceRoot)

	for _, delay in ipairs({ 50, 250, 750 }) do
		setTimer(function(p)
			if not isElement(p) or tieneEstadoPaintballPendiente(p) then
				return
			end
			limpiarSpectPaintball(p, false)
			triggerClientEvent(p, "sistema-paintball:restaurarVisibilidad", resourceRoot)
		end, delay, 1, player)
	end

	return true
end

local function expulsarTodosJugadoresPaintball(opts)
	opts = opts or {}
	local todos = {}

	for nombre in pairs(equipos.rojo) do
		local player = resolverJugadorPorNombre(nombre)
		if isElement(player) then
			table.insert(todos, player)
		end
	end

	for nombre in pairs(equipos.azul) do
		local player = resolverJugadorPorNombre(nombre)
		if isElement(player) then
			table.insert(todos, player)
		end
	end

	table.sort(todos, function(a, b)
		return getPlayerName(a) < getPlayerName(b)
	end)

	local total = #todos
	for i, player in ipairs(todos) do
		expulsarJugadorPaintball(player, {
			teleport = opts.teleport ~= false,
			fixDbPosition = opts.fixDbPosition == true,
			spreadSlot = i,
			spreadTotal = total,
		})
	end

	equipos.rojo = {}
	equipos.azul = {}
end

local function salirJugadorPaintball(player, opts)
	return expulsarJugadorPaintball(player, opts)
end

local function recuperarJugadorAtascadoPaintball(player)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	if not tieneEstadoPaintballPendiente(player) then
		return false
	end
	if not expulsarJugadorPaintball(player, { teleport = true, fixDbPosition = true }) then
		return false
	end
	paintballNotifyPlayer(
		player,
		"warning",
		"Fuiste sacado del paintball tras desconectarte o crashear."
	)
	comprobarFinPartida()
	return true
end

local ENTRADA_MARKER = {
	x = 1483.279296875,
	y = -2256.8466796875,
	z = 13.546875 - 0.95,
	maxDist = 5.5,
}

local RANKING_MARKER = {
	x = 1485.9501953125,
	y = -2263.263671875,
	z = 13.553703308105 - 0.95,
	maxDist = 5.5,
}

addEvent("sistema-paintball:requestAbrirPanel", true)
addEventHandler("sistema-paintball:requestAbrirPanel", resourceRoot, function(kind)
	local player = client
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end

	kind = (kind == "ranking") and "ranking" or "entrada"
	local mark = (kind == "ranking") and RANKING_MARKER or ENTRADA_MARKER

	local px, py, pz = getElementPosition(player)
	local dist = getDistanceBetweenPoints3D(px, py, pz, mark.x, mark.y, mark.z)
	if dist > mark.maxDist then
		return
	end

	if kind == "entrada" and partidaIniciada then
		paintballNotifyPlayer(player, "error", "Hay una partida en curso. Usa el marker de ranking para espectear o ver tops.")
		return
	end

	precargarModelosPaintballJugador(player)
	triggerClientEvent(player, "sistema-paintball:abrirPanel", resourceRoot, partidaIniciada == true, kind)
	triggerClientEvent(
		player,
		"sistema-paintball:actualizar",
		resourceRoot,
		equipos,
		tiempoRestante,
		jugadoresListos,
		mapaSeleccionado,
		mapaHostNombre
	)
	triggerClientEvent(player, "sistema-paintball:syncSettings", resourceRoot, getSettingsPayload())
	if kind == "ranking" then
		local wins = paintballRankingGetTop and paintballRankingGetTop("wins", 8) or {}
		local kills = paintballRankingGetTop and paintballRankingGetTop("kills", 8) or {}
		triggerClientEvent(player, "sistema-paintball:ranking", resourceRoot, wins, kills)
	end
end)


local markerArmas = createMarker(
    0,
    0,
    6,
    "cylinder",
    1.5,
    0, 0, 0, 0
)
setElementData(markerArmas, "sistema-paintball:marker", "tienda", true)

addEventHandler("onMarkerHit", markerArmas,
function(player)

    if getElementType(player) ~= "player" then
        return
    end

    if not getElementData(player,"jugando") then
        paintballNotifyPlayer(player, "error", "Debes estar jugando para usar la tienda.")
        return
    end

    triggerClientEvent(
        player,
        "sistema-paintball:abrirTienda",
        resourceRoot
    )

end)

local tiempoRestante = 0
local timerRonda = nil
local jugadoresListos = {}

local function getMapaActivo()
	return MAPAS[mapaSeleccionado] or MAPAS.pvp
end

local function quitarDeListosOrden(nombre)
	for i = #listosOrden, 1, -1 do
		if listosOrden[i] == nombre then
			table.remove(listosOrden, i)
		end
	end
end

local function refreshMapaHost()
	mapaHostNombre = listosOrden[1]
end

local function resetMapaLobby()
	mapaSeleccionado = "pvp"
	mapaHostNombre = nil
	listosOrden = {}
	modoJuego = "elim"
	maxRondas = 6
	puntosObjetivo = 20
	puntos.rojo = 0
	puntos.azul = 0
end

local function spawnEquiposEnMapa(firstEntry)
	local mapa = getMapaActivo()
	spawnEquipoEnRonda(
		equipos.rojo,
		mapa.spawnRojo[1], mapa.spawnRojo[2], mapa.spawnRojo[3],
		"rojo",
		firstEntry,
		mapa.rotRojo,
		mapa.interior,
		mapa.dimension
	)
	spawnEquipoEnRonda(
		equipos.azul,
		mapa.spawnAzul[1], mapa.spawnAzul[2], mapa.spawnAzul[3],
		"azul",
		firstEntry,
		mapa.rotAzul,
		mapa.interior,
		mapa.dimension
	)
end

local function broadcastColaActualizar()
	triggerClientEvent(
		root,
		"sistema-paintball:actualizar",
		resourceRoot,
		equipos,
		tiempoRestante,
		jugadoresListos,
		mapaSeleccionado,
		mapaHostNombre
	)
	broadcastSettings()
end

local function detenerContadorInicio()
	if timerRonda and isTimer(timerRonda) then
		killTimer(timerRonda)
	end
	timerRonda = nil
end

local function contarJugadoresCola()
	local rojo, azul = 0, 0
	for _ in pairs(equipos.rojo) do
		rojo = rojo + 1
	end
	for _ in pairs(equipos.azul) do
		azul = azul + 1
	end
	return rojo + azul, rojo, azul
end

local function todosListosParaIniciar()
	local total, rojo, azul = contarJugadoresCola()
	if total < 2 or rojo < 1 or azul < 1 then
		return false
	end

	for nombre in pairs(equipos.rojo) do
		if not jugadoresListos[nombre] then
			return false
		end
	end

	for nombre in pairs(equipos.azul) do
		if not jugadoresListos[nombre] then
			return false
		end
	end

	return true
end

local function freezeMatchPlayers(frozen)
	for _, teamName in ipairs({ "rojo", "azul" }) do
		for nombre in pairs(equipos[teamName] or {}) do
			local p = getPlayerFromName(nombre)
			if isElement(p) then
				setElementFrozen(p, frozen == true)
				toggleAllControls(p, frozen ~= true)
				toggleControl(p, "chatbox", true)
			end
		end
	end
end

local function iniciarPartidaDesdeCola()
	if partidaIniciada then
		return
	end

	partidaIniciada = true
	detenerContadorInicio()
	tiempoRestante = 0
	jugadoresListos = {}
	listosOrden = {}
	mapaHostNombre = nil
	puntos.rojo = 0
	puntos.azul = 0
	rondaActual = 1
	victorias.rojo = 0
	victorias.azul = 0

	local mapa = getMapaActivo()
	spawnEquiposEnMapa(true)
	freezeMatchPlayers(true)

	if modoJuego == "puntos" then
		paintballNotifyMatch("info", "Mapa: " .. mapa.name .. " · Puntos a " .. puntosObjetivo)
	else
		paintballNotifyMatch("info", "Mapa: " .. mapa.name .. " · RONDA " .. rondaActual .. " DE " .. maxRondas)
	end

	triggerMatchClients("sistema-paintball:countdown")
	triggerClientEvent(
		root,
		"sistema-paintball:iniciarPartida",
		resourceRoot,
		rondaActual,
		victorias.rojo,
		victorias.azul,
		mapa.interior
	)
	broadcastSettings()

	setTimer(function()
		if partidaIniciada then
			freezeMatchPlayers(false)
		end
	end, COUNTDOWN_MS, 1)
end

local function iniciarContadorInicio()
	if timerRonda or partidaIniciada then
		return
	end

	tiempoRestante = 10
	paintballNotifyMatch("success", "¡Todos listos! La partida inicia en 10 segundos.")
	timerRonda = setTimer(function()
		if not todosListosParaIniciar() then
			detenerContadorInicio()
			tiempoRestante = 0
			broadcastColaActualizar()
			return
		end

		tiempoRestante = tiempoRestante - 1

		if tiempoRestante <= 0 then
			iniciarPartidaDesdeCola()
			return
		end

		broadcastColaActualizar()
	end, 1000, 0)

	broadcastColaActualizar()
end

local function evaluarInicioCola()
	if partidaIniciada then
		return
	end

	if not todosListosParaIniciar() then
		if timerRonda then
			detenerContadorInicio()
			tiempoRestante = 0
			broadcastColaActualizar()
		end
		return
	end

	if not timerRonda then
		iniciarContadorInicio()
	end
end

local function resetearColaLobby()
	detenerContadorInicio()
	tiempoRestante = 0
	jugadoresListos = {}
	resetMapaLobby()
end

local function jugadorEnColaPaintball(nombre)
	return equipos.rojo[nombre] ~= nil or equipos.azul[nombre] ~= nil
end

addEvent("sistema-paintball:unirseEquipo", true)
addEventHandler("sistema-paintball:unirseEquipo", root,
function(equipo)

	if partidaIniciada then
		paintballNotifyPlayer(client, "error", "Hay una partida en curso. Usa ESPECTEAR en el panel.")
		return
	end

	precargarModelosPaintballJugador(client)

	if getElementData(client, "jugando") ~= true then
		asegurarSnapshotPaintball(client)
	end

    local nombre = getPlayerName(client)

    equipos.rojo[nombre] = nil
    equipos.azul[nombre] = nil
	jugadoresListos[nombre] = nil
	quitarDeListosOrden(nombre)
	refreshMapaHost()
	detenerContadorInicio()
	tiempoRestante = 0

    if equipo == "ROJO" then
        equipos.rojo[nombre] = true
    elseif equipo == "AZUL" then
        equipos.azul[nombre] = true
    end

	broadcastColaActualizar()

end)

addEvent("sistema-paintball:marcarListo", true)
addEventHandler("sistema-paintball:marcarListo", root, function()
	if not isElement(client) or getElementType(client) ~= "player" then
		return
	end
	if partidaIniciada then
		return
	end

	local nombre = getPlayerName(client)
	if not jugadorEnColaPaintball(nombre) then
		paintballNotifyPlayer(client, "warning", "Primero únete a un equipo para marcar listo.")
		return
	end

	if jugadoresListos[nombre] then
		jugadoresListos[nombre] = nil
		quitarDeListosOrden(nombre)
		refreshMapaHost()
	else
		jugadoresListos[nombre] = true
		quitarDeListosOrden(nombre)
		table.insert(listosOrden, nombre)
		if not mapaHostNombre then
			mapaHostNombre = nombre
			paintballNotifyPlayer(client, "success", "Eres el primero en listo: elige el mapa de la partida.")
		end
	end

	evaluarInicioCola()
	broadcastColaActualizar()
end)

local function hostAllowed(player)
	return isElement(player) and mapaHostNombre and getPlayerName(player) == mapaHostNombre
end

addEvent("sistema-paintball:elegirMapa", true)
addEventHandler("sistema-paintball:elegirMapa", resourceRoot, function(mapaId)
	if not isElement(client) or getElementType(client) ~= "player" then
		return
	end
	if partidaIniciada then
		return
	end
	if not hostAllowed(client) then
		paintballNotifyPlayer(client, "warning", "Solo el primero en LISTO puede elegir el mapa.")
		return
	end
	mapaId = tostring(mapaId or "")
	if not MAPAS[mapaId] then
		return
	end
	mapaSeleccionado = mapaId
	paintballNotifyMatch("info", "Mapa elegido: " .. MAPAS[mapaId].name)
	broadcastColaActualizar()
end)

addEvent("sistema-paintball:setSettings", true)
addEventHandler("sistema-paintball:setSettings", resourceRoot, function(modo, rondas, pts)
	if not isElement(client) then
		return
	end
	if partidaIniciada then
		return
	end
	if not hostAllowed(client) then
		paintballNotifyPlayer(client, "warning", "Solo el primero en LISTO puede cambiar modo y puntos.")
		return
	end
	modo = tostring(modo or "")
	if modo ~= "elim" and modo ~= "puntos" then
		return
	end
	modoJuego = modo
	maxRondas = clamp(rondas, 1, 15)
	puntosObjetivo = clamp(pts, 5, 50)
	broadcastColaActualizar()
end)

addEvent("sistema-paintball:stepSetting", true)
addEventHandler("sistema-paintball:stepSetting", resourceRoot, function(dir)
	if not isElement(client) then
		return
	end
	if partidaIniciada then
		return
	end
	if not hostAllowed(client) then
		paintballNotifyPlayer(client, "warning", "Solo el primero en LISTO puede cambiar modo y puntos.")
		return
	end
	dir = tonumber(dir) or 0
	if dir == 0 then
		return
	end
	dir = dir > 0 and 1 or -1
	if modoJuego == "puntos" then
		puntosObjetivo = clamp(puntosObjetivo + dir * 5, 5, 50)
	else
		maxRondas = clamp(maxRondas + dir, 1, 15)
	end
	broadcastColaActualizar()
end)

addEvent("sistema-paintball:requestRanking", true)
addEventHandler("sistema-paintball:requestRanking", resourceRoot, function()
	if not isElement(client) then
		return
	end
	local wins = paintballRankingGetTop and paintballRankingGetTop("wins", 8) or {}
	local kills = paintballRankingGetTop and paintballRankingGetTop("kills", 8) or {}
	triggerClientEvent(client, "sistema-paintball:ranking", resourceRoot, wins, kills)
end)

addEvent("sistema-paintball:salir", true)
addEventHandler("sistema-paintball:salir", root,
function()

	if getElementData(client, "paintballLobbySpect") == true then
		restaurarSpectPaintball(client)
		triggerClientEvent(client, "sistema-paintball:detenerSpect", resourceRoot)
		return
	end

    local nombre = getPlayerName(client)

	if getElementData(client, "jugando") ~= true then
		limpiarSnapshotPaintball(client)
		clearPaintballSession(client)
	end

    equipos.rojo[nombre] = nil
    equipos.azul[nombre] = nil
	jugadoresListos[nombre] = nil
	quitarDeListosOrden(nombre)
	refreshMapaHost()

    local jugadores = 0

    for _ in pairs(equipos.rojo) do
        jugadores = jugadores + 1
    end

    for _ in pairs(equipos.azul) do
        jugadores = jugadores + 1
    end

    if jugadores == 0 then
        resetearColaLobby()
	else
		evaluarInicioCola()
    end

    broadcastColaActualizar()

end)

addEventHandler("onPlayerQuit", root,
function()

    local nombre = getPlayerName(source)

    equipos.rojo[nombre] = nil
    equipos.azul[nombre] = nil
	jugadoresListos[nombre] = nil
	quitarDeListosOrden(nombre)
	refreshMapaHost()

	if not partidaIniciada then
		evaluarInicioCola()
		broadcastColaActualizar()
	end

end)

addCommandHandler("irpos",function(player)

    setElementPosition(player, 2976.20483, 561.45654, 7.10000)

end)

function contarVivos(tabla)

    local vivos = 0

    for nombre in pairs(tabla) do

        local player = getPlayerFromName(nombre)

        if isElement(player) and getElementData(player, "paintballCaido") ~= true then
            vivos = vivos + 1
        end

    end

    return vivos
end

terminarPartidaPorGanador = function(ganador)
	ganador = tostring(ganador or ""):lower()
	if ganador == "rojo" or ganador == "azul" then
		awardWinsToTeam(ganador)
		paintballNotifyMatch("warning", "GANADOR FINAL: " .. string.upper(ganador))
	else
		paintballNotifyMatch("warning", "GANADOR FINAL: EMPATE")
	end

	for _, plr in ipairs(getElementsByType("player")) do
		if getElementData(plr, "paintballLobbySpect") == true then
			if limpiarSpectPaintball then
				limpiarSpectPaintball(plr, true)
			end
			removeElementData(plr, "paintballLobbySpect")
			triggerClientEvent(plr, "sistema-paintball:detenerSpect", resourceRoot)
		end
	end

	expulsarTodosJugadoresPaintball({ teleport = true, fixDbPosition = true })

	partidaIniciada = false
	resetMapaLobby()
	rondaActual = 1
	victorias.rojo = 0
	victorias.azul = 0
	killsPaintball = {}
	puntos.rojo = 0
	puntos.azul = 0

	triggerClientEvent(root, "sistema-paintball:finalizarPartida", resourceRoot)
	broadcastSettings()
end

function finalizarRonda(ganador)

    if modoJuego == "puntos" then
        return
    end

    victorias[ganador] = victorias[ganador] + 1

    paintballNotifyMatch("success", "El equipo " .. string.upper(ganador) .. " ganó la ronda.")

    rondaActual = rondaActual + 1

    triggerClientEvent(
        root,
        "sistema-paintball:actualizarMarcador",
        resourceRoot,
        rondaActual,
        victorias.rojo,
        victorias.azul
    )

    if rondaActual > maxRondas then
        local ganadorFinal = nil
        if victorias.rojo > victorias.azul then
            ganadorFinal = "rojo"
        elseif victorias.azul > victorias.rojo then
            ganadorFinal = "azul"
        end
        terminarPartidaPorGanador(ganadorFinal)
        return
    end

    setTimer(function()
        spawnEquiposEnMapa(false)
        freezeMatchPlayers(true)
        triggerMatchClients("sistema-paintball:countdown")
        setTimer(function()
            if partidaIniciada then
                freezeMatchPlayers(false)
            end
        end, COUNTDOWN_MS, 1)
    end, 2500, 1)

end
addEventHandler("onElementDataChange", root,
function(dataName, oldValue)

    if source:getType() ~= "player" then
        return
    end

    if dataName ~= "paintballCaido" then
        return
    end

    if getElementData(source, "paintballCaido") ~= true then
        return
    end

    if getElementData(source, "jugando") ~= true then
        return
    end

    if not partidaIniciada then
        return
    end

    if modoJuego == "puntos" then
        return
    end

    local vivosRojo = contarVivos(equipos.rojo)
    local vivosAzul = contarVivos(equipos.azul)

    triggerClientEvent(
        root,
        "sistema-paintball:actualizarVivos",
        resourceRoot,
        vivosRojo,
        vivosAzul
    )

    if vivosRojo <= 0 then

        finalizarRonda("azul")

    elseif vivosAzul <= 0 then

        finalizarRonda("rojo")

    end

end)

addEvent("sistema-paintball:aplicarDano", true)
addEventHandler("sistema-paintball:aplicarDano", resourceRoot, function(attacker, weapon, bodypart, loss)
	local player = client
	if not isElement(player) or getElementData(player, "jugando") ~= true then
		return
	end
	if getElementData(player, "paintballCaido") == true then
		return
	end

	bodypart = tonumber(bodypart) or 0
	loss = tonumber(loss) or 0

	if bodypart == 9 then
		marcarMuertePaintball(player, attacker, weapon)
		return
	end

	if loss <= 0 then
		return
	end

	local health = getElementHealth(player)
	local armor = getPedArmor(player)
	local remaining = loss

	if armor > 0 then
		if armor >= remaining then
			setPedArmor(player, armor - remaining)
			remaining = 0
		else
			remaining = remaining - armor
			setPedArmor(player, 0)
		end
	end

	if remaining <= 0 then
		notifyAtaquePaintball(player, attacker, weapon, false)
		return
	end

	local newHealth = health - remaining
	if newHealth <= 0 then
		marcarMuertePaintball(player, attacker, weapon)
	else
		setElementHealth(player, newHealth)
		notifyAtaquePaintball(player, attacker, weapon, false)
	end
end)

addCommandHandler("salirpaint", function(player)
	if not tieneEstadoPaintballPendiente(player) then
		paintballNotifyPlayer(player, "error", "No estás en una partida de paintball.")
		return
	end

	if not expulsarJugadorPaintball(player, { teleport = true, fixDbPosition = true }) then
		return
	end

	paintballNotifyPlayer(player, "success", "Has salido del Paintball.")

	comprobarFinPartida()
end)

addEvent("sistema-paintball:requestSalir", true)
addEventHandler("sistema-paintball:requestSalir", root, function()
	local player = client
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end
	if getElementData(player, "paintballLobbySpect") == true then
		restaurarSpectPaintball(player)
		triggerClientEvent(player, "sistema-paintball:detenerSpect", resourceRoot)
		triggerClientEvent(player, "sistema-paintball:finalizarPartida", resourceRoot)
		setElementPosition(player, RANKING_MARKER.x, RANKING_MARKER.y, RANKING_MARKER.z + 0.95)
		setElementInterior(player, 0)
		setElementDimension(player, 0)
		paintballNotifyPlayer(player, "info", "Dejaste de espectear.")
		return
	end
	if not tieneEstadoPaintballPendiente(player) then
		paintballNotifyPlayer(player, "error", "No estás en una partida de paintball.")
		return
	end

	if not expulsarJugadorPaintball(player, { teleport = true, fixDbPosition = true }) then
		return
	end

	paintballNotifyPlayer(player, "success", "Has salido del Paintball.")
	comprobarFinPartida()
end)

function getCompanerosVivos(player)
	local miEquipo = getEquipoJugador(player)
	if not miEquipo then
		return {}
	end

	local lista = {}
	for _, p in ipairs(getElementsByType("player")) do
		if p ~= player
			and getEquipoJugador(p) == miEquipo
			and getElementData(p, "jugando") == true
			and getElementData(p, "paintballCaido") ~= true then
			table.insert(lista, p)
		end
	end

	table.sort(lista, function(a, b)
		return getPlayerName(a) < getPlayerName(b)
	end)

	return lista
end

local function esObjetivoSpectValido(target, vivos)
	if not isElement(target) then
		return false
	end
	for _, p in ipairs(vivos) do
		if p == target then
			return true
		end
	end
	return false
end

local function resolverIndiceSpect(player, vivos, mode)
	local total = #vivos
	if total == 0 then
		return 1, nil
	end

	mode = mode or "keep"
	local index = tonumber(getElementData(player, "paintballSpectIndex")) or 1
	local current = getElementData(player, "paintballSpect")

	if mode == "first" then
		index = 1
	elseif mode == "random" then
		index = math.random(1, total)
	elseif mode == "next" then
		index = index + 1
		if index > total then
			index = 1
		end
	elseif mode == "prev" then
		index = index - 1
		if index < 1 then
			index = total
		end
	elseif esObjetivoSpectValido(current, vivos) then
		for i, p in ipairs(vivos) do
			if p == current then
				index = i
				break
			end
		end
	else
		index = 1
	end

	if index < 1 then
		index = 1
	elseif index > total then
		index = total
	end

	return index, vivos[index]
end

local function contarEspectadoresEnObjetivo(target, excludePlayer)
	local total = 0
	for _, p in ipairs(getElementsByType("player")) do
		if p ~= excludePlayer
			and isElement(p)
			and getElementData(p, "paintballSpect") == target
			and getElementData(p, "paintballEnSpect") == true then
			total = total + 1
		end
	end
	return total
end

cancelarTimerSpectPaintball = function()
end

limpiarSpectPaintball = function(player, restoreSavedPosition)
	if not isElement(player) then
		return
	end

	if isElementAttached(player) then
		detachElements(player)
	end

	if restoreSavedPosition then
		local saved = getElementData(player, "paintballSpectSave")
		if type(saved) == "table" then
			local px, py, pz, dimension, interior = saved[1], saved[2], saved[3], saved[4], saved[5]
			if px and py and pz then
				setElementPosition(player, px, py, pz)
			end
			if dimension ~= nil then
				setElementDimension(player, tonumber(dimension) or 0)
			end
			if interior ~= nil then
				setElementInterior(player, tonumber(interior) or 0)
			end
		end
	end

	setElementAlpha(player, 255)
	setElementCollisionsEnabled(player, true)
	setElementFrozen(player, false)
	setCameraTarget(player, player)

	removeElementData(player, "paintballSpect")
	removeElementData(player, "paintballSpectSave")
	removeElementData(player, "paintballSpectINT")
	removeElementData(player, "paintballSpectDIM")
	removeElementData(player, "paintballSpectIndex")
	removeElementData(player, "paintballSpectBlock")
	removeElementData(player, "paintballEnSpect")
	removeElementData(player, "paintballSpectSlot")
	removeElementData(player, "paintballLobbySpect")
end

restaurarSpectPaintball = function(player)
	limpiarSpectPaintball(player, true)
	removeElementData(player, "paintballLobbySpect")
end

local function getVivosPartida()
	local lista = {}
	for _, p in ipairs(getElementsByType("player")) do
		if getElementData(p, "jugando") == true
			and getElementData(p, "paintballCaido") ~= true
			and getElementData(p, "paintballLobbySpect") ~= true then
			table.insert(lista, p)
		end
	end
	table.sort(lista, function(a, b)
		return getPlayerName(a) < getPlayerName(b)
	end)
	return lista
end

local function activarSpectPaintball(player, target, lobby)
	if not isElement(player) or not isElement(target) then
		return false
	end

	if not lobby then
		if getElementData(player, "jugando") ~= true or getElementData(player, "paintballCaido") ~= true then
			return false
		end
	end

	local vivos = lobby and getVivosPartida() or getCompanerosVivos(player)
	if not esObjetivoSpectValido(target, vivos) then
		return false
	end

	local current = getElementData(player, "paintballSpect")
	if current == target and getElementData(player, "paintballEnSpect") == true then
		return true
	end

	if isElementAttached(player) then
		detachElements(player)
	end

	if type(getElementData(player, "paintballSpectSave")) ~= "table" then
		local x, y, z = getElementPosition(player)
		local interior = getElementInterior(player)
		local dimension = getElementDimension(player)
		setElementData(player, "paintballSpectSave", { x, y, z, dimension, interior }, false)
	end

	setPedAnimation(player)
	quitarAccesoriosJugador(player)
	takeAllWeapons(player)

	setElementInterior(player, getElementInterior(target))
	setElementDimension(player, getElementDimension(target))
	setElementFrozen(player, true)
	setElementAlpha(player, 0)
	setElementCollisionsEnabled(player, false)
	setElementData(player, "paintballSpect", target)
	setElementData(player, "paintballEnSpect", true, true)
	setElementData(player, "paintballSpectSlot", contarEspectadoresEnObjetivo(target, player) + 1, false)
	if lobby then
		setElementData(player, "paintballLobbySpect", true, true)
	end

	return true
end

local function sincronizarSpectCliente(player, vivos, index, notifyStart)
	if not isElement(player) then
		return
	end

	local names = {}
	for i, p in ipairs(vivos) do
		names[i] = getPlayerName(p)
	end

	local target = vivos[index] or vivos[1]
	local targetName = isElement(target) and getPlayerName(target) or names[1]
	local eventName = notifyStart and "sistema-paintball:iniciarSpect" or "sistema-paintball:syncSpect"
	local camSlot = tonumber(getElementData(player, "paintballSpectSlot")) or 1

	triggerClientEvent(player, eventName, resourceRoot, names, index, targetName, camSlot)
end

iniciarSpectParaJugador = function(player, mode)
	if not isElement(player) then
		return false
	end
	if getElementData(player, "paintballCaido") ~= true then
		return false
	end
	if getElementData(player, "jugando") ~= true then
		return false
	end

	local vivos = getCompanerosVivos(player)
	if #vivos == 0 then
		restaurarSpectPaintball(player)
		triggerClientEvent(player, "sistema-paintball:detenerSpect", resourceRoot)
		return false
	end

	local index, target = resolverIndiceSpect(player, vivos, mode or "first")
	if not target then
		return false
	end

	local wasSpectating = getElementData(player, "paintballSpect") ~= nil
	local alreadySame = getElementData(player, "paintballSpect") == target
		and getElementData(player, "paintballEnSpect") == true

	if not activarSpectPaintball(player, target) then
		paintballNotifyPlayer(player, "error", "No se pudo espectear al compañero.")
		return false
	end

	setElementData(player, "paintballSpectIndex", index, false)

	if alreadySame and wasSpectating then
		return true
	end

	sincronizarSpectCliente(player, vivos, index, not wasSpectating)
	return true
end

local function iniciarSpectLobby(player)
	if not isElement(player) then
		return false
	end
	if not partidaIniciada then
		paintballNotifyPlayer(player, "error", "No hay una partida en curso.")
		return false
	end
	if paintballPlayerInMatch(player) then
		paintballNotifyPlayer(player, "warning", "Ya estás en la partida.")
		return false
	end

	local vivos = getVivosPartida()
	if #vivos == 0 then
		paintballNotifyPlayer(player, "error", "No hay jugadores para espectear.")
		return false
	end

	local index, target = resolverIndiceSpect(player, vivos, "first")
	if not target then
		return false
	end

	if not activarSpectPaintball(player, target, true) then
		paintballNotifyPlayer(player, "error", "No se pudo espectear la partida.")
		return false
	end

	setElementData(player, "paintballSpectIndex", index, false)
	sincronizarSpectCliente(player, vivos, index, true)
	paintballNotifyPlayer(player, "info", "Estás especteando. Espacio o click para cambiar. F10 para salir.")
	return true
end

addEvent("sistema-paintball:requestSpectMatch", true)
addEventHandler("sistema-paintball:requestSpectMatch", resourceRoot, function()
	if not isElement(client) then
		return
	end
	iniciarSpectLobby(client)
end)

asegurarSpectPaintball = function(player)
	if not isElement(player) then
		return false
	end
	if getElementData(player, "paintballCaido") ~= true or getElementData(player, "jugando") ~= true then
		return false
	end

	local vivos = getCompanerosVivos(player)
	if #vivos == 0 then
		return false
	end

	local current = getElementData(player, "paintballSpect")
	if esObjetivoSpectValido(current, vivos) then
		local index = tonumber(getElementData(player, "paintballSpectIndex")) or 1
		for i, p in ipairs(vivos) do
			if p == current then
				index = i
				break
			end
		end
		setElementData(player, "paintballSpectIndex", index, false)
		if getElementData(player, "paintballEnSpect") ~= true then
			activarSpectPaintball(player, current)
		end
		sincronizarSpectCliente(player, vivos, index, false)
		return true
	end

	return iniciarSpectParaJugador(player, "first")
end

cambiarSpectPaintball = function(player, direction)
	if not isElement(player) then
		return
	end
	if getElementData(player, "paintballSpectBlock") then
		return
	end
	local lobby = getElementData(player, "paintballLobbySpect") == true
	if not lobby then
		if getElementData(player, "paintballCaido") ~= true or getElementData(player, "jugando") ~= true then
			return
		end
	end

	setElementData(player, "paintballSpectBlock", true, false)
	setTimer(function(p)
		if isElement(p) then
			removeElementData(p, "paintballSpectBlock")
		end
	end, 400, 1, player)

	if lobby then
		local vivos = getVivosPartida()
		if #vivos == 0 then
			return
		end
		local index, target = resolverIndiceSpect(player, vivos, direction)
		if not target then
			return
		end
		activarSpectPaintball(player, target, true)
		setElementData(player, "paintballSpectIndex", index, false)
		sincronizarSpectCliente(player, vivos, index, false)
		return
	end

	iniciarSpectParaJugador(player, direction)
end

procesarSpectTrasMuerte = function(deadPlayer)
	for _, p in ipairs(getElementsByType("player")) do
		if getElementData(p, "jugando") == true and getElementData(p, "paintballCaido") == true then
			local vivos = getCompanerosVivos(p)
			if #vivos == 0 then
				restaurarSpectPaintball(p)
				triggerClientEvent(p, "sistema-paintball:detenerSpect", resourceRoot)
			elseif p == deadPlayer then
				iniciarSpectParaJugador(p, "first")
			else
				local current = getElementData(p, "paintballSpect")
				if current == deadPlayer or not esObjetivoSpectValido(current, vivos) then
					iniciarSpectParaJugador(p, "random")
				else
					local index = 1
					for i, alive in ipairs(vivos) do
						if alive == current then
							index = i
							break
						end
					end
					setElementData(p, "paintballSpectIndex", index, false)
					sincronizarSpectCliente(p, vivos, index, false)
				end
			end
		end
	end

	for _, p in ipairs(getElementsByType("player")) do
		if getElementData(p, "paintballLobbySpect") == true then
			local vivos = getVivosPartida()
			if #vivos == 0 then
				restaurarSpectPaintball(p)
				triggerClientEvent(p, "sistema-paintball:detenerSpect", resourceRoot)
			else
				local current = getElementData(p, "paintballSpect")
				if current == deadPlayer or not esObjetivoSpectValido(current, vivos) then
					local index, target = resolverIndiceSpect(p, vivos, "first")
					if target then
						activarSpectPaintball(p, target, true)
						setElementData(p, "paintballSpectIndex", index, false)
						sincronizarSpectCliente(p, vivos, index, false)
					end
				end
			end
		end
	end
end

local function bindSpectKey(player, key, direction)
	bindKey(player, key, "down", function(spectPlayer)
		if not isElement(spectPlayer) then
			return
		end
		cambiarSpectPaintball(spectPlayer, direction)
	end)
end

local function registrarSpectKeysJugador(player)
	if not isElement(player) then
		return
	end
	bindSpectKey(player, "arrow_l", "prev")
	bindSpectKey(player, "arrow_r", "next")
end

addEventHandler("onResourceStart", resourceRoot, function()
	for _, player in ipairs(getElementsByType("player")) do
		registrarSpectKeysJugador(player)
	end
end)

addEventHandler("onPlayerJoin", root, function()
	registrarSpectKeysJugador(source)
end)

addEvent("sistema-paintball:iniciarSpectServer", true)
addEventHandler("sistema-paintball:iniciarSpectServer", root,
function(target)

    if not isElement(client) or not isElement(target) then
        return
    end

    if getElementData(client, "paintballCaido") ~= true then
        return
    end

    if getElementData(client, "jugando") ~= true then
        return
    end

    local vivos = getCompanerosVivos(client)
    if not esObjetivoSpectValido(target, vivos) then
        return
    end

    local index = 1
    for i, p in ipairs(vivos) do
        if p == target then
            index = i
            break
        end
    end

    setElementData(client, "paintballSpectIndex", index, false)

    if activarSpectPaintball(client, target) then
        sincronizarSpectCliente(client, vivos, index, false)
    end

end)

addEvent("sistema-paintball:requestAutoSpect", true)
addEventHandler("sistema-paintball:requestAutoSpect", resourceRoot, function()
	if not isElement(client) then
		return
	end
	asegurarSpectPaintball(client)
end)


local function manejarSalidaForzadaPaintball(player)
	if not isElement(player) or not tieneEstadoPaintballPendiente(player) then
		return
	end

	savePaintballSession(player)
	expulsarJugadorPaintball(player, { teleport = true, fixDbPosition = true })
	comprobarFinPartida()
end

addEventHandler("onCharacterLogout", root, function()
	manejarSalidaForzadaPaintball(source)
end, true, "high+1")

addEventHandler("onCharacterLogin", root, function()
	local player = source
	setTimer(function(p)
		if isElement(p) then
			recuperarJugadorAtascadoPaintball(p)
		end
	end, 1200, 1, player)
end)

addEventHandler("onPlayerQuit", root, function()
	manejarSalidaForzadaPaintball(source)
end, true, "high+1")

function comprobarFinPartida()

    local jugadores = 0

    for nombre in pairs(equipos.rojo) do

        local player = getPlayerFromName(nombre)

        if isElement(player) and getElementData(player, "jugando") then
            jugadores = jugadores + 1
        end

    end

    for nombre in pairs(equipos.azul) do

        local player = getPlayerFromName(nombre)

        if isElement(player) and getElementData(player, "jugando") then
            jugadores = jugadores + 1
        end

    end

    if jugadores <= 0 and partidaIniciada then

        paintballNotifyMatch("error", "La partida terminó porque no quedan jugadores.")

        partidaIniciada = false
        resetMapaLobby()

        rondaActual = 1

        victorias.rojo = 0
        victorias.azul = 0

        killsPaintball = {}
        puntos.rojo = 0
        puntos.azul = 0

        equipos.rojo = {}
        equipos.azul = {}

        if timerRonda and isTimer(timerRonda) then
            killTimer(timerRonda)
            timerRonda = nil
        end

        for _, plr in ipairs(getElementsByType("player")) do
            if getElementData(plr, "paintballLobbySpect") == true then
                if limpiarSpectPaintball then
                    limpiarSpectPaintball(plr, true)
                end
            end
        end

        triggerClientEvent(
            root,
            "sistema-paintball:finalizarPartida",
            resourceRoot
        )
        broadcastSettings()

    end

end

addEventHandler("onPlayerDamage", root, function()
	if isElement(source) and getElementData(source, "jugando") == true then
		cancelEvent()
	end
end, true, "high+1")

local COMANDOS_BLOQUEADOS_PAINTBALL = {
	qrt = true,
	uniformes = true,
	ropatrabajo = true,
	dararma = true,
	tirararma = true,
	dejararma = true,
}

addEventHandler("onPlayerCommand", root, function(command)
	command = tostring(command or ""):lower()
	if not COMANDOS_BLOQUEADOS_PAINTBALL[command] then
		return
	end
	if not isElement(source) or getElementType(source) ~= "player" then
		return
	end
	if not paintballPlayerInMatch(source) then
		return
	end
	cancelEvent()
	paintballNotifyPlayer(
		source,
		"error",
		"No puedes usar /" .. command .. " mientras estás en paintball.",
		"Paintball"
	)
end, true, "high+1")