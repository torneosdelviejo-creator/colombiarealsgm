--[[
  Refuerzo de colisión para puertapd (51011).
  Solo actúa si newmodels_red está en ejecución (evita errores de export).
]]

local resName = getResourceName(getThisResource())
local CUSTOM_COL_FIX = {
    [51011] = { col = "assets/col/puertapd.col", baseModel = 1337 },
    [51015] = { col = "assets/col/maceta.col", baseModel = 1337 },
    [51016] = { col = "assets/col/maceta.col", baseModel = 1337 },
}

local colElementCache = {}
local appliedAllocatedModels = {}
local streamHandlerAttached = false

local function isNewmodelsRunning()
    local r = getResourceFromName("newmodels_red")
    return r and getResourceState(r) == "running"
end

local function getElementCustomModelSafe(element)
    if not isNewmodelsRunning() then
        return nil
    end
    local ok, customId = pcall(function()
        return exports.newmodels_red:getElementCustomModel(element)
    end)
    if ok then
        return tonumber(customId)
    end
    return nil
end

local function colPathFor(rel)
    return ":" .. resName .. "/" .. tostring(rel or "")
end

local function getColElement(rel, baseModel)
    local key = tostring(rel) .. "|" .. tostring(baseModel or 0)
    if colElementCache[key] and isElement(colElementCache[key]) then
        return colElementCache[key]
    end
    local path = colPathFor(rel)
    if not fileExists(path) then
        return nil
    end
    local col = engineLoadCOL(path, tonumber(baseModel) or 0)
    if not col then
        col = engineLoadCOL(path)
    end
    if col then
        colElementCache[key] = col
    end
    return col
end

local function applyColFixToModel(allocatedModel, fixDef)
    allocatedModel = tonumber(allocatedModel)
    if not allocatedModel or not fixDef then
        return false
    end
    if appliedAllocatedModels[allocatedModel] then
        return true
    end
    local colElem = getColElement(fixDef.col, fixDef.baseModel)
    if not colElem then
        return false
    end
    if engineReplaceCOL(colElem, allocatedModel) then
        appliedAllocatedModels[allocatedModel] = true
        return true
    end
    return false
end

local function tryFixElementCollision(element)
    if not isNewmodelsRunning() then
        return
    end
    if not isElement(element) or getElementType(element) ~= "object" then
        return
    end
    local customId = getElementCustomModelSafe(element)
    local fixDef = customId and CUSTOM_COL_FIX[customId]
    if not fixDef then
        return
    end
    applyColFixToModel(getElementModel(element), fixDef)
end

local function scanWorldObjects()
    if not isNewmodelsRunning() then
        return
    end
    for _, obj in ipairs(getElementsByType("object", root, true)) do
        tryFixElementCollision(obj)
    end
end

local function requestPreloadCustomModels()
    if not isNewmodelsRunning() then
        return
    end
    local preload = {}
    for customId in pairs(CUSTOM_COL_FIX) do
        preload[#preload + 1] = customId
    end
    if #preload == 0 then
        return
    end
    pcall(function()
        triggerEvent("newmodels_red:preDownloadNewModels", localPlayer, preload)
    end)
end

local function attachStreamHandler()
    if streamHandlerAttached then
        return
    end
    streamHandlerAttached = true
    addEventHandler("onClientElementStreamIn", root, function()
        tryFixElementCollision(source)
    end)
end

local function onNewmodelsReady()
    attachStreamHandler()
    requestPreloadCustomModels()
    setTimer(scanWorldObjects, 1200, 1)
end

addEventHandler("onClientResourceStart", root, function(startedRes)
    if getResourceName(startedRes) == "newmodels_red" then
        onNewmodelsReady()
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    if isNewmodelsRunning() then
        onNewmodelsReady()
    end
end)
