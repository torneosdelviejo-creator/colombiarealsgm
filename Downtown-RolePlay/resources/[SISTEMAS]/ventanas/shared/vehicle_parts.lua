VehicleParts = {}

local NO_CONTROL_TYPES = {
    Bike = true,
    BMX = true,
    Quad = true,
    Boat = true,
    Heli = true,
    Plane = true,
    Train = true,
}

function VehicleParts.getVehicleCategory(vehicle)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
        return "none"
    end

    local vType = getVehicleType(vehicle) or "Automobile"
    if NO_CONTROL_TYPES[vType] then
        if vType == "Bike" or vType == "BMX" or vType == "Quad" then
            return "bike"
        end
        return "unsupported"
    end

    if VehicleParts.supportsWindow(vehicle, 5) or VehicleParts.supportsWindow(vehicle, 3) then
        return "four_door"
    end

    if VehicleParts.supportsDoor(vehicle, 4) or VehicleParts.supportsDoor(vehicle, 5) then
        return "four_door"
    end

    return "two_door"
end

function VehicleParts.supportsDoor(vehicle, doorId)
    if not isElement(vehicle) then
        return false
    end
    local ok = pcall(getVehicleDoorOpenRatio, vehicle, doorId)
    return ok
end

--- isVehicleWindowOpen es CLIENT-ONLY en MTA.
function VehicleParts.supportsWindow(vehicle, windowId)
    if not isElement(vehicle) then
        return false
    end
    if type(isVehicleWindowOpen) ~= "function" then
        return false
    end
    local ok = pcall(isVehicleWindowOpen, vehicle, windowId)
    return ok
end

function VehicleParts.isDoorOpen(vehicle, doorId)
    if not isElement(vehicle) then
        return false
    end
    local ok, ratio = pcall(getVehicleDoorOpenRatio, vehicle, doorId)
    if not ok then
        return false
    end
    return (ratio or 0) > 0.05
end

function VehicleParts.isWindowOpen(vehicle, windowId)
    if not isElement(vehicle) or type(isVehicleWindowOpen) ~= "function" then
        return false
    end
    local ok, state = pcall(isVehicleWindowOpen, vehicle, windowId)
    if not ok then
        return false
    end
    return state == true
end

--- Misma lógica que el GUI antiguo: todas las puertas en autos;
--- ventanas filtradas en cliente con isVehicleWindowOpen.
function VehicleParts.buildControls(vehicle)
    local controls = {}
    if not isElement(vehicle) then
        return controls
    end

    local category = VehicleParts.getVehicleCategory(vehicle)
    if category == "bike" or category == "unsupported" or category == "none" then
        return controls
    end

    for _, def in ipairs(PartDefinitions) do
        local supported = false

        if def.kind == "door" then
            if def.door <= 3 then
                supported = true
            elseif category == "four_door" then
                supported = true
            else
                supported = VehicleParts.supportsDoor(vehicle, def.door)
            end
        elseif def.kind == "window" then
            supported = VehicleParts.supportsWindow(vehicle, def.window)
        end

        if supported then
            table.insert(controls, {
                id = def.id,
                kind = def.kind,
                door = def.door,
                window = def.window,
                iconKey = def.iconKey,
                label = def.label,
            })
        end
    end

    return controls
end

function VehicleParts.getCategoryLabel(category)
    if category == "four_door" then
        return "4 puertas"
    elseif category == "two_door" then
        return "2 puertas"
    elseif category == "bike" then
        return "Moto"
    end
    return ""
end
