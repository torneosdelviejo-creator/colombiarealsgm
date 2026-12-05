local cfg = Config

local function log(msg, level)
	outputDebugString("[crp_character_tick] " .. tostring(msg), level or 3)
end

local characterTable = cfg.characterTable or cfg.tableName or "characters"
local tickTable = cfg.tickTable or characterTable
local sameTable = tickTable == characterTable
local tickId = sameTable and cfg.idColumn or (cfg.tickIdColumn or cfg.idColumn)

local function validName(name)
	return type(name) == "string" and name ~= "" and not name:find("[^%w_]")
end

local function tableExists(tableName)
	local row = exports.sql:query_assoc_single(
		"SELECT COUNT(*) AS c FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = '"
			.. tableName
			.. "'"
	)
	return row and tonumber(row.c) and tonumber(row.c) > 0
end

local function columnExists(tableName, columnName)
	local row = exports.sql:query_assoc_single(
		"SELECT COUNT(*) AS c FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = '"
			.. tableName
			.. "' AND COLUMN_NAME = '"
			.. columnName
			.. "'"
	)
	return row and tonumber(row.c) and tonumber(row.c) > 0
end

local function tickColumns()
	local cols = {
		{ name = cfg.columnMinutes, def = "INT UNSIGNED NOT NULL DEFAULT 0" },
		{ name = cfg.columnPulse, def = "TIMESTAMP NULL DEFAULT NULL" },
	}
	if cfg.markOfflineGlobally then
		cols[#cols + 1] = { name = cfg.columnOnlineFlag, def = "TINYINT(1) UNSIGNED NOT NULL DEFAULT 0" }
	end
	return cols
end

-- Copia a tickTable los valores que ya existían en characterTable (solo al crearla).
local function migrateFromCharacterTable()
	local names = {}
	for _, col in ipairs(tickColumns()) do
		if columnExists(characterTable, col.name) then
			names[#names + 1] = "`" .. col.name .. "`"
		end
	end
	if #names == 0 then
		return
	end
	local list = table.concat(names, ", ")
	local ok = exports.sql:query_free(
		"INSERT IGNORE INTO `" .. tickTable .. "` (`" .. tickId .. "`, " .. list .. ") SELECT `"
			.. cfg.idColumn .. "`, " .. list .. " FROM `" .. characterTable .. "`"
	)
	if ok then
		log("Datos copiados de " .. characterTable .. " a " .. tickTable .. ": " .. list)
	else
		log("No se pudieron copiar los datos de " .. characterTable .. " a " .. tickTable, 2)
	end
end

local function ensureSchema()
	if not exports.sql or not exports.sql.query_free then
		log("exports.sql no disponible.", 1)
		return false
	end

	for _, name in ipairs({ characterTable, tickTable, cfg.idColumn, tickId, cfg.columnMinutes, cfg.columnPulse }) do
		if not validName(name) then
			log("Nombre de tabla o columna inválido en config: " .. tostring(name), 1)
			return false
		end
	end
	if cfg.markOfflineGlobally and not validName(cfg.columnOnlineFlag) then
		log("Nombre de columna inválido en config: " .. tostring(cfg.columnOnlineFlag), 1)
		return false
	end

	local created = false
	if not sameTable and not tableExists(tickTable) then
		local ok = exports.sql:query_free(
			"CREATE TABLE `" .. tickTable .. "` (`" .. tickId .. "` INT UNSIGNED NOT NULL, PRIMARY KEY (`" .. tickId .. "`))"
		)
		if not ok then
			log("No se pudo crear la tabla " .. tickTable, 1)
			return false
		end
		created = true
		log("Tabla creada: " .. tickTable)
	end

	for _, col in ipairs(tickColumns()) do
		if not columnExists(tickTable, col.name) then
			local ok = exports.sql:query_free(
				"ALTER TABLE `" .. tickTable .. "` ADD COLUMN `" .. col.name .. "` " .. col.def
			)
			if not ok then
				log("No se pudo crear columna " .. tickTable .. "." .. col.name, 1)
				return false
			end
			log("Columna creada: " .. tickTable .. "." .. col.name)
		end
	end

	if created and cfg.migrateFromCharacterTable then
		migrateFromCharacterTable()
	end

	return true
end

local function collectOnlineCharacterIds()
	local ids = {}
	local players = getElementsByType("player")
	for i = 1, #players do
		local player = players[i]
		if exports.players and exports.players:isLoggedIn(player) then
			local cid = tonumber(exports.players:getCharacterID(player))
			if cid and cid > 0 then
				ids[#ids + 1] = cid
			end
		end
	end
	return ids
end

local function runTick()
	if not exports.sql or not exports.sql.query_free then
		return
	end

	local ids = collectOnlineCharacterIds()
	local list = table.concat(ids, ",")

	if cfg.markOfflineGlobally then
		local q0 = "UPDATE `" .. tickTable .. "` SET `" .. cfg.columnOnlineFlag .. "` = 0 WHERE `" .. cfg.columnOnlineFlag .. "` = 1"
		if #ids > 0 then
			q0 = q0 .. " AND `" .. tickId .. "` NOT IN (" .. list .. ")"
		end
		if not exports.sql:query_free(q0) then
			log("Fallo UPDATE offline global.", 2)
			return
		end
	end

	if #ids == 0 then
		return
	end

	local minutes, pulse, online = cfg.columnMinutes, cfg.columnPulse, cfg.columnOnlineFlag

	if not sameTable then
		-- Tabla propia: registra al personaje la primera vez y luego suma.
		local rows = {}
		for i = 1, #ids do
			rows[i] = "(" .. ids[i] .. ", 1, NOW()" .. (cfg.markOfflineGlobally and ", 1" or "") .. ")"
		end
		local q = "INSERT INTO `" .. tickTable .. "` (`" .. tickId .. "`, `" .. minutes .. "`, `" .. pulse .. "`"
			.. (cfg.markOfflineGlobally and (", `" .. online .. "`") or "")
			.. ") VALUES " .. table.concat(rows, ", ")
			.. " ON DUPLICATE KEY UPDATE `" .. minutes .. "` = `" .. minutes .. "` + 1, `" .. pulse .. "` = NOW()"
			.. (cfg.markOfflineGlobally and (", `" .. online .. "` = 1") or "")
		if not exports.sql:query_free(q) then
			log("Fallo INSERT/UPDATE del tick en " .. tickTable .. ".", 2)
		end
		return
	end

	local q1 = "UPDATE `" .. tickTable .. "` SET `" .. minutes .. "` = `" .. minutes .. "` + 1, `" .. pulse
		.. "` = NOW() WHERE `" .. tickId .. "` IN (" .. list .. ")"
	if not exports.sql:query_free(q1) then
		log("Fallo UPDATE minutos/pulso online.", 2)
		return
	end

	if cfg.markOfflineGlobally then
		local q2 = "UPDATE `" .. tickTable .. "` SET `" .. online .. "` = 1 WHERE `" .. online .. "` = 0 AND `"
			.. tickId .. "` IN (" .. list .. ")"
		if not exports.sql:query_free(q2) then
			log("Fallo UPDATE bandera online.", 2)
		end
	end
end

local discordRequestActive = false
local discordUpdatePending = false
local discordDebounceTimer = nil
local discordMessageId = nil

local function loadDiscordMessageId()
	local discord = cfg.discord
	if not discord or not discord.messageIdFile or not fileExists(discord.messageIdFile) then
		return
	end
	local file = fileOpen(discord.messageIdFile, true)
	if not file then return end
	local value = fileRead(file, fileGetSize(file))
	fileClose(file)
	value = tostring(value or ""):match("^%s*(.-)%s*$")
	if value:match("^%d+$") then
		discordMessageId = value
	end
end

local function saveDiscordMessageId(messageId)
	local discord = cfg.discord
	if not discord or not discord.messageIdFile then return end
	if fileExists(discord.messageIdFile) then
		fileDelete(discord.messageIdFile)
	end
	if not messageId then return end
	local file = fileCreate(discord.messageIdFile)
	if not file then
		log("No se pudo guardar el ID del mensaje de Discord.", 2)
		return
	end
	fileWrite(file, tostring(messageId))
	fileClose(file)
end

local function getOnlineCharacters()
	local result = {}
	local discord = cfg.discord or {}
	local vipPlusMin = tonumber(discord.vipPlusMinInsignias) or 2

	for _, player in ipairs(getElementsByType("player")) do
		-- Igual que el TAB: incluye a todo jugador conectado, aunque aún
		-- esté en login, lobby, selector o cargando su personaje.
		local name = getPlayerName(player)
			:gsub("#%x%x%x%x%x%x", "")
			:gsub("_", " ")

		local vipTag = ""
		local vipInsignias = tonumber(getElementData(player, "vip_insignias")) or 0
		local isVip = getElementData(player, "vip_colocado") == true
			or hasObjectPermissionTo(player, "command.vip", false)

		if isVip then
			vipTag = vipInsignias >= vipPlusMin and " |VIP+|" or " |VIP|"
		end

		result[#result + 1] = {
			name = name,
			line = "• " .. name .. vipTag,
		}
	end

	table.sort(result, function(a, b)
		return a.name:lower() < b.name:lower()
	end)
	return result
end

local function jsonEscape(str)
	str = tostring(str or "")
	str = str:gsub("\\", "\\\\")
	str = str:gsub('"', '\\"')
	str = str:gsub("\r", "\\r")
	str = str:gsub("\n", "\\n")
	str = str:gsub("\t", "\\t")
	return str
end

local function buildDiscordJson(includeUsername)
	local discord = cfg.discord
	local online = getOnlineCharacters()
	local lines = {}
	local used = 0
	local omitted = 0

	for i, character in ipairs(online) do
		local extra = #character.line + (i > 1 and 1 or 0)
		if used + extra <= 3900 then
			lines[#lines + 1] = character.line
			used = used + extra
		else
			omitted = omitted + 1
		end
	end

	if #lines == 0 then
		lines[1] = "No hay personajes conectados."
	elseif omitted > 0 then
		lines[#lines + 1] = "• ... y " .. tostring(omitted) .. " más"
	end

	local title = jsonEscape(discord.title or "Personajes Online | COL REALS")
	local description = jsonEscape(table.concat(lines, "\n"))
	local footer = jsonEscape(discord.footer or "COL REALS | Actualizado automáticamente")
	local color = tonumber(discord.color) or 16098864 -- 0xF4C430
	local timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ", getRealTime().timestamp)
	local usernamePart = ""
	if includeUsername then
		usernamePart = '"username": "'
			.. jsonEscape(discord.username or "Colombia Reals Status")
			.. '",'
	end

	-- JSON armado a mano: toJSON de MTA rompe arrays y Discord responde 400.
	return string.format(
		[[{%s"embeds":[{"title":"%s","description":"%s","color":%d,"fields":[{"name":"Total online","value":"%d","inline":false}],"footer":{"text":"%s"},"timestamp":"%s"}]}]],
		usernamePart,
		title,
		description,
		color,
		#online,
		footer,
		timestamp
	)
end

local publishDiscordStatus

local function finishDiscordRequest()
	discordRequestActive = false
	if discordUpdatePending then
		discordUpdatePending = false
		setTimer(publishDiscordStatus, 1000, 1)
	end
end

local function logDiscordHttpError(action, responseData, responseInfo)
	local statusCode = tostring(responseInfo and responseInfo.statusCode or "sin respuesta")
	local body = tostring(responseData or ""):sub(1, 220)
	log(action .. " HTTP " .. statusCode .. (body ~= "" and (" | " .. body) or ""), 2)
end

local function createDiscordMessage(jsonData)
	local url = cfg.discord.webhookUrl .. "?wait=true"
	fetchRemote(url, {
		method = "POST",
		headers = { ["Content-Type"] = "application/json" },
		postData = jsonData,
		connectionAttempts = 2,
		connectTimeout = 10000,
		queueName = "crp_character_tick_discord",
	}, function(responseData, responseInfo)
		if responseInfo and responseInfo.success then
			local response = fromJSON(responseData or "")
			local messageId = response and tostring(response.id or "")
			if messageId:match("^%d+$") then
				discordMessageId = messageId
				saveDiscordMessageId(messageId)
				log("Mensaje de personajes online creado en Discord.")
			else
				log("Discord respondió sin ID de mensaje.", 2)
			end
		else
			logDiscordHttpError("No se pudo crear el mensaje Discord.", responseData, responseInfo)
		end
		finishDiscordRequest()
	end)
end

publishDiscordStatus = function()
	local discord = cfg.discord
	if not discord or discord.enabled ~= true then return end
	if type(discord.webhookUrl) ~= "string" or discord.webhookUrl == "" then
		log("Webhook de Discord no configurado.", 2)
		return
	end
	if discordRequestActive then
		discordUpdatePending = true
		return
	end

	discordRequestActive = true
	if not discordMessageId then
		createDiscordMessage(buildDiscordJson(true))
		return
	end

	local url = discord.webhookUrl .. "/messages/" .. discordMessageId
	local jsonData = buildDiscordJson(false)
	fetchRemote(url, {
		method = "PATCH",
		headers = { ["Content-Type"] = "application/json" },
		postData = jsonData,
		connectionAttempts = 2,
		connectTimeout = 10000,
		queueName = "crp_character_tick_discord",
	}, function(responseData, responseInfo)
		local statusCode = tonumber(responseInfo and responseInfo.statusCode) or 0
		if responseInfo and responseInfo.success then
			finishDiscordRequest()
			return
		end

		if statusCode == 404 then
			-- El mensaje se borró en Discord: crear uno nuevo.
			discordMessageId = nil
			saveDiscordMessageId(nil)
			createDiscordMessage(buildDiscordJson(true))
			return
		end

		logDiscordHttpError("No se pudo actualizar el mensaje Discord.", responseData, responseInfo)
		finishDiscordRequest()
	end)
end

local function scheduleDiscordUpdate(delayMs)
	if not cfg.discord or cfg.discord.enabled ~= true then return end
	if discordDebounceTimer and isTimer(discordDebounceTimer) then
		killTimer(discordDebounceTimer)
	end
	discordDebounceTimer = setTimer(function()
		discordDebounceTimer = nil
		publishDiscordStatus()
	end, tonumber(delayMs) or 1500, 1)
end

addEventHandler("onResourceStart", resourceRoot, function()
	if ensureSchema() then
		setTimer(runTick, cfg.intervalMs, 0)
		log("Timer cada " .. tostring(cfg.intervalMs / 1000) .. " s activo.")
	else
		log("El tick SQL no inició, pero Discord intentará iniciar igualmente.", 2)
	end

	if cfg.discord and cfg.discord.enabled == true then
		loadDiscordMessageId()
		setTimer(publishDiscordStatus, tonumber(cfg.discord.updateIntervalMs) or 60000, 0)
		scheduleDiscordUpdate(2000)
		log("Estado de Discord activo.")
	end
end)

addEventHandler("onCharacterLogin", root, function()
	scheduleDiscordUpdate(2000)
end)

addEventHandler("onPlayerJoin", root, function()
	scheduleDiscordUpdate(1000)
end)

addEventHandler("onPlayerQuit", root, function()
	scheduleDiscordUpdate(1000)
end)

addEventHandler("onPlayerChangeNick", root, function()
	scheduleDiscordUpdate(1000)
end)

addEventHandler("onElementDataChange", root, function(dataName)
	if getElementType(source) ~= "player" then return end
	if dataName == "vip_colocado" or dataName == "vip_insignias" then
		scheduleDiscordUpdate(1500)
	end
end)
