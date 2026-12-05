--[[
    GMCO - Historial Taxis S.A.S (sqlite)
    Sin render; solo DB + comandos.
]]

local rutasDB = dbConnect("sqlite", "rutas_historial.db")

dbExec(rutasDB, [[
    CREATE TABLE IF NOT EXISTS rutas_historial (
        characterID INTEGER PRIMARY KEY,
        nombre TEXT,
        rutas INTEGER DEFAULT 0,
        primera_ruta INTEGER,
        mejor_tiempo INTEGER
    )
]])

dbExec(rutasDB, [[
    CREATE TABLE IF NOT EXISTS rutas_semanal (
        characterID INTEGER,
        semana INTEGER,
        year INTEGER,
        rutas INTEGER DEFAULT 0,
        PRIMARY KEY (characterID, semana, year)
    )
]])

local function dbColumnExists(db, tableName, columnName)
    local qh = dbQuery(db, ("PRAGMA table_info(%s)"):format(tableName))
    local rows = qh and dbPoll(qh, -1)
    if not rows then return false end
    for _, row in ipairs(rows) do
        if row.name == columnName then
            return true
        end
    end
    return false
end

if not dbColumnExists(rutasDB, "rutas_historial", "primera_ruta") then
    dbExec(rutasDB, "ALTER TABLE rutas_historial ADD COLUMN primera_ruta INTEGER")
end
if not dbColumnExists(rutasDB, "rutas_historial", "mejor_tiempo") then
    dbExec(rutasDB, "ALTER TABLE rutas_historial ADD COLUMN mejor_tiempo INTEGER")
end

local function getCurrentWeekAndYear()
    local t = getRealTime()
    local yday = t.yearday
    local year = t.year + 1900
    local week = math.floor((yday + 7 - (t.weekday or 0)) / 7)
    return week, year
end

local function getRango(rutas)
    rutas = tonumber(rutas) or 0
    if rutas >= 500 then return "Leyenda"
    elseif rutas >= 300 then return "Veterano"
    elseif rutas >= 100 then return "VIP"
    elseif rutas >= 50 then return "Profesional"
    elseif rutas >= 20 then return "Junior"
    else return "Novato"
    end
end

local function sumarRuta(player, routeTime)
    if not isElement(player) or getElementType(player) ~= "player" then return end
    local charID = exports.players:getCharacterID(player)
    if not charID then return end

    local nombre = getPlayerName(player)
    local now = getRealTime().timestamp

    local qh = dbQuery(rutasDB, "SELECT rutas, primera_ruta, mejor_tiempo FROM rutas_historial WHERE characterID = ?", charID)
    local result = dbPoll(qh, -1)

    if result and #result > 0 then
        local currentBest = result[1].mejor_tiempo
        local newBest = currentBest
        if routeTime and (not currentBest or routeTime < currentBest) then
            newBest = routeTime
        end
        dbExec(rutasDB, "UPDATE rutas_historial SET rutas = rutas + 1, nombre = ?, mejor_tiempo = ? WHERE characterID = ?", nombre, newBest, charID)
        if not result[1].primera_ruta then
            dbExec(rutasDB, "UPDATE rutas_historial SET primera_ruta = ? WHERE characterID = ?", now, charID)
        end
    else
        dbExec(rutasDB, "INSERT INTO rutas_historial (characterID, nombre, rutas, primera_ruta, mejor_tiempo) VALUES (?, ?, 1, ?, ?)", charID, nombre, now, routeTime)
    end

    local week, year = getCurrentWeekAndYear()
    local qh2 = dbQuery(rutasDB, "SELECT rutas FROM rutas_semanal WHERE characterID = ? AND semana = ? AND year = ?", charID, week, year)
    local res2 = dbPoll(qh2, -1)
    if res2 and #res2 > 0 then
        dbExec(rutasDB, "UPDATE rutas_semanal SET rutas = rutas + 1 WHERE characterID = ? AND semana = ? AND year = ?", charID, week, year)
    else
        dbExec(rutasDB, "INSERT INTO rutas_semanal (characterID, semana, year, rutas) VALUES (?, ?, ?, 1)", charID, week, year)
    end
end

function registrarRutaHistorial(player, routeTime)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    if not exports.factions:isPlayerInFaction(player, 19) then
        return false
    end
    sumarRuta(player, routeTime)
    return true
end

addEvent("sumarRutaTaxis", true)
addEventHandler("sumarRutaTaxis", root, function(player)
    if client and client ~= player then return end
    registrarRutaHistorial(player or source)
end)

addCommandHandler("verrutas", function(player)
    if not isElement(player) then return end
    if not exports.factions:isPlayerInFaction(player, 19) then
        outputChatBox("Solo miembros de Taxis S.A.S pueden usar /verrutas.", player, 255, 0, 0)
        return
    end

    local qh = dbQuery(rutasDB, "SELECT characterID, nombre, rutas, mejor_tiempo FROM rutas_historial ORDER BY rutas DESC LIMIT 15")
    local result = dbPoll(qh, -1)
    if not result or #result == 0 then
        outputChatBox("No hay rutas registradas aún.", player, 255, 0, 0)
        return
    end

    outputChatBox("=== Top Taxis S.A.S ===", player, 0, 200, 255)
    for i, row in ipairs(result) do
        local rango = getRango(row.rutas)
        outputChatBox(("#%d %s — %d rutas (%s)"):format(i, row.nombre or "?", row.rutas or 0, rango), player, 255, 255, 255)
    end
end)

addCommandHandler("misrutas", function(player)
    if not isElement(player) then return end
    if not exports.factions:isPlayerInFaction(player, 19) then
        outputChatBox("Solo miembros de Taxis S.A.S pueden usar /misrutas.", player, 255, 0, 0)
        return
    end
    local charID = exports.players:getCharacterID(player)
    if not charID then return end

    local qh = dbQuery(rutasDB, "SELECT rutas, primera_ruta, mejor_tiempo FROM rutas_historial WHERE characterID = ?", charID)
    local result = dbPoll(qh, -1)
    local week, year = getCurrentWeekAndYear()
    local qh2 = dbQuery(rutasDB, "SELECT rutas FROM rutas_semanal WHERE characterID = ? AND semana = ? AND year = ?", charID, week, year)
    local res2 = dbPoll(qh2, -1)
    local semana = (res2 and res2[1] and res2[1].rutas) or 0

    if result and result[1] then
        local row = result[1]
        outputChatBox(("Tus rutas: %d | Semana: %d | Rango: %s"):format(row.rutas or 0, semana, getRango(row.rutas)), player, 0, 255, 150)
    else
        outputChatBox("Aún no tienes rutas registradas.", player, 255, 200, 0)
    end
end)
