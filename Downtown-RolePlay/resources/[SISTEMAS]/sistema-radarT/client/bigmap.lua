--[[
    Mapa grande (F11). Dibujo directo a pantalla (rectangular, sin máscara).
    Soporta zoom (rueda), paneo (arrastrar) y marcar destino (clic derecho).
]]

CRPBigmap = {
    open = false,
    zoom = 1.0,
    targetZoom = 1.0,
    zoomTick = 0,
    camX = 0,
    camY = 0,
    dragging = false,
    dragLastX = 0,
    dragLastY = 0,
    destination = nil,
}

local WHITE = tocolor(255, 255, 255, 255)

-- Eventos de compatibilidad con maximap (los escuchan recursos externos).
addEvent("onClientPlayerMapShow")
addEvent("onClientPlayerMapHide")

local function getViewScale()
    local _, screenH = guiGetScreenSize()
    return (screenH / Config.map.worldSize) * CRPBigmap.zoom
end

local function worldToScreen(wx, wy)
    local screenW, screenH = guiGetScreenSize()
    local scale = getViewScale()
    local sx = screenW * 0.5 + (wx - CRPBigmap.camX) * scale
    local sy = screenH * 0.5 - (wy - CRPBigmap.camY) * scale
    return sx, sy
end

local function screenToWorld(sx, sy)
    local screenW, screenH = guiGetScreenSize()
    local scale = getViewScale()
    local wx = CRPBigmap.camX + (sx - screenW * 0.5) / scale
    local wy = CRPBigmap.camY - (sy - screenH * 0.5) / scale
    return wx, wy
end

-- Se exponen para el puente de compatibilidad con maximap (getMapFromWorldPosition, etc.).
CRPBigmap.worldToScreen = worldToScreen
CRPBigmap.screenToWorld = screenToWorld

local function drawMap()
    local worldSize = Config.map.worldSize
    local scale = getViewScale()
    local drawSize = worldSize * scale
    local left, top = worldToScreen(-worldSize * 0.5, worldSize * 0.5)
    if CRPRender.mapTexture then
        dxDrawImage(left, top, drawSize, drawSize, CRPRender.mapTexture, 0, 0, 0, WHITE)
    end
end

local function drawBlips()
    return CRPBlips.drawBigmap(worldToScreen)
end

local cursorArrow
local cursorArrowReady = false

local function getCursorArrow()
    if cursorArrowReady then
        return cursorArrow
    end
    cursorArrowReady = true
    local tex = CRPUtils.getTexture("assets/images/cursor_arrow.png")
    if tex and isElement(tex) then
        cursorArrow = tex
    end
    return cursorArrow
end

local function drawPlayer()
    local x, y = getElementPosition(localPlayer)
    local sx, sy = worldToScreen(x, y)
    local arrow = getCursorArrow() or CRPRender.playerArrow
    local arrowSize = CRPUtils.scaleHudInt(28)
    local half = arrowSize * 0.5
    local _, _, rotZ = getElementRotation(localPlayer)
    if arrow then
        dxDrawImage(sx - half, sy - half, arrowSize, arrowSize, arrow, math.abs(360 - rotZ), 0, 0, WHITE)
    else
        dxDrawRectangle(sx - 4, sy - 4, 8, 8, tocolor(255, 255, 255, 255))
    end
end

local guideCross
local guideCrossReady = false

local function getGuideCross()
    if guideCrossReady then
        return guideCross
    end
    guideCrossReady = true
    local tex = CRPUtils.getTexture("assets/images/map_cross.png")
    if tex and isElement(tex) then
        guideCross = tex
    end
    return guideCross
end

local function drawGuideCross()
    local tex = getGuideCross()
    if not tex then
        return
    end
    local screenW, screenH = guiGetScreenSize()
    local size = CRPUtils.scaleHudInt(256)
    dxDrawImage((screenW - size) * 0.5, (screenH - size) * 0.5, size, size, tex, 0, 0, 0, WHITE)
