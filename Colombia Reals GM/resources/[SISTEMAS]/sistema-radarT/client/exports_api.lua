--[[ API exportada — compatible con sqh_custom / sistema-radarT antiguo. ]]

local function parseOnOff(value)
    local t = type(value)
    if t == "boolean" then
        return value
    end
    if t == "number" then
        return value ~= 0
    end
    if t == "string" then
        local v = value:lower()
        if v == "on" or v == "1" or v == "true" or v == "show" or v == "si" or v == "yes" then
            return true
        end
        if v == "off" or v == "0" or v == "false" or v == "hide" or v == "no" then
            return false
        end
    end
    return nil
end

function changeMinimapVisualization(state)
    local parsed = parseOnOff(state)
    if parsed == nil then
        return false
    end
    -- Al restaurar el minimapa normal, limpiar overrides del F1 por si quedaron pegados
    if parsed and CRPRadar and CRPRadar.clearPanelOverrides then
        CRPRadar.clearPanelOverrides()
    end
    CRPRadarVisibility.setExportHidden(not parsed)
    return true
end

function setCustomRadarVisible(value)
    return changeMinimapVisualization(value)
end

function isCustomRadarVisible()
    return CRPRadar.isVisible() and CRPRadarVisibility.canRender()
end

function changeBigmapVisualization(state)
    local parsed = parseOnOff(state)
    if parsed == nil then
        return false
    end
    if parsed then
        CRPBigmap.setOpen(true)
    else
        CRPBigmap.setOpen(false)
    end
    return true
end

function setRadarRoute(points)
    CRPRadar.setRoute(points)
    return true
end

function clearRadarRoute()
    CRPRadar.clearRoute()
    CRPGPS.clear()
    return true
end

function createGPSRoute(player, x, y, z)
    if player ~= nil and player ~= localPlayer then
        return false
    end
    x, y, z = tonumber(x), tonumber(y), tonumber(z)
    if not x or not y then
        return false
    end
    return CRPGPS.setDestination(x, y, z or 0) and true or false
end

