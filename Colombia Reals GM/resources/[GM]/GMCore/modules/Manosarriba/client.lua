bindKey("0", "down", function()
    if getElementData(localPlayer, "apontar") == true then
        setElementData(localPlayer, "apontar", false)
        triggerServerEvent("onClientSyncVOZparar", localPlayer)
        return
    end
    setElementData(localPlayer, "apontar", true)
    triggerServerEvent("onClientSyncVOZ", localPlayer)
end)

bindKey("space", "down", function()
    if getElementData(localPlayer, "apontar") ~= true then
        return
    end
    if getElementData(localPlayer, "crp_carry_paca") then
        return
    end
    setElementData(localPlayer, "apontar", false)
    triggerServerEvent("onClientSyncVOZparar", localPlayer)
end)
