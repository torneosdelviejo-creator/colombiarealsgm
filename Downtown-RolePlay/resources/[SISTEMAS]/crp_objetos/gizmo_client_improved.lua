--[[
    Gizmo 3D Mejorado — movimiento / rotación estilo Blender (cliente MTA)
    Versión mejorada con soporte para objetos de cualquier tamaño.
    
    MEJORAS IMPLEMENTADAS:
    - Sistema de escala adaptativa inteligente
    - Sensibilidad adaptativa según tamaño del objeto
    - Pick radius dinámico
    - Sistema de snapping (CTRL para grid)
    - Indicador de escala en HUD
    - Modo precisión automático para objetos pequeños
    - Zoom al objeto con tecla (F)
    - Límites configurables por objeto
]]

ObjectGizmo = ObjectGizmo or {}

-- ═══════════════════════════════════════════════════════════════════════════
-- CONSTANTES Y MODOS
-- ═══════════════════════════════════════════════════════════════════════════
local MODE_TRANSLATE = "translate"
local MODE_ROTATE    = "rotate"
local SPACE_WORLD    = "world"
local SPACE_LOCAL    = "local"

-- Clasificación de tamaños de objetos
local SIZE_CLASS = {
    TINY   = "tiny",    -- < 0.5 unidades (props muy pequeños)
    SMALL  = "small",   -- 0.5 - 3 unidades (props normales)
    MEDIUM = "medium",  -- 3 - 20 unidades (vehículos, muebles)
    LARGE  = "large",   -- 20 - 100 unidades (edificios pequeños)
    HUGE   = "huge",    -- > 100 unidades (edificios grandes, terreno)
}

local C = {
    x  = tocolor(230, 60, 60, 240),
    y  = tocolor(70, 220, 90, 240),
    z  = tocolor(70, 140, 255, 240),
    hx = tocolor(255, 120, 120, 255),
    hy = tocolor(120, 255, 140, 255),
    hz = tocolor(120, 180, 255, 255),
    xd = tocolor(230, 60, 60, 120),
    yd = tocolor(70, 220, 90, 120),
    zd = tocolor(70, 140, 255, 120),
    center = tocolor(255, 255, 255, 200),
    hud_bg = tocolor(20, 18, 24, 210),
    hud_text = tocolor(240, 235, 228, 255),
    hud_accent = tocolor(201, 150, 46, 255),
    snap_indicator = tocolor(255, 200, 60, 255),
    precision_indicator = tocolor(100, 255, 150, 255),
}

local AXIS_ORDER = { "x", "y", "z" }

-- ═══════════════════════════════════════════════════════════════════════════
-- CONFIGURACIÓN ADAPTATIVA
-- ═══════════════════════════════════════════════════════════════════════════
local cfg = Config and Config.Gizmo or {}

local AdaptiveConfig = {
    -- Configuración base por clase de tamaño
    [SIZE_CLASS.TINY] = {
        axisScale = 0.45,
        moveSensitivity = 0.02,
        moveSensitivityDepth = 0.05,
        rotateSensitivity = 0.15,
        pickRadius = 35,
        snapTranslate = 0.05,
        snapRotate = 5,
        precisionMode = true,
        cacheTime = 120,
    },
    [SIZE_CLASS.SMALL] = {
        axisScale = 0.32,
        moveSensitivity = 0.06,
        moveSensitivityDepth = 0.12,
        rotateSensitivity = 0.22,
        pickRadius = 30,
        snapTranslate = 0.1,
        snapRotate = 5,
        precisionMode = true,
        cacheTime = 100,
    },
    [SIZE_CLASS.MEDIUM] = {
        axisScale = 0.22,
        moveSensitivity = 0.16,
        moveSensitivityDepth = 0.34,
        rotateSensitivity = 0.32,
        pickRadius = 28,
        snapTranslate = 0.5,
        snapRotate = 15,
        precisionMode = false,
        cacheTime = 80,
    },
    [SIZE_CLASS.LARGE] = {
        axisScale = 0.15,
        moveSensitivity = 0.35,
        moveSensitivityDepth = 0.65,
        rotateSensitivity = 0.38,
        pickRadius = 32,
        snapTranslate = 1.0,
        snapRotate = 15,
        precisionMode = false,
        cacheTime = 100,
    },
    [SIZE_CLASS.HUGE] = {
        axisScale = 0.10,
        moveSensitivity = 0.75,
        moveSensitivityDepth = 1.2,
        rotateSensitivity = 0.45,
        pickRadius = 38,
        snapTranslate = 2.0,
        snapRotate = 15,
        precisionMode = false,
        cacheTime = 150,
    },
}

-- ═══════════════════════════════════════════════════════════════════════════
-- ESTADO
-- ═══════════════════════════════════════════════════════════════════════════
local state = {
    active = false,
    target = nil,
    mode = MODE_TRANSLATE,
    space = SPACE_LOCAL,
    pos = { x = 0, y = 0, z = 0 },
    rot = { x = 0, y = 0, z = 0 },
    hoverAxis = nil,
    dragAxis = nil,
    dragMode = nil,
    lastSx = 0,
    lastSy = 0,
    onChange = nil,
    lastHoverTick = 0,
    cachedLen = 1,
    cachedLenTick = 0,
    labelHits = {},
    hudDrag = false,
    
    -- Nuevos campos para mejoras
    sizeClass = SIZE_CLASS.MEDIUM,
    objectRadius = 1,
    snappingEnabled = false,
    precisionMode = false,
    showHud = false,
    
    -- Límites configurables por objeto
    limits = nil, -- { minX, maxX, minY, maxY, minZ, maxZ, minRx, maxRx, ... }
    
    -- Cache mejorado
    adaptiveConfig = nil,
    lastBoundingCheck = 0,
}

-- ═══════════════════════════════════════════════════════════════════════════
-- FUNCIONES UTILITARIAS
-- ═══════════════════════════════════════════════════════════════════════════
local function gcfg(key, default)
    local v = cfg[key]
    if v == nil then return default end
    return v
end

local function rotateRingRadius(len)
    len = (len or axisLength()) * gcfg("rotateLenMultiplier", 0.82)
    return len * gcfg("rotateRingScale", 0.55)
end

local function clamp(v, a, b)
    if v < a then return a end
    if v > b then return b end
    return v
end

local function lerp(a, b, t)
    return a + (b - a) * clamp(t, 0, 1)
end

local function getScreen()
    return guiGetScreenSize()
end

local function cursorScreen()
    if not isCursorShowing() then return nil, nil end
    local mx, my = getCursorPosition()
    if not mx then return nil, nil end
    local sw, sh = getScreen()
    return mx * sw, my * sh
