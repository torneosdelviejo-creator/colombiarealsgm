-- Puerta detrás del hospital (antes resource bug-detras-hospital). /puerta, facción 24
local puerta = createObject(980, 1078.1513671875, -1308.5791015625, 16.736043930054, 0, 0, 206.96635437012)
local abierta = false
local zCerrada = 16.736043930054
local zAbierta = zCerrada - 5

local function togglePuerta(player)
    if exports.factions:isPlayerInFaction(player, 24) then
        local x, y, z = getElementPosition(player)
        local px, py, pz = getElementPosition(puerta)

        if getDistanceBetweenPoints3D(x, y, z, px, py, pz) > 10 then
            outputChatBox("Estás muy lejos de la puerta.", player, 255, 100, 100)
            return
        end

        if not abierta then
            moveObject(puerta, 1500, px, py, zAbierta)
            outputChatBox("Has abierto la puerta.", player, 100, 255, 100)
        else
            moveObject(puerta, 1500, px, py, zCerrada)
            outputChatBox("Has cerrado la puerta.", player, 255, 100, 100)
        end

        abierta = not abierta
    end
end
addCommandHandler("puerta", togglePuerta)
