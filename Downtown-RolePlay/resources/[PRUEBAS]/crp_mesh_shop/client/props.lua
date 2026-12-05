--[[
    Gorras y máscaras: DFF/TXD propios pegados al hueso de la cabeza.
    Se aplican al instante como el maquillaje (el objeto se crea aunque
    la textura variante aún no esté lista; el TXD del pack ya pinta el mesh).
]]

MeshProps = {}

local REPLACE_SHADER = [[
    texture tex;
    technique replace {
        pass P0 {
            Texture[0] = tex;
        }
    }
]]

local PARENT_MODEL = 1337
local modelIdByKey = {}
local loadedKeys = {}
local stateByPlayer = {}
local texCache = {}

local function resolve(rel)
    if not rel or rel == "" then
        return nil
    end
    if fileExists(rel) then
        return rel
    end
    local prefixed = ":" .. getResourceName(getThisResource()) .. "/" .. rel
    if fileExists(prefixed) then
        return prefixed
    end
    return nil
end

local function getTexture(path)
    if not path then
        return nil
    end
    local cached = texCache[path]
    if cached and isElement(cached) then
        return cached
    end
    if cached then
        texCache[path] = nil
    end
    if not fileExists(path) then
        return nil
    end
    local tex = dxCreateTexture(path, "argb", false, "clamp")
    if isElement(tex) then
        texCache[path] = tex
        return tex
    end
    return nil
end

local function attachReady()
    local r = getResourceFromName("crp_attach")
    return r and getResourceState(r) == "running" and exports.crp_attach and exports.crp_attach.attach
end

local function boneAttachReady()
    local r = getResourceFromName("bone_attach")
    return r and getResourceState(r) == "running" and exports.bone_attach and exports.bone_attach.attachElementToBone
end

local function loadPropModel(key, def)
    if loadedKeys[key] then
        return modelIdByKey[key]
    end
    local modelId = modelIdByKey[key]
    if not modelId then
        if type(engineRequestModel) ~= "function" then
            return nil
        end
        modelId = engineRequestModel("object", PARENT_MODEL)
        if not modelId then
            return nil
        end
        modelIdByKey[key] = modelId
    end

    local txdPath = resolve(def.txd)
    local dffPath = resolve(def.dff)
    if not txdPath or not dffPath then
        return nil
    end

    local txd = engineLoadTXD(txdPath, true)
    if txd then
        engineImportTXD(txd, modelId)
    end
    local dff = engineLoadDFF(dffPath, modelId)
    if not dff then
        dff = engineLoadDFF(dffPath)
    end
    if not dff then
        return nil
    end
    if not engineReplaceModel(dff, modelId, true) then
        engineReplaceModel(dff, modelId)
    end
    loadedKeys[key] = true
    return modelId
end

local function destroyEntry(entry)
    if not entry then
        return
    end
    if isElement(entry.shader) then
        destroyElement(entry.shader)
    end
    if isElement(entry.obj) then
        if attachReady() and exports.crp_attach.isAttached and exports.crp_attach:isAttached(entry.obj) then
            pcall(function() exports.crp_attach:detach(entry.obj) end)
        end
        destroyElement(entry.obj)
    end
end

local function clearPlayer(player)
    local st = stateByPlayer[player]
    if not st then
        return
    end
    destroyEntry(st.hat)
    destroyEntry(st.mask)
    stateByPlayer[player] = nil
end

local function applyTexToObject(obj, tex)
    if not isElement(obj) or not isElement(tex) then
        return nil
    end
    local sh = dxCreateShader(REPLACE_SHADER, 0, 0, false, "object")
    if not isElement(sh) then
        return nil
    end
    dxSetShaderValue(sh, "tex", tex)
    local ok = engineApplyShaderToWorldTexture(sh, "*", obj, true)
        or engineApplyShaderToWorldTexture(sh, "*", obj, false)
    if not ok then
        destroyElement(sh)
        return nil
    end
    return sh
end