end

local camCache = { cx = 0, cy = 0, cz = 0, lx = 0, ly = 0, lz = 0 }

local function invalidateGizmoCacheIfCameraMoved()
    local cx, cy, cz, lx, ly, lz = getCameraMatrix()
    local c = camCache
    local moved =
        math.abs(cx - c.cx) > 0.02 or math.abs(cy - c.cy) > 0.02 or math.abs(cz - c.cz) > 0.02 or
        math.abs(lx - c.lx) > 0.02 or math.abs(ly - c.ly) > 0.02 or math.abs(lz - c.lz) > 0.02
    if moved then
        c.cx, c.cy, c.cz, c.lx, c.ly, c.lz = cx, cy, cz, lx, ly, lz
        state.cachedLenTick = 0
        state.lastHoverTick = 0
    end
end

local function worldToScreen(x, y, z)
    return getScreenFromWorldPosition(x, y, z, 1, false)
end

local function getCamVectors()
    local cx, cy, cz, lx, ly, lz = getCameraMatrix()
    local fx, fy, fz = lx - cx, ly - cy, lz - cz
    local fl = math.sqrt(fx * fx + fy * fy + fz * fz)
    if fl < 0.0001 then fl = 1 end
    fx, fy, fz = fx / fl, fy / fl, fz / fl
    local rx, ry = fy, -fx
    local rl = math.sqrt(rx * rx + ry * ry)
    if rl < 0.0001 then rl = 1 end
    rx, ry = rx / rl, ry / rl
    local ux, uy, uz = fy * 0 - fz * ry, fz * rx - fx * 0, fx * ry - fy * rx
    local ul = math.sqrt(ux * ux + uy * uy + uz * uz)
    if ul < 0.0001 then ul = 1 end
    return cx, cy, cz, fx, fy, fz, rx, ry, 0, ux / ul, uy / ul, uz / ul
end

local function getCamWorldPos()
    local cx, cy, cz = getCamVectors()
    return cx, cy, cz
end

local function vecDot(ax, ay, az, bx, by, bz)
    return ax * bx + ay * by + az * bz
end

-- ═══════════════════════════════════════════════════════════════════════════
-- CLASIFICACIÓN DE TAMAÑO Y CONFIGURACIÓN ADAPTATIVA
-- ═══════════════════════════════════════════════════════════════════════════
local function classifyObjectSize(radius)
    if radius < 0.5 then
        return SIZE_CLASS.TINY
    elseif radius < 3 then
        return SIZE_CLASS.SMALL
    elseif radius < 20 then
        return SIZE_CLASS.MEDIUM
    elseif radius < 100 then
        return SIZE_CLASS.LARGE
    else
        return SIZE_CLASS.HUGE
    end
end

local function getAdaptiveValue(key, default)
    if state.adaptiveConfig and state.adaptiveConfig[key] then
        return state.adaptiveConfig[key]
    end
    local baseConfig = AdaptiveConfig[state.sizeClass] or AdaptiveConfig[SIZE_CLASS.MEDIUM]
    if baseConfig[key] then
        return baseConfig[key]
    end
    return gcfg(key, default)
end

local function updateAdaptiveConfig()
    local now = getTickCount()
    if now - (state.lastBoundingCheck or 0) < 200 then
        return
    end
    state.lastBoundingCheck = now
    
    local el = state.target
    if not el or not isElement(el) then
        state.sizeClass = SIZE_CLASS.MEDIUM
        state.objectRadius = 1
        state.adaptiveConfig = AdaptiveConfig[SIZE_CLASS.MEDIUM]
        return
    end
    
    local minX, minY, minZ, maxX, maxY, maxZ = getElementBoundingBox(el)
    if not minX then
        state.sizeClass = SIZE_CLASS.MEDIUM
        state.objectRadius = 1
        state.adaptiveConfig = AdaptiveConfig[SIZE_CLASS.MEDIUM]
        return
    end
    
    local dx = math.max(0.05, (maxX or 0) - (minX or 0))
    local dy = math.max(0.05, (maxY or 0) - (minY or 0))
    local dz = math.max(0.05, (maxZ or 0) - (minZ or 0))
    
    local radius = math.max(dx, dy, dz) * 0.5
    state.objectRadius = radius
    state.sizeClass = classifyObjectSize(radius)
    state.adaptiveConfig = AdaptiveConfig[state.sizeClass]
    
    -- Activar modo precisión automáticamente para objetos pequeños
    if state.adaptiveConfig.precisionMode then
        state.precisionMode = true
    end
end

-- ═══════════════════════════════════════════════════════════════════════════
-- SISTEMA DE EJES Y TRANSFORMACIONES
-- ═══════════════════════════════════════════════════════════════════════════
local function eulerToAxes(rx, ry, rz)
    rx, ry, rz = math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0)
    local cx, sx = math.cos(rx), math.sin(rx)
    local cy, sy = math.cos(ry), math.sin(ry)
    local cz, sz = math.cos(rz), math.sin(rz)
    local axX, axY, axZ = cy * cz, cy * sz, -sy
    local bxX, bxY, bxZ = sx * sy * cz - cx * sz, sx * sy * sz + cx * cz, sx * cy
    local zxX, zxY, zxZ = cx * sy * cz + sx * sz, cx * sy * sz - sx * cz, cx * cy
    return
        { x = axX, y = axY, z = axZ },
        { x = bxX, y = bxY, z = bxZ },
        { x = zxX, y = zxY, z = zxZ }
end

local function vec3FromMatrixRow(m, row)
    return { x = m[row][1] or 0, y = m[row][2] or 0, z = m[row][3] or 0 }
end

local function getLocalBasisFromTarget()
    local el = state.target
    if not el or not isElement(el) then
        return nil
    end
    local m = getElementMatrix(el)
    if not m or not m[1] then
        return nil
    end
    return vec3FromMatrixRow(m, 1), vec3FromMatrixRow(m, 2), vec3FromMatrixRow(m, 3)
end

local function getBasis()
    if state.space == SPACE_WORLD then
        return
            { x = 1, y = 0, z = 0 },
            { x = 0, y = 1, z = 0 },
            { x = 0, y = 0, z = 1 }
    end
    local lx, ly, lz = getLocalBasisFromTarget()
    if lx then
        return lx, ly, lz
    end
    return eulerToAxes(state.rot.x, state.rot.y, state.rot.z)
end

-- ═══════════════════════════════════════════════════════════════════════════
-- LONGITUD DE EJES ADAPTATIVA
-- ═══════════════════════════════════════════════════════════════════════════
local function getTargetBoundingRadius()
    return state.objectRadius or 1
end

