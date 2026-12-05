local MARKET_POS = {315.888671875, -1333.5732421875, 14.463705062866}
local marketMarker = createMarker(MARKET_POS[1], MARKET_POS[2], MARKET_POS[3], "cylinder", 1.2, 255, 255, 255, 150)
setElementDimension(marketMarker, 0)
setElementInterior(marketMarker, 0)
setElementAlpha(marketMarker, 0)
setMarkerColor(marketMarker, 0, 0, 0, 0)
setElementData(marketMarker, "methMarket:marker", true)

local NPC_SKIN = 144
local NPC_POS = {316.1689453125, -1333.91796875, 14.47715759277}
local NPC_ROT = 28
local vendorPed = createPed(NPC_SKIN, NPC_POS[1], NPC_POS[2], NPC_POS[3], NPC_ROT)
setElementInterior(vendorPed, 0)
setElementDimension(vendorPed, 0)
setElementFrozen(vendorPed, true)
setElementData(vendorPed, "methMarket:npc", true)

local DB_PATH = "meth_shop_stock.db"
local db = dbConnect("sqlite", DB_PATH)
local SHOP_ROW_ID = 1

local ITEM_ID = 151
-- Mismo criterio que main/metaserver.lua (OUTPUT_AMOUNT) al comprar en tienda / fallback al vender.
local ITEM_VALUE = 2

-- Item de Dinero Sucio (mismo ID que usa todo el servidor)
local ITEM_DINERO_SUCIO = 36

local PRICE_SELL_UNIT = 2500000
local PRICE_BUY_UNIT = 3500000

-- =====================================================================
-- 🔥 HELPERS DINERO SUCIO
-- =====================================================================
local function giveDirtyMoney(player, amount)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false end
    return exports.items:give(player, ITEM_DINERO_SUCIO, amount) and true or false
end

local function countDirtyMoney(player)
    local total = 0
    local items = exports.items:get(player)
    if not items then return 0 end
    for _, v in ipairs(items) do
        if v.item == ITEM_DINERO_SUCIO then
            total = total + (tonumber(v.value) or 0)
        end
    end
    return total
end

local function takeDirtyMoney(player, amount)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return true end
    local items = exports.items:get(player)
    if not items then return false end
    local stacks = {}
    local total = 0
    for slot, v in ipairs(items) do
        if v.item == ITEM_DINERO_SUCIO then
            local val = tonumber(v.value) or 0
            table.insert(stacks, { slot = slot, value = val })
            total = total + val
        end
    end
    if total < amount then return false end
    table.sort(stacks, function(a, b) return a.slot > b.slot end)
    local remaining = amount
    for _, s in ipairs(stacks) do
        if remaining <= 0 then break end
        if s.value <= remaining then
            exports.items:take(player, s.slot)
            remaining = remaining - s.value
        else
            local change = s.value - remaining
            exports.items:take(player, s.slot)
            if change > 0 then
                exports.items:give(player, ITEM_DINERO_SUCIO, change)
            end
            remaining = 0
        end
    end
    return true
end

local function getCleanMoney(player)
    if exports.players and exports.players.getMoney then
        local m = exports.players:getMoney(player)
        if m ~= nil then return tonumber(m) or 0 end
    end
    return tonumber(getPlayerMoney(player)) or 0
end

local function initShopDB()
    dbExec(db, "CREATE TABLE IF NOT EXISTS meth_shop_stock (id INTEGER PRIMARY KEY, stock INTEGER NOT NULL)")
    local qh = dbQuery(db, "SELECT stock FROM meth_shop_stock WHERE id = ? LIMIT 1", SHOP_ROW_ID)
    local rows = dbPoll(qh, -1)
    if not rows or not rows[1] then
        dbExec(db, "INSERT INTO meth_shop_stock (id, stock) VALUES (?, ?)", SHOP_ROW_ID, 0)
    end
end

local function getShopStock()
    local qh = dbQuery(db, "SELECT stock FROM meth_shop_stock WHERE id = ? LIMIT 1", SHOP_ROW_ID)
    local rows = dbPoll(qh, -1)
    if rows and rows[1] and rows[1].stock then
        return math.max(0, tonumber(rows[1].stock) or 0)
    end
    return 0
end

local function setShopStock(stock)
    local safeStock = math.max(0, math.floor(tonumber(stock) or 0))
    dbExec(db, "UPDATE meth_shop_stock SET stock = ? WHERE id = ?", safeStock, SHOP_ROW_ID)
    return safeStock
end

local function addShopStock(amount)
    return setShopStock(getShopStock() + (tonumber(amount) or 0))
end

initShopDB()

