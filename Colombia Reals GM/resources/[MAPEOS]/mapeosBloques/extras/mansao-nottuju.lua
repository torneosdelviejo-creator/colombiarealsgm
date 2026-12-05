-- Mansão Nottuju (antes resource mansao-nottuju): portón /3374 + markers de entrada/salida
if not MapsConfig or not MapsConfig.isEnabled("mansao-nottuju") then return end

local PORTAO_X, PORTAO_Y = 625.79998779297, -1118.5
local PORTAO_Z_CERRADO, PORTAO_Z_ABIERTO = 45.299999237061, 42.5

local portao = createObject(976, PORTAO_X, PORTAO_Y, PORTAO_Z_CERRADO, 0, 0, 34)
local zonaPortao = createColCircle(PORTAO_X, PORTAO_Y, 7)

addCommandHandler("3374", function(player)
    if not isElement(player) then return end
    moveObject(portao, 500, PORTAO_X, PORTAO_Y, PORTAO_Z_ABIERTO)
end)

addEventHandler("onColShapeLeave", zonaPortao, function()
    moveObject(portao, 500, PORTAO_X, PORTAO_Y, PORTAO_Z_CERRADO)
end)

-- { marker x,y,z, destino x,y,z }
local TELEPORTS = {
    { 640.769, -1145.61, 37.999, 656.734, -1131.244, 40.992 },
    { 655.335, -1132.786, 40.992, 642.862, -1148.765, 37.651 },
    { 656.952, -1134.156, 40.593, 653.969, -1124.192, 48.665 },
    { 655.875, -1122.387, 48.665, 659.104, -1135.934, 40.593 },
    { 643.151, -1126.675, 26.555, 657.007, -1130.448, 40.992 },
    { 658.547, -1128.81, 40.992, 646.932, -1127.085, 26.555 },
}

for _, t in ipairs(TELEPORTS) do
    local marker = createMarker(t[1], t[2], t[3], "cylinder", 1.0, 0, 255, 255, 0)
    addEventHandler("onMarkerHit", marker, function(hitElement)
        if getElementType(hitElement) == "player" and not isPedInVehicle(hitElement) then
            setElementPosition(hitElement, t[4], t[5], t[6])
        end
    end)
end