local function axisLength()
    local now = getTickCount()
    local cacheTime = getAdaptiveValue("cacheTime", 80)
    
    if now - (state.cachedLenTick or 0) < cacheTime then
        return state.cachedLen or 1
    end
    state.cachedLenTick = now
    
    updateAdaptiveConfig()

    local cx, cy, cz = getCamVectors()
    local dx = state.pos.x - cx
    local dy = state.pos.y - cy
    local dz = state.pos.z - cz
    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
    
    local axisScale = getAdaptiveValue("axisScale", 0.22)
    local camLen = dist * axisScale
    
    local objRadius = getTargetBoundingRadius()
    local objPadding = gcfg("objectAxisPadding", 1.4)
    
    -- Ajuste de padding basado en clase de tamaño
    if state.sizeClass == SIZE_CLASS.TINY then
        objPadding = 2.5
    elseif state.sizeClass == SIZE_CLASS.SMALL then
        objPadding = 2.0
    elseif state.sizeClass == SIZE_CLASS.HUGE then
        objPadding = 1.2
    end
    
    local objLen = objRadius * objPadding
    
    -- Usar el mayor entre cámara y objeto, pero con límites inteligentes
    local len = math.max(camLen, objLen)
    
    -- Límites dinámicos basados en el tamaño del objeto
    local minLen, maxLen
    if state.sizeClass == SIZE_CLASS.TINY then
        minLen = 0.15
        maxLen = 2
    elseif state.sizeClass == SIZE_CLASS.SMALL then
        minLen = 0.3
        maxLen = 8
    elseif state.sizeClass == SIZE_CLASS.MEDIUM then
        minLen = 0.6
        maxLen = 50
    elseif state.sizeClass == SIZE_CLASS.LARGE then
        minLen = 2
        maxLen = 200
    else -- HUGE
        minLen = 5
        maxLen = 500
    end
    
    -- Permitir expandir maxLen si el objeto lo requiere
    if objLen > maxLen then
        maxLen = objLen * 1.15
    end
    
    state.cachedLen = clamp(len, minLen, maxLen)
    return state.cachedLen
end

-- ═══════════════════════════════════════════════════════════════════════════
-- SISTEMA DE PICKING ADAPTATIVO
-- ═══════════════════════════════════════════════════════════════════════════
local function distPointSeg2d(px, py, x1, y1, x2, y2)
    local dx, dy = x2 - x1, y2 - y1
    local len2 = dx * dx + dy * dy
    if len2 < 0.0001 then
        local ddx, ddy = px - x1, py - y1
        return math.sqrt(ddx * ddx + ddy * ddy)
    end
    local t = ((px - x1) * dx + (py - y1) * dy) / len2
    t = clamp(t, 0, 1)
    local nx, ny = x1 + dx * t, y1 + dy * t
    local ddx, ddy = px - nx, py - ny
    return math.sqrt(ddx * ddx + ddy * ddy)
end

local function axisScreenMetrics(ox, oy, oz, dir, len)
    local x1, y1 = worldToScreen(ox, oy, oz)
    local x2, y2 = worldToScreen(ox + dir.x * len, oy + dir.y * len, oz + dir.z * len)
    if not x1 or not x2 then
        return nil
    end
    local vx, vy = x2 - x1, y2 - y1
    local screenLen = math.sqrt(vx * vx + vy * vy)
    return x1, y1, x2, y2, screenLen, vx, vy
end

local function axisScreenDir(ox, oy, oz, dir, len)
    local x1, y1, x2, y2, screenLen, vx, vy = axisScreenMetrics(ox, oy, oz, dir, len)
    if not x1 then return 0, 0, 0 end
    if screenLen < 0.001 then return 0, 0, screenLen end
    return vx / screenLen, vy / screenLen, screenLen
end

local function axisFacingCamera(dir)
    local _, _, _, fx, fy, fz = getCamVectors()
    return math.abs(dir.x * fx + dir.y * fy + dir.z * fz)
end

local function getAdaptivePickRadius()
    local baseRadius = getAdaptiveValue("pickRadius", 28)
    
    -- Ajustar según distancia de cámara al objeto
    local cx, cy, cz = getCamVectors()
    local dx = state.pos.x - cx
    local dy = state.pos.y - cy
    local dz = state.pos.z - cz
    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
    
    -- Aumentar radio de picking cuando el objeto está lejos
    local distFactor = clamp(dist / 50, 0.8, 2.0)
    
    return baseRadius * distFactor
end

local function pickTranslateAxis(sx, sy)
    local ox, oy, oz = state.pos.x, state.pos.y, state.pos.z
    local len = axisLength()
    local ax, ay, az = getBasis()
    local axes = { x = ax, y = ay, z = az }
    local best, bestScore = nil, 1e9
    local basePick = getAdaptivePickRadius()

    for name, dir in pairs(axes) do
        local x1, y1, x2, y2, screenLen = axisScreenMetrics(ox, oy, oz, dir, len)
        if x1 then
            local d = distPointSeg2d(sx, sy, x1, y1, x2, y2)
            local depthBonus = gcfg("pickDepthBonus", 42) * (1 - clamp(screenLen / 90, 0, 1))
            local facing = axisFacingCamera(dir)
            if facing > 0.82 then
                depthBonus = depthBonus + gcfg("pickFacingBonus", 24)
            end
            local score = d - depthBonus
            local limit = basePick + depthBonus * 0.35
            if score < bestScore and d < limit then
                bestScore = score
                best = name
            end
        end
    end
    return best
end

-- ═══════════════════════════════════════════════════════════════════════════
-- SISTEMA DE SNAPPING
-- ═══════════════════════════════════════════════════════════════════════════
local function isSnappingActive()
    return state.snappingEnabled or getKeyState("lctrl") or getKeyState("rctrl")
end

local function getSnapTranslateValue()
    return getAdaptiveValue("snapTranslate", 0.5)
end

local function getSnapRotateValue()
    return getAdaptiveValue("snapRotate", 15)
end

local function snapValue(value, snapSize)
    if not isSnappingActive() then
        return value
    end
    return math.floor(value / snapSize + 0.5) * snapSize
end

local function snapPosition(x, y, z)
    local snap = getSnapTranslateValue()
    return snapValue(x, snap), snapValue(y, snap), snapValue(z, snap)
end

local function snapRotation(angle)
    local snap = getSnapRotateValue()
    return snapValue(angle, snap)
end

