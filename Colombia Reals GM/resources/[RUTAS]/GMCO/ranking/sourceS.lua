local rutasFacciones = {}

function cargarDatos()
    local res = exports.sql:query_assoc("SELECT * FROM rutas_ranking")
    if res then
        for _, row in ipairs(res) do
            local fID = row.factionID or row.factionid
            local count = row.rutas
            local fecha = row.ultima_fecha or row.ultima_fecha or ""
            if fID and count then
                rutasFacciones[fID] = {
                    rutas = count,
                    fecha = fecha
                }
            end
        end
    end
end

addEventHandler("onResourceStart", resourceRoot,
function()
    exports.sql:query_free("CREATE TABLE IF NOT EXISTS rutas_ranking (factionID INT PRIMARY KEY, rutas INT DEFAULT 0, ultima_fecha VARCHAR(50) DEFAULT '')")
    local hasUltimaFecha = exports.sql:query_assoc_single(
        "SELECT COUNT(*) AS c FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'rutas_ranking' AND COLUMN_NAME = 'ultima_fecha'"
    )
    if hasUltimaFecha and tonumber(hasUltimaFecha.c) == 0 then
        exports.sql:query_free("ALTER TABLE rutas_ranking ADD COLUMN ultima_fecha VARCHAR(50) DEFAULT ''")
    end
    exports.sql:query_free("CREATE TABLE IF NOT EXISTS rutas_jugadores (charID INT, factionID INT, nombre VARCHAR(100), rutas INT DEFAULT 0, PRIMARY KEY (charID, factionID))")
    cargarDatos()
end)

-- bonusEvery: cada cuántas rutas de esta facción se da el ítem bonus (180). Actualmente fijo en 10.
function sumarRuta(player, factionID, bonusEvery)
    if not factionID or not isElement(player) then
        return false
    end
    factionID = tonumber(factionID)
    if not factionID then
        return false
    end
    bonusEvery = 10

    local charID = exports.players:getCharacterID(player)
    local nombre = getPlayerName(player):gsub("_", " ")

    local tsColombia = getRealTime().timestamp - 5 * 3600
    local tColombia = getRealTime(tsColombia)
    local fecha = string.format("%02d/%02d/%04d %02d:%02d:%02d", tColombia.monthday, tColombia.month + 1, tColombia.year + 1900, tColombia.hour, tColombia.minute, tColombia.second)

    if not rutasFacciones[factionID] then
        rutasFacciones[factionID] = { rutas = 0, fecha = "" }
    end

    rutasFacciones[factionID].rutas = rutasFacciones[factionID].rutas + 1
    rutasFacciones[factionID].fecha = fecha

    local queryStr = string.format("REPLACE INTO rutas_ranking (factionID, rutas, ultima_fecha) VALUES (%d, %d, '%s')", factionID, rutasFacciones[factionID].rutas, fecha)
    exports.sql:query_free(queryStr)

    if charID then
        local queryStr2 = string.format("INSERT INTO rutas_jugadores (charID, factionID, nombre, rutas) VALUES (%d, %d, '%s', 1) ON DUPLICATE KEY UPDATE rutas = rutas + 1, nombre = '%s'", charID, factionID, nombre, nombre)
        exports.sql:query_free(queryStr2)
    end

    exports.items:give(player, 179, 1)
    exports["crp_notify"]:AddSuccess(player, "¡Ruta completada!", "Has completado una ruta y recibes un Sobrecito de Figuras.")

    if charID then
        local totalQuery = string.format(
            "SELECT rutas FROM rutas_jugadores WHERE charID = %d AND factionID = %d",
            charID,
            factionID
        )
        local totalRes = exports.sql:query_assoc(totalQuery)
        local totalRutas = tonumber(totalRes and totalRes[1] and totalRes[1].rutas) or 1
        if totalRutas > 0 and totalRutas % bonusEvery == 0 then
            exports.items:give(player, 180, 1)
            exports["crp_notify"]:AddSuccess(
                player,
                "¡Bonus de rutas!",
                "Has completado " .. totalRutas .. " rutas y recibes un Sobrecito Especial de Figuras."
            )
        end
    end

    return true
end

addEvent("rutas:pedirDatos", true)
addEventHandler("rutas:pedirDatos", resourceRoot,
function()
    local jugador = client
    if not jugador or not getElementData(jugador, "account:gmduty") then
        return
    end
    local datos = {}
    for factionID, info in pairs(rutasFacciones) do
        local name = exports.factions:getFactionName(factionID)
        table.insert(datos, {
            factionID = factionID,
            factionName = name or ("Faccion " .. factionID),
            rutas = info.rutas,
            fecha = info.fecha
        })
    end
    table.sort(datos, function(a, b)
        return a.rutas > b.rutas
    end)
    triggerClientEvent(jugador, "rutas:recibirDatos", resourceRoot, datos)
end)

