--[[ Servidor — prensa de weed (solo modelo 51014) ]]

local CFG = Config.PrensaWeed or {}
local WEED_ITEM = tonumber(CFG.items and CFG.items.weed) or 74
local PACA_ITEM = tonumber(CFG.items and CFG.items.paca) or 185
local MAX_WEED = math.max(1, tonumber(CFG.maxWeedUnits) or 16)
local PRESS_MODEL = tonumber(CFG.modelId) or 51014
local MAX_DIST = tonumber(CFG.maxDistance) or 3.5
local PRESS_MS = math.max(1000, tonumber(CFG.pressDurationMs) or 5500)

local loadSessions = {}
local pressingByPlayer = {}

local function itemsReady()
    local res = getResourceFromName("items")
    return res and getResourceState(res) == "running" and exports.items
end

local function notify(player, kind, msg)
    if exports.crp_notify and exports.crp_notify["Add" .. kind] then
        exports.crp_notify["Add" .. kind](exports.crp_notify, player, "Prensa", msg)
    else
        outputChatBox(msg, player, 255, 200, 120)
    end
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
    end
    return tonumber(getElementData(element, "objectID")) or tonumber(getElementModel(element))
end

local function isPress(element)
    return isElement(element) and getElementType(element) == "object" and getObjectCustomModelId(element) == PRESS_MODEL
end

local function validateDistance(player, element)
    if not isElement(player) or not isElement(element) then
        return false
    end
    local px, py, pz = getElementPosition(player)
    local ox, oy, oz = getElementPosition(element)
    return getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz) <= MAX_DIST
        and getElementInterior(player) == getElementInterior(element)
        and getElementDimension(player) == getElementDimension(element)
end

local function getWeedCount(press)
    return math.max(0, math.min(MAX_WEED, tonumber(getElementData(press, "cr_target:prensa:count")) or 0))
end

local function getPrensaState(press)
    return tostring(getElementData(press, "cr_target:prensa:state") or "empty")
end

local function setPrensaState(press, count, state)
    if not isElement(press) then
        return
    end
    count = math.max(0, math.min(MAX_WEED, tonumber(count) or 0))
    state = tostring(state or "empty")
    setElementData(press, "cr_target:prensa:count", count, true)
    setElementData(press, "cr_target:prensa:state", state, true)
end

local function buildStatePayload(press)
    return {
        count = getWeedCount(press),
        state = getPrensaState(press),
        max = MAX_WEED,
    }
end

local function countItem(player, itemId)
    itemId = tonumber(itemId)
    if not itemId or not itemsReady() then
        return 0
    end
    return tonumber(exports.items:count(player, itemId)) or 0
end

local function takeOneItem(player, itemId)
    itemId = tonumber(itemId)
    if not itemId or not itemsReady() then
        return false
    end
    local list = exports.items:get(player)
    if type(list) ~= "table" then
        return false
    end
    for slot, row in ipairs(list) do
        if tonumber(row.item) == itemId then
            return exports.items:take(player, slot) == true
        end
    end
    return false
end

local function giveItem(player, itemId, amount)
    itemId = tonumber(itemId)
    amount = tonumber(amount) or 1
    if not itemId or not itemsReady() then
        return false
    end
    return exports.items:give(player, itemId, amount) == true
end

local function progressReady()
    local res = getResourceFromName("crp_progress")
    return res and getResourceState(res) == "running" and exports.crp_progress
end

local function startPressProgress(player, durationMs)
    if not isElement(player) then
        return false
    end
    durationMs = math.max(500, tonumber(durationMs) or PRESS_MS)
    if progressReady() then
        return exports.crp_progress:startProgressForPlayer(player, durationMs, "Prensar weed...", {
            subtitle = "Prensa de weed",
            showPercent = true,
        }) == true
    end
    return false
end

local function stopPressProgress(player, cancelled)
    if not isElement(player) or not progressReady() then
        return false
    end
    return exports.crp_progress:stopProgressForPlayer(player, cancelled == true) == true
end

local function clearLoadSession(player)
    loadSessions[player] = nil
    if isElement(player) then
        removeElementData(player, "cr_target:prensaLoadBusy")
    end
end

local function clearPressSession(player, cancelled)
    pressingByPlayer[player] = nil
    if isElement(player) then
        removeElementData(player, "cr_target:prensaPressBusy")
        stopPressProgress(player, cancelled == true)
    end
end

local function syncState(player, press)
    if isElement(player) and isElement(press) then
        triggerClientEvent(player, "cr_target:prensa:syncState", resourceRoot, press, buildStatePayload(press))
    end
end

addEventHandler("cr_target:prensa:requestLoad", root, function(pressElement)
    local player = client
    if not isElement(player) or loadSessions[player] or pressingByPlayer[player] then
        return
    end
    if not isPress(pressElement) or not validateDistance(player, pressElement) then
        notify(player, "Error", "Prensa no válida o estás demasiado lejos.")
        return
    end

    local state = getPrensaState(pressElement)
    if state == "ready_paca" then
        notify(player, "Warning", "Retira la paca antes de cargar más weed.")
        return
    end
    if state == "pressing" then
        notify(player, "Warning", "La prensa está en uso.")
        return
    end
    if getWeedCount(pressElement) >= MAX_WEED then
        notify(player, "Warning", "La prensa ya está llena.")
        return
    end

    loadSessions[player] = pressElement
    setElementData(player, "cr_target:prensaLoadBusy", true, false)
    triggerClientEvent(player, "cr_target:prensa:openLoad", resourceRoot, pressElement, buildStatePayload(pressElement), countItem(player, WEED_ITEM))
end)