-- ═══════════════════════════════════════════════════════════════════════════
-- SISTEMA DE LÍMITES
-- ═══════════════════════════════════════════════════════════════════════════
local function applyLimits(x, y, z, rx, ry, rz)
    if not state.limits then
        return x, y, z, rx, ry, rz
    end
    
    local lim = state.limits
    
    if lim.minX and lim.maxX then x = clamp(x, lim.minX, lim.maxX) end
    if lim.minY and lim.maxY then y = clamp(y, lim.minY, lim.maxY) end
    if lim.minZ and lim.maxZ then z = clamp(z, lim.minZ, lim.maxZ) end
    
    if lim.minRx and lim.maxRx then rx = clamp(rx, lim.minRx, lim.maxRx) end
    if lim.minRy and lim.maxRy then ry = clamp(ry, lim.minRy, lim.maxRy) end
    if lim.minRz and lim.maxRz then rz = clamp(rz, lim.minRz, lim.maxRz) end
    
    return x, y, z, rx, ry, rz
end

-- ═══════════════════════════════════════════════════════════════════════════
-- APLICACIÓN DE TRANSFORMACIONES
-- ═══════════════════════════════════════════════════════════════════════════
local function applyToTarget()
    local x, y, z = state.pos.x, state.pos.y, state.pos.z
    local rx, ry, rz = state.rot.x, state.rot.y, state.rot.z
    
    -- Aplicar snapping si está activo
    if isSnappingActive() then
        x, y, z = snapPosition(x, y, z)
        rx = snapRotation(rx)
        ry = snapRotation(ry)
        rz = snapRotation(rz)
    end
    
    -- Aplicar límites
    x, y, z, rx, ry, rz = applyLimits(x, y, z, rx, ry, rz)
    
    -- Actualizar estado
    state.pos.x, state.pos.y, state.pos.z = x, y, z
    state.rot.x, state.rot.y, state.rot.z = rx, ry, rz
    
    local el = state.target
    if el and isElement(el) then
        setElementPosition(el, x, y, z)
        setElementRotation(el, rx, ry, rz)
    end
    if state.onChange then
        state.onChange(x, y, z, rx, ry, rz)
    end
end

-- ═══════════════════════════════════════════════════════════════════════════
-- SENSIBILIDAD ADAPTATIVA
-- ═══════════════════════════════════════════════════════════════════════════
local function moveBoost()
    local mult = gcfg("moveBoostMultiplier", 2.8)
    return getKeyState("lshift") and mult or 1
end

local function getAdaptiveMoveSensitivity()
    local base = getAdaptiveValue("moveSensitivity", 0.16)
    
    -- Reducir sensibilidad en modo precisión
    if state.precisionMode then
        base = base * 0.5
    end
    
    return base
end

local function getAdaptiveMoveSensitivityDepth()
    local base = getAdaptiveValue("moveSensitivityDepth", 0.34)
    
    if state.precisionMode then
        base = base * 0.5
    end
    
    return base
end

local function getAdaptiveRotateSensitivity()
    local base = getAdaptiveValue("rotateSensitivity", 0.32)
    
    if state.precisionMode then
        base = base * 0.5
    end
    
    return base
end

local function clampRotDelta(d)
    local m = gcfg("maxRotateDelta", 12)
    return clamp(d, -m, m)
end

-- ═══════════════════════════════════════════════════════════════════════════
-- MOVIMIENTO Y ROTACIÓN
-- ═══════════════════════════════════════════════════════════════════════════
local function dragTranslate(axis, dx, dy)
    local ox, oy, oz = state.pos.x, state.pos.y, state.pos.z
    local len = axisLength()
    local ax, ay, az = getBasis()
    local dir = axis == "x" and ax or (axis == "y" and ay or az)
    local svx, svy, screenLen = axisScreenDir(ox, oy, oz, dir, len)
    local move
    local depthTh = gcfg("depthDragThreshold", 14)
    local boost = moveBoost()

    if screenLen < depthTh then
        local sens = getAdaptiveMoveSensitivityDepth() * (len / 32) * boost
        local _, _, _, fx, fy, fz = getCamVectors()
        local dot = dir.x * fx + dir.y * fy + dir.z * fz
        local sign = (dot >= 0) and 1 or -1
        move = -dy * sens * sign
    else
        local sens = getAdaptiveMoveSensitivity() * (len / math.max(screenLen, 0.65)) * boost
        move = (dx * svx + dy * svy) * sens
    end

    state.pos.x = state.pos.x + dir.x * move
    state.pos.y = state.pos.y + dir.y * move
    state.pos.z = state.pos.z + dir.z * move
    applyToTarget()
end

local function dragRotate(axis, dx, dy)
    local dead = gcfg("rotateDeadzone", 0.35)
    if math.abs(dx) < dead and math.abs(dy) < dead then
        return
    end

    local sens = getAdaptiveRotateSensitivity()
    local delta = clampRotDelta((dx * 0.85 - dy * 0.35) * sens)

    if axis == "x" then
        state.rot.x = (state.rot.x + delta) % 360
    elseif axis == "y" then
        state.rot.y = (state.rot.y + delta) % 360
    else
        state.rot.z = (state.rot.z + delta) % 360
    end
    applyToTarget()
end

-- ═══════════════════════════════════════════════════════════════════════════
-- ZOOM AL OBJETO
-- ═══════════════════════════════════════════════════════════════════════════
local function zoomToObject()
    if not state.active or not state.target then return end
    
    local radius = state.objectRadius or 1
    local distance = radius * 3.5  -- Distancia óptima de visualización
    
    -- Limitar distancia mínima y máxima
    distance = clamp(distance, 5, 200)
    
    local cx, cy, cz, fx, fy, fz = getCamVectors()
    local tx, ty, tz = state.pos.x, state.pos.y, state.pos.z
    
    -- Calcular nueva posición de cámara
    local newCx = tx - fx * distance
    local newCy = ty - fy * distance
    local newCz = tz - fz * distance + radius * 0.5
    
    -- Aplicar la cámara (esto depende de cómo manejes la cámara en tu recurso)
    setCameraMatrix(newCx, newCy, newCz, tx, ty, tz)
end

-- ═══════════════════════════════════════════════════════════════════════════
-- ROTACIÓN (ANILLOS)
-- ═══════════════════════════════════════════════════════════════════════════
local function getRingPlaneVectors(axisName)
    local ax, ay, az = getBasis()
    if axisName == "x" then return ay, az end
    if axisName == "y" then return ax, az end
    return ax, ay
end

local function getRingNormal(axisName)
    local ax, ay, az = getBasis()
    if axisName == "x" then return ax end
    if axisName == "y" then return ay end
    return az
end

