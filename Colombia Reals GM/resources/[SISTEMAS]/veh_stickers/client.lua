--[[ Stickers en capas: varios vinilos, camo completo y títulos. ]]

local DATA_KEY = "veh:stickers"
local DATA_OLD = "veh:sticker"
local DATA_OFF = "veh:stickerOff"
local textureCache = {}
local titleCache = {}
local vehicleState = {}
local pendingRetry = {}
local previewing = {}
local titleFont = nil

local SKIP_EXACT = {
    vehiclelights128 = true,
    vehiclelightson128 = true,
    vehiclesteering128 = true,
    vehiclegeneric256 = true,
}

local SKIP_SUB = {
    "glass", "windscreen", "windshield", "window", "screen",
    "light", "lamp", "headl", "tail", "indicat",
    "wheel", "tyre", "tire", "rim", "steer",
    "interior", "dash", "needle", "mirror", "handle",
    "pedal", "chrome", "disc", "caliper", "brake",
    "spoke", "hub", "rubber", "jante", "llanta",
    "aros", "plate", "numplat", "spoiler", "exhaust",
}

local function isSkipTexture(name)
    local n = string.lower(name or "")
    if SKIP_EXACT[n] then
        return true
    end
    if string.find(n, "92", 1, true) then
        return true
    end
    for i = 1, #SKIP_SUB do
        if string.find(n, SKIP_SUB[i], 1, true) then
            return true
        end
    end
    return false
end

local function queryTextureNames(vehicle)
    local model = getElementModel(vehicle)
    if not model then
        return nil
    end
    local modelStr = tostring(model)
    local ok, result = pcall(engineGetModelTextureNames, modelStr)
    if ok and type(result) == "table" and #result > 0 then
        return result
    end
    ok, result = pcall(engineGetVisibleTextureNames, "*", modelStr)
    if ok and type(result) == "table" and #result > 0 then
        return result
    end
    return nil
end