end

local function drawCursorArrow()
    local cx, cy = getCursorPosition()
    if not cx then
        return
    end
    local screenW, screenH = guiGetScreenSize()
    cx, cy = cx * screenW, cy * screenH
    local tex = getCursorArrow()
    local size = CRPUtils.scaleHudInt(22)
    if not tex then
        return
    end
    dxDrawImage(cx - size * 0.5, cy, size, size, tex, 0, 0, 0, WHITE, true)
end

local function updateZoom()
    local now = getTickCount()
    local dt = now - (CRPBigmap.zoomTick or now)
    CRPBigmap.zoomTick = now
    if dt < 0 then dt = 0 end
    if dt > 40 then dt = 40 end
    local target = CRPBigmap.targetZoom or CRPBigmap.zoom
    local step = dt * 0.005
    if step > 1 then step = 1 end
    CRPBigmap.zoom = CRPBigmap.zoom + (target - CRPBigmap.zoom) * step
end

local function drawRoute()
    local route = CRPRadar.routePoints
    if not route or #route < 1 then
        return
    end
    local startIdx = CRPRadar.routeStart or 1
    local screenW, screenH = guiGetScreenSize()
    local color = CRPUtils.rgbaTableToColor(Config.radar.routeLineColor)

    -- Conector desde el jugador hasta el primer nodo aún no alcanzado.
    local prevX, prevY = getElementPosition(localPlayer)
    for i = startIdx, #route do
        local ax, ay = worldToScreen(prevX, prevY)
        local bx, by = worldToScreen(route[i].x, route[i].y)
        local minX, maxX = math.min(ax, bx), math.max(ax, bx)
        local minY, maxY = math.min(ay, by), math.max(ay, by)
        if maxX >= 0 and minX <= screenW and maxY >= 0 and minY <= screenH then
            dxDrawLine(ax, ay, bx, by, color, 3)
        end
        prevX, prevY = route[i].x, route[i].y
    end
end

local waypointMark
local waypointMarkReady = false

local function getWaypointMark()
    if waypointMarkReady then
        return waypointMark
    end
    waypointMarkReady = true
    local tex = CRPUtils.getTexture("assets/images/waypoint.png")
    if tex and isElement(tex) then
        waypointMark = tex
    end
    return waypointMark
end

local function drawDestination()
    if not CRPBigmap.destination then
        return
    end
    local d = CRPBigmap.destination
    local sx, sy = worldToScreen(d.x, d.y)
    local tex = getWaypointMark()
    local size = CRPUtils.scaleHudInt(28)
    if tex then
        dxDrawImage(sx - size * 0.5, sy - size * 0.5, size, size, tex, 0, 0, 0, WHITE)
    end
end

local legendIndex = {}

local function focusLegend(entry)
    local points = entry and entry.points
    if type(points) ~= "table" or #points == 0 then
        return
    end
    local i = (legendIndex[entry.name] or 0) + 1
    if i > #points then
        i = 1
    end
    legendIndex[entry.name] = i
    local p = points[i]
    CRPBigmap.pan = {
        fromX = CRPBigmap.camX,
        fromY = CRPBigmap.camY,
        toX = p.x,
        toY = p.y,
        start = getTickCount(),
        dur = 320,
    }
end

local function updatePan()
    local pan = CRPBigmap.pan
    if not pan then
        return
    end
    local t = (getTickCount() - pan.start) / pan.dur
    if t >= 1 then
        CRPBigmap.camX, CRPBigmap.camY = pan.toX, pan.toY
        CRPBigmap.pan = nil
        return
    end
    local s = t * t * (3 - 2 * t)
    CRPBigmap.camX = pan.fromX + (pan.toX - pan.fromX) * s
    CRPBigmap.camY = pan.fromY + (pan.toY - pan.fromY) * s
end

