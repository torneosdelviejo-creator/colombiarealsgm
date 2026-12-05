AlfombraTransform = AlfombraTransform or {}

--- Posición del elemento como Vector3 table {x,y,z}
local function getPos(element)
    local x, y, z = getElementPosition(element)
    return x, y, z
end

--- Convierte posición mundo a offset local de attach (eje derecho/adelante/arriba del elemento).
function AlfombraTransform.worldToLocalAttachOffset(parent, worldX, worldY, worldZ)
    if not isElement(parent) then
        return 0, 0, 0
    end
    local m = getElementMatrix(parent)
    if not m then
        return worldX - select(1, getPos(parent)), worldY - select(2, getPos(parent)), worldZ - select(3, getPos(parent))
    end
    local px, py, pz = m[4][1], m[4][2], m[4][3]
    local dx, dy, dz = worldX - px, worldY - py, worldZ - pz
    local lx = dx * m[1][1] + dy * m[1][2] + dz * m[1][3]
    local ly = dx * m[2][1] + dy * m[2][2] + dz * m[2][3]
    local lz = dx * m[3][1] + dy * m[3][2] + dz * m[3][3]
    return lx, ly, lz
end

--- Convierte offset local de attach a posición mundo (útil para debug).
function AlfombraTransform.localAttachToWorld(parent, lx, ly, lz)
    if not isElement(parent) then
        return lx, ly, lz
    end
    local m = getElementMatrix(parent)
    if not m then
        local px, py, pz = getPos(parent)
        return px + lx, py + ly, pz + lz
    end
    local px, py, pz = m[4][1], m[4][2], m[4][3]
    local wx = px + lx * m[1][1] + ly * m[2][1] + lz * m[3][1]
    local wy = py + lx * m[1][2] + ly * m[2][2] + lz * m[3][2]
    local wz = pz + lx * m[1][3] + ly * m[2][3] + lz * m[3][3]
    return wx, wy, wz
end

--- Aplica corrección de ejes/nudge antes de attachElements.
function AlfombraTransform.applyAttachOffset(ox, oy, oz)
    ox, oy, oz = tonumber(ox) or 0, tonumber(oy) or 0, tonumber(oz) or 0

    local fix = Config.AttachAxisFix or {}
    if fix.swapXY then
        ox, oy = oy, ox
    end
    if fix.flipX then
        ox = -ox
    end
    if fix.flipY then
        oy = -oy
    end

    local deg = tonumber(Config.AttachOffsetRotDeg) or 0
    if deg ~= 0 then
        local r = math.rad(deg)
        local c, s = math.cos(r), math.sin(r)
        local rx = ox * c - oy * s
        local ry = ox * s + oy * c
        ox, oy = rx, ry
    end

    local n = Config.AttachNudge or {}
    ox = ox + (tonumber(n.x) or 0)
    oy = oy + (tonumber(n.y) or 0)
    oz = oz + (tonumber(n.z) or 0)
    return ox, oy, oz
end
