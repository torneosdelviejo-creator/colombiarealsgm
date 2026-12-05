-- client.lua (colócalo en la carpeta del resource)
-- Cargar IFPs locales (cada cliente los carga)
local loadedIFPs = {}
for i = 1, 9 do
    local fname = tostring(i)..".ifp"
    local handle = engineLoadIFP(fname, tostring(i))
    if handle then
        loadedIFPs[i] = handle
        -- opcional: outputDebugString("IFP cargado: "..fname)
    else
        outputDebugString("ERROR: No se pudo cargar IFP: "..fname, 2)
    end
end

-- Evento que el servidor manda para aplicar anim a un jugador (los clients lo ejecutan localmente)
addEvent("applyBikeAnimClient", true)
addEventHandler("applyBikeAnimClient", root, function(targetPlayer, animSet, animName, speed)
    -- Validar
    if not isElement(targetPlayer) or getElementType(targetPlayer) ~= "player" then return end
    -- Solo aplicar si el jugador está streamedeado en este cliente
    if not isElementStreamedIn(targetPlayer) then return end
    -- Evitar errors: comprobar que animSet corresponde a un número y que el ifp fue cargado
    local setIndex = tonumber(animSet)
    if not setIndex or not loadedIFPs[setIndex] then
        -- si no se cargó, ignorar para evitar crash
        return
    end
    -- Aplicar animación localmente sobre el elemento objetivo
    setPedAnimation(targetPlayer, animSet, animName, -1, false, false, true, true)
    -- Ajustar velocidad un tic después para asegurar que la anim cargó
    setTimer(function()
        if isElement(targetPlayer) then
            setPedAnimationSpeed(targetPlayer, animName, tonumber(speed) or 0.3)
        end
    end, 50, 1)
end)

-- Evento para detener animación
addEvent("stopBikeAnimClient", true)
addEventHandler("stopBikeAnimClient", root, function(targetPlayer)
    if not isElement(targetPlayer) or getElementType(targetPlayer) ~= "player" then return end
    if not isElementStreamedIn(targetPlayer) then return end
    setPedAnimation(targetPlayer, false)
end)

-- Cliente -> servidor: pedir que se reproduzca la animación (solo envía solicitud)
local function requestBikeAnim(animSet, animName, speed)
    local veh = getPedOccupiedVehicle(localPlayer)
    if not veh then return end
    if getVehicleController(veh) ~= localPlayer then return end
    if getVehicleType(veh) ~= "Bike" then return end
    -- enviar al server para que valide y reenvíe
    triggerServerEvent("onBikeAnimTriggered", resourceRoot, animSet, animName, speed)
end

-- binds (1..9)
bindKey("1", "down", function() requestBikeAnim("1","Stunt1",0.3) end)
bindKey("2", "down", function() requestBikeAnim("2","Stunt2",0.3) end)
bindKey("3", "down", function() requestBikeAnim("3","Stunt3",0.3) end)
bindKey("4", "down", function() requestBikeAnim("4","Stunt4",0.3) end)
bindKey("5", "down", function() requestBikeAnim("5","Stunt9",0.3) end)
bindKey("6", "down", function() requestBikeAnim("6","Stunt6",0.3) end)
bindKey("7", "down", function() requestBikeAnim("7","Stunt7",0.3) end)
bindKey("8", "down", function() requestBikeAnim("8","Stunt8",0.3) end)
bindKey("9", "down", function() requestBikeAnim("9","Stunt5",0.2) end)

-- avisar al servidor que se detuvo (al salir del veh)
addEventHandler("onClientVehicleExit", root, function(thePlayer)
    if thePlayer == localPlayer then
        triggerServerEvent("onBikeAnimStopped", resourceRoot)
    end
end)






--[[
 ▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄
 ███╗   ███╗████████╗ █████╗    ███████╗ █████╗     ███╗   ███╗ ██████╗ ██████╗ ███████╗█
 ████╗ ████║╚══██╔══╝██╔══██╗██╗██╔════╝██╔══██╗    ████╗ ████║██╔═══██╗██╔══██╗██╔════╝█
 ██╔████╔██║   ██║   ███████║╚═╝███████╗███████║    ██╔████╔██║██║   ██║██║  ██║███████╗█
 ██║╚██╔╝██║   ██║   ██╔══██║██╗╚════██║██╔══██║    ██║╚██╔╝██║██║   ██║██║  ██║╚════██║█
 ██║ ╚═╝ ██║   ██║   ██║  ██║╚═╝███████║██║  ██║    ██║ ╚═╝ ██║╚██████╔╝██████╔╝███████║█
 █╚═╝     ╚═╝   ╚═╝   ╚═╝  ╚═╝   ╚══════╝╚═╝  ╚═╝    ╚═╝     ╚═╝ ╚═════╝ ╚═════╝ ╚══════█
 █                                                                                      █
 █                ┌───────────────────────────────────────────────────┐                 █
 █                ┤MAIS DE 1000 MODS DESCOMPILADOS COM DOWNLOAD DIRETO┤                 █
 █                └───────────────────────────────────────────────────┘                 █
 █                   ┌─────────────────────────────────────────────┐                    █
 █                   ┤ A MAIOR COMUNIDADE DE MODS DO MTA BRASIL 🥇 ┤                    █
 █                   └─────────────────────────────────────────────┘                    █
 █                          ┌───────────────────────────────┐                           █
 █                          ┤  LINK DE CONVITE PERMANENTE:  ┤                           █
 █                          ┤ https://discord.gg/KXV2GHtJtg ┤                           █
 █                          ┤ https://discord.gg/KXV2GHtJtg ┤                           █
 █                          ┤ https://discord.gg/KXV2GHtJtg	┤                           █
 █                          └───────────────────────────────┘                           █
 █ ┌────────────────────────────────────────┐                                           █
 ├≡┤ Canais que postamos mods todos os dias │                                           █
 █ └────────────────────────────────────────┘                                           █
 █ ┤ Veiculos-Low-Poly                                                                  █
 █ ┤ Armas-Exclusivas                                                                   █
 █ ┤ Skins-Exclusivas                                                                   █
 █ ┤ Concessionárias                                                                    █
 █ ┤ Modelagens                                                                         █
 █ ┤ Sons-Armas                                                                         █
 █ ┤ Exclusivos - Mods Exclusivos                                                       █
 █ ┤ Interiores                                                                         █
 █ ┤ Animações                                                                          █
 █ ┤ Resources                                                                          █
 █ ┤ ls-full-br - Uma conversão de mapas para deixar los santos brasileira              █
 █ ┤ Calçadas                                                                           █
 █ ┤ Mapas                                                                              █
 █ ┤ Radar                                                                              █
 █ ┤ Huds                                                                               █
 █                                                                                      █
 ██▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄██
 ]]