local function drawHud()
    local screenW, screenH = guiGetScreenSize()
    local titleFont = RadarUI.font("title")
    local bodyFont = RadarUI.font("small")
    dxDrawText("Mapa - crp_radar", 0, 20, screenW, 44, tocolor(255, 255, 255, 230), 1, titleFont, "center", "top")
    dxDrawText("Rueda: zoom  |  Arrastrar: mover  |  Clic: ir al lugar  |  Doble clic: ruta  |  Clic derecho: marcar  |  F11: cerrar",
        0, screenH - 40, screenW, screenH - 16, tocolor(200, 200, 200, 220), 1, bodyFont, "center", "top")
end

-- Caja con esquinas redondas. El SVG se crea una vez por tamaño.
local roundTex = {}

local function drawRounded(x, y, w, h, radius, color)
    w = math.max(1, math.floor(w + 0.5))
    h = math.max(1, math.floor(h + 0.5))
    radius = math.max(1, math.floor(radius + 0.5))
    if radius * 2 > h then
        radius = math.floor(h * 0.5)
    end
    local key = w .. "x" .. h .. "x" .. radius
    local tex = roundTex[key]
    if tex == nil then
        local svg = string.format(
            "<svg width='%d' height='%d' xmlns='http://www.w3.org/2000/svg'><rect width='%d' height='%d' rx='%d' ry='%d' fill='#ffffff'/></svg>",
            w, h, w, h, radius, radius
        )
        tex = svgCreate(w, h, svg) or false
        roundTex[key] = tex
    end
    if tex and tex ~= false then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, color)
    else
        dxDrawRectangle(x, y, w, h, color)
    end
end

-- Nombres a la derecha. Un clic mueve el mapa hasta ese lugar.
local function drawLegend()
    CRPBigmap.legendHits = {}
    local entries = CRPBlips.getLegendEntries and CRPBlips.getLegendEntries()
    if type(entries) ~= "table" or #entries == 0 then
        return
    end

    local screenW, screenH = guiGetScreenSize()
    local font = RadarUI.font("small")
    local iconSize = CRPUtils.scaleHudInt(16)
    local padX = CRPUtils.scaleHudInt(8)
    local padY = CRPUtils.scaleHudInt(4)
    local gap = CRPUtils.scaleHudInt(6)
    local rowGap = CRPUtils.scaleHudInt(4)
    local margin = CRPUtils.scaleHudInt(14)
    local textH = dxGetFontHeight(1, font)
    local boxH = math.max(iconSize, textH) + padY * 2
    local y = margin

    for i = 1, #entries do
        if y + boxH > screenH - margin then
            break
        end
        local e = entries[i]
        local textW = dxGetTextWidth(e.name, 1, font)
        local boxW = padX + iconSize + gap + textW + padX
        local boxX = screenW - margin - boxW
        local radius = math.floor(boxH * 0.42)
        drawRounded(boxX, y, boxW, boxH, radius, tocolor(8, 10, 14, 220))
        local tex = CRPBlips.getIconTexture(e.icon)
        local iconY = y + (boxH - iconSize) * 0.5
        if tex then
            dxDrawImage(boxX + padX, iconY, iconSize, iconSize, tex, 0, 0, 0, WHITE)
        end
        dxDrawText(e.name, boxX + padX + iconSize + gap, y, boxX + boxW - padX, y + boxH,
            tocolor(255, 255, 255, 240), 1, font, "left", "center", true)
        CRPBigmap.legendHits[#CRPBigmap.legendHits + 1] = {
            x = boxX, y = y, w = boxW, h = boxH, entry = e,
        }
        y = y + boxH + rowGap
    end
end

