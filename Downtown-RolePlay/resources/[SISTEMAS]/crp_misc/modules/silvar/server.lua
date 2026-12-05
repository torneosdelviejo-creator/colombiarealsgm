
local segundos = 4 -- ¡Hora de silbar de nuevo! (el tiempo no puede ser inferior a 1, ya que se producirán errores)
local tecla = "n" -- Tacla para silbar


local assobio = {
  tick = {},
  tempo = {},
  doing = {},
};

function Assobiar(jogador)
  if not isPedOnGround (jogador) then return end -- Si el reproductor no está en el suelo, la función NO SE EJECUTA.
  if getElementHealth(jogador) < 5 then return end 
  if isPedInVehicle(jogador) then return end -- Si el jugador está en un vehículo, ¡la función NO EJECUTA!
  if getTickCount() - (assobio.tick[jogador] or 0) >= segundos * 1000 then -- Si el tiempo es más largo que segundos, entonces:
    if assobio.doing[jogador] == false or assobio.doing[jogador] == nil then
      controls(jogador, false)
	 exports.chat:me( jogador, "lleva sus dedos a la boca y hace un silvido." ) 
      setPedAnimation(jogador, "food", "eat_burger", -1, false, false, false, false) -- animación 1
      setTimer(setPedAnimationProgress, 800, 1, jogador, "eat_burger", 1)  -- alguna configuración de animación (¡recomiendo no jugar con ella!)
      assobio.doing[jogador] = true
      assobio.tick[jogador] = getTickCount()	  
      local cx, cy, cz = getElementPosition(jogador)
      triggerClientEvent(getRootElement(), "devs_Assobio", jogador, cx, cy, cz) -- activar el sonido del silbato (archivo client.lua)
      assobio.tempo[jogador] = setTimer(function() -- comienza el tiempo para la animación 2
        setPedAnimation(jogador, "ghands", "gsign2lh", -1, false, false, false, false) -- animación 1
        setTimer(function() -- comienza el momento de terminar el silbato
          cancelAnimn(jogador) -- función que termina el silbato
          controls(jogador, true)
        end, 1000, 1) -- tiempo de animación 2
      end, 1000, 1)  -- tiempo de animación 1
    end
  end
end 

function cancelAnimn(player)
  --setPedAnimation(player) -- Si hay un error, elimine los dos guiones del frente.
  --setPedWalkingStyle(player, 0) -- Si hay un error, elimine los dos guiones del frente.
  assobio.doing[player] = false
  if isTimer (assobio.tempo[player]) then killTimer (assobio.tempo[player]) assobio.tempo[player] = nil end
end

function Res()
  for _, player in ipairs(getElementsByType("player")) do
    assobio.tick[player] = 4
    assobio.doing[player] = false
    bindKey(player, tecla, "down", Assobiar)
  end
end
addEventHandler("onResourceStart", getResourceRootElement(getThisResource()), Res)

function Join()
  for _, player in ipairs(getElementsByType("player")) do
    assobio.tick[player] = 4
    assobio.doing[player] = false
    bindKey(player, tecla, "down", Assobiar)
  end
end
addEventHandler("onPlayerJoin", getRootElement(), Join)

function Clean()
  for _, player in ipairs(getElementsByType("player")) do
    unbindKey(player, tecla, "down", Assobiar)
    if isTimer (assobio.tempo[jogador]) then killTimer (assobio.tempo[jogador]) end
      if assobio.doing[player] then
        destroyElement(assobio.doing[player] )
        assobio.doing[player] = nil
        assobio.tick[player] = nil
      end
  end
end
addEventHandler("onResourceStop", getResourceRootElement(getThisResource()), Clean)

function Wasted()
  for _, player in ipairs(getElementsByType("player")) do
    if isTimer (assobio.tempo[jogador]) then killTimer (assobio.tempo[jogador]) end
      if assobio.doing[player] then
        destroyElement(assobio.doing[player] )
        assobio.doing[player] = nil
        assobio.tick[player] = 4
      end
  end
end
addEventHandler("onPlayerWasted", getRootElement(), Wasted)

function controls(player, state)
  if state == false then
    toggleControl ( player, "jump", false )
  elseif state == true then
    toggleControl ( player, "jump", true )
  end
end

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

