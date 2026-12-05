local sesiones = {}
local cache = {}
local temporizadorAfk = nil

function obtenerTimestampActual()
    return getRealTime().timestamp
end

function obtenerCharacterID(jugador)
    return exports.players:getCharacterID(jugador)
end

function obtenerNombrePersonaje(jugador)
    return getPlayerName(jugador):gsub("_", " ")
end

function esPolicia(jugador)
    return exports.factions:isPlayerInFaction(jugador, FACTION_POLICE)
end

function esEjercito(jugador)
    return exports.factions:isPlayerInFaction(jugador, FACTION_ARMY)
end

function obtenerFaccionServicio(jugador)
    if esPolicia(jugador) then return FACTION_POLICE end
    if esEjercito(jugador) then return FACTION_ARMY end
    return false
end

function estaEnDuty(jugador)
    local faccion = obtenerFaccionServicio(jugador)
    if not faccion then return false end
    if faccion == FACTION_POLICE then
        return getElementData(jugador, "duty") and true or false
    end
    return (getElementData(jugador, "duty") or getElementData(jugador, "dutyMari")) and true or false
end

function compartenMismaFaccionServicio(jugadorA, jugadorB)
    if not isElement(jugadorA) or not isElement(jugadorB) then return false end
    if esPolicia(jugadorA) and esPolicia(jugadorB) then return true end
    if esEjercito(jugadorA) and esEjercito(jugadorB) then return true end
    return false
end

function obtenerClaveSemana()
    local tiempo = getRealTime()
    local diaAno = tiempo.yearday or 0
    return string.format("%d-W%02d", tiempo.year + 1900, math.floor(diaAno / 7) + 1)
end

function obtenerClaveDia()
    local tiempo = getRealTime()
    return string.format("%04d-%02d-%02d", tiempo.year + 1900, tiempo.month + 1, tiempo.monthday)
end

function asegurarColumnaBaseDatos(nombreTabla, nombreColumna, definicion)
    local fila = exports.sql:query_assoc_single(
        "SHOW COLUMNS FROM `" .. nombreTabla .. "` LIKE '" .. nombreColumna .. "'"
    )
    if not fila then
        exports.sql:query_free("ALTER TABLE `" .. nombreTabla .. "` ADD COLUMN `" .. nombreColumna .. "` " .. definicion)
    end
end

function asegurarTablasBaseDatos()
    exports.sql:query_free([[
        CREATE TABLE IF NOT EXISTS servicio_duty_totals (
            characterID INT NOT NULL,
            factionID INT NOT NULL,
            totalSeconds INT NOT NULL DEFAULT 0,
            weekSeconds INT NOT NULL DEFAULT 0,
            weekKey VARCHAR(16) NOT NULL DEFAULT '',
            streakDays INT NOT NULL DEFAULT 0,
            lastDutyDay VARCHAR(16) NOT NULL DEFAULT '',
            arrests INT NOT NULL DEFAULT 0,
            cuffs INT NOT NULL DEFAULT 0,
            fines INT NOT NULL DEFAULT 0,
            PRIMARY KEY (characterID, factionID)
        )
    ]])
    exports.sql:query_free([[
        CREATE TABLE IF NOT EXISTS servicio_duty_claims (
            characterID INT NOT NULL,
            factionID INT NOT NULL,
            achievementID VARCHAR(64) NOT NULL,
            claimedAt INT NOT NULL,
            PRIMARY KEY (characterID, factionID, achievementID)
        )
    ]])

    asegurarColumnaBaseDatos("servicio_duty_totals", "cuffs", "INT NOT NULL DEFAULT 0")
    asegurarColumnaBaseDatos("character_to_factions", "joinedAt", "TIMESTAMP NULL DEFAULT NULL")
end