addEventHandler("cr_target:prensa:addWeed", root, function(pressElement)
    local player = client
    if not isElement(player) or loadSessions[player] ~= pressElement then
        return
    end
    if not isPress(pressElement) or not validateDistance(player, pressElement) then
        clearLoadSession(player)
        triggerClientEvent(player, "cr_target:prensa:forceClose", resourceRoot)
        notify(player, "Error", "Prensa no válida.")
        return
    end

    local state = getPrensaState(pressElement)
    if state == "ready_paca" or state == "pressing" then
        notify(player, "Warning", "No puedes cargar weed ahora.")
        return
    end

    local current = getWeedCount(pressElement)
    if current >= MAX_WEED then
        notify(player, "Warning", "La prensa ya tiene el máximo (" .. MAX_WEED .. ").")
        triggerClientEvent(player, "cr_target:prensa:forceClose", resourceRoot)
        return
    end
    if countItem(player, WEED_ITEM) < 1 then
        notify(player, "Error", "No tienes hoja meta (ítem 74).")
        return
    end
    if not takeOneItem(player, WEED_ITEM) then
        notify(player, "Error", "No se pudo retirar la hoja meta.")
        return
    end

    current = current + 1
    setPrensaState(pressElement, current, "filled")
    triggerClientEvent(player, "cr_target:prensa:updateLoad", resourceRoot, buildStatePayload(pressElement), countItem(player, WEED_ITEM))

    if current >= MAX_WEED then
        clearLoadSession(player)
        triggerClientEvent(player, "cr_target:prensa:forceClose", resourceRoot)
    end
end)

addEventHandler("cr_target:prensa:cancelLoad", root, function()
    local player = client
    if not isElement(player) then
        return
    end
    clearLoadSession(player)
    triggerClientEvent(player, "cr_target:prensa:forceClose", resourceRoot)
end)

addEventHandler("cr_target:prensa:requestPress", root, function(pressElement)
    local player = client
    if not isElement(player) or pressingByPlayer[player] or loadSessions[player] then
        return
    end
    if not isPress(pressElement) or not validateDistance(player, pressElement) then
        notify(player, "Error", "Prensa no válida o estás demasiado lejos.")
        return
    end

    local state = getPrensaState(pressElement)
    local count = getWeedCount(pressElement)
    if state ~= "filled" or count < MAX_WEED then
        notify(player, "Error", "Necesitas " .. MAX_WEED .. " hojas meta (74) para prensar. Llevas " .. count .. "/" .. MAX_WEED .. ".")
        return
    end

    local _, _, origZ = getElementPosition(pressElement)
    pressingByPlayer[player] = {
        press = pressElement,
        origZ = origZ,
    }
    setElementData(player, "cr_target:prensaPressBusy", true, false)
    setPrensaState(pressElement, count, "pressing")

    local x, y, zOrig = getElementPosition(pressElement)
    local dropZ = tonumber(CFG.pressDropZ) or 0.20
    local steps = 20
    local stepMs = math.floor(PRESS_MS / steps)
    local half = math.floor(steps * 0.5)

    for step = 1, steps do
        setTimer(function(press, bx, by, baseZ, dz, idx, totalHalf, totalSteps)
            if not isElement(press) then
                return
            end
            local phase
            if idx <= totalHalf then
                phase = idx / totalHalf
            else
                phase = 1 - ((idx - totalHalf) / (totalSteps - totalHalf))
            end
            setElementPosition(press, bx, by, baseZ - dz * phase)
        end, stepMs * step, 1, pressElement, x, y, zOrig, dropZ, step, half, steps)
    end

    startPressProgress(player, PRESS_MS)

    setTimer(function(p, press, zOrig)
        if not isElement(p) then
            return
        end
        pressingByPlayer[p] = nil
        removeElementData(p, "cr_target:prensaPressBusy")
        stopPressProgress(p, false)

        if isElement(press) then
            local px, py = getElementPosition(press)
            setElementPosition(press, px, py, zOrig)
            setPrensaState(press, 0, "ready_paca")
            syncState(p, press)
        end

        notify(p, "Success", "Weed prensada. Retira la paca.")
    end, PRESS_MS, 1, player, pressElement, origZ)
end)

addEventHandler("cr_target:prensa:takePaca", root, function(pressElement)
    local player = client
    if not isElement(player) then
        return
    end
    if not isPress(pressElement) or not validateDistance(player, pressElement) then
        notify(player, "Error", "Prensa no válida.")
        return
    end
    if getPrensaState(pressElement) ~= "ready_paca" then
        notify(player, "Error", "No hay paca lista para retirar.")
        return
    end
    if not giveItem(player, PACA_ITEM, 1) then
        notify(player, "Error", "No tienes espacio en el inventario.")
        return
    end

    setPrensaState(pressElement, 0, "empty")
    syncState(player, pressElement)
    notify(player, "Success", "Has retirado una paca de weed.")
end)

addEventHandler("onPlayerQuit", root, function()
    clearLoadSession(source)
    clearPressSession(source)
end)

addEventHandler("onElementDestroy", root, function()
    if getElementType(source) ~= "object" then
        return
    end
    for player, press in pairs(loadSessions) do
        if press == source then
            clearLoadSession(player)
            if isElement(player) then
                triggerClientEvent(player, "cr_target:prensa:forceClose", resourceRoot)
            end
        end
    end
    for player, session in pairs(pressingByPlayer) do
        if session.press == source then
            clearPressSession(player, true)
            if isElement(player) then
                triggerClientEvent(player, "cr_target:prensa:forceClose", resourceRoot)
            end
        end
    end
end)
