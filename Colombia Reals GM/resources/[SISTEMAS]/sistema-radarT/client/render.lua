--[[
    Capa DX del minimapa.
    Modo plano: RT cuadrado + máscara circle_mask.
    Modo perspectiva: pipeline crp_radar_creative (ver perspective.lua).
]]

CRPRender = {
    mapTexture = nil,
    maskRectTexture = nil,
    maskCircleTexture = nil,
    maskOctagonTexture = nil,
    maskShader = nil,
    scrollShader = nil,
    anchor = nil,
    overlayTexture = nil,
    cornerCoverTexture = nil,
    playerArrow = nil,
    renderTarget = nil,
    rtSize = 0,
    textureSize = 4000,
    MAX_RT_SIZE = 512,
    MIN_RT_SIZE = 64,
}

local WHITE = tocolor(255, 255, 255, 255)
local waterColor
local outlineColor

local function loadMapTexture()
    if isElement(CRPRender.mapTexture) then
        destroyElement(CRPRender.mapTexture)
        CRPRender.mapTexture = nil
    end

    local theme = Config.getActiveTheme()
    local path = theme.path
    if not fileExists(path) then
        outputDebugString("[crp_radar] Mapa no encontrado: " .. path, 2)
        return false
    end

    CRPRender.mapTexture = dxCreateTexture(path)
    if not CRPRender.mapTexture or not isElement(CRPRender.mapTexture) then
        outputDebugString("[crp_radar] dxCreateTexture falló: " .. path, 2)
        return false
    end

    local tw, th = dxGetMaterialSize(CRPRender.mapTexture)
    CRPRender.textureSize = math.max(tw or 2048, th or 2048)
    dxSetTextureEdge(CRPRender.mapTexture, "border", tocolor(18, 20, 23, 255))
    return true
end

function CRPRender.init()
    local cfg = Config.radar

    CRPRender.maskRectTexture = CRPUtils.getTexture(cfg.maskRectPath)
    CRPRender.maskCircleTexture = CRPUtils.getTexture(cfg.maskCirclePath)
    CRPRender.maskOctagonTexture = CRPUtils.getTexture(cfg.maskOctagonPath)
    CRPRender.overlayTexture = CRPUtils.getTexture(cfg.overlayPath)
    CRPRender.cornerCoverTexture = CRPUtils.getTexture(cfg.cornerCoverPath)
    CRPRender.playerArrow = CRPUtils.getTexture(cfg.playerArrowPath)
    CRPRender.bakeSquareShadow()

    CRPRender.maskShader = dxCreateShader("assets/shaders/circle_mask.fx", 0, 0, false, "world")
    CRPRender.scrollShader = dxCreateShader("assets/shaders/radar_scroll.fx", 0, 0, false, "world")
    if not CRPRender.maskShader then
        outputDebugString("[crp_radar] Shader circle_mask.fx no disponible; se usará corner_cover.", 2)
    end

    CRPPerspective.init()
    CRPPerspective.bindMaskTexture()

    waterColor = CRPUtils.rgbaTableToColor(cfg.waterColor)
    outlineColor = CRPUtils.rgbaTableToColor(cfg.outlineColor)
end

function CRPRender.loadMapDeferred()
    if loadMapTexture() then
        outputDebugString("[crp_radar] Mapa cargado (" .. CRPRender.textureSize .. "px).", 3)
    else
        outputChatBox("[crp_radar] No se pudo cargar radar.png. Revisa debugscript 3.", 255, 80, 80)
    end
end

function CRPRender.reloadTheme()
    loadMapTexture()
end

function CRPRender.ensureRenderTarget(size)
    size = CRPMath.clamp(math.floor(size + 0.5), CRPRender.MIN_RT_SIZE, CRPRender.MAX_RT_SIZE)
    if CRPRender.renderTarget and CRPRender.rtSize == size and isElement(CRPRender.renderTarget) then
        return CRPRender.renderTarget
    end
    if isElement(CRPRender.renderTarget) then
        destroyElement(CRPRender.renderTarget)
    end
    CRPRender.renderTarget = dxCreateRenderTarget(size, size, true)
    CRPRender.rtSize = size
    return CRPRender.renderTarget
end

