local webhookURL = "https://discord.com/api/webhooks/1475572562887966741/tAxK_37rV1UiCwu3bkuft8QzEkhUdEbAUkgDJNuHqlOEVcps98nmuV1u-nOdvWWMCTKn"
local embedConfig = {}
local staffTimes = {}

local LOCAL_TIME_OFFSET_SECONDS = -(5 * 3600)
local weeklyTimer = nil

local allowedGroups = {
"Desarrollador",
"Administrador",
"Moderador",
"GameOperator",
"EncargadoSupremo",
"EncargadodeStaff",
"SupervisordeEncargados",
"EncargadoEventos",
"EncargadodeCreadoresdeContenido",
"EncargadoFaccLegales",
"EncargadoFaccIlegales",
"Helper"
}

function getLocalTimeString()
    local t = getRealTime().timestamp + LOCAL_TIME_OFFSET_SECONDS
    local lt = getRealTime(t)
    return string.format("%02d:%02d:%02d", lt.hour, lt.minute, lt.second)
end

function jsonEscape(str)
    str = tostring(str or "")
    str = str:gsub("\\", "\\\\")
    str = str:gsub('"', '\\"')
    str = str:gsub("\r", "\\r")
    str = str:gsub("\n", "\\n")
    str = str:gsub("\t", "\\t")
    return str
end

function isAccountStaff(accName)
    if not accName or accName == "" then return false end
    for _, groupName in ipairs(allowedGroups) do
        local group = aclGetGroup(groupName)
        if group and isObjectInACLGroup("user." .. accName, group) then
            return true
        end
    end
    return false
end

function isPlayerStaff(player)
    local acc = getPlayerAccount(player)
    if not acc or isGuestAccount(acc) then return false end
    local accName = getAccountName(acc)
    for _, groupName in ipairs(allowedGroups) do
        local group = aclGetGroup(groupName)
        if group and isObjectInACLGroup("user." .. accName, group) then
            return true
        end
    end
    return false
end

function sendEmbed(embedType, data)
    if not embedConfig.embeds then return end
    local eConf = embedConfig.embeds[embedType]
    if not eConf then return end

    local fields = {}
    for _, f in ipairs(eConf.fields) do
        local value = data[f.key] or "—"
        value = jsonEscape(value)
        table.insert(fields, string.format('{"name": "%s", "value": "%s", "inline": %s}', jsonEscape(f.name), value, tostring(f.inline)))
    end

    local descriptionBlock = ""
    if data and data.description then
        descriptionBlock = string.format('"description": "%s",', jsonEscape(data.description))
    end

    local color = embedType == "online" and embedConfig.online_color
        or (embedType == "offline" and embedConfig.offline_color
        or (embedType == "weekly" and (embedConfig.weekly_color or embedConfig.online_color)
        or embedConfig.quit_color))
    local thumbnailBlock = ""
    if embedConfig.logo_url then
        thumbnailBlock = string.format('"thumbnail": { "url": "%s" },', jsonEscape(embedConfig.logo_url))
    end

    local jsonData = string.format([[
{
"username": "%s",
"embeds": [{
"title": "%s",
%s
%s
"color": %d,
"fields": [%s],
"footer": { "text": "%s" }
}]
}
]],
    jsonEscape(embedConfig.webhook_name or ""),
    jsonEscape(eConf.title or ""),
    thumbnailBlock,
    descriptionBlock,
    color,
    table.concat(fields, ","),
    jsonEscape(embedConfig.footer_text or "")
    )

    fetchRemote(webhookURL, {
        method = "POST",
        headers = { ["Content-Type"] = "application/json" },
        postData = jsonData
    }, function() end)
end

function formatDurationHM(seconds)
    seconds = tonumber(seconds) or 0
    if seconds < 0 then seconds = 0 end
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    return string.format("%dh %dm", h, m)
end

function buildWeeklyReport()
    local entries = {}
    local rows = exports["sql"]:query_assoc("SELECT account, lastName, weeklyTime FROM staff_hours WHERE weeklyTime > 0")
    if rows then
        for _, row in ipairs(rows) do
            table.insert(entries, { name = row.lastName or row.account, total = tonumber(row.weeklyTime) or 0, acc = getAccount(row.account) })
        end
    end

    table.sort(entries, function(a, b) return a.total > b.total end)

    if #entries == 0 then
        return "No hay horas acumuladas esta semana.", entries
    end

    local lines = {}
    for _, e in ipairs(entries) do
        table.insert(lines, string.format("• %s — %s", e.name, formatDurationHM(e.total)))
    end

    local description = table.concat(lines, "\n")
    if #description > 3900 then
        description = description:sub(1, 3900) .. "\n…"
    end
    return description, entries
