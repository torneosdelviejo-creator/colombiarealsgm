--[[
  VIP por personaje (MySQL) + insignias por tier (1-4).

  /colocarvip <id|nombre> <idVip 1-4>     — VIP nuevo (vip_personajes + 1 insignia)
  /colocarvipinsignia <id|nombre> <idVip> — Suma insignia a quien ya tiene VIP
  /quitarvip <id|nombre>                  — Quita VIP e insignias
  /listvip                                — Ultimos VIP registrados
]]

local vipByCharId = {}
local insigniasByCharId = {}

local VIP_TIER_MIN = 1
local VIP_TIER_MAX = 4

local function isAltoMando(player)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	local account = getPlayerAccount(player)
	if not account or isGuestAccount(account) then
		return false
	end
	local accName = getAccountName(account)
	local gruposPermitidos = {
		"Desarrollador",
		"Administrador",
	}
	for _, grupo in ipairs(gruposPermitidos) do
		local aclGroup = aclGetGroup(grupo)
		if aclGroup and isObjectInACLGroup("user." .. accName, aclGroup) then
			return true
		end
	end
	return false
end

local function emptyInsigniaCounts()
	return { [1] = 0, [2] = 0, [3] = 0, [4] = 0 }
end

local function parseVipTier(value)
	local tier = tonumber(value)
	if not tier or tier < VIP_TIER_MIN or tier > VIP_TIER_MAX then
		return nil
	end
	return math.floor(tier)
end

local function reloadVipCache()
	vipByCharId = {}
	local rows = exports.sql:query_assoc("SELECT characterID FROM vip_personajes") or {}
	for _, row in ipairs(rows) do
		local cid = tonumber(row.characterID)
		if cid then
			vipByCharId[cid] = true
		end
	end
end

local function reloadInsigniaCache()
	insigniasByCharId = {}
	local rows = exports.sql:query_assoc("SELECT characterID, vip_tier, cantidad FROM vip_insignias") or {}
	for _, row in ipairs(rows) do
		local cid = tonumber(row.characterID)
		local tier = tonumber(row.vip_tier)
		if cid and tier and tier >= VIP_TIER_MIN and tier <= VIP_TIER_MAX then
			if not insigniasByCharId[cid] then
				insigniasByCharId[cid] = emptyInsigniaCounts()
			end
			insigniasByCharId[cid][tier] = tonumber(row.cantidad) or 0
		end
	end
end

local function reloadCaches()
	reloadVipCache()
	reloadInsigniaCache()
end

function isCharacterVip(characterID)
	characterID = tonumber(characterID)
	if not characterID then
		return false
	end
	return vipByCharId[characterID] == true
end

function isPlayerVipColocado(player)
	if not isElement(player) or getElementType(player) ~= "player" then
		return false
	end
	if getElementData(player, "vip_colocado") then
		return true
	end
	local cid = exports.players:getCharacterID(player)
	return isCharacterVip(cid)
end

function getCharacterVipInsignias(characterID)
	characterID = tonumber(characterID)
	if not characterID then
		return emptyInsigniaCounts()
	end
	local data = insigniasByCharId[characterID]
	if not data then
		return emptyInsigniaCounts()
	end
	return {
		[1] = data[1] or 0,
		[2] = data[2] or 0,
		[3] = data[3] or 0,
		[4] = data[4] or 0,
	}
end

function getPlayerVipInsignias(player)
	if not isElement(player) or getElementType(player) ~= "player" then
		return emptyInsigniaCounts()
	end
	return getCharacterVipInsignias(exports.players:getCharacterID(player))
end

function playerHasVipTier(player, tier)
	tier = tonumber(tier)
	if not isElement(player) or getElementType(player) ~= "player" or not tier then
		return false
	end
	local cid = tonumber(exports.players:getCharacterID(player))
	if not cid then
		return false
	end
	local ins = getCharacterVipInsignias(cid)
	return (ins[tier] or 0) > 0