function cargarFilaDatos(characterID, factionID)
    local clave = characterID .. ":" .. factionID
    if cache[clave] then return cache[clave] end

    local fila = exports.sql:query_assoc_single(
        "SELECT * FROM servicio_duty_totals WHERE characterID = " .. tonumber(characterID) ..
        " AND factionID = " .. tonumber(factionID)
    )
    if not fila then
        local claveSem = obtenerClaveSemana()
        exports.sql:query_free(
            "INSERT INTO servicio_duty_totals (characterID, factionID, totalSeconds, weekSeconds, weekKey, streakDays, lastDutyDay, arrests, cuffs, fines) VALUES (" ..
            tonumber(characterID) .. ", " .. tonumber(factionID) .. ", 0, 0, '" .. claveSem .. "', 0, '', 0, 0, 0)"
        )
        fila = {
            characterID = characterID,
            factionID = factionID,
            totalSeconds = 0,
            weekSeconds = 0,
            weekKey = claveSem,
            streakDays = 0,
            lastDutyDay = "",
            arrests = 0,
            cuffs = 0,
            fines = 0,
        }
    end

    local claveSem = obtenerClaveSemana()
    if fila.weekKey ~= claveSem then
        fila.weekSeconds = 0
        fila.weekKey = claveSem
        exports.sql:query_free(
            "UPDATE servicio_duty_totals SET weekSeconds = 0, weekKey = '" .. claveSem .. "' WHERE characterID = " ..
            tonumber(characterID) .. " AND factionID = " .. tonumber(factionID)
        )
    end

    fila.cuffs = tonumber(fila.cuffs) or 0
    cache[clave] = fila
    return fila
end

function guardarFilaDatos(fila)
    local clave = fila.characterID .. ":" .. fila.factionID
    cache[clave] = fila
    exports.sql:query_free(string.format(
        "UPDATE servicio_duty_totals SET totalSeconds=%d, weekSeconds=%d, weekKey='%s', streakDays=%d, lastDutyDay='%s', arrests=%d, cuffs=%d, fines=%d WHERE characterID=%d AND factionID=%d",
        tonumber(fila.totalSeconds) or 0,
        tonumber(fila.weekSeconds) or 0,
        tostring(fila.weekKey or ""),
        tonumber(fila.streakDays) or 0,
        tostring(fila.lastDutyDay or ""),
        tonumber(fila.arrests) or 0,
        tonumber(fila.cuffs) or 0,
        tonumber(fila.fines) or 0,
        tonumber(fila.characterID),
        tonumber(fila.factionID)
    ))
end

function obtenerReclamaciones(characterID, factionID)
    local filas = exports.sql:query_assoc(
        "SELECT achievementID FROM servicio_duty_claims WHERE characterID = " .. tonumber(characterID) ..
        " AND factionID = " .. tonumber(factionID)
    ) or {}
    local conjunto = {}
    for _, r in ipairs(filas) do
        conjunto[r.achievementID] = true
    end
    return conjunto
end

function calcularProgresoLogro(logro, fila)
    local valor = 0
    if logro.type == "hours" then
        valor = (tonumber(fila.totalSeconds) or 0) / 3600
    elseif logro.type == "weekly" then
        valor = (tonumber(fila.weekSeconds) or 0) / 3600
    elseif logro.type == "streak" then
        valor = tonumber(fila.streakDays) or 0
    elseif logro.type == "arrests" then
        valor = tonumber(fila.arrests) or 0
    elseif logro.type == "cuffs" then
        valor = tonumber(fila.cuffs) or 0
    elseif logro.type == "fines" then
        valor = tonumber(fila.fines) or 0
    end
    local objetivo = logro.target or 1
    local porcentaje = math.min(1, valor / objetivo)
    return valor, porcentaje, valor >= objetivo
end

function construirListaLogros(fila, reclamaciones, factionID)
    local lista = {}
    for _, logro in ipairs(ACHIEVEMENTS) do
        if not logro.factionOnly or logro.factionOnly == factionID then
            local valor, porcentaje, completado = calcularProgresoLogro(logro, fila)
            table.insert(lista, {
                id = logro.id,
                title = logro.title,
                desc = logro.desc,
                type = logro.type,
                target = logro.target,
                value = valor,
                progress = porcentaje,
                done = completado,
                claimed = reclamaciones[logro.id] and true or false,
                rewardLabel = logro.rewardLabel,
                rewardMoney = logro.rewardMoney,
            })
        end
    end
    return lista
end

function agregarSegundosDuty(jugador, segundos)
    segundos = math.floor(tonumber(segundos) or 0)
    if segundos <= 0 then return end
    local charID = obtenerCharacterID(jugador)
    local faccion = obtenerFaccionServicio(jugador)
    if not charID or not faccion then return end

    local fila = cargarFilaDatos(charID, faccion)
    fila.totalSeconds = (tonumber(fila.totalSeconds) or 0) + segundos
    fila.weekSeconds = (tonumber(fila.weekSeconds) or 0) + segundos
    guardarFilaDatos(fila)

    setElementData(jugador, "servicio.totalSeconds", fila.totalSeconds)
    setElementData(jugador, "servicio.weekSeconds", fila.weekSeconds)
end

