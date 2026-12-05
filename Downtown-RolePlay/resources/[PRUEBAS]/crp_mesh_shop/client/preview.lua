ShopPreview = {
    active = false,
    cam = nil,
    zoom = 1.0,
    baseRot = 0,
    extraRot = 0,
    dragging = false,
    lastCursor = nil,
}

local lastCamStamp

local function getPreviewConfig()
    return MeshShopConfig.previewCamera
end

function ShopPreview.setTryOnPose(categoryId)
    if not isElement(localPlayer) then
        return
    end
    local block, anim = "CLOTHES", "CLO_Pose_Loop"
    if categoryId == "torso" or categoryId == "nuevos" or categoryId == "suit" or categoryId == "wardrobe" then
        anim = "CLO_Pose_Torso"
    elseif categoryId == "legs" then
        anim = "CLO_Pose_Legs"
    elseif categoryId == "feet" then
        anim = "CLO_Pose_Shoes"
    elseif categoryId == "extras" then
        anim = "CLO_Pose_Hat"
    end
    setPedAnimation(localPlayer, block, anim, -1, true, false, false, false)
    triggerServerEvent("crp_mesh_shop:pose", localPlayer, block, anim)
end

function ShopPreview.start()
    if ShopPreview.active then
        return
    end
    lastCamStamp = nil
    ShopPreview.active = true
    local x, y, z, lx, ly, lz = getCameraMatrix()
    ShopPreview.cam = { x, y, z, lx, ly, lz }
    _, _, ShopPreview.baseRot = getElementRotation(localPlayer)
    ShopPreview.extraRot = 0
    local cfg = getPreviewConfig()
    ShopPreview.zoom = cfg and tonumber(cfg.zoom) or 1.0
    setElementFrozen(localPlayer, true)
    ShopPreview.updateCamera()
    ShopPreview.setTryOnPose("torso")
end

function ShopPreview.stop()
    if not ShopPreview.active then
        return
    end
    ShopPreview.active = false
    ShopPreview.dragging = false
    ShopPreview.lastCursor = nil
    ShopPreview.cam = nil

    if isElement(localPlayer) then
        setPedAnimation(localPlayer, false)
        setElementFrozen(localPlayer, false)
        setElementRotation(localPlayer, 0, 0, ShopPreview.baseRot)
    end
    pcall(function()
        triggerServerEvent("crp_mesh_shop:pose", localPlayer, false)
    end)

    setCameraTarget(localPlayer)
end

function ShopPreview.updateCamera()
    if not ShopPreview.active or not isElement(localPlayer) then
        return
    end

    local stamp = string.format("%.3f:%.3f", ShopPreview.zoom, ShopPreview.extraRot)
    if stamp == lastCamStamp then
        return
    end
    lastCamStamp = stamp

    local cfg = getPreviewConfig()
    if cfg and cfg.fixed and cfg.cam and cfg.look then
        local cam, look = cfg.cam, cfg.look
        local t = ShopPreview.zoom
        local cx = look[1] + (cam[1] - look[1]) * t
        local cy = look[2] + (cam[2] - look[2]) * t
        local cz = look[3] + (cam[3] - look[3]) * t
        setCameraMatrix(cx, cy, cz, look[1], look[2], look[3], cfg.roll or 0, cfg.fov or 70)
    else
        local px, py, pz = getElementPosition(localPlayer)
        local yawRad = math.rad(210)
        local pitchRad = math.rad(-8)
        local dist = 4.2 * ShopPreview.zoom
        local lookZ = 0.45
        local lookX, lookY, lookZ = px, py, pz + lookZ
        local cosP = math.cos(pitchRad)
        local cx = lookX + dist * cosP * math.cos(yawRad)
        local cy = lookY + dist * cosP * math.sin(yawRad)
        local cz = lookZ + dist * math.sin(pitchRad)
        setCameraMatrix(cx, cy, cz, lookX, lookY, lookZ)
    end

    setElementRotation(localPlayer, 0, 0, ShopPreview.baseRot + ShopPreview.extraRot)
end

function ShopPreview.reset()
    local cfg = getPreviewConfig()
    ShopPreview.zoom = cfg and tonumber(cfg.zoom) or 1.0
    ShopPreview.extraRot = 0
    ShopPreview.updateCamera()
end

function ShopPreview.isOnViewport(panelX)
    if not isCursorShowing() then
        return false
    end
    local cx, cy = getCursorPosition()
    if not cx then
        return false
    end
    return cx * ShopUI.screenW < panelX - 12
end

function ShopPreview.onCursorMove(ax, ay)
    local cfg = getPreviewConfig()
    if cfg and cfg.fixed then
        ShopPreview.lastCursor = nil
        return
    end
    if not ShopPreview.active or not ShopPreview.dragging then
        ShopPreview.lastCursor = nil
        return
    end
end

function ShopPreview.onWheel(delta, panelX)
    if not ShopPreview.active then
        return
    end
    if ShopPreview.isOnViewport(panelX) then
        local cfg = getPreviewConfig()
        local minZ = cfg and tonumber(cfg.zoomMin) or 0.5
        local maxZ = cfg and tonumber(cfg.zoomMax) or 2.0
        ShopPreview.zoom = math.max(minZ, math.min(maxZ, ShopPreview.zoom + delta * 0.015))
        ShopPreview.updateCamera()
    end
end

function ShopPreview.drawHints(panelX)
    if not ShopPreview.active or not ShopPreview.isOnViewport(panelX) then
        return
    end
    ShopUI.hint(20, ShopUI.screenH - ShopUI.S(48) - 32, "Rueda para zoom  ·  Q/E rotar personaje")
end