end

local function getCharacterVipInsigniaTotal(characterID)
	local ins = getCharacterVipInsignias(characterID)
	return (ins[1] or 0) + (ins[2] or 0) + (ins[3] or 0) + (ins[4] or 0)
end

local function syncVipElementData(player)
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end
	if not exports.players:isLoggedIn(player) then
		return
	end
	local cid = tonumber(exports.players:getCharacterID(player))
	if cid and vipByCharId[cid] then
		setElementData(player, "vip_colocado", true, true)
		setElementData(player, "vip_insignias", getCharacterVipInsigniaTotal(cid), true)
	else
		if getElementData(player, "vip_colocado") then
			removeElementData(player, "vip_colocado")
		end
		if getElementData(player, "vip_insignias") then
			removeElementData(player, "vip_insignias")
		end
	end
	if cid and playerHasVipTier(player, 1) then
		setElementData(player, "vip_tier1", true, true)
	elseif getElementData(player, "vip_tier1") then
		removeElementData(player, "vip_tier1")
	end
end

local function resolveTargetPlayer(admin, arg)
	if not arg or arg == "" then
		return nil
	end
	return exports.players:getFromName(admin, tostring(arg), false)
end

local function staffMeta(player)
	local acc = getPlayerAccount(player)
	local accName = isGuestAccount(acc) and "guest" or getAccountName(acc)
	local staffChar = tonumber(exports.players:getCharacterID(player)) or 0
	return accName, staffChar, os.time()
end

local function upsertInsignia(charID, tier, increment, accName, staffChar, ts)
	local escAcc = exports.sql:escape_string(accName)
	if increment then
		return exports.sql:query_free(
			"INSERT INTO vip_insignias (characterID, vip_tier, cantidad, colocado_en, cuenta_staff, characterID_staff) VALUES (" ..
			charID .. ", " .. tier .. ", 1, " .. ts .. ", '" .. escAcc .. "', " .. staffChar .. ") " ..
			"ON DUPLICATE KEY UPDATE cantidad = cantidad + 1, colocado_en = VALUES(colocado_en), cuenta_staff = VALUES(cuenta_staff), characterID_staff = VALUES(characterID_staff)"
		)
	end
	return exports.sql:query_free(
		"INSERT INTO vip_insignias (characterID, vip_tier, cantidad, colocado_en, cuenta_staff, characterID_staff) VALUES (" ..
		charID .. ", " .. tier .. ", 1, " .. ts .. ", '" .. escAcc .. "', " .. staffChar .. ") " ..
		"ON DUPLICATE KEY UPDATE cantidad = 1, colocado_en = VALUES(colocado_en), cuenta_staff = VALUES(cuenta_staff), characterID_staff = VALUES(characterID_staff)"
	)
end

local function cacheInsignia(charID, tier, increment)
	if not insigniasByCharId[charID] then
		insigniasByCharId[charID] = emptyInsigniaCounts()
	end
	if increment then
		insigniasByCharId[charID][tier] = (insigniasByCharId[charID][tier] or 0) + 1
	else
		insigniasByCharId[charID][tier] = 1
	end
end

