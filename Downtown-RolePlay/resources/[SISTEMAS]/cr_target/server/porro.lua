--[[ Servidor — armado de porros en mesa ]]

local CFG = Config.PorroCraft or {}
local ITEMS = CFG.items or {}
local DEFAULT_USES = math.max(1, tonumber(CFG.defaultToolUses) or 16)
local sessions = {}
local tableSessions = {}

local function itemId(key)
    return tonumber(ITEMS[key])
end

local function itemsReady()
    local res = getResourceFromName("items")
    return res and getResourceState(res) == "running" and exports.items
end

local function countItem(player, id)
    id = tonumber(id)
    if not id or not itemsReady() then
        return 0
    end
    return tonumber(exports.items:count(player, id)) or 0
end

local function takeOneItem(player, id)
    id = tonumber(id)
    if not id or not itemsReady() then
        return false
    end
    local list = exports.items:get(player)
    if type(list) ~= "table" then
        return false
    end
    for slot, row in ipairs(list) do
        if tonumber(row.item) == id then
            return exports.items:take(player, slot) == true
        end
    end
    return false
end

local function giveItem(player, id, amount, value, name)
    id = tonumber(id)
    amount = tonumber(amount) or 1
    if not id or not itemsReady() then
        return false
    end
    if value ~= nil then
        return exports.items:give(player, id, value, name) == true
    end
    return exports.items:give(player, id, amount) == true
end

local function notify(player, kind, msg)
    if exports.crp_notify and exports.crp_notify["Add" .. kind] then
        exports.crp_notify["Add" .. kind](exports.crp_notify, player, "Mesa de porros", msg)
    else
        outputChatBox(msg, player, 255, 200, 120)
    end
end

local function ensureWeedWorkHours(player)
    if WeedWorkHours and WeedWorkHours.isActive and WeedWorkHours.isActive() then
        return true
    end
    notify(player, "Warning", (WeedWorkHours and WeedWorkHours.getDenyMessage()) or "Fuera del horario permitido.")
    return false
end

local function resolveEntryUses(entry, defaultMax)
    local uses = tonumber(entry and entry.value)
    if uses == nil then
        return defaultMax
    end
    if uses == 1 and CFG.treatValueOneAsMax then
        return defaultMax
    end
    return math.max(0, math.floor(uses))
end

local function findBestDurabilitySlot(player, toolId, defaultMax)
    if not itemsReady() or not isElement(player) then
        return nil
    end
    local list = exports.items:get(player)
    if type(list) ~= "table" then
        return nil
    end

    local bestSlot, bestEntry, bestUses
    for slot, row in ipairs(list) do
        if tonumber(row.item) == toolId then
            local uses = resolveEntryUses(row, defaultMax)
            if uses >= 1 and (not bestUses or uses > bestUses) then
                bestSlot, bestEntry, bestUses = slot, row, uses
            end
        end
    end

    if not bestSlot then
        return nil
    end
    return bestSlot, bestEntry, bestUses
end

local function countDurabilityUses(player, toolId, defaultMax)
    if not itemsReady() or not isElement(player) then
        return 0
    end
    local list = exports.items:get(player)
    if type(list) ~= "table" then
        return 0
    end

    local total = 0
    for _, row in ipairs(list) do
        if tonumber(row.item) == toolId then
            total = total + resolveEntryUses(row, defaultMax)
        end
    end
    return total
end

local function consumeDurabilityUse(player, toolId, defaultMax)
    local slot, entry, uses = findBestDurabilitySlot(player, toolId, defaultMax)
    if not slot or not entry then
        return false
    end

    local itemName = entry.name
    local newUses = uses - 1

    if exports.items:take(player, slot) ~= true then
        return false
    end

    if newUses <= 0 then
        return true, 0, true
    end

    if exports.items:give(player, toolId, newUses, itemName) ~= true then
        exports.items:give(player, toolId, uses, itemName)
        return false
    end

    return true, newUses, false
end

local function getObjectCustomModelId(element)
    if not isElement(element) then
        return nil
    end
    local res = getResourceFromName("newmodels_red")
    if res and getResourceState(res) == "running" then
        local ok, custom = pcall(function()
            return exports.newmodels_red:getElementCustomModel(element)
        end)
        if ok and tonumber(custom) then
            return tonumber(custom)
        end
        ok, custom = pcall(function()
            return exports.newmodels_red:getElementModel(element)
        end)
        if ok and tonumber(custom) then
            return tonumber(custom)
        end
    end
    return tonumber(getElementData(element, "objectID")) or tonumber(getElementModel(element))
end

local function isPorroCraftTable(element, profileId)
    if not isElement(element) or getElementType(element) ~= "object" then
        return false
    end
    if tostring(profileId or "") == "mesa_porro" then
        return true
    end
    if tostring(getElementData(element, "crp_target:profile") or "") == "mesa_porro" then
        return true
    end
    local token = tostring(getElementData(element, "crp_objetos:modelToken") or ""):lower()
    if token == "gabinete" or token == "51004" then
        return true
    end
    local targetId = tonumber(CFG.tableModelId) or 51004
    return getObjectCustomModelId(element) == targetId