function procesarTramoSesion(jugador)
    local sesion = sesiones[jugador]
    if not sesion or sesion.paused or not sesion.segmentStart then return end
    local transcurrido = obtenerTimestampActual() - sesion.segmentStart
    sesion.segmentStart = obtenerTimestampActual()
    if transcurrido > 0 then
        agregarSegundosDuty(jugador, transcurrido)
    end
end

function pausarSesion(jugador, razon)
    local sesion = sesiones[jugador]
    if not sesion then return end
    if sesion.paused then
        sesion.pauseReason = razon
        setElementData(jugador, "servicio.afk", razon == "afk")
        setElementData(jugador, "servicio.noUniform", razon == "no_uniform")
        return
    end
    procesarTramoSesion(jugador)
    sesion.paused = true
    sesion.segmentStart = nil
    sesion.pauseReason = razon or "paused"
    setElementData(jugador, "servicio.afk", razon == "afk")
    setElementData(jugador, "servicio.noUniform", razon == "no_uniform")
end

function reanudarSesion(jugador)
    local sesion = sesiones[jugador]
    if not sesion then return end
    if not sesion.paused then return end
    sesion.paused = false
    sesion.segmentStart = obtenerTimestampActual()
    sesion.pauseReason = nil
    sesion.stillSince = obtenerTimestampActual()
    local x, y, z = obtenerPosicionJugador(jugador)
    sesion.lastX, sesion.lastY, sesion.lastZ = x, y, z
    setElementData(jugador, "servicio.afk", false)
    setElementData(jugador, "servicio.noUniform", false)
end

function puedeContarDuty(jugador, faccion)
    if not faccion then return false end
    if not exports.factions:isPlayerInFaction(jugador, faccion) then return false end
    if not REQUIRE_UNIFORM_FOR_DUTY then
        return true
    end
    return hasFactionUniform(jugador, faccion)
end

function recomprobarEstadoUniforme(jugador)
    if not REQUIRE_UNIFORM_FOR_DUTY then
        return
    end
    local sesion = sesiones[jugador]
    if not sesion or not isElement(jugador) then return end
    if not estaEnDuty(jugador) then
        finalizarSesion(jugador)
        return
    end
    local faccion = sesion.factionID or obtenerFaccionServicio(jugador)
    if puedeContarDuty(jugador, faccion) then
        if sesion.paused and sesion.pauseReason == "no_uniform" then
            reanudarSesion(jugador)
            dutyLogWrite("UNIFORM_OK", jugador, faccion, "skin=" .. tostring(getPlayerUniformSkinID(jugador)))
        end
    else
        if not sesion.paused or sesion.pauseReason ~= "no_uniform" then
            pausarSesion(jugador, "no_uniform")
            dutyLogWrite("UNIFORM_BAD", jugador, faccion, "skin=" .. tostring(getPlayerUniformSkinID(jugador)))
        else
            pausarSesion(jugador, "no_uniform")
        end
    end
end

function obtenerPosicionJugador(jugador)
    local x, y, z = getElementPosition(jugador)
    return x, y, z
end

function iniciarSesion(jugador)
    local faccion = obtenerFaccionServicio(jugador)
    local charID = obtenerCharacterID(jugador)
    if not faccion or not charID then return end
    if sesiones[jugador] then return end

    local x, y, z = obtenerPosicionJugador(jugador)
    sesiones[jugador] = {
        factionID = faccion,
        segmentStart = obtenerTimestampActual(),
        paused = false,
        pauseReason = nil,
        lastX = x, lastY = y, lastZ = z,
        stillSince = obtenerTimestampActual(),
        startedAt = obtenerTimestampActual(),
    }

    local fila = cargarFilaDatos(charID, faccion)
    local hoy = obtenerClaveDia()
    if fila.lastDutyDay ~= hoy then
        local timestampAyer = obtenerTimestampActual() - 86400
        local tiempoAyer = getRealTime(timestampAyer)
        local claveAyer = string.format("%04d-%02d-%02d", tiempoAyer.year + 1900, tiempoAyer.month + 1, tiempoAyer.monthday)
        if fila.lastDutyDay == claveAyer then
            fila.streakDays = (tonumber(fila.streakDays) or 0) + 1
        else
            fila.streakDays = 1
        end
        fila.lastDutyDay = hoy
        guardarFilaDatos(fila)
        setElementData(jugador, "servicio.streak", fila.streakDays)
    end

    setElementData(jugador, "servicio.afk", false)
    setElementData(jugador, "servicio.noUniform", false)

    dutyLogWrite("DUTY_ON", jugador, faccion, "uniforme=OFF")