-- Tooltip con el nombre del POI que está bajo el cursor.
local function drawBlipTooltip(name)
    local cx, cy = getCursorPosition()
    if not cx then
        return
    end
    local screenW, screenH = guiGetScreenSize()
    cx, cy = cx * screenW, cy * screenH

    local font = RadarUI.font("small")
    local padX = CRPUtils.scaleHudInt(8)
    local padY = CRPUtils.scaleHudInt(4)
    local textW = dxGetTextWidth(name, 1, font)
    local textH = dxGetFontHeight(1, font)
    local boxW = textW + padX * 2
    local boxH = textH + padY * 2
    local offset = CRPUtils.scaleHudInt(18)

    local boxX = cx + offset
    local boxY = cy + offset
    if boxX + boxW > screenW then boxX = screenW - boxW end
    if boxY + boxH > screenH then boxY = screenH - boxH end

    drawRounded(boxX, boxY, boxW, boxH, math.floor(boxH * 0.4), tocolor(0, 0, 0, 210))
    dxDrawText(name, boxX + padX, boxY, boxX + boxW - padX, boxY + boxH,
        tocolor(255, 255, 255, 255), 1, font, "left", "center")
end

local function onRender()
    updateZoom()
    local screenW, screenH = guiGetScreenSize()
    dxDrawRectangle(0, 0, screenW, screenH, tocolor(10, 12, 14, 255))
    drawMap()
    -- Zonas nativas (radararea) y zonas custom (setCustomMapZones): paridad con maximap.
    if CRPMaximapCompat and CRPMaximapCompat.drawOnBigmap then
        CRPMaximapCompat.drawOnBigmap(worldToScreen)
    end
    if CRPRadarZones and CRPRadarZones.drawOnBigmap then
        CRPRadarZones.drawOnBigmap(worldToScreen)
    end
    drawRoute()
    local hovered = drawBlips()
    CRPBigmap.hoveredBlip = hovered
    drawDestination()
    drawPlayer()
    drawGuideCross()
    drawHud()
    drawLegend()
    if hovered and hovered.name then
        drawBlipTooltip(hovered.name)
    end
    updatePan()
    drawCursorArrow()

    if CRPBigmap.dragging then
        local cx, cy = getCursorPosition()
        if cx then
            cx, cy = cx * screenW, cy * screenH
            local scale = getViewScale()
            CRPBigmap.camX = CRPBigmap.camX - (cx - CRPBigmap.dragLastX) / scale
            CRPBigmap.camY = CRPBigmap.camY + (cy - CRPBigmap.dragLastY) / scale
            CRPBigmap.dragLastX, CRPBigmap.dragLastY = cx, cy
        end
    end
end

local function onZoom(key)
    local target = CRPBigmap.targetZoom or CRPBigmap.zoom
    if key == "mouse_wheel_up" then
        target = target + 0.12
    else
        target = target - 0.12
    end
    CRPBigmap.targetZoom = CRPMath.clamp(target, 0.5, 3.2)
end

local function legendAt(mx, my)
    local hits = CRPBigmap.legendHits
    if type(hits) ~= "table" then
        return nil
    end
    for i = 1, #hits do
        local h = hits[i]
        if mx >= h.x and mx <= h.x + h.w and my >= h.y and my <= h.y + h.h then
            return h.entry
        end
    end
    return nil
end

local function markRouteAt(x, y)
    CRPBigmap.destination = { x = x, y = y, z = 0 }
    CRPGPS.setDestination(x, y, 0)
end

