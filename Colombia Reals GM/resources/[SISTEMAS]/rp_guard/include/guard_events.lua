--[[
    Validación de eventos remotos (servidor).

    rp_guard carga este archivo para sus reglas observadas. Además puede copiarse a cualquier
    resource del servidor (<script src="guard_events.lua" type="server"/>, antes de sus scripts)
    para proteger sus propios eventos:

        GuardEvent("banco:retirar", {
            rate = 1, burst = 3,            -- llamadas/segundo sostenidas y ráfaga máxima por jugador
            source = "client",              -- "client" (source == client) | "near" | "any"
            maxDistance = 10,               -- solo con source = "near"
            strictCount = false,            -- true: rechaza argumentos de más
            args = {
                { type = "number", min = 1, max = 1000000, int = true },
                "?string",                  -- "?" = opcional
            },
        }, function(cantidad, nota)
            -- solo se ejecuta si la llamada es válida; client y source siguen disponibles
        end)

    Tipos: any, number, string, boolean, table, element, player, vehicle.
    Restricciones: number(min, max, int), string(maxLen, pattern), table(maxItems).
]]

GuardValidator = GuardValidator or {}

local typeCheckers = {
    any = function() return true end,
    number = function(v) return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge end,
    string = function(v) return type(v) == "string" end,
    boolean = function(v) return type(v) == "boolean" end,
    table = function(v) return type(v) == "table" end,
    element = function(v) return isElement(v) end,
    player = function(v) return isElement(v) and getElementType(v) == "player" end,
    vehicle = function(v) return isElement(v) and getElementType(v) == "vehicle" end,
}

local function compileSpec(spec)
    if type(spec) == "string" then
        local optional = spec:sub(1, 1) == "?"
        return { type = optional and spec:sub(2) or spec, optional = optional }
    end
    if type(spec) == "table" then
        spec.type = spec.type or "any"
        return spec
    end
    return { type = "any" }
end

function GuardValidator.compile(rule)
    local compiled = {}
    for k, v in pairs(rule or {}) do compiled[k] = v end
    if rule and rule.args then
        compiled.args = {}
        for i, spec in ipairs(rule.args) do compiled.args[i] = compileSpec(spec) end
    end
    return compiled
end

function GuardValidator.checkArg(value, spec)
    if value == nil then
        if spec.optional then return true end
        return false, "nil"
    end
    local checker = typeCheckers[spec.type]
    if not checker then return false, "unknown_type" end
    if not checker(value) then return false, "type" end

    if spec.type == "number" then
        if spec.int and math.floor(value) ~= value then return false, "not_integer" end
        if spec.min and value < spec.min then return false, "below_min" end
        if spec.max and value > spec.max then return false, "above_max" end
    elseif spec.type == "string" then
        if spec.maxLen and #value > spec.maxLen then return false, "too_long" end
        if spec.pattern and not value:find(spec.pattern) then return false, "pattern" end
    elseif spec.type == "table" and spec.maxItems then
        local n = 0
        for _ in pairs(value) do
            n = n + 1
            if n > spec.maxItems then return false, "too_many_items" end
        end
    end
    return true
end

function GuardValidator.checkArgs(rule, ...)
    local specs = rule.args
    if not specs then return true end
    if rule.strictCount and select("#", ...) > #specs then
        return false, "too_many_args"
    end
    for i = 1, #specs do
        local ok, why = GuardValidator.checkArg((select(i, ...)), specs[i])
        if not ok then return false, why, i end
    end
    return true
end

function GuardValidator.checkSource(rule, player, src)
    local mode = rule.source or "client"
    if mode == "any" then return true end
    if mode == "client" then
        if src == player then return true end
        return false, "source_not_client"
    end
    if mode == "near" then
        if not isElement(src) then return false, "source_invalid" end
        if getElementDimension(src) ~= getElementDimension(player) then return false, "source_other_world" end
        local x1, y1, z1 = getElementPosition(player)
        local x2, y2, z2 = getElementPosition(src)
        if getDistanceBetweenPoints3D(x1, y1, z1, x2, y2, z2) > (rule.maxDistance or 10) then
            return false, "source_too_far"
        end
        return true
    end
    return false, "bad_source_mode"
end

function GuardValidator.consume(bucketsForPlayer, key, rate, burst, now)
    local b = bucketsForPlayer[key]
    if not b then
        b = { tokens = burst, t = now }
        bucketsForPlayer[key] = b
    end
    b.tokens = math.min(burst, b.tokens + (now - b.t) / 1000 * rate)
    b.t = now
    if b.tokens < 1 then return false end
    b.tokens = b.tokens - 1
    return true
end

-- buckets: tabla [player] = { [eventName] = bucket }, propiedad del llamador.
function GuardValidator.validate(eventName, rule, buckets, player, src, ...)
    if rule.rate then
        local pb = buckets[player]
        if not pb then
            pb = {}
            buckets[player] = pb
        end
        if not GuardValidator.consume(pb, eventName, rule.rate, rule.burst or rule.rate * 2, getTickCount()) then
            return false, "rate_limit"
        end
    end
    local ok, why = GuardValidator.checkSource(rule, player, src)
    if not ok then return false, why end
    return GuardValidator.checkArgs(rule, ...)
end

local guardBuckets = {}
addEventHandler("onPlayerQuit", root, function() guardBuckets[source] = nil end)

local function reportToGuard(player, eventName, reason, argIndex)
    local guardRes = getResourceFromName("rp_guard")
    local details = { event = eventName, arg = argIndex }
    if guardRes and getResourceState(guardRes) == "running" then
        call(guardRes, "flag", player, "events", "event_" .. reason, nil, details)
    else
        outputServerLog(("[rp_guard:%s] %s evento=%s motivo=%s arg=%s"):format(
            getResourceName(resource), getPlayerName(player), eventName, reason, tostring(argIndex)))
    end
end

function GuardEvent(eventName, rule, handler, attachTo)
    local compiled = GuardValidator.compile(rule)
    addEvent(eventName, true)
    return addEventHandler(eventName, attachTo or root, function(...)
        if client then
            local ok, reason, argIndex = GuardValidator.validate(eventName, compiled, guardBuckets, client, source, ...)
            if not ok then
                reportToGuard(client, eventName, reason, argIndex)
                return
            end
        end
        return handler(...)
    end)
end