local function getRingScreenRadius(ox, oy, oz, axisName, radius)
    local tangent, _ = getRingPlaneVectors(axisName)
    local px, py, pz = ox + tangent.x * radius, oy + tangent.y * radius, oz + tangent.z * radius
    local oSx, oSy = worldToScreen(ox, oy, oz)
    local pSx, pSy = worldToScreen(px, py, pz)
    if not oSx or not pSx then
        return nil
    end
    local dx, dy = pSx - oSx, pSy - oSy
    return math.sqrt(dx * dx + dy * dy)
end

local function distanceToRing(sx, sy, ox, oy, oz, axisName, radius)
    local oSx, oSy = worldToScreen(ox, oy, oz)
    if not oSx then
        return 1e9
    end
    local screenR = getRingScreenRadius(ox, oy, oz, axisName, radius)
    if not screenR then
        return 1e9
    end
    local dx, dy = sx - oSx, sy - oSy
    local distToCenter = math.sqrt(dx * dx + dy * dy)
    return math.abs(distToCenter - screenR)
end

local function getRingFacing(axisName)
    local n = getRingNormal(axisName)
    local _, _, _, fx, fy, fz = getCamVectors()
    return clamp(1 - math.abs(vecDot(n.x, n.y, n.z, fx, fy, fz)), 0, 1)
end

local function isRingVisible(axisName)
    return getRingFacing(axisName) > gcfg("ringMinFacing", 0.04)
end

local function colorWithAlpha(col, alphaMul)
    alphaMul = clamp(alphaMul, 0.35, 1)
    local a = math.floor(col / 16777216) % 256
    local r = math.floor(col / 65536) % 256
    local g = math.floor(col / 256) % 256
    local b = col % 256
    return tocolor(r, g, b, math.floor(a * alphaMul))
end

local function pickRotateAxis(sx, sy)
    local ox, oy, oz = state.pos.x, state.pos.y, state.pos.z
    local len = axisLength()
    local radius = rotateRingRadius(len)
    local basePick = getAdaptivePickRadius() + 6

    local best, bestDist = nil, 1e9
    for _, name in ipairs(AXIS_ORDER) do
        local d = distanceToRing(sx, sy, ox, oy, oz, name, radius)
        if d < basePick and d < bestDist then
            bestDist = d
            best = name
        end
    end
    return best
end

-- ═══════════════════════════════════════════════════════════════════════════
-- FUNCIONES DE CONTROL
-- ═══════════════════════════════════════════════════════════════════════════
function ObjectGizmo.isActive()
    return state.active
end

function ObjectGizmo.isDragging()
    return state.dragAxis ~= nil
end

function ObjectGizmo.beginDrag(axis, mode, fromHud)
    if not state.active or not axis then return false end
    state.dragAxis = axis
    state.dragMode = mode or state.mode
    state.hudDrag = fromHud == true
    local sx, sy = cursorScreen()
    state.lastSx, state.lastSy = sx or 0, sy or 0
    return true
end

function ObjectGizmo.endDrag()
    state.dragAxis = nil
    state.dragMode = nil
    state.hudDrag = false
end

function ObjectGizmo.getMode()
    return state.mode
end

function ObjectGizmo.getSpace()
    return state.space
end

function ObjectGizmo.setMode(mode)
    if mode == MODE_ROTATE or mode == MODE_TRANSLATE then
        state.mode = mode
    end
end

function ObjectGizmo.toggleMode()
    state.mode = (state.mode == MODE_TRANSLATE) and MODE_ROTATE or MODE_TRANSLATE
    return state.mode
end

function ObjectGizmo.setSpace(space)
    if space == SPACE_WORLD or space == SPACE_LOCAL then
        state.space = space
    end
end

function ObjectGizmo.toggleSpace()
    state.space = (state.space == SPACE_WORLD) and SPACE_LOCAL or SPACE_WORLD
    return state.space
end

-- ═══════════════════════════════════════════════════════════════════════════
-- NUEVAS FUNCIONES DE CONTROL
-- ═══════════════════════════════════════════════════════════════════════════
function ObjectGizmo.toggleSnapping()
    state.snappingEnabled = not state.snappingEnabled
    return state.snappingEnabled
end

function ObjectGizmo.setSnapping(enabled)
    state.snappingEnabled = enabled == true
end

function ObjectGizmo.isSnapping()
    return isSnappingActive()
end

function ObjectGizmo.togglePrecisionMode()
    state.precisionMode = not state.precisionMode
    return state.precisionMode
end

function ObjectGizmo.setPrecisionMode(enabled)
    state.precisionMode = enabled == true
end

function ObjectGizmo.isPrecisionMode()
    return state.precisionMode
end

function ObjectGizmo.toggleHud()
    state.showHud = not state.showHud
    return state.showHud
end

function ObjectGizmo.setHudVisible(visible)
    state.showHud = visible == true
end

function ObjectGizmo.zoomToObject()
    zoomToObject()
end

function ObjectGizmo.setLimits(limits)
    state.limits = limits
end

function ObjectGizmo.clearLimits()
    state.limits = nil
end

function ObjectGizmo.getLimits()
    return state.limits
end

function ObjectGizmo.getSizeClass()
    return state.sizeClass
end

function ObjectGizmo.getObjectRadius()
    return state.objectRadius
end

-- ═══════════════════════════════════════════════════════════════════════════
-- ACTIVACIÓN/DESACTIVACIÓN
-- ═══════════════════════════════════════════════════════════════════════════
local function resolveDefaultSpace()
    local s = tostring(gcfg("defaultSpace", "local")):lower()
    if s == "world" or s == "mundo" then
        return SPACE_WORLD
    end
    return SPACE_LOCAL
end

function ObjectGizmo.enable(target, x, y, z, rx, ry, rz, onChange)
    state.active = true
    state.target = (target and isElement(target)) and target or nil
    state.pos = { x = x or 0, y = y or 0, z = z or 0 }
    state.rot = { x = rx or 0, y = ry or 0, z = rz or 0 }
    state.space = resolveDefaultSpace()
    state.onChange = onChange
    state.hoverAxis = nil
    state.dragAxis = nil
    state.dragMode = nil
    state.lastHoverTick = 0
    state.cachedLenTick = 0
    state.lastBoundingCheck = 0
    state.limits = nil
    
    -- Forzar actualización de configuración adaptativa
    updateAdaptiveConfig()
    
    applyToTarget()
end

function ObjectGizmo.disable()
    state.active = false
    state.target = nil
    state.dragAxis = nil
    state.hoverAxis = nil
    state.onChange = nil
    state.limits = nil
    state.precisionMode = false
end

function ObjectGizmo.setTransform(x, y, z, rx, ry, rz)
    state.pos.x, state.pos.y, state.pos.z = x or state.pos.x, y or state.pos.y, z or state.pos.z
    state.rot.x, state.rot.y, state.rot.z = rx or state.rot.x, ry or state.rot.y, rz or state.rot.z
    applyToTarget()
