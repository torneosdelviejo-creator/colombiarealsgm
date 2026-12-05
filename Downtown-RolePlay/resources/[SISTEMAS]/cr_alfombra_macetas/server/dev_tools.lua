--[[ Recalcula offsets de attach mirando una alfombra en el mapa ]]

local function isStaff(player)
    return hasObjectPermissionTo(player, "command.shutdown", false)
        or hasObjectPermissionTo(player, "general.adminpanel", false)
end

addCommandHandler("alfombraoffsetadd", function(player, cmd, wx, wy, wz)
    if not isStaff(player) then
        return
    end
    wx, wy, wz = tonumber(wx), tonumber(wy), tonumber(wz)
    if not wx then
        outputChatBox("Uso: /alfombraoffsetadd <worldX> <worldY> <worldZ> (mirando la alfombra con target)", player, 255, 180, 80)
        return
    end

    local alfombra = getPedTarget and getPedTarget(player) or nil
    if not isElement(alfombra) or getElementType(alfombra) ~= "object" then
        local tx, ty, tz = getElementPosition(player)
        local best, bestDist = nil, 8
        for _, obj in ipairs(getElementsByType("object", root, true)) do
            if getElementData(obj, "crp_target:profile") == "alfombra" or getElementData(obj, "cr_alfombra:registered") then
                local ox, oy, oz = getElementPosition(obj)
                local d = getDistanceBetweenPoints3D(tx, ty, tz, ox, oy, oz)
                if d < bestDist then
                    best, bestDist = obj, d
                end
            end
        end
        alfombra = best
    end

    if not isElement(alfombra) then
        outputChatBox("No hay alfombra cerca. Apunta a una o colócala primero.", player, 255, 100, 100)
        return
    end

    local lx, ly, lz = AlfombraTransform.worldToLocalAttachOffset(alfombra, wx, wy, wz)
    outputChatBox(
        ("    { x = %.4f, y = %.4f, z = %.6f },"):format(lx, ly, lz),
        player, 180, 255, 180
    )
end)

addCommandHandler("alfombradebug", function(player)
    if not isStaff(player) then
        return
    end
    local tx, ty, tz = getElementPosition(player)
    local best, bestDist = nil, 6
    for _, obj in ipairs(getElementsByType("object", root, true)) do
        if getElementData(obj, "crp_target:profile") == "alfombra" or getElementData(obj, "cr_alfombra:registered") then
            local ox, oy, oz = getElementPosition(obj)
            local d = getDistanceBetweenPoints3D(tx, ty, tz, ox, oy, oz)
            if d < bestDist then
                best, bestDist = obj, d
            end
        end
    end
    if not isElement(best) then
        outputChatBox("No hay alfombra cerca.", player, 255, 100, 100)
        return
    end
    local minX, minY, minZ, maxX, maxY, maxZ = getElementBoundingBox(best)
    local lx, ly, lz = AlfombraTransform.worldToLocalAttachOffset(best, tx, ty, tz)
    local fx, fy, fz = AlfombraTransform.applyAttachOffset(lx, ly, lz)
    outputChatBox(
        ("BBox local center: %.2f, %.2f, %.2f | Tu pos local: %.2f, %.2f, %.2f | Con fix: %.2f, %.2f, %.2f"):format(
            (minX + maxX) * 0.5, (minY + maxY) * 0.5, (minZ + maxZ) * 0.5,
            lx, ly, lz, fx, fy, fz
        ),
        player, 200, 220, 255
    )
end)
