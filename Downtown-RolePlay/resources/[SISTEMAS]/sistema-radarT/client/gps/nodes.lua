--[[
    Carga y aplana los nodos de vehículos (vehiclesNodesV2.lua).
    El archivo de nodos define la global 'vehicleNodes' agrupada por áreas;
    aquí la convertimos en un único índice byId y liberamos la tabla cruda.
]]

CRPNodes = {
    byId = {},
    count = 0,
    ready = false,
}

function CRPNodes.build()
    if CRPNodes.ready then
        return true
    end
    if type(vehicleNodes) ~= "table" then
        outputDebugString("[crp_radar] vehicleNodes no está cargado.", 1)
        return false
    end

    local byId = {}
    local count = 0

    -- La clave de cada nodo ya es el id global (zona * 65536 + índice).
    for _, areaNodes in pairs(vehicleNodes) do
        for id, node in pairs(areaNodes) do
            byId[id] = node
            count = count + 1
        end
    end

    CRPNodes.byId = byId
    CRPNodes.count = count
    CRPNodes.ready = true

    -- Liberar la estructura cruda (contenedores por área) para ahorrar RAM.
    vehicleNodes = nil
    collectgarbage("collect")

    return true
end

function CRPNodes.get(id)
    return CRPNodes.byId[id]
end
