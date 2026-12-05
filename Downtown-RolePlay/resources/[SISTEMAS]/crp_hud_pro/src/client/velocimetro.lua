--[[
  Velocímetro V2 — integrado en crp_hud_pro
  Escala uniforme, anclado abajo-derecha, adaptable a resolución
]]

local CFG = {
    refW = 1920,
    refH = 1080,
    sizeMult = 0.72,
    marginRight = 16,
    marginBottom = 10,
    designLeft = 1500,
    designTop = 852,
    designRight = 1911,
    designBottom = 1045,
}

local ASSET = "assets/velocimetro/"

local sx, sy = guiGetScreenSize()
local scale = 1
local baseX, baseY = 0, 0
local fuenteVelocidad, fuenteUnidad, fuenteCombustible
local texturaRect, texturaRect1, texturaCinturon, texturaLuces, texturaLlave, texturaFuel, texturaLine
local renderActivo = false
local resourcesReady = false
local resCheckTimer = nil

local function hudAllowsSpeedo()
    if type(isHudAvanzadoShowing) == "function" then
        return isHudAvanzadoShowing()
    end
    if type(getHudAvanzadoVisible) == "function" and not getHudAvanzadoVisible() then
        return false
    end
    return true
end

local function rebuildMetrics()
    sx, sy = guiGetScreenSize()
    local uniform = math.min(sx / CFG.refW, sy / CFG.refH) * CFG.sizeMult
    scale = math.max(0.48, math.min(1.05, uniform))

    local designW = CFG.designRight - CFG.designLeft
    local designH = CFG.designBottom - CFG.designTop
    local marginR = CFG.marginRight * (sy / CFG.refH)
    local marginB = CFG.marginBottom * (sy / CFG.refH)

    baseX = sx - marginR - designW * scale
    baseY = sy - marginB - designH * scale
end

local function px(designX)
    return baseX + (designX - CFG.designLeft) * scale
end

local function py(designY)
    return baseY + (designY - CFG.designTop) * scale
end

local function ps(designSize)
    return designSize * scale
end

local function fontSize(designSize)
    return math.max(9, math.floor(designSize * scale + 0.5))
end

local function crearFuentes()
    fuenteVelocidad = dxCreateFont(ASSET .. "fonts/black.ttf", fontSize(36)) or "default-bold"
    fuenteUnidad = dxCreateFont(ASSET .. "fonts/medium.ttf", fontSize(15)) or "default-bold"
    fuenteCombustible = dxCreateFont(ASSET .. "fonts/medium.ttf", fontSize(11)) or "default-bold"
end

local function destruirFuentes()
    if isElement(fuenteVelocidad) then destroyElement(fuenteVelocidad) end
    if isElement(fuenteUnidad) then destroyElement(fuenteUnidad) end
    if isElement(fuenteCombustible) then destroyElement(fuenteCombustible) end
    fuenteVelocidad, fuenteUnidad, fuenteCombustible = nil, nil, nil
end

local function crearTexturas()
    texturaRect = dxCreateTexture(ASSET .. "interfaz/bb_rect.png", "dxt5")
    texturaRect1 = dxCreateTexture(ASSET .. "interfaz/bb_rect1.png", "dxt5")
    texturaCinturon = dxCreateTexture(ASSET .. "interfaz/cinturon.png", "dxt5")
    texturaLuces = dxCreateTexture(ASSET .. "interfaz/luces.png", "dxt5")
    texturaLlave = dxCreateTexture(ASSET .. "interfaz/cerrado.png", "dxt5")
    texturaFuel = dxCreateTexture(ASSET .. "interfaz/fuel.png", "dxt5")
    texturaLine = dxCreateTexture(ASSET .. "interfaz/bb_line.png", "dxt5")
end

local function destruirTexturas()
    if isElement(texturaRect) then destroyElement(texturaRect) end
    if isElement(texturaRect1) then destroyElement(texturaRect1) end
    if isElement(texturaCinturon) then destroyElement(texturaCinturon) end
    if isElement(texturaLuces) then destroyElement(texturaLuces) end
    if isElement(texturaLlave) then destroyElement(texturaLlave) end
    if isElement(texturaFuel) then destroyElement(texturaFuel) end
    if isElement(texturaLine) then destroyElement(texturaLine) end
    texturaRect, texturaRect1, texturaCinturon, texturaLuces = nil, nil, nil, nil
    texturaLlave, texturaFuel, texturaLine = nil, nil, nil
end

local function obtenerVelocidadVehiculo(vehiculo)
    if not isElement(vehiculo) then
        return 0
    end
    local vx, vy, vz = getElementVelocity(vehiculo)
    return (vx ^ 2 + vy ^ 2 + vz ^ 2) ^ 0.5 * 180
end

local function obtenerColorPorcentaje(porcentaje)
    if porcentaje < 15 then
        return tocolor(231, 76, 60, 255)
    elseif porcentaje < 45 then
        return tocolor(230, 126, 34, 255)
    elseif porcentaje < 65 then
        return tocolor(241, 196, 15, 255)
    end
    return tocolor(255, 255, 255, 255)