local function onDrag(key, state)
    local screenW, screenH = guiGetScreenSize()
    if state == "down" then
        local cx, cy = getCursorPosition()
        if not cx then
            return
        end
        local mx, my = cx * screenW, cy * screenH
        local entry = legendAt(mx, my)
        if entry then
            CRPBigmap.dragging = false
            local now = getTickCount()
            local last = CRPBigmap.legendClick
            if last and last.name == entry.name and (now - last.tick) <= 450 then
                local i = legendIndex[entry.name] or 1
                local p = entry.points and entry.points[i]
                if p then
                    markRouteAt(p.x, p.y)
                end
                CRPBigmap.legendClick = nil
            else
                focusLegend(entry)
                CRPBigmap.legendClick = { name = entry.name, tick = now }
            end
            return
        end
        local hit = CRPBigmap.hoveredBlip
        if hit and hit.x and hit.y then
            CRPBigmap.dragging = false
            local now = getTickCount()
            local last = CRPBigmap.blipClick
            if last and last.x == hit.x and last.y == hit.y and (now - last.tick) <= 450 then
                markRouteAt(hit.x, hit.y)
                CRPBigmap.blipClick = nil
            else
                CRPBigmap.blipClick = { x = hit.x, y = hit.y, tick = now }
            end
            return
        end
        CRPBigmap.pan = nil
        CRPBigmap.dragging = true
        CRPBigmap.dragLastX, CRPBigmap.dragLastY = mx, my
    else
        CRPBigmap.dragging = false
    end
end

local function onMark(key, state)
    if state ~= "down" then
        return
    end
    local cx, cy = getCursorPosition()
    if not cx then
        return
    end
    local screenW, screenH = guiGetScreenSize()
    local mx, my = cx * screenW, cy * screenH

    -- Si ya hay una marca y se hace clic derecho cerca de ella, se elimina (toggle).
    if CRPBigmap.destination then
        local dsx, dsy = worldToScreen(CRPBigmap.destination.x, CRPBigmap.destination.y)
        local threshold = CRPUtils.scaleHudInt(28)
        if CRPMath.distance2D(mx, my, dsx, dsy) <= threshold then
            CRPBigmap.destination = nil
            clearRadarRoute()
            return
        end
    end

    local wx, wy = screenToWorld(mx, my)
    CRPBigmap.destination = { x = wx, y = wy, z = 0 }
    CRPGPS.setDestination(wx, wy, 0)
end

function CRPBigmap.setOpen(state)
    state = not not state
    if CRPBigmap.open == state then
        return
    end
    CRPBigmap.open = state
    if CRPRadar.syncRenderLoop then
        CRPRadar.syncRenderLoop()
    end

    if state then
        local x, y = getElementPosition(localPlayer)
        CRPBigmap.camX, CRPBigmap.camY = x, y
        CRPBigmap.targetZoom = CRPBigmap.zoom
        CRPBigmap.zoomTick = getTickCount()
        showCursor(true)
        setCursorAlpha(0)
        setPlayerHudComponentVisible("radar", false)
        -- Prioridad por debajo de "low" para dibujarse DESPUÉS (y por encima) del
        -- crp_hud_pro, que renderiza en "low".
        addEventHandler("onClientRender", root, onRender, true, "low-1000")
        bindKey("mouse_wheel_up", "down", onZoom)
        bindKey("mouse_wheel_down", "down", onZoom)
        bindKey("mouse1", "both", onDrag)
        bindKey("mouse2", "both", onMark)
        triggerEvent("onClientPlayerMapShow", root, false)
    else
        showCursor(false)
        setCursorAlpha(255)
        CRPBigmap.dragging = false
        removeEventHandler("onClientRender", root, onRender)
        unbindKey("mouse_wheel_up", "down", onZoom)
        unbindKey("mouse_wheel_down", "down", onZoom)
        unbindKey("mouse1", "both", onDrag)
        unbindKey("mouse2", "both", onMark)
        triggerEvent("onClientPlayerMapHide", root, false)
    end
end

function CRPBigmap.toggle()
    CRPBigmap.setOpen(not CRPBigmap.open)
end

function CRPBigmap.init()
    -- Evita que F11 abra el mapa nativo de GTA sobre el bigmap custom
    -- (lo hacía maximap; al apagarlo debemos replicarlo aquí).
    toggleControl("radar", false)
    bindKey("F11", "down", CRPBigmap.toggle)
end

function CRPBigmap.destroy()
    if CRPBigmap.open then
        CRPBigmap.setOpen(false)
    end
    unbindKey("F11", "down", CRPBigmap.toggle)
    toggleControl("radar", true)
end
