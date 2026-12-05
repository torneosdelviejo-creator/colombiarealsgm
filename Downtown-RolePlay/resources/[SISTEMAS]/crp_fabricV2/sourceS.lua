local recipes = {
    {
        id = "info",
        name = "Informacion",
        isInfo = true,
        mats = {}
    },
    {
        id = "ak47",
        name = "Ak-47",
        time = 60,
        price = 25000000,
        checkPolice = true,
        outputType = "weapon",
        outputId = 30,
        outputAmmo = 30,
        mats = {
            { id = 110, need = 1 },
            { id = 112, need = 1 }
        }
    },
    {
        id = "colt45",
        name = "Colt-45",
        time = 10,
        price = 9000000,
        checkPolice = true,
        outputType = "weapon",
        outputId = 22,
        outputAmmo = 30,
        mats = {
            { id = 113, need = 1 },
            { id = 114, need = 1 }
        }
    },
    {
        id = "tec9",
        name = "Tec-9",
        time = 12,
        price = 9000000,
        checkPolice = true,
        outputType = "weapon",
        outputId = 32,
        outputAmmo = 30,
        mats = {
            { id = 120, need = 1 },
            { id = 122, need = 1 }
        }
    },
    {
        id = "cargador_tec9",
        name = "Cargador Tec-9",
        time = 5,
        price = 9000000,
        checkPolice = true,
        checkTime = false,
        outputType = "item",
        outputId = 43,
        outputValue = 32,
        outputQty = 50,
        mats = {
            { id = 106, need = 5 },
            { id = 125, need = 5 }
        }
    },
    {
        id = "cargador_ak47",
        name = "Cargador Ak-47",
        time = 6,
        price = 6000000,
        checkPolice = false,
        checkTime = false,
        outputType = "item",
        outputId = 43,
        outputValue = 30,
        outputQty = 30,
        mats = {
            { id = 106, need = 6 },
            { id = 125, need = 6 }
        }
    },
    {
        id = "cargador_colt",
        name = "Cargador Colt-45",
        time = 4,
        price = 2000000,
        checkPolice = false,
        checkTime = false,
        outputType = "item",
        outputId = 43,
        outputValue = 22,
        outputQty = 12,
        mats = {
            { id = 106, need = 4 },
            { id = 125, need = 4 }
        }
    }
}

local craftingTimers = {}
local CRAFTING_DATA_KEY = "crp_fabricV2:crafting"

function formatNumber(number)
    local formatted = tostring(number)
    while true do
        local k
        formatted, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1.%2")
        if k == 0 then
            break
        end
    end
    return formatted
end

function getPolicias()
    local n = 0
    for _, v in ipairs(getElementsByType("player")) do
        if exports.factions and exports.factions.isPlayerInFaction then
            if exports.factions:isPlayerInFaction(v, 1) or exports.factions:isPlayerInFaction(v, 13) then
                n = n + 1
            end
        end
    end
    return n
end

local function getPlayerMochilaIds(player)
    local ids = {}
    local seen = {}
    local inv = exports.items:get(player) or {}
    for _, v in ipairs(inv) do
        if v.item == 12 and v.value2 then
            local mochilaID = tonumber(v.value2)
            if mochilaID and not seen[mochilaID] then
                seen[mochilaID] = true
                table.insert(ids, mochilaID)
            end
        end
    end
    return ids
end

local function countItemInMochilas(player, itemId)
    if not exports.sql or not exports.sql.query_assoc then
        return 0
    end
    local total = 0
    itemId = tonumber(itemId)
    for _, mochilaID in ipairs(getPlayerMochilaIds(player)) do
        local rows = exports.sql:query_assoc(
            "SELECT `index` FROM items_mochilas WHERE mochilaID = " .. mochilaID .. " AND item = " .. itemId
        )
        if rows then
            total = total + #rows
        end
    end
    return total
end

function countPlayerItems(player, itemId)
    local count = 0
    local pItems = exports.items:get(player)
    if pItems then
        for _, v in ipairs(pItems) do
            if v.item == itemId then
                count = count + 1
            end
        end
    end
    return count + countItemInMochilas(player, itemId)
