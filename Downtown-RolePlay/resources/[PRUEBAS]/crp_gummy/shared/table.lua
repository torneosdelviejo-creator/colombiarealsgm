--[[ crp_gummy — identificación de mesas de trabajo ]]

GummyTable = GummyTable or {}

local C = GummyConfig

local function isNearZone(element, zone)
    if type(zone) ~= "table" then
        return false
    end
    local ox, oy, oz = getElementPosition(element)
    local interior = getElementInterior(element)
    local dimension = getElementDimension(element)
    if interior ~= (zone.interior or 0) or dimension ~= (zone.dimension or 0) then
        return false
    end
    local radius = tonumber(zone.radius) or 2.0
    return getDistanceBetweenPoints3D(ox, oy, oz, zone.x, zone.y, zone.z) <= radius
end

local function isExcludedLocation(element)
    if type(C.TABLE_EXCLUSIONS) ~= "table" then
        return false
    end
    local interior = getElementInterior(element)
    local dimension = getElementDimension(element)
    for _, exclusion in ipairs(C.TABLE_EXCLUSIONS) do
        if interior == (exclusion.interior or 0) and dimension == (exclusion.dimension or 0) then
            return true
        end
    end
    return false
end

function GummyTable.isStationObject(element)
    if not isElement(element) or getElementType(element) ~= "object" then
        return false
    end
    if tonumber(getElementModel(element)) ~= tonumber(C.TABLE_MODEL) then
        return false
    end
    if getElementData(element, "crp_target:profile") == "fabricav2" then
        return false
    end
    if getElementData(element, "crp_target:profile") == "fabrica_guette" then
        return false
    end
    if getElementData(element, "crp_target:profile") == "fabrica_ccn" then
        return false
    end
    if tostring(getElementID(element) or "") == "guette_204" then
        return false
    end
    local eid = tostring(getElementID(element) or "")
    if eid:sub(1, 11) == "ccn_fabric_" then
        return false
    end
    if isExcludedLocation(element) then
        return false
    end
    if getElementData(element, "crp_gummy:table") == true then
        return true
    end
    local elementId = tostring(getElementID(element) or "")
    if elementId:sub(1, 6) == "gummy_" then
        return true
    end
    if type(C.TABLE_ZONES) == "table" then
        for _, zone in ipairs(C.TABLE_ZONES) do
            if isNearZone(element, zone) then
                return true
            end
        end
    end
    return false
end
