local webhookURL = "https://discord.com/api/webhooks/1433536149317619742/OBVDeyZxENg4Tx8CKZjxFQ20XRJqtNxCL0EZVN25bZXFDLuohS50p5o-gtGFu3C3kfd8"
local embedConfig = {}
local policeTimes = {}

addEventHandler("onResourceStart", resourceRoot, function()
    local file = fileOpen("embed_config.json")
    if file then
        local json = fileRead(file, fileGetSize(file))
        embedConfig = fromJSON(json) or {}
        fileClose(file)
        outputDebugString("[LABORPD] Configuracion cargada correctamente.")
    else
        outputDebugString("[LABORPD] No se encontro embed_config.json", 1)
    end
end)

local function horaLocal()
    local t = getRealTime().timestamp - (3 * 3600)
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

    local color = (embedType == "online") and embedConfig.online_color or embedConfig.offline_color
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
        if type(errno) == "number" and errno == 0 then
        end
    end)
end

addEventHandler("onPlayerLogin", root, function(_, acc)
    local total = getAccountData(acc, "police.totalTime") or 0
    setElementData(source, "totalPoliceTime", tonumber(total))
end)

local function guardarTiempo(player)
    local acc = getPlayerAccount(player)
    if not acc or isGuestAccount(acc) then return end
    local total = getElementData(player, "totalPoliceTime") or 0
    setAccountData(acc, "police.totalTime", total)
end

addEventHandler("onPlayerQuit", root, function(reason)
    if not exports.factions:isPlayerInFaction(source, 1) then return end
    if not getElementData(source, "duty") then return end

    local now = getRealTime().timestamp
    local name = exports.players:getCharacterName(source) or getPlayerName(source):gsub("_", " ")
    local startTime = policeTimes[source] or now
    local duracion = now - startTime
    local total = (getElementData(source, "totalPoliceTime") or 0) + duracion
    local acc = getPlayerAccount(source)
    if acc and not isGuestAccount(acc) then
        setAccountData(acc, "police.totalTime", total)
    end

    guardarTiempo(source)

    setTimer(function()
        sendEmbed("offline", {
            officerName = name,
            startTime = os.date("!%H:%M:%S", startTime - 10800),
            endTime = horaLocal(),
            duration = string.format("%dh %dm", math.floor(duracion / 3600), math.floor((duracion % 3600) / 60)),
            total = string.format("%dh %dm", math.floor(total / 3600), math.floor((total % 3600) / 60))
        })
    end, 1500, 1)
end)

addEventHandler("onElementDataChange", root, function(dataName, oldValue)
    if getElementType(source) ~= "player" then return end
    if dataName ~= "duty" then return end
    if not exports.factions:isPlayerInFaction(source, 1) then return end

    local newValue = getElementData(source, "duty")
    local acc = getPlayerAccount(source)
    if not acc or isGuestAccount(acc) then return end

    local now = getRealTime().timestamp
    local name = exports.players:getCharacterName(source) or getPlayerName(source):gsub("_", " ")

    if newValue and not oldValue then
        policeTimes[source] = now
        sendEmbed("online", {
            officerName = name,
            startTime = horaLocal()
        })
    elseif not newValue and oldValue then
        local startTime = policeTimes[source] or now
        local duracion = now - startTime
        local total = (getElementData(source, "totalPoliceTime") or 0) + duracion
        setElementData(source, "totalPoliceTime", total)
        setAccountData(acc, "police.totalTime", total)
        sendEmbed("offline", {
            officerName = name,
            startTime = os.date("!%H:%M:%S", startTime - 10800),
            endTime = horaLocal(),
            duration = string.format("%dh %dm", math.floor(duracion / 3600), math.floor((duracion % 3600) / 60)),
            total = string.format("%dh %dm", math.floor(total / 3600), math.floor((total % 3600) / 60))
        })
    end
end)
