function pasajeroGetOffsetPosition(element, offX, offY, offZ)
    local m = getElementMatrix(element)
    if not m then
        return 0, 0, 0
    end
    local x = offX * m[1][1] + offY * m[2][1] + offZ * m[3][1] + m[4][1]
    local y = offX * m[1][2] + offY * m[2][2] + offZ * m[3][2] + m[4][2]
    local z = offX * m[1][3] + offY * m[2][3] + offZ * m[3][3] + m[4][3]
    return x, y, z
end

-- Convierte un delta en coordenadas mundo a offset local del vehiculo (para bajada relativa al montaje).
function pasajeroWorldDeltaToLocal(element, wx, wy, wz)
    local m = getElementMatrix(element)
    if not m then
        return wx or 0, wy or 0, wz or 0
    end
    local lx = wx * m[1][1] + wy * m[1][2] + wz * m[1][3]
    local ly = wx * m[2][1] + wy * m[2][2] + wz * m[2][3]
    local lz = wx * m[3][1] + wy * m[3][2] + wz * m[3][3]
    return lx, ly, lz
end

-- offsetX: posicion lateral del pasajero (manualOffset.x). En espacio del vehiculo:
-- x > 0 = lado derecho, x < 0 = lado izquierdo.
function pasajeroGetFaceRotationOffset(cfg, offsetX)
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
        -- Lado interno: mira hacia el centro del camion (no hacia la calle).
        if ox >= 0 then
            return -90 + extra
        end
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

-- Permite rotationOffset por puesto en manualOffset / manualOffset2 (grados sobre vrz del vehiculo).
function pasajeroGetPlayerFaceRotation(cfg, offsetData)
    if type(offsetData) == "table" and offsetData.rotationOffset ~= nil then
        return tonumber(offsetData.rotationOffset) or 0
    end
    local ox = type(offsetData) == "table" and offsetData.x or nil
    return pasajeroGetFaceRotationOffset(cfg, ox)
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

-- Espejo lateral de la pose (puesto izquierdo del camion).
function pasajeroMirrorPassengerBones(bones)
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
