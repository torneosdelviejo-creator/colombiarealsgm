--[[ Dibuja zonas dinámicas en el mapa grande (F11). ]]

CRPRadarZones = {
    list = {},
}

local function getZoneColor(zone, alpha)
    local rgb = zone.colorRgb or { 129, 179, 255 }
    return tocolor(rgb[1], rgb[2], rgb[3], alpha or 90)
end

function CRPRadarZones.setList(zones)
    CRPRadarZones.list = type(zones) == "table" and zones or {}
end

function CRPRadarZones.drawOnBigmap(worldToScreenFn)
    for i = 1, #CRPRadarZones.list do
        local z = CRPRadarZones.list[i]
        local x1, y1 = worldToScreenFn(z.x, z.y)
        local x2, y2 = worldToScreenFn(z.x + z.width, z.y + z.height)
        local left, right = math.min(x1, x2), math.max(x1, x2)
        local top, bottom = math.min(y1, y2), math.max(y1, y2)
        local fill = getZoneColor(z, 55)
        local border = getZoneColor(z, 160)
        dxDrawRectangle(left, top, right - left, bottom - top, fill)
        dxDrawRectangle(left, top, right - left, 2, border)
        dxDrawRectangle(left, bottom - 2, right - left, 2, border)
        dxDrawRectangle(left, top, 2, bottom - top, border)
        dxDrawRectangle(right - 2, top, 2, bottom - top, border)
        if z.renderMode == "name" and z.name then
            dxDrawText(z.name, left, top - 18, right, top, border, 1, RadarUI.font("small"), "center", "bottom")
        end
    end
end

function CRPRadarZones.init()
    addEvent("sistema-radarT:syncZones", true)
    addEventHandler("sistema-radarT:syncZones", resourceRoot, function(zones)
        CRPRadarZones.setList(zones)
    end)
    triggerServerEvent("sistema-radarT:requestZones", localPlayer)
end
