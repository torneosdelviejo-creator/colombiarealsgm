CRPRadar = {
    visible = true,
    routePoints = nil,
    routeStart = 1,
    baseSize = 260,
    renderAttached = false,
    lastRouteProgressTick = 0,
    routeProgressInterval = 200,
    -- Parado se redibuja poco. En movimiento, 20 veces por segundo.
    composeInterval = 50,
    lastComposeTick = 0,
    pauseUntil = 0,
    windowFocused = true,
    restorePending = false,
    restoreTimer = nil,
    resumeTimer = nil,
    vehiclePollTimer = nil,
    -- Preview embebido en paneles (F1): { x, y, w, h } en píxeles de pantalla
    panelPreview = nil,
    -- Mostrar en ancla real (prueba de posición) aunque el export lo tenga oculto
    forceScreenPreview = false,
}

local function getRadarSize()
    local scale = CRPUtils.getHudScale()
    return CRPMath.floorPositive(CRPRadar.baseSize * scale * (Config.radar.size or 0.7))
end

local function getRadarPosition(w, h)
    local pos = Config.positions[Config.radar.position] or Config.positions[7]
    return CRPUtils.getScreenAnchor(pos.x, pos.y, w, h, Config.radar.margin)
end

function CRPRadar.setVisible(state)
    CRPRadar.visible = not not state
    CRPRadar.syncRenderLoop()
end

function CRPRadar.isVisible()
    return CRPRadar.visible
end

function CRPRadar.setRoute(points)
    if type(points) == "table" and #points >= 1 then
        CRPRadar.routePoints = points
        CRPRadar.routeStart = 1
    else
        CRPRadar.routePoints = nil
        CRPRadar.routeStart = 1
    end
end

function CRPRadar.clearRoute()
    CRPRadar.routePoints = nil
    CRPRadar.routeStart = 1
end

function CRPRadar.isPanelOverride()
    return CRPRadar.panelPreview ~= nil or CRPRadar.forceScreenPreview == true
end

function CRPRadar.setPanelPreview(x, y, w, h)
    x, y, w, h = tonumber(x), tonumber(y), tonumber(w), tonumber(h)
    if not x or not y or not w or not h or w < 8 or h < 8 then
        CRPRadar.panelPreview = nil
    else
        CRPRadar.panelPreview = {
            x = math.floor(x + 0.5),
            y = math.floor(y + 0.5),
            w = math.floor(w + 0.5),
            h = math.floor(h + 0.5),
        }
        CRPRadar.forceScreenPreview = false
    end
    CRPRadar.syncRenderLoop()
    return CRPRadar.panelPreview ~= nil
end

function CRPRadar.setForceScreenPreview(enabled)
    CRPRadar.forceScreenPreview = enabled == true
    if CRPRadar.forceScreenPreview then
        CRPRadar.panelPreview = nil
    end
    CRPRadar.syncRenderLoop()
    return CRPRadar.forceScreenPreview
end

function CRPRadar.clearPanelOverrides()
    CRPRadar.panelPreview = nil
    CRPRadar.forceScreenPreview = false
    CRPRadar.syncRenderLoop()
end

function CRPRadar.getLayout()
    if CRPRadar.panelPreview then
        local p = CRPRadar.panelPreview
        return p.x, p.y, p.w, p.h
    end
    local base = getRadarSize()
    local w, h = CRPRender.getLayoutSize(base, Config.radar.format)
    w, h = math.floor(w + 0.5), math.floor(h + 0.5)
    local x, y = getRadarPosition(w, h)
    x, y = math.floor(x + 0.5), math.floor(y + 0.5)
    return x, y, w, h
end

local function advanceProgress(px, py)
    local route = CRPRadar.routePoints
    if not route then return 1 end

    local now = getTickCount()
    if now - CRPRadar.lastRouteProgressTick < CRPRadar.routeProgressInterval then
        return CRPRadar.routeStart or 1
    end
    CRPRadar.lastRouteProgressTick = now

    local n = #route
    local start = CRPRadar.routeStart or 1
    if start > n then return n end

    local sx, sy = route[start].x - px, route[start].y - py
    local bestI, bestD = start, sx * sx + sy * sy
    local last = math.min(n, start + 40)
    for i = start + 1, last do
        local dx, dy = route[i].x - px, route[i].y - py
        local d = dx * dx + dy * dy
        if d < bestD then
            bestD = d
            bestI = i
        end
    end

    CRPRadar.routeStart = bestI
    return bestI
end