function CRPRender.destroy()
    CRPRender.invalidateTargets()
    if isElement(CRPRender.mapTexture) then
        destroyElement(CRPRender.mapTexture)
    end
    if isElement(CRPRender.maskShader) then
        destroyElement(CRPRender.maskShader)
    end
    if isElement(CRPRender.scrollShader) then
        destroyElement(CRPRender.scrollShader)
    end
    CRPRender.scrollShader = nil
    CRPRender.anchor = nil
    CRPPerspective.destroy()
    if CRPRender.squareBgBaked and isElement(CRPRender.squareBg) then
        destroyElement(CRPRender.squareBg)
    end
    CRPRender.mapTexture = nil
    CRPRender.maskShader = nil
    CRPUtils.destroyTextures()
    CRPRender.maskRectTexture = nil
    CRPRender.maskCircleTexture = nil
    CRPRender.maskOctagonTexture = nil
    CRPRender.overlayTexture = nil
    CRPRender.cornerCoverTexture = nil
    CRPRender.playerArrow = nil
    CRPRender.squareBg = nil
end

function CRPRender.invalidateTargets()
    if isElement(CRPRender.renderTarget) then
        destroyElement(CRPRender.renderTarget)
    end
    CRPRender.renderTarget = nil
    CRPRender.rtSize = 0
    CRPRender.anchor = nil
end

-- Tras pérdida de dispositivo D3D (alt-tab, cambio resolución, minimizar).
function CRPRender.onDeviceRestore()
    CRPRender.invalidateTargets()

    if isElement(CRPPerspective.tempRT) then destroyElement(CRPPerspective.tempRT) end
    if isElement(CRPPerspective.mainRT) then destroyElement(CRPPerspective.mainRT) end
    CRPPerspective.tempRT, CRPPerspective.mainRT = nil, nil
    CRPPerspective.rtW, CRPPerspective.rtH = 0, 0

    if isElement(CRPRender.maskShader) then destroyElement(CRPRender.maskShader) end
    if isElement(CRPRender.scrollShader) then destroyElement(CRPRender.scrollShader) end
    CRPRender.maskShader = dxCreateShader("assets/shaders/circle_mask.fx", 0, 0, false, "world")
    CRPRender.scrollShader = dxCreateShader("assets/shaders/radar_scroll.fx", 0, 0, false, "world")
    CRPRender.anchor = nil

    if isElement(CRPPerspective.perspectiveShader) then destroyElement(CRPPerspective.perspectiveShader) end
    if isElement(CRPPerspective.maskShader) then destroyElement(CRPPerspective.maskShader) end
    CRPPerspective.perspectiveShader = dxCreateShader("assets/shaders/radar_perspective.fx", 0, 0, false, "world")
    CRPPerspective.maskShader = dxCreateShader("assets/shaders/radar_mask.fx", 0, 0, false, "world")
    CRPPerspective.bindMaskTexture()

    CRPUtils.destroyTextures()
    local cfg = Config.radar
    CRPRender.maskRectTexture = CRPUtils.getTexture(cfg.maskRectPath)
    CRPRender.maskCircleTexture = CRPUtils.getTexture(cfg.maskCirclePath)
    CRPRender.maskOctagonTexture = CRPUtils.getTexture(cfg.maskOctagonPath)
    CRPRender.overlayTexture = CRPUtils.getTexture(cfg.overlayPath)
    CRPRender.cornerCoverTexture = CRPUtils.getTexture(cfg.cornerCoverPath)
    CRPRender.playerArrow = CRPUtils.getTexture(cfg.playerArrowPath)
    CRPRender.bakeSquareShadow()

    setTimer(function()
        if not isElement(CRPRender.mapTexture) then
            loadMapTexture()
        end
    end, 40, 1)
end

local SHADOW_SIZE = 160

-- preview.png pesa ~2000px. Se aplasta una vez a 160px y se suelta el original.
function CRPRender.bakeSquareShadow()
    if CRPRender.squareBgBaked and isElement(CRPRender.squareBg) then
        destroyElement(CRPRender.squareBg)
    end
    CRPRender.squareBg = nil
    CRPRender.squareBgBaked = false

    local path = Config.radar.squareBgPath
    local src = CRPUtils.getTexture(path)
    if not src or not isElement(src) then
        return
    end

    local rt = dxCreateRenderTarget(SHADOW_SIZE, SHADOW_SIZE, true)
    if not rt then
        CRPRender.squareBg = src
        return
    end

    dxSetRenderTarget(rt, true)
    dxDrawImage(0, 0, SHADOW_SIZE, SHADOW_SIZE, src)
    dxSetRenderTarget()

    if isElement(src) then
        destroyElement(src)
    end
    CRPUtils.textures[path] = nil
    CRPRender.squareBg = rt
    CRPRender.squareBgBaked = true