local function setVendorIdleAnim()
    if isElement(vendorPed) then
        setPedAnimation(vendorPed, "COP_AMBIENT", "Coplook_loop", -1, true, true, false, true)
    end
end

setVendorIdleAnim()

local function formatMoney(n)
    local s = tostring(math.floor(n))
    local parts = {}
    for i = #s, 1, -3 do
        table.insert(parts, 1, s:sub(math.max(1, i - 2), i))
    end
    return table.concat(parts, ".")
end

local function getFacingRotation(x1, y1, x2, y2)
    return -math.deg(math.atan2(x2 - x1, y2 - y1))
end

local function movePairToMeet(player, onDone)
    if not isElement(player) or not isElement(vendorPed) then
        if onDone then onDone() end
        return
    end

    local px, py, pz = getElementPosition(player)
    local nx, ny, nz = getElementPosition(vendorPed)
    local dx, dy = nx - px, ny - py
    local dist = math.sqrt(dx * dx + dy * dy)

    if dist < 0.1 then
        if onDone then onDone() end
        return
    end

    local ux, uy = dx / dist, dy / dist
    local desiredGap = 0.95
    local meetX, meetY = (px + nx) / 2, (py + ny) / 2
    local playerTargetX = meetX - ux * (desiredGap / 2)
    local playerTargetY = meetY - uy * (desiredGap / 2)
    local npcTargetX = meetX + ux * (desiredGap / 2)
    local npcTargetY = meetY + uy * (desiredGap / 2)

    local travel = math.max(0, dist - desiredGap)
    local duration = math.floor(math.min(1800, math.max(450, (travel / 2.8) * 1000)))
    local startTick = getTickCount()

    setElementFrozen(player, true)
    setElementFrozen(vendorPed, true)
    setPedAnimation(player, "PED", "WALK_player", -1, true, true, false, true)
    setPedAnimation(vendorPed, "PED", "WALK_civi", -1, true, true, false, true)

    local timerHandle
    timerHandle = setTimer(function()
        if not isElement(player) or not isElement(vendorPed) then
            if isTimer(timerHandle) then killTimer(timerHandle) end
            if onDone then onDone() end
            return
        end

        local progress = math.min((getTickCount() - startTick) / duration, 1)
        local curPX = px + (playerTargetX - px) * progress
        local curPY = py + (playerTargetY - py) * progress
        local curNX = nx + (npcTargetX - nx) * progress
        local curNY = ny + (npcTargetY - ny) * progress

        setElementPosition(player, curPX, curPY, pz)
        setElementPosition(vendorPed, curNX, curNY, nz)
        setPedRotation(player, getFacingRotation(curPX, curPY, curNX, curNY))
        setPedRotation(vendorPed, getFacingRotation(curNX, curNY, curPX, curPY))

        if progress >= 1 then
            if isTimer(timerHandle) then killTimer(timerHandle) end
            if onDone then onDone() end
        end
    end, 50, 0)
end

local tradeBusy = false

local function beginTrade(player)
    if tradeBusy then
        exports["crp_notify"]:AddInfo(player, "Distribuidor", "El distribuidor esta ocupado, espera un momento.")
        return false
    end
    tradeBusy = true
    return true
end

local function endTrade()
    tradeBusy = false
end

addEventHandler("onMarkerHit", marketMarker, function(player)
    if getElementType(player) ~= "player" or isPedInVehicle(player) then return end
    triggerClientEvent(player, "methMarket:openPanel", player,
        exports.items:count(player, ITEM_ID), getShopStock(), PRICE_SELL_UNIT, PRICE_BUY_UNIT,
        getCleanMoney(player), countDirtyMoney(player))
end)