end

function hasRequiredMaterials(player, recipe)
    for _, m in ipairs(recipe.mats) do
        if countPlayerItems(player, m.id) < m.need then
            return false
        end
    end
    return true
end

local function takeOneItemFromInventory(player, itemId)
    local inv = exports.items:get(player)
    if not inv then
        return false
    end
    for slot, v in ipairs(inv) do
        if v.item == itemId then
            return exports.items:take(player, slot) == true
        end
    end
    return false
end

local function takeOneItemFromMochilas(player, itemId)
    if not exports.sql or not exports.sql.query_assoc or not exports.sql.query_free then
        return false
    end
    itemId = tonumber(itemId)
    for _, mochilaID in ipairs(getPlayerMochilaIds(player)) do
        local rows = exports.sql:query_assoc(
            "SELECT `index` FROM items_mochilas WHERE mochilaID = "
                .. mochilaID
                .. " AND item = "
                .. itemId
                .. " LIMIT 1"
        )
        if rows and rows[1] and rows[1].index then
            exports.sql:query_free("DELETE FROM items_mochilas WHERE `index` = " .. tonumber(rows[1].index))
            return true
        end
    end
    return false
end

local function takeOneItemById(player, itemId)
    if takeOneItemFromInventory(player, itemId) then
        return true
    end
    return takeOneItemFromMochilas(player, itemId)
end

function takeRequiredMaterials(player, recipe)
    for _, m in ipairs(recipe.mats) do
        for _ = 1, m.need do
            if not takeOneItemById(player, m.id) then
                return false
            end
        end
    end
    return true
end

local function setPlayerCrafting(player, active)
    if not isElement(player) then
        return
    end
    if active then
        setElementData(player, CRAFTING_DATA_KEY, true, false)
    else
        removeElementData(player, CRAFTING_DATA_KEY)
    end
end

local function giveCraftedOutput(p, r)
    if r.outputType == "weapon" then
        local slot = getSlotFromWeapon(r.outputId)
        local hasWeapon = false
        if slot and getPedWeapon(p, slot) == r.outputId then
            hasWeapon = true
        end
        if hasWeapon then
            exports.items:give(p, 29, tostring(r.outputId), "Arma " .. tostring(r.outputId), r.outputAmmo)
            if exports.crp_notify and exports.crp_notify.AddSuccess then
                exports.crp_notify:AddSuccess(p, "Mesa de fabricacion", "Has fabricado un " .. r.name .. " y se guardo en tu inventario.")
            else
                outputChatBox("[Fabricacion] Has fabricado un " .. r.name .. " y se guardo en tu inventario.", p, 80, 220, 80)
            end
        else
            giveWeapon(p, r.outputId, r.outputAmmo, true)
            if exports.crp_notify and exports.crp_notify.AddSuccess then
                exports.crp_notify:AddSuccess(p, "Mesa de fabricacion", "Has fabricado un " .. r.name .. ".")
            else
                outputChatBox("[Fabricacion] Has fabricado un " .. r.name .. ".", p, 80, 220, 80)
            end
        end
    elseif r.outputType == "item" then
        exports.items:give(p, r.outputId, r.outputValue, "Cargador", r.outputQty)
        if exports.crp_notify and exports.crp_notify.AddSuccess then
            exports.crp_notify:AddSuccess(p, "Mesa de fabricacion", "Has fabricado un " .. r.name .. ".")
        else
            outputChatBox("[Fabricacion] Has fabricado un " .. r.name .. ".", p, 80, 220, 80)
        end
    end
end

local function finishCrafting(player)
    if isElement(player) then
        setElementFrozen(player, false)
        setPedAnimation(player)
        setPlayerCrafting(player, false)
        triggerClientEvent(player, "crp_fabricV2:onCraftingFinished", player)
    end
end