end

local function drawFallbackMap(size)
    dxDrawRectangle(0, 0, size, size, waterColor, false)
end

CRPRender.proj = { mapX = 0, mapY = 0, ppu = 1, size = 0, north = 0, cosA = 1, sinA = 0 }

function CRPRender.worldToRT(worldX, worldY)
    local p = CRPRender.proj
    local halfWorld = Config.map.worldSize * 0.5
    local bx = (worldX + halfWorld) * p.ppu + p.mapX
    local by = (halfWorld - worldY) * p.ppu + p.mapY
    local center = p.size * 0.5
    local dx = bx - center
    local dy = by - center
    return center + dx * p.cosA - dy * p.sinA,
           center + dx * p.sinA + dy * p.cosA
end

function CRPRender.usesPerspective()
    return CRPPerspective.isReady()
end

-- Dimensiones del radar en pantalla (perspectiva = más bajo que ancho).
function CRPRender.getLayoutSize(baseSize, format)
    baseSize = math.floor(baseSize + 0.5)
    if CRPRender.usesPerspective() then
        local ratio = Config.radar.perspective.aspectRatio or (180 / 330)
        return baseSize, math.floor(baseSize * ratio + 0.5)
    end
    return baseSize, baseSize
end

function CRPRender.composeMinimap(screenSize, worldX, worldY, rotation, format, drawContent)
    screenSize = math.floor(screenSize + 0.5)
    -- Más grande que el radar para poder desplazarlo sin volver a dibujar el mapa.
    local size = CRPMath.clamp(math.floor(screenSize * 1.85 + 0.5), CRPRender.MIN_RT_SIZE, CRPRender.MAX_RT_SIZE)

    local rt = CRPRender.ensureRenderTarget(size)
    if not rt then
        return false
    end

    local worldSize = Config.map.worldSize
    local viewUnits = Config.radar.viewUnits
    local ppu = screenSize / viewUnits
    local mapSize = worldSize * ppu

    local playerPX = (worldX + worldSize * 0.5) * ppu
    local playerPY = (worldSize * 0.5 - worldY) * ppu
    local mapX = size * 0.5 - playerPX
    local mapY = size * 0.5 - playerPY

    -- Norte arriba. El giro y el movimiento se aplican al mostrarlo.
    local proj = CRPRender.proj
    proj.mapX, proj.mapY, proj.ppu, proj.size = mapX, mapY, ppu, size
    proj.north = 0
    proj.cosA, proj.sinA = 1, 0

    dxSetRenderTarget(rt, true)

    if CRPRender.mapTexture then
        dxDrawImage(mapX, mapY, mapSize, mapSize, CRPRender.mapTexture, 0, 0, 0, WHITE)
    else
        drawFallbackMap(size)
    end

    if drawContent then
        drawContent(size, worldX, worldY, 0)
    end

    dxSetRenderTarget()
    CRPRender.anchor = {
        x = worldX,
        y = worldY,
        ppu = ppu,
        size = size,
        view = screenSize,
        tick = getTickCount(),
    }
    return true
end

function CRPRender.canScroll()
    return isElement(CRPRender.scrollShader)
end

function CRPRender.needsRecompose(worldX, worldY, viewSize)
    local a = CRPRender.anchor
    if not a or not isElement(CRPRender.renderTarget) or a.view ~= viewSize then
        return true
    end
    local dx, dy = worldX - a.x, worldY - a.y
    local margin = (a.size - viewSize) * 0.32 / a.ppu
    if margin < 30 then
        margin = 30
    end
    if dx * dx + dy * dy > margin * margin then
        return true
    end
    if getTickCount() - (a.tick or 0) > 700 then
        return true
    end
    return false
end

