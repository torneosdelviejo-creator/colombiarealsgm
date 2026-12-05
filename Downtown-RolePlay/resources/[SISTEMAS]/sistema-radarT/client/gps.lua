--[[
    API pública del GPS. Desacoplada del radar: calcula rutas y las publica
    con CRPRadar.setRoute. El radar solo dibuja la polilínea, no sabe de A*.
]]

CRPGPS = {
    destination = nil,
    routeCache = {},
    currentRoute = nil,
    recalcInterval = (Config.gps and Config.gps.recalcInterval) or 1500,
    strayDistance = (Config.gps and Config.gps.strayDistance) or 35,
    recalcTimer = nil,
}

local function cacheKey(startId, goalId)
    return startId .. ":" .. goalId
end

local function computePath(startId, goalId, destX, destY)
    local key = cacheKey(startId, goalId)
    local cached = CRPGPS.routeCache[key]
    if cached then
        return cached
    end
    local path = CRPPath.find(startId, goalId, nil, destX, destY)
    if path then
        CRPGPS.routeCache[key] = path
    end
    return path
end

-- Construye la ruta jugador -> nodos -> destino y la envía al radar.
local function buildRoute()
    local dest = CRPGPS.destination
    if not dest then
        return false
    end

    local px, py = getElementPosition(localPlayer)
    local startId = CRPSpatial.findNearest(px, py)
    local goalId = CRPSpatial.findNearest(dest.x, dest.y)
    -- El id 0 es un nodo válido. En Lua "not 0" es true y cortaba la ruta.
    if startId == nil or goalId == nil then
        return false
    end

    local path = computePath(startId, goalId, dest.x, dest.y)
    if not path then
        local route = { { x = dest.x, y = dest.y, z = dest.z or 0 } }
        CRPGPS.currentRoute = route
        CRPGPS.directOnly = true
        CRPRadar.setRoute(route)
        return true
    end

    -- Ruta estable: solo nodos del camino + destino (sin el jugador).
    -- El radar dibuja el conector jugador -> primer nodo por separado, en vivo.
    local route = {}
    for i = 1, #path do
        route[#route + 1] = path[i]
    end
    route[#route + 1] = { x = dest.x, y = dest.y, z = dest.z or 0 }

    CRPGPS.currentRoute = route
    CRPGPS.directOnly = false
    CRPRadar.setRoute(route)
    return true
end

local function distance2D(x1, y1, x2, y2)
    local dx, dy = x2 - x1, y2 - y1
    return math.sqrt(dx * dx + dy * dy)
end

-- Distancia mínima (al cuadrado) del punto (px,py) al segmento a-b.
local function pointToSegmentSq(px, py, ax, ay, bx, by)
    local dx, dy = bx - ax, by - ay
    local lenSq = dx * dx + dy * dy
    if lenSq == 0 then
        local ex, ey = px - ax, py - ay
        return ex * ex + ey * ey
    end
    local t = ((px - ax) * dx + (py - ay) * dy) / lenSq
    if t < 0 then t = 0 elseif t > 1 then t = 1 end
    local cx, cy = ax + t * dx, ay + t * dy
    local ex, ey = px - cx, py - cy
    return ex * ex + ey * ey
end

-- ¿A qué distancia está el jugador de la polilínea de la ruta?
-- Solo mira segmentos razonablemente cercanos para no recorrer miles de puntos.
local function distanceToRoute(px, py)
    local route = CRPGPS.currentRoute
    if not route or #route < 2 then
        return math.huge
    end
    local best = math.huge
    local coarse = 40000 -- ignorar segmentos a más de ~200u en la fase gruesa
    for i = 1, #route - 1 do
        local a, b = route[i], route[i + 1]
        -- Descartar rápido segmentos lejanos por su primer punto.
        local rdx, rdy = a.x - px, a.y - py
        if rdx * rdx + rdy * rdy < coarse then
            local d = pointToSegmentSq(px, py, a.x, a.y, b.x, b.y)
            if d < best then
                best = d
            end
        end
    end
    return math.sqrt(best)
end

-- Recalcula solo si el jugador se alejó de la ruta (atajo, giro perdido, etc.).
local function onRecalcTick()
    if not CRPGPS.destination then
        return
    end
    local px, py = getElementPosition(localPlayer)

    -- ¿Llegó al destino?
    if distance2D(px, py, CRPGPS.destination.x, CRPGPS.destination.y) < 20 then
        CRPGPS.clear()
        outputChatBox("[crp_radar] Has llegado a tu destino.", 129, 179, 255)
        return
    end

    if distanceToRoute(px, py) > CRPGPS.strayDistance then
        if not CRPGPS.directOnly then
            buildRoute()
        end
    end
end

function CRPGPS.ensureReady()
    if CRPNodes.ready then
        return true
    end
    return CRPGPS.init()
end

function CRPGPS.setDestination(x, y, z)
    x, y = tonumber(x), tonumber(y)
    if not x or not y then
        return false
    end
    z = tonumber(z) or 0
    CRPGPS.destination = { x = x, y = y, z = z }

    local ok = false
    if CRPGPS.ensureReady() and CRPNodes.ready then
        ok = buildRoute()
    end
    if not ok then
        local route = { { x = x, y = y, z = z } }
        CRPGPS.currentRoute = route
        CRPGPS.directOnly = true
        CRPRadar.setRoute(route)
    end

    if not CRPGPS.recalcTimer or not isTimer(CRPGPS.recalcTimer) then
        CRPGPS.recalcTimer = setTimer(onRecalcTick, CRPGPS.recalcInterval, 0)
    end

    return true
end

function CRPGPS.clear()
    CRPGPS.destination = nil
    CRPGPS.currentRoute = nil
    CRPGPS.directOnly = false
    CRPRadar.clearRoute()
    if CRPGPS.recalcTimer and isTimer(CRPGPS.recalcTimer) then
        killTimer(CRPGPS.recalcTimer)
        CRPGPS.recalcTimer = nil
    end
end

function CRPGPS.getDestination()
    return CRPGPS.destination
end

function CRPGPS.init()
    if CRPGPS._ready then
        return CRPNodes.ready
    end
    CRPGPS._ready = true
    local t0 = getTickCount()
    if not CRPNodes.build() then
        outputChatBox("[crp_radar] Error: no se cargaron los nodos del GPS.", 255, 80, 80)
        return false
    end
    CRPSpatial.build(CRPNodes.byId)
    local ms = getTickCount() - t0
    outputDebugString(("[crp_radar] GPS listo: %d nodos en %d ms."):format(CRPNodes.count, ms), 3)
    return true
end

function CRPGPS.destroy()
    CRPGPS.clear()
    CRPGPS.routeCache = {}
end
