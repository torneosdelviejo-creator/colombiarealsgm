--[[ crp_billing — núcleo de facturación P2P (event-driven, sin timers) ]]

local pending = {} -- [paciente] = { total, servicios, de, brand, descripcion, baseTotal, bankLabel }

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

local function cleanName(player)
    if not isElement(player) then return "N/A" end
    return getPlayerName(player):gsub("#%x%x%x%x%x%x", ""):gsub("_", " ")
end

local function normalizeLines(seleccionados)
    local list = {}
    local total = 0
    for _, v in ipairs(seleccionados or {}) do
        local nombre, precio, cant = "Servicio", 0, 1
        if type(v) == "table" then
            nombre = tostring(v.nombre or v.id or "Servicio")
            precio = tonumber(v.precio) or 0
            cant = tonumber(v.cantidad) or 1
        else
            nombre = tostring(v)
        end
        if cant < 1 then cant = 1 end
        total = total + precio * cant
        list[#list + 1] = { nombre = nombre, precio = precio, cantidad = cant }
    end
    return list, total
end

local function clearPending(paciente)
    if paciente then
        pending[paciente] = nil
    end
end

local function distanceOk(a, b, allowWhenDead)
    if not isElement(a) or not isElement(b) then return false end
    if allowWhenDead and getElementData(b, "muerto") == true then
        return true
    end
    local maxDist = (BillingConfig and BillingConfig.maxDistance) or 5
    local x1, y1, z1 = getElementPosition(a)
    local x2, y2, z2 = getElementPosition(b)
    return getDistanceBetweenPoints3D(x1, y1, z1, x2, y2, z2) <= maxDist
end

--- Crear factura unificada.
--- opts = { brand, descripcion, baseTotal, allowWhenDead, bankLabel, silentNotify }
function createInvoice(emisor, paciente, seleccionados, opts)
    opts = type(opts) == "table" and opts or {}
    if not isElement(emisor) or not isElement(paciente) or getElementType(paciente) ~= "player" then
        return false, "jugadores inválidos"
    end

    local brand = tostring(opts.brand or "sura")
    if brand ~= "sura" and brand ~= "mechanic" then
        brand = "sura"
    end

    if not distanceOk(emisor, paciente, opts.allowWhenDead == true) then
        return false, "demasiado lejos"
    end

    local servicios, total = normalizeLines(seleccionados)
    if total <= 0 then
        total = tonumber(opts.total) or 0
    end
    if total <= 0 then
        return false, "total inválido"
    end

    local baseTotal = tonumber(opts.baseTotal)
    if not baseTotal or baseTotal <= 0 then
        baseTotal = total
    end

    pending[paciente] = {
        total = total,
        servicios = servicios,
        de = emisor,
        brand = brand,
        descripcion = tostring(opts.descripcion or ""),
        baseTotal = baseTotal,
        bankLabel = tostring(opts.bankLabel or ("Factura " .. (brand == "mechanic" and "mecanico" or "SURA"))),
    }

    local clienteName = cleanName(paciente)
    triggerClientEvent(
        paciente,
        "billing:showInvoice",
        resourceRoot,
        emisor,
        clienteName,
        servicios,
        total,
        baseTotal,
        tostring(opts.descripcion or ""),
        brand
    )

    if brand == "sura" then
        setElementData(paciente, "facturaSuraAbierta", true)
    end

    if not opts.silentNotify then
        local tag = (BillingConfig and BillingConfig.labels and BillingConfig.labels[brand]) or brand
        outputChatBox("Factura enviada a " .. clienteName .. " por $" .. total, emisor, 0, 255, 0)
        outputChatBox("Recibiste una factura (" .. tag .. ") de $" .. total .. ". Revisa pantalla.", paciente, 0, 255, 0)
    end

    outputServerLog(("[crp_billing] %s factura %s -> %s total=%s"):format(
        brand, cleanName(emisor), clienteName, tostring(total)
    ))
    return true, total
end

--- Compat: export SURA reanimación
function enviarFacturaReanimacion(medico, paciente, seleccionados, descripcion, total)
    return createInvoice(medico, paciente, seleccionados, {
        brand = "sura",
        descripcion = descripcion,
        total = total,
        baseTotal = total,
        allowWhenDead = true,
        bankLabel = "Factura SURA",
        silentNotify = true,
    })
end

--- Compat: generarFactura (medico /curar)
addEvent("generarFactura", true)
addEventHandler("generarFactura", root, function(clienteID, seleccionados, descripcion, baseTotal)
    local emisor = client
    if not isElement(emisor) then
        emisor = source
    end
    if not isElement(emisor) or getElementType(emisor) ~= "player" then return end

    local target = getPlayerFromID(clienteID)
    if not isElement(target) then
        outputChatBox("No se encontró al jugador con ID: " .. tostring(clienteID), emisor, 255, 0, 0)
        return
    end

    local ok, err = createInvoice(emisor, target, seleccionados, {
        brand = "sura",
        descripcion = descripcion,
        baseTotal = baseTotal,
        allowWhenDead = getElementData(target, "muerto") == true,
        bankLabel = "Factura SURA",
    })
    if not ok then
        outputChatBox("No se pudo enviar la factura: " .. tostring(err), emisor, 255, 0, 0)
    end
end)

local function doPay(player, metodo)
    if not isElement(player) then return end
    local factura = pending[player]
    if not factura then
        outputChatBox("No tienes facturas pendientes.", player, 255, 0, 0)
        return
    end

    local total = factura.total
    metodo = tonumber(metodo) or 0

    if metodo == 1 then
        if getPlayerMoney(player) < total then
            outputChatBox("No tienes efectivo suficiente.", player, 255, 0, 0)
            return
        end
        exports.players:takeMoney(player, total)
        if isElement(factura.de) then
            exports.players:giveMoney(factura.de, total)
            outputChatBox("Pagaron en EFECTIVO. Recibiste $" .. total, factura.de, 0, 255, 0)
        end
        outputChatBox("Pagaste $" .. total .. " en efectivo.", player, 0, 255, 0)
    elseif metodo == 2 then
        local dineroBanco = tonumber(exports.bank:getDinero(player)) or 0
        if dineroBanco < total then
            outputChatBox("No tienes dinero en el banco.", player, 255, 0, 0)
            return
        end
        local ok, msg = exports.bank:quitarDinero(player, total, factura.bankLabel or "Factura")
        if not ok then
            outputChatBox(msg or "No se pudo descontar del banco.", player, 255, 0, 0)
            return
        end
        if isElement(factura.de) then
            exports.players:giveMoney(factura.de, total)
            outputChatBox("Pagaron desde el BANCO. Recibiste $" .. total, factura.de, 0, 255, 0)
        end
        outputChatBox("Pagaste $" .. total .. " desde el banco.", player, 0, 255, 0)
    else
        return
    end

    local servicios = factura.servicios or {}
    local emisor = factura.de
    local brand = factura.brand or "sura"
    clearPending(player)
    setElementData(player, "facturaSuraAbierta", false)
    triggerClientEvent(player, "billing:closeInvoice", resourceRoot)

    -- Compat eventos legacy (PanelSura / medico escuchan facturaPagada)
    triggerEvent("facturaPagada", resourceRoot, emisor, player, total, servicios)
    triggerEvent("billing:paid", resourceRoot, emisor, player, total, servicios, brand)
end

local function doReject(player)
    if not isElement(player) then return end
    local factura = pending[player]
    local emisor = factura and factura.de or nil
    local brand = factura and factura.brand or "sura"
    clearPending(player)
    setElementData(player, "facturaSuraAbierta", false)
    triggerClientEvent(player, "billing:closeInvoice", resourceRoot)

    if brand == "sura" and isElement(emisor) then
        triggerEvent("sura_rechazado", player, emisor)
    elseif isElement(emisor) then
        outputChatBox("El cliente rechazó la factura.", emisor, 255, 120, 80)
    end
    triggerEvent("billing:rejected", resourceRoot, emisor, player, brand)
end

addEvent("billing:pay", true)
addEventHandler("billing:pay", root, function(metodo)
    if client and source ~= client then return end
    doPay(client or source, metodo)
end)

addEvent("billing:reject", true)
addEventHandler("billing:reject", root, function()
    if client and source ~= client then return end
    doReject(client or source)
end)

-- Compat aliases de pago/cierre
addEvent("pagarFactura", true)
addEventHandler("pagarFactura", root, function(metodo)
    if client and source ~= client then return end
    doPay(client or source, metodo)
end)

addEvent("pagarFacturaMecanico", true)
addEventHandler("pagarFacturaMecanico", root, function(metodo)
    if client and source ~= client then return end
    doPay(client or source, metodo)
end)

addEvent("facturaPagada", true)
addEvent("billing:paid", false)
addEvent("billing:rejected", false)
addEvent("sura_rechazado", true)

addEventHandler("onPlayerQuit", root, function()
    clearPending(source)
end)

addEventHandler("onPlayerWasted", root, function()
    -- no limpiar: factura puede estar abierta en RCP
end)
