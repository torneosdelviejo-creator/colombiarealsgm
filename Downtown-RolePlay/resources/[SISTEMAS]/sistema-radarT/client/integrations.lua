--[[ Puentes con sistemas externos (EMS, mecánico, etc.). ]]

local function setGpsTo(x, y, z)
    if not x or not y then
        return false
    end
    return createGPSRoute(localPlayer, x, y, z or 0)
end

addEvent("Med:SetGPSRoute", true)
addEventHandler("Med:SetGPSRoute", root, function(x, y)
    if source ~= localPlayer then
        return
    end
    setGpsTo(tonumber(x), tonumber(y), 0)
end)

addEvent("Med:ClearGPSRoute", true)
addEventHandler("Med:ClearGPSRoute", root, function()
    if source ~= localPlayer then
        return
    end
    clearRadarRoute()
end)

addEvent("Med:StartRoute", true)
addEventHandler("Med:StartRoute", root, function(call)
    if source ~= localPlayer or type(call) ~= "table" or type(call.pos) ~= "table" then
        return
    end
    setGpsTo(call.pos[1], call.pos[2], call.pos[3])
end)

addEvent("Meca:StartRoute", true)
addEventHandler("Meca:StartRoute", root, function(call)
    if source ~= localPlayer or type(call) ~= "table" or type(call.pos) ~= "table" then
        return
    end
    setGpsTo(call.pos[1], call.pos[2], call.pos[3])
end)

-- Rutas genéricas usadas por scripts legacy.
addEvent("sistema-radarT:setGPS", true)
addEventHandler("sistema-radarT:setGPS", root, function(x, y, z)
    if source ~= localPlayer then
        return
    end
    setGpsTo(tonumber(x), tonumber(y), tonumber(z))
end)

addEvent("sistema-radarT:clearGPS", true)
addEventHandler("sistema-radarT:clearGPS", root, function()
    if source ~= localPlayer then
        return
    end
    clearRadarRoute()
end)

-- sqh_custom / servidor: createGPSRoute vía evento.
addEvent("sistema-radarT:createGPSRoute", true)
addEventHandler("sistema-radarT:createGPSRoute", root, function(x, y, z)
    if source ~= localPlayer then
        return
    end
    setGpsTo(tonumber(x), tonumber(y), tonumber(z))
end)
