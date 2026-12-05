--[[
  Cliente: refuerzo attach solo cuando hace falta (sin tocar objetos ajenos).
]]

local DATA_KEY = "crp_pipeta:active"
local OBJ_KEY = "crp_pipeta:obj"
local WORLD_KEY = "crp_pipeta:world"

local function crpAttachReady()
    local r = getResourceFromName("crp_attach")
    return r and getResourceState(r) == "running" and exports.crp_attach and exports.crp_attach.attach
end

local function readAttachCfg()
    local cfg = (PIPETA_CFG or {}).Attach or {}
    return {
        bone = cfg.bone or "right-hand",
        x = tonumber(cfg.x) or 0,
        y = tonumber(cfg.y) or 0,
        z = tonumber(cfg.z) or 0,
        rx = tonumber(cfg.rx) or 0,
        ry = tonumber(cfg.ry) or 0,
        rz = tonumber(cfg.rz) or 0,
    }
end

local function ensureVisible(obj)
    if not isElement(obj) then
        return
    end
    setElementAlpha(obj, 255)
    if getElementData(obj, WORLD_KEY) == true then
        setElementCollisionsEnabled(obj, true)
    else
        setElementCollisionsEnabled(obj, false)
    end
    if type(setElementDoubleSided) == "function" then
        setElementDoubleSided(obj, true)
    end
end

local function localAttach(obj, ped)
    if not crpAttachReady() or not isElement(obj) or not isElement(ped) then
        return false
    end
    ensureVisible(obj)
    if exports.crp_attach.isAttached and exports.crp_attach:isAttached(obj) then
        return true
    end
    local cfg = readAttachCfg()
    setElementInterior(obj, getElementInterior(ped))
    setElementDimension(obj, getElementDimension(ped))
    return exports.crp_attach:attach(
        obj, ped, cfg.bone,
        cfg.x, cfg.y, cfg.z,
        cfg.rx, cfg.ry, cfg.rz
    ) and true or false
end

local function syncPlayerPipeta(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    if player ~= localPlayer and not isElementStreamedIn(player) then
        return
    end

    local active = getElementData(player, DATA_KEY) == true
    local obj = getElementData(player, OBJ_KEY)
    if active and isElement(obj) then
        ensureVisible(obj)
        setTimer(function()
            if isElement(player) and isElement(obj) and getElementData(player, DATA_KEY) == true then
                localAttach(obj, player)
            end
        end, 100, 1)
        setTimer(function()
            if isElement(player) and isElement(obj) and getElementData(player, DATA_KEY) == true then
                localAttach(obj, player)
            end
        end, 600, 1)
    end
end

local function refreshAll()
    for _, player in ipairs(getElementsByType("player", root, true)) do
        if getElementData(player, DATA_KEY) == true then
            syncPlayerPipeta(player)
        end
    end
end

addEventHandler("onClientElementDataChange", root, function(key)
    if key ~= DATA_KEY and key ~= OBJ_KEY then
        return
    end
    if getElementType(source) == "player" then
        syncPlayerPipeta(source)
    end
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "player" then
        if getElementData(source, DATA_KEY) == true then
            syncPlayerPipeta(source)
        end
        return
    end
    -- Solo objetos que son pipeta de alguien / armados
    if getElementType(source) == "object" then
        if getElementData(source, WORLD_KEY) == true or getElementData(source, "crp_pipeta:armed") == true then
            ensureVisible(source)
            return
        end
        local ownerObj = false
        for _, player in ipairs(getElementsByType("player", root, true)) do
            if getElementData(player, OBJ_KEY) == source then
                ownerObj = true
                syncPlayerPipeta(player)
                break
            end
        end
        if ownerObj then
            ensureVisible(source)
        end
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    setTimer(refreshAll, 500, 1)
end)

addEventHandler("onClientResourceStart", root, function(startedRes)
    local name = getResourceName(startedRes)
    if name == "crp_attach" or name == "newmodels_red" then
        setTimer(refreshAll, 400, 1)
    end
end)

addEvent("newmodels_red:receiveCustomModels", true)
addEventHandler("newmodels_red:receiveCustomModels", root, function()
    setTimer(refreshAll, 300, 1)
end)