end

function finalizarSesion(jugador)
    local sesion = sesiones[jugador]
    if not sesion then return end
    local faccion = sesion.factionID
    local inicio = sesion.startedAt or obtenerTimestampActual()
    if not sesion.paused and sesion.segmentStart then
        local transcurrido = obtenerTimestampActual() - sesion.segmentStart
        if transcurrido > 0 then
            agregarSegundosDuty(jugador, transcurrido)
        end
    end
    local duracion = obtenerTimestampActual() - inicio
    sesiones[jugador] = nil
    if isElement(jugador) then
        setElementData(jugador, "servicio.afk", false)
        setElementData(jugador, "servicio.noUniform", false)
        dutyLogWrite("DUTY_OFF", jugador, faccion, string.format("sesion=%dm%02ds", math.floor(duracion / 60), duracion % 60))
    end
end

function comprobarAfkServidor()
    local umbralMovimiento = 1.5
    for jugador, sesion in pairs(sesiones) do
        if not isElement(jugador) or not estaEnDuty(jugador) then
            if isElement(jugador) then finalizarSesion(jugador) else sesiones[jugador] = nil end
        else
            -- Si quedó pausado por uniforme (versión vieja), reanudar
            if sesion.paused and sesion.pauseReason == "no_uniform" then
                reanudarSesion(jugador)
            end

            local x, y, z = obtenerPosicionJugador(jugador)
            local dx = x - (sesion.lastX or x)
            local dy = y - (sesion.lastY or y)
            local dz = z - (sesion.lastZ or z)
            local distancia = math.sqrt(dx * dx + dy * dy + dz * dz)

            if distancia >= umbralMovimiento then
                sesion.lastX, sesion.lastY, sesion.lastZ = x, y, z
                sesion.stillSince = obtenerTimestampActual()
                if sesion.paused and sesion.pauseReason == "afk" then
                    reanudarSesion(jugador)
                end
            else
                local inactivo = obtenerTimestampActual() - (sesion.stillSince or obtenerTimestampActual())
                if not sesion.paused and inactivo >= AFK_PAUSE_SECONDS then
                    pausarSesion(jugador, "afk")
                end
            end
        end
    end
end

function sincronizarDatosJugador(jugador)
    local faccion = obtenerFaccionServicio(jugador)
    local charID = obtenerCharacterID(jugador)
    if not faccion or not charID then
        removeElementData(jugador, "servicio.totalSeconds")
        removeElementData(jugador, "servicio.weekSeconds")
        removeElementData(jugador, "servicio.factionID")
        removeElementData(jugador, "servicio.streak")
        removeElementData(jugador, "servicio.afk")
        return
    end
    local fila = cargarFilaDatos(charID, faccion)
    setElementData(jugador, "servicio.totalSeconds", fila.totalSeconds)
    setElementData(jugador, "servicio.weekSeconds", fila.weekSeconds)
    setElementData(jugador, "servicio.factionID", faccion)
    setElementData(jugador, "servicio.streak", fila.streakDays)
end

function asegurarTablaPlacas()
    exports.sql:query_free([[
        CREATE TABLE IF NOT EXISTS faction_member_plates (
            plateID INTEGER PRIMARY KEY AUTO_INCREMENT,
            characterID INTEGER NOT NULL,
            factionID INTEGER NOT NULL,
            plateNumber VARCHAR(32) NOT NULL,
            updatedAt TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            UNIQUE KEY uniq_character_faction_plate (characterID, factionID)
        )
    ]])
end

function obtenerSiguienteNumeroPlaca(factionID)
    local fila = exports.sql:query_assoc_single(
        "SELECT MAX(CAST(plateNumber AS UNSIGNED)) AS maxPlate FROM faction_member_plates WHERE factionID = " ..
        tonumber(factionID) .. " AND plateNumber REGEXP '^[0-9]+$'"
    )
    local maxNumero = fila and tonumber(fila.maxPlate) or 0
    return string.format("%04d", maxNumero + 1)
end

