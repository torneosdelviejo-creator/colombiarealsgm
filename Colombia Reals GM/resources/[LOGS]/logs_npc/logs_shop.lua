local webhookURL = "https://discordapp.com/api/webhooks/1437218070996451359/7DF8-ymisMUWjwB89zbCvFhWQ3hiqOTQ9CRSC8po02YFakhrkwNYWtLM3FGYnt1qwABJ"
local embedConfig = {}

addEventHandler("onResourceStart", resourceRoot, function()
    local file = fileOpen("embed_config_shops.json")
    if file then
        local json = fileRead(file, fileGetSize(file))
        embedConfig = fromJSON(json) or {}
        fileClose(file)
        outputDebugString("[Logs Shops] Configuración cargada correctamente.")
    else
        outputDebugString("[Logs Shops] No se encontró embed_config_shops.json", 1)
    end
end)

local function getLocalDate()
    local t = getRealTime().timestamp - (5 * 3600)
    local lt = getRealTime(t)
    return string.format("%02d/%02d/%04d", lt.monthday, lt.month + 1, lt.year + 1900)
end

local function getLocalTime()
    local t = getRealTime().timestamp - (5 * 3600)
    local lt = getRealTime(t)
    return string.format("%02d:%02d:%02d", lt.hour, lt.minute, lt.second)
end

local function sendEmbed(embedType, data)
    if not embedConfig.embeds then return end
    local eConf = embedConfig.embeds[embedType]
    if not eConf then return end
    local fields = {}
    for _, f in ipairs(eConf.fields) do
        local value = data[f.key] or "—"
        table.insert(fields, string.format('{"name": "%s", "value": "%s", "inline": %s}', f.name, value, tostring(f.inline)))
    end
    local color = embedConfig.embed_color or 15844367
    local thumbnail = embedConfig.logo_url and string.format('"thumbnail": { "url": "%s" },', embedConfig.logo_url) or ""
    local jsonData = string.format([[{
        "username": "%s",
        "embeds": [{
            "title": "%s",
            %s
            "color": %d,
            "fields": [%s],
            "footer": { "text": "%s" }
        }]
    }]],
    embedConfig.webhook_name,
    eConf.title,
    thumbnail,
    color,
    table.concat(fields, ","),
    embedConfig.footer_text)
    fetchRemote(webhookURL, {
        method = "POST",
        headers = { ["Content-Type"] = "application/json" },
        postData = jsonData
    }, function(_, errno)
        if type(errno) == "number" and errno ~= 0 then
            outputDebugString("[Logs Shops] Error al enviar log a Discord (" .. tostring(errno) .. ")", 1)
        end
    end)
end

function sendCreateShopLog(player, shopName, shopID, x, y, z)
    if not isElement(player) then return end
    local characterName = exports.players:getCharacterName(player) or getPlayerName(player):gsub("_", " ")
    local fecha = getLocalDate()
    local hora = getLocalTime()
    local location = string.format("X: %.2f, Y: %.2f, Z: %.2f", x or 0, y or 0, z or 0)
    sendEmbed("create_shop", {
        creatorName = characterName,
        shopName = shopName or "Sin Nombre",
        shopID = tostring(shopID or "N/A"),
        date = fecha,
        time = hora,
        location = location
    })
end

addEvent("sendCreateShopLog", true)
addEventHandler("sendCreateShopLog", root, sendCreateShopLog)