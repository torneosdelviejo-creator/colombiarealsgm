
function cambiarClaveadm(player, cmd, targetPlayerName, newpassword)
    if not hasObjectPermissionTo(player, "command.banserial", false) then return end
    if not (targetPlayerName) or not newpassword then 
        outputChatBox("Syntax: /changepassx [usuario] [nueva clave]", player, 255, 255, 255) 
        return 
    end

    if exports.admin:setPassword(targetPlayerName, tostring(newpassword)) == true then
        outputChatBox("Contraseña cambiada con éxito para el usuario "..targetPlayerName..".", player, 0, 255, 0)
        outputDebugString("Contraseña cambiada con éxito para el usuario "..targetPlayerName)
    else
        outputChatBox("No se ha podido cambiar su clave.", player, 255, 0, 0)
    end
end
addCommandHandler("ccG", cambiarClaveadm, false, false)

local reanimando = {}

function usarBotiquinComando(player, command, targetName)
    if reanimando[player] then
        exports.infobox:addNotification(player, "Ya estás reanimando", "error")
        return
    end

    local tieneItem, slot, _ = exports.items:has(player, 117)
    if not tieneItem then
        exports.infobox:addNotification(player, "No tienes un botiquín", "error")
        return
    end

    local targetPlayer, nombre = exports.players:getFromName(player, targetName)
    if not targetPlayer then
        exports.infobox:addNotification(player, "Jugador no encontrado", "error")
        return
    end

    if getElementData(player, "muerto") then
        exports.infobox:addNotification(player, "No puedes revivir si estas muerto!", "error")
        return
    end

    if not getElementData(targetPlayer, "muerto") then
        exports.infobox:addNotification(player, "El jugador no está muerto", "error")
        return
    end

    local x1, y1, z1 = getElementPosition(player)
    local x2, y2, z2 = getElementPosition(targetPlayer)
    if getDistanceBetweenPoints3D(x1, y1, z1, x2, y2, z2) > 2 then
        exports.infobox:addNotification(player, "El jugador está demasiado lejos", "error")
        return
    end

    if targetPlayer == player then
        exports.infobox:addNotification(player, "No puedes usar el botiquín en ti mismo", "error")
        return
    end    

    -- Notificaciones
    exports.infobox:addNotification(player, "Estás reanimando a "..nombre, "success")
    exports.infobox:addNotification(targetPlayer, "Estás siendo reanimado por "..getPlayerName(player), "success")
    exports.items:guardarArmas(targetPlayer, true)
    exports.items:take(player, slot)

    -- Animación del médico
    setElementFrozen(player, true)
    setPedAnimation(player, "BOMBER", "BOM_Plant_Loop", -1, true, false, false)
    reanimando[player] = true

    setTimer(function()
        if not isElement(targetPlayer) then return end

        -- Reset médico
        setElementFrozen(player, false)
        setPedAnimation(player)
        reanimando[player] = nil

        -- 🔹 FASE 1: LIMPIAR MUERTE
        setPedAnimation(targetPlayer, false)
        removeElementData(targetPlayer, "muerto")
        removeElementData(targetPlayer, "accidente")
        removeElementData(targetPlayer, "recogido")
        removeElementData(targetPlayer, "MDavisado")
        removeElementData(targetPlayer, "reduccNOMD")
        removeElementData(targetPlayer, "autoreanimacionTimer")

        -- 🔹 FASE 2: Guardar datos previos
        local x, y, z = getElementPosition(targetPlayer)
        local rot = getPedRotation(targetPlayer)
        local skin = getElementModel(targetPlayer)
        local dim = getElementDimension(targetPlayer)
        local int = getElementInterior(targetPlayer)

        -- 🔹 FASE 3: Respawn limpio
        triggerClientEvent(targetPlayer, "onClientNoMuerto", targetPlayer)
        spawnPlayer(targetPlayer, x, y, z, rot, skin, int, dim)
        fadeCamera(targetPlayer, true)
        setCameraTarget(targetPlayer, targetPlayer)
        setCameraInterior(targetPlayer, int)
        setElementHealth(targetPlayer, 20)

        -- 🔹 FASE 4: Bloquear al reanimado unos segundos
        setElementFrozen(targetPlayer, true)
        setPedAnimation(targetPlayer, "clothes", "clo_pose_legs", -1, true, false, false)
        exports.infobox:addNotification(targetPlayer, "Espera 10 segundos para continuar", "warning")

        setTimer(function()
            if not isElement(targetPlayer) then return end
            setElementFrozen(targetPlayer, false)
            setPedAnimation(targetPlayer, false)
            exports.infobox:addNotification(targetPlayer, "Ya puedes continuar, ¡Recuerda rolear heridas!", "warning")
            exports.infobox:addNotification(player, "Lograste devolverle la vida a un civil", "success")
        end, 10000, 1)

        -- 🔹 FASE 5: Verificaciones anti-bug
        setTimer(function()
            if isElement(targetPlayer) then
                setElementFrozen(targetPlayer, false)
                setPedAnimation(targetPlayer, false)
                toggleAllControls(targetPlayer, true)
                local tx, ty, tz = getElementPosition(targetPlayer)
                setElementPosition(targetPlayer, tx + 0.01, ty + 0.01, tz)
            end
        end, 500, 1)

        setTimer(function()
            if isElement(targetPlayer) then
                toggleAllControls(targetPlayer, true)
                setElementFrozen(targetPlayer, false)
                setPedAnimation(targetPlayer, false)
                local tx, ty, tz = getElementPosition(targetPlayer)
                setElementPosition(targetPlayer, tx - 0.01, ty - 0.01, tz)
                outputChatBox("Has sido reanimado. Si no puedes moverte, usa /liberarme", targetPlayer, 0, 255, 0)
            end
        end, 2000, 1)

        setTimer(function()
            if isElement(targetPlayer) then
                toggleAllControls(targetPlayer, true)
                setPedAnimation(targetPlayer, false)
                outputChatBox("Si sigues sin poder moverte, usa /liberarme", targetPlayer, 255, 255, 0)
            end
        end, 5000, 1)

    end, 10000, 1)
end
addCommandHandler("usarboti", usarBotiquinComando)


addCommandHandler("infoambiente", function(player)
    if not isElement(player) then return end

    -- Obtener hora
    local hora, minuto = getTime()

    -- Obtener clima
    local clima = getWeather()

    -- Posición del jugador
    local x, y, z = getElementPosition(player)

    -- Zona
    local zona = getZoneName(x, y, z)

    -- Interior y dimensión
    local interior = getElementInterior(player)
    local dimension = getElementDimension(player)

    -- Mensaje
    outputChatBox("=== 🌍 INFORMACIÓN DEL ENTORNO ===", player, 0, 255, 200, true)
    outputChatBox("🕒 Hora: "..string.format("%02d:%02d", hora, minuto), player, 255, 255, 255, true)
    outputChatBox("🌤️ Clima ID: "..clima, player, 255, 255, 255, true)
    outputChatBox("📍 Zona: "..zona, player, 255, 255, 255, true)
    outputChatBox("📌 Posición: "..math.floor(x)..", "..math.floor(y)..", "..math.floor(z), player, 255, 255, 255, true)
    outputChatBox("🏠 Interior: "..interior.." | 🌐 Dimensión: "..dimension, player, 255, 255, 255, true)
end)