local function getBodyTextures(vehicle)
    local names = queryTextureNames(vehicle)
    local out, seen = {}, {}
    local function add(name)
        if not name or seen[name] or isSkipTexture(name) then
            return
        end
        seen[name] = true
        out[#out + 1] = name
    end
    if type(names) == "table" then
        for i = 1, #names do
            add(names[i])
        end
    end
    if #out == 0 then
        return { "*" }, true
    end
    return out, false
end

local function getCachedTexture(path, address)
    local key = (path or "") .. ":" .. (address or "clamp")
    local tex = textureCache[key]
    if tex and isElement(tex) then
        return tex
    end
    if not path or path == "" or not fileExists(path) then
        return nil
    end
    local addr = (address or "clamp")
    tex = dxCreateTexture(path, "argb", false, addr)
    if not tex then
        tex = dxCreateTexture(path)
    end
    if tex then
        textureCache[key] = tex
    end
    return tex
end

local function getTitleFont()
    if titleFont and (titleFont == "default-bold" or isElement(titleFont)) then
        return titleFont
    end
    titleFont = "default-bold"
    return titleFont
end

local function getTitleTexture(text)
    text = tostring(text or ""):upper()
    if text == "" then
        return nil
    end
    local cached = titleCache[text]
    if cached and isElement(cached) then
        return cached
    end
    local rt = dxCreateRenderTarget(512, 128, true)
    if not rt then
        return nil
    end
    dxSetRenderTarget(rt, true)
    dxDrawText(text, 10, 10, 502, 118, tocolor(0, 0, 0, 230), 2.1, getTitleFont(), "center", "center", false, false, false, false, true)
    dxDrawText(text, 4, 4, 496, 112, tocolor(255, 255, 255, 255), 2.1, getTitleFont(), "center", "center", false, false, false, false, true)
    dxSetRenderTarget()
    titleCache[text] = rt
    return rt
end

local function destroyShadersOf(vehicle)
    local st = vehicleState[vehicle]
    if not st then
        return
    end
    local list = st.shaders or {}
    if st.shader then
        list[#list + 1] = st.shader
    end
    for i = 1, #list do
        if isElement(list[i]) then
            engineRemoveShaderFromWorldTexture(list[i], "*", vehicle)
            destroyElement(list[i])
        end
    end
    vehicleState[vehicle] = nil
end

local function bindShader(shader, vehicle, targets)
    for i = 1, #targets do
        engineApplyShaderToWorldTexture(shader, targets[i], vehicle)
    end
    for i = 1, #SKIP_SUB do
        engineRemoveShaderFromWorldTexture(shader, "*" .. SKIP_SUB[i] .. "*", vehicle)
    end
    for name in pairs(SKIP_EXACT) do
        engineRemoveShaderFromWorldTexture(shader, name, vehicle)
    end
    engineRemoveShaderFromWorldTexture(shader, "*92*", vehicle)
end

local function applyLayerShader(vehicle, layer, targets, priority)
    local def = VehSticker_byId(layer.id)
    if not def then
        return nil
    end
    local tex
    if def.kind == "title" then
        tex = getTitleTexture(layer.text)
    else
        tex = getCachedTexture(def.file, def.fullBody and "wrap" or "clamp")
    end
    if not tex then
        return nil
    end
    local fx = def.fullBody and "sticker_camo.fx" or "sticker.fx"
    local shader = dxCreateShader(fx, priority or 2, 90, true, "vehicle")
    if not shader then
        shader = dxCreateShader(fx, 1, 90, true, "vehicle")
    end
    if not shader then
        return nil
    end
    local pos = VehSticker_pos(layer.pos)
    dxSetShaderValue(shader, "gStickerTexture", tex)
    dxSetShaderValue(shader, "gMix", def.mix or 0.86)
    dxSetShaderValue(shader, "gBright", def.bright or 1.0)
    if def.fullBody then
        dxSetShaderValue(shader, "gTile", def.tile or 3.2)
    else
        dxSetShaderValue(shader, "gMaskMin", pos.min[1], pos.min[2])
        dxSetShaderValue(shader, "gMaskMax", pos.max[1], pos.max[2])
        dxSetShaderValue(shader, "gOffset", layer.ox or 0, layer.oy or 0)
        dxSetShaderValue(shader, "gFade", 0.10)
        dxSetShaderValue(shader, "gKeyDark", def.keyDark and 1 or 0)
        dxSetShaderValue(shader, "gBlacken", def.blacken and 1 or 0)
        dxSetShaderValue(shader, "gScale", layer.sc or 1)
    end
    bindShader(shader, vehicle, targets)
    return shader
end

local function layersFromElement(vehicle)
    local raw = getElementData(vehicle, DATA_KEY)
    if type(raw) == "string" and raw ~= "" then
        local ok, data = pcall(fromJSON, raw)
        if ok and type(data) == "table" then
            return VehSticker_normLayers(data)
        end
    elseif type(raw) == "table" then
        return VehSticker_normLayers(raw)
    end
    local oldId = tonumber(getElementData(vehicle, DATA_OLD)) or 0
    if oldId > 0 then
        local ox, oy = 0, 0
        local off = getElementData(vehicle, DATA_OFF)
        if type(off) == "string" then
            ox, oy = (off:match("([^,]+),([^,]+)"))
            ox, oy = tonumber(ox) or 0, tonumber(oy) or 0
        end
        return VehSticker_normLayers({ { id = oldId, ox = ox, oy = oy, pos = "door" } })
    end
    return {}
end

local function applyLayers(vehicle, layers, isRetry)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
        return
    end
    if not isElementStreamedIn(vehicle) then
        return
    end
    layers = VehSticker_normLayers(layers)
    destroyShadersOf(vehicle)
    if #layers == 0 then
        return
    end
    local targets, needsRetry = getBodyTextures(vehicle)
    local shaders = {}
    for i = 1, #layers do
        local layer = layers[i]
        local pri = (layer.kind == "camo") and 1 or (2 + i)
        local shader = applyLayerShader(vehicle, layer, targets, pri)
        if shader then
            shaders[#shaders + 1] = shader
        end
    end
    vehicleState[vehicle] = { shaders = shaders, layers = layers }
    if needsRetry and not isRetry and not pendingRetry[vehicle] then
        pendingRetry[vehicle] = true
        setTimer(function()
            pendingRetry[vehicle] = nil
            if isElement(vehicle) then
                if previewing[vehicle] then
                    applyLayers(vehicle, previewing[vehicle], true)
                else
                    applyLayers(vehicle, layersFromElement(vehicle), true)
                end
            end
        end, 280, 1)
    end
end

local function refreshVehicle(vehicle)
    if not isElement(vehicle) then
        destroyShadersOf(vehicle)
        return
    end
    if previewing[vehicle] then
        applyLayers(vehicle, previewing[vehicle], false)
        return
    end
    applyLayers(vehicle, layersFromElement(vehicle), false)
end

function previewLayers(vehicle, layers)
    if not isElement(vehicle) then
        return false
    end
    layers = VehSticker_normLayers(layers)
    if #layers == 0 then
        previewing[vehicle] = nil
        refreshVehicle(vehicle)
        return true
    end
    previewing[vehicle] = layers
    applyLayers(vehicle, layers, false)
    return true
end

function previewSticker(vehicle, stickerId, ox, oy)
    stickerId = tonumber(stickerId) or 0
    if stickerId <= 0 then
        return previewLayers(vehicle, {})
    end
    return previewLayers(vehicle, { { id = stickerId, ox = ox, oy = oy, pos = "door" } })
end

function restoreSticker(vehicle)
    if not isElement(vehicle) then
        return false
    end
    previewing[vehicle] = nil
    refreshVehicle(vehicle)
    return true
end

local function refreshStreamed()
    local list = getElementsByType("vehicle", root, true)
    for i = 1, #list do
        refreshVehicle(list[i])
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    setTimer(refreshStreamed, 400, 1)
end)

addEventHandler("onClientElementDataChange", root, function(key)
    if key ~= DATA_KEY and key ~= DATA_OLD and key ~= DATA_OFF then
        return
    end
    if getElementType(source) == "vehicle" and not previewing[source] then
        refreshVehicle(source)
    end
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "vehicle" then
        refreshVehicle(source)
    end
end)

addEventHandler("onClientElementStreamOut", root, function()
    if getElementType(source) == "vehicle" then
        destroyShadersOf(source)
    end
end)

addEventHandler("onClientElementDestroy", root, function()
    if vehicleState[source] then
        destroyShadersOf(source)
    end
    previewing[source] = nil
end)

addEventHandler("onClientRestore", root, function(didClear)
    if didClear == false then
        return
    end
    for veh in pairs(vehicleState) do
        destroyShadersOf(veh)
    end
    for k, rt in pairs(titleCache) do
        if isElement(rt) then
            destroyElement(rt)
        end
        titleCache[k] = nil
    end
    refreshStreamed()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    for veh in pairs(vehicleState) do
        destroyShadersOf(veh)
    end
    for path, tex in pairs(textureCache) do
        if isElement(tex) then
            destroyElement(tex)
        end
        textureCache[path] = nil
    end
    for k, rt in pairs(titleCache) do
        if isElement(rt) then
            destroyElement(rt)
        end
        titleCache[k] = nil
    end
    if isElement(titleFont) then
        destroyElement(titleFont)
    end
end)