local function startCraftingInternal(player, recipeIdx, validateFn, minPolice, chargePrice)
    if not isElement(player) or player ~= client then
        return
    end

    if not validateFn(player) then
        return
    end

    local recipe = recipes[recipeIdx]
    if not recipe or recipe.isInfo then
        return
    end

    if isTimer(craftingTimers[player]) then
        fabricaNotify(player, "Ya estas fabricando un objeto.")
        return
    end

    if recipe.checkPolice and minPolice then
        if getPolicias() < minPolice then
            fabricaNotify(player, "No hay suficientes policias o miembros del ejercito conectados (minimo " .. minPolice .. ").")
            return
        end
    end

    if not hasRequiredMaterials(player, recipe) then
        fabricaNotify(player, "No tienes los materiales requeridos.")
        return
    end

    local paid = 0
    if chargePrice and recipe.price and recipe.price > 0 then
        if not exports.players:takeMoney(player, recipe.price) then
            fabricaNotify(player, "No tienes suficiente dinero. Costo: $" .. formatNumber(recipe.price))
            return
        end
        paid = recipe.price
    end

    if not takeRequiredMaterials(player, recipe) then
        if paid > 0 then
            exports.players:giveMoney(player, paid)
        end
        fabricaNotify(player, "No se pudieron retirar los materiales. Intenta de nuevo.")
        return
    end

    setPlayerCrafting(player, true)
    setElementFrozen(player, true)
    setPedAnimation(player, "BD_FIRE", "wash_up", -1, true)
    triggerClientEvent(player, "crp_fabricV2:onCraftingStarted", player, recipeIdx, recipe.time * 1000)

    craftingTimers[player] = setTimer(function(p, idx)
        if isElement(p) then
            local r = recipes[idx]
            if r then
                giveCraftedOutput(p, r)
            end
        end
        finishCrafting(p)
        craftingTimers[p] = nil
    end, recipe.time * 1000, 1, player, recipeIdx)
end

local markersIlegales = {}

local posicionesIlegales = {
    { 2543.15234375, -1296.2578125, 1044.125 },
    { 2556.3037109375, -1296.4404296875, 1044.125 },
    { 2556.2490234375, -1290.451171875, 1044.125 },
    { 2543.0771484375, -1290.3837890625, 1044.125 }
}

local function refreshFabricTables()
    for _, obj in ipairs(getElementsByType("object")) do
        local model = getElementModel(obj)
        local interior = getElementInterior(obj)
        local dimension = getElementDimension(obj)

        if model == 3383 and interior == 17 and dimension == 1837 then
            setElementData(obj, "crp_target:profile", "fabricav2", true)
        end
    end
end

function inicializarMesas()
    refreshFabricTables()

    for _, pos in ipairs(posicionesIlegales) do
        local marker = createMarker(pos[1], pos[2], pos[3] - 1.0, "cylinder", 1.5, 0, 0, 0, 0)
        setElementInterior(marker, 2)
        setElementDimension(marker, 2005)
        setElementAlpha(marker, 0)
        setElementData(marker, "fabricav2:ilegal_marker", true)
        addEventHandler("onMarkerHit", marker, function(hitElement, matchingDimension)
            if not matchingDimension then return end
            if getElementType(hitElement) ~= "player" then return end
            if fabricaValidarFaccionIlegal(hitElement) then
                triggerClientEvent(hitElement, "crp_fabricV2:abrirPanelIlegal", hitElement)
            end
        end)
        addEventHandler("onMarkerLeave", marker, function(leaveElement, matchingDimension)
            if not matchingDimension then return end
            if getElementType(leaveElement) ~= "player" then return end
            triggerClientEvent(leaveElement, "crp_fabricV2:cerrarPanel", leaveElement)
        end)
        table.insert(markersIlegales, marker)
    end
end
addEventHandler("onResourceStart", resourceRoot, inicializarMesas)

addEventHandler("onResourceStart", root, function(startedResource)
    if not startedResource or getResourceName(startedResource) ~= "crp_gummy" then
        return
    end
    setTimer(refreshFabricTables, 500, 1)
end)