end

local function buildCountData(player)
    return {
        base = countItem(player, itemId("base")),
        mono = countItem(player, itemId("mono")),
        hammer = countItem(player, itemId("hammer")),
        paper = countItem(player, itemId("paper")),
        trayUses = countDurabilityUses(player, itemId("base"), DEFAULT_USES),
        hammerUses = countDurabilityUses(player, itemId("hammer"), DEFAULT_USES),
        toolMaxUses = DEFAULT_USES,
    }
end

local function hasItemsToStart(player)
    if countDurabilityUses(player, itemId("base"), DEFAULT_USES) < 1 then
        return false, "Necesitas una bandeja con usos disponibles (ítem 75)."
    end
    if countDurabilityUses(player, itemId("hammer"), DEFAULT_USES) < 1 then
        return false, "Necesitas un martillo con usos disponibles (ítem 155)."
    end
    if countItem(player, itemId("mono")) < 1 then
        return false, "Necesitas un moño de marihuana (ítem 74)."
    end
    if countItem(player, itemId("paper")) < 1 then
        return false, "Necesitas papel especial (ítem 86)."
    end
    return true
end

local function hasItemsForJoint(player)
    if countDurabilityUses(player, itemId("base"), DEFAULT_USES) < 1 then
        return false, "Tu bandeja ya no tiene usos."
    end
    if countDurabilityUses(player, itemId("hammer"), DEFAULT_USES) < 1 then
        return false, "Tu martillo ya no tiene usos."
    end
    if countItem(player, itemId("mono")) < 1 then
        return false, "Necesitas un moño de marihuana (ítem 74)."
    end
    if countItem(player, itemId("paper")) < 1 then
        return false, "Necesitas papel especial (ítem 86)."
    end
    return true
end

local function getTableOccupant(tableElement)
    if not isElement(tableElement) then
        return nil
    end
    local user = tableSessions[tableElement]
    if isElement(user) then
        return user
    end
    tableSessions[tableElement] = nil
    return nil
end

local function lockTable(tableElement, player)
    if not isElement(tableElement) or not isElement(player) then
        return
    end
    tableSessions[tableElement] = player
    setElementData(tableElement, "cr_target:porroTableBusy", true, true)
end

local function unlockTable(tableElement)
    if not tableElement then
        return
    end
    if isElement(tableElement) then
        if tableSessions[tableElement] then
            tableSessions[tableElement] = nil
        end
        removeElementData(tableElement, "cr_target:porroTableBusy")
    else
        for tbl, user in pairs(tableSessions) do
            if tbl == tableElement then
                tableSessions[tbl] = nil
                break
            end
        end
    end
end

local function craftAnimBlock()
    return tostring(CFG.craftAnimBlock or "bd_fire")
end

local function craftAnimName()
    return tostring(CFG.craftAnimName or "wash_up")
end

local function startCraftAnimation(player)
    if not isElement(player) then
        return
    end
    setPedAnimation(
        player,
        craftAnimBlock(),
        craftAnimName(),
        -1,
        true,
        false,
        false,
        false
    )
end

local function stopCraftAnimation(player)
    if not isElement(player) then
        return
    end
    setPedAnimation(player)
end

local function clearSession(player)
    if not sessions[player] then
        return
    end
    local tableElement = sessions[player].table
    sessions[player] = nil
    if isElement(player) then
        stopCraftAnimation(player)
        removeElementData(player, "cr_target:porroBusy")
    end
    if tableElement then
        if getTableOccupant(tableElement) == player then
            unlockTable(tableElement)
        end
    end
end

local function validateTableDistance(player, tableElement)
    local px, py, pz = getElementPosition(player)
    local tx, ty, tz = getElementPosition(tableElement)
    local maxDist = tonumber(CFG.maxDistance) or 3.5
    return getDistanceBetweenPoints3D(px, py, pz, tx, ty, tz) <= maxDist
end

addEvent("cr_target:porro:requestStart", true)
addEventHandler("cr_target:porro:requestStart", root, function(tableElement, profileId)
    local player = client
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    if not ensureWeedWorkHours(player) then
        return
    end
    if sessions[player] then
        notify(player, "Warning", "Ya estás usando una mesa.")
        return
    end
    if not isElement(tableElement) or getElementType(tableElement) ~= "object" then
        notify(player, "Error", "Mesa no válida.")
        return
    end

    local occupant = getTableOccupant(tableElement)
    if occupant and occupant ~= player then
        notify(player, "Warning", "Alguien ya está usando esta mesa.")
        return
    end
    if not isPorroCraftTable(tableElement, profileId) then
        notify(player, "Error", "Esta mesa no sirve para enrollar.")
        return
    end
    if not validateTableDistance(player, tableElement) then
        notify(player, "Error", "Estás demasiado lejos de la mesa.")
        return
    end

    local ok, reason = hasItemsToStart(player)
    if not ok then
        notify(player, "Error", reason)
        return
    end

    setElementData(player, "cr_target:porroBusy", true, false)
    sessions[player] = { table = tableElement }
    lockTable(tableElement, player)
    startCraftAnimation(player)

    triggerClientEvent(player, "cr_target:porro:open", resourceRoot, tableElement, buildCountData(player))
end)

