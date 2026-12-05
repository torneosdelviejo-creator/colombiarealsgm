-- Simple Police-Lights by MuLTi! (hardened timers)

local p_lights = {}
local p_timer = {}
local p_lvar = {}
local p_lvar2 = {}
local p_lvar3 = {}
local p_lvar4 = {}

local ALLOWED = {
    [598] = true,
    [596] = true,
    [597] = true,
    [490] = true,
}

local function safeKillTimer(veh)
    local t = p_timer[veh]
    if t and isTimer(t) then
        killTimer(t)
    end
    p_timer[veh] = nil
end

local function resetLights(veh)
    safeKillTimer(veh)
    p_lights[veh] = 0
    setVehicleLightState(veh, 0, 0)
    setVehicleLightState(veh, 1, 0)
    setVehicleLightState(veh, 2, 0)
    setVehicleLightState(veh, 3, 0)
    setVehicleHeadLightColor(veh, 255, 255, 255)
    setVehicleOverrideLights(veh, 1)
end

local function toggleLights(thePlayer, _, level)
    level = tonumber(level)
    if not level then
        outputChatBox("#FF0000 Please select a level![1-2]", thePlayer, 255, 255, 255, true)
        return
    end
    if level < 1 or level > 2 then
        outputChatBox("#FF0000 Please select a level between 1-2!", thePlayer, 255, 255, 255, true)
        return
    end

    local veh = getPedOccupiedVehicle(thePlayer)
    if not veh then return end
    if not ALLOWED[getElementModel(veh)] then return end

    if level == 1 then
        if p_lights[veh] == 0 or p_lights[veh] == nil then
            p_lights[veh] = 1
            outputChatBox("#FFFFFFYour Police-lights has been #00FF00enabled.", thePlayer, 0, 200, 100, true)
            setVehicleOverrideLights(veh, 2)
            safeKillTimer(veh)
            p_timer[veh] = setTimer(function()
                if not isElement(veh) then return end
                if p_lvar[veh] == 0 or p_lvar[veh] == nil then
                    p_lvar[veh] = 1
                    setVehicleLightState(veh, 1, 0)
                    setVehicleLightState(veh, 2, 0)
                    setVehicleLightState(veh, 0, 1)
                    setVehicleLightState(veh, 3, 1)
                    setVehicleHeadLightColor(veh, 0, 0, 255)
                else
                    setVehicleLightState(veh, 3, 0)
                    setVehicleLightState(veh, 0, 0)
                    setVehicleLightState(veh, 1, 1)
                    setVehicleLightState(veh, 2, 1)
                    setVehicleHeadLightColor(veh, 255, 0, 0)
                    p_lvar[veh] = 0
                end
            end, 500, 0)
        else
            outputChatBox("#FFFFFFYour Police-lights has been #00FF00disabled.", thePlayer, 0, 200, 100, true)
            resetLights(veh)
        end
    elseif level == 2 then
        if p_lights[veh] == 0 or p_lights[veh] == nil then
            p_lights[veh] = 1
            outputChatBox("#FFFFFFYour Police-lights has been #00FF00enabled.", thePlayer, 0, 200, 100, true)
            setVehicleOverrideLights(veh, 2)
            safeKillTimer(veh)
            p_timer[veh] = setTimer(function()
                if not isElement(veh) then return end
                if p_lvar3[veh] == 4 then
                    setTimer(function()
                        if isElement(veh) then p_lvar3[veh] = 0 end
                    end, 1000, 1)
                    setTimer(function()
                        if not isElement(veh) then return end
                        if p_lvar4[veh] == 1 then
                            p_lvar4[veh] = 0
                            setVehicleLightState(veh, 1, 0)
                            setVehicleLightState(veh, 2, 0)
                            setVehicleLightState(veh, 0, 1)
                            setVehicleLightState(veh, 3, 1)
                            setVehicleHeadLightColor(veh, 77, 77, 255)
                        else
                            setVehicleLightState(veh, 3, 0)
                            setVehicleLightState(veh, 0, 0)
                            setVehicleLightState(veh, 1, 1)
                            setVehicleLightState(veh, 2, 1)
                            setVehicleHeadLightColor(veh, 255, 77, 77)
                            p_lvar4[veh] = 1
                        end
                    end, 50, 5)
                    return
                end
                if p_lvar2[veh] == 0 or p_lvar2[veh] == nil then
                    p_lvar2[veh] = 1
                    setVehicleLightState(veh, 1, 0)
                    setVehicleLightState(veh, 2, 0)
                    setVehicleLightState(veh, 0, 1)
                    setVehicleLightState(veh, 3, 1)
                    setVehicleHeadLightColor(veh, 0, 0, 255)
                else
                    setVehicleLightState(veh, 3, 0)
                    setVehicleLightState(veh, 0, 0)
                    setVehicleLightState(veh, 1, 1)
                    setVehicleLightState(veh, 2, 1)
                    setVehicleHeadLightColor(veh, 255, 0, 0)
                    p_lvar2[veh] = 0
                end
                p_lvar3[veh] = (p_lvar3[veh] or 0) + 1
            end, 500, 0)
        else
            outputChatBox("#FFFFFFYour Police-lights has been #00FF00disabled.", thePlayer, 0, 200, 100, true)
            resetLights(veh)
        end
    end
end
addCommandHandler("lights", toggleLights)

local function clearVehicleLights()
    if getElementType(source) ~= "vehicle" then return end
    if p_lights[source] == 1 or p_timer[source] then
        resetLights(source)
    end
    p_lvar[source] = nil
    p_lvar2[source] = nil
    p_lvar3[source] = nil
    p_lvar4[source] = nil
end

addEventHandler("onVehicleExplode", root, clearVehicleLights)
addEventHandler("onVehicleRespawn", root, clearVehicleLights)
addEventHandler("onElementDestroy", root, clearVehicleLights)
