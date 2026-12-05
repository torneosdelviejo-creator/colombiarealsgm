TattooPreview = {
    active = false,
    cam = nil,
    zoom = 1.0,
    baseRot = 0,
    extraRot = 0,
    dragging = false,
    lastCursor = nil,
}

local function getPreviewConfig()
    return MeshTattooShopConfig.previewCamera
end

function TattooPreview.start()
    if TattooPreview.active then
        return
    end
    TattooPreview.active = true
    local x, y, z, lx, ly, lz = getCameraMatrix()
    TattooPreview.cam = { x, y, z, lx, ly, lz }
    _, _, TattooPreview.baseRot = getElementRotation(localPlayer)
    TattooPreview.extraRot = 0
    local cfg = getPreviewConfig()
    TattooPreview.zoom = cfg and tonumber(cfg.zoom) or 1.0
    setElementFrozen(localPlayer, true)
    TattooPreview.updateCamera()
end

function TattooPreview.stop()
    if not TattooPreview.active then
        return
    end
    TattooPreview.active = false
    TattooPreview.dragging = false
    TattooPreview.lastCursor = nil
    TattooPreview.cam = nil

    if isElement(localPlayer) then
        setElementFrozen(localPlayer, false)
        setElementRotation(localPlayer, 0, 0, TattooPreview.baseRot)
    end
    setCameraTarget(localPlayer)
end

function TattooPreview.updateCamera()
    if not TattooPreview.active or not isElement(localPlayer) then
        return
    end

    local cfg = getPreviewConfig()
    if cfg and cfg.fixed and cfg.cam and cfg.look then
        local cam, look = cfg.cam, cfg.look
        local t = TattooPreview.zoom
        local cx = look[1] + (cam[1] - look[1]) * t
        local cy = look[2] + (cam[2] - look[2]) * t
        local cz = look[3] + (cam[3] - look[3]) * t
        setCameraMatrix(cx, cy, cz, look[1], look[2], look[3], cfg.roll or 0, cfg.fov or 70)
    else
        local px, py, pz = getElementPosition(localPlayer)
        local yawRad = math.rad(210)
        local pitchRad = math.rad(-8)
        local dist = 4.2 * TattooPreview.zoom
        local lookZ = 0.45
        local lookX, lookY, lookZ = px, py, pz + lookZ
        local cosP = math.cos(pitchRad)
        local cx = lookX + dist * cosP * math.cos(yawRad)
        local cy = lookY + dist * cosP * math.sin(yawRad)
        local cz = lookZ + dist * math.sin(pitchRad)
        setCameraMatrix(cx, cy, cz, lookX, lookY, lookZ)
    end

    setElementRotation(localPlayer, 0, 0, TattooPreview.baseRot + TattooPreview.extraRot)
end

function TattooPreview.isOnViewport(panelX)
    if not isCursorShowing() then
        return false
    end
    local cx, cy = getCursorPosition()
    if not cx then
        return false
    end
    return cx * TattooUI.screenW < panelX - 12
end

function TattooPreview.onCursorMove()
    local cfg = getPreviewConfig()
    if cfg and cfg.fixed then
        TattooPreview.lastCursor = nil
        return
    end
    if not TattooPreview.active or not TattooPreview.dragging then
        TattooPreview.lastCursor = nil
        return
    end
end

function TattooPreview.onWheel(delta, panelX)
    if not TattooPreview.active then
        return
    end
    if TattooPreview.isOnViewport(panelX) then
        local cfg = getPreviewConfig()
        local minZ = cfg and tonumber(cfg.zoomMin) or 0.5
        local maxZ = cfg and tonumber(cfg.zoomMax) or 2.0
        TattooPreview.zoom = math.max(minZ, math.min(maxZ, TattooPreview.zoom + delta * 0.015))
        TattooPreview.updateCamera()
    end
end

function TattooPreview.drawHints(panelX)
    if not TattooPreview.active or not TattooPreview.isOnViewport(panelX) then
        return
    end
    TattooUI.hint(20, TattooUI.screenH - TattooUI.S(48) - 32, "Rueda para zoom  ·  Q/E rotar personaje")
end
