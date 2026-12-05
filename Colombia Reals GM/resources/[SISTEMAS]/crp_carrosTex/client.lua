--[[
    Sistema-SkinVeh — cliente (optimizado)
    - Modelos Default se cargan 1 vez
    - Texturas DDS en cache compartido
    - 1 shader por vehiculo solo si esta streamed y tiene skin
    - StreamOut / Destroy limpian shaders (las texturas se reusan)
]]

local textureCache = {}   -- [path] = texture element
local vehicleState = {}   -- [vehicle] = { shader = el, skinId = n, path = s }
local modelsReady = false

local HUNTLEY_MODEL = 579
-- extra_clrs_1..38 = cajas de armas (crp_robo_fabrica); 39..63 = pacas de coca (fabricacion_web)
local PACA_FIRST, PACA_LAST = 39, 63

local function hideHuntleyExtras(vehicle)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
        return
    end
    local model = SkinVeh_getVehicleModel(vehicle) or getElementModel(vehicle)
    if tonumber(model) ~= HUNTLEY_MODEL and tonumber(getElementModel(vehicle)) ~= HUNTLEY_MODEL then
        return
    end
    if not isElementStreamedIn(vehicle) then
        return
    end

    local count = tonumber(getElementData(vehicle, "crp_robo_fabrica:cajas")) or 0
    if count < 0 then
        count = 0
    elseif count > 38 then
        count = 38
    end
    local carpaData = getElementData(vehicle, "crp_robo_fabrica:carpa")
    local carpa = carpaData == true or carpaData == 1 or carpaData == "true"
    local pacas = math.max(0, math.min(PACA_LAST - PACA_FIRST + 1, tonumber(getElementData(vehicle, "fabricacion:pacas")) or 0))
    local function visibleExtra(idx)
        if idx >= PACA_FIRST and idx <= PACA_LAST then
            return idx - PACA_FIRST + 1 <= pacas
        end
        return idx <= count
    end

    local components = getVehicleComponents(vehicle)
    if type(components) == "table" then
        for name in pairs(components) do
            if type(name) == "string" then
                local lower = name:lower()
                if lower == "extra_clrs_v1_1" then
                    setVehicleComponentVisible(vehicle, name, carpa)
                else
                    local idx = lower:match("^extra_clrs_(%d+)$")
                    if idx then
                        setVehicleComponentVisible(vehicle, name, visibleExtra(tonumber(idx)))
                    end
                end
            end
        end
    end

    for i = 1, PACA_LAST do
        setVehicleComponentVisible(vehicle, "extra_clrs_" .. i, visibleExtra(i))
    end
    setVehicleComponentVisible(vehicle, "extra_clrs_v1_1", carpa)
end

local function hideStreamedHuntleyExtras()
    local vehicles = getElementsByType("vehicle", root, true)
    for i = 1, #vehicles do
        hideHuntleyExtras(vehicles[i])
    end
end

addEvent("SkinVeh.forceRefresh", true)

local function destroyShaderOf(vehicle)
    local st = vehicleState[vehicle]
    if not st then return end
    if isElement(st.shader) then
        engineRemoveShaderFromWorldTexture(st.shader, "*", vehicle)
        destroyElement(st.shader)
    end
    vehicleState[vehicle] = nil
end

local function getCachedTexture(path)
    local tex = textureCache[path]
    if tex and isElement(tex) then
        return tex
    end
    if not fileExists(path) then
        return nil
    end
    -- PNG: formato nativo. DDS: dxt5 + clamp (menos VRAM churn)
    if path:lower():find("%.png$") then
        tex = dxCreateTexture(path, "argb", true, "clamp")
        if not tex then
            tex = dxCreateTexture(path)
        end
    else
        tex = dxCreateTexture(path, "dxt5", true, "clamp")
        if not tex then
            tex = dxCreateTexture(path)
        end
    end
    if tex then
        textureCache[path] = tex
    end
    return tex
end

