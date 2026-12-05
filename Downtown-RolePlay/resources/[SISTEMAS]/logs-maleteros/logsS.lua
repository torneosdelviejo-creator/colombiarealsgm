local WEBHOOK_MALETERO = "https://discord.com/api/webhooks/1531877180512931900/JIWIfJD2Y2-1wCgmsR9xiwi_wzfq2FL-OEOyf_j2ETAbBElnk5-sjmHg3SEFY3ZSLipc"

function enviarLogDiscord(mensaje)
    local jsonData = toJSON(mensaje, true)
    if string.sub(jsonData, 1, 1) == "[" then
        jsonData = string.sub(jsonData, 2, -2)
    end
    fetchRemote(WEBHOOK_MALETERO, {
        method = "POST",
        headers = {
            ["Content-Type"] = "application/json"
        },
        postData = jsonData,
        connectionAttempts = 2,
        connectTimeout = 10000,
    }, function(responseData, responseInfo)
        if not responseInfo.success then
            outputDebugString("[logs-maleteros] Webhook falló. HTTP " .. tostring(responseInfo.statusCode) .. ": " .. tostring(responseData), 1)
        end
    end)
end

addEvent("onMaleteroItemTakenLog", true)
addEventHandler("onMaleteroItemTakenLog", root, function(jugador, vehicleID, itemID, itemName, itemValue, itemValue2, slot)
    if not (jugador and exports.players:isLoggedIn(jugador)) then return end
    vehicleID = tonumber(vehicleID)
    if not vehicleID then return end
    local charIDActual = exports.players:getCharacterID(jugador)
    if not charIDActual then return end
    local datosDueno = exports.sql:query_assoc_single("SELECT characterID FROM vehicles WHERE vehicleID = " .. vehicleID)
    if not datosDueno then return end
    local duenoCharID = tonumber(datosDueno.characterID)
    if duenoCharID == charIDActual then return end
    if duenoCharID and duenoCharID < 0 then return end
    local nombreIC = getPlayerName(jugador):gsub("_", " ")
    local userID = exports.players:getUserID(jugador)
    local nombreDueno = "Desconocido"
    if duenoCharID and duenoCharID > 0 then
        local name = exports.players:getCharacterName(duenoCharID)
        if name then nombreDueno = name end
    end
    local nombreItem = itemName or exports.items:getName(itemID) or "ID: " .. tostring(itemID)
    local tsColombia = getRealTime().timestamp - 5 * 3600
    local tColombia = getRealTime(tsColombia)
    local fechaStr = string.format("%02d/%02d/%04d %02d:%02d:%02d", tColombia.monthday, tColombia.month + 1, tColombia.year + 1900, tColombia.hour, tColombia.minute, tColombia.second)
    local payload = {
        embeds = {{
            title = "ROBO EN MALETERO",
            color = 15158332,
            fields = {
                { name = "Nombre IC", value = nombreIC, inline = true },
                { name = "User ID", value = tostring(userID), inline = true },
                { name = "Dueno del Vehiculo", value = nombreDueno, inline = true },
                { name = "Vehicle ID", value = tostring(vehicleID), inline = true },
                { name = "Items ID/Name", value = "ID: " .. tostring(itemID) .. " - " .. nombreItem, inline = false }
            },
            footer = { text = "Fecha/Hora: " .. fechaStr }
        }}
    }
    enviarLogDiscord(payload)
end)
