-- Objeto extra de MapsFaccs (antes server.lua)
if not MapsConfig or not MapsConfig.isEnabled("MapsFaccs") then return end

addEventHandler("onResourceStart", resourceRoot, function()
    createObject(6964, 2470.505859375, -2104.7756347656, 12.06689414978)
end)
