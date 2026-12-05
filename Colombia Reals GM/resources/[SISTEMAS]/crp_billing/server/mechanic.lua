--[[ crp_billing — catálogo mecánico (SQLite) + comandos /facturar ]]

local db = dbConnect("sqlite", "servicios_mecanico.db")
local servicios = {}

local function cargarServiciosDB()
    servicios = {}
    if not db then return end
    local qh = dbQuery(db, "SELECT * FROM servicios")
    local result = dbPoll(qh, -1)
    if not result then return end
    for _, row in ipairs(result) do
        servicios[#servicios + 1] = {
            id = row.id,
            nombre = row.nombre,
            precio = row.precio,
            creador = row.creador,
        }
    end
end

addEventHandler("onResourceStart", resourceRoot, function()
    if not db then
        outputDebugString("[crp_billing] No se pudo abrir servicios_mecanico.db", 1)
        return
    end
    dbExec(db, [[
        CREATE TABLE IF NOT EXISTS servicios (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nombre TEXT,
            precio INTEGER,
            creador TEXT
        )
    ]])
    cargarServiciosDB()
end)

local function getPlayerFromID(id)
    id = tonumber(id)
    if not id then return nil end
    for _, player in ipairs(getElementsByType("player")) do
        if tonumber(getElementData(player, "playerid")) == id then
            return player
        end
    end
    return nil
end

addEvent("generarFacturaMecanico", true)
addEventHandler("generarFacturaMecanico", root, function(clienteID, seleccionados)
    local emisor = client
    if not isElement(emisor) or emisor ~= source then return end

    local target = getPlayerFromID(clienteID)
    if not isElement(target) then
        outputChatBox("No se encontró al jugador con ID: " .. tostring(clienteID), emisor, 255, 0, 0)
        return
    end

    local ok, err = createInvoice(emisor, target, seleccionados, {
        brand = "mechanic",
        bankLabel = "Factura de mecanico",
    })
    if ok then
        triggerClientEvent(emisor, "togglePanelFactura", emisor)
    else
        outputChatBox("No se pudo enviar la factura: " .. tostring(err), emisor, 255, 0, 0)
    end
end)

addCommandHandler("facturar", function(player)
    if not exports.factions:isPlayerInFaction(player, 3) then
        outputChatBox("No eres mecánico.", player, 255, 0, 0)
        return
    end
    local px, py, pz = getElementPosition(player)
    local cerca = false
    for _, target in ipairs(getElementsByType("player")) do
        if target ~= player then
            local tx, ty, tz = getElementPosition(target)
            if getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz) <= 5 then
                cerca = true
                break
            end
        end
    end
    if not cerca then
        outputChatBox("No hay jugadores cerca (5m).", player, 255, 0, 0)
        return
    end
    triggerClientEvent(player, "recibirServiciosFactura", player, servicios)
    triggerClientEvent(player, "togglePanelFactura", player)
end)

addCommandHandler("mecapanel", function(player)
    triggerClientEvent(player, "recibirServiciosFactura", player, servicios)
    triggerClientEvent(player, "togglePanelFactura", player)
    outputChatBox("Abriendo panel de facturación para pruebas...", player, 0, 255, 0)
end)

addEvent("pedirServiciosFactura", true)
addEventHandler("pedirServiciosFactura", root, function()
    if client and source ~= client then return end
    triggerClientEvent(source, "recibirServiciosFactura", source, servicios)
end)

addEvent("borrarServicioMecanico", true)
addEventHandler("borrarServicioMecanico", root, function(idServicio)
    local player = client
    if not isElement(player) or player ~= source then return end
    if not exports.factions:isPlayerInFaction(player, 3, 1) then
        outputChatBox("Solo Directivos y Líderes.", player, 255, 0, 0)
        return
    end
    if not idServicio or not db then return end
    dbExec(db, "DELETE FROM servicios WHERE id = ?", idServicio)
    cargarServiciosDB()
    triggerClientEvent(root, "recibirServiciosFactura", root, servicios)
end)

addEvent("crearServicioMecanico", true)
addEventHandler("crearServicioMecanico", root, function(nombre, precio)
    local player = client
    if not isElement(player) or player ~= source then return end
    if not exports.factions:isPlayerInFaction(player, 3, 1) then
        outputChatBox("Solo Directivos y Líderes.", player, 255, 0, 0)
        return
    end
    if not nombre or type(nombre) ~= "string" or not db then return end
    nombre = nombre:gsub("^%s*(.-)%s*$", "%1")
    if nombre == "" or #nombre > 40 then return end
    precio = tonumber(precio)
    if not precio or precio <= 0 or precio > 50000000 then return end
    local creador = getPlayerName(player):gsub("#%x%x%x%x%x%x", "")
    dbExec(db, "INSERT INTO servicios (nombre, precio, creador) VALUES (?, ?, ?)", nombre, precio, creador)
    cargarServiciosDB()
    triggerClientEvent(root, "recibirServiciosFactura", root, servicios)
    outputChatBox("Servicio guardado correctamente.", player, 0, 255, 0)
end)