local function drawContentFlat(size, worldX, worldY)
    local route = CRPRadar.routePoints
    if route then
        local startIdx = advanceProgress(worldX, worldY)
        CRPRender.drawRouteLocal(size, route, worldX, worldY, startIdx)
    end
    CRPBlips.drawLocal(size, worldX, worldY)
end

local function drawOverlaysPerspective(screenX, screenY, w, h, worldX, worldY, format)
    local route = CRPRadar.routePoints
    if route then
        local startIdx = advanceProgress(worldX, worldY)
        CRPRender.drawRouteScreen(screenX, screenY, w, h, route, worldX, worldY, startIdx, format)
    end
    CRPBlips.drawScreen(screenX, screenY, w, h, worldX, worldY, format)
end

local function cancelResumeTimer()
    if CRPRadar.resumeTimer and isTimer(CRPRadar.resumeTimer) then
        killTimer(CRPRadar.resumeTimer)
    end
    CRPRadar.resumeTimer = nil
end

function CRPRadar.pauseRendering(ms)
    ms = math.max(0, tonumber(ms) or 0)
    cancelResumeTimer()

    if ms <= 0 then
        CRPRadar.pauseUntil = 0
        CRPRadar.syncRenderLoop()
        return
    end

    CRPRadar.pauseUntil = getTickCount() + ms
    CRPRadar.syncRenderLoop()

    CRPRadar.resumeTimer = setTimer(function()
        CRPRadar.resumeTimer = nil
        CRPRadar.pauseUntil = 0
        CRPRadar.syncRenderLoop()
    end, ms + 30, 1)
end

function CRPRadar.isRenderingPaused()
    if getTickCount() < (CRPRadar.pauseUntil or 0) then
        return true
    end
    if CRPRadar.windowFocused == false then
        return true
    end
    return false
end

local function cancelRestoreTimer()
    if CRPRadar.restoreTimer and isTimer(CRPRadar.restoreTimer) then
        killTimer(CRPRadar.restoreTimer)
    end
    CRPRadar.restoreTimer = nil
end

function CRPRadar.scheduleDeviceRestore()
    if CRPRadar.restorePending then
        return
    end
    CRPRadar.restorePending = true
    CRPRadar.pauseRendering(320)
    cancelRestoreTimer()
    CRPRadar.restoreTimer = setTimer(function()
        CRPRadar.restoreTimer = nil
        CRPRadar.restorePending = false
        if CRPRender.onDeviceRestore then
            CRPRender.onDeviceRestore()
        end
        CRPRadar.invalidateCompose()
        if CRPBlips.invalidateCache then
            CRPBlips.invalidateCache()
        end
        if CRPBlips.iconTexCache then
            CRPBlips.iconTexCache = {}
        end
        if CRPRadarPanel and CRPRadarPanel.open and CRPRadarPanel.invalidatePreviews then
            if CRPRadarPanel.open then
                CRPRadarPanel.invalidatePreviews()
                if RadarUI and RadarUI.destroyFonts then
                    RadarUI.destroyFonts()
                end
                if destroyRadarRoundedCache then
                    destroyRadarRoundedCache()
                end
                if destroyRadarPanelIcons and loadRadarPanelIcons then
                    destroyRadarPanelIcons()
                    loadRadarPanelIcons()
                end
            end
        end
    end, 120, 1)
end

function CRPRadar.onFocusChange(gained)
    CRPRadar.windowFocused = gained == true
    if gained then
        if refreshScreenCache then
            refreshScreenCache()
        end
        CRPRadar.syncRenderLoop()
    else
        CRPRadar.syncRenderLoop()
    end
end

function CRPRadar.needsRenderLoop()
    if not Config.radar.enabled then
        return false
    end
    if CRPRadar.isRenderingPaused() then
        return false
    end
    if CRPBigmap and CRPBigmap.open then
        return false
    end

    if CRPRadar.isPanelOverride() then
        return true
    end

    if not CRPRadar.visible then
        return false
    end
    if CRPRadarVisibility and not CRPRadarVisibility.canRender() then
        return false
    end
    -- A pie: sin handler (warp se cubre con vehiclePollTimer).
    if Config.radar.requireVehicle and not isPedInVehicle(localPlayer) then
        return false
    end
    return true
end

local function cancelVehiclePoll()
    if CRPRadar.vehiclePollTimer and isTimer(CRPRadar.vehiclePollTimer) then
        killTimer(CRPRadar.vehiclePollTimer)
    end
    CRPRadar.vehiclePollTimer = nil
end

