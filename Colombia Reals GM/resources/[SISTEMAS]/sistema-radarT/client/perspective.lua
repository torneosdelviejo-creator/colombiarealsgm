--[[
    Perspectiva 3D del minimapa — port fiel de crp_radar_creative.
    Shader + proyección inversa idénticos al original.
]]

CRPPerspective = {
    perspectiveShader = nil,
    maskShader = nil,
    tempRT = nil,
    mainRT = nil,
    rtW = 0,
    rtH = 0,
    smoothedRotation = 0,
    MAX_RT_SIZE = 512,
}

local function normalizeAngleRad(angle)
    local pi2 = math.pi * 2
    angle = angle % pi2
    if angle > math.pi then
        angle = angle - pi2
    end
    return angle
end

local function headingDegFromDir(dx, dy)
    return math.deg(math.atan2(dy, dx)) + 360 + 90
end

-- Misma lógica que crp_radar_creative: vehículo usa su matriz, a pie usa cámara.
local function getHeadingDegFull()
    local player = localPlayer
    if not player then
        return 0
    end

    if isPedInVehicle(player) then
        local veh = getPedOccupiedVehicle(player)
        if isElement(veh) then
            local m = getElementMatrix(veh)
            return headingDegFromDir(m[2][1], m[2][2])
        end
    end

    local camX, camY, _, lookX, lookY = getCameraMatrix()
    return headingDegFromDir(lookX - camX, lookY - camY)
end

function CRPPerspective.init()
    CRPPerspective.perspectiveShader = dxCreateShader("assets/shaders/radar_perspective.fx", 0, 0, false, "world")
    CRPPerspective.maskShader = dxCreateShader("assets/shaders/radar_mask.fx", 0, 0, false, "world")

    if not CRPPerspective.perspectiveShader then
        outputDebugString("[crp_radar] Shader radar_perspective.fx no disponible.", 2)
    end
    if not CRPPerspective.maskShader then
        outputDebugString("[crp_radar] Shader radar_mask.fx no disponible.", 2)
    end
end

local function bindMaskTextureToPerspectiveShader()
    if not isElement(CRPPerspective.maskShader) then
        return
    end
    local maskTex = CRPRender.maskOctagonTexture or CRPRender.maskCircleTexture
    if maskTex and isElement(maskTex) then
        dxSetShaderValue(CRPPerspective.maskShader, "gMaskTexture", maskTex)
    end
end

function CRPPerspective.bindMaskTexture()
    bindMaskTextureToPerspectiveShader()
end

function CRPPerspective.destroy()
    if isElement(CRPPerspective.tempRT) then destroyElement(CRPPerspective.tempRT) end
    if isElement(CRPPerspective.mainRT) then destroyElement(CRPPerspective.mainRT) end
    if isElement(CRPPerspective.perspectiveShader) then destroyElement(CRPPerspective.perspectiveShader) end
    if isElement(CRPPerspective.maskShader) then destroyElement(CRPPerspective.maskShader) end
    CRPPerspective.tempRT = nil
    CRPPerspective.mainRT = nil
    CRPPerspective.perspectiveShader = nil
    CRPPerspective.maskShader = nil
end

function CRPPerspective.isReady()
    local p = Config.radar.perspective
    return p and p.enabled
        and isElement(CRPPerspective.perspectiveShader)
        and isElement(CRPPerspective.maskShader)
end

function CRPPerspective.getZoom()
    local p = Config.radar.perspective
    if p and p.zoom then
        return p.zoom
    end
    return 12
end

function CRPPerspective.getMapRotationRad()
    local heading = getHeadingDegFull()
    local target = -math.rad(heading - 180)
    local delta = normalizeAngleRad(target - CRPPerspective.smoothedRotation)

    if math.abs(delta) > math.rad(100) then
        CRPPerspective.smoothedRotation = target
    else
        CRPPerspective.smoothedRotation = normalizeAngleRad(
            CRPPerspective.smoothedRotation + delta * 0.28
        )
    end
    return CRPPerspective.smoothedRotation
end

function CRPPerspective.worldToMapUV(worldX, worldY)
    local half = Config.map.worldSize * 0.5
    local u = (worldX + half) / Config.map.worldSize
    local v = 1 - ((worldY + half) / Config.map.worldSize)
    return u, v
end

