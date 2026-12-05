--[[ Vista previa 3D: cámara fija (accesorios) o vitrina de objeto (joyería). ]]

AccShopPreview = {
    active = false,
    mode = "player", -- "player" | "showcase"
    zoom = 1.0,
    baseRot = 0,
    objectRot = 0,
    dragging = false,
    lastCursor = nil,
    locationCamera = nil,
    returnPose = nil,
    showcaseObj = nil,
    showcaseKey = nil,
    spin = true,
}

local function getShopCfg()
    local cfg = ConfigAccesorios or {}
    return cfg.Shop or {}
end

local function getShowcaseCfg()
    return getShopCfg().JewelryShowcase
end

local function getPreviewStand()
    if type(AccShopPreview.locationCamera) == "table" and AccShopPreview.locationCamera.x then
        return AccShopPreview.locationCamera
    end
    return getShopCfg().previewStand
end

local function faceForward(rz)
    local yaw = math.rad(tonumber(rz) or 0)
    return -math.sin(yaw), math.cos(yaw)
end

local function placePlayerOnStand()
    local stand = getPreviewStand()
    if type(stand) ~= "table" or not isElement(localPlayer) then
        return false
    end
    local x, y, z = tonumber(stand.x), tonumber(stand.y), tonumber(stand.z)
    local rz = (tonumber(stand.rz) or 0) + (tonumber(stand.pedYaw) or 0)
    if not x or not y or not z then
        return false
    end
    setElementPosition(localPlayer, x, y, z)
    setElementRotation(localPlayer, 0, 0, rz)
    setElementInterior(localPlayer, 0)
    setElementDimension(localPlayer, 0)
    return true
end

function AccShopPreview.setLocationCamera(cam)
    if type(cam) == "table" then
        AccShopPreview.locationCamera = cam
    else
        AccShopPreview.locationCamera = nil
    end
end

function AccShopPreview.setMode(mode)
    AccShopPreview.mode = (mode == "showcase") and "showcase" or "player"
end

local function destroyShowcaseObject()
    local obj = AccShopPreview.showcaseObj
    AccShopPreview.showcaseObj = nil
    AccShopPreview.showcaseKey = nil
    if not isElement(obj) then
        return
    end
    if exports.crp_accesorios and exports.crp_accesorios.destroyPlantWeedObject then
        pcall(function()
            exports.crp_accesorios:destroyPlantWeedObject(obj)
        end)
    end
    if isElement(obj) then
        destroyElement(obj)
    end
end

local function getShowcaseBaseRot()
    local sc = getShowcaseCfg() or {}
    return tonumber(sc.rx) or 0, tonumber(sc.ry) or 0, tonumber(sc.rz) or 0
end

local function createShowcaseObject(variantKey)
    local key = tostring(variantKey or "")
    if key == "" then
        return false
    end
    local sc = getShowcaseCfg()
    if type(sc) ~= "table" then
        return false
    end
    local x = tonumber(sc.x)
    local y = tonumber(sc.y)
    local z = tonumber(sc.z)
    if not x or not y or not z then
        return false
    end

    destroyShowcaseObject()

    local dim = getElementDimension(localPlayer)
    local int = getElementInterior(localPlayer)
    local scale = tonumber(sc.objectScale) or 1.0
    local brx, bry, brz = getShowcaseBaseRot()
    local rz = brz + AccShopPreview.objectRot
    local obj = nil

    if createPlantWeedObject then
        local ok, created = pcall(function()
            return createPlantWeedObject(key, x, y, z, brx, bry, rz, int, dim, scale)
        end)
        if ok and isElement(created) then
            obj = created
        end
    end

    if not isElement(obj) and exports.crp_accesorios and exports.crp_accesorios.createPlantWeedObject then
        local ok, created = pcall(function()
            return exports.crp_accesorios:createPlantWeedObject(key, x, y, z, brx, bry, rz, int, dim, scale)
        end)
        if ok and isElement(created) then
            obj = created
        end
    end

    if not isElement(obj) then
        return false
    end

    setElementCollisionsEnabled(obj, false)
    setElementDimension(obj, dim)
    setElementInterior(obj, int)
    setElementDoubleSided(obj, true)
    if type(setElementShadow) == "function" then
        pcall(setElementShadow, obj, false)
    end
    AccShopPreview.showcaseObj = obj
    AccShopPreview.showcaseKey = key
    AccShopPreview.spin = sc.spin ~= false
    return true
end

function AccShopPreview.showShowcaseObject(variantKey)
    if AccShopPreview.mode ~= "showcase" then
        return false
    end
    AccShopPreview.objectRot = 0
    local ok = createShowcaseObject(variantKey)
    AccShopPreview.updateCamera()
    return ok
end

function AccShopPreview.clearShowcaseObject()
    destroyShowcaseObject()