end

function resetWeeklyHours(entries)
    exports["sql"]:query_free("UPDATE staff_hours SET weeklyTime = 0")
    for _, e in ipairs(entries or {}) do
        if e.acc then
            setAccountData(e.acc, "staff.totalTime", 0)
        end
    end

    for _, player in ipairs(getElementsByType("player")) do
        local acc = getPlayerAccount(player)
        if acc and not isGuestAccount(acc) then
            local accName = getAccountName(acc)
            if isAccountStaff(accName) then
                setElementData(player, "totalStaffTime", 0)

                if getElementData(player, "account:gmduty") then
                    staffTimes[player] = getRealTime().timestamp
                end
            end
        end
    end
end

function runWeeklyReportAndReset()
    local now = getRealTime().timestamp

    for _, player in ipairs(getElementsByType("player")) do
        if getElementData(player, "account:gmduty") then
            local acc = getPlayerAccount(player)
            if acc and not isGuestAccount(acc) then
                local accName = getAccountName(acc)
                if isAccountStaff(accName) then
                    local startTime = staffTimes[player]
                    if startTime then
                        local duration = now - startTime
                        addPlayerStaffTime(player, duration, startTime, now)
                        staffTimes[player] = now
                    end
                end
            end
        end
    end

    local description, entries = buildWeeklyReport()
    sendEmbed("weekly", { description = description, time = getLocalTimeString() })
    resetWeeklyHours(entries)
end

function scheduleWeeklyReport()
    if weeklyTimer and isTimer(weeklyTimer) then
        killTimer(weeklyTimer)
        weeklyTimer = nil
    end

    local weekday = tonumber(embedConfig.weekly_report_weekday)
    if weekday == nil then weekday = 6 end
    local hour = tonumber(embedConfig.weekly_report_hour)
    if hour == nil then hour = 9 end
    local minute = tonumber(embedConfig.weekly_report_minute)
    if minute == nil then minute = 0 end

    local utcNow = getRealTime().timestamp
    local localNowTs = utcNow + LOCAL_TIME_OFFSET_SECONDS
    local lt = getRealTime(localNowTs)

    local secondsSinceMidnight = (lt.hour * 3600) + (lt.minute * 60) + lt.second
    local localMidnightTs = localNowTs - secondsSinceMidnight

    local daysToAdd = (weekday - lt.weekday + 7) % 7
    if daysToAdd == 0 then
        if (lt.hour > hour) or (lt.hour == hour and lt.minute >= minute) then
            daysToAdd = 7
        end
    end

    local targetLocalTs = localMidnightTs + (daysToAdd * 86400) + (hour * 3600) + (minute * 60)
    local targetUtc = targetLocalTs - LOCAL_TIME_OFFSET_SECONDS
    local delaySeconds = math.max(5, targetUtc - utcNow)

    weeklyTimer = setTimer(function()
        runWeeklyReportAndReset()
        scheduleWeeklyReport()
    end, delaySeconds * 1000, 1)
end

function resetAllStaffTime()
    exports["sql"]:query_free("UPDATE staff_hours SET weeklyTime = 0")

    local resetAccounts = 0
    local res = exports["sql"]:query_assoc_single("SELECT COUNT(*) as cnt FROM staff_hours")
    if res then
        resetAccounts = tonumber(res.cnt) or 0
    end

    for _, player in ipairs(getElementsByType("player")) do
        local acc = getPlayerAccount(player)
        if acc and not isGuestAccount(acc) then
            local accName = getAccountName(acc)
            if isAccountStaff(accName) then
                setAccountData(acc, "staff.totalTime", 0)
                setElementData(player, "totalStaffTime", 0)

                if getElementData(player, "account:gmduty") then
                    staffTimes[player] = getRealTime().timestamp
                else
                    staffTimes[player] = nil
                end
            end
        end
    end

    return resetAccounts
end

function canPlayerResetTime(player)
    local isConsole = (not player) or (player == root) or (not isElement(player))
    if isConsole then return true end

    local acc = getPlayerAccount(player)
    if not acc or isGuestAccount(acc) then return false end

    local accName = getAccountName(acc)
    local isAdm = false
    local grpAdmin = aclGetGroup("Administrador")
    if grpAdmin and isObjectInACLGroup("user." .. accName, grpAdmin) then
        isAdm = true
    end
    local grpDev = aclGetGroup("Desarrollador")
    if grpDev and isObjectInACLGroup("user." .. accName, grpDev) then
        isAdm = true
    end

    if not isAdm then return false end

    if not getElementData(player, "account:gmduty") then
        return false, "duty"
    end

    return true
