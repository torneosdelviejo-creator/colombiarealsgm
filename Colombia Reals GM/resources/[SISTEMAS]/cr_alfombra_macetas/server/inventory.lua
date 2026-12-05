AlfombraInventory = AlfombraInventory or {}

local function itemId()
    return tonumber(Config.MacetaItemId) or 87
end

function AlfombraInventory.isReady()
    local res = getResourceFromName("items")
    return res and getResourceState(res) == "running" and exports.items
end

function AlfombraInventory.countMaceta(player)
    if not AlfombraInventory.isReady() or not isElement(player) then
        return 0
    end
    return tonumber(exports.items:count(player, itemId())) or 0
end

function AlfombraInventory.takeOneMaceta(player)
    if not AlfombraInventory.isReady() or not isElement(player) then
        return false
    end
    local items = exports.items:get(player)
    if type(items) ~= "table" then
        return false
    end
    local id = itemId()
    for key, v in ipairs(items) do
        if tonumber(v.item) == id then
            return exports.items:take(player, key) == true
        end
    end
    return false
end

function AlfombraInventory.giveMaceta(player)
    if not AlfombraInventory.isReady() or not isElement(player) then
        return false
    end
    return exports.items:give(player, itemId(), 1) == true
end

function AlfombraInventory.getMacetaName()
    if AlfombraInventory.isReady() and exports.items.getName then
        return exports.items:getName(itemId()) or "Maceta"
    end
    return "Maceta"
end

local function seedItemId()
    return tonumber(Config.PlantItemId) or 82
end

function AlfombraInventory.countSeed(player)
    if not AlfombraInventory.isReady() or not isElement(player) then
        return 0
    end
    return tonumber(exports.items:count(player, seedItemId())) or 0
end

function AlfombraInventory.takeOneSeed(player)
    if not AlfombraInventory.isReady() or not isElement(player) then
        return false
    end
    local items = exports.items:get(player)
    if type(items) ~= "table" then
        return false
    end
    local id = seedItemId()
    for key, v in ipairs(items) do
        if tonumber(v.item) == id then
            return exports.items:take(player, key) == true
        end
    end
    return false
end

function AlfombraInventory.giveSeed(player)
    if not AlfombraInventory.isReady() or not isElement(player) then
        return false
    end
    return exports.items:give(player, seedItemId(), 1) == true
end

function AlfombraInventory.getSeedName()
    if AlfombraInventory.isReady() and exports.items.getName then
        return exports.items:getName(seedItemId()) or "Semilla"
    end
    return "Semilla de marihuana"
end

local function emptyCanId()
    return tonumber(Config.WateringCanEmptyItemId) or 181
end

local function fullCanId()
    return tonumber(Config.WateringCanFullItemId) or 182
end

local function maxCanUses()
    return math.max(1, tonumber(Config.WateringCanMaxUses) or 8)
end

local function scissorsItemId()
    return tonumber(Config.ScissorsItemId) or 119
end

local function maxScissorsUses()
    return math.max(1, tonumber(Config.ScissorsMaxUses) or 8)
end

local function durableUses(entry, maxUses, treatMissingAsMax)
    local uses = tonumber(entry and entry.value)
    if uses == nil then
        return treatMissingAsMax and maxUses or 0
    end
    return math.max(0, math.floor(uses))
end

local function isTruthy(x)
    return x == true or x == "true" or x == 1 or x == "1"
end

local function durabilityTreatMissingAsMax(toolId, treatMissingAsMax)
    if treatMissingAsMax then
        return true
    end
    -- Compat: si un ítem se compró con value=1 (por defecto de tienda),
    -- permitimos que se interprete como "nuevo" y arranque con max uses.
    if tonumber(toolId) == scissorsItemId() and isTruthy(Config.ScissorsTreatMissingAsMax) then
        return true
    end
    return false
end

local function findBestDurabilitySlot(player, toolId, maxUses, treatMissingAsMax)
    if not AlfombraInventory.isReady() or not isElement(player) then
        return nil
    end
    local items = exports.items:get(player)
    if type(items) ~= "table" then
        return nil
    end

    treatMissingAsMax = durabilityTreatMissingAsMax(toolId, treatMissingAsMax)
    local bestKey, bestEntry, bestUses
    for key, v in ipairs(items) do
        if tonumber(v.item) == toolId then
            local uses = durableUses(v, maxUses, treatMissingAsMax)
            if uses >= 1 and (not bestUses or uses > bestUses) then
                bestKey, bestEntry, bestUses = key, v, uses
            end
        end
    end

    if not bestKey then
        return nil
    end
    return bestKey, bestEntry, bestUses