end

function AccShopPreview.start()
    if AccShopPreview.active then
        return
    end
    AccShopPreview.active = true
    _, _, AccShopPreview.baseRot = getElementRotation(localPlayer)
    AccShopPreview.objectRot = 0
    AccShopPreview.showcaseKey = nil

    if AccShopPreview.mode == "showcase" then
        local sc = getShowcaseCfg() or {}
        AccShopPreview.zoom = tonumber(sc.zoom) or 1.0
        AccShopPreview.spin = sc.spin ~= false
        setElementFrozen(localPlayer, true)
    else
        local px, py, pz = getElementPosition(localPlayer)
        local rx, ry, rz = getElementRotation(localPlayer)
        AccShopPreview.returnPose = {
            x = px, y = py, z = pz,
            rx = rx, ry = ry, rz = rz,
            int = getElementInterior(localPlayer),
            dim = getElementDimension(localPlayer),
        }
        local stand = getPreviewStand()
        AccShopPreview.zoom = stand and tonumber(stand.zoom) or 1.0
        AccShopPreview.baseRot = (stand and tonumber(stand.rz) or rz) + (stand and tonumber(stand.pedYaw) or 0)
        setElementFrozen(localPlayer, true)
        placePlayerOnStand()
        setElementRotation(localPlayer, 0, 0, AccShopPreview.baseRot)
    end
    AccShopPreview.updateCamera()
end

function AccShopPreview.stop()
    if not AccShopPreview.active then
        return
    end
    AccShopPreview.active = false
    AccShopPreview.dragging = false
    AccShopPreview.lastCursor = nil
    destroyShowcaseObject()
    AccShopPreview.mode = "player"
    AccShopPreview.locationCamera = nil

    if isElement(localPlayer) then
        local pose = AccShopPreview.returnPose
        if type(pose) == "table" then
            setElementPosition(localPlayer, pose.x, pose.y, pose.z)
            setElementRotation(localPlayer, pose.rx or 0, pose.ry or 0, pose.rz or 0)
            setElementInterior(localPlayer, pose.int or 0)
            setElementDimension(localPlayer, pose.dim or 0)
        else
            setElementRotation(localPlayer, 0, 0, AccShopPreview.baseRot)
        end
        setElementFrozen(localPlayer, false)
    end
    AccShopPreview.returnPose = nil
    setCameraTarget(localPlayer)
end

function AccShopPreview.updateCamera()
    if not AccShopPreview.active or not isElement(localPlayer) then
        return
    end

    if AccShopPreview.mode == "showcase" then
        local sc = getShowcaseCfg()
        if type(sc) ~= "table" then
            return
        end
        local lx = tonumber(sc.x) or 0
        local ly = tonumber(sc.y) or 0
        local lz = tonumber(sc.z) or 0
        local t = AccShopPreview.zoom
        local brx, bry, brz = getShowcaseBaseRot()

        -- Vista frontal/horizontal: cámara frente a la pieza (no picada al piso).
        local yaw = math.rad(brz + (tonumber(sc.camYaw) or 0))
        local dist = (tonumber(sc.camDist) or 0.9) * t
        local fwdX = -math.sin(yaw)
        local fwdY = math.cos(yaw)
        local cx = lx - fwdX * dist
        local cy = ly - fwdY * dist
        local cz = lz + (tonumber(sc.camHeight) or 0.05)
        local lookZ = lz + (tonumber(sc.lookZ) or 0.02)
        setCameraMatrix(cx, cy, cz, lx, ly, lookZ, 0, tonumber(sc.fov) or 34)

        local obj = AccShopPreview.showcaseObj
        if isElement(obj) then
            if AccShopPreview.spin and not AccShopPreview.dragging then
                AccShopPreview.objectRot = (AccShopPreview.objectRot + (tonumber(sc.spinSpeed) or 28) * 0.016) % 360
            end
            setElementPosition(obj, lx, ly, lz)
            setElementRotation(obj, brx, bry, brz + AccShopPreview.objectRot)
        end
        return
    end

    local stand = getPreviewStand()
    local px, py, pz = getElementPosition(localPlayer)
    local face = AccShopPreview.baseRot
    if type(stand) == "table" and stand.x then
        px, py, pz = tonumber(stand.x) or px, tonumber(stand.y) or py, tonumber(stand.z) or pz
        face = tonumber(stand.rz) or face
        setElementPosition(localPlayer, px, py, pz)
    end
    local fx, fy = faceForward(face)
    local dist = ((stand and tonumber(stand.dist)) or 2.35) * AccShopPreview.zoom
    local height = (stand and tonumber(stand.height)) or 0.62
    local lookZ = pz + ((stand and tonumber(stand.lookZ)) or 0.5)
    setCameraMatrix(
        px + fx * dist, py + fy * dist, pz + height,
        px, py, lookZ,
        0, (stand and tonumber(stand.fov)) or 50
    )

    setElementRotation(localPlayer, 0, 0, AccShopPreview.baseRot)
