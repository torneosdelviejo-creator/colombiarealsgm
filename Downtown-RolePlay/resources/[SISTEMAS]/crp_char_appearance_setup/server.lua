--[[
	Tras elegir personaje, si usa skin civil mesh (7 / 9) y no hay fila en
	`crp_mesh_appearance`, abre el editor de crp_mesh_shop para configurar
	piel, rostro y ropa base (primer guardado gratis).
]]

local function sqlReady()
	local res = getResourceFromName("sql")
	if not res or getResourceState(res) ~= "running" then
		return false
	end
	return exports.sql and exports.sql.query_assoc_single
end

local function getCharacterId(player)
	if not exports.players or not exports.players.getCharacterID then
		return nil
	end
	local cid = tonumber(exports.players:getCharacterID(player))
	if cid and cid > 0 then
		return cid
	end
	return nil
end

local function syncIdElementData(player, cid)
	if not isElement(player) then
		return
	end
	local cur = tonumber(getElementData(player, "ID")) or 0
	if cur <= 0 and cid and cid > 0 then
		setElementData(player, "ID", cid, true)
	end
end

local function jsonTableEmpty(jsonStr)
	if not jsonStr or tostring(jsonStr) == "" then
		return true
	end
	local t = fromJSON(tostring(jsonStr))
	if type(t) ~= "table" then
		return true
	end
	for _ in pairs(t) do
		return false
	end
	return true
end

local function getCharactersSkinRaw(characterId)
	if not sqlReady() or not characterId then
		return nil
	end
	local row = exports.sql:query_assoc_single(
		"SELECT skin FROM characters WHERE characterID = %s LIMIT 1",
		tostring(tonumber(characterId) or 0)
	)
	if not row then
		return nil
	end
	return tonumber(row.skin)
end

local function modelUsesMeshCivil(model)
	return model and MESH_CIVIL_MODELS[tonumber(model) or 0] == true
end

local function inferCivilModel(characterId)
	local row = exports.sql:query_assoc_single(
		"SELECT skin, genero FROM characters WHERE characterID = %s LIMIT 1",
		tostring(tonumber(characterId) or 0)
	)
	if not row then
		return 7
	end
	local skin = tonumber(row.skin)
	if skin and MESH_CIVIL_MODELS[skin] then
		return skin
	end
	local g = tonumber(row.genero)
	return g == 2 and 9 or 7
end

local function needsAppearanceSetup(player, characterId)
	if not sqlReady() or not characterId then
		return false
	end

	local skinDb = getCharactersSkinRaw(characterId)
	local model = isElement(player) and getElementModel(player) or 0

	if not modelUsesMeshCivil(model) and not (skinDb and modelUsesMeshCivil(skinDb)) then
		return false
	end

	local row = exports.sql:query_assoc_single(
		"SELECT appearance FROM crp_mesh_appearance WHERE player_id = %s LIMIT 1",
		tostring(characterId)
	)
	if not row then
		return true
	end
	local appearance = fromJSON(tostring(row.appearance))
	if type(appearance) ~= "table" then
		return true
	end
	return appearance.setupComplete ~= true
end

local function openMeshCreator(player, characterId)
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end

	local meshRes = getResourceFromName("crp_mesh_character")
	if not meshRes or getResourceState(meshRes) ~= "running" then
		outputDebugString("[crp_char_appearance_setup] crp_mesh_character no está en ejecución.", 2)
		return
	end

	local shopRes = getResourceFromName("crp_mesh_shop")
	if not shopRes or getResourceState(shopRes) ~= "running" then
		outputDebugString("[crp_char_appearance_setup] crp_mesh_shop no está en ejecución.", 2)
		return
	end

	local editorModel = inferCivilModel(characterId)
	pcall(function()
		setElementModel(player, editorModel)
	end)

	pcall(function()
		exports.crp_mesh_character:onMeshLogin(player)
	end)

	exports.crp_mesh_shop:openCreateForPlayer(player)
end

local function runCheck(player)
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end
	if not exports.players or not exports.players.isLoggedIn or not exports.players:isLoggedIn(player) then
		return
	end

	local cid = getCharacterId(player)
	if not cid then
		return
	end

	syncIdElementData(player, cid)

	-- El aspecto (rostro/ropa) YA NO se edita automáticamente al crear/entrar.
	-- El tono de piel se elige en el selector de personajes y la ropa solo se
	-- cambia desde la tienda o el checkpoint. crp_mesh_character aplica la
	-- apariencia por defecto + el tono guardado en onCharacterLogin.
end

addEvent("onCharacterLogin", false)
addEventHandler("onCharacterLogin", root, function()
	local player = source
	setTimer(function()
		runCheck(player)
	end, CHECK_DELAY_MS, 1)
end)