addEvent("cr_target:porro:finish", true)
addEventHandler("cr_target:porro:finish", root, function()
    local player = client
    if not isElement(player) or not sessions[player] then
        return
    end
    if not ensureWeedWorkHours(player) then
        return
    end

    local session = sessions[player]
    local tableElement = session.table
    if not isElement(tableElement) then
        clearSession(player)
        notify(player, "Error", "La mesa ya no está disponible.")
        triggerClientEvent(player, "cr_target:porro:forceClose", resourceRoot)
        return
    end
    if not validateTableDistance(player, tableElement) then
        clearSession(player)
        notify(player, "Error", "Te alejaste de la mesa.")
        triggerClientEvent(player, "cr_target:porro:forceClose", resourceRoot)
        return
    end

    local ok, reason = hasItemsForJoint(player)
    if not ok then
        clearSession(player)
        notify(player, "Error", reason)
        triggerClientEvent(player, "cr_target:porro:forceClose", resourceRoot)
        return
    end

    if not takeOneItem(player, itemId("mono")) then
        clearSession(player)
        notify(player, "Error", "No se pudo usar el moño.")
        triggerClientEvent(player, "cr_target:porro:forceClose", resourceRoot)
        return
    end
    if not takeOneItem(player, itemId("paper")) then
        giveItem(player, itemId("mono"), 1)
        clearSession(player)
        notify(player, "Error", "No se pudo usar el papel.")
        triggerClientEvent(player, "cr_target:porro:forceClose", resourceRoot)
        return
    end

    local trayOk, trayUses, trayBroken = consumeDurabilityUse(player, itemId("base"), DEFAULT_USES)
    if not trayOk then
        giveItem(player, itemId("mono"), 1)
        giveItem(player, itemId("paper"), 1)
        clearSession(player)
        notify(player, "Error", "No se pudo desgastar la bandeja.")
        triggerClientEvent(player, "cr_target:porro:forceClose", resourceRoot)
        return
    end

    local hammerOk, hammerUses, hammerBroken = consumeDurabilityUse(player, itemId("hammer"), DEFAULT_USES)
    if not hammerOk then
        if not trayBroken then
            giveItem(player, itemId("base"), trayUses + 1)
        end
        giveItem(player, itemId("mono"), 1)
        giveItem(player, itemId("paper"), 1)
        clearSession(player)
        notify(player, "Error", "No se pudo desgastar el martillo.")
        triggerClientEvent(player, "cr_target:porro:forceClose", resourceRoot)
        return
    end

    if not giveItem(player, itemId("result"), 1) then
        if not trayBroken then
            giveItem(player, itemId("base"), trayUses + 1)
        end
        if not hammerBroken then
            giveItem(player, itemId("hammer"), hammerUses + 1)
        end
        giveItem(player, itemId("mono"), 1)
        giveItem(player, itemId("paper"), 1)
        clearSession(player)
        notify(player, "Error", "No tienes espacio en el inventario.")
        triggerClientEvent(player, "cr_target:porro:forceClose", resourceRoot)
        return
    end

    local countData = buildCountData(player)
    local trayLeft = countData.trayUses or 0
    local hammerLeft = countData.hammerUses or 0

    if trayLeft < 1 or hammerLeft < 1 then
        clearSession(player)
        triggerClientEvent(player, "cr_target:porro:forceClose", resourceRoot)
        return
    end

    local canContinue = hasItemsForJoint(player)
    if not canContinue then
        clearSession(player)
        triggerClientEvent(player, "cr_target:porro:forceClose", resourceRoot)
        return
    end

    triggerClientEvent(player, "cr_target:porro:continue", resourceRoot, countData)
end)

addEvent("cr_target:porro:cancel", true)
addEventHandler("cr_target:porro:cancel", root, function()
    local player = client
    if not isElement(player) then
        return
    end
    clearSession(player)
    triggerClientEvent(player, "cr_target:porro:forceClose", resourceRoot)
end)

addEventHandler("onPlayerQuit", root, function()
    if sessions[source] then
        clearSession(source)
    end
end)

addEventHandler("onElementDestroy", root, function()
    if getElementType(source) ~= "object" then
        return
    end
    local occupant = tableSessions[source]
    if occupant then
        tableSessions[source] = nil
        if sessions[occupant] and sessions[occupant].table == source then
            clearSession(occupant)
            if isElement(occupant) then
                triggerClientEvent(occupant, "cr_target:porro:forceClose", resourceRoot)
            end
        end
    end
end)

addEventHandler("onPlayerWasted", root, function()
    if sessions[source] then
        clearSession(source)
        triggerClientEvent(source, "cr_target:porro:forceClose", resourceRoot)
    end
end)
