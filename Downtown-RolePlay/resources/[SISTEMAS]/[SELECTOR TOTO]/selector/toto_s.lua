addEventHandler("onResourceStart", resourceRoot, function()
    local migrations = {
        "ALTER TABLE characters ADD COLUMN ck2 INT NOT NULL DEFAULT 0",
        "ALTER TABLE characters ADD COLUMN country VARCHAR(50) DEFAULT 'N/A'",
        "ALTER TABLE characters ADD COLUMN skin INT NOT NULL DEFAULT 0",
        "ALTER TABLE characters ADD COLUMN nuevo TINYINT NOT NULL DEFAULT 0",
        "ALTER TABLE characters ADD COLUMN idUnico VARCHAR(3) NULL DEFAULT NULL",
    }
    for _, sql in ipairs(migrations) do
        pcall(function()
            exports.sql:query_free(sql)
        end)
    end
end)

addEvent("players:requestCharacters", true)
addEventHandler("players:requestCharacters", root, function()
    if source ~= client then
        return
    end
    exports.players:updateCharacters(client)
end)

addEvent("gui:createCharacter", true)
addEventHandler("gui:createCharacter", root, function(name, age, gender, color, country, skintone)
    if source ~= client then return end

    name = tostring(name or ""):gsub("_", " "):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    if #name < 3 or #name > 32 or name:find("['\"\\;%%]") then
        triggerClientEvent(client, "players:characterCreationResult", client, 2)
        return
    end
    if type(age) ~= "number" or type(gender) ~= "number" or type(color) ~= "number" then
        triggerClientEvent(client, "players:characterCreationResult", client, 2)
        return
    end

    country = tostring(country or "N/A")
    if country == "" or country == "nil" then
        country = "N/A"
    end

    local ok = exports.players:createCharacter(client, name, age, gender, color, country)
    if not ok then
        return
    end

    local tone = math.max(1, math.min(6, tonumber(skintone) or 1))
    local row = exports.sql:query_assoc_single(
        "SELECT characterID, genero FROM characters WHERE characterName = '%s' ORDER BY characterID DESC LIMIT 1",
        tostring(name)
    )
    if row and tonumber(row.characterID) then
        pcall(function()
            if exports.crp_mesh_character and exports.crp_mesh_character.saveInitialSkintoneForCharacter then
                exports.crp_mesh_character:saveInitialSkintoneForCharacter(
                    tonumber(row.characterID),
                    tone,
                    tonumber(row.genero) or gender
                )
            end
        end)
    end
end)

local function buildCharacterPreviewPayload(characterID, index)
    characterID = tonumber(characterID)
    index = tonumber(index)
    if not characterID or not index then
        return nil
    end

    local result = exports.sql:query_assoc(
        "SELECT skin, clothes, genero FROM characters WHERE characterID = " .. characterID .. " LIMIT 1"
    )
    if not result or type(result) ~= "table" or #result == 0 then
        return nil
    end

    local row = result[1] or {}
    local rawSkin = tonumber(row.skin)
    local genero = tonumber(row.genero)
    local skin = rawSkin
    if not skin or skin == 0 then
        skin = (genero == 2) and 9 or 7
    end

    local clothesList = {}
    local clothesStr = row.clothes or ""
    if rawSkin == 0 and clothesStr ~= "" then
        local clothesIDs = split(clothesStr, ",")
        for _, idUnico in ipairs(clothesIDs) do
            local textura, modelo, tipo = exports.ropas:getInfoRopa(idUnico)
            if textura then
                table.insert(clothesList, { textura, modelo, tipo })
            end
        end
    end

    local meshData = { skin = nil, appearance = nil, hasAppearance = false, skintone = 1 }
    pcall(function()
        if exports.crp_mesh_character and exports.crp_mesh_character.getAppearanceForCharacterID then
            local app = exports.crp_mesh_character:getAppearanceForCharacterID(characterID)
            if type(app) == "table" then
                meshData = app
            end
        end
    end)

    local isMeshCivil = (skin == 7 or skin == 9)

    local hairData = nil
    pcall(function()
        if exports.crp_barber and exports.crp_barber.getHairForCharacterID then
            hairData = exports.crp_barber:getHairForCharacterID(characterID)
        end
    end)

    local accessories = {}
    pcall(function()
        if exports.crp_accesorios and exports.crp_accesorios.getAccessoriesForCharacterID then
            local accTbl = exports.crp_accesorios:getAccessoriesForCharacterID(characterID)
            if type(accTbl) == "table" then
                accessories = accTbl
            end
        end
    end)

    return {
        index       = index,
        skin        = skin,
        rawSkin     = rawSkin,
        clothesGTA  = clothesList,
        customSkin  = isMeshCivil and (meshData.skin or skin) or nil,
        pele        = isMeshCivil and (meshData.skintone or 1) or 1,
        roupas      = {},
        meshAppearance = isMeshCivil and meshData.appearance or nil,
        hasMeshAppearance = isMeshCivil and meshData.hasAppearance == true,
        hair        = hairData,
        accesorios  = accessories,
    }