function CRPRender.drawScrolling(x, y, w, h, worldX, worldY)
    local a = CRPRender.anchor
    local shader = CRPRender.scrollShader
    if not a or not isElement(shader) or not isElement(CRPRender.renderTarget) then
        return false
    end
    local du = (worldX - a.x) * a.ppu / a.size
    local dv = -(worldY - a.y) * a.ppu / a.size
    dxSetShaderValue(shader, "sPicTexture", CRPRender.renderTarget)
    dxSetShaderValue(shader, "gCenter", 0.5 + du, 0.5 + dv)
    dxSetShaderValue(shader, "gRot", CRPPerspective.getMapRotationRad())
    dxSetShaderValue(shader, "gScale", w / a.size, h / a.size)
    dxDrawImage(x, y, w, h, shader, 0, 0, 0, WHITE, true)
    return true
end

local function getMaskForFormat(format)
    if format == "circle" then
        return CRPRender.maskCircleTexture
    end
    if format == "octagon" then
        return CRPRender.maskOctagonTexture or CRPRender.maskCircleTexture
    end
    return CRPRender.maskRectTexture
end

function CRPRender.drawComposedTo(x, y, w, h, format)
    if not isElement(CRPRender.renderTarget) then
        return
    end

    -- El cuadrado no recorta: un blit directo evita el shader en cada frame.
    if format == "square" or not isElement(CRPRender.maskShader) then
        dxDrawImage(x, y, w, h, CRPRender.renderTarget, 0, 0, 0, WHITE, true)
        if format == "circle" then
            CRPRender.drawCornerCover(x, y, w)
        end
        return
    end

    local maskTex = getMaskForFormat(format)
    if maskTex then
        dxSetShaderValue(CRPRender.maskShader, "sPicTexture", CRPRender.renderTarget)
        dxSetShaderValue(CRPRender.maskShader, "sMaskTexture", maskTex)
        dxDrawImage(x, y, w, h, CRPRender.maskShader, 0, 0, 0, WHITE, true)
        return
    end

    dxDrawImage(x, y, w, h, CRPRender.renderTarget, 0, 0, 0, WHITE, true)
end

function CRPRender.drawCornerCover(screenX, screenY, size)
    if CRPRender.cornerCoverTexture then
        dxDrawImage(screenX, screenY, size, size, CRPRender.cornerCoverTexture, 0, 0, 0, WHITE, true)
    end
end

function CRPRender.drawSquareBackground(x, y, w, h, format)
    if format ~= "square" or not isElement(CRPRender.squareBg) then
        return
    end
    -- preview.png es una sombra con el centro opaco. Se dibuja detrás y más
    -- grande: el mapa tapa el negro y solo queda el difuminado alrededor.
    local pad = math.max(CRPUtils.scaleHudInt(16), math.floor(math.min(w, h) * 0.16))
    dxDrawImage(x - pad, y - pad, w + pad * 2, h + pad * 2, CRPRender.squareBg, 0, 0, 0, WHITE, true)
end

function CRPRender.drawOverlay(x, y, w, h, format)
    if format == "circle" and CRPRender.overlayTexture then
        dxDrawImage(x, y, w, h, CRPRender.overlayTexture, 0, 0, 0, WHITE, true)
        return
    end

    -- Octágono y círculo: el borde lo define el shader, no un rectángulo.
    if format == "octagon" or format == "circle" then
        return
    end

    local border = CRPUtils.scaleHudInt(2)
    dxDrawRectangle(x - border, y - border, w + border * 2, border, outlineColor, true)
    dxDrawRectangle(x - border, y + h, w + border * 2, border, outlineColor, true)
    dxDrawRectangle(x - border, y, border, h, outlineColor, true)
    dxDrawRectangle(x + w, y, border, h, outlineColor, true)
end

function CRPRender.drawPlayerArrow(x, y, w, h)
    local cfg = Config.radar
    local arrowSize = CRPUtils.scaleHudInt(cfg.playerArrowSize or 26)
    local anchorY
    if CRPRender.usesPerspective() then
        anchorY = (cfg.perspective and cfg.perspective.arrowAnchorY) or 0.65
    else
        anchorY = cfg.arrowAnchorY2D or 0.5
    end
    local cx = x + w * 0.5
    local cy = y + h * anchorY

    if CRPRender.playerArrow then
        dxDrawImage(cx - arrowSize * 0.5, cy - arrowSize * 0.5, arrowSize, arrowSize, CRPRender.playerArrow, 0, 0, 0, WHITE, true)
    else
        dxDrawLine(cx, cy - arrowSize * 0.5, cx - arrowSize * 0.35, cy + arrowSize * 0.35, tocolor(129, 179, 255, 255), 2, true)
        dxDrawLine(cx, cy - arrowSize * 0.5, cx + arrowSize * 0.35, cy + arrowSize * 0.35, tocolor(129, 179, 255, 255), 2, true)
    end
