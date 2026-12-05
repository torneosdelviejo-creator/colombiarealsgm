--[[ Zonas dinámicas del radar (API sqh_custom). ]]

RadarZones = {
    list = {},
    byId = {},
}

local function hexToRgb(hex)
    hex = tostring(hex or "#81B3FF"):gsub("#", "")
    if #hex ~= 6 then
        return 129, 179, 255
    end
    return tonumber(hex:sub(1, 2), 16) or 129,
        tonumber(hex:sub(3, 4), 16) or 179,
        tonumber(hex:sub(5, 6), 16) or 255
end

local function normalizeZone(data)
    if type(data) ~= "table" then
        return nil
    end
    local id = tostring(data.id or "")
    if id == "" then
        return nil
    end
    id = id:gsub("%s+", "_"):lower()
    local width = tonumber(data.width) or 0
    local height = tonumber(data.height) or 0
    if width <= 0 or height <= 0 then
        return nil
    end
    local x = tonumber(data.x)
    local y = tonumber(data.y)
    if not x or not y then
        return nil
    end
    local renderMode = data.renderMode == "name" and "name" or "blip"
    local blipId = tonumber(data.blipId or data.blip) or 41
    local r, g, b = hexToRgb(data.color)
    return {
        id = id,
        name = tostring(data.name or id),
        owner = data.owner and tostring(data.owner) or nil,
        renderMode = renderMode,
        blipId = blipId,
        color = data.color or "#81B3FF",
        colorRgb = { r, g, b },
        icon = data.icon,
        x = x,
        y = y,
        width = width,
        height = height,
    }
end

function RadarZones.broadcast(target)
    triggerClientEvent(target or root, "sistema-radarT:syncZones", resourceRoot, RadarZones.list)
end

function RadarZones.create(zoneData)
    local zone = normalizeZone(zoneData)
    if not zone then
        return false
    end
    if RadarZones.byId[zone.id] then
        for i, z in ipairs(RadarZones.list) do
            if z.id == zone.id then
                RadarZones.list[i] = zone
                RadarZones.byId[zone.id] = zone
                RadarZones.broadcast()
                return zone.id
            end
        end
    end
    RadarZones.list[#RadarZones.list + 1] = zone
    RadarZones.byId[zone.id] = zone
    RadarZones.broadcast()
    return zone.id
end

function RadarZones.remove(zoneId)
    zoneId = tostring(zoneId or ""):gsub("%s+", "_"):lower()
    if zoneId == "" or not RadarZones.byId[zoneId] then
        return false
    end
    for i = #RadarZones.list, 1, -1 do
        if RadarZones.list[i].id == zoneId then
            table.remove(RadarZones.list, i)
            break
        end
    end
    RadarZones.byId[zoneId] = nil
    RadarZones.broadcast()
    return true
end

function RadarZones.getAll()
    return RadarZones.list
end

addEvent("sistema-radarT:requestZones", true)
addEventHandler("sistema-radarT:requestZones", root, function()
    local player = client or source
    if isElement(player) then
        triggerClientEvent(player, "sistema-radarT:syncZones", resourceRoot, RadarZones.list)
    end
end)
