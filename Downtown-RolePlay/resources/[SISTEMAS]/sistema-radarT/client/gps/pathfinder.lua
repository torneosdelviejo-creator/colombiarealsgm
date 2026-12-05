--[[
    A* sobre el grafo de nodos. Usa un min-heap binario para la cola de
    prioridad y cierre por conjunto. El peso de arista es la distancia ya
    almacenada en node.neighbours[vecino]; la heurística es distancia 2D.
]]

CRPPath = {}

local sqrt = math.sqrt
local floor = math.floor

-- ---- Min-heap binario -------------------------------------------------------
local Heap = {}
Heap.__index = Heap

local function newHeap()
    return setmetatable({ ids = {}, prio = {}, size = 0 }, Heap)
end

function Heap:push(id, priority)
    local size = self.size + 1
    self.size = size
    self.ids[size] = id
    self.prio[size] = priority

    local ids, prio = self.ids, self.prio
    local i = size
    while i > 1 do
        local parent = floor(i / 2)
        if prio[parent] <= prio[i] then
            break
        end
        ids[i], ids[parent] = ids[parent], ids[i]
        prio[i], prio[parent] = prio[parent], prio[i]
        i = parent
    end
end

function Heap:pop()
    local size = self.size
    if size == 0 then
        return nil
    end
    local ids, prio = self.ids, self.prio
    local topId = ids[1]

    ids[1] = ids[size]
    prio[1] = prio[size]
    ids[size] = nil
    prio[size] = nil
    size = size - 1
    self.size = size

    local i = 1
    while true do
        local left = i * 2
        local right = left + 1
        local smallest = i
        if left <= size and prio[left] < prio[smallest] then
            smallest = left
        end
        if right <= size and prio[right] < prio[smallest] then
            smallest = right
        end
        if smallest == i then
            break
        end
        ids[i], ids[smallest] = ids[smallest], ids[i]
        prio[i], prio[smallest] = prio[smallest], prio[i]
        i = smallest
    end

    return topId
end
-- ----------------------------------------------------------------------------

local function reconstruct(cameFrom, current, byId)
    local path = {}
    while current do
        local node = byId[current]
        path[#path + 1] = { x = node.x, y = node.y, z = node.z }
        current = cameFrom[current]
    end
    -- invertir para que quede inicio -> destino
    local n = #path
    local half = floor(n / 2)
    for i = 1, half do
        path[i], path[n - i + 1] = path[n - i + 1], path[i]
    end
    return path
end

-- Encuentra la ruta entre dos IDs de nodo. Devuelve lista de puntos {x,y,z}
-- o nil si no hay ruta. maxExpansions limita el trabajo por seguridad.
function CRPPath.find(startId, goalId, maxExpansions, goalX, goalY)
    local byId = CRPNodes.byId
    local start = byId[startId]
    local goal = byId[goalId]
    if not start or not goal then
        return nil
    end
    if startId == goalId then
        return { { x = goal.x, y = goal.y, z = goal.z } }
    end

    local gpsCfg = Config.gps or {}
    maxExpansions = maxExpansions or gpsCfg.maxExpansions or 60000
    local weight = gpsCfg.heuristicWeight or 1.25

    local gx, gy = goalX or goal.x, goalY or goal.y
    local gScore = {}
    local cameFrom = {}
    local closed = {}
    local heap = newHeap()
    local bestNear = startId
    local bestNearD = (start.x - gx) * (start.x - gx) + (start.y - gy) * (start.y - gy)
    local nearLimit = 450 * 450

    gScore[startId] = 0
    local dxs, dys = start.x - gx, start.y - gy
    heap:push(startId, sqrt(dxs * dxs + dys * dys) * weight)

    local expansions = 0

    while heap.size > 0 do
        local current = heap:pop()
        if current == nil then
            break
        end

        if current == goalId then
            return reconstruct(cameFrom, current, byId)
        end

        if not closed[current] then
            closed[current] = true
            expansions = expansions + 1

            local currentNode = byId[current]
            if currentNode then
                local ddx, ddy = currentNode.x - gx, currentNode.y - gy
                local dd = ddx * ddx + ddy * ddy
                if dd < bestNearD then
                    bestNearD = dd
                    bestNear = current
                end
                if dd <= (40 * 40) then
                    return reconstruct(cameFrom, current, byId)
                end
            end

            if expansions > maxExpansions then
                break
            end

            if currentNode and type(currentNode.neighbours) == "table" then
                local currentG = gScore[current] or 0
                for neighbourId, edgeDist in pairs(currentNode.neighbours) do
                    local neighbour = byId[neighbourId]
                    if neighbour and not closed[neighbourId] then
                        local tentative = currentG + (tonumber(edgeDist) or 0)
                        local known = gScore[neighbourId]
                        if known == nil or tentative < known then
                            gScore[neighbourId] = tentative
                            cameFrom[neighbourId] = current
                            local dx = neighbour.x - gx
                            local dy = neighbour.y - gy
                            heap:push(neighbourId, tentative + sqrt(dx * dx + dy * dy) * weight)
                        end
                    end
                end
            end
        end
    end

    -- La calle más cercana al blip, si el nodo exacto no tiene camino.
    if bestNear and bestNearD <= nearLimit then
        return reconstruct(cameFrom, bestNear, byId)
    end

    return nil
end
