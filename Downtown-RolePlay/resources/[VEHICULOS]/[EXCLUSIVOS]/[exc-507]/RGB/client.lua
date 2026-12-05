-------------------------------------------------
-- SISTEMA DE SHADER SINCRONIZADO (CLIENT SIDE)
-- SOLO MODO MANUAL
-------------------------------------------------
local STROBO_FX = "strobo.fx"
local EYE_PNG = "eye.png"
local TARGET_TEXTURE = "ojoglass"  -- Textura objetivo para el shader
local localShaders = {}

-- 🔒 CONFIGURACIÓN: Modelos de vehículos permitidos
local ALLOWED_VEHICLE_MODELS = {
    [507] = true, ---gwa mansory
    [546] = true,  -- Cybertruck
    -- Puedes agregar más modelos aquí:
    -- [411] = true,  -- Infernus
    -- [415] = true,  -- Cheetah
}

-- Helper: verificar si el vehículo puede usar neón
local function canVehicleUseNeon(vehicle)
    if not isElement(vehicle) then return false end
    local modelID = getElementModel(vehicle)
    return ALLOWED_VEHICLE_MODELS[modelID] == true
end

-- Helper: aplicar color manual normalizado al shader del vehículo (robusto)
local function applyManualColorToVehicle(veh, r, g, b)
    if not isElement(veh) then return false end
    local data = localShaders[veh]
    if not data or not isElement(data.shader) then
        -- No hay shader aplicado todavía para ese vehículo
        return false
    end

    -- Aceptar números o strings; si faltan, usar 1 por defecto
    r = tonumber(r) or 1
    g = tonumber(g) or 1
    b = tonumber(b) or 1

    -- Si vienen en formato 0..255, normalizar a 0..1
    if r > 1 or g > 1 or b > 1 then
        r, g, b = r / 255, g / 255, b / 255
    end

    -- Enviar siempre como argumentos numéricos
    pcall(dxSetShaderValue, data.shader, "gManualColor", r, g, b)
    pcall(dxSetShaderValue, data.shader, "gMode", 1)  -- Modo Manual fijo
    pcall(dxSetShaderValue, data.shader, "gMultiplier", 20.0)

    return true
end


local function createAndApplyShaderForVehicle(vehicle, r, g, b)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
        -- outputDebugString("[Neon] createAndApplyShaderForVehicle: vehículo inválido", 1)
        return false
    end

    -- si ya hay shader solo actualizamos color
    if localShaders[vehicle] and isElement(localShaders[vehicle].shader) then
        local sh = localShaders[vehicle].shader
        dxSetShaderValue(sh, "gManualColor", r/255, g/255, b/255)
        dxSetShaderValue(sh, "gMode", 1)  -- Siempre modo Manual
        dxSetShaderValue(sh, "gMultiplier", 20.0)
        localShaders[vehicle].color = { r = r, g = g, b = b }
        -- outputDebugString(string.format("[Neon] Actualizado shader existente en veh %s -> RGB(%d,%d,%d)", tostring(vehicle), r, g, b), 3)
        return true
    end

    -- crear shader
    local sh, err = dxCreateShader(STROBO_FX)
    if not sh then
        -- outputDebugString("[Neon] Error al crear shader: " .. tostring(err or "nil"), 1)
        return false
    end

    -- Configurar shader en modo Manual
    dxSetShaderValue(sh, "gManualColor", r/255, g/255, b/255)
    dxSetShaderValue(sh, "gMultiplier", 20.0)
    dxSetShaderValue(sh, "gMode", 1)  -- Modo Manual fijo
    pcall(dxSetShaderValue, sh, "speed", 2.0)
    pcall(dxSetShaderValue, sh, "gTime", getTickCount()/1000)

    -- Intentar aplicar el shader a múltiples texturas conocidas
    local texturesToApply = {
        "ojoglass",   -- cristal / parabrisas
        "light",      -- luces del vehículo
        "_5",         -- variación común de materiales en algunos autos
    }

    local applied = false
    for _, texName in ipairs(texturesToApply) do
        local ok, res = pcall(engineApplyShaderToWorldTexture, sh, "*" .. texName .. "*", vehicle)
        if ok and res then
            -- outputDebugString("[Neon] Shader aplicado correctamente a patrón *" .. texName .. "*", 3)
            applied = true
        else
            -- outputDebugString("[Neon] No se pudo aplicar shader al patrón *" .. texName .. "*", 2)
        end
    end

    -- Si no se logró aplicar a ninguna textura, usar fallback (modo debug)
    if not applied then
        local ok, res = pcall(engineApplyShaderToWorldTexture, sh, "*", vehicle)
        if ok and res then
            -- outputDebugString("[Neon] Shader aplicado a todas las texturas del vehículo (modo fallback)", 2)
            applied = true
        else
            -- outputDebugString("[Neon] No se pudo aplicar shader a ninguna textura", 1)
            destroyElement(sh)
            return false
        end
    end

    -- almacenar referencia
    localShaders[vehicle] = { shader = sh, color = { r = r, g = g, b = b } }

    -- inicializa gTime para evitar frames sin animación
    pcall(dxSetShaderValue, sh, "gTime", getTickCount() / 1000)

    -- outputDebugString(string.format("[Neon] Shader creado y aplicado. Veh:%s RGB(%d,%d,%d)", tostring(vehicle), r, g, b), 3)
    return true
