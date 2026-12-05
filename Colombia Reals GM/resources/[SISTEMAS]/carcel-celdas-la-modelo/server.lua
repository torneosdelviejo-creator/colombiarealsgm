--[[
  Comandos admin para importar celdas a crp_objetos_saved (opcional si usas solo el .map).
]]

local cfg = ConfigCeldas or {}

local function canAdmin(player)
    if not isElement(player) then return false end
    local account = getPlayerAccount(player)
    if not account or isGuestAccount(account) then return false end
    local accName = getAccountName(account)
    for _, group in ipairs({ "Administrador", "Desarrollador" }) do
        local g = aclGetGroup(group)
        if g and isObjectInACLGroup("user." .. accName, g) then
            return true
        end
    end
    return false
end

local function cellCenterY(rowCfg, cellIndex)
    local startY = rowCfg.cellYStart
    local endY = rowCfg.cellYEnd
    local n = math.max(1, (cfg.cellCount or 8) - 1)
    return startY + (cellIndex - 1) * ((endY - startY) / n)
end

local function buildPlacements()
    local list = {}
    local rows = {
        { row = cfg.row1, kit = cfg.kitRow1 },
        { row = cfg.row2, kit = cfg.kitRow2 },
    }
    for _, rowData in ipairs(rows) do
        local rowCfg = rowData.row
        local kit = rowData.kit
        if rowCfg and kit then
            for cell = 1, cfg.cellCount or 8 do
                local cy = cellCenterY(rowCfg, cell)
                for floor = 1, 2 do
                    for _, piece in ipairs(kit) do
                        local z = piece.dz or 0
                        if floor == 1 then
                            z = (cfg.floor1ZRef or 10.35) + z
                        else
                            -- Misma altura relativa que piso 1, separación = piso2 - esquina celda piso 1
                            local z1 = (cfg.floor1ZRef or 10.35) + z
                            local zCell1 = cfg.floor1CellZ or 11.111769676208
                            local z2Base = cfg.floor2Z or 16.314895629883
                            z = z1 + (z2Base - zCell1)
                        end
                        list[#list + 1] = {
                            model = piece.model,
                            x = rowCfg.centerX + piece.dx,
                            y = cy + piece.dy,
                            z = z,
                            rx = piece.rx or 0,
                            ry = piece.ry or 0,
                            rz = piece.rz or 0,
                        }
                    end
                end
            end
        end
    end
    return list
end

local function sqlReady()
    local res = getResourceFromName("sql")
    return res and getResourceState(res) == "running" and exports.sql
end

addCommandHandler("importarceldas", function(player)
    if not canAdmin(player) then
        outputChatBox("Sin permiso.", player, 255, 80, 80)
        return
    end
    if not sqlReady() then
        outputChatBox("Recurso sql no disponible.", player, 255, 80, 80)
        return
    end

    local placements = buildPlacements()
    local count = 0
    for _, p in ipairs(placements) do
        local ok = exports.sql:query_free(
            "INSERT INTO crp_objetos_saved (model, model_token, x, y, z, rx, ry, rz) VALUES (" ..
            tonumber(p.model) .. ", NULL, " ..
            tonumber(p.x) .. ", " .. tonumber(p.y) .. ", " .. tonumber(p.z) .. ", " ..
            tonumber(p.rx) .. ", " .. tonumber(p.ry) .. ", " .. tonumber(p.rz) .. ")"
        )
        if ok then count = count + 1 end
    end

    outputChatBox("Importadas " .. count .. " piezas a crp_objetos_saved. Reinicia crp_objetos.", player, 100, 255, 100)
    outputDebugString("[carcel-celdas-la-modelo] importarceldas: " .. count .. " inserts por " .. getPlayerName(player))
end)

local function doorDbUidList()
    local list = ConfigCeldasDoorDbUids or {}
    local ids = {}
    for _, uid in ipairs(list) do
        local n = tonumber(uid)
        if n then ids[#ids + 1] = n end
    end
    return ids
end

addCommandHandler("limpiarpuertasceldasdb", function(player)
    if not canAdmin(player) then return end
    if not sqlReady() then
        outputChatBox("Recurso sql no disponible.", player, 255, 80, 80)
        return
    end

    local ids = doorDbUidList()
    if #ids == 0 then
        outputChatBox("No hay UIDs de puertas configurados.", player, 255, 80, 80)
        return
    end

    local inList = table.concat(ids, ",")
    exports.sql:query_free("DELETE FROM crp_objetos_saved WHERE uid IN (" .. inList .. ")")
    outputChatBox(
        "Eliminadas " .. #ids .. " puertas (1492) de crp_objetos_saved. Reinicia crp_objetos.",
        player, 255, 200, 80
    )
    outputDebugString("[carcel-celdas-la-modelo] limpiarpuertasceldasdb: " .. #ids .. " filas por " .. getPlayerName(player))
end)

addCommandHandler("limpiarceldasdb", function(player)
    if not canAdmin(player) then return end
    if not sqlReady() then return end

    local placements = buildPlacements()
    if #placements == 0 then return end

    local minX, maxX, minY, maxY = placements[1].x, placements[1].x, placements[1].y, placements[1].y
    for _, p in ipairs(placements) do
        minX = math.min(minX, p.x)
        maxX = math.max(maxX, p.x)
        minY = math.min(minY, p.y)
        maxY = math.max(maxY, p.y)
    end

    exports.sql:query_free(
        "DELETE FROM crp_objetos_saved WHERE x BETWEEN " .. (minX - 15) .. " AND " .. (maxX + 15) ..
        " AND y BETWEEN " .. (minY - 15) .. " AND " .. (maxY + 15)
    )
    outputChatBox("Zona de celdas limpiada en BD. Reinicia crp_objetos.", player, 255, 200, 80)
end)

addEventHandler("onResourceStart", resourceRoot, function()
    local nPuertas = #(ConfigCeldasDoorDbUids or {})
    outputDebugString(
        "[carcel-celdas-la-modelo] Mapa: 256 piezas celdas + " .. nPuertas .. " puertas 1492 en .map.",
        3
    )
end)