function asignarPlacaSiFalta(characterID, factionID)
    characterID = tonumber(characterID)
    factionID = tonumber(factionID)
    if not characterID or not factionID then return "Sin placa" end

    local fila = exports.sql:query_assoc_single(
        "SELECT plateNumber FROM faction_member_plates WHERE characterID = " .. characterID ..
        " AND factionID = " .. factionID .. " LIMIT 1"
    )
    if fila and fila.plateNumber and tostring(fila.plateNumber) ~= "" then
        return tostring(fila.plateNumber)
    end

    local placa = obtenerSiguienteNumeroPlaca(factionID)
    local intentos = 0
    while intentos < 50 do
        local ocupada = exports.sql:query_assoc_single(
            "SELECT plateID FROM faction_member_plates WHERE factionID = " .. factionID ..
            " AND plateNumber = '" .. placa .. "' LIMIT 1"
        )
        if not ocupada then break end
        local num = tonumber(placa) or 0
        placa = string.format("%04d", num + 1)
        intentos = intentos + 1
    end

    exports.sql:query_free(string.format(
        "INSERT INTO faction_member_plates (characterID, factionID, plateNumber) VALUES (%d, %d, '%s') ON DUPLICATE KEY UPDATE plateNumber = VALUES(plateNumber)",
        characterID, factionID, placa
    ))
    return placa
end

function rellenarPlacasFaccion(factionID)
    local miembros = exports.sql:query_assoc(
        "SELECT cf.characterID FROM character_to_factions cf " ..
        "INNER JOIN characters c ON c.characterID = cf.characterID " ..
        "LEFT JOIN faction_member_plates fp ON fp.characterID = cf.characterID AND fp.factionID = cf.factionID " ..
        "WHERE cf.factionID = " .. tonumber(factionID) ..
        " AND (fp.plateNumber IS NULL OR fp.plateNumber = '')"
    ) or {}
    local contador = 0
    for _, m in ipairs(miembros) do
        asignarPlacaSiFalta(m.characterID, factionID)
        contador = contador + 1
    end
    if contador > 0 then
        outputDebugString("[servicio_logros] Placas asignadas faccion " .. factionID .. ": " .. contador)
    end
end

function obtenerNumeroPlaca(characterID, factionID)
    characterID = tonumber(characterID)
    factionID = tonumber(factionID)
    if not characterID or not factionID then return "0000" end
    local fila = exports.sql:query_assoc_single(
        "SELECT plateNumber FROM faction_member_plates WHERE characterID = " .. characterID ..
        " AND factionID = " .. factionID .. " LIMIT 1"
    )
    if fila and fila.plateNumber and tostring(fila.plateNumber) ~= "" then
        local n = tonumber(fila.plateNumber)
        if n then
            return string.format("%04d", n)
        end
        return tostring(fila.plateNumber)
    end
    return asignarPlacaSiFalta(characterID, factionID)
end

function obtenerFechaIngreso(characterID, factionID)
    local fila = exports.sql:query_assoc_single(
        "SELECT joinedAt FROM character_to_factions WHERE characterID = " .. tonumber(characterID) ..
        " AND factionID = " .. tonumber(factionID) .. " LIMIT 1"
    )
    if fila and fila.joinedAt and tostring(fila.joinedAt) ~= "" and tostring(fila.joinedAt) ~= "NULL" then
        local s = tostring(fila.joinedAt)
        local y, m, d = s:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)")
        if y then return y .. "-" .. m .. "-" .. d end
        return s
    end

    exports.sql:query_free(
        "UPDATE character_to_factions SET joinedAt = NOW() WHERE characterID = " .. tonumber(characterID) ..
        " AND factionID = " .. tonumber(factionID) .. " AND (joinedAt IS NULL OR joinedAt = '0000-00-00 00:00:00')"
    )
    local tiempo = getRealTime()
    return string.format("%04d-%02d-%02d", tiempo.year + 1900, tiempo.month + 1, tiempo.monthday)
end

function obtenerNombreRango(factionID, rankID)
    rankID = tonumber(rankID) or 1
    local fila = exports.sql:query_assoc_single(
        "SELECT factionRankName FROM faction_ranks WHERE factionID = " .. tonumber(factionID) ..
        " AND factionRankID = " .. rankID .. " LIMIT 1"
    )
    return (fila and fila.factionRankName) or ("Rango " .. tostring(rankID))
end

function addArrestProgress(jugador, cantidad, objetivo)
    cantidad = tonumber(cantidad) or 1
    local faccion = obtenerFaccionServicio(jugador)
    if not faccion then return false, "no_faction" end
    if objetivo and isElement(objetivo) and compartenMismaFaccionServicio(jugador, objetivo) then
        return false, "same_faction"
    end
    local charID = obtenerCharacterID(jugador)
    if not charID then return false end
    local fila = cargarFilaDatos(charID, faccion)
    fila.arrests = (tonumber(fila.arrests) or 0) + cantidad
    guardarFilaDatos(fila)
    return true
end