end

local function removeShaderFromVehicleLocal(vehicle)
    if not isElement(vehicle) then 
        -- outputDebugString("[Neon] Error: No se puede eliminar shader de un vehículo no válido", 1)
        return 
    end
    
    local data = localShaders[vehicle]
    if data then
        -- outputDebugString("[Neon] Eliminando shader del vehículo", 3)
        
        -- Detener cualquier shader que esté en ejecución
        if isElement(data.shader) then
            -- Intentar eliminar el shader de todas las texturas
            engineRemoveShaderFromWorldTexture(data.shader, "*", vehicle)
            destroyElement(data.shader)
        end
        
        -- Limpiar la referencia
        localShaders[vehicle] = nil
        return true
    end
    
    return false
end

addEventHandler("onClientElementDestroy", root, function()
    if getElementType(source) == "vehicle" and localShaders[source] then
        removeShaderFromVehicleLocal(source)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    for veh, _ in pairs(localShaders) do
        removeShaderFromVehicleLocal(veh)
    end
end)

addEvent("neon:applyColorToVehicle", true)
addEventHandler("neon:applyColorToVehicle", root, function(vehicle, r, g, b)
    createAndApplyShaderForVehicle(vehicle, r, g, b)
end)

addEvent("neon:removeColorFromVehicle", true)
addEventHandler("neon:removeColorFromVehicle", root, function(vehicle)
    removeShaderFromVehicleLocal(vehicle)
end)

-- CLIENT: Crear shader al iniciar el recurso y función para dibujar rectángulos redondeados

local roundedShader = nil

-- Helper: descompone un color entero (ARGB) en r,g,b,a (0-255)
local function getColorComponents(color)
    color = tonumber(color) or 0
    local a = math.floor(color / 16777216) % 256
    local r = math.floor(color / 65536) % 256
    local g = math.floor(color / 256) % 256
    local b = math.floor(color) % 256
    return r, g, b, a
end

-- Crear shader cuando arranca el recurso
addEventHandler("onClientResourceStart", resourceRoot, function()
    roundedShader = dxCreateShader("rounded.fx")
    if not roundedShader then
        -- outputDebugString("[NeonPanel] No se pudo crear rounded.fx", 2)
    end
end)

-- Limpiar al detener recurso (opcional pero recomendable)
addEventHandler("onClientResourceStop", resourceRoot, function()
    if roundedShader and isElement(roundedShader) then
        destroyElement(roundedShader)
        roundedShader = nil
    end
end)

-- Función segura que usa shader si existe, si no hace fallback a dxDrawRectangle
function dxDrawRoundedRectangle(x, y, width, height, color, radius)
    if not roundedShader or not isElement(roundedShader) then
        -- fallback
        dxDrawRectangle(x, y, width, height, color, true)
        return
    end

    local r, g, b, a = getColorComponents(color)
    -- pasar colores normalizados [0..1] al shader
    dxSetShaderValue(roundedShader, "sColor", { r/255, g/255, b/255, a/255 })
    dxSetShaderValue(roundedShader, "sSize", { width, height })
    dxSetShaderValue(roundedShader, "sRadius", radius or 8)

    dxDrawImage(x, y, width, height, roundedShader, 0, 0, 0, tocolor(255,255,255,255), true)
end


