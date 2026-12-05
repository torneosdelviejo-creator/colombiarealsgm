--[[
  Texturas PNG en objetos de accesorio sin TXD (engineApplyShaderToWorldTexture).
]]

AccTextureShader = AccTextureShader or {}

local SHADER_SRC = [[
texture tex;
technique replace
{
    pass P0
    {
        Texture[0] = tex;
    }
}
]]

local objectShaders = setmetatable({}, { __mode = "k" })
local texCache = {}
local texCacheOrder = {}
local TEX_CACHE_MAX = 8
local resName = getResourceName(getThisResource())

local function loadDxTex(path)
    local variants = {
        { "dxt5", false, "clamp" },
        { "dxt3", false, "clamp" },
        { "argb", true, "clamp" },
        { "argb", false, "clamp" },
        { "dxt1", false, "clamp" },
    }
    for _, a in ipairs(variants) do
        local tex = dxCreateTexture(path, a[1], a[2], a[3])
        if isElement(tex) then
            return tex
        end
    end
    local tex = dxCreateTexture(path)
    if isElement(tex) then
        return tex
    end
    return nil
end

local function textureInUse(tex)
    if not isElement(tex) then
        return false
    end
    for _, entry in pairs(objectShaders) do
        if entry and entry.texture == tex then
            return true
        end
    end
    return false
end

