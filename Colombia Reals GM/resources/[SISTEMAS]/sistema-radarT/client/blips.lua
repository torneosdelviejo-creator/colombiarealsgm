CRPBlips = {
    cached = {},
    lastScan = 0,
    scanInterval = (Config.blips and Config.blips.scanInterval) or 1000,
    replaceByIcon = {},
}

local function buildReplaceIndex()
    CRPBlips.replaceByIcon = {}
    local customs = Config.customBlips
    if type(customs) ~= "table" then
        return
    end
    for i = 1, #customs do
        local c = customs[i]
        local icon = c.replaceNativeIcon
        if icon then
            local bucket = CRPBlips.replaceByIcon[icon]
            if not bucket then
                bucket = {}
                CRPBlips.replaceByIcon[icon] = bucket
            end
            local radius = c.replaceRadius or 30
            bucket[#bucket + 1] = {
                x = c.x,
                y = c.y,
                r2 = radius * radius,
            }
        end
    end
end

function CRPBlips.init()
    buildReplaceIndex()
end

local function resolveBlipColor(blip)
    local ok, r, g, b, a = pcall(getBlipColor, blip)
    if ok and r then
        return tocolor(r, g or 255, b or 255, a or 255)
    end
    return tocolor(255, 255, 255, 255)
end

local function resolveBlipVisibleDistance(blip)
    local dist = getBlipVisibleDistance(blip)
    if dist == nil or dist <= 0 then
        return Config.blips.maxDrawDistance or 6000
    end
    return dist
end

local function isBlipEligible(blip, forBigmap, playerDim, playerInt)
    if not isElement(blip) then
        return false
    end

    -- Nunca dibujar el blip propio adjunto al jugador local.
    if getElementAttachedTo(blip) == localPlayer then
        return false
    end

    if forBigmap then
        -- Paridad con maximap: el mapa grande (F11) muestra todos los blips
        -- sin importar dimensión/interior, salvo los ocultados explícitamente.
        if getElementData(blip, "DoNotDrawOnMaximap") then
            return false
        end
        return true
    end

    playerDim = playerDim or getElementDimension(localPlayer)
    playerInt = playerInt or getElementInterior(localPlayer)

    -- Minimapa: solo blips en la misma dimensión e interior que el jugador.
    if getElementDimension(blip) ~= playerDim then
        return false
    end
    local blipInt = getElementInterior(blip)
    if blipInt ~= nil and blipInt ~= playerInt then
        return false
    end
    return true
end

CRPBlips.bigCached = {}
CRPBlips.lastBigScan = 0

function CRPBlips.invalidateCache()
    CRPBlips.lastScan = 0
    CRPBlips.lastBigScan = 0
end

-- Caché icono→textura por id, para no reconstruir la ruta (string.format) ni
-- repetir la búsqueda por cada blip en cada frame. El guard isElement revalida
-- tras una pérdida de dispositivo (device restore destruye las texturas).
CRPBlips.iconTexCache = {}

function CRPBlips.getIconTexture(icon)
    local iconId = tonumber(icon) or 0

    local cached = CRPBlips.iconTexCache[iconId]
    if cached and isElement(cached) then
        return cached
    end

    local iconPath = (Config.blips and Config.blips.iconPath) or "assets/blips/%d.png"
    local tex
    if iconId >= 0 then
        tex = CRPUtils.getTexture(iconPath:format(iconId))
    end
    if not tex then
        tex = CRPUtils.getTexture("assets/blips/0.png")
            or CRPUtils.getTexture("assets/images/target.png")
            or CRPUtils.getTexture("assets/images/player_marker.png")
    end

    if tex and isElement(tex) then
        CRPBlips.iconTexCache[iconId] = tex
    end
    return tex
end

local function drawBlipMarker(px, py, iconSize, texture, color, postGui)
    local half = iconSize * 0.5
    if texture then
        dxDrawImage(px - half, py - half, iconSize, iconSize, texture, 0, 0, 0, color, postGui)
        return
    end

    local body = math.max(6, iconSize * 0.72)
    local bodyHalf = body * 0.5
    dxDrawRectangle(px - bodyHalf - 1, py - bodyHalf - 1, body + 2, body + 2, tocolor(0, 0, 0, 180), postGui)
    dxDrawRectangle(px - bodyHalf, py - bodyHalf, body, body, color, postGui)
end