local PANEL_WIDTH, PANEL_HEIGHT = 220, 418
local PANEL_TITLE = "Neon Panel"
local ACCENT_COLOR = tocolor(233, 30, 99, 220)
local BG_COLOR = tocolor(33, 33, 33, 255)
local BORDER_COLOR = tocolor(233, 30, 99, 180)
local BORDER_WIDTH = 2
local PANEL_RADIUS = 10
local ON_COLOR = tocolor(76, 175, 80, 220)
local OFF_COLOR = tocolor(200, 60, 60, 220)
local HUE_OFFSET = -90

-- Variables de estado del panel
local panelVisible = false
-- Modo arcoíris (misma lógica que ColombiaReals: obtenerColorCicloRGB en colombia_rgb.lua)
local rgbCycleMode = false
local currentColor = { r = 255, g = 0, b = 0 }
local currentHSV = { h = 0, s = 1, v = 1 }
local panelX, panelY = 0, 0
local isOn = false
local setNeonLiveRender -- idle-zero: attach onClientRender solo con neón ON

-- Sincroniza el color con el servidor (debe ir despues de local isOn)
local lastNeonSyncTick = 0
local NEON_SYNC_INTERVAL_MS = 180

local function syncNeonColorToServer(r, g, b, force)
    if not isOn then return end
    local veh = getPedOccupiedVehicle(localPlayer)
    if not veh or not canVehicleUseNeon(veh) then return end
    local t = getTickCount()
    if not force and (t - lastNeonSyncTick) < NEON_SYNC_INTERVAL_MS then
        return
    end
    lastNeonSyncTick = t
    r = math.max(0, math.min(255, r))
    g = math.max(0, math.min(255, g))
    b = math.max(0, math.min(255, b))
    triggerServerEvent("neon:updateColor", localPlayer, r, g, b)
end

-- Variables de interacción
local isDraggingPanel = false
local isDraggingSlider = nil
local dragOffsetX, dragOffsetY = 0, 0

local fontRegular, fontMedium
local colorWheelTexture, wheelTexW, wheelTexH
local selectorAngle, selectorRadius

local areas = {
    titleBar = {}, rgbToggle = {}, wheel = {}, sliderR = {}, sliderG = {}, sliderB = {},
    btnOnOff = {}
}

-- Utilidades
local function isCursorInRect(mx,my,x,y,w,h)
    return mx>=x and mx<=x+w and my>=y and my<=y+h
end

local function RGBtoHSV(r, g, b)
    r, g, b = r/255, g/255, b/255
    local maxc = math.max(r,g,b)
    local minc = math.min(r,g,b)
    local h, s, v = 0, 0, maxc
    local d = maxc - minc
    if maxc ~= 0 then s = d/maxc else return {h=0,s=0,v=0} end
    if d == 0 then h = 0
    elseif maxc == r then h = 60 * (((g-b)/d) % 6)
    elseif maxc == g then h = 60 * (((b-r)/d) + 2)
    else h = 60 * (((r-g)/d) + 4) end
    if h < 0 then h = h + 360 end
    return { h = h, s = s, v = v }
end

local function HSVtoRGB(h, s, v)
    local i = math.floor((h/60))
    local f = (h/60) - i
    local p = v*(1-s)
    local q = v*(1-f*s)
    local t = v*(1-(1-f)*s)
    local r,g,b
    i = i % 6
    if i == 0 then r,g,b=v,t,p
    elseif i == 1 then r,g,b=q,v,p
    elseif i == 2 then r,g,b=p,v,t
    elseif i == 3 then r,g,b=p,q,v
    elseif i == 4 then r,g,b=t,p,v
    else r,g,b=v,p,q end
    return { r = math.floor(r*255), g = math.floor(g*255), b = math.floor(b*255) }
end