end

local function playerOwnsCharacter(player, characterID)
    characterID = tonumber(characterID)
    local userID = tonumber(exports.players:getUserID(player))
    if not characterID or not userID then
        return false
    end
    local row = exports.sql:query_assoc_single(
        "SELECT characterID FROM characters WHERE characterID = " .. characterID .. " AND userID = " .. userID .. " LIMIT 1"
    )
    return row ~= nil
end

addEvent("selector:requestAllCharacterPreviews", true)
addEventHandler("selector:requestAllCharacterPreviews", root, function(entries)
    if source ~= client then return end
    if type(entries) ~= "table" then return end

    local payloads = {}
    local n = 0
    for _, entry in ipairs(entries) do
        if n >= 5 then
            break
        end
        if type(entry) == "table" and playerOwnsCharacter(client, entry.characterID) then
            local payload = buildCharacterPreviewPayload(entry.characterID, entry.index)
            if payload then
                n = n + 1
                payloads[n] = payload
            end
        end
    end

    triggerClientEvent(client, "selector:receiveAllCharacterPreviews", client, payloads)
end)

addEvent("selector:requestSkinAndClothes", true)
addEventHandler("selector:requestSkinAndClothes", root, function(characterID, index)
    if source ~= client then return end
    if not playerOwnsCharacter(client, characterID) then return end
    local payload = buildCharacterPreviewPayload(characterID, index)
    if not payload then return end
    triggerClientEvent(client, "selector:receiveSkinAndClothes", client, payload)
end)

local HIDE_DIM = 65533
local hidden = {}

function getHiddenSpawn(player)
    return hidden[player]
end

addEvent("selector:hideWorld", true)
addEventHandler("selector:hideWorld", root, function()
    if source ~= client then
        return
    end
    if hidden[client] then
        return
    end
    if getElementDimension(client) == HIDE_DIM then
        return
    end
    local x, y, z = getElementPosition(client)
    local rx, ry, rz = getElementRotation(client)
    hidden[client] = {
        x = x,
        y = y,
        z = z,
        rx = rx,
        ry = ry,
        rz = rz,
        interior = getElementInterior(client) or 0,
        dimension = getElementDimension(client) or 0,
        rotation = getPedRotation(client) or 0,
        frozen = isElementFrozen(client),
    }
    setElementFrozen(client, true)
    setElementDimension(client, HIDE_DIM)
end)

addEvent("selector:showWorld", true)
addEventHandler("selector:showWorld", root, function()
    if source ~= client then
        return
    end
    local saved = hidden[client]
    hidden[client] = nil
    if not saved or not isElement(client) then
        return
    end
    if getElementDimension(client) ~= HIDE_DIM then
        return
    end
    setElementInterior(client, saved.interior)
    setElementDimension(client, saved.dimension)
    setElementPosition(client, saved.x, saved.y, saved.z)
    setElementRotation(client, saved.rx, saved.ry, saved.rz)
    setCameraInterior(client, saved.interior)
    setCameraTarget(client, client)
    setElementFrozen(client, saved.frozen == true)
end)

addEventHandler("onPlayerQuit", root, function()
    hidden[source] = nil
end)

