--[[
    Grid espacial uniforme para encontrar el nodo más cercano sin recorrer
    los 30k nodos. Celdas de tamaño fijo; búsqueda por anillos expansivos.
]]

CRPSpatial = {
    grid = {},
    cellSize = 200,
    ready = false,
}

local floor = math.floor

-- Clave numérica estable para (cx, cy). El mundo de SA va de -3000 a 3000,
-- así que con offset +1000 celdas y multiplicador amplio evitamos colisiones.
local function cellKey(cx, cy)
    return (cx + 1000) * 100000 + (cy + 1000)
end

function CRPSpatial.build(byId)
    local grid = {}
    local cs = CRPSpatial.cellSize

    for id, node in pairs(byId) do
        local cx = floor(node.x / cs)
        local cy = floor(node.y / cs)
        local k = cellKey(cx, cy)
        local cell = grid[k]
        if not cell then
            cell = {}
            grid[k] = cell
        end
        cell[#cell + 1] = id
    end

    CRPSpatial.grid = grid
    CRPSpatial.ready = true
end

local function scanCell(grid, byId, k, x, y, best)
    local cell = grid[k]
    if not cell then
        return best
    end
    for i = 1, #cell do
        local id = cell[i]
        local node = byId[id]
        local dx = node.x - x
        local dy = node.y - y
        local d = dx * dx + dy * dy
        if d < best.dist then
            best.dist = d
            best.id = id
        end
    end
    return best
end

function CRPSpatial.findNearest(x, y, maxRings)
    local grid = CRPSpatial.grid
    local byId = CRPNodes.byId
    local cs = CRPSpatial.cellSize
    local cx = floor(x / cs)
    local cy = floor(y / cs)
    local best = { id = nil, dist = math.huge }

    maxRings = maxRings or 25

    for ring = 0, maxRings do
        if ring == 0 then
            scanCell(grid, byId, cellKey(cx, cy), x, y, best)
        else
            for dx = -ring, ring do
                scanCell(grid, byId, cellKey(cx + dx, cy - ring), x, y, best)
                scanCell(grid, byId, cellKey(cx + dx, cy + ring), x, y, best)
            end
            for dy = -ring + 1, ring - 1 do
                scanCell(grid, byId, cellKey(cx - ring, cy + dy), x, y, best)
                scanCell(grid, byId, cellKey(cx + ring, cy + dy), x, y, best)
            end
        end

        -- Si ya hay candidato y el borde del anillo actual supera esa
        -- distancia, no hay nada más cercano en anillos exteriores.
        if best.id then
            local ringDist = (ring * cs)
            if best.dist <= ringDist * ringDist then
                break
            end
        end
    end

    return best.id
end
