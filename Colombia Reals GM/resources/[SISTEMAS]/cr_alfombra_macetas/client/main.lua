--[[ Revela macetas/plantas (modelo 1337 → 51005/51000/51001/51002) tras cargar newmodels_red ]]

local watching = {}

local function baseModelId()
    return tonumber(Config.PlantWeedBaseModelId) or 1337
end

local function macetaModelId()
    return tonumber(Config.MacetaCustomModelId) or 51005
end

local function getStageModelId(stage)
    stage = tonumber(stage) or 1
    local stages = Config.PlantGrowthStages or {}
    if stages[stage] and stages[stage].modelId then
        return tonumber(stages[stage].modelId)
    end
    if stage == 1 then
        return tonumber(Config.PlantCustomModelId) or 51000
    end
    return tonumber(Config.PlantCustomModelId) or 51000
end

local function getCustomModelId(obj)
    if exports.newmodels_red then
        local ok, id = pcall(function()
            return exports.newmodels_red:getElementCustomModel(obj)
        end)
        if ok and tonumber(id) then
            return tonumber(id)
        end
        ok, id = pcall(function()
            return exports.newmodels_red:getElementModel(obj)
        end)
        if ok and tonumber(id) then
            return tonumber(id)
        end
    end
    return tonumber(getElementModel(obj))
end

local function isPlantObject(obj)
    return isElement(obj) and getElementData(obj, "cr_maceta:isPlant") == true
end

local function isMacetaObject(obj)
    if not isElement(obj) or getElementType(obj) ~= "object" or isPlantObject(obj) then
        return false
    end
    if getElementData(obj, "cr_alfombra:slot") then
        return true
    end
    local token = getElementData(obj, "crp_objetos:modelToken")
    if token and tostring(token):lower() == "maceta" then
        return true
    end
    if getElementData(obj, "crp_target:profile") == (Config.MacetaTargetProfile or "maceta") then
        return true
    end
    return getCustomModelId(obj) == macetaModelId()
end

local function isRevealTarget(obj)
    return isPlantObject(obj) or isMacetaObject(obj)
end

local function expectedModelId(obj)
    if isPlantObject(obj) then
        local stage = tonumber(getElementData(obj, "cr_maceta:plantStage")) or 1
        return getStageModelId(stage)
    end
    if isMacetaObject(obj) then
        return macetaModelId()
    end
    return nil
end

local function stopWatching(obj)
    watching[obj] = nil
end

local function revealObject(obj)
    if not isElement(obj) then
        return
    end
    stopWatching(obj)
    setElementAlpha(obj, 255)
    setElementCollisionsEnabled(obj, true)
end

local function beginReveal(obj)
    if not isElement(obj) or watching[obj] or not isRevealTarget(obj) then
        return
    end

    local expected = expectedModelId(obj)
    local current = getCustomModelId(obj)
    if expected and current == expected then
        revealObject(obj)
        return
    end

    if not expected and getElementModel(obj) ~= baseModelId() then
        revealObject(obj)
        return
    end

    setElementAlpha(obj, 0)
    local deadline = getTickCount() + (tonumber(Config.ModelRevealTimeoutMs) or 8000)
    watching[obj] = true

    local function tick()
        if not isElement(obj) then
            stopWatching(obj)
            return
        end

        local exp = expectedModelId(obj)
        local cur = getCustomModelId(obj)
        if (exp and cur == exp) or getTickCount() >= deadline then
            revealObject(obj)
            return
        end

        setTimer(tick, tonumber(Config.ModelRevealPollMs) or 50, 1)
    end

    tick()
end

local function revealPlantsOnMaceta(maceta)
    if not isElement(maceta) then
        return
    end
    local attached = getAttachedElements(maceta)
    if type(attached) ~= "table" then
        return
    end
    for _, child in ipairs(attached) do
        if isPlantObject(child) then
            stopWatching(child)
            beginReveal(child)
        end
    end
end

local function preloadModels()
    local ids = { macetaModelId() }
    local stages = Config.PlantGrowthStages or {}
    for _, stage in ipairs(stages) do
        if stage.modelId then
            ids[#ids + 1] = tonumber(stage.modelId)
        end
    end
    setTimer(function()
        triggerEvent("newmodels_red:preDownloadNewModels", localPlayer, ids)
    end, 300, 1)
end

local function scanExisting()
    for _, obj in ipairs(getElementsByType("object", root, true)) do
        if isRevealTarget(obj) then
            beginReveal(obj)
        end
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    preloadModels()
    scanExisting()
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) ~= "object" then
        return
    end
    if isRevealTarget(source) then
        beginReveal(source)
        return
    end
    if isMacetaObject(source) and getElementData(source, "cr_maceta:hasPlant") then
        setTimer(function(pot)
            revealPlantsOnMaceta(pot)
        end, 200, 1, source)
    end
end)

addEventHandler("onClientElementDataChange", root, function(dataName)
    if getElementType(source) ~= "object" then
        return
    end
    if (dataName == "cr_maceta:isPlant" or dataName == "cr_maceta:plantStage") and isPlantObject(source) then
        stopWatching(source)
        beginReveal(source)
        return
    end
    if dataName == "cr_maceta:hasPlant" and getElementData(source, "cr_maceta:hasPlant") then
        revealPlantsOnMaceta(source)
        return
    end
    if dataName == "cr_maceta:needsWater" or dataName == "cr_maceta:plantStage" then
        if isMacetaObject(source) then
            revealPlantsOnMaceta(source)
        end
    end
    if dataName == "cr_alfombra:slot" or dataName == "cr_alfombra:parent" then
        if isMacetaObject(source) then
            beginReveal(source)
        end
    end
end)

addEvent("cr_alfombra_macetas:plantSpawned", true)
addEventHandler("cr_alfombra_macetas:plantSpawned", root, function(plant, maceta)
    if isElement(plant) then
        stopWatching(plant)
        beginReveal(plant)
    end
    if isElement(maceta) then
        revealPlantsOnMaceta(maceta)
    end
end)

addEvent("cr_alfombra_macetas:plantStageChanged", true)
addEventHandler("cr_alfombra_macetas:plantStageChanged", root, function(plant, maceta, stage)
    if isElement(plant) then
        setElementData(plant, "cr_maceta:plantStage", tonumber(stage) or 1)
        stopWatching(plant)
        beginReveal(plant)
    end
    if isElement(maceta) then
        revealPlantsOnMaceta(maceta)
    end
end)

addEventHandler("onClientElementDestroy", root, function()
    stopWatching(source)
end)

addEvent("cr_alfombra_macetas:slotCleared", true)
addEventHandler("cr_alfombra_macetas:slotCleared", root, function(alfombra, slotIndex)
    if not isElement(alfombra) then
        return
    end
    slotIndex = tonumber(slotIndex)
    if not slotIndex then
        return
    end

    for _, obj in ipairs(getElementsByType("object", root, true)) do
        if isElement(obj) and tonumber(getElementData(obj, "cr_alfombra:slot")) == slotIndex then
            local parent = getElementAttachedTo(obj)
            if not isElement(parent) then
                parent = getElementData(obj, "cr_alfombra:parent")
            end
            if parent == alfombra then
                stopWatching(obj)
                setElementAlpha(obj, 0)
                setElementCollisionsEnabled(obj, false)
            end
        end
    end
end)
