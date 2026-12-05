LogCfg = LogCfg or {
    -- false = solo violaciones del AC en consola; true = cada cambio de elementData
    elementDataLogAll = false,
    sendDiscord = true,
}

local function formatElement(value, depth)
    depth = depth or 0
    if depth > 5 then
        return "..."
    end

    local valueType = type(value)
    if valueType == "nil" then
        return "nil"
    elseif valueType == "boolean" or valueType == "number" then
        return tostring(value)
    elseif valueType == "string" then
        if #value > 240 then
            return value:sub(1, 240) .. "..."
        end
        return value
    elseif valueType == "userdata" and isElement(value) then
        local elementType = getElementType(value)
        if elementType == "player" then
            return (getPlayerName(value) or "?") .. " [player]"
        end
        if elementType == "vehicle" then
            return "vehicle:" .. tostring(getElementModel(value))
        end
        return elementType
    elseif valueType == "table" then
        if value.embeds or value.content or value.username then
            local ok, encoded = pcall(toJSON, value, true)
            if ok and type(encoded) == "string" then
                if encoded:sub(1, 1) == "[" then
                    encoded = encoded:sub(2, -2)
                end
                if #encoded > 900 then
                    return encoded:sub(1, 900) .. "..."
                end
                return encoded
            end
        end

        local bits = {}
        for k, v in pairs(value) do
            bits[#bits + 1] = tostring(k) .. "=" .. formatElement(v, depth + 1)
        end
        table.sort(bits)
        return "{" .. table.concat(bits, ", ") .. "}"
    end

    return tostring(value)
end

local function safeToString(value)
    if value == nil then
        return ""
    end
    return formatElement(value)
end

local function tableHasViolationHint(message)
    if type(message) ~= "table" then
        return true
    end

    local direct = message.failReason or message.reason or message["Fail Reason"] or message.punish
    if direct ~= nil and direct ~= false and direct ~= "" then
        return true
    end

    for k, v in pairs(message) do
        local key = tostring(k):lower()
        if key:find("fail", 1, true) or key:find("invalid", 1, true) or key:find("punish", 1, true) then
            if v ~= nil and v ~= false and v ~= "" then
                return true
            end
        end
        if type(v) == "string" then
            local lower = v:lower()
            if lower:find("invalid", 1, true) or lower:find("missing", 1, true) or lower:find("alterar", 1, true) then
                return true
            end
        end
    end

    if type(message.embeds) == "table" then
        for i = 1, #message.embeds do
            local embed = message.embeds[i]
            if type(embed) == "table" then
                local title = tostring(embed.title or ""):lower()
                local desc = tostring(embed.description or ""):lower()
                if title:find("fail", 1, true) or title:find("invalid", 1, true)
                    or desc:find("fail", 1, true) or desc:find("invalid", 1, true) then
                    return true
                end
            end
        end
    end

    return false
end

local function shouldLogElementData(message)
    if LogCfg.elementDataLogAll then
        return true
    end
    return tableHasViolationHint(message)
end

local function sendDiscordWebhook(category, message)
    if LogCfg.sendDiscord == false then
        return false
    end
    if type(WEB_HOOKS) ~= "table" then
        return false
    end

    local url = WEB_HOOKS[category]
    if type(url) ~= "string" or url == "" then
        return false
    end

    local payload
    if type(message) == "table" and (message.embeds or message.content) then
        payload = message
    else
        local content = safeToString(message)
        if content == "" then
            return false
        end
        payload = { content = content:sub(1, 1900) }
    end

    local postData = toJSON(payload, true)
    if type(postData) == "string" and postData:sub(1, 1) == "[" then
        postData = postData:sub(2, -2)
    end

    fetchRemote(url, {
        queueName = "logs_" .. tostring(category),
        connectionAttempts = 2,
        connectTimeout = 8000,
        method = "POST",
        headers = { ["Content-Type"] = "application/json" },
        postData = postData,
    }, function() end)

    return true
end

local function extractInvalidEventName(message)
    if type(message) ~= "table" then
        return nil
    end
    local fields = message.fields or (message.embeds and message.embeds[1] and message.embeds[1].fields)
    if type(fields) ~= "table" then
        return nil
    end
    for _, field in pairs(fields) do
        if type(field) == "table" and type(field.value) == "string" then
            local ev = field.value:match("Evento:%s*%*?%*?([%w%:_%-]+)")
            if ev then
                return ev
            end
        end
    end
    local encoded = safeToString(message)
    return encoded:match("Evento:%s*%*?%*?([%w%:_%-]+)")
end

local function shortConsoleSummary(category, message)
    if type(message) == "table" then
        local title = message.title or (message.embeds and message.embeds[1] and message.embeds[1].title)
        local ev = extractInvalidEventName(message)
        if ev then
            return string.format("%s event=%s", tostring(title or category), ev)
        end
        if title then
            return tostring(title)
        end
    end
    local full = safeToString(message)
    if #full > 160 then
        return full:sub(1, 160) .. "..."
    end
    return full
end

function addLogMessage(category, message)
    local cat = safeToString(category)
    if cat == "" then
        cat = "general"
    end

    if cat == "elementDataLog" and not shouldLogElementData(message) then
        return true
    end

    if cat == "invalidEvent" then
        local ev = extractInvalidEventName(message)
        if ev and LogCfg.ignoreInvalidEvents and LogCfg.ignoreInvalidEvents[ev] then
            return true
        end
    end

    local quiet = LogCfg.quietConsoleCategories and LogCfg.quietConsoleCategories[cat]
    if quiet then
        -- Discord sí; consola solo una línea corta (evita flood en panel web).
        sendDiscordWebhook(cat, message)
        outputServerLog(string.format("[LOGS][%s] %s", cat, shortConsoleSummary(cat, message)))
        return true
    end

    local msg = safeToString(message)
    outputServerLog(string.format("[LOGS][%s] %s", cat, msg))
    sendDiscordWebhook(cat, message)
    return true
end

function discordSendAction(category, message)
    return addLogMessage(category, message)
end

function discordSendCustomAction(webhookKey, title, message)
    local key = safeToString(webhookKey)
    local ttl = safeToString(title)
    local msg = safeToString(message)
    outputServerLog(string.format("[LOGS][DISCORD][%s] %s %s", key, ttl, msg))
    sendDiscordWebhook(key, ttl .. " " .. msg)
    return true
end