function addCuffProgress(jugador, cantidad, objetivo)
    cantidad = tonumber(cantidad) or 1
    local faccion = obtenerFaccionServicio(jugador)
    if not faccion then return false, "no_faction" end
    if objetivo and isElement(objetivo) and compartenMismaFaccionServicio(jugador, objetivo) then
        return false, "same_faction"
    end
    local charID = obtenerCharacterID(jugador)
    if not charID then return false end
    local fila = cargarFilaDatos(charID, faccion)
    fila.cuffs = (tonumber(fila.cuffs) or 0) + cantidad
    guardarFilaDatos(fila)
    return true
end

function addFineProgress(jugador, cantidad)
    cantidad = tonumber(cantidad) or 1
    local faccion = obtenerFaccionServicio(jugador)
    if not faccion then return end
    local charID = obtenerCharacterID(jugador)
    if not charID then return end
    local fila = cargarFilaDatos(charID, faccion)
    fila.fines = (tonumber(fila.fines) or 0) + cantidad
    guardarFilaDatos(fila)
end

function construirListaMiembros(factionID)
    local miembros = {}
    local miembrosSql = exports.sql:query_assoc([[
        SELECT c.characterID, c.characterName, cf.factionRank, cf.factionLeader, cf.joinedAt
        FROM character_to_factions cf
        INNER JOIN characters c ON c.characterID = cf.characterID
        WHERE cf.factionID = ]] .. tonumber(factionID) .. [[
        ORDER BY c.characterName ASC
    ]]) or {}

    local conectadosPorChar = {}
    for _, jugador in ipairs(getElementsByType("player")) do
        local cid = obtenerCharacterID(jugador)
        if cid and exports.factions:isPlayerInFaction(jugador, factionID) then
            conectadosPorChar[cid] = jugador
        end
    end

    for _, m in ipairs(miembrosSql) do
        local fila = cargarFilaDatos(m.characterID, factionID)
        local jugador = conectadosPorChar[m.characterID]
        local enDuty = jugador and estaEnDuty(jugador) or false
        local enLinea = jugador and true or false
        local placa = obtenerNumeroPlaca(m.characterID, factionID)
        table.insert(miembros, {
            characterID = m.characterID,
            name = m.characterName,
            rank = m.factionRank or 0,
            leader = m.factionLeader or 0,
            plate = placa,
            totalSeconds = tonumber(fila.totalSeconds) or 0,
            weekSeconds = tonumber(fila.weekSeconds) or 0,
            streak = tonumber(fila.streakDays) or 0,
            online = enLinea,
            onDuty = enDuty,
            active = enDuty,
        })
    end

    table.sort(miembros, function(a, b)
        return (a.totalSeconds or 0) > (b.totalSeconds or 0)
    end)

    return miembros
end

function construirPerfil(jugador, faccion, charID, fila)
    local datosMiembro = exports.sql:query_assoc_single(
        "SELECT factionRank, factionLeader FROM character_to_factions WHERE characterID = " ..
        tonumber(charID) .. " AND factionID = " .. tonumber(faccion) .. " LIMIT 1"
    )
    local rankID = datosMiembro and datosMiembro.factionRank or 1
    local sesion = sesiones[jugador]
    local segundosSesion = 0
    if sesion and not sesion.paused and sesion.segmentStart then
        segundosSesion = math.max(0, obtenerTimestampActual() - sesion.segmentStart)
    end

    return {
        name = obtenerNombrePersonaje(jugador),
        plate = obtenerNumeroPlaca(charID, faccion),
        joinedAt = obtenerFechaIngreso(charID, faccion),
        rankName = obtenerNombreRango(faccion, rankID),
        leader = datosMiembro and tonumber(datosMiembro.factionLeader) or 0,
        totalSeconds = tonumber(fila.totalSeconds) or 0,
        weekSeconds = tonumber(fila.weekSeconds) or 0,
        sessionSeconds = segundosSesion,
        streak = tonumber(fila.streakDays) or 0,
        arrests = tonumber(fila.arrests) or 0,
        cuffs = tonumber(fila.cuffs) or 0,
        fines = tonumber(fila.fines) or 0,
        onDuty = estaEnDuty(jugador),
        afk = sesion and sesion.paused and sesion.pauseReason == "afk" or false,
        noUniform = sesion and sesion.paused and sesion.pauseReason == "no_uniform" or false,
        hasUniform = hasFactionUniform(jugador, faccion),
    }
end