end

addCommandHandler("resetstafftime", function(player)
    local isConsole = (not player) or (player == root) or (not isElement(player))
    if not isConsole then
        local allowed, err = canPlayerResetTime(player)
        if not allowed then
            if err == "duty" then
                outputChatBox("Debes estar en servicio (duty) para usar este comando.", player, 255, 80, 80)
            else
                outputChatBox("No tienes permiso para usar este comando.", player, 255, 80, 80)
            end
            return
        end
    end

    local count = resetAllStaffTime()
    local msg = string.format("LaborStaff: horas reseteadas para %d cuentas staff.", count)

    if isConsole then
        outputServerLog(msg)
    else
        outputChatBox(msg, player, 80, 255, 80)
    end
end)

addCommandHandler("resethorasstaff", function(player)
    executeCommandHandler("resetstafftime", player)
end)

function guardarTiempo(player)
    local acc = getPlayerAccount(player)
    if not acc or isGuestAccount(acc) then return end
    local total = getElementData(player, "totalStaffTime") or 0
    setAccountData(acc, "staff.totalTime", total)
end

function saveStaffSession(player, duration, startTime, endTime)
    local acc = getPlayerAccount(player)
    if not acc or isGuestAccount(acc) then return end
    local accName = getAccountName(acc)
    local lastName = exports.players:getCharacterName(player) or getPlayerName(player):gsub("_", " ")

    local t = getRealTime(endTime + LOCAL_TIME_OFFSET_SECONDS)
    local dateStr = string.format("%04d-%02d-%02d", t.year + 1900, t.month + 1, t.monthday)

    exports["sql"]:query_free("INSERT INTO staff_session_logs (account, lastName, startTime, endTime, duration, date_string) VALUES ('%s', '%s', %d, %d, %d, '%s')",
        accName, lastName, startTime, endTime, duration, dateStr)

    exports["sql"]:query_free("INSERT INTO staff_hours (account, lastName, dailyTime, weeklyTime, totalTime) VALUES ('%s', '%s', %d, %d, %d) ON DUPLICATE KEY UPDATE lastName = '%s', dailyTime = dailyTime + %d, weeklyTime = weeklyTime + %d, totalTime = totalTime + %d",
        accName, lastName, duration, duration, duration, lastName, duration, duration, duration)
end

function addPlayerStaffTime(player, duration, startTime, endTime)
    if duration <= 0 then return end
    local acc = getPlayerAccount(player)
    if not acc or isGuestAccount(acc) then return end
    local accName = getAccountName(acc)

    local currentWeekly = (getElementData(player, "totalStaffTime") or 0) + duration
    setElementData(player, "totalStaffTime", currentWeekly)
    setAccountData(acc, "staff.totalTime", currentWeekly)

    local currentTotal = (getElementData(player, "totalAccumulatedStaffTime") or 0) + duration
    setElementData(player, "totalAccumulatedStaffTime", currentTotal)

    saveStaffSession(player, duration, startTime, endTime)
end

addEventHandler("onResourceStart", resourceRoot, function()
    local file = fileOpen("embed_config.json")
    if file then
        local json = fileRead(file, fileGetSize(file))
        embedConfig = fromJSON(json) or {}
        fileClose(file)
    end

    if embedConfig.webhook_url and embedConfig.webhook_url ~= "" then
        webhookURL = embedConfig.webhook_url
    end

    exports["sql"]:query_free("CREATE TABLE IF NOT EXISTS staff_hours (account VARCHAR(100) UNIQUE, lastName VARCHAR(100), dailyTime INT DEFAULT 0, weeklyTime INT DEFAULT 0, totalTime INT DEFAULT 0)")
    exports["sql"]:query_free("CREATE TABLE IF NOT EXISTS staff_session_logs (id INT AUTO_INCREMENT PRIMARY KEY, account VARCHAR(100), lastName VARCHAR(100), startTime INT, endTime INT, duration INT, date_string VARCHAR(20))")

    scheduleWeeklyReport()
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for _, player in ipairs(getElementsByType("player")) do
        if getElementData(player, "account:gmduty") then
            local acc = getPlayerAccount(player)
            if acc and not isGuestAccount(acc) then
                local startTime = staffTimes[player]
                if startTime then
                    local now = getRealTime().timestamp
                    local duration = now - startTime
                    addPlayerStaffTime(player, duration, startTime, now)
                end
            end
        end
    end
end)