end

function AccShopPreview.isOnCharacter()
    if not isCursorShowing() or not isElement(localPlayer) then
        return false
    end
    local cx, cy = getCursorPosition()
    if not cx then
        return false
    end
    local sw = AccShopUI and AccShopUI.screenW or guiGetScreenSize()
    local sh = AccShopUI and AccShopUI.screenH or select(2, guiGetScreenSize())
    local mx, my = cx * sw, cy * sh
    local px, py, pz = getElementPosition(localPlayer)
    local hx, hy = getScreenFromWorldPosition(px, py, pz + 0.95, 0, false)
    local fx, fy = getScreenFromWorldPosition(px, py, pz - 0.95, 0, false)
    if not hx or not fx then
        return false
    end
    local top = math.min(hy, fy) - 36
    local bot = math.max(hy, fy) + 28
    local mid = (hx + fx) * 0.5
    return mx >= mid - 170 and mx <= mid + 170 and my >= top and my <= bot
end

function AccShopPreview.isOnViewport(panelX, panelW)
    if not isCursorShowing() then
        return false
    end
    local cx = getCursorPosition()
    if not cx then
        return false
    end
    local x = cx * AccShopUI.screenW
    panelW = tonumber(panelW) or 470
    if panelX < AccShopUI.screenW * 0.5 then
        return x > panelX + panelW + 8
    end
    return x < panelX - 12
end

function AccShopPreview.onCursorMove()
    if not AccShopPreview.active or not AccShopPreview.dragging then
        AccShopPreview.lastCursor = nil
        return
    end
    if not isCursorShowing() then
        return
    end
    local cx = getCursorPosition()
    if not cx then
        return
    end
    cx = cx * AccShopUI.screenW
    if AccShopPreview.lastCursor then
        local dx = cx - AccShopPreview.lastCursor
        if AccShopPreview.mode == "showcase" then
            AccShopPreview.objectRot = AccShopPreview.objectRot - dx * 0.45
            AccShopPreview.spin = false
        else
            AccShopPreview.baseRot = AccShopPreview.baseRot - dx * 0.35
        end
        AccShopPreview.updateCamera()
    end
    AccShopPreview.lastCursor = cx
end

function AccShopPreview.onWheel(delta, panelX, panelW)
    if not AccShopPreview.active then
        return
    end
    if not AccShopPreview.isOnViewport(panelX, panelW) then
        return
    end
    local minZ, maxZ = 0.5, 2.0
    if AccShopPreview.mode == "showcase" then
        local sc = getShowcaseCfg() or {}
        minZ = tonumber(sc.zoomMin) or 0.55
        maxZ = tonumber(sc.zoomMax) or 1.85
    else
        local stand = getPreviewStand()
        minZ = stand and tonumber(stand.zoomMin) or 0.7
        maxZ = stand and tonumber(stand.zoomMax) or 2.6
    end
    AccShopPreview.zoom = math.max(minZ, math.min(maxZ, AccShopPreview.zoom + delta * 0.015))
    AccShopPreview.updateCamera()
end

function AccShopPreview.rotateByKey(delta)
    if not AccShopPreview.active then
        return
    end
    delta = tonumber(delta) or 0
    if AccShopPreview.mode == "showcase" then
        AccShopPreview.objectRot = AccShopPreview.objectRot + delta
        AccShopPreview.spin = false
    else
        AccShopPreview.baseRot = AccShopPreview.baseRot + delta
    end
    AccShopPreview.updateCamera()
end

function AccShopPreview.drawHints(panelX, panelW)
    if not AccShopPreview.active or not AccShopPreview.isOnViewport(panelX, panelW) then
        return
    end
    local t = AccShopUI.theme()
    panelW = tonumber(panelW) or 470
    local x, w
    if panelX < AccShopUI.screenW * 0.5 then
        x = panelX + panelW + 16
        w = math.max(280, AccShopUI.screenW - x - 20)
    else
        x = 20
        w = math.max(300, panelX - 40)
    end
    AccShopUI.roundedRect(x, AccShopUI.screenH - 88, w, 56, 10, AccShopUI.rgba(t.panel, 210), true)
    local tip = "A/D o arrastra · rueda zoom · prueba en vivo"
    if AccShopPreview.mode == "showcase" then
        tip = "A/D o arrastra · rueda zoom · pieza en vitrina"
    end
    dxDrawText(
        tip,
        x + 12, AccShopUI.screenH - 80, x + w - 12, AccShopUI.screenH - 36,
        AccShopUI.rgba(t.muted, 255), 1, AccShopUI.font("small"), "left", "center", true, false, true
    )
end