local function ensureVehiclePoll()
    if not Config.radar.requireVehicle then
        cancelVehiclePoll()
        return
    end
    if CRPRadar.renderAttached then
        cancelVehiclePoll()
        return
    end
    -- Solo si el radar debería mostrarse salvo estar a pie.
    if not Config.radar.enabled or not CRPRadar.visible or CRPRadar.isRenderingPaused() then
        cancelVehiclePoll()
        return
    end
    if CRPRadarVisibility and not CRPRadarVisibility.canRender() then
        cancelVehiclePoll()
        return
    end
    if CRPRadar.vehiclePollTimer and isTimer(CRPRadar.vehiclePollTimer) then
        return
    end
    -- Poll barato: detecta warpPedIntoVehicle / enter sin evento.
    CRPRadar.vehiclePollTimer = setTimer(function()
        CRPRadar.syncRenderLoop()
    end, 400, 0)
end

function CRPRadar.invalidateCompose()
    CRPRadar.lastComposeTick = 0
end

local function shouldComposeMinimap()
    local now = getTickCount()
    if now - (CRPRadar.lastComposeTick or 0) >= 33 then
        return true, now
    end
    return false, now
end

function CRPRadar.syncRenderLoop(forceOff)
    if forceOff then
        if CRPRadar.renderAttached then
            removeEventHandler("onClientRender", root, CRPRadar.render)
            CRPRadar.renderAttached = false
        end
        cancelVehiclePoll()
        return
    end

    local need = CRPRadar.needsRenderLoop()
    if need and not CRPRadar.renderAttached then
        addEventHandler("onClientRender", root, CRPRadar.render)
        CRPRadar.renderAttached = true
        CRPRadar.invalidateCompose()
        cancelVehiclePoll()
    elseif not need and CRPRadar.renderAttached then
        removeEventHandler("onClientRender", root, CRPRadar.render)
        CRPRadar.renderAttached = false
    end

    if not CRPRadar.renderAttached then
        ensureVehiclePoll()
    end
end

local waypointTex
local waypointChecked = false

local function waypointTexture()
    if waypointChecked then
        return waypointTex
    end
    waypointChecked = true
    local tex = CRPUtils.getTexture("assets/images/waypoint.png")
    if tex and isElement(tex) then
        waypointTex = tex
    end
    return waypointTex
end

local function drawWaypoint(screenX, screenY, w, h, playerX, playerY, format)
    local dest = CRPGPS and CRPGPS.getDestination and CRPGPS.getDestination()
    if not dest then
        return
    end
    local tex = waypointTexture()
    if not tex then
        return
    end

    local sx, sy
    if CRPRender.usesPerspective() then
        local lx, ly = CRPPerspective.worldToLocal(dest.x, dest.y, playerX, playerY, w, h)
        if not CRPPerspective.isInside(lx, ly, w, h, format) then
            return
        end
        sx = screenX + lx
        sy = screenY + ly
    else
        local rx, ry = CRPRender.worldToRT(dest.x, dest.y)
        local size = CRPRender.proj and CRPRender.proj.size or 0
        if size <= 0 or rx < 0 or ry < 0 or rx > size or ry > size then
            return
        end
        sx = screenX + (rx / size) * w
        sy = screenY + (ry / size) * h
        if format == "circle" then
            local dx = sx - (screenX + w * 0.5)
            local dy = sy - (screenY + h * 0.5)
            local radius = w * 0.5
            if dx * dx + dy * dy > radius * radius then
                return
            end
        end
    end

    local s = CRPUtils.scaleHudInt(16)
    dxDrawImage(sx - s * 0.5, sy - s * 0.5, s, s, tex, 0, 0, 0, tocolor(255, 255, 255, 255), true)
end

