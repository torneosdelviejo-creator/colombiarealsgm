local LOG_FOLDER = "logs"

function ensureLogFolder()
    if not fileExists(LOG_FOLDER .. "/.keep") then
        local archivo = fileCreate(LOG_FOLDER .. "/.keep")
        if archivo then
            fileWrite(archivo, "ok")
            fileClose(archivo)
            return true
        end
        return false
    end
    return true
end

function stampNow()
    local tiempo = getRealTime()
    return string.format(
        "%04d-%02d-%02d %02d:%02d:%02d",
        tiempo.year + 1900, tiempo.month + 1, tiempo.monthday,
        tiempo.hour, tiempo.minute, tiempo.second
    )
end

function todayFileName()
    local tiempo = getRealTime()
    return string.format(
        "%s/duty_%04d-%02d-%02d.log",
        LOG_FOLDER,
        tiempo.year + 1900, tiempo.month + 1, tiempo.monthday
    )
end

function appendLine(linea)
    local ruta = todayFileName()
    local archivo
    if fileExists(ruta) then
        archivo = fileOpen(ruta)
        if archivo then
            fileSetPos(archivo, fileGetSize(archivo))
        end
    else
        ensureLogFolder()
        archivo = fileCreate(ruta)
        if not archivo then
            ruta = ruta:gsub("^" .. LOG_FOLDER .. "/", "")
            if fileExists(ruta) then
                archivo = fileOpen(ruta)
                if archivo then fileSetPos(archivo, fileGetSize(archivo)) end
            else
                archivo = fileCreate(ruta)
            end
        end
    end
    if not archivo then
        outputDebugString("[servicio_logros] No se pudo escribir log: " .. tostring(ruta), 1)
        return
    end
    fileWrite(archivo, linea .. "\n")
    fileClose(archivo)
end

function dutyLogWrite(accion, jugador, faccionID, extra)
    local nombre = isElement(jugador) and getPlayerName(jugador):gsub("_", " ") or "?"
    local charID = isElement(jugador) and (exports.players:getCharacterID(jugador) or 0) or 0
    local nombreFaccion = (tonumber(faccionID) == FACTION_POLICE) and "Policia" or "Ejercito"
    local skin = isElement(jugador) and getPlayerUniformSkinID(jugador) or 0
    local uniforme = (isElement(jugador) and hasFactionUniform(jugador, faccionID)) and "SI" or "NO"
    local textoExtra = extra and (" | " .. tostring(extra)) or ""
    appendLine(string.format(
        "[%s] %s | Fac: %s (%s) | %s | charID=%s | skin=%s | uniforme=%s%s",
        stampNow(),
        tostring(accion),
        nombreFaccion,
        tostring(faccionID),
        nombre,
        tostring(charID),
        tostring(skin),
        uniforme,
        textoExtra
    ))
end

function dutyLogCleanup()
    local diasGuardar = tonumber(LOG_KEEP_DAYS) or 2
    local limiteTiempo = getRealTime().timestamp - (diasGuardar * 86400)
    local eliminados = 0

    local rutas = {}
    local function probarRuta(ruta)
        if fileExists(ruta) then
            table.insert(rutas, ruta)
        end
    end

    for i = 0, 14 do
        local timestampMod = getRealTime().timestamp - (i * 86400)
        local tiempo = getRealTime(timestampMod)
        local nombre = string.format("duty_%04d-%02d-%02d.log", tiempo.year + 1900, tiempo.month + 1, tiempo.monthday)
        probarRuta(LOG_FOLDER .. "/" .. nombre)
        probarRuta(nombre)
        if timestampMod < limiteTiempo then
            local ruta1 = LOG_FOLDER .. "/" .. nombre
            local ruta2 = nombre
            if fileExists(ruta1) then fileDelete(ruta1) eliminados = eliminados + 1 end
            if fileExists(ruta2) then fileDelete(ruta2) eliminados = eliminados + 1 end
        end
    end

    if eliminados > 0 then
        outputDebugString("[servicio_logros] Logs antiguos eliminados: " .. eliminados)
    end
end
