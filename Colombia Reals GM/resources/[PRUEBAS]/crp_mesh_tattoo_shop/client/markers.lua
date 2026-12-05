local bound = false
local shopLabel = nil

local function canUseShop()
    return MeshTattooShopConfig.isAllowedSkin(getElementModel(localPlayer))
end

local function drawHint()
    if not bound or not shopLabel then
        return
    end
    local price = MeshTattooShopConfig.getPrice()
    TattooUI.prompt(string.format("[E] %s  ·  $%s por zona", shopLabel, tostring(price)))
end

local function unbind()
    if bound then
        unbindKey("e", "down", openTattooShop)
        removeEventHandler("onClientRender", root, drawHint)
        bound = false
        shopLabel = nil
    end
end

function openTattooShop()
    if not canUseShop() then
        outputChatBox("[Tatuajes] Necesitas el personaje civil mesh (skin 7 u 9).", 255, 120, 80)
        return
    end
    triggerServerEvent("crp_mesh_tattoo_shop:requestOpen", localPlayer)
end

addEvent("crp_mesh_tattoo_shop:bindE", true)
addEventHandler("crp_mesh_tattoo_shop:bindE", root, function(label)
    shopLabel = label or "Estudio de tatuajes"
    if not bound then
        bound = true
        bindKey("e", "down", openTattooShop)
        addEventHandler("onClientRender", root, drawHint)
    end
end)

addEvent("crp_mesh_tattoo_shop:unbindE", true)
addEventHandler("crp_mesh_tattoo_shop:unbindE", root, function()
    unbind()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    unbind()
end)

--- Marcadores visuales (`dx_world_markers`) sobre los checkpoints invisibles del servidor.
local worldAttached = {}

local function dxWorldMarkersResource()
    local r = getResourceFromName("dx_world_markers")
    if r and getResourceState(r) == "running" then
        return r
    end
    return nil
end

local function buildWorldMarkerOpts(label)
    local wm = MeshTattooShopConfig.worldMarkers or {}
    if wm.enabled == false then
        return nil
    end
    local t = MeshTattooShopConfig.theme or {}
    local accent = t.accent or { 220, 20, 20 }
    return {
        label = tostring(label or "Estudio de tatuajes"),
        labelScale = tonumber(wm.labelScale) or 1.05,
        labelColor = wm.labelColor or { 255, 255, 255, 245 },
        auraRGB = wm.auraRGB or accent,
        maxDrawDist = tonumber(wm.maxDrawDist) or 38,
        floorAuraDist = tonumber(wm.floorAuraDist) or 26,
        zOffset = tonumber(wm.zOffset) or 1.35,
        bounce = tonumber(wm.bounce) or 0.18,
        showFloorAura = wm.showFloorAura ~= false,
    }
end

local function attachShopWorldMarker(marker, label, retriesLeft)
    if not isElement(marker) or getElementType(marker) ~= "marker" then
        return
    end
    if not getElementData(marker, "crp_mesh_tattoo_shop") then
        return
    end
    if worldAttached[marker] then
        return
    end

    local opts = buildWorldMarkerOpts(label)
    if not opts then
        return
    end

    if not dxWorldMarkersResource() then
        retriesLeft = retriesLeft or 8
        if retriesLeft > 0 then
            setTimer(attachShopWorldMarker, 500, 1, marker, label, retriesLeft - 1)
        end
        return
    end

    local dxw = exports.dx_world_markers
    if not dxw or not dxw.attachWorldIcon then
        retriesLeft = retriesLeft or 8
        if retriesLeft > 0 then
            setTimer(attachShopWorldMarker, 500, 1, marker, label, retriesLeft - 1)
        end
        return
    end

    if dxw:attachWorldIcon(marker, opts) then
        worldAttached[marker] = true
    else
        retriesLeft = retriesLeft or 3
        if retriesLeft > 0 then
            setTimer(attachShopWorldMarker, 500, 1, marker, label, retriesLeft - 1)
        end
    end
end

local function detachShopWorldMarker(marker)
    if marker == nil then
        return
    end
    local dxw = exports.dx_world_markers
    if dxw and dxw.detachWorldIcon then
        dxw:detachWorldIcon(marker)
    end
    worldAttached[marker] = nil
end

local function isTattooShopMarker(el)
    return isElement(el)
        and getElementType(el) == "marker"
        and getElementData(el, "crp_mesh_tattoo_shop") == true
end

local function scanTattooShopMarkers()
    for _, marker in ipairs(getElementsByType("marker", resourceRoot, true)) do
        if isTattooShopMarker(marker) then
            worldAttached[marker] = nil
            attachShopWorldMarker(marker, getElementData(marker, "Shop-Type"))
        end
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    setTimer(scanTattooShopMarkers, 400, 1)
end)

addEventHandler("onClientResourceStart", root, function(startedRes)
    if getResourceName(startedRes) == "dx_world_markers" then
        setTimer(scanTattooShopMarkers, 200, 1)
    end
end)

addEventHandler("onClientElementStreamIn", root, function()
    if isTattooShopMarker(source) then
        attachShopWorldMarker(source, getElementData(source, "Shop-Type"))
    end
end)

addEventHandler("onClientElementDestroy", root, function()
    if worldAttached[source] then
        detachShopWorldMarker(source)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    for marker in pairs(worldAttached) do
        detachShopWorldMarker(marker)
    end
    worldAttached = {}
end)