end

function ObjectGizmo.getTransform()
    return state.pos.x, state.pos.y, state.pos.z, state.rot.x, state.rot.y, state.rot.z
end

-- ═══════════════════════════════════════════════════════════════════════════
-- HUD INFORMATIVO
-- ═══════════════════════════════════════════════════════════════════════════
local function drawHud()
    if not state.showHud then return end
    
    local sw, sh = getScreen()
    local hudW, hudH = 220, 140
    local hudX, hudY = sw - hudW - 15, 15
    local padding = 10
    local lineH = 18
    
    -- Fondo del HUD
    dxDrawRectangle(hudX, hudY, hudW, hudH, C.hud_bg, true)
    dxDrawRectangle(hudX, hudY, hudW, 3, C.hud_accent, true)
    
    local y = hudY + padding + 3
    local font = "default-bold"
    local fontSmall = "default"
    
    -- Título
    dxDrawText("GIZMO INFO", hudX + padding, y, hudX + hudW - padding, y + lineH, 
        C.hud_accent, 1, font, "left", "top", false, false, true)
    y = y + lineH + 5
    
    -- Clase de tamaño
    local sizeNames = {
        [SIZE_CLASS.TINY] = "Tiny",
        [SIZE_CLASS.SMALL] = "Small", 
        [SIZE_CLASS.MEDIUM] = "Medium",
        [SIZE_CLASS.LARGE] = "Large",
        [SIZE_CLASS.HUGE] = "Huge",
    }
    local sizeName = sizeNames[state.sizeClass] or "Unknown"
    dxDrawText("Size: " .. sizeName, hudX + padding, y, hudX + hudW - padding, y + lineH,
        C.hud_text, 0.9, fontSmall, "left", "top", false, false, true)
    y = y + lineH
    
    -- Radio del objeto
    local radiusText = string.format("Radius: %.2f", state.objectRadius or 0)
    dxDrawText(radiusText, hudX + padding, y, hudX + hudW - padding, y + lineH,
        C.hud_text, 0.9, fontSmall, "left", "top", false, false, true)
    y = y + lineH
    
    -- Modo actual
    local modeText = state.mode == MODE_TRANSLATE and "Move" or "Rotate"
    dxDrawText("Mode: " .. modeText, hudX + padding, y, hudX + hudW - padding, y + lineH,
        C.hud_text, 0.9, fontSmall, "left", "top", false, false, true)
    y = y + lineH
    
    -- Indicadores de estado
    y = y + 5
    
    -- Snapping
    if isSnappingActive() then
        local snapVal = state.mode == MODE_TRANSLATE 
            and string.format("%.2f", getSnapTranslateValue())
            or string.format("%d°", getSnapRotateValue())
        dxDrawText("SNAP: " .. snapVal, hudX + padding, y, hudX + hudW - padding, y + lineH,
            C.snap_indicator, 0.9, font, "left", "top", false, false, true)
        y = y + lineH
    end
    
    -- Modo precisión
    if state.precisionMode then
        dxDrawText("PRECISION MODE", hudX + padding, y, hudX + hudW - padding, y + lineH,
            C.precision_indicator, 0.9, font, "left", "top", false, false, true)
    end
end

-- ═══════════════════════════════════════════════════════════════════════════
-- RENDERIZADO DE LABELS
-- ═══════════════════════════════════════════════════════════════════════════
local function wantAxisLabels()
    return gcfg("showAxisLabels", true) ~= false
end

local function labelSize(active)
    return active and 28 or 24
end

local function ringPoint(ox, oy, oz, tangent, bitangent, radius, angle)
    local ca, sa = math.cos(angle), math.sin(angle)
    return 
        ox + (tangent.x * ca + bitangent.x * sa) * radius,
        oy + (tangent.y * ca + bitangent.y * sa) * radius,
        oz + (tangent.z * ca + bitangent.z * sa) * radius
end

local function getRingLabelAngle(ox, oy, oz, axisName)
    local tangent, bitangent = getRingPlaneVectors(axisName)
    local cx, cy, cz = getCamWorldPos()
    local tcx, tcy, tcz = cx - ox, cy - oy, cz - oz
    local tProj = tangent.x * tcx + tangent.y * tcy + tangent.z * tcz
    local bProj = bitangent.x * tcx + bitangent.y * tcy + bitangent.z * tcz
    return math.atan2(bProj, tProj)
end

local function getRingLabelWorldPos(ox, oy, oz, axisName, radius)
    local tangent, bitangent = getRingPlaneVectors(axisName)
    local ang = getRingLabelAngle(ox, oy, oz, axisName)
    return ringPoint(ox, oy, oz, tangent, bitangent, radius * 1.12, ang)
end

local function getAxisLabelAnchor(name)
    local ox, oy, oz = state.pos.x, state.pos.y, state.pos.z
    local len = axisLength()
    local ax, ay, az = getBasis()
    local dirs = { x = ax, y = ay, z = az }

    if state.mode == MODE_TRANSLATE then
        local d = dirs[name]
        if not d then return nil end
        local tip = 1.06
        return worldToScreen(
            ox + d.x * len * tip, oy + d.y * len * tip, oz + d.z * len * tip)
    end

    local radius = rotateRingRadius(len)
    local wx, wy, wz = getRingLabelWorldPos(ox, oy, oz, name, radius)
    return worldToScreen(wx, wy, wz)
end

local function rebuildLabelHits()
    state.labelHits = {}
    if not wantAxisLabels() then return end

    local pad = gcfg("labelPickPadding", 6)
    for _, name in ipairs(AXIS_ORDER) do
        local lx, ly = getAxisLabelAnchor(name)
        if lx then
            local active = (state.dragAxis == name or state.hoverAxis == name)
            local s = labelSize(active)
            state.labelHits[#state.labelHits + 1] = {
                axis = name,
                x = lx - s * 0.5 - pad,
                y = ly - s * 0.5 - pad,
                w = s + pad * 2,
                h = s + pad * 2,
            }
        end
    end
end

local function pickLabelAxis(sx, sy)
    for i = 1, #state.labelHits do
        local h = state.labelHits[i]
        if sx >= h.x and sx <= h.x + h.w and sy >= h.y and sy <= h.y + h.h then
            return h.axis
        end
    end
    return nil
end

local function drawAxisLabel(name, x, y, col, active)
    if not wantAxisLabels() then return end
    local tex = GizmoAssets and GizmoAssets.getLabel and GizmoAssets.getLabel(name)
    if not isElement(tex) then return end
    local s = labelSize(active)
    dxDrawImage(x - s * 0.5, y - s * 0.5, s, s, tex, 0, 0, 0, col or tocolor(255, 255, 255, 235), true)
