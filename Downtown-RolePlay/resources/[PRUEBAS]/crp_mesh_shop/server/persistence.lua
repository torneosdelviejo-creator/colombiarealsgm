MeshPersistence = {}

local TABLE = "crp_mesh_appearance"

local function sqlReady()
    local res = getResourceFromName("sql")
    return res and getResourceState(res) == "running" and exports.sql
end

function MeshPersistence.ensureTable()
    if not sqlReady() then
        return false
    end
    exports.sql:query_free([[
        CREATE TABLE IF NOT EXISTS crp_mesh_appearance (
            player_id INTEGER NOT NULL,
            appearance JSON NOT NULL,
            PRIMARY KEY (player_id)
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

function MeshPersistence.load(playerId)
    playerId = tonumber(playerId) or 0
    if playerId <= 0 or not sqlReady() then
        return nil
    end
    local row = exports.sql:query_assoc_single(
        "SELECT appearance FROM " .. TABLE .. " WHERE player_id = %s LIMIT 1",
        tostring(playerId)
    )
    if not row or not row.appearance then
        return nil
    end
    return decodeJson(tostring(row.appearance))
end

function MeshPersistence.save(playerId, appearanceData)
    playerId = tonumber(playerId) or 0
    if playerId <= 0 or type(appearanceData) ~= "table" or not sqlReady() then
        return false
    end
    local json = toJSON(appearanceData)
    if not json then
        return false
    end
    json = json:gsub("'", "''")
    return exports.sql:query_free(
        "INSERT INTO " .. TABLE .. " (player_id, appearance) VALUES (%s, '%s') ON DUPLICATE KEY UPDATE appearance = VALUES(appearance)",
        tostring(playerId),
        json
    ) == true
end

function MeshPersistence.delete(playerId)
    playerId = tonumber(playerId) or 0
    if playerId <= 0 or not sqlReady() then
        return false
    end
    return exports.sql:query_free(
        "DELETE FROM " .. TABLE .. " WHERE player_id = %s",
        tostring(playerId)
    ) == true
end
