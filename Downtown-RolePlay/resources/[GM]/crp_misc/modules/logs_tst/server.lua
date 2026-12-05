local webhookURL = "https://discordapp.com/api/webhooks/1436470563572023398/QP7p5N8WuuoqlwzBmeI44QdAEr5XGxBYdlh9bery5qaGejItk-_OJA-ACs_LfmvaODkw"
local embedConfig = {}

local function escapeJSON(text)
    if not text then return "N/A" end
    local s = tostring(text)
    s = s:gsub("\\", "\\\\")
    s = s:gsub("\"", "\\\"")
    s = s:gsub("\n", "\\n")
    return s
end

local function getLocalTimeString()
    local t = getRealTime().timestamp - (5 * 3600)
    local lt = getRealTime(t)
    return string.format("%02d:%02d:%02d", lt.hour, lt.minute, lt.second)
end

local function getLocalDateString()
    local t = getRealTime().timestamp - (5 * 3600)
    local lt = getRealTime(t)
    return string.format("%02d/%02d/%04d", lt.monthday, lt.month + 1, lt.year + 1900)
end

addEventHandler("onResourceStart", resourceRoot, function()
    local file = fileOpen("modules/logs_tst/embed_config_deposito.json")
    if file then
        local json = fileRead(file, fileGetSize(file))
        embedConfig = fromJSON(json) or {}
        fileClose(file)
    end
end)

function sendEmbed(embedType, data)
    if not embedConfig.embeds then return end
    local eConf = embedConfig.embeds[embedType]
    if not eConf then return end
    local fields = {}
    for _, field in ipairs(eConf.fields) do
        local value = data[field.key] or "N/A"
        table.insert(fields, string.format(
            '{"name":"%s","value":"%s","inline":%s}',
            escapeJSON(field.name),
            escapeJSON(value),
            tostring(field.inline or false)
        ))
    end
    local title = eConf.title or "Titulo Desconocido"
    local color = embedConfig.embed_color or 3066993
    local logoURL = embedConfig.logo_url or ""
    local footerText = embedConfig.footer_text or "Sistema de Logs"
    local thumbnailBlock = logoURL ~= "" and string.format('"thumbnail": {"url": "%s"},', logoURL) or ""
    local jsonData = string.format(
        '{"username": "%s","embeds": [{"title": "%s","color": %d,%s"fields":[%s],"footer":{"text":"%s"}}]}',
        escapeJSON(embedConfig.webhook_name or "Logs"),
        escapeJSON(title),
        color,
        thumbnailBlock,
        table.concat(fields, ","),
        escapeJSON(footerText)
    )
    fetchRemote(webhookURL, {
        method = "POST",
        headers = { ["Content-Type"] = "application/json" },
        postData = jsonData
    }, function(responseData, errno)
        if type(errno) == "number" then
            if errno ~= 0 then return end
        elseif type(errno) == "table" and errno.statusCode then
            if errno.statusCode ~= 204 and errno.statusCode ~= 200 then return end
        else
            return
        end
    end)
end

function sendRetireVehicleLog(officerName, vehicleModel, vehicleID)
    local hora = getLocalTimeString()
    local fecha = getLocalDateString()
    sendEmbed("retire_vehicle", {
        officerName = officerName or "—",
        vehicleInfo = string.format("%s (ID: %d)", vehicleModel or "Desconocido", vehicleID or 0),
        time = hora,
        date = fecha
    })
end

addEvent("sendRetireVehicleLog", true)
addEventHandler("sendRetireVehicleLog", root, sendRetireVehicleLog)