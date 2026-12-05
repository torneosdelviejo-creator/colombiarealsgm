--[[
    Attach de la bolsa en CLIENTE (crp_attach 1.2.x), igual que crp_accesorios.
    El servidor solo crea el objeto sync; cada cliente lo engancha al hueso.
]]

local DATA_KEY = "crp_bolsa_basura:active"
local BAG_OBJ_KEY = "crp_bolsa_basura:bagObj"

local pendingAttach = {}

local function crpAttachReady()
    local r = getResourceFromName("crp_attach")
    return r and getResourceState(r) == "running" and exports.crp_attach and exports.crp_attach.attach
end

local function readNum(value, fallback)
    if value == nil then
        return fallback
    end
    local n = tonumber(value)
    if n == nil then
        return fallback
    end
    return n
end

local function readAttachCfg()
    local cfg = (BOLSA_BASURA or {}).Attach or {}
    return {
        bone = cfg.bone or "right-hand",
        x = readNum(cfg.x, 0),
        y = readNum(cfg.y, 0),
        z = readNum(cfg.z, 0),
        rx = readNum(cfg.rx, 0),
        ry = readNum(cfg.ry, 0),
        rz = readNum(cfg.rz, 0),
    }
end

local function forceDetachBag(obj)
    if not crpAttachReady() or not isElement(obj) then
        return
    end
    if exports.crp_attach:isAttached(obj) then
        pcall(function()
            exports.crp_attach:detach(obj)
        end)
    end
end

local function attachBagObject(obj, ped)
    if not crpAttachReady() or not isElement(obj) or not isElement(ped) then
        return false
    end

    local cfg = readAttachCfg()
    forceDetachBag(obj)

    setElementInterior(obj, getElementInterior(ped))
    setElementDimension(obj, getElementDimension(ped))

    return exports.crp_attach:attach(
        obj,
        ped,
        cfg.bone,
        cfg.x,
        cfg.y,
        cfg.z,
        cfg.rx,
        cfg.ry,
        cfg.rz
    ) and true or false
end

local function scheduleAttach(obj, ped, attempt)
    if attachBagObject(obj, ped) then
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

local function detachBagObject(obj)
    pendingAttach[obj] = nil
    forceDetachBag(obj)
end

local function syncPlayerBag(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    if player ~= localPlayer and not isElementStreamedIn(player) then
        return
    end

    local active = getElementData(player, DATA_KEY) == true
    local obj = getElementData(player, BAG_OBJ_KEY)

    if active and isElement(obj) then
        scheduleAttach(obj, player, 0)
    elseif isElement(obj) then
        detachBagObject(obj)
    end
end

local function refreshAllBagAttaches()
    for _, player in ipairs(getElementsByType("player", root, true)) do
        syncPlayerBag(player)
    end
end

addEventHandler("onClientElementDataChange", root, function(key)
    if key ~= DATA_KEY and key ~= BAG_OBJ_KEY then
        return
    end
    if getElementType(source) == "player" then
        syncPlayerBag(source)
    end
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "player" then
        syncPlayerBag(source)
        return
    end

    local pending = pendingAttach[source]
    if pending and isElement(pending.ped) then
        scheduleAttach(source, pending.ped, pending.attempt or 0)
    end
end)

addEventHandler("onClientElementStreamOut", root, function()
    if pendingAttach[source] then
        pendingAttach[source] = nil
    end
    if isElement(source) and getElementType(source) == "object" then
        detachBagObject(source)
    end
end)

addEventHandler("onClientElementDestroy", root, function()
    pendingAttach[source] = nil
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    refreshAllBagAttaches()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    for _, player in ipairs(getElementsByType("player", root, true)) do
        local obj = getElementData(player, BAG_OBJ_KEY)
        if isElement(obj) then
            forceDetachBag(obj)
        end
    end
    pendingAttach = {}
end)

addCommandHandler("bolsaattach", function()
    refreshAllBagAttaches()
    local cfg = readAttachCfg()
    outputChatBox(
        ("Bolsa attach recargado: x=%.3f y=%.3f z=%.3f rx=%.1f ry=%.1f rz=%.1f"):format(
            cfg.x, cfg.y, cfg.z, cfg.rx, cfg.ry, cfg.rz
        ),
        120, 220, 120
    )
end)

addEventHandler("onClientResourceStart", root, function(startedRes)
    if getResourceName(startedRes) ~= "crp_attach" then
        return
    end
    setTimer(refreshAllBagAttaches, 300, 1)
end)
