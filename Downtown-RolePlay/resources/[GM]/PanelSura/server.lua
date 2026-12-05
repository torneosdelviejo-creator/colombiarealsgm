local precioReanimar = 7500000
local precioCurar = 7500000

addCommandHandler('reanimar', function(player, _, otherPlayer)
    if not exports.factions:isPlayerInFaction(player, 2) then return end

    if otherPlayer and tonumber(otherPlayer) then
        local target, _ = exports.players:getFromName(player, otherPlayer)
        if not target or not isElement(target) then
            exports["crp_notify"]:AddDefault(player, "error", "Informacion", "No hay jugadores que coincidan en la busqueda")
            return
        end

        if player == target then
            exports["crp_notify"]:AddDefault(player, "error", "Informacion", "No te puedes reanimar a ti mismo")
            return
        end

        if getDistanceBetween(player, target) > 5 then
            exports["crp_notify"]:AddDefault(player, "error", "Informacion", "Estas muy lejos del jugador")
            return
        end

        if not getElementData(target, "muerto") then
            outputChatBox("El jugador no necesita una reanimacion.", player, 255, 0, 0)
            return
        end
        if getElementData(target, "desmayoPorHambre") == true then
            outputChatBox("Este jugador está desmayado por hambre/sed. Usa el botón Suero del panel interactivo.", player, 255, 255, 0)
            return
        end

        local characterID = exports.players:getCharacterID(target)
        if not characterID then
            exports["crp_notify"]:AddDefault(player, "error", "Informacion", "No se pudo obtener el Character ID del jugador.")
            return
        end

        local result = exports.sql:query_assoc_single("SELECT hoursPlayed FROM characters WHERE characterID = ?", characterID)
        local horas = tonumber(result and result.hoursPlayed or 0)

        if horas > 5 then
            triggerEvent("reanimarEfectivo", resourceRoot, player, target, true)
            exports["crp_notify"]:AddDefault(player, "info", "Reanimacion automatica", "El jugador tiene menos de 10h, fue reanimado gratuitamente.")
            exports["crp_notify"]:AddDefault(target, "info", "Fuiste reanimado", "Un medico te reanimo sin costo por ser nuevo.")
            return
        end

        -- Para jugadores con más horas: acercarse, animación RCP (visible para todos), luego enviar factura
        local pacienteID = tostring(getElementData(target, "playerid") or "")
        if pacienteID ~= "" then
            local unitReanimar = math.floor(precioReanimar / 3)
            local remReanimar = precioReanimar - (unitReanimar * 3)
            local seleccionados = {
                { id = 0, nombre = "Maniobras de reanimación cardiopulmonar", precio = unitReanimar, cantidad = 1 },
                { id = 0, nombre = "Recuperación de pulso", precio = unitReanimar, cantidad = 1 },
                { id = 0, nombre = "Estabilización inicial", precio = unitReanimar + remReanimar, cantidad = 1 }
            }
            local descripcion = "Procedimiento de RCP para recuperar signos vitales."

            -- Colocar al médico junto al cuerpo
            local px, py, pz = getElementPosition(target)
            local rx, ry, rz = getElementRotation(target)
            local rad = math.rad(rz)
            local mx = px + math.cos(rad) * 1.2
            local my = py + math.sin(rad) * 1.2
            setElementPosition(player, mx, my, pz)
            local angle = math.deg(math.atan2(py - my, px - mx))
            setElementRotation(player, 0, 0, -angle, "default", true)

            setElementFrozen(player, true)
            setPedAnimation(player, "medic", "cpr", 10000, true, false, false, false)
            setPedAnimation(target, "crack", "crckdeth2", -1, true, false, false, false)
            triggerClientEvent(player, "sura_iniciarRCP", player)
            exports["crp_notify"]:AddDefault(player, "info", "RCP en curso", "Realizando RCP. La factura se enviará al terminar.")

            setTimer(function()
                if not isElement(player) or not isElement(target) then return end
                setPedAnimation(player, false)
                triggerClientEvent(player, "sura_terminarRCP", player)
                setElementFrozen(player, false)

                -- Factura RCP vía crp_billing (compat export)
                local ok = exports.crp_billing:enviarFacturaReanimacion(player, target, seleccionados, descripcion, precioReanimar)
                if ok then
                    exports["crp_notify"]:AddDefault(player, "info", "Factura enviada", "Factura enviada al paciente por la reanimación.")
                    exports["crp_notify"]:AddDefault(target, "info", "Factura recibida", "Has recibido una factura por reanimación. Revisa pantalla.")
                else
                    outputChatBox("No se pudo enviar la factura al paciente.", player, 255, 0, 0)
                end
            end, 10000, 1)
            return
        end
    else
        exports["crp_notify"]:AddDefault(player, "error", "Error", "Debes escribir una ID valida")
    end
end)