local function getCachedTex(path)
    local cached = texCache[path]
    if cached and isElement(cached) then
        for i, p in ipairs(texCacheOrder) do
            if p == path then
                table.remove(texCacheOrder, i)
                break
            end
        end
        texCacheOrder[#texCacheOrder + 1] = path
        return cached
    end
    local tex = loadDxTex(path)
    if not isElement(tex) then
        return nil
    end
    texCache[path] = tex
    texCacheOrder[#texCacheOrder + 1] = path
    while #texCacheOrder > TEX_CACHE_MAX do
        local oldPath = table.remove(texCacheOrder, 1)
        local oldTex = texCache[oldPath]
        texCache[oldPath] = nil
        if oldTex and isElement(oldTex) and not textureInUse(oldTex) then
            destroyElement(oldTex)
        end
    end
    return tex
end

local function resolvePngPath(rel)
    rel = tostring(rel or "")
    if rel == "" then
        return nil
    end
    local candidates = {
        ":" .. resName .. "/" .. rel,
        rel,
    }
    for _, p in ipairs(candidates) do
        if fileExists(p) then
            return p
        end
    end
    return nil
end

local function normalizeWorldTextureNames(worldTextureName)
    local names = {}
    if type(worldTextureName) == "table" then
        for _, name in ipairs(worldTextureName) do
            local n = tostring(name or "")
            if n ~= "" then
                names[#names + 1] = n
            end
        end
    else
        local n = tostring(worldTextureName or "")
        if n ~= "" then
            names[1] = n
        end
    end
    if #names == 0 then
        names[1] = "*"
    end
    return names
end

local function applyShaderToObject(shader, obj, worldTextureName)
    local names = normalizeWorldTextureNames(worldTextureName)
    for _, wtName in ipairs(names) do
        if engineApplyShaderToWorldTexture(shader, wtName, obj, true) then
            return true, wtName
        end
        if engineApplyShaderToWorldTexture(shader, wtName, obj, false) then
            return true, wtName
        end
    end
    if names[1] ~= "*" then
        if engineApplyShaderToWorldTexture(shader, "*", obj, true) then
            return true, "*"
        end
        if engineApplyShaderToWorldTexture(shader, "*", obj, false) then
            return true, "*"
        end
    end
    return false
end

function AccTextureShader.apply(obj, pngRel, worldTextureName)
    if not isElement(obj) then
        return false
    end

    local prev = objectShaders[obj]
    if prev and prev.pngRel == pngRel and isElement(prev.shader) then
        return true
    end

    AccTextureShader.remove(obj)

    local path = resolvePngPath(pngRel)
    if not path then
        outputDebugString("[crp_accesorios] PNG no encontrado: " .. tostring(pngRel), 1)
        return false
    end

    local shaderPath = ":" .. resName .. "/assets/shaders/texture_replace.fx"
    local shader = false
    if fileExists(shaderPath) then
        shader = dxCreateShader(shaderPath, 0, 0, false, "object")
    end
    if not isElement(shader) then
        shader = dxCreateShader(SHADER_SRC, 0, 0, false, "object")
    end
    if not isElement(shader) then
        outputDebugString("[crp_accesorios] dxCreateShader fallo para " .. tostring(pngRel), 1)
        return false
    end

    local tex = getCachedTex(path)
    if not isElement(tex) then
        destroyElement(shader)
        outputDebugString("[crp_accesorios] dxCreateTexture fallo para " .. tostring(path), 1)
        return false
    end

    dxSetShaderValue(shader, "tex", tex)

    local ok, usedName = applyShaderToObject(shader, obj, worldTextureName)
    if not ok then
        destroyElement(shader)
        destroyElement(tex)
        outputDebugString(
            "[crp_accesorios] engineApplyShaderToWorldTexture fallo ("
                .. table.concat(normalizeWorldTextureNames(worldTextureName), ", ")
                .. ")",
            1
        )
        return false
    end

    objectShaders[obj] = {
        shader = shader,
        texture = tex,
        pngRel = pngRel,
        worldTextureName = usedName,
    }
    return true
end

--- Tinte sólido sobre la textura del modelo (p.ej. Tex_0007_0 del pañuelo).
function AccTextureShader.applyTint(obj, r, g, b, worldTextureName)
    if not isElement(obj) then
        return false
    end

    AccTextureShader.remove(obj)

    local shaderPath = ":" .. resName .. "/assets/shaders/pantPanuelo_tint.fx"
    local shader = false
    if fileExists(shaderPath) then
        shader = dxCreateShader(shaderPath, 0, 0, false, "object")
    end
    if not isElement(shader) then
        outputDebugString("[crp_accesorios] dxCreateShader tint fallo", 1)
        return false
    end

    local rr = math.max(0, math.min(255, tonumber(r) or 255)) / 255
    local gg = math.max(0, math.min(255, tonumber(g) or 255)) / 255
    local bb = math.max(0, math.min(255, tonumber(b) or 255)) / 255
    dxSetShaderValue(shader, "gColor", rr, gg, bb, 1)

    local ok, usedName = applyShaderToObject(shader, obj, worldTextureName)
    if not ok then
        destroyElement(shader)
        outputDebugString(
            "[crp_accesorios] tint engineApplyShaderToWorldTexture fallo ("
                .. table.concat(normalizeWorldTextureNames(worldTextureName), ", ")
                .. ")",
            1
        )
        return false
    end

    objectShaders[obj] = {
        shader = shader,
        texture = nil,
        worldTextureName = usedName,
    }
    return true
end

function AccTextureShader.remove(obj)
    if not isElement(obj) and objectShaders[obj] == nil then
        return false
    end

    local entry = objectShaders[obj]
    if not entry then
        return false
    end

    if isElement(entry.shader) and isElement(obj) and entry.worldTextureName then
        pcall(function()
            engineRemoveShaderFromWorldTexture(entry.shader, entry.worldTextureName, obj)
        end)
    end
    if isElement(entry.shader) then
        destroyElement(entry.shader)
    end
    if isElement(entry.texture) then
        local cached = false
        for _, tex in pairs(texCache) do
            if tex == entry.texture then
                cached = true
                break
            end
        end
        if not cached then
            destroyElement(entry.texture)
        end
    end
    objectShaders[obj] = nil
    return true
end

function AccTextureShader.clearAll()
    for obj in pairs(objectShaders) do
        AccTextureShader.remove(obj)
    end
end

addEventHandler("onClientElementDestroy", root, function()
    if getElementType(source) == "object" then
        AccTextureShader.remove(source)
    end
end)