-- Contexto de proyección por frame. Todo lo que NO depende del blip concreto
-- (posición del jugador en UV, rotación, pivote, zoom) se calcula una sola vez
-- por frame y se reutiliza para cada blip / segmento de ruta. Antes esto se
-- recalculaba por cada blip (incluida la lectura de la matriz de cámara dentro
-- de getMapRotationRad), lo que disparaba el "lua timing" con muchos blips.
CRPPerspective._proj = {
    valid = false, px = nil, py = nil, rot = nil,
    cfgZoom = nil, cfgInt = nil, cfgAnchor = nil,
    playerU = 0, playerV = 0, zoom = 12, cosR = 1, sinR = 0,
    pivotX = 0, pivotY = 0, perspective = 0.4, kDepth = 1, invExpo = 1,
}

function CRPPerspective.invalidateProjection()
    CRPPerspective._proj.valid = false
end

local function ensureProjection(playerX, playerY)
    local proj = CRPPerspective._proj
    local p = Config.radar.perspective
    -- La rotación ya fue actualizada por renderMap() al inicio del frame; aquí
    -- solo se lee (no se vuelve a avanzar el suavizado).
    local rot = CRPPerspective.smoothedRotation

    if proj.valid
        and proj.px == playerX and proj.py == playerY and proj.rot == rot
        and proj.cfgZoom == p.zoom and proj.cfgInt == p.intensity
        and proj.cfgAnchor == p.arrowAnchorY then
        return proj
    end

    local perspective = p.intensity or 0.4
    local anchorY = p.arrowAnchorY or 0.65

    local playerU, playerV = CRPPerspective.worldToMapUV(playerX, playerY)

    -- Pivote (constante por frame). anchorX = 0.5 ⇒ pivotX = 0.
    -- Nota: calX/calY se cancelan al restar mapOffset del target, así que no
    -- afectan la posición local del blip (solo el offset del mapa en el shader).
    local pivotDepth = 1.0 - math.pow(1.0 - anchorY, 1.0 + perspective * 0.8)

    proj.playerU, proj.playerV = playerU, playerV
    proj.zoom = CRPPerspective.getZoom()
    proj.cosR, proj.sinR = math.cos(rot), math.sin(rot)
    proj.pivotX = 0
    proj.pivotY = (pivotDepth - 0.5) * (1.0 + perspective * 0.3)
    proj.perspective = perspective
    proj.kDepth = 1.0 + perspective * 0.3
    proj.invExpo = 1.0 / (1.0 + perspective * 0.8)

    proj.valid = true
    proj.px, proj.py, proj.rot = playerX, playerY, rot
    proj.cfgZoom, proj.cfgInt, proj.cfgAnchor = p.zoom, p.intensity, p.arrowAnchorY
    return proj
end

-- Inversa exacta de radar_perspective.fx (copiada de blips_c.lua del creative).
-- Usa el contexto de proyección por frame (ensureProjection) para no repetir por
-- cada blip los cálculos que son constantes durante el frame.
function CRPPerspective.worldToLocal(worldX, worldY, playerX, playerY, w, h)
    local proj = ensureProjection(playerX, playerY)

    local pointU, pointV = CRPPerspective.worldToMapUV(worldX, worldY)
    local cx = (pointU - proj.playerU) * proj.zoom
    local cy = (pointV - proj.playerV) * proj.zoom

    local centeredX = cx * proj.cosR + cy * proj.sinR + proj.pivotX
    local centeredY = -cx * proj.sinR + cy * proj.cosR + proj.pivotY

    local depth = centeredY / proj.kDepth + 0.5
    if depth < 0 then depth = 0 elseif depth > 1 then depth = 1 end

    local inv = 1.0 - depth
    if inv < 0 then inv = 0 end
    local uvY = 1.0 - math.pow(inv, proj.invExpo)

    local perspectiveFactor = 1.0 - ((uvY - 0.5) * proj.perspective)
    if perspectiveFactor < 0.0001 and perspectiveFactor > -0.0001 then
        perspectiveFactor = perspectiveFactor < 0 and -0.0001 or 0.0001
    end
    local uvX = (centeredX / perspectiveFactor) + 0.5

    return uvX * w, uvY * h
end

function CRPPerspective.worldToScreen(worldX, worldY, playerX, playerY, screenX, screenY, w, h)
    local lx, ly = CRPPerspective.worldToLocal(worldX, worldY, playerX, playerY, w, h)
    return screenX + lx, screenY + ly
end

