local webhookURL = "https://discord.com/api/webhooks/1433535058685333595/4sA3JAVydmcENT6Gvrp045Fso-h1HAQz9-L1xRTA80IVbQdSQjAV_lVMrzo0Ueo3DOay"
local embedConfig = {}

addEventHandler("onResourceStart", resourceRoot, function()
    local file = fileOpen("modules/logs_arrest/embed_config.json")
    if file then
        local json = fileRead(file, fileGetSize(file))
        embedConfig = fromJSON(json) or {}
        fileClose(file)
        outputDebugString("[LOGS ARREST] ✅ Configuración de embed cargada correctamente.")
    else
        outputDebugString("[LOGS ARREST] ❌ No se pudo cargar embed_config.json", 1)
    end
    outputDebugString("[LOGS ARREST] Sistema de logs de arrestos iniciado correctamente.")
end)

function sendEmbed(embedType, data)
    if not embedConfig.embeds then
        outputDebugString("[LOGS] ❌ No hay 'embeds' definidos en embed_config.json", 1)
        return
    end

    local eConf = embedConfig.embeds[embedType]
    if not eConf then
        outputDebugString("[LOGS] ⚠️ No se encontró configuración para embedType '"..tostring(embedType).."'", 1)
        return
    end

    local fields = {}
    for _, f in ipairs(eConf.fields) do
        local value = data[f.key] or "—"
        table.insert(fields, string.format('{"name": "%s", "value": "%s", "inline": %s}', f.name, value, tostring(f.inline)))
    end

    local color = embedConfig.embed_color or 3447003
    local thumbnailBlock = ""
    if embedConfig.logo_url then
        thumbnailBlock = string.format('"thumbnail": { "url": "%s" },', embedConfig.logo_url)
    end

    local jsonData = string.format([[
    {
      "username": "%s",
      "embeds": [{
        "title": "%s",
        %s
        "color": %d,
        "fields": [%s],
        "footer": { "text": "%s" }
      }]
    }
    ]],
    embedConfig.webhook_name or "Logs",
    eConf.title or "Evento",
    thumbnailBlock,
    color,
    table.concat(fields, ","),
    embedConfig.footer_text or "Sistema de Logs"
    )

    fetchRemote(webhookURL, {
        method = "POST",
        headers = { ["Content-Type"] = "application/json" },
        postData = jsonData
    }, function(responseData, errno)
        if type(errno) == "number" and errno == 0 then
            if responseData and responseData ~= "" then
                local info = fromJSON(responseData)
                if info and info.success then
                    outputDebugString("[LOGS] ✅ Embed enviado correctamente (" .. embedType .. ") [HTTP 204]")
                    return
                end
            end
            outputDebugString("[LOGS] ✅ Embed enviado correctamente (" .. embedType .. ")")
        else
            local errText = type(errno) == "table" and toJSON(errno) or tostring(errno)
            if responseData and responseData ~= "" then
                outputDebugString("[LOGS] ⚠️ Respuesta de Discord: " .. tostring(responseData), 1)
            end
        end
    end)
end

function sendArrestLog(officerName, arrestedName, reason, time)
    if not reason or reason == "" or tostring(reason):gsub("%s+", "") == "" then
        reason = "No se proporcionó una razón de arresto"
    end

    sendEmbed("arrest", {
        officerName = officerName or "—",
        arrestedName = arrestedName or "—",
        reason = reason,
        time = time or "—"
    })
end