end

local function countDurabilityUses(player, toolId, maxUses, treatMissingAsMax)
    if not AlfombraInventory.isReady() or not isElement(player) then
        return 0
    end
    local items = exports.items:get(player)
    if type(items) ~= "table" then
        return 0
    end

    treatMissingAsMax = durabilityTreatMissingAsMax(toolId, treatMissingAsMax)
    local total = 0
    for _, v in ipairs(items) do
        if tonumber(v.item) == toolId then
            total = total + durableUses(v, maxUses, treatMissingAsMax)
        end
    end
    return total
end

--[[ Consume 1 uso de herramienta con durabilidad en value.
     Si emptyId existe y llega a 0 usos, entrega el ítem vacío (ej. regadera 181).
     Si emptyId es nil, el ítem desaparece al gastarse (ej. tijera 119). ]]
local function consumeDurabilityUse(player, toolId, emptyId, maxUses, treatMissingAsMax)
    if not AlfombraInventory.isReady() or not isElement(player) then
        return false
    end

    local slot, entry, uses = findBestDurabilitySlot(player, toolId, maxUses, treatMissingAsMax)
    if not slot or not entry then
        return false
    end

    -- Compat: si viene con 1 uso por default de tienda, asumir herramienta nueva.
    if uses == 1 and durabilityTreatMissingAsMax(toolId, treatMissingAsMax) then
        uses = maxUses
    end

    local itemName = entry.name
    local newUses = uses - 1

    if exports.items:take(player, slot) ~= true then
        return false
    end

    if newUses <= 0 then
        if emptyId then
            if exports.items:give(player, emptyId, 1, itemName) ~= true then
                exports.items:give(player, toolId, uses, itemName)
                return false
            end
            return true, 0, true
        end
        return true, 0, true
    end

    if exports.items:give(player, toolId, newUses, itemName) ~= true then
        exports.items:give(player, toolId, uses, itemName)
        return false
    end

    return true, newUses, false
end

function AlfombraInventory.findWateringCanSlot(player)
    return findBestDurabilitySlot(player, fullCanId(), maxCanUses(), true)
end

function AlfombraInventory.countWater(player)
    return countDurabilityUses(player, fullCanId(), maxCanUses(), true)
end

function AlfombraInventory.takeOneWater(player)
    return consumeDurabilityUse(player, fullCanId(), emptyCanId(), maxCanUses(), true)
end

function AlfombraInventory.giveFullWateringCan(player, uses)
    if not AlfombraInventory.isReady() or not isElement(player) then
        return false
    end
    uses = math.max(1, math.min(maxCanUses(), tonumber(uses) or maxCanUses()))
    return exports.items:give(player, fullCanId(), uses) == true
end

function AlfombraInventory.getWaterName()
    if AlfombraInventory.isReady() and exports.items.getName then
        return exports.items:getName(fullCanId()) or "Regadera de plantas"
    end
    return "Regadera de plantas"
end

function AlfombraInventory.countScissors(player)
    return countDurabilityUses(player, scissorsItemId(), maxScissorsUses(), false)
end

function AlfombraInventory.takeOneScissorsUse(player)
    return consumeDurabilityUse(player, scissorsItemId(), nil, maxScissorsUses(), false)
end

function AlfombraInventory.getScissorsName()
    if AlfombraInventory.isReady() and exports.items.getName then
        return exports.items:getName(scissorsItemId()) or "Tijera"
    end
    return "Tijera"
end

local function harvestItemId()
    return tonumber(Config.HarvestRewardItemId) or 74
end

function AlfombraInventory.getHarvestRewardName()
    if AlfombraInventory.isReady() and exports.items.getName then
        return exports.items:getName(harvestItemId()) or "Hoja de coca"
    end
    return "Hoja de coca"
end

function AlfombraInventory.giveHarvestReward(player, amount)
    if not AlfombraInventory.isReady() or not isElement(player) then
        return false
    end

    amount = math.max(1, tonumber(amount) or tonumber(Config.HarvestRewardAmount) or 2)
    local rewardId = harvestItemId()

    if exports.items.giveMany then
        return exports.items:giveMany(player, {
            { item = rewardId, count = amount, value = 1 },
        }) == true
    end

    for _ = 1, amount do
        if exports.items:give(player, rewardId, 1) ~= true then
            return false
        end
    end
    return true
end