local function attachObject(obj, player, att)
    att = att or {}
    local bone = tonumber(att.bone) or 1
    local x, y, z = att.x or 0, att.y or 0, att.z or 0
    local rx, ry, rz = att.rx or 0, att.ry or 0, att.rz or 0
    if attachReady() then
        return exports.crp_attach:attach(obj, player, bone, x, y, z, rx, ry, rz) and true or false
    end
    if boneAttachReady() then
        return exports.bone_attach:attachElementToBone(obj, player, bone, x, y, z, rx, ry, rz) and true or false
    end
    return false
end

local function wantedForKind(appearance, kind)
    if type(appearance) ~= "table" then
        return nil, 0
    end
    for _, slotName in ipairs(config.slots) do
        local slot = appearance[slotName]
        if type(slot) == "table" then
            local model = tostring(slot.model or "0")
            local def = config.getProp(model)
            if def and def.kind == kind then
                return model, tonumber(slot.tex) or 0
            end
        end
    end
    return nil, 0
end

local function texturePathFor(player, model, tex)
    local gender = config.getGenderByModel(getElementModel(player)) or "male"
    local path = config.clothingTexturePath(gender, model, tex)
    if path and fileExists(path) then
        return path
    end
    local rel = config.propTextureRel(model, tex)
    if rel then
        return resolve(rel)
    end
    return nil
end

local function syncKind(player, appearance, kind)
    local st = stateByPlayer[player]
    if not st then
        st = {}
        stateByPlayer[player] = st
    end
    local model, tex = wantedForKind(appearance, kind)
    local entry = st[kind]
    if not model or tex <= 0 then
        destroyEntry(entry)
        st[kind] = nil
        return
    end

    local def = config.getProp(model)
    if not def then
        destroyEntry(entry)
        st[kind] = nil
        return
    end

    local modelId = loadPropModel(model, def)
    if not modelId then
        return
    end

    local path = texturePathFor(player, model, tex)
    local texEl = path and getTexture(path) or nil

    if entry and entry.model == model and isElement(entry.obj) then
        if entry.tex ~= tex then
            if isElement(entry.shader) then
                destroyElement(entry.shader)
                entry.shader = nil
            end
            if isElement(texEl) then
                entry.shader = applyTexToObject(entry.obj, texEl)
            end
            entry.tex = tex
        elseif (not isElement(entry.shader)) and isElement(texEl) then
            entry.shader = applyTexToObject(entry.obj, texEl)
        end
        setElementInterior(entry.obj, getElementInterior(player))
        setElementDimension(entry.obj, getElementDimension(player))
        return
    end

    destroyEntry(entry)
    local x, y, z = getElementPosition(player)
    local obj = createObject(modelId, x, y, z)
    if not isElement(obj) then
        return
    end
    setElementCollisionsEnabled(obj, false)
    setElementDoubleSided(obj, true)
    setObjectBreakable(obj, false)
    setElementInterior(obj, getElementInterior(player))
    setElementDimension(obj, getElementDimension(player))
    if not attachObject(obj, player, def.attach) then
        destroyElement(obj)
        return
    end
    st[kind] = {
        model = model,
        tex = tex,
        obj = obj,
        shader = isElement(texEl) and applyTexToObject(obj, texEl) or nil,
    }
end

function MeshProps.apply(player, appearance)
    if not isElement(player) then
        return
    end
    if player ~= localPlayer and not isElementStreamedIn(player) then
        clearPlayer(player)
        return
    end
    syncKind(player, appearance, "hat")
    syncKind(player, appearance, "mask")
end

function MeshProps.clear(player)
    clearPlayer(player)
end

function MeshProps.preload()
    for _, key in ipairs(config.propOrder or {}) do
        local def = config.props[key]
        if def then
            loadPropModel(key, def)
        end
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    setTimer(function()
        MeshProps.preload()
    end, 400, 1)
end)

addEventHandler("onClientElementStreamOut", root, function()
    if getElementType(source) == "player" then
        clearPlayer(source)
    end
end)

addEventHandler("onClientElementDestroy", root, function()
    if getElementType(source) == "player" then
        clearPlayer(source)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    for player in pairs(stateByPlayer) do
        clearPlayer(player)
    end
    for _, tex in pairs(texCache) do
        if isElement(tex) then
            destroyElement(tex)
        end
    end
    texCache = {}
end)
