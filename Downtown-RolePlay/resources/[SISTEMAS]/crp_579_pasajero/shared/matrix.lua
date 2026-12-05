function pasajero579GetOffsetPosition(element, offX, offY, offZ)
    local m = getElementMatrix(element)
    if not m then
        return 0, 0, 0
    end
    local x = offX * m[1][1] + offY * m[2][1] + offZ * m[3][1] + m[4][1]
    local y = offX * m[1][2] + offY * m[2][2] + offZ * m[3][2] + m[4][2]
    local z = offX * m[1][3] + offY * m[2][3] + offZ * m[3][3] + m[4][3]
    return x, y, z
end

function pasajero579WorldDeltaToLocal(element, wx, wy, wz)
    local m = getElementMatrix(element)
    if not m then
        return wx or 0, wy or 0, wz or 0
    end
    local lx = wx * m[1][1] + wy * m[1][2] + wz * m[1][3]
    local ly = wx * m[2][1] + wy * m[2][2] + wz * m[2][3]
    local lz = wx * m[3][1] + wy * m[3][2] + wz * m[3][3]
    return lx, ly, lz
end

-- Aplica un offset local a una posicion/rotacion de componente en mundo.
function pasajero579ApplyLocalOffset(wx, wy, wz, rx, ry, rz, ox, oy, oz)
    ox, oy, oz = tonumber(ox) or 0, tonumber(oy) or 0, tonumber(oz) or 0
    rx, ry, rz = math.rad(tonumber(rx) or 0), math.rad(tonumber(ry) or 0), math.rad(tonumber(rz) or 0)

    local cx, sx = math.cos(rx), math.sin(rx)
    local cy, sy = math.cos(ry), math.sin(ry)
    local cz, sz = math.cos(rz), math.sin(rz)

    -- Matriz ZYX (igual que rotacion tipica MTA)
    local m11 = cy * cz
    local m12 = cy * sz
    local m13 = -sy
    local m21 = sx * sy * cz - cx * sz
    local m22 = sx * sy * sz + cx * cz
    local m23 = sx * cy
    local m31 = cx * sy * cz + sx * sz
    local m32 = cx * sy * sz - sx * cz
    local m33 = cx * cy

    local x = ox * m11 + oy * m21 + oz * m31 + (tonumber(wx) or 0)
    local y = ox * m12 + oy * m22 + oz * m32 + (tonumber(wy) or 0)
    local z = ox * m13 + oy * m23 + oz * m33 + (tonumber(wz) or 0)
    return x, y, z
end

-- Posicion mundo del asiento relativa a chassis_hi (o fallback al vehiculo).
function pasajero579GetComponentSeatWorldPos(vehicle, component, ox, oy, oz)
    if not isElement(vehicle) then
        return nil
    end

    component = tostring(component or "chassis_hi")
    if type(getVehicleComponentPosition) == "function" then
        local wx, wy, wz = getVehicleComponentPosition(vehicle, component, "world")
        local rx, ry, rz = 0, 0, 0
        if type(getVehicleComponentRotation) == "function" then
            rx, ry, rz = getVehicleComponentRotation(vehicle, component, "world")
        end
        if wx and wy and wz then
            return pasajero579ApplyLocalOffset(wx, wy, wz, rx, ry, rz, ox, oy, oz)
        end
    end

    return pasajero579GetOffsetPosition(vehicle, tonumber(ox) or 0, tonumber(oy) or 0, tonumber(oz) or 0)
end

function pasajero579GetFaceRotationOffset(cfg, offsetX)
    cfg = cfg or {}

    if cfg.lockRotationToVehicle == false then
        local m = cfg.manualOffset or {}
        return tonumber(m.rz) or 0
    end

    local extra = tonumber(cfg.forwardRotationOffset) or 0
    local dir = tostring(cfg.faceDirection or "forward"):lower()
    local ox = tonumber(offsetX)

    if ox == nil then
        ox = tonumber((cfg.manualOffset or {}).x) or 0
    end

    if dir == "inner" then
        return -90 + extra
    end

    if dir == "outer" then
        if ox >= 0 then
            return 90 + extra
        end
        return -90 + extra
    end

    return extra
end

function pasajero579GetPlayerFaceRotation(cfg, offsetData)
    if type(offsetData) == "table" and offsetData.rotationOffset ~= nil then
        return tonumber(offsetData.rotationOffset) or 0
    end
    local ox = type(offsetData) == "table" and offsetData.x or nil
    return pasajero579GetFaceRotationOffset(cfg, ox)
end

local MIRROR_RIGHT_ARM = { 21, 22, 23, 24, 25, 26 }
local MIRROR_LEFT_ARM = { 31, 32, 33, 34, 35, 36 }
local MIRROR_TORSO = { 3, 4, 5 }

local function mirrorBoneTriplet(rot)
    return {
        -(tonumber(rot[1]) or 0),
        tonumber(rot[2]) or 0,
        -(tonumber(rot[3]) or 0),
    }
end

function pasajero579MirrorPassengerBones(bones)
    bones = bones or {}
    local out = {}

    for _, boneId in ipairs(MIRROR_TORSO) do
        local rot = bones[boneId]
        if rot then
            out[boneId] = mirrorBoneTriplet(rot)
        end
    end

    for i = 1, #MIRROR_RIGHT_ARM do
        local rId = MIRROR_RIGHT_ARM[i]
        local lId = MIRROR_LEFT_ARM[i]
        local rRot = bones[rId]
        local lRot = bones[lId]
        if rRot then
            out[lId] = mirrorBoneTriplet(rRot)
        end
        if lRot then
            out[rId] = mirrorBoneTriplet(lRot)
        end
    end

    for boneId, rot in pairs(bones) do
        if not out[boneId] then
            out[boneId] = mirrorBoneTriplet(rot)
        end
    end

    return out
end
