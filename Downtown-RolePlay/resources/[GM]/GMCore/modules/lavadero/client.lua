--[[
    Limpieza: setVehicleDirtLevel en servidor (no consume D3D en bucle).
    Shader: un solo elemento creado al inicio (o un reintento al primer lavado); al parar el recurso se destruye.
    El .fx define dos técnicas; MTA elige UNA al compilar/cargar — no alterna cada frame ni "mantiene activo" un fallback aparte.
]]

local grungeShader = nil
local shaderFailLogged = false
local shaderCreateAttempts = 0
local MAX_SHADER_CREATE_ATTEMPTS = 2 -- arranque + a lo sumo un lavado (si D3D aún no estaba listo)

local function destroyGrungeShader()
    if isElement(grungeShader) then
        destroyElement(grungeShader)
    end
    grungeShader = nil
end

local function tryCreateGrungeShader()
    if isElement(grungeShader) then
        return true
    end
    if shaderCreateAttempts >= MAX_SHADER_CREATE_ATTEMPTS then
        return false
    end
    shaderCreateAttempts = shaderCreateAttempts + 1
    -- 4º arg: layered=false. 5º: solo texturas de vehículo.
    local sh, tech = dxCreateShader("modules/lavadero/texture.fx", 0, 0, false, "vehicle")
    if isElement(sh) then
        grungeShader = sh
        shaderFailLogged = false
        return true
    end
    if not shaderFailLogged then
        shaderFailLogged = true
        outputDebugString(
            "[lavadero] dxCreateShader(texture.fx) no disponible (técnica reportada: "
                .. tostring(tech)
                .. "). Limpieza solo por setVehicleDirtLevel en servidor.",
            2
        )
    end
    return false
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    shaderCreateAttempts = 0
    shaderFailLogged = false
    tryCreateGrungeShader()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    destroyGrungeShader()
end)

addEventHandler("onClientRestore", root, function(didClearRenderTargets)
    if didClearRenderTargets == false then
        return
    end
    destroyGrungeShader()
    shaderCreateAttempts = 0
    shaderFailLogged = false
    tryCreateGrungeShader()
end)

local limpiaVeh_1 = createMarker(1911.14, -1775.16, 14.38 - 1.8, "cylinder", 3, 255, 25, 0, 150)
local limpiaVeh_2 = createMarker(2454.15, -1461.26, 24.7 - 1, "cylinder", 3, 4, 255, 0, 150)
local limpiaVeh_3 = createMarker(1009.5, -986.92, 30.2 - 1, "cylinder", 3, 4, 255, 0, 150)

function limpiarCoche(hitPlayer, matchingDimension)
    if hitPlayer ~= localPlayer then return end
    if not getPedOccupiedVehicle(hitPlayer) then return end

    triggerServerEvent("requestCleanVehicle", localPlayer)
end

addEventHandler("onClientMarkerHit", limpiaVeh_1, limpiarCoche)
addEventHandler("onClientMarkerHit", limpiaVeh_2, limpiarCoche)
addEventHandler("onClientMarkerHit", limpiaVeh_3, limpiarCoche)

addEvent("cleanVehicleClient", true)
addEventHandler("cleanVehicleClient", root, function(veh)
    if not isElement(veh) then return end

    outputChatBox("Su vehículo ha sido limpiado correctamente.", 0, 255, 0)

    if getElementModel(veh) == 416 then
        return
    end

    -- Un solo reintento si al arrancar el recurso el contexto D3D aún no estaba listo.
    tryCreateGrungeShader()
    if not isElement(grungeShader) then
        return
    end

    pcall(engineApplyShaderToWorldTexture, grungeShader, "vehiclegrunge256", veh)
end)