function CRPPerspective.isInside(lx, ly, w, h, format)
    local margin = 10
    if format == "circle" then
        local cx, cy = w * 0.5, h * 0.5
        local radius = math.min(w, h) * 0.5
        local dx, dy = lx - cx, ly - cy
        return (dx * dx + dy * dy) < (radius - margin) * (radius - margin)
    end
    if format == "octagon" then
        local aspect = w / math.max(h, 1)
        local cx, cy = lx - w * 0.5, ly - h * 0.5
        local nx = (cx / (w * 0.5)) * aspect
        local ny = cy / (h * 0.5)
        local ax, ay = math.abs(nx), math.abs(ny)
        local oct = math.max(math.max(ax, ay), (ax + ay) * 0.70710678)
        return oct < 0.94
    end
    return lx > margin and lx < w - margin and ly > margin and ly < h - margin
end

function CRPPerspective.ensureTargets(w, h)
    local maxRt = CRPPerspective.MAX_RT_SIZE or 640
    w = CRPMath.clamp(math.floor(w + 0.5), 32, maxRt)
    h = CRPMath.clamp(math.floor(h + 0.5), 32, maxRt)
    if CRPPerspective.rtW == w and CRPPerspective.rtH == h
        and isElement(CRPPerspective.tempRT)
        and isElement(CRPPerspective.mainRT) then
        return true
    end
    if isElement(CRPPerspective.tempRT) then destroyElement(CRPPerspective.tempRT) end
    if isElement(CRPPerspective.mainRT) then destroyElement(CRPPerspective.mainRT) end
    CRPPerspective.tempRT = dxCreateRenderTarget(w, h, true)
    CRPPerspective.mainRT = dxCreateRenderTarget(w, h, true)
    CRPPerspective.rtW, CRPPerspective.rtH = w, h
    return CRPPerspective.tempRT and CRPPerspective.mainRT
end

function CRPPerspective.getMaskType(format)
    if format == "square" then return 1 end
    if format == "octagon" then return 2 end
    return 0
end

-- Rellena mainRT (mapa con perspectiva). No pinta a pantalla.
function CRPPerspective.composeMap(w, h, playerX, playerY, format)
    if not CRPPerspective.isReady() or not CRPRender.mapTexture then
        return false
    end
    CRPPerspective.invalidateProjection()
    w = math.floor(w + 0.5)
    h = math.floor(h + 0.5)
    if not CRPPerspective.ensureTargets(w, h) then
        return false
    end

    local p = Config.radar.perspective
    local playerU, playerV = CRPPerspective.worldToMapUV(playerX, playerY)
    local offsetX = playerU - 0.5 + (p.mapCalibrateX or 0)
    local offsetY = playerV - 0.5 + (p.mapCalibrateY or 0)
    local rotation = CRPPerspective.getMapRotationRad()

    local shader = CRPPerspective.perspectiveShader
    dxSetShaderValue(shader, "gTexture", CRPRender.mapTexture)
    dxSetShaderValue(shader, "gRotation", rotation)
    dxSetShaderValue(shader, "gPerspective", p.intensity or 0.4)
    dxSetShaderValue(shader, "gZoom", CRPPerspective.getZoom())
    dxSetShaderValue(shader, "gMapOffset", offsetX, offsetY)
    dxSetShaderValue(shader, "gAnchorUV", 0.5, p.arrowAnchorY or 0.65)

    dxSetRenderTarget(CRPPerspective.tempRT, true)
    dxDrawImage(0, 0, w, h, shader)
    dxSetRenderTarget()

    dxSetShaderValue(CRPPerspective.maskShader, "gTexture", CRPPerspective.tempRT)
    dxSetShaderValue(CRPPerspective.maskShader, "gMaskType", CRPPerspective.getMaskType(format))
    dxSetShaderValue(CRPPerspective.maskShader, "gAspect", w / math.max(h, 1))

    local maskTex = CRPRender.maskOctagonTexture or CRPRender.maskCircleTexture
    if maskTex and isElement(maskTex) then
        dxSetShaderValue(CRPPerspective.maskShader, "gMaskTexture", maskTex)
    end

    dxSetRenderTarget(CRPPerspective.mainRT, true)
    dxDrawImage(0, 0, w, h, CRPPerspective.maskShader)
    dxSetRenderTarget()
    return true
end

function CRPPerspective.drawCached(screenX, screenY, w, h)
    if not isElement(CRPPerspective.mainRT) then
        return false
    end
    w = math.floor(w + 0.5)
    h = math.floor(h + 0.5)
    dxDrawImage(screenX, screenY, w, h, CRPPerspective.mainRT, 0, 0, 0, tocolor(255, 255, 255, 255), true)
    return true
end

function CRPPerspective.renderMap(screenX, screenY, w, h, playerX, playerY, format)
    if not CRPPerspective.composeMap(w, h, playerX, playerY, format) then
        return false
    end
    return CRPPerspective.drawCached(screenX, screenY, w, h)
end
