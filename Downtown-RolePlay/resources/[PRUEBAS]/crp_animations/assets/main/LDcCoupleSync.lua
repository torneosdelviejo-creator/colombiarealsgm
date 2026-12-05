--[[ Sincroniza el progreso del baile en pareja (misma fase M/F). ]]

local coupleSyncTimer = nil

local function stopCoupleSyncTimer()
    if coupleSyncTimer and isTimer(coupleSyncTimer) then
        killTimer(coupleSyncTimer)
    end
    coupleSyncTimer = nil
end

addEvent("crp_anim:coupleDanceStart", true)
addEventHandler("crp_anim:coupleDanceStart", resourceRoot, function(syncTick, animName, loopDuration)
    if not isElement(localPlayer) then
        return
    end
    stopCoupleSyncTimer()
    local startTick = tonumber(syncTick) or getTickCount()
    local anim = tostring(animName or "")
    local duration = tonumber(loopDuration) or 2.0
    if duration <= 0.1 then
        duration = 2.0
    end
    local durationMs = duration * 1000

    coupleSyncTimer = setTimer(function()
        if not isElement(localPlayer) or getElementData(localPlayer, "crp_anim:coupleSync") == nil then
            stopCoupleSyncTimer()
            return
        end
        local block, currentAnim = getPedAnimation(localPlayer)
        if not block or not currentAnim then
            stopCoupleSyncTimer()
            return
        end
        if anim ~= "" and currentAnim ~= anim then
            return
        end
        local elapsed = getTickCount() - startTick
        local progress = (elapsed % durationMs) / durationMs
        setPedAnimationProgress(localPlayer, currentAnim, progress)
    end, 500, 0)
end)

addEvent("crp_anim:coupleDanceStop", true)
addEventHandler("crp_anim:coupleDanceStop", root, function()
    if source == localPlayer then
        stopCoupleSyncTimer()
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    stopCoupleSyncTimer()
end)