addCommandHandler("colocarvip", function(player, cmd, targetArg, vipTierArg)
	if not isAltoMando(player) then
		outputChatBox("No tienes permiso para usar /" .. cmd .. ". Solo altos mandos.", player, 255, 80, 80)
		return
	end
	if not targetArg or not vipTierArg then
		outputChatBox("Uso: /" .. cmd .. " [id jugador o nombre] [idVip 1-4]", player, 255, 200, 0)
		return
	end

	local tier = parseVipTier(vipTierArg)
	if not tier then
		outputChatBox("El idVip debe ser un numero del 1 al 4.", player, 255, 80, 80)
		return
	end

	local target = resolveTargetPlayer(player, targetArg)
	if not target then
		return
	end

	local charID = tonumber(exports.players:getCharacterID(target))
	if not charID then
		outputChatBox("No se pudo obtener el characterID del jugador.", player, 255, 0, 0)
		return
	end

	if vipByCharId[charID] then
		outputChatBox("Este jugador ya tiene VIP. Usa /colocarvipinsignia " .. targetArg .. " " .. tier, player, 255, 200, 0)
		return
	end

	local accName, staffChar, ts = staffMeta(player)
	local nombre = getPlayerName(target):gsub("_", " ")
	local escNombre = exports.sql:escape_string(nombre)
	local escAcc = exports.sql:escape_string(accName)

	local okVip = exports.sql:query_free(
		"INSERT INTO vip_personajes (characterID, colocado_en, cuenta_staff, characterID_staff, nombre_personaje) VALUES (" ..
		charID .. ", " .. ts .. ", '" .. escAcc .. "', " .. staffChar .. ", '" .. escNombre .. "')"
	)
	if not okVip then
		outputChatBox("[VIP] Error al guardar el VIP en la base de datos.", player, 255, 0, 0)
		return
	end

	local okInsignia = upsertInsignia(charID, tier, false, accName, staffChar, ts)
	if not okInsignia then
		exports.sql:query_free("DELETE FROM vip_personajes WHERE characterID = " .. charID)
		outputChatBox("[VIP] Error al guardar la insignia inicial.", player, 255, 0, 0)
		return
	end

	vipByCharId[charID] = true
	cacheInsignia(charID, tier, false)
	syncVipElementData(target)

	outputChatBox("VIP asignado a " .. nombre .. " (characterID " .. charID .. ") con insignia VIP " .. tier .. ".", player, 0, 255, 100)
	outputChatBox("Te han asignado VIP de personaje con insignia VIP " .. tier .. ".", target, 0, 255, 150)
	outputServerLog("[colocar-vip] " .. accName .. " coloco VIP+insignia tier=" .. tier .. " a characterID=" .. charID)
end)

addCommandHandler("colocarvipinsignia", function(player, cmd, targetArg, vipTierArg)
	if not isAltoMando(player) then
		outputChatBox("No tienes permiso para usar /" .. cmd .. ". Solo altos mandos.", player, 255, 80, 80)
		return
	end
	if not targetArg or not vipTierArg then
		outputChatBox("Uso: /" .. cmd .. " [id jugador o nombre] [idVip 1-4]", player, 255, 200, 0)
		return
	end

	local tier = parseVipTier(vipTierArg)
	if not tier then
		outputChatBox("El idVip debe ser un numero del 1 al 4.", player, 255, 80, 80)
		return
	end

	local target = resolveTargetPlayer(player, targetArg)
	if not target then
		return
	end

	local charID = tonumber(exports.players:getCharacterID(target))
	if not charID then
		outputChatBox("No se pudo obtener el characterID del jugador.", player, 255, 0, 0)
		return
	end

	if not vipByCharId[charID] then
		outputChatBox("Este jugador no tiene VIP de personaje. Usa /colocarvip primero.", player, 255, 200, 0)
		return
	end

	local accName, staffChar, ts = staffMeta(player)
	local nombre = getPlayerName(target):gsub("_", " ")
	local ok = upsertInsignia(charID, tier, true, accName, staffChar, ts)
	if not ok then
		outputChatBox("[VIP] Error al guardar la insignia.", player, 255, 0, 0)
		return
	end

	cacheInsignia(charID, tier, true)
	syncVipElementData(target)
	local total = getCharacterVipInsignias(charID)[tier]

	outputChatBox("Insignia VIP " .. tier .. " asignada a " .. nombre .. " (total: x" .. total .. ").", player, 0, 255, 100)
	outputChatBox("Te han asignado insignia VIP " .. tier .. " (total: x" .. total .. ").", target, 0, 255, 150)
	outputServerLog("[colocar-vip] " .. accName .. " coloco insignia tier=" .. tier .. " a characterID=" .. charID .. " total=" .. total)
end)

