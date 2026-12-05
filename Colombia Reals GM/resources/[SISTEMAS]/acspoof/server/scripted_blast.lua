--[[ Claire: ventanas temporales para explosiones / blowVehicle de scripts (p.ej. crp_pipeta). ]]

local allowUntil = 0

function claireAllowScriptedBlast(ms)
    ms = tonumber(ms) or 2500
    if ms < 500 then ms = 500 end
    if ms > 15000 then ms = 15000 end
    local untilTick = getTickCount() + ms
    if untilTick > allowUntil then
        allowUntil = untilTick
    end
    return true
end

function claireIsScriptedBlastAllowed()
    return getTickCount() < allowUntil
end