-- Funciones del panel
function updateColorFromWheel(mouseX, mouseY)
    rgbCycleMode = false
    if not areas.wheel or not areas.wheel.w then return end
    local a = areas.wheel
    local centerX, centerY = a.x + a.w / 2, a.y + a.h / 2
    local maxRadius = a.w / 2
    local relX, relY = mouseX - centerX, mouseY - centerY
    local dist = math.sqrt(relX ^ 2 + relY ^ 2)
    if dist <= maxRadius then
        local s = math.min(1, dist / maxRadius)

        -- Ángulo para el cálculo del color (invertido para coincidir con la textura)
        local angleRad = math.atan2(-relY, -relX)
        local h = math.deg(angleRad)
        if h < 0 then h = h + 360 end
        h = (h + HUE_OFFSET) % 360
        local v = 1
        local newColor = HSVtoRGB(h, s, v)

        currentColor.r, currentColor.g, currentColor.b = newColor.r, newColor.g, newColor.b
        local hsv = RGBtoHSV(currentColor.r, currentColor.g, currentColor.b)
        currentHSV.h, currentHSV.s, currentHSV.v = hsv.h, hsv.s, hsv.v

        -- Ángulo para el selector visual (sin invertir, sigue al mouse)
        selectorAngle = math.atan2(-relY, relX)
        selectorRadius = s * maxRadius

        -- Actualizar shader en tiempo real si está activo
        if isOn then
            local veh = getPedOccupiedVehicle(localPlayer)
            if veh then
                applyManualColorToVehicle(veh, currentColor.r, currentColor.g, currentColor.b)
                syncNeonColorToServer(currentColor.r, currentColor.g, currentColor.b, false)
            end
        end
    end
end

function updateColorFromSlider(mouseX, sliderType)
    rgbCycleMode = false
    local a = (sliderType=="R" and areas.sliderR) or (sliderType=="G" and areas.sliderG) or areas.sliderB
    if not a then return end
    local percent = (mouseX - a.x) / a.w
    local value = math.floor(math.max(0, math.min(1, percent)) * 255)
    if sliderType=="R" then currentColor.r = value
    elseif sliderType=="G" then currentColor.g = value
    else currentColor.b = value
    end
    local hsv = RGBtoHSV(currentColor.r, currentColor.g, currentColor.b)
    currentHSV.h, currentHSV.s, currentHSV.v = hsv.h, hsv.s, hsv.v
    if areas and areas.wheel and areas.wheel.w then
        local maxRadius = areas.wheel.w / 2
        local angleRad = math.rad((hsv.h * 360) - HUE_OFFSET)
        selectorAngle = angleRad
        selectorRadius = hsv.s * maxRadius
    end
    
    -- Actualizar shader en tiempo real si está activo
    if isOn then
        local veh = getPedOccupiedVehicle(localPlayer)
        if veh and localShaders[veh] and isElement(localShaders[veh].shader) then
            local sh = localShaders[veh].shader
            -- MTA: gManualColor como 3 floats, no tabla (evita que el shader deje de pintar)
            pcall(dxSetShaderValue, sh, "gManualColor", currentColor.r / 255, currentColor.g / 255, currentColor.b / 255)
            pcall(dxSetShaderValue, sh, "gMode", 1)
            pcall(dxSetShaderValue, sh, "gMultiplier", 20.0)
            syncNeonColorToServer(currentColor.r, currentColor.g, currentColor.b, false)
        end
    end
end