addEventHandler("onElementCreate", root, function()
    if getElementType(source) == "object" then
        local obj = source
        local model = getElementModel(obj)
        setTimer(function()
            if isElement(obj) then
                local interior = getElementInterior(obj)
                local dimension = getElementDimension(obj)
                if model == 3383 and interior == 17 and dimension == 1837 then
                    setElementData(obj, "crp_target:profile", "fabricav2", true)
                end
            end
        end, 100, 1)
    end
end)

addCommandHandler("debugmesas", function(player)
    for _, obj in ipairs(getElementsByType("object")) do
        local model = getElementModel(obj)
        local interior = getElementInterior(obj)
        local dimension = getElementDimension(obj)
        local profile = getElementData(obj, "crp_target:profile")
        if model == 941 or model == 3383 then
            outputChatBox("Modelo: " .. model .. " | Int: " .. interior .. " | Dim: " .. dimension .. " | Profile: " .. tostring(profile), player, 255, 255, 0)
        end
    end
end)

addCommandHandler("refreshmesas", function(player)
    refreshFabricTables()
    local count = 0
    for _, obj in ipairs(getElementsByType("object")) do
        local model = getElementModel(obj)
        local interior = getElementInterior(obj)
        local dimension = getElementDimension(obj)

        if model == 3383 and interior == 17 and dimension == 1837 then
            count = count + 1
        end
    end
    outputChatBox("[crp_fabricV2] " .. count .. " mesas actualizadas", player, 0, 255, 0)
end)

addEvent("crp_target:action", true)
addEventHandler("crp_target:action", root, function(profileId, optionId, element)
    if profileId == "fabricav2" and optionId == "abrir_fabrica" then
        if isElement(element) and getElementInterior(element) == 17 and getElementDimension(element) == 1837 then
            if getElementInterior(client) == 17 and getElementDimension(client) == 1837 then
                if fabricaValidarFaccion(client) then
                    triggerClientEvent(client, "crp_fabricV2:abrirPanel", client)
                end
            end
        end
    end
end)

addEvent("crp_fabricV2:startCrafting", true)
addEventHandler("crp_fabricV2:startCrafting", root, function(recipeIdx)
    if client ~= source then return end
    startCraftingInternal(client, recipeIdx, fabricaValidarFaccion, 0, true)
end)

addEvent("crp_fabricV2:startCraftingIlegal", true)
addEventHandler("crp_fabricV2:startCraftingIlegal", root, function(recipeIdx)
    if client ~= source then return end
    startCraftingInternal(client, recipeIdx, fabricaValidarFaccionIlegal, 4, false)
end)

addEvent("crp_fabricV2:startCraftingGuette", true)
addEventHandler("crp_fabricV2:startCraftingGuette", root, function(recipeIdx)
    if client ~= source then return end
    startCraftingInternal(client, recipeIdx, fabricaValidarGuette, 0, false)
end)

local CCN_ALLOWED_RECIPES = {
    ak47 = true,
    cargador_ak47 = true,
}

addEvent("crp_fabricV2:startCraftingCcn", true)
addEventHandler("crp_fabricV2:startCraftingCcn", root, function(recipeIdx)
    if client ~= source then return end
    local recipe = recipes[tonumber(recipeIdx)]
    if not recipe or recipe.isInfo or not CCN_ALLOWED_RECIPES[recipe.id] then
        fabricaNotify(client, "En esta mesa solo puedes fabricar AK-47 y cargadores de AK.")
        return
    end
    startCraftingInternal(client, recipeIdx, fabricaValidarCcn, 0, false)
end)

addEventHandler("onPlayerQuit", root, function()
    if isTimer(craftingTimers[source]) then
        killTimer(craftingTimers[source])
        craftingTimers[source] = nil
    end
    setPlayerCrafting(source, false)
end)

addEventHandler("onPlayerWasted", root, function()
    if isTimer(craftingTimers[source]) then
        killTimer(craftingTimers[source])
        craftingTimers[source] = nil
        finishCrafting(source)
    end
end)