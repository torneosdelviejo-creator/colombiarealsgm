--[[ API exportada servidor — compatible con sqh_custom. ]]

local function parseOnOff(value)
    local t = type(value)
    if t == "boolean" then return value end
    if t == "number" then return value ~= 0 end
    if t == "string" then
        local v = value:lower()
        if v == "on" or v == "1" or v == "true" or v == "show" then return true end
        if v == "off" or v == "0" or v == "false" or v == "hide" then return false end
    end
    return nil
end

function changeMinimapVisualization(player, state)
    if not isElement(player) then return false end
    local parsed = parseOnOff(state)
    if parsed == nil then return false end
    triggerClientEvent(player, "sistema-radarT:setMinimapVisible", player, parsed)
    return true
end

function changeBigmapVisualization(player, state)
    if not isElement(player) then return false end
    local parsed = parseOnOff(state)
    if parsed == nil then return false end
    triggerClientEvent(player, "sistema-radarT:setBigmapVisible", player, parsed)
    return true
end

function createGPSRoute(player, x, y, z)
    if not isElement(player) or not tonumber(x) or not tonumber(y) then
        return false
    end
    triggerClientEvent(player, "crp_radar:setDestination", player, x, y, z or 0)
    return true
end

function createRadarZone(zoneData)
    return RadarZones.create(zoneData)
end

function removeRadarZone(zoneId)
    return RadarZones.remove(zoneId)
end

function getRadarZones()
    return RadarZones.getAll()
end