local function handleMouseClick(button, state, absX, absY)
    if not panelVisible or button ~= "left" then return end

    if state == "down" then
        if isCursorInRect(absX, absY, areas.titleBar.x, areas.titleBar.y, areas.titleBar.w, areas.titleBar.h) then
            isDraggingPanel = true
            local screenW, screenH = guiGetScreenSize()
            local cX, cY = getCursorPosition()
            if cX and cY then
                dragOffsetX = cX * screenW - panelX
                dragOffsetY = cY * screenH - panelY
            end

        elseif areas.rgbToggle and isCursorInRect(absX, absY, areas.rgbToggle.x, areas.rgbToggle.y, areas.rgbToggle.w, areas.rgbToggle.h) then
            rgbCycleMode = not rgbCycleMode

        elseif areas.wheel and isCursorInRect(absX, absY, areas.wheel.x, areas.wheel.y, areas.wheel.w, areas.wheel.h) then
            isDraggingSlider = "wheel"
            updateColorFromWheel(absX, absY)

        else
            for _, s in pairs({areas.sliderR, areas.sliderG, areas.sliderB}) do
                if isCursorInRect(absX, absY, s.x, s.y, s.w, s.h) then
                    isDraggingSlider = s.type
                    updateColorFromSlider(absX, s.type)
                    return
                end
            end

            if isCursorInRect(absX, absY, areas.btnOnOff.x, areas.btnOnOff.y, areas.btnOnOff.w, areas.btnOnOff.h) then
                local veh = getPedOccupiedVehicle(localPlayer)
                
                -- 🔒 Validar que sea un modelo permitido
                if not veh then
                    outputChatBox("❌ Debes estar en un vehículo para usar el neón.", 255, 100, 100)
                    return
                end
                
                if not canVehicleUseNeon(veh) then
                    local modelID = getElementModel(veh)
                    outputChatBox("❌ Este vehículo (modelo "..modelID..") no soporta sistema de neón.", 255, 100, 100)
                    return
                end
                
                -- Si pasa la validación, toggle del estado
                isOn = not isOn
                if veh then
                    if isOn then
                        outputChatBox("Neon encendido. Todos los jugadores cercanos veran el color (ajusta con la rueda o R/G/B).", 100, 255, 150)
                        if createAndApplyShaderForVehicle(veh, currentColor.r, currentColor.g, currentColor.b) then
                            syncNeonColorToServer(currentColor.r, currentColor.g, currentColor.b, true)
                            setNeonLiveRender(true)
                        else
                            isOn = not isOn
                            outputChatBox("Error: no se pudo aplicar el efecto en este vehiculo.", 255, 80, 80)
                        end
                    else
                        outputChatBox("Neon apagado.", 255, 180, 120)
                        setNeonLiveRender(false)
                        if removeShaderFromVehicleLocal(veh) then
                            triggerServerEvent("neon:clearColor", localPlayer, veh)
                        end
                    end
                end
            end
        end
    elseif state == "up" then
        isDraggingPanel = false
        isDraggingSlider = nil
    end
end


local function drawWheelSelector(wheelX, wheelY, wheelSize)
    local centerX = wheelX + wheelSize / 2
    local centerY = wheelY + wheelSize / 2
    local maxRadius = wheelSize / 2
    local angle = selectorAngle
    local radius = selectorRadius
    if not angle or not radius then
        local hAdj = (currentHSV.h - HUE_OFFSET) % 360
        angle = math.rad(hAdj)
        radius = (currentHSV.s or 0) * maxRadius
    end
    local markerX = centerX + math.cos(angle) * radius
    local markerY = centerY - math.sin(angle) * radius
    local size = 8
    local half = size / 2
    dxDrawRectangle(markerX - half - 1, markerY - half - 1, size + 2, size + 2, tocolor(0, 0, 0, 220), true)
    dxDrawRectangle(markerX - half, markerY - half, size, size, tocolor(255, 255, 255, 230), true)
end