end

local COL_SPEEDO_BG = tocolor(15, 15, 15, 200)
local COL_SPEEDO_ON = tocolor(255, 0, 0, 255)
local COL_SPEEDO_OFF = tocolor(255, 255, 255, 255)
local COL_SPEEDO_KMH = tocolor(255, 255, 255, 200)
local COL_SPEEDO_KM = tocolor(200, 200, 200, 255)
local COL_SPEEDO_LINE_EMPTY = tocolor(255, 255, 255, 100)
local COL_SPEEDO_LINE_FUEL = tocolor(255, 0, 0, 200)

local vehData = { fuel = 100, km = 0, oil = 100, cinto = false, tick = 0 }
local VEH_DATA_MS = 200

local function obtenerEstadoCinturon()
    return getElementData(localPlayer, "Cinto") == true
        or getElementData(localPlayer, "player.cinturon") == true
end

local function refreshVehData(vehiculo)
    local now = getTickCount()
    if now - vehData.tick < VEH_DATA_MS then
        return
    end
    vehData.tick = now
    vehData.cinto = obtenerEstadoCinturon()
    vehData.fuel = math.max(0, math.min(100, math.floor(tonumber(getElementData(vehiculo, "fuel")) or 100)))
    vehData.km = math.floor(tonumber(getElementData(vehiculo, "km")) or 0)
    vehData.oil = math.max(0, math.min(100, math.floor(tonumber(getElementData(vehiculo, "oil_level")) or 100)))
end

local function dibujarVelocimetro()
    if not resourcesReady then
        return
    end
    if not hudAllowsSpeedo() then
        return
    end
    if not isPedInVehicle(localPlayer) then
        return
    end
    local vehiculo = getPedOccupiedVehicle(localPlayer)
    if not isElement(vehiculo) then
        return
    end

    local motorEncendido = getVehicleEngineState(vehiculo)
    refreshVehData(vehiculo)
    local cinturonPuesto = vehData.cinto
    local lucesEncendidas = getVehicleOverrideLights(vehiculo) == 2

    local colorIconoCinturon = cinturonPuesto and COL_SPEEDO_ON or COL_SPEEDO_OFF
    local colorIconoLuces = lucesEncendidas and COL_SPEEDO_ON or COL_SPEEDO_OFF
    local colorIconoLlave = motorEncendido and COL_SPEEDO_ON or COL_SPEEDO_OFF

    dxDrawImage(px(1755), py(853), ps(71), ps(65), texturaRect, 0, 0, 0, COL_SPEEDO_BG)
    dxDrawImage(px(1836), py(853), ps(71), ps(65), texturaRect, 0, 0, 0, COL_SPEEDO_BG)
    dxDrawImage(px(1755), py(918), ps(152), ps(65), texturaRect1, 0, 0, 0, COL_SPEEDO_BG)

    dxDrawImage(px(1772), py(865), ps(37), ps(37), texturaCinturon, 0, 0, 0, colorIconoCinturon)
    dxDrawImage(px(1854), py(866), ps(37), ps(37), texturaLuces, 0, 0, 0, colorIconoLuces)
    dxDrawImage(px(1813), py(931), ps(37), ps(37), texturaLlave, 0, 0, 0, colorIconoLlave)

    dxDrawImage(px(1869), py(985), ps(42), ps(42), texturaFuel, 0, 0, 0, COL_SPEEDO_OFF)

    local velocidadVal = math.floor(obtenerVelocidadVehiculo(vehiculo))
    local textoVelocidad = string.format("%03d", velocidadVal)

    dxDrawText(
        textoVelocidad,
        px(1651), py(852), px(1651 + 83), py(852 + 77),
        COL_SPEEDO_OFF, 1, fuenteVelocidad, "center", "center"
    )
    dxDrawText(
        "km/h",
        px(1684), py(937), px(1684 + 63), py(937 + 29),
        COL_SPEEDO_KMH, 1, fuenteUnidad, "center", "center"
    )

    local combustible = vehData.fuel

    local lineasRojas = math.ceil(combustible / 10)
    local limiteVacias = 10 - lineasRojas
    for i = 1, 10 do
        local xLinea = 1847 - (10 - i) * 16
        local colorLinea = (i <= limiteVacias) and COL_SPEEDO_LINE_EMPTY or COL_SPEEDO_LINE_FUEL
        dxDrawImage(px(xLinea), py(988), ps(10), ps(39), texturaLine, 0, 0, 0, colorLinea)
    end

    dxDrawText(
        combustible .. "%",
        px(1860), py(1030), px(1860 + 60), py(1030 + 15),
        COL_SPEEDO_OFF, 1, fuenteCombustible, "center", "top"
    )

    local kilometraje = vehData.km
    dxDrawText(
        "Kilometraje: " .. kilometraje .. " km",
        px(1500), py(988), px(1686), py(988 + 15),
        COL_SPEEDO_KM, 1, fuenteCombustible, "right", "center"
    )

    local aceite = vehData.oil
    dxDrawText(
        "Aceite: " .. aceite .. "%",
        px(1500), py(1008), px(1686), py(1008 + 15),
        obtenerColorPorcentaje(aceite), 1, fuenteCombustible, "right", "center"
    )
