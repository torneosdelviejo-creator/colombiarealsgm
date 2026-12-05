GummyInventory = GummyInventory or {}



function GummyInventory.isReady()

    local res = getResourceFromName("items")

    return res and getResourceState(res) == "running" and exports.items

end



function GummyInventory.countItem(player, itemId, value)

    if not GummyInventory.isReady() or not isElement(player) then

        return 0

    end



    itemId = tonumber(itemId)

    if not itemId then

        return 0

    end



    if value == nil then

        return tonumber(exports.items:count(player, itemId)) or 0

    end



    local items = exports.items:get(player)

    if type(items) ~= "table" then

        return 0

    end



    local total = 0

    local want = tonumber(value)

    for _, entry in ipairs(items) do

        if tonumber(entry.item) == itemId then

            if want == nil or tonumber(entry.value) == want then

                total = total + 1

            end

        end

    end

    return total

end



local function valuesMatch(stored, expected)

    if expected == nil then

        return true

    end

    return tonumber(stored) == tonumber(expected)

end



local MAX_INVENTORY_SLOTS = 100



function GummyInventory.countNormalSlots(player)

    if not GummyInventory.isReady() or not isElement(player) then

        return 0, MAX_INVENTORY_SLOTS

    end



    if exports.items.countNormalInventorySlots then

        return exports.items:countNormalInventorySlots(player)

    end



    local items = exports.items:get(player)

    if type(items) ~= "table" then

        return 0, MAX_INVENTORY_SLOTS

    end



    local normalCount = 0

    for _, entry in ipairs(items) do

        local itemId = tonumber(entry.item)

        if itemId and itemId ~= 1 and itemId ~= 2 then

            normalCount = normalCount + 1

        end

    end

    return normalCount, MAX_INVENTORY_SLOTS

end



function GummyInventory.canReceivePack(player)

    local used = select(1, GummyInventory.countNormalSlots(player))

    return used < MAX_INVENTORY_SLOTS

end



function GummyInventory.givePack(player, units)

    if not GummyInventory.isReady() or not isElement(player) then

        return false, "items_unavailable"

    end



    units = math.max(1, math.min(GummyConfig.BAG_MAX_UNITS, tonumber(units) or 1))

    if not GummyInventory.canReceivePack(player) then

        return false, "inventory_full"

    end



    local ok, err = exports.items:give(player, GummyConfig.ITEM_PACK_DON_GUMMY, units)

    if ok then

        return true

    end

    return false, err or "give_failed"

end



function GummyInventory.consumeItem(player, itemId, value)

    if not GummyInventory.isReady() or not isElement(player) then

        return false

    end



    itemId = tonumber(itemId)

    if not itemId then

        return false

    end



    local items = exports.items:get(player)

    if type(items) ~= "table" then

        return false

    end



    for key, entry in ipairs(items) do

        if tonumber(entry.item) == itemId and valuesMatch(entry.value, value) then

            return exports.items:take(player, key) == true

        end

    end



    return false

end