local function drawPanel()
    if not panelVisible then return end

    local screenW, screenH = guiGetScreenSize()

    if isDraggingPanel then
        local cX, cY = getCursorPosition()
        if cX and cY then
            panelX = cX*screenW - dragOffsetX
            panelY = cY*screenH - dragOffsetY
            panelX = math.max(0, math.min(screenW - PANEL_WIDTH, panelX))
            panelY = math.max(0, math.min(screenH - PANEL_HEIGHT, panelY))
        end
    elseif isDraggingSlider then
        local cX, cY = getCursorPosition()
        if cX and cY then
            local mouseX, mouseY = cX*screenW, cY*screenH
            if isDraggingSlider == "wheel" then
                updateColorFromWheel(mouseX, mouseY)
            else
                updateColorFromSlider(mouseX, isDraggingSlider)
            end
        end
    end

    -- Dibuja borde y fondo (usa shader si está disponible, si no fallback)
    dxDrawRoundedRectangle(panelX, panelY, PANEL_WIDTH, PANEL_HEIGHT, BORDER_COLOR, PANEL_RADIUS)
    dxDrawRoundedRectangle(panelX + BORDER_WIDTH, panelY + BORDER_WIDTH, PANEL_WIDTH - BORDER_WIDTH*2, PANEL_HEIGHT - BORDER_WIDTH*2, BG_COLOR, PANEL_RADIUS-1)
    areas.titleBar = { x = panelX, y = panelY, w = PANEL_WIDTH, h = 40 }

    dxDrawText(PANEL_TITLE, panelX + 16, panelY + 10, panelX + PANEL_WIDTH, panelY + 34, ACCENT_COLOR, 1, fontMedium or "default-bold", "left", "center", false, false, true)

    -- Toggle "Modo RGB" (ColombiaReals: ciclo continuo)
    local rgbRowY = panelY + 44
    dxDrawText("Modo RGB", panelX + 16, rgbRowY, panelX + PANEL_WIDTH - 58, rgbRowY + 24, tocolor(200, 200, 200, 255), 1, fontRegular or "default", "left", "center", false, false, true)
    local tgx = panelX + PANEL_WIDTH - 54
    dxDrawRoundedRectangle(tgx, rgbRowY + 1, 44, 22, tocolor(35, 35, 35, 240), 6)
    if rgbCycleMode then
        dxDrawRoundedRectangle(tgx + 24, rgbRowY + 4, 16, 16, tocolor(0, 220, 100, 255), 4)
    else
        dxDrawRoundedRectangle(tgx + 4, rgbRowY + 4, 16, 16, tocolor(200, 60, 60, 255), 4)
    end
    areas.rgbToggle = { x = tgx, y = rgbRowY, w = 44, h = 24 }

    local wheelSize = 128
    local wheelX = panelX + (PANEL_WIDTH - wheelSize)/2
    local wheelY = panelY + 90
    -- Dibuja la rueda SOLO si existe
    if colorWheelTexture and isElement(colorWheelTexture) then
        dxDrawImage(wheelX, wheelY, wheelSize, wheelSize, colorWheelTexture, 0, 0, 0, tocolor(255,255,255,255), true)
    else
        -- Si no hay textura, dibuja un placeholder circular (opcional)
        dxDrawRectangle(wheelX, wheelY, wheelSize, wheelSize, tocolor(60,60,60,200), true)
        dxDrawText("No wheel", wheelX, wheelY + wheelSize/2 - 8, wheelX + wheelSize, wheelY + wheelSize/2 + 8, tocolor(200,200,200), 1, fontRegular or "default", "center", "center", false, false, true)
    end
    areas.wheel = { x = wheelX, y = wheelY, w = wheelSize, h = wheelSize }
    drawWheelSelector(wheelX, wheelY, wheelSize)

    local sliderX = panelX + 70
    local sliderW, sliderH = PANEL_WIDTH - 85, 18
    local trackH, thumbSize = 6, 10

    local rY = panelY + 232
    local rPercent = currentColor.r/255
    dxDrawText("Rojo", panelX + 15, rY, panelX + 60, rY + sliderH, tocolor(200,200,200), 1, fontRegular or "default", "left", "center", false, false, true)
    local rTrackY = rY + (sliderH - trackH)/2
    dxDrawRoundedRectangle(sliderX, rTrackY, sliderW, trackH, tocolor(35,35,35,230), trackH/2)
    local rThumbX = sliderX + (sliderW - thumbSize) * rPercent
    local rThumbY = rY + (sliderH - thumbSize)/2
    dxDrawRoundedRectangle(rThumbX, rThumbY, thumbSize, thumbSize, ACCENT_COLOR, thumbSize/2)
    areas.sliderR = { x = sliderX, y = rY, w = sliderW, h = sliderH, type = "R" }

    local gY = panelY + 264
    local gPercent = currentColor.g/255
    dxDrawText("Verde", panelX + 15, gY, panelX + 60, gY + sliderH, tocolor(200,200,200), 1, fontRegular or "default", "left", "center", false, false, true)
    local gTrackY = gY + (sliderH - trackH)/2
    dxDrawRoundedRectangle(sliderX, gTrackY, sliderW, trackH, tocolor(35,35,35,230), trackH/2)
    local gThumbX = sliderX + (sliderW - thumbSize) * gPercent
    local gThumbY = gY + (sliderH - thumbSize)/2
    dxDrawRoundedRectangle(gThumbX, gThumbY, thumbSize, thumbSize, ACCENT_COLOR, thumbSize/2)
    areas.sliderG = { x = sliderX, y = gY, w = sliderW, h = sliderH, type = "G" }

    local bY = panelY + 296
    local bPercent = currentColor.b/255
    dxDrawText("Azul", panelX + 15, bY, panelX + 60, bY + sliderH, tocolor(200,200,200), 1, fontRegular or "default", "left", "center", false, false, true)
    local bTrackY = bY + (sliderH - trackH)/2
    dxDrawRoundedRectangle(sliderX, bTrackY, sliderW, trackH, tocolor(35,35,35,230), trackH/2)
    local bThumbX = sliderX + (sliderW - thumbSize) * bPercent
    local bThumbY = bY + (sliderH - thumbSize)/2
    dxDrawRoundedRectangle(bThumbX, bThumbY, thumbSize, thumbSize, ACCENT_COLOR, thumbSize/2)
    areas.sliderB = { x = sliderX, y = bY, w = sliderW, h = sliderH, type = "B" }

    local btnW, btnH = PANEL_WIDTH - 30, 30
    local btnX = panelX + 15
    local btnOnY = panelY + 333
    local btnColor = isOn and ON_COLOR or OFF_COLOR
    dxDrawRoundedRectangle(btnX, btnOnY, btnW, btnH, btnColor, 8)
    local onLabel = isOn and "ON" or "OFF"
    dxDrawText(onLabel, btnX, btnOnY, btnX + btnW, btnOnY + btnH, tocolor(255,255,255), 1, fontMedium or "default-bold", "center", "center", false, false, true)
    areas.btnOnOff = { x = btnX, y = btnOnY, w = btnW, h = btnH }