addCommandHandler("quitarvip", function(player, cmd, targetArg)
	if not isAltoMando(player) then
		outputChatBox("No tienes permiso para usar /" .. cmd .. ". Solo altos mandos.", player, 255, 80, 80)
		return
	end
	if not targetArg then
		outputChatBox("Uso: /" .. cmd .. " [id jugador o parte del nombre]", player, 255, 200, 0)
		return
	end

	local target = resolveTargetPlayer(player, targetArg)
	if not target then
		return
	end

	local charID = tonumber(exports.players:getCharacterID(target))
	if not charID then
		return
	end

	exports.sql:query_free("DELETE FROM vip_personajes WHERE characterID = " .. charID)
	exports.sql:query_free("DELETE FROM vip_insignias WHERE characterID = " .. charID)
	vipByCharId[charID] = nil
	insigniasByCharId[charID] = nil
	syncVipElementData(target)
	outputChatBox("VIP e insignias retirados (characterID " .. charID .. ").", player, 0, 255, 100)
	outputChatBox("Se te ha retirado el VIP de personaje y sus insignias.", target, 255, 180, 50)
	outputServerLog("[colocar-vip] VIP e insignias retirados characterID=" .. charID)
end)

addCommandHandler("listvip", function(player)
	if not isAltoMando(player) then
		outputChatBox("No tienes permiso. Solo altos mandos.", player, 255, 80, 80)
		return
	end

	local rows = exports.sql:query_assoc([[
		SELECT characterID, nombre_personaje, colocado_en, cuenta_staff, characterID_staff
		FROM vip_personajes ORDER BY colocado_en DESC LIMIT 25
	]]) or {}
	if not rows or #rows == 0 then
		outputChatBox("No hay personajes VIP registrados.", player, 200, 200, 200)
		return
	end
	outputChatBox("=== Ultimos VIP (personaje) ===", player, 0, 255, 200)
	for _, r in ipairs(rows) do
		local cid = tonumber(r.characterID)
		local ins = getCharacterVipInsignias(cid)
		local insTxt = "V1:" .. ins[1] .. " V2:" .. ins[2] .. " V3:" .. ins[3] .. " V4:" .. ins[4]
		outputChatBox(
			"#" .. tostring(r.characterID) .. " " .. tostring(r.nombre_personaje or "?")
				.. " | " .. insTxt
				.. " | staff: " .. tostring(r.cuenta_staff or "?"),
			player,
			220,
			220,
			255
		)
	end
end)

addEventHandler("onCharacterLogin", root, function()
	syncVipElementData(source)
end)

addEventHandler("onResourceStart", resourceRoot, function()
	exports.sql:query_free([[
		CREATE TABLE IF NOT EXISTS vip_personajes (
			characterID INT NOT NULL PRIMARY KEY,
			colocado_en BIGINT NOT NULL,
			cuenta_staff VARCHAR(64),
			characterID_staff INT,
			nombre_personaje VARCHAR(128),
			updatedAt TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
		)
	]])
	exports.sql:query_free([[
		CREATE TABLE IF NOT EXISTS vip_insignias (
			characterID INT NOT NULL,
			vip_tier TINYINT NOT NULL,
			cantidad INT NOT NULL DEFAULT 1,
			colocado_en BIGINT NOT NULL,
			cuenta_staff VARCHAR(64),
			characterID_staff INT,
			PRIMARY KEY (characterID, vip_tier),
			INDEX idx_vip_tier (vip_tier)
		)
	]])
	reloadCaches()
	for _, p in ipairs(getElementsByType("player")) do
		if exports.players:isLoggedIn(p) then
			syncVipElementData(p)
		end
	end
	outputServerLog("[colocar-vip] Listo. VIP + insignias (tiers 1-4).")
end)