local function applySkinToVehicle(vehicle, skinId)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then return end
    if not isElementStreamedIn(vehicle) then return end

    skinId = tonumber(skinId) or 0
    local model = SkinVeh_getVehicleModel(vehicle)

    if skinId <= 0 or not SkinVeh_hasModel(model) then
        destroyShaderOf(vehicle)
        return
    end

    local path = SkinVeh_getSkinFile(model, skinId)
    if not path then
        destroyShaderOf(vehicle)
        return
    end

    local st = vehicleState[vehicle]
    if st and st.skinId == skinId and st.path == path and isElement(st.shader) then
        return -- ya aplicado
    end

    destroyShaderOf(vehicle)

    local tex = getCachedTexture(path)
    if not tex then return end

    local shader = dxCreateShader("shader.fx", 1, 0, false, "vehicle")
    if not shader then return end

    dxSetShaderValue(shader, "gTexture", tex)

    local targets = SkinVeh_getTargets(model)
    for i = 1, #targets do
        engineApplyShaderToWorldTexture(shader, targets[i], vehicle)
    end

    vehicleState[vehicle] = { shader = shader, skinId = skinId, path = path }
end

local function loadDefaultModels()
    if modelsReady then return end
    for _, model in ipairs(SkinVeh_getModels()) do
        -- Custom newmodels (ej. 80024) viven en crp_vehicle_models; no reemplazar aquí.
        if model < 20000 then
            local txdPath = SKINVEH.MODEL_PATH .. model .. ".txd"
            local dffPath = SKINVEH.MODEL_PATH .. model .. ".dff"
            if fileExists(txdPath) then
                local txd = engineLoadTXD(txdPath, true)
                if txd then
                    engineImportTXD(txd, model)
                end
            end
            if fileExists(dffPath) then
                local dff = engineLoadDFF(dffPath)
                if dff then
                    engineReplaceModel(dff, model)
                end
            end
        end
    end
    modelsReady = true
end

local function refreshStreamedVehicles()
    local vehicles = getElementsByType("vehicle", root, true) -- solo streamed
    for i = 1, #vehicles do
        local veh = vehicles[i]
        if SkinVeh_hasModel(SkinVeh_getVehicleModel(veh)) then
            local skinId = tonumber(getElementData(veh, SKINVEH.DATA_KEY)) or 0
            applySkinToVehicle(veh, skinId)
        end
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    loadDefaultModels()
    setTimer(refreshStreamedVehicles, 300, 1)
    setTimer(hideStreamedHuntleyExtras, 400, 1)
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) ~= "vehicle" then return end
    hideHuntleyExtras(source)
    if not SkinVeh_hasModel(SkinVeh_getVehicleModel(source)) then return end
    local skinId = tonumber(getElementData(source, SKINVEH.DATA_KEY)) or 0
    if skinId > 0 then
        applySkinToVehicle(source, skinId)
    end
end)

setTimer(hideStreamedHuntleyExtras, 500, 0)

addEventHandler("onClientElementStreamOut", root, function()
    if getElementType(source) ~= "vehicle" then return end
    destroyShaderOf(source)
end)

addEventHandler("onClientElementDestroy", root, function()
    if getElementType(source) ~= "vehicle" then return end
    destroyShaderOf(source)
end)

addEventHandler("onClientElementDataChange", root, function(dataName)
    if dataName ~= SKINVEH.DATA_KEY and dataName ~= "crp_robo_fabrica:cajas" and dataName ~= "crp_robo_fabrica:carpa" and dataName ~= "fabricacion:pacas" then
        return
    end
    if getElementType(source) ~= "vehicle" then return end
    if dataName == "crp_robo_fabrica:cajas" or dataName == "crp_robo_fabrica:carpa" or dataName == "fabricacion:pacas" then
        hideHuntleyExtras(source)
        return
    end
    if not isElementStreamedIn(source) then return end
    if not SkinVeh_hasModel(SkinVeh_getVehicleModel(source)) then return end
    applySkinToVehicle(source, getElementData(source, dataName))
end)

addEventHandler("SkinVeh.forceRefresh", root, function()
    if getElementType(source) ~= "vehicle" then return end
    if not isElementStreamedIn(source) then return end
    if not SkinVeh_hasModel(SkinVeh_getVehicleModel(source)) then return end

    local st = vehicleState[source]
    if st then
        destroyShaderOf(source)
    end

    applySkinToVehicle(source, getElementData(source, SKINVEH.DATA_KEY))
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    for veh in pairs(vehicleState) do
        destroyShaderOf(veh)
    end
    for path, tex in pairs(textureCache) do
        if isElement(tex) then
            destroyElement(tex)
        end
        textureCache[path] = nil
    end
end)