-- Nodo de carretera aleatorio dentro de un rectángulo y a más de minDist de (fromX, fromY).
-- Prefiere tramos rectos (2 vecinos). Devuelve x, y, z, rotZ (sentido de la vía) o false.
function getRandomRoadPoint(minX, minY, maxX, maxY, fromX, fromY, minDist)
    minX, minY, maxX, maxY = tonumber(minX), tonumber(minY), tonumber(maxX), tonumber(maxY)
    if not minX or not minY or not maxX or not maxY then
        return false
    end
    if not CRPGPS.ensureReady() or not CRPNodes.ready then
        return false
    end
    fromX, fromY = tonumber(fromX), tonumber(fromY)
    local minSq = (tonumber(minDist) or 0) ^ 2
    local straight, any = {}, {}
    for _, node in pairs(CRPNodes.byId) do
        local x, y = node.x, node.y
        if x >= minX and x <= maxX and y >= minY and y <= maxY and type(node.neighbours) == "table" then
            local far = true
            if fromX and fromY then
                local dx, dy = x - fromX, y - fromY
                far = dx * dx + dy * dy >= minSq
            end
            if far then
                local n = 0
                for _ in pairs(node.neighbours) do
                    n = n + 1
                end
                if n == 2 then
                    straight[#straight + 1] = node
                elseif n > 0 then
                    any[#any + 1] = node
                end
            end
        end
    end
    local pool = #straight > 0 and straight or any
    if #pool == 0 then
        return false
    end
    local node = pool[math.random(#pool)]
    local rot = 0
    for id in pairs(node.neighbours) do
        local nb = CRPNodes.get(id)
        if nb then
            rot = (-math.deg(math.atan2(nb.x - node.x, nb.y - node.y))) % 360
            break
        end
    end
    return node.x, node.y, node.z, rot
end

addEvent("sistema-radarT:setEnabled", true)
addEventHandler("sistema-radarT:setEnabled", root, function(state)
    changeMinimapVisualization(state)
end)

-- Alias del evento heredado del radar antiguo (sin guion).
addEvent("sistemaRadarT:setEnabled", true)
addEventHandler("sistemaRadarT:setEnabled", root, function(state)
    changeMinimapVisualization(state)
end)

addEvent("sistema-radarT:setMinimapVisible", true)
addEventHandler("sistema-radarT:setMinimapVisible", localPlayer, function(state)
    changeMinimapVisualization(state)
end)

addEvent("sistema-radarT:setBigmapVisible", true)
addEventHandler("sistema-radarT:setBigmapVisible", localPlayer, function(state)
    changeBigmapVisualization(state)
end)

-- Alias de eventos heredados (crp_radar).
addEvent("crp_radar:setDestination", true)
addEventHandler("crp_radar:setDestination", localPlayer, function(x, y, z)
    createGPSRoute(localPlayer, x, y, z)
end)

-- ============================================================
-- API de ajustes para paneles externos (ej. PanelAyuda / F1).
-- Permite leer y modificar la configuración del minimapa sin
-- abrir el panel propio del radar (/panelradar).
-- ============================================================

-- Devuelve una copia saneada de los ajustes actuales del jugador.
function getRadarUserSettings()
    if CRPUserSettings and CRPUserSettings.fromConfig then
        return CRPUserSettings.fromConfig()
    end
    return false
end

-- Aplica un conjunto completo de ajustes (con recarga de tema/calidad)
-- y programa el guardado por personaje. Para cambios discretos.
function applyRadarUserSettings(data)
    if type(data) ~= "table" or not CRPRadarSettings then
        return false
    end
    CRPRadarSettings.apply(data)
    CRPRadarSettings.onChanged()
    return true
end

-- Cambio en vivo de un valor numérico (sliders) sin recargar tema ni
-- guardar todavía; pensado para arrastrar de forma fluida.
function setRadarLiveValue(key, value)
    value = tonumber(value)
    if not value or not Config or not Config.radar or not Config.blips then
        return false
    end
    if key == "size" then
        Config.radar.size = CRPMath.clamp(value, 0.45, 1.0)
    elseif key == "blipMinimapSize" then
        Config.blips.minimapSize = math.floor(CRPMath.clamp(value, 10, 48) + 0.5)
    elseif key == "blipBigmapSize" then
        Config.blips.bigmapSize = math.floor(CRPMath.clamp(value, 16, 56) + 0.5)
    else
        return false
    end
    return true
end

-- Confirma (guarda) el estado actual; se llama al soltar un slider.
function saveRadarUserSettings()
    if CRPRadarSettings and CRPRadarSettings.onChanged then
        CRPRadarSettings.onChanged()
        return true
    end
    return false
end

-- Restablece a los valores por defecto y guarda.
function resetRadarUserSettings()
    if not (CRPUserSettings and CRPUserSettings.getDefaults) then
        return false
    end
    return applyRadarUserSettings(CRPUserSettings.getDefaults())
end

-- Preview embebido en paneles externos (F1). Pasar nil/false para limpiar.
function setRadarPanelPreview(x, y, w, h)
    if x == false or x == nil then
        if CRPRadar and CRPRadar.setPanelPreview then
            CRPRadar.setPanelPreview(nil)
        end
        return true
    end
    if not CRPRadar or not CRPRadar.setPanelPreview then
        return false
    end
    return CRPRadar.setPanelPreview(x, y, w, h)
end

-- Mostrar el radar en su ancla real (prueba de posición) aunque esté oculto por el panel.
function setRadarPositionTrial(enabled)
    if not CRPRadar or not CRPRadar.setForceScreenPreview then
        return false
    end
    return CRPRadar.setForceScreenPreview(enabled == true)
end

function clearRadarPanelOverrides()
    if CRPRadar and CRPRadar.clearPanelOverrides then
        CRPRadar.clearPanelOverrides()
    end
    return true
end

-- Cambia la posición en vivo sin guardar (para confirmar/cancelar en F1).
function setRadarPositionLive(pos)
    pos = tonumber(pos)
    if not pos or not Config or not Config.radar then
        return false
    end
    pos = math.floor(pos + 0.5)
    if pos < 1 or pos > 9 then
        return false
    end
    Config.radar.position = pos
    if CRPRadar and CRPRadar.syncRenderLoop then
        CRPRadar.syncRenderLoop()
    end
    return true
end