function CRPRadar.render()
    if CRPRadar.isRenderingPaused() then
        return
    end

    if not Config.radar.enabled then
        return
    end

    if CRPBigmap and CRPBigmap.open then
        return
    end

    local panelOverride = CRPRadar.isPanelOverride()
    if not panelOverride then
        if not CRPRadar.visible then
            return
        end
        if CRPRadarVisibility and not CRPRadarVisibility.canRender() then
            return
        end
        if not CRPUtils.isPlayerReady() then
            return
        end
        if Config.radar.requireVehicle and not isPedInVehicle(localPlayer) then
            -- Salida sin evento / desync: quitar handler de inmediato.
            CRPRadar.syncRenderLoop()
            return
        end
    end

    local px, py = getElementPosition(localPlayer)
    local screenX, screenY, w, h = CRPRadar.getLayout()
    local format = Config.radar.format
    local doCompose, now = shouldComposeMinimap()

    if CRPRender.usesPerspective() then
        if doCompose or not isElement(CRPPerspective.mainRT) then
            if not CRPPerspective.composeMap(w, h, px, py, format) then
                return
            end
            CRPRadar.lastComposeTick = now
        end
        CRPRender.drawSquareBackground(screenX, screenY, w, h, format)
        if not CRPPerspective.drawCached(screenX, screenY, w, h) then
            return
        end
        drawOverlaysPerspective(screenX, screenY, w, h, px, py, format)
        CRPRender.drawOverlay(screenX, screenY, w, h, format)
        drawWaypoint(screenX, screenY, w, h, px, py, format)
        CRPRender.drawPlayerArrow(screenX, screenY, w, h)
        return
    end

    -- Modo plano: el mapa se rehace poco. Cada frame solo se desplaza y gira.
    local now = getTickCount()
    local scrolling = format == "square" and CRPRender.canScroll()
    local doCompose = not isElement(CRPRender.renderTarget)
    if scrolling then
        doCompose = doCompose or CRPRender.needsRecompose(px, py, w)
    else
        doCompose = doCompose or (now - (CRPRadar.lastComposeTick or 0) >= 33)
    end
    if doCompose then
        if not CRPRender.composeMinimap(w, px, py, nil, format, drawContentFlat) then
            return
        end
        CRPRadar.lastComposeTick = now
    end

    CRPRender.drawSquareBackground(screenX, screenY, w, h, format)
    if not (scrolling and CRPRender.drawScrolling(screenX, screenY, w, h, px, py)) then
        CRPRender.drawComposedTo(screenX, screenY, w, h, format)
    end
    CRPRender.drawOverlay(screenX, screenY, w, h, format)
    drawWaypoint(screenX, screenY, w, h, px, py, format)
    CRPRender.drawPlayerArrow(screenX, screenY, w, h)
end

local function hideNativeRadar()
    setPlayerHudComponentVisible("radar", false)
end

local radarReinforceTimer

local function onLocalSpawnHideRadar()
    -- Al entrar / hacer changechar (spawnPlayer) el motor reactiva el radar nativo;
    -- lo re-ocultamos de inmediato y con un par de reintentos por si se reactiva un
    -- instante después del spawn.
    hideNativeRadar()
    setTimer(hideNativeRadar, 300, 1)
    setTimer(hideNativeRadar, 1000, 1)
end

function CRPRadar.init()
    hideNativeRadar()
    CRPRadar.windowFocused = true
    addEventHandler("onClientPlayerSpawn", localPlayer, onLocalSpawnHideRadar)

    addEventHandler("onClientVehicleEnter", root, function(player)
        if player == localPlayer then
            CRPRadar.syncRenderLoop()
        end
    end)
    addEventHandler("onClientVehicleExit", root, function(player)
        if player == localPlayer then
            CRPRadar.syncRenderLoop()
        end
    end)
    -- warpPedIntoVehicle no dispara onClientVehicleEnter; estos sí cubren al jugador local
    addEventHandler("onClientPlayerVehicleEnter", localPlayer, function()
        CRPRadar.syncRenderLoop()
    end)
    addEventHandler("onClientPlayerVehicleExit", localPlayer, function()
        CRPRadar.syncRenderLoop()
    end)

    addEventHandler("onClientMinimize", root, function()
        CRPRadar.windowFocused = false
        CRPRadar.syncRenderLoop()
    end)

    addEventHandler("onClientMTAFocusChange", root, function(gained)
        CRPRadar.onFocusChange(gained == true)
    end)

    -- Refuerzo periódico: otros recursos o el propio motor pueden reactivar el radar
    -- nativo (login, changechar, salir de un vehículo, etc.).
    if isTimer(radarReinforceTimer) then
        killTimer(radarReinforceTimer)
    end
    radarReinforceTimer = setTimer(hideNativeRadar, 5000, 0)
end

function CRPRadar.destroy()
    CRPRadar.syncRenderLoop(true)
    cancelRestoreTimer()
    cancelResumeTimer()
    cancelVehiclePoll()
    CRPRadar.restorePending = false
    if isTimer(radarReinforceTimer) then
        killTimer(radarReinforceTimer)
        radarReinforceTimer = nil
    end
    removeEventHandler("onClientPlayerSpawn", localPlayer, onLocalSpawnHideRadar)
    setPlayerHudComponentVisible("radar", true)
end