local function isSuppressedByCustom(blip, bx, by, icon)
    local bucket = CRPBlips.replaceByIcon[icon or getBlipIcon(blip) or 0]
    if not bucket then
        return false
    end
    if not bx or not by then
        bx, by = getElementPosition(blip)
    end
    for i = 1, #bucket do
        local c = bucket[i]
        local dx, dy = bx - c.x, by - c.y
        if dx * dx + dy * dy <= c.r2 then
            return true
        end
    end
    return false
end

-- Inyecta los POIs custom (Config.customBlips) al final de la lista.
local function appendCustomBlips(list, forBigmap)
    local customs = Config.customBlips
    if type(customs) ~= "table" then
        return
    end
    local maxDist = forBigmap
        and (Config.blips.bigmapMaxDistance or Config.blips.maxDrawDistance or 6000)
        or (Config.blips.maxDrawDistance or 6000)
    for i = 1, #customs do
        local c = customs[i]
        list[#list + 1] = {
            x = c.x,
            y = c.y,
            icon = c.icon or 0,
            color = tocolor(255, 255, 255, 255),
            visible = maxDist,
            name = c.name,
            isCustom = true,
        }
    end
end

local function collectBlips(playerX, playerY, forBigmap)
    local now = getTickCount()
    if forBigmap then
        if now - (CRPBlips.lastBigScan or 0) < 250 then
            return CRPBlips.bigCached
        end
    else
        local scanInterval = (Config.blips and Config.blips.scanInterval) or CRPBlips.scanInterval or 1000
        if now - CRPBlips.lastScan < scanInterval then
            return CRPBlips.cached
        end
        CRPBlips.lastScan = now
    end

    local list = {}
    local minimal = not forBigmap and (Config.radar.detailLevel or 2) == 1
    local playerDim = getElementDimension(localPlayer)
    local playerInt = getElementInterior(localPlayer)

    for _, blip in ipairs(getElementsByType("blip")) do
        if isBlipEligible(blip, forBigmap, playerDim, playerInt) then
            local x, y = getElementPosition(blip)
            -- radarIcon: override para PNGs > 63 (createBlip nativo no los soporta).
            local icon = tonumber(getElementData(blip, "radarIcon")) or getBlipIcon(blip) or 0
            if not isSuppressedByCustom(blip, x, y, icon) then
                list[#list + 1] = {
                    x = x,
                    y = y,
                    icon = icon,
                    -- Iconos con arte propio (≠0) se pintan en blanco para no teñirlos;
                    -- el blip básico (0) conserva su color, igual que el maximap/radar nativo.
                    color = icon ~= 0 and tocolor(255, 255, 255, 255) or resolveBlipColor(blip),
                    visible = forBigmap
                        and (Config.blips.bigmapMaxDistance or Config.blips.maxDrawDistance or 6000)
                        or resolveBlipVisibleDistance(blip),
                }
            end
        end
    end

    if minimal and playerX and playerY and #list > 12 then
        table.sort(list, function(a, b)
            local da = CRPMath.distance2D(playerX, playerY, a.x, a.y)
            local db = CRPMath.distance2D(playerX, playerY, b.x, b.y)
            return da < db
        end)
        while #list > 12 do
            list[#list] = nil
        end
    end

    -- Los POIs custom se agregan siempre (no se recortan por detailLevel).
    appendCustomBlips(list, forBigmap)

    if not forBigmap then
        CRPBlips.cached = list
    else
        CRPBlips.bigCached = list
        CRPBlips.lastBigScan = getTickCount()
    end
    return list
end

local function getMinimapBlipBaseSize()
    local cfg = Config.blips
    local detail = Config.radar.detailLevel or 2
    if detail == 1 then
        return cfg.minimapSizeMinimal or math.floor((cfg.minimapSize or 22) * 0.65)
    end
    return cfg.minimapSize or 22
end

-- Dibuja blips en coordenadas locales del render target (modo plano).
function CRPBlips.drawLocal(size, worldX, worldY)
    local blips = collectBlips(worldX, worldY, false)
    local baseIcon = getMinimapBlipBaseSize()
    local refRt = math.max(64, CRPMath.floorPositive(
        CRPRadar.baseSize * CRPUtils.getHudScale() * (Config.radar.size or 0.7) * (Config.radar.renderScale or 1)
    ))
    local iconSize = math.max(8, math.floor(baseIcon * size / refRt + 0.5))
    local margin = iconSize

    for i = 1, #blips do
        local blip = blips[i]
        local dist = CRPMath.distance2D(worldX, worldY, blip.x, blip.y)
        if dist <= blip.visible then
            local px, py = CRPRender.worldToRT(blip.x, blip.y)

            if px >= -margin and px <= size + margin and py >= -margin and py <= size + margin then
                local texture = CRPBlips.getIconTexture(blip.icon)
                drawBlipMarker(px, py, iconSize, texture, blip.color, false)
            end
        end
    end
end

-- Dibuja blips en pantalla con proyección perspectiva (misma que el mapa).
function CRPBlips.drawScreen(screenX, screenY, w, h, playerX, playerY, format)
    local blips = collectBlips(playerX, playerY, false)
    local baseSize = getMinimapBlipBaseSize()
    baseSize = math.max(8, math.floor(CRPUtils.scaleHud(baseSize) + 0.5))

    for i = 1, #blips do
        local blip = blips[i]
        local dist = CRPMath.distance2D(playerX, playerY, blip.x, blip.y)
        if dist <= blip.visible then
            local lx, ly = CRPPerspective.worldToLocal(blip.x, blip.y, playerX, playerY, w, h)
            if CRPPerspective.isInside(lx, ly, w, h, format) then
                local sizeFactor = 0.5 + (ly / h) * 0.5
                local iconSize = math.max(8, baseSize * sizeFactor)
                local bx = screenX + lx
                local by = screenY + ly
                local texture = CRPBlips.getIconTexture(blip.icon)
                drawBlipMarker(bx, by, iconSize, texture, blip.color, true)
            end
        end
    end
end

-- Mapa grande (F11): sin límite de distancia nativa del blip, solo bigmapMaxDistance.
-- Ya no pinta nombres bajo los iconos; devuelve el nombre del POI que está bajo el
-- cursor para poder mostrarlo como tooltip.
function CRPBlips.drawBigmap(projectWorldToScreen)
    if type(projectWorldToScreen) ~= "function" then
        return nil
    end

    local px, py = getElementPosition(localPlayer)
    local blips = collectBlips(px, py, true)
    local iconSize = CRPUtils.scaleHudInt(Config.blips.bigmapSize or 32)
    local screenW, screenH = guiGetScreenSize()
    local margin = iconSize
    local hitRadius = iconSize * 0.5

    local curX, curY
    if isCursorShowing() then
        local cx, cy = getCursorPosition()
        if cx then
            curX, curY = cx * screenW, cy * screenH
        end
    end
    local hoveredName = nil

    for i = 1, #blips do
        local blip = blips[i]
        local dist = CRPMath.distance2D(px, py, blip.x, blip.y)
        if dist <= blip.visible then
            local sx, sy = projectWorldToScreen(blip.x, blip.y)
            if sx >= -margin and sx <= screenW + margin and sy >= -margin and sy <= screenH + margin then
                local texture = CRPBlips.getIconTexture(blip.icon)
                drawBlipMarker(sx, sy, iconSize, texture, blip.color, false)
                -- Nombres: no se dibujan en el mapa. Se listan en el menú lateral y
                -- se muestran por tooltip al pasar el cursor por encima del icono.
                if blip.name and curX and CRPMath.distance2D(curX, curY, sx, sy) <= hitRadius then
                    hoveredName = { name = blip.name, x = blip.x, y = blip.y }
                end
            end
        end
    end

    return hoveredName
end

-- Lista única de POIs custom (icono + nombre + puntos) para el menú del F11.
function CRPBlips.getLegendEntries()
    local entries = {}
    local indexByName = {}
    local customs = Config.customBlips
    if type(customs) ~= "table" then
        return entries
    end

    for i = 1, #customs do
        local c = customs[i]
        local name = c.name
        if name and name ~= "" then
            local idx = indexByName[name]
            if not idx then
                idx = #entries + 1
                indexByName[name] = idx
                entries[idx] = { icon = c.icon or 0, name = name, points = {} }
            end
            local pts = entries[idx].points
            pts[#pts + 1] = { x = c.x, y = c.y }
        end
    end
    return entries
end

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "blip" then
        CRPBlips.invalidateCache()
    end
end)

addEventHandler("onClientElementDestroy", root, function()
    if getElementType(source) == "blip" then
        CRPBlips.invalidateCache()
    end
end)
