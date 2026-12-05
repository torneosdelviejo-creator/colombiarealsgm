local CARRY_KEY = "crp_basurero_new:carry"
local BAG_OBJ_KEY = "crp_basurero_new:bagObj"

local pendingAttach = {}

local function crpAttachReady()
    local res = getResourceFromName("crp_attach")
    return res and getResourceState(res) == "running" and exports.crp_attach and exports.crp_attach.attach
end

local function forceDetach(obj)
    if not crpAttachReady() or not isElement(obj) then
        return
    end
    if exports.crp_attach:isAttached(obj) then
        pcall(function()
            exports.crp_attach:detach(obj)
        end)
    end
end

local function attachBag(obj, ped)
    if not crpAttachReady() or not isElement(obj) or not isElement(ped) then
        return false
    end
    forceDetach(obj)
    setElementInterior(obj, getElementInterior(ped))
    setElementDimension(obj, getElementDimension(ped))
    return exports.crp_attach:attach(obj, ped, "right-hand", 0.18, 0.0, 0.18, -90, 0, 0) and true or false
end

local function scheduleAttach(obj, ped, attempt)
    if attachBag(obj, ped) then
        pendingAttach[obj] = nil
        return
    end
    attempt = (attempt or 0) + 1
    if attempt <= 12 and isElement(obj) and isElement(ped) then
        pendingAttach[obj] = { ped = ped, attempt = attempt }
        setTimer(function()
            if isElement(obj) and isElement(ped) then
                scheduleAttach(obj, ped, attempt)
            else
                pendingAttach[obj] = nil
            end
        end, 200, 1)
    end
end

local function syncPlayerBag(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    if player ~= localPlayer and not isElementStreamedIn(player) then
        return
    end
    local obj = getElementData(player, BAG_OBJ_KEY)
    if getElementData(player, CARRY_KEY) == true and isElement(obj) then
        scheduleAttach(obj, player, 0)
    elseif isElement(obj) then
        pendingAttach[obj] = nil
        forceDetach(obj)
    end
end

addEvent("crp_basurero_new:takeBag", true)
addEventHandler("crp_basurero_new:takeBag", root, function(element)
    if not isElement(element) then
        return
    end
    triggerServerEvent("crp_basurero_new:takeBag", resourceRoot, element)
end)

addEvent("crp_basurero_new:placeBag", true)
addEventHandler("crp_basurero_new:placeBag", root, function(element)
    if not isElement(element) then
        return
    end
    triggerServerEvent("crp_basurero_new:placeBag", resourceRoot, element)
end)

addEventHandler("onClientElementDataChange", root, function(key)
    if key ~= CARRY_KEY and key ~= BAG_OBJ_KEY then
        return
    end
    if getElementType(source) == "player" then
        syncPlayerBag(source)
    end
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "player" then
        syncPlayerBag(source)
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    for _, player in ipairs(getElementsByType("player", root, true)) do
        syncPlayerBag(player)
    end
end)

addEventHandler("onClientResourceStart", root, function(started)
    if getResourceName(started) == "crp_attach" then
        setTimer(function()
            for _, player in ipairs(getElementsByType("player", root, true)) do
                syncPlayerBag(player)
            end
        end, 300, 1)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    for _, player in ipairs(getElementsByType("player", root, true)) do
        local obj = getElementData(player, BAG_OBJ_KEY)
        if isElement(obj) then
            forceDetach(obj)
        end
    end
    pendingAttach = {}
end)
