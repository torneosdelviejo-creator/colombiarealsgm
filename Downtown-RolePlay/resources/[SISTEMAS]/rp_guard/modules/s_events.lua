--[[
    Protección de eventos remotos.
    - onPlayerTriggerInvalidEvent: eventos inexistentes o no remotos disparados por un cliente.
    - onPlayerTriggerEventThreshold: flood según max_player_triggered_events_per_interval (mtaserver.conf).
    - GuardTables.event_rules: observación de eventos de otros resources con prioridad alta;
      ante una infracción se registra y se llama a cancelEvent().
]]

local compiledRules = {}
local attached = {}     -- [eventName] = handler
local buckets = {}

local function makeHandler(eventName, rule)
    return function(...)
        if not client or not Guard.cfg.events_enabled then return end
        local ok, reason, argIndex = GuardValidator.validate(eventName, rule, buckets, client, source, ...)
        if ok then return end
        Guard.flag(client, "events", "event_" .. tostring(reason), nil, { event = eventName, arg = argIndex })
        if rule.cancel ~= false then cancelEvent() end
    end
end

local function attachRulesFor(resourceName)
    for eventName, rule in pairs(compiledRules) do
        if rule.resource == resourceName and not attached[eventName] then
            local handler = makeHandler(eventName, rule)
            if addEventHandler(eventName, root, handler, true, "high+1000") then
                attached[eventName] = handler
            end
        end
    end
end

local function detachRulesFor(resourceName)
    for eventName, rule in pairs(compiledRules) do
        if rule.resource == resourceName and attached[eventName] then
            removeEventHandler(eventName, root, attached[eventName])
            attached[eventName] = nil
        end
    end
end

local function init()
    for eventName, rule in pairs(GuardTables.event_rules) do
        if type(rule.resource) == "string" then
            compiledRules[eventName] = GuardValidator.compile(rule)
        else
            outputDebugString("[rp_guard] la regla de '" .. eventName .. "' necesita el campo resource", 2)
        end
    end
    local seen = {}
    for _, rule in pairs(compiledRules) do
        if not seen[rule.resource] then
            seen[rule.resource] = true
            local res = getResourceFromName(rule.resource)
            if res and getResourceState(res) == "running" then attachRulesFor(rule.resource) end
        end
    end
end

addEventHandler("onResourceStart", root, function(startedResource)
    if startedResource ~= resource then attachRulesFor(getResourceName(startedResource)) end
end)

addEventHandler("onResourceStop", root, function(stoppedResource)
    if stoppedResource ~= resource then detachRulesFor(getResourceName(stoppedResource)) end
end)

addEventHandler("onPlayerQuit", root, function() buckets[source] = nil end)

addEventHandler("onPlayerTriggerInvalidEvent", root, function(eventName, isAdded, isRemote)
    if not Guard.cfg.events_enabled then return end
    local code = (isAdded and not isRemote) and "invalid_event_not_remote" or "invalid_event_missing"
    Guard.flag(source, "events", code, nil, { event = eventName, added = isAdded, remote = isRemote })
end)

addEventHandler("onPlayerTriggerEventThreshold", root, function(lastEventName)
    if not Guard.cfg.events_enabled then return end
    Guard.flag(source, "events", "event_flood", nil, { last_event = lastEventName })
end)

Guard.registerModule({ name = "events", enabledKey = "events_enabled", init = init })
