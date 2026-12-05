local marker

local function onTourMarkerHit(hitElement, matchingDimension)
    if not matchingDimension then
        return
    end

    if getElementType(hitElement) ~= "player" then
        return
    end

    if isPedInVehicle(hitElement) then
        return
    end

    if getElementData(hitElement, "cinematicTour:active") then
        return
    end

    setElementData(hitElement, "cinematicTour:active", true, true)
    triggerClientEvent(hitElement, "cinematicTour:start", hitElement)
end

local function createTourMarker()
    if isElement(marker) then
        destroyElement(marker)
    end

    marker = createMarker(
        MARKER_POS[1],
        MARKER_POS[2],
        MARKER_POS[3] - 1,
        "cylinder",
        MARKER_SIZE,
        220, 40, 40,
        170
    )

    if not marker then
        outputDebugString("[CinematicTour] No se pudo crear el marker.", 1)
        return
    end

    setElementData(marker, "cinematicTour", true, false)
    addEventHandler("onMarkerHit", marker, onTourMarkerHit)
end

addEventHandler("onResourceStart", resourceRoot, function()
    createTourMarker()
end)

addEvent("cinematicTour:finished", true)
addEventHandler("cinematicTour:finished", root, function()
    if client and isElement(client) then
        setElementData(client, "cinematicTour:active", false, true)
    end
end)

addEventHandler("onPlayerQuit", root, function()
    setElementData(source, "cinematicTour:active", false, true)
end)

addCommandHandler("tourreset", function(player)
    setElementData(player, "cinematicTour:active", false, true)
    outputChatBox("Tour reiniciado. Puedes entrar al marker otra vez.", player, 0, 255, 0)
end)