addEvent("rutas:pedirMiembros", true)
addEventHandler("rutas:pedirMiembros", resourceRoot,
function(factionID)
    local jugador = client
    if not jugador or not factionID or not getElementData(jugador, "account:gmduty") then
        return
    end
    factionID = tonumber(factionID)
    if not factionID then
        return
    end
    local queryStr = string.format("SELECT nombre, rutas FROM rutas_jugadores WHERE factionID = %d ORDER BY rutas DESC LIMIT 8", factionID)
    local res = exports.sql:query_assoc(queryStr)
    triggerClientEvent(jugador, "rutas:recibirMiembros", resourceRoot, factionID, res or {})
end)

addCommandHandler("clearranking",
function(player)
    local canUse = false
    if isElement(player) and getElementType(player) == "player" then
        local groups = exports.players:getGroups(player)
        if groups then
            for _, g in ipairs(groups) do
                if g.displayName == "GameOperator" or g.displayName == "Administrador" or g.displayName == "Desarrollador" then
                    canUse = true
                    break
                end
            end
        end
    else
        canUse = true
    end

    if not canUse then
        outputChatBox("Acceso denegado.", player, 255, 0, 0)
        return
    end

    local staffName = (isElement(player) and getElementType(player) == "player") and getPlayerName(player):gsub("_", " ") or "Console"
    local tsColombia = getRealTime().timestamp - 5 * 3600
    local tColombia = getRealTime(tsColombia)
    local fechaStr = string.format("%02d/%02d/%04d %02d:%02d:%02d", tColombia.monthday, tColombia.month + 1, tColombia.year + 1900, tColombia.hour, tColombia.minute, tColombia.second)

    local resRanking = exports.sql:query_assoc("SELECT * FROM rutas_ranking ORDER BY rutas DESC")
    local rankingMsg = ""
    if resRanking and #resRanking > 0 then
        rankingMsg = "Ranking de Facciones:\n"
        for _, row in ipairs(resRanking) do
            local fID = row.factionID or row.factionid
            local count = row.rutas
            local lastRoute = row.ultima_fecha or "Ninguna"
            local fName = exports.factions:getFactionName(fID) or ("Faccion " .. fID)
            rankingMsg = rankingMsg .. string.format("- %s (ID: %d): %d rutas (Ultima: %s)\n", fName, fID, count, lastRoute)
        end
    else
        rankingMsg = "Ranking de Facciones vacio.\n"
    end

    local resJugadores = exports.sql:query_assoc("SELECT * FROM rutas_jugadores ORDER BY rutas DESC LIMIT 20")
    local jugadoresMsg = ""
    if resJugadores and #resJugadores > 0 then
        jugadoresMsg = "\nTop 20 Jugadores:\n"
        for _, row in ipairs(resJugadores) do
            local name = row.nombre
            local fID = row.factionID or row.factionid
            local count = row.rutas
            local fName = exports.factions:getFactionName(fID) or ("Faccion " .. fID)
            jugadoresMsg = jugadoresMsg .. string.format("- %s en %s: %d rutas\n", name, fName, count)
        end
    else
        jugadoresMsg = "\nRanking de Jugadores vacio.\n"
    end

    local discordPayload = {
        embeds = {
            {
                title = "RANKING REINICIADO",
                color = 16711680,
                description = "El ranking de rutas ha sido reiniciado por un miembro del staff.\n\n**Staff:** " .. staffName .. "\n**Fecha/Hora (Colombia):** " .. fechaStr .. "\n\n**Respaldo:**\n```\n" .. rankingMsg .. jugadoresMsg .. "\n```"
            }
        }
    }

    rutasFacciones = {}

    exports.sql:query_free("DELETE FROM rutas_ranking")
    exports.sql:query_free("DELETE FROM rutas_jugadores")

    local webhookURL = "https://discord.com/api/webhooks/1514803423206441042/aj0-d5xbZkZFFliKa1KznT_pzZ4qQcYCDefqY3BsQO6WuTKCB1SDXyWxlsaXce_96VAP"
    exports.discord_webhooks:sendToURL(webhookURL, discordPayload)

    outputChatBox("El ranking de rutas y jugadores ha sido reiniciado correctamente y se ha enviado el log a Discord.", player, 0, 255, 0)
end)

addCommandHandler("verutas",
function(player)
    if not getElementData(player, "account:gmduty") then
        return
    end
    outputChatBox("Ranking de rutas completadas:", player, 255, 255, 0)
    for factionID, info in pairs(rutasFacciones) do
        local name = exports.factions:getFactionName(factionID) or ("Faccion " .. factionID)
        outputChatBox(name .. ": " .. info.rutas .. " (Ultima: " .. info.fecha .. ")", player, 0, 255, 0)
    end
end)