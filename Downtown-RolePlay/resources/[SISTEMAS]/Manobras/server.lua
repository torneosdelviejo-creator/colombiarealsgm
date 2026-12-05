-- server.lua (colocar en la misma resource)
local allowedAnims = {
    ["1"] = "Stunt1",
    ["2"] = "Stunt2",
    ["3"] = "Stunt3",
    ["4"] = "Stunt4",
    ["5"] = "Stunt9",
    ["6"] = "Stunt6",
    ["7"] = "Stunt7",
    ["8"] = "Stunt8",
    ["9"] = "Stunt5",
}

-- cooldown por jugador (segundos)
local COOLDOWN = 0.8
local lastUse = {} -- lastUse[player] = timestamp

addEvent("onBikeAnimTriggered", true)
addEventHandler("onBikeAnimTriggered", resourceRoot, function(animSet, animName, speed)
    if not isElement(client) or getElementType(client) ~= "player" then
        return
    end

    -- anti-cheat: que esté en vehículo y sea conductor y sea bike
    local veh = getPedOccupiedVehicle(client)
    if not veh then
        outputDebugString("[ANTI-CHEAT] "..getPlayerName(client).." no está en vehículo.", 2)
        return
    end
    if getVehicleController(veh) ~= client then
        outputDebugString("[ANTI-CHEAT] "..getPlayerName(client).." no es conductor.", 2)
        return
    end
    if getVehicleType(veh) ~= "Bike" then
        outputDebugString("[ANTI-CHEAT] "..getPlayerName(client).." intento usar anim en no-bike.", 2)
        return
    end

    -- validar whitelist de animSet y animName
    if type(animSet) ~= "string" or allowedAnims[animSet] ~= animName then
        outputDebugString("[ANTI-CHEAT] "..getPlayerName(client).." intentó anim inválida: "..tostring(animSet).."/"..tostring(animName), 2)
        return
    end

    -- validar speed
    if type(speed) ~= "number" then
        speed = tonumber(speed) or 0.3
    end
    if speed < 0 or speed > 2 then
        outputDebugString("[ANTI-CHEAT] "..getPlayerName(client).." intentó speed inválida: "..tostring(speed), 2)
        return
    end

    -- cooldown anti-spam
    local now = getTickCount()
    local last = lastUse[client] or 0
    if now - last < COOLDOWN * 1000 then
        -- opcional: log o notificación
        -- outputChatBox("Espera un poco antes de usar otra animación.", client)
        return
    end
    lastUse[client] = now

    -- todo ok: reenvía a todos los clientes para que reproduzcan la anim sobre el elemento player
    triggerClientEvent(root, "applyBikeAnimClient", resourceRoot, client, animSet, animName, speed)
end)

-- parada de animación (al salir del veh)
addEvent("onBikeAnimStopped", true)
addEventHandler("onBikeAnimStopped", resourceRoot, function()
    if not isElement(client) or getElementType(client) ~= "player" then return end
    triggerClientEvent(root, "stopBikeAnimClient", resourceRoot, client)
end)

-- opcional: limpiar tabla de cooldown si player desconecta
addEventHandler("onPlayerQuit", root, function()
    lastUse[source] = nil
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