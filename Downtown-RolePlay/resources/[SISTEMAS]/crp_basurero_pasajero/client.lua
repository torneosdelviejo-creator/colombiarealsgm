local CFG = PASAJERO_CFG or {}

local function getAttachOffset(vehicle)
    local manual = CFG.manualOffset or {}
    local off = {
        x = tonumber(manual.x) or 0,
        y = tonumber(manual.y) or 0,
        z = tonumber(manual.z) or 0,
        rx = tonumber(manual.rx) or 0,
        ry = tonumber(manual.ry) or 0,
        rz = tonumber(manual.rz) or 0,
        source = "manual",
    }

    local comp = tostring(CFG.component or "")
    if CFG.useComponentPosition and comp ~= "" and isElement(vehicle) and type(getVehicleComponentPosition) == "function" then
        local cx, cy, cz = getVehicleComponentPosition(vehicle, comp, "parent")
        if cx and cy and cz then
            off.x = cx
            off.y = cy
            off.z = cz
            off.source = "component:" .. comp
        end
    end

    return off
end

local function getGameplayOffset(vehicle)
    local off = getAttachOffset(vehicle)
    if CFG.lockRotationToVehicle ~= false then
        off.rx = 0
        off.ry = 0
        off.rz = 0
    end
    return off
end

addEvent("crp_basurero_pasajero:resolveOffset", true)
addEventHandler("crp_basurero_pasajero:resolveOffset", root, function(vehicle)
    if not isElement(vehicle) then
        return
    end
    triggerServerEvent("crp_basurero_pasajero:attach", localPlayer, vehicle, getGameplayOffset(vehicle))
end)