addEvent("reanimarEfectivo", true)
addEventHandler("reanimarEfectivo", root, function(medico, paciente, gratis)
    if not isElement(medico) or not isElement(paciente) then return end

    if not gratis then
        if not exports.players:takeMoney(paciente, precioReanimar) then
            exports["crp_notify"]:AddDefault(paciente, "error", "Error", "No tienes suficiente dinero para pagar la reanimacion.")
            return
        end
        exports.players:giveMoney(medico, precioReanimar)
        exports["crp_notify"]:AddDefault(medico, "info", "Informacion", "Medico, has ganado $" .. tostring(precioReanimar))
    end

    triggerClientEvent(paciente, "onClientNoMuerto", paciente)
    removeElementData(paciente, "muerto")
    removeElementData(paciente, "accidente")

    local x, y, z = getElementPosition(paciente)
    local rot = getElementRotation(paciente)
    local skin = getElementModel(paciente)
    local dim = getElementDimension(paciente)
    local int = getElementInterior(paciente)

    exports.items:guardarArmas(paciente, true)
    spawnPlayer(paciente, x, y, z, rot, skin, int, dim)
    fadeCamera(paciente, true)
    setCameraTarget(paciente, paciente)
    setCameraInterior(paciente, int)

    for i = 3, 9 do
        removeElementData(paciente, "herida"..tostring(i))
    end

    setTimer(function()
        if paciente and isElement(paciente) then
            setPedAnimation(paciente, false)
            toggleAllControls(paciente, true)
            -- Desbloquear controles de armas (bloqueados al morir)
            exports.medico:desbloquearArmasMuerto(paciente)
            setElementFrozen(paciente, false)
            local tx, ty, tz = getElementPosition(paciente)
            setElementPosition(paciente, tx - 0.01, ty - 0.01, tz)
        end
    end, 2000, 1)

    local nombre = getPlayerName(paciente)
    exports.chat:me(medico, "intenta reanimar a " .. nombre .. " y lo consigue.")
    setElementHealth(paciente, 100)
    outputDebugString("El medico " .. getPlayerName(medico):gsub("_", " ") .. " ha reanimado a " .. nombre .. ".")
    exports.GMCore:addLogMessage("medico", "El medico " .. getPlayerName(medico):gsub("_", " ") .. " ha reanimado a " .. nombre .. "\n")
end)


addEvent("reanimarBank", true)
addEventHandler("reanimarBank", root, function(medico, paciente)
    if not isElement(medico) or not isElement(paciente) then return end

    local dineroBanco = exports.bank:getDinero(paciente)
    if dineroBanco < precioReanimar then
        exports["crp_notify"]:AddDefault(paciente, "error", "Informacion", "No tienes suficiente dinero en el banco para pagar la reanimación.")
        exports["crp_notify"]:AddDefault(medico, "error", "Informacion", "El paciente no tiene suficiente dinero en el banco.")
        return
    end

    local characterID = exports.players:getCharacterID(paciente)
    local nuevoSaldo = dineroBanco - precioReanimar
    local actualizado = exports.sql:query_free("UPDATE characters SET banco = " .. nuevoSaldo .. " WHERE characterID = " .. characterID)

    if not actualizado then
        outputChatBox("Algo ha fallado al descontar el dinero del banco, contacta con un staff.", medico, 255, 127, 0)
        return
    end

    exports.players:giveMoney(medico, precioReanimar)
    exports["crp_notify"]:AddDefault(medico, "info", "Informacion", "Has recibido $" .. tostring(precioReanimar) .. " por la reanimacion (pago desde banco).")

    triggerClientEvent(paciente, "onClientNoMuerto", paciente)
    removeElementData(paciente, "muerto")
    removeElementData(paciente, "accidente")

    local x, y, z = getElementPosition(paciente)
    local rot = getElementRotation(paciente)
    local skin = getElementModel(paciente)
    local dim = getElementDimension(paciente)
    local int = getElementInterior(paciente)

    exports.items:guardarArmas(paciente, true)
    spawnPlayer(paciente, x, y, z, rot, skin, int, dim)
    fadeCamera(paciente, true)
    setCameraTarget(paciente, paciente)
    setCameraInterior(paciente, int)

    for i = 3, 9 do
        removeElementData(paciente, "herida" .. i)
    end

    local nombre = getPlayerName(paciente)
    exports.chat:me(medico, "intenta reanimar a " .. nombre .. " y lo consigue.")
    exports.factions:giveFactionPresupuesto(2, 300)

    setTimer(function()
        if paciente and isElement(paciente) then
            setPedAnimation(paciente, false)
            toggleAllControls(paciente, true)
            -- Desbloquear controles de armas (bloqueados al morir)
            exports.medico:desbloquearArmasMuerto(paciente)
            setElementFrozen(paciente, false)
            local tx, ty, tz = getElementPosition(paciente)
            setElementPosition(paciente, tx - 0.01, ty - 0.01, tz)
        end
    end, 2000, 1)

    setElementHealth(paciente, 100)
    outputDebugString("El medico " .. getPlayerName(medico):gsub("_", " ") .. " ha reanimado a " .. nombre .. ".")
    exports.GMCore:addLogMessage("medico", "El medico " .. getPlayerName(medico):gsub("_", " ") .. " ha reanimado a " .. nombre .. " (pago desde banco)\n")
    outputChatBox("La faccion ha ganado $300 con la reanimacion.", medico, 0, 255, 0)
end)

