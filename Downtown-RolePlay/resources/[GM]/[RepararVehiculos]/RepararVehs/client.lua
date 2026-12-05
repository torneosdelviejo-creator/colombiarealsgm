local repairSound = nil

addEvent("reparar:playSound", true)
addEventHandler("reparar:playSound", resourceRoot, function()
    if repairSound and isElement(repairSound) then
        stopSound(repairSound)
        repairSound = nil
    end
    repairSound = playSound("mando.mp3")
    if repairSound then
        setSoundVolume(repairSound, 0.7)
    end
end)

addEvent("reparar:stopSound", true)
addEventHandler("reparar:stopSound", resourceRoot, function()
    if repairSound and isElement(repairSound) then
        stopSound(repairSound)
        repairSound = nil
    end
end)

