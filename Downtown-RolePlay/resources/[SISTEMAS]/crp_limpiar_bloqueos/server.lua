--[[
    Los bloqueos de GMCore viven en memoria de ese recurso.
    Este comando busca los objetos que creo GMCore y los destruye,
    sin reiniciar GMCore.
]]

local MODELS = {
    [978] = true,
    [1228] = true,
    [1422] = true,
    [1423] = true,
    [1424] = true,
    [1434] = true,
    [1437] = true,
    [1459] = true,
    [3578] = true,
}

local function canUse(player)
    if hasObjectPermissionTo(player, "command.restart", false) then
        return true
    end
    local account = getPlayerAccount(player)
    if not account or isGuestAccount(account) then
        return false
    end
    local name = getAccountName(account)
    for _, groupName in ipairs({ "Admin", "Desarrollador" }) do
        local group = aclGetGroup(groupName)
        if group and isObjectInACLGroup("user." .. name, group) then
            return true
        end
    end
    return false
end

local function hideObject(obj)
    setElementCollisionsEnabled(obj, false)
    setElementAlpha(obj, 0)
    setElementFrozen(obj, true)
    local x, y, z = getElementPosition(obj)
    if x then
        setElementPosition(obj, x, y, z - 80)
    end
    setElementDimension(obj, 65000)
    setElementInterior(obj, 0)
end

local function clearRoadblocks()
    local removed = 0
    local hidden = 0
    for _, obj in ipairs(getElementsByType("object")) do
        if MODELS[getElementModel(obj)] and getElementDimension(obj) ~= 65000 then
            if destroyElement(obj) then
                removed = removed + 1
            else
                hideObject(obj)
                hidden = hidden + 1
            end
        end
    end
    return removed, hidden
end

addCommandHandler("limpiarbloqueos", function(player)
    local fromConsole = not isElement(player) or getElementType(player) ~= "player"
    if not fromConsole and not canUse(player) then
        outputChatBox("No puedes usar este comando.", player, 255, 80, 80)
        return
    end
    local removed, hidden = clearRoadblocks()
    local msg = "Bloqueos retirados: " .. (removed + hidden) .. "."
    if fromConsole then
        outputServerLog("[crp_limpiar_bloqueos] " .. msg)
        return
    end
    outputChatBox(msg, player, 80, 220, 120)
end)
