Guard = Guard or {}
Guard.cfg = {}
Guard.weights = {}
Guard.configListeners = {}

local function coerce(raw, default)
    local kind = type(default)
    if kind == "number" then
        return tonumber(raw) or default
    elseif kind == "boolean" then
        if raw == true or raw == "true" or raw == "1" or raw == 1 then return true end
        if raw == "false" or raw == "0" or raw == 0 then return false end
        return default
    elseif kind == "string" then
        return tostring(raw)
    end
    return default
end

function Guard.loadConfig()
    local cfg = {}
    for key, default in pairs(GuardDefaults) do
        local raw = get(key)
        -- get() devuelve false cuando el setting no existe
        if raw == nil or raw == false then
            cfg[key] = default
        else
            cfg[key] = coerce(raw, default)
        end
    end
    if cfg.enforcement ~= "log" and cfg.enforcement ~= "kick" then
        outputDebugString("[rp_guard] enforcement inválido, se usa 'log'", 2)
        cfg.enforcement = "log"
    end
    if not tostring(cfg.db_table):match("^[%w_]+$") then
        cfg.db_table = GuardDefaults.db_table
    end

    local weights = {}
    for code, default in pairs(GuardWeights) do
        local raw = get("weight_" .. code)
        weights[code] = (raw and tonumber(raw)) or default
    end

    Guard.cfg, Guard.weights = cfg, weights
end

function Guard.onConfigChanged(fn)
    Guard.configListeners[#Guard.configListeners + 1] = fn
end

addEventHandler("onSettingChange", root, function(setting)
    if type(setting) ~= "string" then return end
    if not setting:find(getResourceName(resource) .. ".", 1, true) then return end
    Guard.loadConfig()
    for _, fn in ipairs(Guard.configListeners) do fn() end
    outputServerLog("[rp_guard] configuración recargada (" .. setting .. ")")
end)
