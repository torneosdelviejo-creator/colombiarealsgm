--[[ Prompt de Conocer: Y acepta, N rechaza. Por encima de otros binds mientras esté activa. ]]

local pending = false
local deadline = 0
local swallowKey = nil

local function closePrompt()
    pending = false
    deadline = 0
end

local function dismissConocerNotify()
    local res = getResourceFromName("crp_notify")
    if res and getResourceState(res) == "running" and exports.crp_notify and exports.crp_notify.DismissTag then
        exports.crp_notify:DismissTag("conocer")
    end
end

addEvent("crp_target:handshakeSnap", true)
addEventHandler("crp_target:handshakeSnap", root, function(rotA, other, rotB)
    local function snap(ped, rot)
        if not isElement(ped) then
            return
        end
        setElementRotation(ped, 0, 0, rot, "default", true)
        setPedRotation(ped, rot)
        setPedAnimation(ped, "GANGS", "prtial_hndshk_biz_01", -1, true, false, false, true)
    end
    snap(source, rotA)
    snap(other, rotB)
end)

addEvent("crp_target:conocerPrompt", true)
addEventHandler("crp_target:conocerPrompt", root, function()
    if source ~= localPlayer then
        return
    end
    pending = true
    deadline = getTickCount() + 20000
    swallowKey = nil
end)

addEvent("crp_target:conocerClose", true)
addEventHandler("crp_target:conocerClose", root, function()
    if source ~= localPlayer then
        return
    end
    closePrompt()
    dismissConocerNotify()
end)

addEvent("crp_target:knownList", true)
addEventHandler("crp_target:knownList", root, function(set)
    if source ~= localPlayer then
        return
    end
    if type(set) ~= "table" then
        set = {}
    end
    setElementData(localPlayer, "crp_known", set, false)
end)

addEventHandler("onClientKey", root, function(key, press)
    key = tostring(key or ""):lower()
    if swallowKey and not press and key == swallowKey then
        cancelEvent()
        swallowKey = nil
        return
    end
    if not pending then
        return
    end
    if key ~= "y" and key ~= "n" then
        return
    end
    cancelEvent()
    if not press then
        return
    end
    if getTickCount() > deadline then
        closePrompt()
        dismissConocerNotify()
        return
    end
    swallowKey = key
    local accept = key == "y"
    closePrompt()
    dismissConocerNotify()
    triggerServerEvent("crp_target:conocerReply", localPlayer, accept)
end, true, "high+9999")

addEventHandler("onClientResourceStart", resourceRoot, function()
    triggerServerEvent("crp_target:requestKnown", localPlayer)
end)