end

local function togglePanel()
    -- 🔒 RESTRICCIÓN: Solo modelos permitidos pueden usar el panel
    local veh = getPedOccupiedVehicle(localPlayer)
    if not veh then
        outputChatBox("Debes estar en un vehículo para abrir el panel de neón.", 255, 100, 100)
        return
    end
    
    if not canVehicleUseNeon(veh) then
        local modelID = getElementModel(veh)
        outputChatBox("Este vehículo (modelo "..modelID..") no tiene sistema de neón compatible.", 255, 100, 100)
        outputChatBox("Solo ciertos modelos pueden usar este sistema.", 200, 200, 200)
        return
    end
    
    -- Si pasa la validación, toggle del panel
    panelVisible = not panelVisible
    if panelVisible then
        addEventHandler("onClientRender", root, drawPanel)
        addEventHandler("onClientClick", root, handleMouseClick)
        showCursor(true)
    else
        removeEventHandler("onClientRender", root, drawPanel)
        removeEventHandler("onClientClick", root, handleMouseClick)
        showCursor(false)
        isDraggingPanel = false
        isDraggingSlider = nil
        selectorAngle, selectorRadius = nil, nil
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    fontRegular = dxCreateFont("Roboto-Regular.ttf", 11) or "default"
    fontMedium  = dxCreateFont("Roboto-Medium.ttf", 13) or "default-bold"

    colorWheelTexture = dxCreateTexture("colorwheel.png")
    if not colorWheelTexture or not isElement(colorWheelTexture) then
        -- outputDebugString("[NeonPanel] colorwheel.png NO cargada o no encontrada. Se mostrará un placeholder.", 3)
        colorWheelTexture = nil
    else
        wheelTexW, wheelTexH = dxGetMaterialSize(colorWheelTexture)
    end

    -- outputDebugString("[NeonPanel] Panel cargado correctamente.", 3)

    local screenW, screenH = guiGetScreenSize()
    panelX = screenW - PANEL_WIDTH - 100
    panelY = (screenH - PANEL_HEIGHT) / 2
    addCommandHandler("lvip",togglePanel)
    
    -- 🆕 Solicitar sincronización de neones al servidor
    setTimer(function()
        triggerServerEvent("neon:requestSync", localPlayer)
        -- outputDebugString("[NeonPanel] Solicitando sincronización de neones al servidor...", 3)
    end, 1000, 1)
    
    -- Comando para probar el shader
    addCommandHandler("neonxxxx", function()
        local vehicle = getPedOccupiedVehicle(localPlayer)
        if not vehicle then
            outputChatBox("Debes estar en un vehículo para usar este comando.", 255, 0, 0)
            return
        end
        
        -- 🔒 Validar modelo permitido
        if not canVehicleUseNeon(vehicle) then
            local modelID = getElementModel(vehicle)
            outputChatBox("Este vehículo (modelo "..modelID..") no soporta neón.", 255, 100, 100)
            return
        end
        
        -- Verificar si el vehículo ya tiene el shader
        if localShaders[vehicle] and isElement(localShaders[vehicle].shader) then
            outputChatBox("El shader ya está activado en este vehículo.", 255, 255, 0)
            return
        end
        
        -- Usar un color de neón azul brillante por defecto
        local r, g, b = 0, 200, 255
        
        -- Mensaje de depuración
        -- outputDebugString("[Neon] Aplicando shader de prueba al vehículo", 3)
        -- outputDebugString("[Neon] Textura objetivo: "..TARGET_TEXTURE, 3)
        
        -- Aplicar el shader directamente
        if createAndApplyShaderForVehicle(vehicle, r, g, b) then
            outputChatBox("✅ Shader de neón aplicado correctamente (Azul brillante)", 0, 255, 0)
            outputChatBox("ℹ️ Usa /noneon para desactivar el efecto.", 200, 200, 200)
        else
            outputChatBox("❌ No se pudo aplicar el shader de neón.", 255, 0, 0)
            outputChatBox("⚠️ Asegúrate de que el vehículo tenga la textura '"..TARGET_TEXTURE.."'", 255, 255, 0)
        end
    end)

    -- Comando para desactivar el shader
    addCommandHandler("noneon", function()
        local vehicle = getPedOccupiedVehicle(localPlayer)
        if not vehicle then
            outputChatBox("❌ Debes estar en un vehículo para usar este comando.", 255, 0, 0)
            return
        end
        
        if removeShaderFromVehicleLocal(vehicle) then
            isOn = false
            setNeonLiveRender(false)
            outputChatBox("✅ Shader de neón desactivado correctamente.", 0, 255, 0)
        else
            outputChatBox("⚠️ No hay shader de neón activo en este vehículo.", 255, 255, 0)
        end
    end)
