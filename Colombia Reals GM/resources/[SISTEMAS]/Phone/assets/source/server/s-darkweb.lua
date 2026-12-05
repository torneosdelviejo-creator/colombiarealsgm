--[[ Dark Web — pedidos, pagos y entrega por NPC + mochila ]]

local CFG = Config.DarkWeb or {}
local activeOrders = {}
local ordersByPlayer = {}
local pickupColshapes = {}
local pickupPeds = {}
local pickupMarkers = {}

local function notify(player, msg, r, g, b)
    r, g, b = r or 255, g or 200, b or 120
    if exports.crp_notify and exports.crp_notify.AddInfo then
        exports.crp_notify:AddInfo(player, "Dark Web", msg)
    else
        outputChatBox(msg, player, r, g, b)
    end
end

local function isLogged(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    local playersRes = getResourceFromName("players")
    if playersRes and getResourceState(playersRes) == "running" and exports.players then
        if exports.players.isLoggedIn and exports.players:isLoggedIn(player) then
            return true
        end
        if exports.players.getCharacterID and exports.players:getCharacterID(player) then
            return true
        end
    end
    return getElementData(player, "character:id") ~= nil
end

local function notifyLawFactions(buyer)
    local alertCfg = CFG.lawAlert or {}
    if alertCfg.enabled == false then
        return
    end

    local factionsRes = getResourceFromName("factions")
    if not factionsRes or getResourceState(factionsRes) ~= "running" then
        return
    end
    if not (exports.factions and exports.factions.isPlayerInFaction) then
        return
    end

    local factions = alertCfg.factions or { 1, 13 }
    local excludeBuyer = alertCfg.excludeBuyer == true
    local notifyType = tostring(alertCfg.notifyType or "info")
    local title = tostring(alertCfg.title or "Informacion")
    local message = tostring(alertCfg.message or "Se reporta a una persona dirigiéndose a retirar un cargamento de procedencia desconocida.")

    for _, player in ipairs(getElementsByType("player")) do
        if (not excludeBuyer or player ~= buyer) and isElement(player) then
            for _, factionId in ipairs(factions) do
                if exports.factions:isPlayerInFaction(player, factionId) then
                    if exports.crp_notify and exports.crp_notify.AddDefault then
                        exports.crp_notify:AddDefault(player, notifyType, title, message)
                    else
                        outputChatBox("[" .. title .. "] " .. message, player, 120, 180, 255)
                    end
                    break
                end
            end
        end
    end
end

local function checkoutError(player, msg)
    notify(player, msg, 255, 150, 80)
    triggerClientEvent(player, "DGPhone:darkweb:checkoutError", resourceRoot, msg)
end

local function formatMoney(n)
    n = tonumber(n) or 0
    local s = tostring(math.floor(n))
    local out, count = "", 0
    for i = #s, 1, -1 do
        out = s:sub(i, i) .. out
        count = count + 1
        if count == 3 and i > 1 then
            out = "." .. out
            count = 0
        end
    end
    return out
end

local function buildCatalogPayload()
    local list = {}
    for _, row in ipairs(DarkWebCatalog.getProducts()) do
        list[#list + 1] = {
            id = row.id,
            name = row.name,
            description = row.description or "",
            price = tonumber(row.price) or 0,
            category = row.category or "general",
            itemID = tonumber(row.itemID),
            itemValue = row.itemValue,
        }
    end
    return list
end

local function sanitizeCart(cart)
    local sanitized, total = {}, 0
    if type(cart) ~= "table" then
        return sanitized, total
    end

    local counts = {}
    for _, entry in ipairs(cart) do
        local id = tostring(entry.id or entry.productId or "")
        local qty = math.max(1, math.min(100, tonumber(entry.qty) or tonumber(entry.amount) or 1))
        if id ~= "" then
            counts[id] = (counts[id] or 0) + qty
        end
    end

    for id, qty in pairs(counts) do
        local product = DarkWebCatalog.findProduct(id)
        if product then
            local price = tonumber(product.price) or 0
            sanitized[#sanitized + 1] = {
                id = id,
                qty = qty,
                name = product.name,
                price = price,
                lineTotal = price * qty,
                itemID = product.itemID,
                itemValue = product.itemValue,
                itemValue2 = product.itemValue2,
            }
            total = total + (price * qty)
        end
    end

    return sanitized, total
end

local function tryTakeCash(player, amount)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then
        return true
    end
    if not (exports.players and exports.players.getMoney and exports.players.takeMoney) then
        return false
    end
    local current = tonumber(exports.players:getMoney(player)) or 0
    if current < amount then
        return false
    end
    return exports.players:takeMoney(player, amount) == true
end

local function tryTakeTransfer(player, amount)
    amount = tonumber(amount) or 0
    if amount <= 0 then
        return true
    end
    if not (exports.bank and exports.bank.getDinero) then
        return tryTakeCash(player, amount)
    end
    local bankBalance = tonumber(exports.bank:getDinero(player)) or 0
    if bankBalance < amount then
        return false
    end
    local characterId = exports.players:getCharacterID(player)
    if not characterId then
        return false
    end
    local newBalance = bankBalance - amount
    if exports.sql:query_free("UPDATE characters SET banco = " .. newBalance .. " WHERE characterID = " .. tonumber(characterId)) then
        setElementData(player, "Banco", newBalance)
        setElementData(player, "bankmoney", newBalance)
        return true
    end
    return false
end

local function refundTransfer(player, amount)
    amount = tonumber(amount) or 0
    if amount <= 0 then
        return
    end
    if exports.bank and exports.bank.darDinero then
        exports.bank:darDinero(player, amount)
    else
        exports.players:giveMoney(player, amount)
    end
end

local function expandOrderItems(cartLines)
    local items = {}
    for _, line in ipairs(cartLines) do
        local qty = tonumber(line.qty) or 1
        for _ = 1, qty do
            items[#items + 1] = {
                itemID = line.itemID,
                itemValue = line.itemValue,
                itemValue2 = line.itemValue2,
                name = line.name,
            }
        end
    end
    return items
end

local function insertMochilaItem(mochilaId, row)
    local itemId = tonumber(row.itemID)
    if not itemId then
        return false
    end
    local val = tostring(row.itemValue or 1)
    local name = exports.sql:escape_string(tostring(row.name or ""))
    local sql = string.format(
        "INSERT INTO items_mochilas (mochilaID, item, value, name) VALUES (%d, %d, '%s', %s)",
        tonumber(mochilaId),
        itemId,
        exports.sql:escape_string(val),
        name == "" and "NULL" or ("'" .. name .. "'")
    )
    if row.itemValue2 ~= nil then
        sql = string.format(
            "INSERT INTO items_mochilas (mochilaID, item, value, value2, name) VALUES (%d, %d, '%s', %s, %s)",
            tonumber(mochilaId),
            itemId,
            exports.sql:escape_string(val),
            tonumber(row.itemValue2) or 0,
            name == "" and "NULL" or ("'" .. name .. "'")
        )
    end
    return exports.sql:query_free(sql) == true
end

local function giveFilledMochila(player, cartLines)
    if not (exports.items and exports.items.give and exports.items.get) then
        return false, "items_unavailable"
    end

    local mochilaModel = tonumber(CFG.mochilaModel) or 2081
    local mochilaName = tostring(CFG.mochilaName or "Mochila Dark Web")
    if not exports.items:give(player, tonumber(CFG.mochilaItemId) or 12, mochilaModel, mochilaName) then
        return false, "no_space"
    end

    local inv = exports.items:get(player) or {}
    local mochilaId = nil
    for i = #inv, 1, -1 do
        local row = inv[i]
        if row and tonumber(row.item) == (tonumber(CFG.mochilaItemId) or 12) and tostring(row.name or "") == mochilaName then
            mochilaId = tonumber(row.value2) or tonumber(row.index)
            break
        end
    end
    if not mochilaId then
        for i = #inv, 1, -1 do
            local row = inv[i]
            if row and tonumber(row.item) == (tonumber(CFG.mochilaItemId) or 12) then
                mochilaId = tonumber(row.value2) or tonumber(row.index)
                break
            end
        end
    end
    if not mochilaId then
        return false, "mochila_failed"
    end

    local packed = expandOrderItems(cartLines)
    for _, row in ipairs(packed) do
        if not insertMochilaItem(mochilaId, row) then
            return false, "mochila_insert_failed"
        end
    end

    return true, mochilaId
end

local function destroyPickup(orderId)
    local pickup = pickupColshapes[orderId]
    if pickup then
        if isElement(pickup.col) then
            destroyElement(pickup.col)
        end
        if isElement(pickup.ped) then
            destroyElement(pickup.ped)
        end
        if isElement(pickup.marker) then
            destroyElement(pickup.marker)
        end
        pickupColshapes[orderId] = nil
    end
end

local function buildOrderPayload(order)
    return {
        orderId = order.id,
        payMethod = order.payMethod,
        paid = order.paid == true,
        total = order.total,
        drop = order.drop,
        expiresAt = order.expiresAt,
    }
end

local function sendOrderState(player, order)
    if isElement(player) and order then
        triggerClientEvent(player, "DGPhone:darkweb:orderUpdate", resourceRoot, buildOrderPayload(order))
    end
end

local function clearPlayerOrder(player, orderId)
    if ordersByPlayer[player] == orderId then
        ordersByPlayer[player] = nil
    end
    activeOrders[orderId] = nil
    destroyPickup(orderId)
end

local function createPickup(order)
    local drop = order.drop
    if not drop then
        return
    end

    local skin = tonumber(CFG.npcSkin) or 26
    local x, y, z = drop.x, drop.y, drop.z
    local ped = createPed(skin, x, y, z)
    if isElement(ped) then
        setElementFrozen(ped, true)
        setElementRotation(ped, 0, 0, math.random(0, 360))
        setElementData(ped, "darkweb:orderId", order.id, false)
    end

    local marker = createMarker(x, y, z - 1, "cylinder", 1.5, 120, 20, 20, 120)
    local col = createColSphere(x, y, z, tonumber(CFG.interactDistance) or 3.5)

    pickupColshapes[order.id] = {
        col = col,
        ped = ped,
        marker = marker,
        orderId = order.id,
        owner = order.player,
    }

    addEventHandler("onColShapeHit", col, function(element, matchingDimension)
        if not matchingDimension or getElementType(element) ~= "player" then
            return
        end
        if element ~= order.player then
            return
        end
        setElementData(element, "darkweb:nearOrder", order.id, false)
        notify(element, "Contacto Dark Web cerca. Usa el teléfono o /recogerdark para retirar el pedido.", 200, 220, 255)
    end)

    addEventHandler("onColShapeLeave", col, function(element, matchingDimension)
        if not matchingDimension or getElementType(element) ~= "player" then
            return
        end
        if getElementData(element, "darkweb:nearOrder") == order.id then
            removeElementData(element, "darkweb:nearOrder")
        end
    end)
end

local function finalizeDelivery(player, order)
    if order.paid ~= true and order.payMethod == "cash" then
        if not tryTakeCash(player, order.total) then
            notify(player, "No tienes suficiente efectivo ($" .. formatMoney(order.total) .. ").", 255, 80, 80)
            return false
        end
        order.paid = true
    end

    local ok, err = giveFilledMochila(player, order.cart)
    if not ok then
        if order.payMethod == "cash" and order.paid then
            exports.players:giveMoney(player, order.total)
            order.paid = false
        elseif order.payMethod == "transfer" and order.paid then
            refundTransfer(player, order.total)
            order.paid = false
        end
        notify(player, "No se pudo entregar la mochila. Libera espacio en tu inventario.", 255, 80, 80)
        return false
    end

    notify(player, "Recibiste tu mochila Dark Web. Revisa tu inventario.", 120, 255, 160)
    triggerClientEvent(player, "DGPhone:darkweb:orderComplete", resourceRoot)
    clearPlayerOrder(player, order.id)
    return true
end

local function createOrder(player, payMethod, cartLines, total, drop)
    local orderId = "dw_" .. tostring(getTickCount()) .. "_" .. tostring(math.random(1000, 9999))
    local expireMin = tonumber(CFG.orderExpireMinutes) or 45
    local order = {
        id = orderId,
        player = player,
        payMethod = payMethod,
        paid = payMethod == "transfer",
        total = total,
        cart = cartLines,
        drop = drop,
        expiresAt = getTickCount() + (expireMin * 60 * 1000),
        createdAt = getTickCount(),
    }

    activeOrders[orderId] = order
    ordersByPlayer[player] = orderId
    createPickup(order)
    sendOrderState(player, order)
    return order
end

addEvent("DGPhone:darkweb:requestCatalog", true)
addEventHandler("DGPhone:darkweb:requestCatalog", root, function()
    local player = client
    if not isLogged(player) then
        return
    end
    triggerClientEvent(player, "DGPhone:darkweb:catalog", resourceRoot, buildCatalogPayload())
    local orderId = ordersByPlayer[player]
    if orderId and activeOrders[orderId] then
        sendOrderState(player, activeOrders[orderId])
    end
end)

addEvent("DGPhone:darkweb:checkout", true)
addEvent("DGPhone:darkweb:checkoutError", true)
addEventHandler("DGPhone:darkweb:checkout", root, function(cart, payMethod)
    local player = client
    if not isLogged(player) then
        checkoutError(player, "No estás logueado.")
        return
    end

    payMethod = tostring(payMethod or "cash"):lower()
    if payMethod ~= "cash" and payMethod ~= "transfer" then
        checkoutError(player, "Método de pago no válido.")
        return
    end

    if CFG.oneActiveOrderPerPlayer ~= false and ordersByPlayer[player] and activeOrders[ordersByPlayer[player]] then
        checkoutError(player, "Ya tienes un pedido activo. Recógelo antes de hacer otro.")
        return
    end

    local cartLines, total = sanitizeCart(cart)
    if #cartLines == 0 or total <= 0 then
        checkoutError(player, "Tu carrito está vacío.")
        return
    end

    local drop = DarkWebCatalog.pickDropPoint()
    if not drop then
        checkoutError(player, "No hay puntos de entrega disponibles.")
        return
    end

    if payMethod == "transfer" then
        if not tryTakeTransfer(player, total) then
            checkoutError(player, "Fondos insuficientes ($" .. formatMoney(total) .. ").")
            return
        end
    end

    local order = createOrder(player, payMethod, cartLines, total, drop)
    notifyLawFactions(player)
    local zone = getZoneName(drop.x, drop.y, drop.z, true) or "mapa"
    if payMethod == "cash" then
        notify(player, "Pedido creado. Ve al punto en " .. zone .. " y paga $" .. formatMoney(total) .. " en efectivo al contacto.", 200, 220, 255)
    else
        notify(player, "Pago realizado ($" .. formatMoney(total) .. "). Recoge tu mochila en " .. zone .. ".", 120, 255, 160)
    end
    triggerClientEvent(player, "DGPhone:darkweb:checkoutOk", resourceRoot, buildOrderPayload(order))
end)

addEvent("DGPhone:darkweb:collectOrder", true)

local function tryCollectOrder(player)
    if not isLogged(player) then
        return
    end

    local orderId = ordersByPlayer[player]
    local order = orderId and activeOrders[orderId]
    if not order then
        notify(player, "No tienes pedidos pendientes.", 255, 150, 80)
        return
    end

    if getElementData(player, "darkweb:nearOrder") ~= order.id then
        local drop = order.drop
        if drop then
            local px, py, pz = getElementPosition(player)
            local dist = getDistanceBetweenPoints3D(px, py, pz, drop.x, drop.y, drop.z)
            if dist > (tonumber(CFG.interactDistance) or 3.5) + 2 then
                notify(player, "Debes estar en el punto de entrega indicado.", 255, 150, 80)
                return
            end
        end
    end

    finalizeDelivery(player, order)
end

addEventHandler("DGPhone:darkweb:collectOrder", root, function()
    tryCollectOrder(client)
end)

addCommandHandler("recogerdark", function(player)
    tryCollectOrder(player)
end)

addEventHandler("onPlayerQuit", root, function()
    local orderId = ordersByPlayer[source]
    if orderId then
        destroyPickup(orderId)
        activeOrders[orderId] = nil
        ordersByPlayer[source] = nil
    end
end)

setTimer(function()
    local now = getTickCount()
    for orderId, order in pairs(activeOrders) do
        if order.expiresAt and now >= order.expiresAt then
            local player = order.player
            if isElement(player) then
                if order.payMethod == "transfer" and order.paid then
                    refundTransfer(player, order.total)
                    notify(player, "Tu pedido Dark Web expiró. Se reembolsó el pago.", 255, 180, 80)
                else
                    notify(player, "Tu pedido Dark Web expiró.", 255, 180, 80)
                end
                triggerClientEvent(player, "DGPhone:darkweb:orderComplete", resourceRoot)
            end
            clearPlayerOrder(player, orderId)
        end
    end
end, 60000, 0)