end

local function setSpeedoRender(active)
    active = active and true or false
    if active == renderActivo then
        return
    end
    if active then
        addEventHandler("onClientRender", root, dibujarVelocimetro, false, "low-4")
        renderActivo = true
    else
        removeEventHandler("onClientRender", root, dibujarVelocimetro)
        renderActivo = false
    end
end

local function syncSpeedoRender()
    local want = resourcesReady and isPedInVehicle(localPlayer)
    setSpeedoRender(want)
end

local function onResolutionChanged()
    rebuildMetrics()
    destruirFuentes()
    crearFuentes()
end

function iniciarVelocimetro()
    if resourcesReady then
        return true
    end
    rebuildMetrics()
    crearFuentes()
    crearTexturas()
    resourcesReady = true
    addEventHandler("onClientRestore", root, onResolutionChanged)
    syncSpeedoRender()
    if not isTimer(resCheckTimer) then
        resCheckTimer = setTimer(function()
            local nsx, nsy = guiGetScreenSize()
            if nsx ~= sx or nsy ~= sy then
                onResolutionChanged()
            end
        end, 1500, 0)
    end
    return true
end

function detenerVelocimetro()
    setSpeedoRender(false)
    resourcesReady = false
    destruirFuentes()
    destruirTexturas()
    removeEventHandler("onClientRestore", root, onResolutionChanged)
    if isTimer(resCheckTimer) then
        killTimer(resCheckTimer)
    end
    resCheckTimer = nil
    return true
end

function getVelocimetroRect()
    rebuildMetrics()
    local designW = CFG.designRight - CFG.designLeft
    local designH = CFG.designBottom - CFG.designTop
    return baseX, baseY, designW * scale, designH * scale
end

--- Borde derecho dinámico del dock inferior:
--- en vehículo = izquierda del kilometraje; a pie = margen derecho de pantalla.
--- Devuelve rightEdge, dockBottom, speedoActive
local function getRightDock()
    rebuildMetrics()
    local marginR = CFG.marginRight * (sy / CFG.refH)
    local marginB = CFG.marginBottom * (sy / CFG.refH)
    -- Pegado al borde inferior (más que el margen del cluster del speedo)
    local dockBottom = sy - math.max(2, marginB * 0.35)
    local speedoActive = isPedInVehicle(localPlayer) == true
    local rightEdge = speedoActive and px(1500) or (sx - marginR)
    return rightEdge, dockBottom, speedoActive
end

function isVelocimetroActive()
    return isPedInVehicle(localPlayer) == true
end

--- Ancla para el Phone: izquierda del speedo (en vehículo) o pegado a la derecha (a pie).
function getVelocimetroPhoneSlot(phoneW, phoneH, gap)
    phoneW = tonumber(phoneW) or 200
    phoneH = tonumber(phoneH) or 360
    gap = tonumber(gap) or (12 * (sy / CFG.refH))

    local rightEdge, dockBottom = getRightDock()

    local x = rightEdge - gap - phoneW
    local y = dockBottom - phoneH

    if x < 8 then
        x = 8
    end
    if y < 8 then
        y = 8
    end
    if (y + phoneH) > (sy - 2) then
        y = sy - phoneH - 2
    end
    if (x + phoneW) > (sx - 8) then
        x = sx - phoneW - 8
    end

    return x, y, rightEdge, dockBottom
end

--- Ancla para el radio /frecuencia (misma lógica dinámica del Phone).
--- Si phoneW > 0, queda a la izquierda del hueco del Phone.
function getVelocimetroRadioSlot(radioW, radioH, gap, phoneW, phoneH, phoneGap)
    radioW = tonumber(radioW) or 180
    radioH = tonumber(radioH) or 340
    gap = tonumber(gap) or (4 * (sy / CFG.refH))
    phoneW = tonumber(phoneW) or 0
    phoneH = tonumber(phoneH) or 0
    phoneGap = tonumber(phoneGap) or gap

    local rightEdge, dockBottom = getRightDock()
    if phoneW > 0 then
        rightEdge = rightEdge - phoneGap - phoneW
    end

    local x = rightEdge - gap - radioW
    local y = dockBottom - radioH

    if x < 8 then
        x = 8
    end
    if y < 8 then
        y = 8
    end
    if (y + radioH) > (sy + 24) then
        -- permitir un poco de overflow inferior (padding del PNG)
        y = sy - radioH + 24
    end
    if (x + radioW) > (sx - 8) then
        x = sx - radioW - 8
    end

    return x, y, rightEdge, dockBottom
end

addEventHandler("onClientResourceStart", resourceRoot, iniciarVelocimetro)
addEventHandler("onClientResourceStop", resourceRoot, detenerVelocimetro)

addEventHandler("onClientPlayerVehicleEnter", localPlayer, function()
    syncSpeedoRender()
end)

addEventHandler("onClientPlayerVehicleExit", localPlayer, function()
    syncSpeedoRender()
end)