end)

-- Actualización de shader en tiempo real (solo attach con neón ON — idle-zero)
local neonLiveRenderAttached = false

local function updateNeonShaderLive()
    if not isOn then
        if neonLiveRenderAttached then
            removeEventHandler("onClientRender", root, updateNeonShaderLive)
            neonLiveRenderAttached = false
        end
        return
    end

    local veh = getPedOccupiedVehicle(localPlayer)
    if not veh then return end

    local data = localShaders[veh]
    if not data or not isElement(data.shader) then return end

    local sh = data.shader

    pcall(dxSetShaderValue, sh, "gMode", 1)
    pcall(dxSetShaderValue, sh, "gMultiplier", 20.0)
    pcall(dxSetShaderValue, sh, "gTime", getTickCount() / 1000)

    local r, g, b = currentColor.r, currentColor.g, currentColor.b
    if rgbCycleMode then
        r, g, b = obtenerColorCicloRGB()
    end

    pcall(dxSetShaderValue, sh, "gManualColor", r / 255, g / 255, b / 255)
    if rgbCycleMode then
        syncNeonColorToServer(r, g, b, false)
    end
end

local function setNeonLiveRender_impl(want)
    want = not not want
    if want and not neonLiveRenderAttached then
        addEventHandler("onClientRender", root, updateNeonShaderLive)
        neonLiveRenderAttached = true
    elseif not want and neonLiveRenderAttached then
        removeEventHandler("onClientRender", root, updateNeonShaderLive)
        neonLiveRenderAttached = false
    end
end
setNeonLiveRender = setNeonLiveRender_impl

addEventHandler("onClientResourceStop", resourceRoot, function()
    setNeonLiveRender(false)
    removeEventHandler("onClientRender", root, drawPanel)
    removeEventHandler("onClientClick", root, handleMouseClick)
    showCursor(false)
end)

-- Comando de prueba manual
addCommandHandler("strobo_test_manual", function()
    local veh = getPedOccupiedVehicle(localPlayer)
    if not veh then 
        outputChatBox("❌ Entra a un vehículo primero.") 
        return 
    end
    
    -- 🔒 Validar modelo permitido
    if not canVehicleUseNeon(veh) then
        local modelID = getElementModel(veh)
        outputChatBox("❌ Este vehículo (modelo "..modelID..") no soporta neón.", 255, 100, 100)
        return
    end
    
    if not localShaders[veh] then
        createAndApplyShaderForVehicle(veh, 255, 0, 0)
    end
    isOn = true
    setNeonLiveRender(true)
    currentColor = { r = 255, g = 0, b = 0 } -- rojo
    -- fuerza actualización inmediata
    local sh = localShaders[veh].shader
    pcall(dxSetShaderValue, sh, "gMode", 1)
    pcall(dxSetShaderValue, sh, "gManualColor", 1, 0, 0)
    pcall(dxSetShaderValue, sh, "gMultiplier", 20.0)
    outputChatBox("✅ Forzando modo MANUAL (rojo).", 0, 255, 0)
end)