addEventHandler("onPlayerLogin", root, function(_, acc)
    local player = source
    local accName = getAccountName(acc)

    if isAccountStaff(accName) then
        local lastName = exports.players:getCharacterName(player) or getPlayerName(player):gsub("_", " ")
        local res = exports["sql"]:query_assoc_single("SELECT weeklyTime, totalTime FROM staff_hours WHERE account = '%s' LIMIT 1", accName)
        local weekly = 0
        local total = 0
        if res then
            weekly = tonumber(res.weeklyTime) or 0
            total = tonumber(res.totalTime) or 0
        else
            exports["sql"]:query_free("INSERT INTO staff_hours (account, lastName, dailyTime, weeklyTime, totalTime) VALUES ('%s', '%s', 0, 0, 0)", accName, lastName)
        end
        setElementData(player, "totalStaffTime", weekly)
        setElementData(player, "totalAccumulatedStaffTime", total)
    else
        setElementData(player, "totalStaffTime", 0)
        setElementData(player, "totalAccumulatedStaffTime", 0)
    end

    local now = getRealTime().timestamp
    setTimer(function()
        if not isElement(player) then return end
        local isDuty = getElementData(player, "account:gmduty")
        if isDuty then
            local name = exports.players:getCharacterName(player) or getPlayerName(player):gsub("_", " ")
            setAccountData(acc, "staff.lastName", name)
            staffTimes[player] = now 
            sendEmbed("online", {
                staffName = accName,
                characterName = name,
                startTime = os.date("!%H:%M:%S", now + LOCAL_TIME_OFFSET_SECONDS)
            })
        end
    end, 2000, 1)
end)

addEventHandler("onPlayerLogout", root, function(acc)
    if not acc then return end
end)

addEventHandler("onPlayerQuit", root, function(reason)
    local acc = getPlayerAccount(source)
    if not acc or isGuestAccount(acc) then 
        guardarTiempo(source)
        return 
    end
    local accName = getAccountName(acc)

    local isDuty = getElementData(source, "account:gmduty")
    local now = getRealTime().timestamp
    local name = exports.players:getCharacterName(source) or getPlayerName(source):gsub("_", " ")
    setAccountData(acc, "staff.lastName", name)

    if isDuty then
        local startTime = staffTimes[source] or now
        local duration = now - startTime
        addPlayerStaffTime(source, duration, startTime, now)
        staffTimes[source] = nil

        local total = getElementData(source, "totalStaffTime") or 0
        setTimer(function()
            sendEmbed("offline", {
                staffName = accName,
                characterName = name,
                startTime = os.date("!%H:%M:%S", startTime + LOCAL_TIME_OFFSET_SECONDS),
                endTime = getLocalTimeString(),
                duration = formatDurationHM(duration),
                total = formatDurationHM(total)
            })
        end, 1500, 1)
    else
        sendEmbed("quit", {
            staffName = accName,
            characterName = name,
            time = getLocalTimeString()
        })
    end

    guardarTiempo(source)
end)

addEventHandler("onElementDataChange", root, function(dataName, oldValue)
    if getElementType(source) ~= "player" then return end
    if dataName ~= "account:gmduty" then return end

    local acc = getPlayerAccount(source)
    if not acc or isGuestAccount(acc) then return end
    local accName = getAccountName(acc)

    local newValue = getElementData(source, "account:gmduty")
    local now = getRealTime().timestamp
    local name = exports.players:getCharacterName(source) or getPlayerName(source):gsub("_", " ")
    setAccountData(acc, "staff.lastName", name)

    if newValue and not oldValue then
        staffTimes[source] = now
        sendEmbed("online", {
            staffName = accName,
            characterName = name,
            startTime = os.date("!%H:%M:%S", now + LOCAL_TIME_OFFSET_SECONDS)
        })
    elseif not newValue and oldValue then
        local startTime = staffTimes[source] or now
        local duration = now - startTime
        addPlayerStaffTime(source, duration, startTime, now)
        staffTimes[source] = nil

        local total = getElementData(source, "totalStaffTime") or 0
        sendEmbed("offline", {
            staffName = accName,
            characterName = name,
            startTime = os.date("!%H:%M:%S", startTime + LOCAL_TIME_OFFSET_SECONDS),
            endTime = os.date("!%H:%M:%S", now + LOCAL_TIME_OFFSET_SECONDS),
            duration = formatDurationHM(duration),
            total = formatDurationHM(total)
        })
    end
end)