function construirPayloadPanel(jugador)
    local faccion = obtenerFaccionServicio(jugador)
    if not faccion then return false, "No perteneces a Policia ni Ejercito." end
    local charID = obtenerCharacterID(jugador)
    if not charID then return false, "Personaje no valido." end

    if sesiones[jugador] and not sesiones[jugador].paused then
        procesarTramoSesion(jugador)
    end

    local fila = cargarFilaDatos(charID, faccion)
    local reclamaciones = obtenerReclamaciones(charID, faccion)
    local horas = (tonumber(fila.totalSeconds) or 0) / 3600
    local prestigio = getPrestigeRank(horas)
    local perfil = construirPerfil(jugador, faccion, charID, fila)

    return true, {
        factionID = faccion,
        factionName = faccion == FACTION_POLICE and "Policia Nacional" or "Ejercito Nacional",
        myName = perfil.name,
        totalSeconds = perfil.totalSeconds,
        weekSeconds = perfil.weekSeconds,
        streak = perfil.streak,
        arrests = perfil.arrests,
        cuffs = perfil.cuffs,
        fines = perfil.fines,
        onDuty = perfil.onDuty,
        afk = perfil.afk,
        noUniform = perfil.noUniform,
        hasUniform = perfil.hasUniform,
        prestige = { name = prestigio.name, color = prestigio.color, hours = prestigio.hours },
        achievements = construirListaLogros(fila, reclamaciones, faccion),
        members = construirListaMiembros(faccion),
        profile = perfil,
    }
end

addEvent("servicio:requestPanel", true)
addEventHandler("servicio:requestPanel", root, function()
    local jugador = client
    if not isElement(jugador) then return end
    local exito, datos = construirPayloadPanel(jugador)
    if not exito then
        outputChatBox("#ff6666[Servicio] #ffffff" .. tostring(datos), jugador, 255, 255, 255, true)
        return
    end
    triggerClientEvent(jugador, "servicio:openPanel", jugador, datos)
end)

addEvent("servicio:claimReward", true)
addEventHandler("servicio:claimReward", root, function(achievementID)
    local jugador = client
    if not isElement(jugador) then return end
    achievementID = tostring(achievementID or "")
    local faccion = obtenerFaccionServicio(jugador)
    local charID = obtenerCharacterID(jugador)
    if not faccion or not charID then return end

    local logroEncontrado
    for _, a in ipairs(ACHIEVEMENTS) do
        if a.id == achievementID then
            logroEncontrado = a
            break
        end
    end
    if not logroEncontrado then return end
    if logroEncontrado.factionOnly and logroEncontrado.factionOnly ~= faccion then return end

    local fila = cargarFilaDatos(charID, faccion)
    local _, _, completado = calcularProgresoLogro(logroEncontrado, fila)
    if not completado then
        outputChatBox("#ffaa44[Servicio] #ffffffAun no completaste este logro.", jugador, 255, 255, 255, true)
        return
    end

    local reclamaciones = obtenerReclamaciones(charID, faccion)
    if reclamaciones[achievementID] then
        outputChatBox("#ffaa44[Servicio] #ffffffYa reclamaste esta recompensa.", jugador, 255, 255, 255, true)
        return
    end

    exports.sql:query_free(string.format(
        "INSERT INTO servicio_duty_claims (characterID, factionID, achievementID, claimedAt) VALUES (%d, %d, '%s', %d)",
        tonumber(charID), tonumber(faccion), achievementID:gsub("'", ""), obtenerTimestampActual()
    ))

    local dinero = tonumber(logroEncontrado.rewardMoney) or 0
    if dinero > 0 then
        exports.players:giveMoney(jugador, dinero)
    end

    outputChatBox("#66ff99[Servicio] #ffffffRecompensa reclamada: " .. (logroEncontrado.rewardLabel or logroEncontrado.title), jugador, 255, 255, 255, true)

    local exito, datos = construirPayloadPanel(jugador)
    if exito then
        triggerClientEvent(jugador, "servicio:updatePanel", jugador, datos)
    end
end)

addEventHandler("onElementDataChange", root, function(dataName, oldValue)
    if getElementType(source) ~= "player" then return end
    if dataName ~= "duty" and dataName ~= "dutyMari" then return end
    if not obtenerFaccionServicio(source) then return end

    if estaEnDuty(source) then
        iniciarSesion(source)
    else
        if not getElementData(source, "duty") and not getElementData(source, "dutyMari") then
            finalizarSesion(source)
        end
    end
end)

addEventHandler("onElementModelChange", root, function()
    if not REQUIRE_UNIFORM_FOR_DUTY then return end
    if getElementType(source) ~= "player" then return end
    if not sesiones[source] then return end
    setTimer(recomprobarEstadoUniforme, 50, 1, source)
end)