addEvent("methMarket:sell", true)
addEventHandler("methMarket:sell", root, function(amount)
    local player = client
    if not isElement(player) then return end
    if not beginTrade(player) then return end

    amount = tonumber(amount) or 1
    if amount < 1 then
        endTrade()
        return
    end

    local available = exports.items:count(player, ITEM_ID)
    if available < 1 then
        exports["crp_notify"]:AddInfo(player, "Error", "No tienes metanfetamina para vender.")
        endTrade()
        return
    end

    local toSell = math.min(amount, available)
    local removed = 0
    local removedValues = {}

    while removed < toSell do
        local items = exports.items:get(player)
        if not items then break end

        local found = false
        for key, v in ipairs(items) do
            if v.item == ITEM_ID then
                local val = v.value
                if type(val) == "string" then
                    val = tonumber(val)
                end
                if not val or val == 0 then
                    val = ITEM_VALUE
                end
                table.insert(removedValues, val)
                exports.items:take(player, key)
                removed = removed + 1
                found = true
                break
            end
        end

        if not found then
            break
        end
    end

    if removed <= 0 then
        exports["crp_notify"]:AddInfo(player, "Error", "No se pudo vender, intenta nuevamente.")
        endTrade()
        return
    end

    addShopStock(removed)
    local total = PRICE_SELL_UNIT * removed

    movePairToMeet(player, function()
        if not isElement(player) then
            setVendorIdleAnim()
            endTrade()
            return
        end

        setElementFrozen(player, true)
        setPedAnimation(player, "GANGS", "prtial_hndshk_biz_01", 3000, false, true, false, true)

        if isElement(vendorPed) then
            setElementFrozen(vendorPed, true)
            setPedAnimation(vendorPed, "DEALER", "DEALER_DEAL", 3000, false, true, false, true)
        end

        setTimer(function()
            if isElement(player) then
                setElementFrozen(player, false)
                setPedAnimation(player)
                -- 🔥 VENTA SIEMPRE PAGA CON DINERO SUCIO (item 36)
                if giveDirtyMoney(player, total) then
                    exports["crp_notify"]:AddInfo(player, "Distribuidor",
                        ("Vendiste %d metanfetamina por $%s en dinero sucio."):format(removed, formatMoney(total)))
                else
                    for _, val in ipairs(removedValues) do
                        exports.items:give(player, ITEM_ID, val)
                    end
                    setShopStock(math.max(0, getShopStock() - removed))
                    exports["crp_notify"]:AddInfo(player, "Error",
                        "No se pudo acreditar el dinero sucio; se devolvio la metanfetamina.")
                end
            end
            if isElement(vendorPed) then
                setElementFrozen(vendorPed, true)
            end
            setVendorIdleAnim()
            endTrade()
        end, 3000, 1)
    end)
end)

addEvent("methMarket:buy", true)
addEventHandler("methMarket:buy", root, function(amount, payWith)
    local player = client
    if not isElement(player) then return end
    if not beginTrade(player) then return end

    amount = tonumber(amount) or 1
    if amount < 1 then
        endTrade()
        return
    end

    -- payWith: "clean" (default) o "dirty"
    payWith = (payWith == "dirty") and "dirty" or "clean"

    local stock = getShopStock()
    if stock <= 0 then
        exports["crp_notify"]:AddInfo(player, "Distribuidor", "No hay metanfetamina disponible por ahora.")
        endTrade()
        return
    end

    local toBuy = math.min(amount, stock)
    local total = PRICE_BUY_UNIT * toBuy

    -- =====================================================================
    -- 🔥 COBRO SEGÚN MÉTODO DE PAGO
    -- =====================================================================
    if payWith == "dirty" then
        if countDirtyMoney(player) < total then
            exports["crp_notify"]:AddInfo(player, "Error",
                ("No tienes suficiente dinero sucio, necesitas $%s."):format(formatMoney(total)))
            endTrade()
            return
        end
        if not takeDirtyMoney(player, total) then
            exports["crp_notify"]:AddInfo(player, "Error", "No se pudo procesar el pago en sucio.")
            endTrade()
            return
        end
    else
        local money = getCleanMoney(player)
        if money < total then
            exports["crp_notify"]:AddInfo(player, "Error",
                ("No tienes dinero suficiente, necesitas $%s."):format(formatMoney(total)))
            endTrade()
            return
        end
        if exports.players and exports.players.takeMoney then
            if not exports.players:takeMoney(player, total) then
                exports["crp_notify"]:AddInfo(player, "Error", "No se pudo procesar el pago.")
                endTrade()
                return
            end
        else
            takePlayerMoney(player, total)
        end
    end

    setShopStock(stock - toBuy)

    movePairToMeet(player, function()
        if not isElement(player) then
            setVendorIdleAnim()
            endTrade()
            return
        end

        setElementFrozen(player, true)
        setPedAnimation(player, "GANGS", "prtial_hndshk_biz_01", 3000, false, true, false, true)

        if isElement(vendorPed) then
            setElementFrozen(vendorPed, true)
            setPedAnimation(vendorPed, "DEALER", "DEALER_DEAL", 3000, false, true, false, true)
        end

        setTimer(function()
            if isElement(player) then
                for _ = 1, toBuy do
                    exports.items:give(player, ITEM_ID, ITEM_VALUE)
                end

                setElementFrozen(player, false)
                setPedAnimation(player)
                local metodo = (payWith == "dirty") and "dinero sucio" or "dinero limpio"
                exports["crp_notify"]:AddInfo(player, "Distribuidor",
                    ("Compraste %d metanfetamina por $%s (%s)."):format(toBuy, formatMoney(total), metodo))
            end
            if isElement(vendorPed) then
                setElementFrozen(vendorPed, true)
            end
            setVendorIdleAnim()
            endTrade()
        end, 3000, 1)
    end)
end)
