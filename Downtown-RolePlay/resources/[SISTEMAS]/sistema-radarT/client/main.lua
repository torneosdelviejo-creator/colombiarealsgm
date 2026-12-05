local function onResourceStart()
    CRPRender.init()
    CRPRadar.init()
    CRPBigmap.init()
    CRPRadarVisibility.init()
    CRPRadarZones.init()
    CRPRadarSettings.init()
    if CRPBlips.init then
        CRPBlips.init()
    end
    CRPRadar.syncRenderLoop()

    -- Cargar el mapa un frame después para no saturar VRAM al iniciar.
    setTimer(function()
        CRPRender.loadMapDeferred()
    end, 200, 1)

    -- outputChatBox("[sistema-radarT] Minimapa activo. F11 mapa · /panelradar ajustes · /radar opciones.", 129, 179, 255)
end

local function onResourceStop()
    CRPRadar.syncRenderLoop(false)
    CRPRadarPanel.destroy()
    CRPRadarSettings.destroy()
    CRPBigmap.destroy()
    CRPGPS.destroy()
    CRPRadar.destroy()
    CRPRender.destroy()
end

addEventHandler("onClientResourceStart", resourceRoot, onResourceStart)
addEventHandler("onClientResourceStop", resourceRoot, onResourceStop)

addEventHandler("onClientRestore", root, function(didClearRenderTargets)
    if didClearRenderTargets == false then
        return
    end
    if CRPRadar then
        CRPRadar.windowFocused = true
    end
    if CRPRadar.scheduleDeviceRestore then
        CRPRadar.scheduleDeviceRestore()
    end
end)

local function setTheme(theme)
    if not Config.map.themes[theme] then
        return false
    end
    Config.map.theme = theme
    CRPRender.reloadTheme()
    return true
end

addCommandHandler("radar", function(_, action, value, value2)
    if action == "off" then
        changeMinimapVisualization("off")
        outputChatBox("[sistema-radarT] Minimapa oculto.", 200, 200, 200)
    elseif action == "on" then
        changeMinimapVisualization("on")
        outputChatBox("[sistema-radarT] Minimapa visible.", 200, 200, 200)
    elseif action == "cuadrado" then
        Config.radar.format = "square"
        CRPRadarSettings.onChanged()
        outputChatBox("[crp_radar] Formato cuadrado.", 200, 200, 200)
    elseif action == "circulo" then
        Config.radar.format = "circle"
        CRPRadarSettings.onChanged()
        outputChatBox("[crp_radar] Formato circular.", 200, 200, 200)
    elseif action == "octagono" then
        Config.radar.format = "octagon"
        CRPRadarSettings.onChanged()
        outputChatBox("[crp_radar] Formato octagonal.", 200, 200, 200)
    elseif action == "tema" then
        if setTheme(value) then
            CRPRadarSettings.onChanged()
            outputChatBox("[crp_radar] Tema: " .. value, 200, 200, 200)
        else
            outputChatBox("[crp_radar] Tema no disponible.", 200, 200, 200)
        end
    elseif action == "zoom" then
        local z = tonumber(value)
        if z then
            Config.radar.viewUnits = CRPMath.clamp(z, 300, 3000)
            outputChatBox("[crp_radar] Unidades visibles: " .. Config.radar.viewUnits .. " (menor = más zoom)", 200, 200, 200)
        else
            outputChatBox("[crp_radar] Uso: /radar zoom <unidades> (ej. 850)", 200, 200, 200)
        end
    elseif action == "3d" then
        local p = Config.radar.perspective
        if value == "off" then
            p.enabled = false
            outputChatBox("[crp_radar] Perspectiva 3D desactivada.", 200, 200, 200)
        elseif value == "on" then
            p.enabled = true
            outputChatBox("[crp_radar] Perspectiva 3D activada.", 200, 200, 200)
        else
            p.enabled = not p.enabled
            outputChatBox("[crp_radar] Perspectiva 3D: " .. (p.enabled and "ON" or "OFF"), 200, 200, 200)
        end
        CRPRadarSettings.onChanged()
        CRPRadar.syncRenderLoop()
    elseif action == "persp" or action == "tilt" then
        local t = tonumber(value)
        if t then
            Config.radar.perspective.intensity = CRPMath.clamp(t, 0, 1)
            outputChatBox("[crp_radar] Intensidad perspectiva: " .. Config.radar.perspective.intensity, 200, 200, 200)
        else
            outputChatBox("[crp_radar] Uso: /radar persp <0-1> (ej. 0.4)", 200, 200, 200)
        end
    elseif action == "zoom3d" then
        local z = tonumber(value)
        if z then
            Config.radar.perspective.zoom = CRPMath.clamp(z, 4, 30)
            outputChatBox("[crp_radar] Zoom perspectiva: " .. Config.radar.perspective.zoom, 200, 200, 200)
        else
            outputChatBox("[crp_radar] Uso: /radar zoom3d <4-30> (mayor = más zoom)", 200, 200, 200)
        end
    elseif action == "calib" then
        local cx, cy = tonumber(value), tonumber(value2)
        if cx and cy then
            Config.radar.perspective.mapCalibrateX = CRPMath.clamp(cx, -0.1, 0.1)
            Config.radar.perspective.mapCalibrateY = CRPMath.clamp(cy, -0.1, 0.1)
            outputChatBox(("[crp_radar] Calibración X:%.4f Y:%.4f"):format(cx, cy), 200, 200, 200)
        else
            outputChatBox("[crp_radar] Uso: /radar calib <x> <y>", 200, 200, 200)
        end
    elseif action == "gps" then
        CRPGPS.setDestination(2495, -1687, 13)
        outputChatBox("[crp_radar] Ruta GPS de prueba hacia LS (2495, -1687).", 200, 200, 200)
    elseif action == "limpiar" then
        CRPGPS.clear()
        clearRadarRoute()
        outputChatBox("[crp_radar] Ruta eliminada.", 200, 200, 200)
    end
end)

-- El panel de ajustes del minimapa ahora se maneja desde PanelAyuda (F1).
-- Se elimina el comando /panelradar; CRPRadarPanel queda disponible solo
-- internamente (applyAll / destroy) y para los exports get/set.

addCommandHandler("gps", function(_, x, y, z)
    x, y, z = tonumber(x), tonumber(y), tonumber(z)
    if not x or not y then
        outputChatBox("[sistema-radarT] Uso: /gps <x> <y> [z]", 200, 200, 200)
        return
    end
    if CRPGPS.setDestination(x, y, z or 0) then
        outputChatBox(("[sistema-radarT] Ruta calculada hacia %.0f, %.0f."):format(x, y), 129, 179, 255)
    else
        outputChatBox("[sistema-radarT] No se pudo calcular la ruta.", 255, 120, 120)
    end
end)
