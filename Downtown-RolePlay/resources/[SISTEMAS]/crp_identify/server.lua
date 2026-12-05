local pedIdentificacion

function prepararBaseDeDatos()
    exports.sql:query_free("ALTER TABLE wcf1_user ADD COLUMN IF NOT EXISTS foto_cedula LONGTEXT NULL")
end

function abrirIdentificacion(jugador)
    if not exports.players:isLoggedIn(jugador) then
        exports.crp_notify:AddError(jugador, "Identificacion", "Debes estar conectado para tramitar tu cedula.")
        return
    end
    local personajeID = exports.players:getCharacterID(jugador)
    if not personajeID then
        exports.crp_notify:AddError(jugador, "Identificacion", "No se pudo obtener tu personaje.")
        return
    end
    local resultado = exports.sql:query_assoc_single("SELECT created FROM characters WHERE characterID = " .. tostring(personajeID) .. " LIMIT 1")
    local fechaCreacion = "Desconocido"
    if resultado and resultado.created then
        fechaCreacion = resultado.created
        local soloFecha = fechaCreacion:match("^(.-)%s")
        if soloFecha then
            fechaCreacion = soloFecha
        end
    end
    local dni = 20000000 + personajeID
    local nombreBruto = getPlayerName(jugador)
    local nombre, apellido = nombreBruto:match("^(.-)_(.-)$")
    if not nombre then
        nombre = nombreBruto
        apellido = ""
    end
    triggerClientEvent(jugador, "abrirPanelIdentificacion", jugador, nombre, apellido, fechaCreacion, dni)
end
addCommandHandler("ide", abrirIdentificacion)

addEvent("darDniPersonaje", true)
addEventHandler("darDniPersonaje", root, function(fotoBase64)
    local jugador = client or source
    if not isElement(jugador) or getElementType(jugador) ~= "player" then return end
    local usuarioID = exports.players:getUserID(jugador)
    if not usuarioID then
        exports.crp_notify:AddError(jugador, "Identificacion", "No se pudo identificar tu cuenta.")
        return
    end
    if fotoBase64 and type(fotoBase64) == "string" and string.len(fotoBase64) > 10 and string.len(fotoBase64) < 5 * 1024 * 1024 then
        local fotoEscapada = exports.sql:escape_string(fotoBase64)
        exports.sql:query_free("UPDATE wcf1_user SET foto_cedula = '" .. fotoEscapada .. "' WHERE userID = " .. tostring(usuarioID))
    end
    exports.items:give(jugador, 16, 1)
    exports.crp_notify:AddSuccess(jugador, "Identificacion", "Has tramitado tu cedula de identidad correctamente.")
end)

function crearPedIdentificacion()
    prepararBaseDeDatos()
    pedIdentificacion = createPed(171, 1665.2626953125, -2519.4248046875, 44.539318084717, 270)
    if isElement(pedIdentificacion) then
        setElementInterior(pedIdentificacion, 3)
        setElementDimension(pedIdentificacion, 663)
        setElementFrozen(pedIdentificacion, true)
        setElementData(pedIdentificacion, "crp_target:profile", "identificacion_ped", true)
    end
end
addEventHandler("onResourceStart", resourceRoot, crearPedIdentificacion)

addEvent("crp_target:action", true)
addEventHandler("crp_target:action", root, function(profileId, optionId, element)
    local jugador = client
    if not isElement(jugador) then return end
    if profileId == "identificacion_ped" and optionId == "sacar_cedula" then
        abrirIdentificacion(jugador)
    end
end)