end

-- ═══════════════════════════════════════════════════════════════════════════
-- RENDERIZADO SVG
-- ═══════════════════════════════════════════════════════════════════════════
local function setGizmoDepthOnTop(enable)
    if not gcfg("drawOnTop", true) then return end
    if type(dxSetRenderDepthBufferEnabled) ~= "function" then return end
    dxSetRenderDepthBufferEnabled(not enable)
end

local function drawLine3DGizmo(x1, y1, z1, x2, y2, z2, col, lw)
    local stage = gcfg("lineStage", "postgui")
    dxDrawLine3D(x1, y1, z1, x2, y2, z2, col, lw, stage)
end

local function drawScreenAxisLine(x1, y1, x2, y2, col, lw)
    if not gcfg("screenLineOverlay", true) or not x1 or not x2 then return end
    local outline = lw + 1.4
    dxDrawLine(x1, y1, x2, y2, tocolor(0, 0, 0, 110), outline, true)
    dxDrawLine(x1, y1, x2, y2, col, lw, true)
end

local function withGizmoOnTop(drawFn)
    setGizmoDepthOnTop(true)
    drawFn()
    setGizmoDepthOnTop(false)
end

local function drawSvgArrow(oSx, oSy, tSx, tSy, tex, col, active)
    if not isElement(tex) then return end
    local dx, dy = tSx - oSx, tSy - oSy
    local screenLen = math.sqrt(dx * dx + dy * dy)
    if screenLen < 6 then return end

    local ang = math.deg(math.atan2(dy, dx))
    local h = active and 34 or 28
    local w = screenLen + (active and 42 or 34)
    local midX, midY = (oSx + tSx) * 0.5, (oSy + tSy) * 0.5
    dxDrawImage(midX - w * 0.5, midY - h * 0.5, w, h, tex, ang, 0, 0, col, true)
end

local function ringColor(axisName, active)
    if active then
        if axisName == "x" then return C.hx end
        if axisName == "y" then return C.hy end
        return C.hz
    end
    if axisName == "x" then return C.xd end
    if axisName == "y" then return C.yd end
    return C.zd
end

local function drawProjectedRing(ox, oy, oz, axisName, radius, col, active)
    local facing = getRingFacing(axisName)
    if facing < 0.02 then return end
    col = colorWithAlpha(col, clamp(facing / 0.3, 0.45, 1))

    local tangent, bitangent = getRingPlaneVectors(axisName)
    local cx, cy, cz = getCamWorldPos()
    local tcx, tcy, tcz = cx - ox, cy - oy, cz - oz

    local segments = gcfg("ringSegments", 36)
    local lw = active and 3.5 or 2.4
    local labelAng = wantAxisLabels() and getRingLabelAngle(ox, oy, oz, axisName) or nil
    local gap = math.rad(gcfg("ringLabelGapDeg", 24))
    local prevSx, prevSy, prevOk

    for i = 0, segments do
        local ang = (i / segments) * math.pi * 2
        if labelAng and math.abs(((ang - labelAng + math.pi) % (math.pi * 2)) - math.pi) < gap then
            prevOk = false
        else
            local ca, sa = math.cos(ang), math.sin(ang)
            local vx = tangent.x * ca + bitangent.x * sa
            local vy = tangent.y * ca + bitangent.y * sa
            local vz = tangent.z * ca + bitangent.z * sa
            local front = vecDot(vx, vy, vz, tcx, tcy, tcz) > 0

            if front then
                local px, py, pz = ringPoint(ox, oy, oz, tangent, bitangent, radius, ang)
                local sx, sy = worldToScreen(px, py, pz)
                if sx and prevOk and prevSx then
                    dxDrawLine(prevSx, prevSy, sx, sy, tocolor(0, 0, 0, 90), lw + 1.2, true)
                    dxDrawLine(prevSx, prevSy, sx, sy, col, lw, true)
                end
                prevSx, prevSy, prevOk = sx, sy, true
            else
                prevOk = false
            end
        end
    end
end

