AlfombraStorage = AlfombraStorage or {}

local DB_TABLE = (Config and Config.DbTable) or "cr_alfombra_macetas"

local function sqlReady()
    local res = getResourceFromName("sql")
    return res and getResourceState(res) == "running" and exports.sql
end

local function esc(str)
    str = tostring(str or "")
    if exports.sql and exports.sql.escape_string then
        return exports.sql:escape_string(str)
    end
    return str:gsub("'", "''")
end

local function ensureColumn(name, ddl)
    local info = exports.sql:query_assoc("SHOW COLUMNS FROM " .. DB_TABLE .. " LIKE '" .. esc(name) .. "'") or {}
    if info[1] then
        return true
    end
    return exports.sql:query_free("ALTER TABLE " .. DB_TABLE .. " ADD COLUMN " .. ddl) == true
end

function AlfombraStorage.ensureDatabase()
    if not sqlReady() then
        outputDebugString("[cr_alfombra_macetas] Recurso sql no disponible.", 1)
        return false
    end
    local ok = exports.sql:query_free(
        "CREATE TABLE IF NOT EXISTS " .. DB_TABLE .. " ("
        .. "alfombra_key VARCHAR(96) NOT NULL, "
        .. "slot_index INT NOT NULL, "
        .. "placed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, "
        .. "pos_x DOUBLE NULL, pos_y DOUBLE NULL, pos_z DOUBLE NULL, "
        .. "interior INT NOT NULL DEFAULT 0, dimension INT NOT NULL DEFAULT 0, "
        .. "PRIMARY KEY (alfombra_key, slot_index), "
        .. "KEY idx_alfombra_key (alfombra_key)"
        .. ")"
    ) == true
    if not ok then
        return false
    end
    ensureColumn("pos_x", "pos_x DOUBLE NULL")
    ensureColumn("pos_y", "pos_y DOUBLE NULL")
    ensureColumn("pos_z", "pos_z DOUBLE NULL")
    ensureColumn("interior", "interior INT NOT NULL DEFAULT 0")
    ensureColumn("dimension", "dimension INT NOT NULL DEFAULT 0")
    return true
end

function AlfombraStorage.getAlfombraKey(alfombra)
    if not isElement(alfombra) then
        return nil
    end

    local uid = getElementData(alfombra, "crp_objetos:uid")
    if uid and tostring(uid) ~= "" then
        return "uid:" .. tostring(uid)
    end

    local cached = getElementData(alfombra, "cr_alfombra:key")
    if cached and cached ~= "" then
        return tostring(cached)
    end

    local x, y, z = getElementPosition(alfombra)
    local interior = getElementInterior(alfombra)
    local dimension = getElementDimension(alfombra)
    return string.format("pos:%d:%d:%.3f:%.3f:%.3f", interior, dimension, x, y, z)
end

function AlfombraStorage.saveSlot(alfombra, slotIndex)
    if not sqlReady() then
        return false
    end
    local key = AlfombraStorage.getAlfombraKey(alfombra)
    slotIndex = tonumber(slotIndex)
    if not key or not slotIndex then
        return false
    end
    setElementData(alfombra, "cr_alfombra:key", key, false)
    local x, y, z = getElementPosition(alfombra)
    local interior = tonumber(getElementInterior(alfombra)) or 0
    local dimension = tonumber(getElementDimension(alfombra)) or 0
    return exports.sql:query_free(
        "INSERT INTO " .. DB_TABLE .. " (alfombra_key, slot_index, pos_x, pos_y, pos_z, interior, dimension) VALUES ('"
        .. esc(key) .. "', " .. slotIndex .. ", "
        .. tonumber(x) .. ", " .. tonumber(y) .. ", " .. tonumber(z) .. ", "
        .. interior .. ", " .. dimension .. ") "
        .. "ON DUPLICATE KEY UPDATE slot_index=VALUES(slot_index), "
        .. "pos_x=VALUES(pos_x), pos_y=VALUES(pos_y), pos_z=VALUES(pos_z), "
        .. "interior=VALUES(interior), dimension=VALUES(dimension)"
    ) == true
end

function AlfombraStorage.removeSlot(alfombra, slotIndex)
    if not sqlReady() then
        return false
    end
    local key = AlfombraStorage.getAlfombraKey(alfombra)
    slotIndex = tonumber(slotIndex)
    if not key or not slotIndex then
        return false
    end
    return exports.sql:query_free(
        "DELETE FROM " .. DB_TABLE .. " WHERE alfombra_key='" .. esc(key) .. "' AND slot_index=" .. slotIndex
    ) == true
end

function AlfombraStorage.removeAllForKey(alfombraKey)
    if not sqlReady() or not alfombraKey then
        return false
    end
    return exports.sql:query_free(
        "DELETE FROM " .. DB_TABLE .. " WHERE alfombra_key='" .. esc(tostring(alfombraKey)) .. "'"
    ) == true
end

function AlfombraStorage.removeAllForAlfombra(alfombra)
    local key = AlfombraStorage.getAlfombraKey(alfombra)
    if not key then
        return false
    end
    return AlfombraStorage.removeAllForKey(key)
end

function AlfombraStorage.relinkKey(oldKey, newKey)
    oldKey = tostring(oldKey or "")
    newKey = tostring(newKey or "")
    if not sqlReady() or oldKey == "" or newKey == "" or oldKey == newKey then
        return oldKey == newKey
    end
    return exports.sql:query_free(
        "UPDATE " .. DB_TABLE .. " SET alfombra_key='" .. esc(newKey)
        .. "' WHERE alfombra_key='" .. esc(oldKey) .. "'"
    ) == true
end

function AlfombraStorage.loadAllGrouped()
    local grouped = {}
    if not sqlReady() then
        return grouped
    end
    local rows = exports.sql:query_assoc(
        "SELECT alfombra_key, slot_index, pos_x, pos_y, pos_z, interior, dimension FROM "
        .. DB_TABLE .. " ORDER BY alfombra_key ASC, slot_index ASC"
    )
    if not rows then
        rows = exports.sql:query_assoc(
            "SELECT alfombra_key, slot_index FROM " .. DB_TABLE .. " ORDER BY alfombra_key ASC, slot_index ASC"
        ) or {}
    end
    for _, row in ipairs(rows) do
        local key = tostring(row.alfombra_key or "")
        local slot = tonumber(row.slot_index)
        if key ~= "" and slot then
            grouped[key] = grouped[key] or { slots = {} }
            grouped[key].slots[slot] = true
            local px, py, pz = tonumber(row.pos_x), tonumber(row.pos_y), tonumber(row.pos_z)
            if px and py and pz then
                grouped[key].pos = {
                    x = px,
                    y = py,
                    z = pz,
                    interior = tonumber(row.interior) or 0,
                    dimension = tonumber(row.dimension) or 0,
                }
            end
        end
    end
    return grouped
end
