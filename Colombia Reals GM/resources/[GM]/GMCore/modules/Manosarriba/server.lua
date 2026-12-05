addEvent("onClientSyncVOZ", true)
addEventHandler("onClientSyncVOZ", root, function()
    local player = source
    if client and client ~= player then
        return
    end
    if not isElement(player) then
        return
    end
    if isPedDead(player) or getElementHealth(player) <= 10 then
        outputChatBox("No puedes ejecutar la animación cuando estás muerto o tu vida es 10 o menos.", player, 255, 0, 0)
        return
    end
    local res = getResourceFromName("crp_animations")
    if not res or getResourceState(res) ~= "running" then
        return
    end
    exports.crp_animations:playPanelAnim(player, "ncrp_rend")
end)

addEvent("onClientSyncVOZparar", true)
addEventHandler("onClientSyncVOZparar", root, function()
    local player = source
    if client and client ~= player then
        return
    end
    if not isElement(player) then
        return
    end
    if isPedDead(player) or getElementHealth(player) <= 10 then
        outputChatBox("No puedes detener la animación cuando estás muerto o tu vida es 10 o menos.", player, 255, 0, 0)
        return
    end
    local res = getResourceFromName("crp_animations")
    if not res or getResourceState(res) ~= "running" then
        return
    end
    exports.crp_animations:stopPanelAnim(player)
end)

function isPedDead(player)
    return getElementHealth(player) <= 0
end