addEventHandler("onElementDataChange", root, function(dataName)
    if not REQUIRE_UNIFORM_FOR_DUTY then return end
    if getElementType(source) ~= "player" then return end
    if dataName ~= "uniformes:active" and dataName ~= "uniformes:skin" and dataName ~= "oldModel" and dataName ~= "skinID" then
        return
    end
    if not sesiones[source] then return end
    setTimer(recomprobarEstadoUniforme, 50, 1, source)
end)

addEventHandler("onPlayerQuit", root, function()
    finalizarSesion(source)
    sesiones[source] = nil
end)

addEventHandler("onResourceStart", resourceRoot, function()
    asegurarTablasBaseDatos()
    asegurarTablaPlacas()
    rellenarPlacasFaccion(FACTION_POLICE)
    rellenarPlacasFaccion(FACTION_ARMY)
    dutyLogCleanup()

    if isTimer(temporizadorAfk) then killTimer(temporizadorAfk) end
    temporizadorAfk = setTimer(comprobarAfkServidor, 5000, 0)
    setTimer(dutyLogCleanup, 6 * 60 * 60 * 1000, 0)

    for _, jugador in ipairs(getElementsByType("player")) do
        if obtenerFaccionServicio(jugador) then
            sincronizarDatosJugador(jugador)
            if estaEnDuty(jugador) then
                iniciarSesion(jugador)
            end
        end
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    if isTimer(temporizadorAfk) then killTimer(temporizadorAfk) end
    for jugador in pairs(sesiones) do
        if isElement(jugador) then
            finalizarSesion(jugador)
        end
    end
end)

addEventHandler("onCharacterLogin", root, function()
    local jugador = source
    setTimer(function()
        if isElement(jugador) then
            sincronizarDatosJugador(jugador)
            if estaEnDuty(jugador) then
                iniciarSesion(jugador)
            end
        end
    end, 1500, 1)
end)

addCommandHandler("logros", function(jugador)
    if not obtenerFaccionServicio(jugador) then
        outputChatBox("#ff6666[Servicio] #ffffffSolo Policia / Ejercito.", jugador, 255, 255, 255, true)
        return
    end
    local exito, datos = construirPayloadPanel(jugador)
    if exito then
        triggerClientEvent(jugador, "servicio:openPanel", jugador, datos)
    else
        outputChatBox("#ff6666[Servicio] #ffffff" .. tostring(datos), jugador, 255, 255, 255, true)
    end
end)

addCommandHandler("hojaservicio", function(jugador)
    executeCommandHandler("logros", jugador)
end)

function servicio_addArrest(jugador, cantidad, objetivo)
    return addArrestProgress(jugador, cantidad, objetivo)
end

function servicio_addCuff(jugador, cantidad, objetivo)
    return addCuffProgress(jugador, cantidad, objetivo)
end

function servicio_addFine(jugador, cantidad)
    addFineProgress(jugador, cantidad)
end

function servicio_ensurePlate(jugador)
    local faccion = obtenerFaccionServicio(jugador)
    local charID = obtenerCharacterID(jugador)
    if not faccion or not charID then return false end
    return asignarPlacaSiFalta(charID, faccion)
end

local tabletHoldTimers = {}

addEvent("servicio:tabletAnim", true)
addEventHandler("servicio:tabletAnim", root, function(open)
    if client ~= source then return end
    if isTimer(tabletHoldTimers[client]) then
        killTimer(tabletHoldTimers[client])
        tabletHoldTimers[client] = nil
    end
    if open then
        setPedWeaponSlot(client, 0)
        -- phone_in congelado a mitad: tablet en la mano (no en la oreja como 0.8)
        setPedAnimation(client, "ped", "phone_in", 1000, false, false, false, true)
        local p = client
        tabletHoldTimers[p] = setTimer(function()
            if not isElement(p) then return end
            setPedAnimationProgress(p, "phone_in", 0.48)
            tabletHoldTimers[p] = setTimer(function()
                if isElement(p) then
                    setPedAnimationProgress(p, "phone_in", 0.48)
                end
            end, 400, 0)
        end, 350, 1)
    else
        setPedAnimation(client, "ped", "phone_out", 50, false, false, false, false)
    end
end)

addEventHandler("onPlayerQuit", root, function()
    if isTimer(tabletHoldTimers[source]) then
        killTimer(tabletHoldTimers[source])
        tabletHoldTimers[source] = nil
    end
end)