local function sortAxesByDepth(axisNames)
    local _, _, _, fx, fy, fz = getCamVectors()
    local ranked = {}
    for _, name in ipairs(axisNames) do
        local n = getRingNormal(name)
        local depth = n.x * fx + n.y * fy + n.z * fz
        ranked[#ranked + 1] = { name = name, depth = depth }
    end
    table.sort(ranked, function(a, b) return a.depth < b.depth end)
    local out = {}
    for i, item in ipairs(ranked) do
        out[i] = item.name
    end
    return out
end

local function drawRotateRings(ox, oy, oz, axes, radius)
    local order = sortAxesByDepth(AXIS_ORDER)
    local labelQueue = {}

    for _, name in ipairs(order) do
        local active = (state.dragAxis == name or state.hoverAxis == name)
        local col = ringColor(name, active)
        drawProjectedRing(ox, oy, oz, name, radius, col, active)
        if wantAxisLabels() then
            labelQueue[#labelQueue + 1] = { name = name, col = ringColor(name, active), active = active }
        end
    end

    for _, item in ipairs(labelQueue) do
        local lx, ly = getAxisLabelAnchor(item.name)
        if lx then
            drawAxisLabel(item.name, lx, ly, item.col, item.active)
        end
    end
end

local function drawCenterPivot(oSx, oSy)
    local cs = gcfg("centerSize", 28)
    local texCenter = GizmoAssets and GizmoAssets.getCenter and GizmoAssets.getCenter()
    if oSx and isElement(texCenter) then
        dxDrawImage(oSx - cs * 0.5, oSy - cs * 0.5, cs, cs, texCenter, 0, 0, 0, tocolor(255, 255, 255, 235), true)
        return
    end
    if not oSx then return end
    dxDrawRectangle(oSx - 5, oSy - 5, 10, 10, tocolor(0, 0, 0, 180))
    dxDrawRectangle(oSx - 4, oSy - 4, 8, 8, C.center)
end

local function drawTranslateAxes(ox, oy, oz, len, axes)
    local lw = gcfg("lineWidth", 2.8)
    local texArrow = GizmoAssets and GizmoAssets.getArrow and GizmoAssets.getArrow()

    for _, name in ipairs(AXIS_ORDER) do
        local a = axes[name]
        local active = (state.dragAxis == name or state.hoverAxis == name)
        local col = active and a.hcol or a.col
        local d = a.dir
        local ex, ey, ez = ox + d.x * len, oy + d.y * len, oz + d.z * len

        drawLine3DGizmo(ox, oy, oz, ex, ey, ez, col, lw)

        local x1, y1, x2, y2, screenLen = axisScreenMetrics(ox, oy, oz, d, len)
        if x1 and x2 and screenLen and screenLen >= 2 then
            drawScreenAxisLine(x1, y1, x2, y2, col, lw)
        end
        if x1 and x2 and isElement(texArrow) and screenLen and screenLen >= 4 then
            drawSvgArrow(x1, y1, x2, y2, texArrow, col, active)
            drawAxisLabel(name, x2, y2, col, active)
        elseif x1 then
            drawAxisLabel(name, x1, y1, col, active)
        end
    end
end

local function drawSvgGizmo()
    if not GizmoAssets then return end

    local ox, oy, oz = state.pos.x, state.pos.y, state.pos.z
    local oSx, oSy = worldToScreen(ox, oy, oz)

    local len = axisLength()
    local ax, ay, az = getBasis()
    local axes = {
        x = { dir = ax, col = C.x, hcol = C.hx },
        y = { dir = ay, col = C.y, hcol = C.hy },
        z = { dir = az, col = C.z, hcol = C.hz },
    }

    if oSx then
        drawCenterPivot(oSx, oSy)
    end

    withGizmoOnTop(function()
        if state.mode == MODE_TRANSLATE then
            drawTranslateAxes(ox, oy, oz, len, axes)
        else
            drawRotateRings(ox, oy, oz, axes, rotateRingRadius(len))
        end
    end)
end

local function drawFallbackGizmo()
    local ox, oy, oz = state.pos.x, state.pos.y, state.pos.z
    local len = axisLength()
    local ax, ay, az = getBasis()
    local axes = {
        x = { dir = ax, col = C.x, hcol = C.hx },
        y = { dir = ay, col = C.y, hcol = C.hy },
        z = { dir = az, col = C.z, hcol = C.hz },
    }
    local lw = gcfg("lineWidth", 2.8)

    withGizmoOnTop(function()
        if state.mode == MODE_TRANSLATE then
            for _, name in ipairs(AXIS_ORDER) do
                local a = axes[name]
                local active = (state.dragAxis == name or state.hoverAxis == name)
                local col = active and a.hcol or a.col
                local d = a.dir
                local ex, ey, ez = ox + d.x * len, oy + d.y * len, oz + d.z * len
                drawLine3DGizmo(ox, oy, oz, ex, ey, ez, col, lw)
                local x1, y1, x2, y2, screenLen = axisScreenMetrics(ox, oy, oz, d, len)
                if x1 and x2 and screenLen and screenLen >= 2 then
                    drawScreenAxisLine(x1, y1, x2, y2, col, lw)
                end
            end
        else
            local radius = rotateRingRadius(len)
            drawRotateRings(ox, oy, oz, axes, radius)
        end
    end)
end

-- ═══════════════════════════════════════════════════════════════════════════
-- FUNCIONES PRINCIPALES
-- ═══════════════════════════════════════════════════════════════════════════
function ObjectGizmo.draw()
    if not state.active then return end
    invalidateGizmoCacheIfCameraMoved()
    if gcfg("useSvgGizmo", true) and GizmoAssets and GizmoAssets.isReady and GizmoAssets.isReady() then
        drawSvgGizmo()
    else
        drawFallbackGizmo()
    end
    rebuildLabelHits()
    if gcfg("showInfoHud", false) then
        drawHud()
    end
end

function ObjectGizmo.getUIFont()
    if GizmoAssets and GizmoAssets.getFont() then
        return GizmoAssets.getFont()
    end
    return "default"
end

function ObjectGizmo.getUIFontBold()
    if GizmoAssets and GizmoAssets.getFontBold() then
        return GizmoAssets.getFontBold()
    end
    return "default-bold"
end

function ObjectGizmo.updateHover()
    if not state.active or state.dragAxis then return end
    local now = getTickCount()
    if now - (state.lastHoverTick or 0) < gcfg("hoverIntervalMs", 45) then
        return
    end
    state.lastHoverTick = now

    local sx, sy = cursorScreen()
    if not sx then
        state.hoverAxis = nil
        return
    end
    local labelAxis = pickLabelAxis(sx, sy)
    if labelAxis then
        state.hoverAxis = labelAxis
        return
    end
    if state.mode == MODE_TRANSLATE then
        state.hoverAxis = pickTranslateAxis(sx, sy)
    else
        state.hoverAxis = pickRotateAxis(sx, sy)
    end
end

function ObjectGizmo.onClick(button, stateDown)
    if not state.active or button ~= "left" then return false end
    if stateDown == "down" then
        state.lastHoverTick = 0
        ObjectGizmo.updateHover()
        if state.hoverAxis then
            ObjectGizmo.beginDrag(state.hoverAxis, state.mode)
            return true
        end
    elseif stateDown == "up" then
        if state.dragAxis then
            ObjectGizmo.endDrag()
            return true
        end
    end
    return false
end

function ObjectGizmo.onCursorMove()
    if not state.active or not state.dragAxis then return end
    local sx, sy = cursorScreen()
    if not sx then return end
    local dx, dy = sx - state.lastSx, sy - state.lastSy
    state.lastSx, state.lastSy = sx, sy
    if math.abs(dx) < 0.01 and math.abs(dy) < 0.01 then return end
    if state.dragMode == MODE_TRANSLATE then
        dragTranslate(state.dragAxis, dx, dy)
    else
        dragRotate(state.dragAxis, dx, dy)
    end
end

-- ═══════════════════════════════════════════════════════════════════════════
-- CONSTANTES EXPORTADAS
-- ═══════════════════════════════════════════════════════════════════════════
function ObjectGizmo.MODE_TRANSLATE()
    return MODE_TRANSLATE
end

function ObjectGizmo.MODE_ROTATE()
    return MODE_ROTATE
end

function ObjectGizmo.SIZE_CLASS()
    return SIZE_CLASS
end

-- ═══════════════════════════════════════════════════════════════════════════
-- BINDINGS DE TECLAS (opcionales, configurar en tu recurso)
-- ═══════════════════════════════════════════════════════════════════════════
--[[
    Ejemplo de uso de bindings:

    bindKey("f", "down", function()
        if ObjectGizmo.isActive() then
            ObjectGizmo.zoomToObject()
        end
    end)

    bindKey("p", "down", function()
        if ObjectGizmo.isActive() then
            ObjectGizmo.togglePrecisionMode()
        end
    end)

    bindKey("g", "down", function()
        if ObjectGizmo.isActive() then
            ObjectGizmo.toggleSnapping()
        end
    end)

    bindKey("h", "down", function()
        if ObjectGizmo.isActive() then
            ObjectGizmo.toggleHud()
        end
    end)
]]
