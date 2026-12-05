--[[
  Garaje premium: noche local para que se enciendan luces del DFF (2DFX / night vertex).
  tiempo + sz_sky fuerzan día Colombia; aquí se pisa el reloj y se pide preset night.
]]

local active = false
local activeCfg = nil
local savedTimeH, savedTimeM
local savedMinuteDuration
local skyPreviewOn = false
local renderHooked = false

local function getCfgList()
    local mcfg = InteriorsModelsCfg
    if not mcfg or type(mcfg.list) ~= "table" then
        return nil
    end
    return mcfg.list
end

local function getLightingCfg(modelKey)
    local list = getCfgList()
    if not list then
        return nil
    end
    local key = tostring(modelKey or ""):lower()
    for _, row in ipairs(list) do
        if tostring(row.key or ""):lower() == key and type(row.lighting) == "table" then
            if row.lighting.enabled == false then
                return nil
            end
            return row.lighting, row
        end
    end
    return nil
end

local function callSky(fnName, a, b, c)
    local res = getResourceFromName("sz_sky")
    if not res or getResourceState(res) ~= "running" then
        return false
    end
    local ok, result = pcall(function()
        return exports.sz_sky[fnName](a, b, c)
    end)
    return ok and result ~= false
end

local function applyClock(cfg)
    local hour = tonumber(cfg.timeHour)
    if hour == nil then
        hour = 0
    end
    local minute = tonumber(cfg.timeMinute) or 0
    setTime(hour, minute)
    if cfg.freezeTime ~= false then
        setMinuteDuration(2147483647)
    end
end

local function restoreEnvironment()
    if not active then
        return
    end
    if renderHooked then
        removeEventHandler("onClientPreRender", root, applyClockActive)
        renderHooked = false
    end
    if skyPreviewOn then
        callSky("SzSky_PreviewAuto")
        skyPreviewOn = false
    end
    if savedTimeH ~= nil and savedTimeM ~= nil then
        setTime(savedTimeH, savedTimeM)
    end
    if savedMinuteDuration ~= nil then
        setMinuteDuration(savedMinuteDuration)
    else
        setMinuteDuration(1000)
    end
    savedTimeH, savedTimeM, savedMinuteDuration = nil, nil, nil
    active = false
    activeCfg = nil
end

function applyClockActive()
    if activeCfg then
        applyClock(activeCfg)
    end
end

local function startNight(cfg)
    if not active then
        savedTimeH, savedTimeM = getTime()
        if type(getMinuteDuration) == "function" then
            savedMinuteDuration = getMinuteDuration()
        else
            savedMinuteDuration = 1000
        end
        active = true
    end
    activeCfg = cfg
    applyClock(cfg)

    local period = tostring(cfg.skyPeriod or "night")
    if callSky("SzSky_Preview", period) then
        skyPreviewOn = true
    end

    if not renderHooked then
        addEventHandler("onClientPreRender", root, applyClockActive, true, "high")
        renderHooked = true
    end
end

local function findCfgHere()
    local dim = getElementDimension(localPlayer)
    local int = getElementInterior(localPlayer)
    if dim == 0 then
        return nil
    end

    local objs = getElementsByType("object", root, true)
    for i = 1, #objs do
        local obj = objs[i]
        if getElementDimension(obj) == dim and getElementInterior(obj) == int then
            local key = getElementData(obj, "interiorCustomModel")
            if type(key) == "string" and key ~= "" then
                local cfg = getLightingCfg(key)
                if cfg then
                    return cfg
                end
            end
        end
    end

    -- Fallback por coords (si el objeto aún no streamea)
    local px, py, pz = getElementPosition(localPlayer)
    local list = getCfgList()
    if not list then
        return nil
    end
    for _, row in ipairs(list) do
        local cfg = row.lighting
        if type(cfg) == "table" and cfg.enabled ~= false then
            local matchInt = tonumber(cfg.matchInterior)
            if matchInt and matchInt == int then
                local mx, my, mz = tonumber(cfg.matchX), tonumber(cfg.matchY), tonumber(cfg.matchZ)
                local radius = tonumber(cfg.matchRadius) or 80
                if mx and my and mz and getDistanceBetweenPoints3D(px, py, pz, mx, my, mz) <= radius then
                    return cfg
                end
            end
        end
    end
    return nil
end

local function refreshLighting()
    local cfg = findCfgHere()
    if not cfg then
        restoreEnvironment()
        return
    end
    startNight(cfg)
end

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "object" and getElementData(source, "interiorCustomModel") then
        refreshLighting()
    end
end)

addEventHandler("onClientElementDimensionChange", localPlayer, refreshLighting)
addEventHandler("onClientElementInteriorChange", localPlayer, refreshLighting)

addEventHandler("onClientResourceStart", resourceRoot, function()
    setTimer(refreshLighting, 400, 0)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    restoreEnvironment()
end)