end

function CRPRender.drawRouteLocal(size, routePoints, playerX, playerY, startIndex)
    local n = routePoints and #routePoints or 0
    if n < 1 then return end
    startIndex = startIndex or 1
    if startIndex > n then return end

    local cfg = Config.radar
    local refSize = math.max(64, CRPMath.floorPositive(
        CRPRadar.baseSize * CRPUtils.getHudScale() * (Config.radar.size or 0.7) * (Config.radar.renderScale or 1)
    ))
    local scale = size / refSize
    local lineWidth = math.max(2, math.floor((cfg.routeLineWidth or 4) * scale + 0.5))
    local outlineWidth = lineWidth + (cfg.routeOutlineExtra or 2)
    local routeColor = CRPUtils.rgbaTableToColor(cfg.routeLineColor)
    local outlineCol = CRPUtils.rgbaTableToColor(cfg.routeOutlineColor or { 12, 28, 45, 200 })

    local margin = size * 0.25
    local lo, hi = -margin, size + margin
    local px, py = {}, {}
    px[1], py[1] = CRPRender.worldToRT(playerX, playerY)
    local count = 1
    for i = startIndex, n do
        count = count + 1
        px[count], py[count] = CRPRender.worldToRT(routePoints[i].x, routePoints[i].y)
    end

    local visible = {}
    for i = 1, count - 1 do
        local ax, ay, bx, by = px[i], py[i], px[i + 1], py[i + 1]
        if (ax >= lo and ax <= hi and ay >= lo and ay <= hi) or (bx >= lo and bx <= hi and by >= lo and by <= hi) then
            visible[#visible + 1] = i
        end
    end

    for k = 1, #visible do
        local i = visible[k]
        dxDrawLine(px[i], py[i], px[i + 1], py[i + 1], outlineCol, outlineWidth)
    end
    for k = 1, #visible do
        local i = visible[k]
        dxDrawLine(px[i], py[i], px[i + 1], py[i + 1], routeColor, lineWidth)
    end
end

-- Ruta GPS dibujada en pantalla (modo perspectiva).
function CRPRender.drawRouteScreen(screenX, screenY, w, h, routePoints, playerX, playerY, startIndex, format)
    local n = routePoints and #routePoints or 0
    if n < 1 then return end
    startIndex = startIndex or 1
    if startIndex > n then return end

    local cfg = Config.radar
    local hudScale = CRPUtils.getHudScale()
    local lineWidth = math.max(2, math.floor((cfg.routeLineWidth or 4) * hudScale + 0.5))
    local outlineWidth = lineWidth + (cfg.routeOutlineExtra or 2)
    local routeColor = CRPUtils.rgbaTableToColor(cfg.routeLineColor)
    local outlineCol = CRPUtils.rgbaTableToColor(cfg.routeOutlineColor or { 12, 28, 45, 200 })

    local px, py = {}, {}
    px[1], py[1] = CRPPerspective.worldToScreen(playerX, playerY, playerX, playerY, screenX, screenY, w, h)
    local count = 1
    for i = startIndex, n do
        count = count + 1
        px[count], py[count] = CRPPerspective.worldToScreen(
            routePoints[i].x, routePoints[i].y, playerX, playerY, screenX, screenY, w, h
        )
    end

    local function drawSegs(color, width)
        for i = 1, count - 1 do
            local lx = (px[i] + px[i + 1]) * 0.5 - screenX
            local ly = (py[i] + py[i + 1]) * 0.5 - screenY
            if CRPPerspective.isInside(lx, ly, w, h, format) then
                dxDrawLine(px[i], py[i], px[i + 1], py[i + 1], color, width, true)
            end
        end
    end

    drawSegs(outlineCol, outlineWidth)
    drawSegs(routeColor, lineWidth)
end
