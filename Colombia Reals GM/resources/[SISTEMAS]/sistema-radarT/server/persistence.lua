--[[ Persistencia SQL de ajustes del radar por personaje. ]]

RadarPersistence = {}

local TABLE = "crp_radar_settings"

local function sqlReady()
    local res = getResourceFromName("sql")
    return res and getResourceState(res) == "running" and exports.sql
end

function RadarPersistence.ensureTable()
    if not sqlReady() then
        return false
    end
    exports.sql:query_free([[
        CREATE TABLE IF NOT EXISTS crp_radar_settings (
            character_id INTEGER NOT NULL,
            settings JSON NOT NULL,
            updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (character_id)
        )
    ]])
    return true
end

local function decodeJson(raw)
    if type(raw) == "table" then
        return raw
    end
    if type(raw) ~= "string" or raw == "" then
        return nil
    end
    local ok, data = pcall(fromJSON, raw)
    if ok and type(data) == "table" then
        return data
    end
    return nil
end

function RadarPersistence.load(characterId)
    characterId = tonumber(characterId) or 0
    if characterId <= 0 or not sqlReady() then
        return nil
    end
    local row = exports.sql:query_assoc_single(
        "SELECT settings FROM " .. TABLE .. " WHERE character_id = %s LIMIT 1",
        tostring(characterId)
    )
    if not row or not row.settings then
        return nil
    end
    return decodeJson(tostring(row.settings))
end

function RadarPersistence.save(characterId, settingsData)
    characterId = tonumber(characterId) or 0
    if characterId <= 0 or type(settingsData) ~= "table" or not sqlReady() then
        return false
    end
    local json = toJSON(settingsData)
    if not json then
        return false
    end
    json = json:gsub("'", "''")
    return exports.sql:query_free(
        "INSERT INTO " .. TABLE .. " (character_id, settings) VALUES (%s, '%s') "
            .. "ON DUPLICATE KEY UPDATE settings = VALUES(settings)",
        tostring(characterId),
        json
    ) == true
end