function getDistanceBetween(arg1, arg2)
    if not (isElement(arg1) and isElement(arg2)) then return 9999 end
    local x1, y1, z1 = getElementPosition(arg1)
    local x2, y2, z2 = getElementPosition(arg2)
    return getDistanceBetweenPoints3D(x1, y1, z1, x2, y2, z2)
end

addEvent("sura_rechazado", true)
addEventHandler("sura_rechazado", root, function(medico)
    local paciente = source
    if isElement(medico) then
        exports["crp_notify"]:AddDefault(medico, "error", "Servicio rechazado", "El jugador rechazo el servicio de reanimacion.")
    end
    -- Mantener al paciente en el suelo (muerto) al rechazar
    if isElement(paciente) and getElementData(paciente, "muerto") then
        setPedAnimation(paciente, "crack", "crckdeth2", -1, true, false, false, false)
    end
end)

-- Ejecutar reanimación cuando la factura sea pagada (solo para pacientes muertos)
addEvent("facturaPagada", true)
addEventHandler("facturaPagada", root, function(medico, paciente, monto, servicios)
    if not isElement(medico) or not isElement(paciente) then return end
    if not getElementData(paciente, "muerto") then return end -- curar lo maneja medico.lua

    -- panel-interactivo: factura primero → RCP después. No revivir aquí.
    if getElementData(paciente, "panelInteractivo:awaitingRcp") then
        return
    end
    if getElementData(medico, "panelInteractivo:rcpActive") then
        return
    end

    -- Ejecutar reanimación (similar a reanimarEfectivo) pero sin cobrar (ya pagado por crp_billing)
    triggerClientEvent(paciente, "onClientNoMuerto", paciente)
    removeElementData(paciente, "muerto")
    removeElementData(paciente, "accidente")

    local x, y, z = getElementPosition(paciente)
    local rot = getElementRotation(paciente)
    local skin = getElementModel(paciente)
    local dim = getElementDimension(paciente)
    local int = getElementInterior(paciente)

    exports.items:guardarArmas(paciente, true)
    spawnPlayer(paciente, x, y, z, rot, skin, int, dim)
    fadeCamera(paciente, true)
    setCameraTarget(paciente, paciente)
    setCameraInterior(paciente, int)

    for i = 3, 9 do
        removeElementData(paciente, "herida"..tostring(i))
    end

    setTimer(function()
        if paciente and isElement(paciente) then
            setPedAnimation(paciente, false)
            toggleAllControls(paciente, true)
            -- Desbloquear controles de armas (bloqueados al morir)
            exports.medico:desbloquearArmasMuerto(paciente)
            setElementFrozen(paciente, false)
            local tx, ty, tz = getElementPosition(paciente)
            setElementPosition(paciente, tx - 0.01, ty - 0.01, tz)
        end
    end, 2000, 1)

    local nombre = getPlayerName(paciente)
    exports.chat:me(medico, "intenta reanimar a " .. nombre .. " y lo consigue.")
    setElementHealth(paciente, 100)
    outputDebugString("El medico " .. getPlayerName(medico):gsub("_", " ") .. " ha reanimado a " .. nombre .. ". (factura)")
    exports.GMCore:addLogMessage("medico", "El medico " .. getPlayerName(medico):gsub("_", " ") .. " ha reanimado a " .. nombre .. " (factura)\n")
    exports.factions:giveFactionPresupuesto(2, 300)
end)