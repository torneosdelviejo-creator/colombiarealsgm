MacetaPlantStorage = MacetaPlantStorage or {}

local DB_TABLE = (Config and Config.DbTablePlants) or "cr_maceta_plantas"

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

local function tryAlter(sql)
    if not sqlReady() then
        return
    end
    pcall(function()
        exports.sql:query_free(sql)
    end)
end

function MacetaPlantStorage.parseTimestamp(value)
    if value == nil or value == "" then
        return nil
    end
    if type(value) == "number" then
        return value > 1e12 and value or (value * 1000)
    end
    local y, m, d, h, mi, s = tostring(value):match("(%d+)-(%d+)-(%d+) (%d+):(%d+):(%d+)")
    if y then
        return os.time({
            year = tonumber(y),
            month = tonumber(m),
            day = tonumber(d),
            hour = tonumber(h),
            min = tonumber(mi),
            sec = tonumber(s),
        }) * 1000
    end
    return nil
end

function MacetaPlantStorage.ensureDatabase()
    if not sqlReady() then
        outputDebugString("[cr_alfombra_macetas] Recurso sql no disponible (plantas).", 1)
        return false
    end
    local ok = exports.sql:query_free(
        "CREATE TABLE IF NOT EXISTS " .. DB_TABLE .. " ("
        .. "maceta_key VARCHAR(96) NOT NULL, "
        .. "plant_stage TINYINT NOT NULL DEFAULT 1, "
        .. "needs_water TINYINT NOT NULL DEFAULT 0, "
        .. "planted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, "
        .. "last_growth_at TIMESTAMP NULL DEFAULT NULL, "
        .. "planted_by_serial VARCHAR(32) NULL DEFAULT NULL, "
        .. "PRIMARY KEY (maceta_key)"
        .. ")"
    ) == true

    tryAlter("ALTER TABLE " .. DB_TABLE .. " ADD COLUMN plant_stage TINYINT NOT NULL DEFAULT 1")
    tryAlter("ALTER TABLE " .. DB_TABLE .. " ADD COLUMN needs_water TINYINT NOT NULL DEFAULT 0")
    tryAlter("ALTER TABLE " .. DB_TABLE .. " ADD COLUMN last_growth_at TIMESTAMP NULL DEFAULT NULL")
    tryAlter("ALTER TABLE " .. DB_TABLE .. " ADD COLUMN planted_by_serial VARCHAR(32) NULL DEFAULT NULL")

    return ok
end

function MacetaPlantStorage.getMacetaKey(maceta)
    if not isElement(maceta) then
        return nil
    end
    local cached = getElementData(maceta, "cr_maceta:key")
    if cached and cached ~= "" then
        return tostring(cached)
    end

    local uid = getElementData(maceta, "crp_objetos:uid")
    if uid and tostring(uid) ~= "" then
        return "uid:" .. tostring(uid)
    end

    local parent = getElementData(maceta, "cr_alfombra:parent")
    local slot = tonumber(getElementData(maceta, "cr_alfombra:slot"))
    if isElement(parent) and slot and AlfombraStorage and AlfombraStorage.getAlfombraKey then
        local parentKey = AlfombraStorage.getAlfombraKey(parent)
        if parentKey and parentKey ~= "" then
            return parentKey .. ":pot:" .. tostring(slot)
        end
    end

    local x, y, z = getElementPosition(maceta)
    local interior = getElementInterior(maceta)
    local dimension = getElementDimension(maceta)
    return string.format("pos:%d:%d:%.3f:%.3f:%.3f", interior, dimension, x, y, z)
end

function MacetaPlantStorage.savePlantState(maceta, stage, needsWater, plantedBySerial)
    if not sqlReady() then
        return false
    end
    local key = MacetaPlantStorage.getMacetaKey(maceta)
    stage = tonumber(stage) or 1
    local waterFlag = needsWater and 1 or 0
    if not key then
        return false
    end
    setElementData(maceta, "cr_maceta:key", key, false)

    plantedBySerial = tostring(plantedBySerial or "")
    if plantedBySerial == "" then
        plantedBySerial = tostring(getElementData(maceta, "cr_maceta:plantedBy") or "")
    end
    if plantedBySerial ~= "" then
        setElementData(maceta, "cr_maceta:plantedBy", plantedBySerial, false)
    end

    local ownerSql = ""
    if plantedBySerial ~= "" then
        ownerSql = ", planted_by_serial='" .. esc(plantedBySerial) .. "'"
    end

    return exports.sql:query_free(
        "INSERT INTO " .. DB_TABLE .. " (maceta_key, plant_stage, needs_water, planted_at, last_growth_at"
        .. (plantedBySerial ~= "" and ", planted_by_serial" or "")
        .. ") VALUES ('"
        .. esc(key) .. "', " .. stage .. ", " .. waterFlag .. ", NOW(), NOW()"
        .. (plantedBySerial ~= "" and (", '" .. esc(plantedBySerial) .. "'") or "")
        .. ") ON DUPLICATE KEY UPDATE plant_stage=" .. stage .. ", needs_water=" .. waterFlag
        .. ", last_growth_at=NOW()" .. ownerSql
    ) == true
end

function MacetaPlantStorage.savePlant(maceta, stage, needsWater)
    return MacetaPlantStorage.savePlantState(maceta, stage or 1, needsWater == true)
end

function MacetaPlantStorage.removePlant(maceta)
    if not sqlReady() then
        return false
    end
    local key = MacetaPlantStorage.getMacetaKey(maceta)
    if not key then
        return false
    end
    return exports.sql:query_free(
        "DELETE FROM " .. DB_TABLE .. " WHERE maceta_key='" .. esc(key) .. "'"
    ) == true
end

function MacetaPlantStorage.loadAllPlants()
    local rows = {}
    if not sqlReady() then
        return rows
    end
    local result = exports.sql:query_assoc(
        "SELECT maceta_key, plant_stage, needs_water, planted_at, last_growth_at, planted_by_serial FROM " .. DB_TABLE
    ) or {}
    for _, row in ipairs(result) do
        local key = tostring(row.maceta_key or "")
        if key ~= "" then
            rows[#rows + 1] = {
                key = key,
                stage = tonumber(row.plant_stage) or 1,
                needsWater = tonumber(row.needs_water) == 1,
                plantedAt = row.planted_at,
                lastGrowthAt = row.last_growth_at,
                plantedBySerial = row.planted_by_serial,
            }
        end
    end
    return rows
end

function MacetaPlantStorage.loadAllKeys()
    local keys = {}
    for _, row in ipairs(MacetaPlantStorage.loadAllPlants()) do
        keys[#keys + 1] = row.key
    end
    return keys
end
