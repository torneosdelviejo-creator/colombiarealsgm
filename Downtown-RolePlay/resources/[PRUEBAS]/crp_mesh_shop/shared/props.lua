--[[
    Gorras y máscaras con DFF propio (objeto en hueso, no material del ped).
    Las texturas PNG/DDS se pintan con shader; el TXD del pack es placeholder.
]]

config.props = {
    ["prop.hat5"] = {
        kind = "hat", slot = "head",
        dff = "assets/props/hats/5/level_hat3.dff", txd = "assets/props/hats/5/level_hat3.txd",
        texDir = "assets/props/hats/5", texExt = ".png", texMax = 2,
        attach = { bone = 1, x = 0.0, y = 0.004, z = 0.065, rx = 0, ry = 0, rz = 0 },
    },
    ["prop.hat6"] = {
        kind = "hat", slot = "head",
        dff = "assets/props/hats/6/hat1.dff", txd = "assets/props/hats/6/hat1.txd",
        texDir = "assets/props/hats/6", texExt = ".png", texMax = 3,
        attach = { bone = 1, x = 0.0, y = 0.004, z = 0.065, rx = 0, ry = 0, rz = 0 },
    },
    ["prop.hat7"] = {
        kind = "hat", slot = "head",
        dff = "assets/props/hats/7/hat2.dff", txd = "assets/props/hats/7/hat2.txd",
        texDir = "assets/props/hats/7", texExt = ".dds", texMax = 3,
        attach = { bone = 1, x = 0.0, y = 0.004, z = 0.065, rx = 0, ry = 0, rz = 0 },
    },
    ["prop.hat8"] = {
        kind = "hat", slot = "head",
        dff = "assets/props/hats/8/hat3.dff", txd = "assets/props/hats/8/hat3.txd",
        texDir = "assets/props/hats/8", texExt = ".png", texMax = 1,
        attach = { bone = 1, x = 0.0, y = 0.004, z = 0.065, rx = 0, ry = 0, rz = 0 },
    },
    ["prop.hat9"] = {
        kind = "hat", slot = "head",
        dff = "assets/props/hats/9/hat4.dff", txd = "assets/props/hats/9/hat4.txd",
        texDir = "assets/props/hats/9", texExt = ".dds", texMax = 3,
        attach = { bone = 1, x = 0.0, y = 0.004, z = 0.065, rx = 0, ry = 0, rz = 0 },
    },
    ["prop.mask1"] = {
        kind = "mask", slot = "extra2",
        dff = "assets/props/masks/1/level_mask1.dff", txd = "assets/props/masks/1/level_mask1.txd",
        texDir = "assets/props/masks/1", texExt = ".png", texMax = 53,
        attach = { bone = 1, x = 0.0, y = 0.012, z = 0.018, rx = 0, ry = 0, rz = 0 },
    },
    ["prop.mask2"] = {
        kind = "mask", slot = "extra2",
        dff = "assets/props/masks/2/level_mask2.dff", txd = "assets/props/masks/2/level_mask2.txd",
        texDir = "assets/props/masks/2", texExt = ".png", texMax = 41,
        attach = { bone = 1, x = 0.0, y = 0.012, z = 0.018, rx = 0, ry = 0, rz = 0 },
    },
    ["prop.mask3"] = {
        kind = "mask", slot = "extra2",
        dff = "assets/props/masks/3/level_mask3.dff", txd = "assets/props/masks/3/level_mask3.txd",
        texDir = "assets/props/masks/3", texExt = ".png", texMax = 13,
        attach = { bone = 1, x = 0.0, y = 0.012, z = 0.018, rx = 0, ry = 0, rz = 0 },
    },
    ["prop.mask4"] = {
        kind = "mask", slot = "extra2",
        dff = "assets/props/masks/4/level_mask4.dff", txd = "assets/props/masks/4/level_mask4.txd",
        texDir = "assets/props/masks/4", texExt = ".png", texMax = 5,
        attach = { bone = 1, x = 0.0, y = 0.012, z = 0.018, rx = 0, ry = 0, rz = 0 },
    },
    ["prop.mask5"] = {
        kind = "mask", slot = "extra2",
        dff = "assets/props/masks/5/level_mask5.dff", txd = "assets/props/masks/5/level_mask5.txd",
        texDir = "assets/props/masks/5", texExt = ".png", texMax = 4,
        attach = { bone = 1, x = 0.0, y = 0.012, z = 0.018, rx = 0, ry = 0, rz = 0 },
    },
    ["prop.mask6"] = {
        kind = "mask", slot = "extra2",
        dff = "assets/props/masks/6/level_mask6.dff", txd = "assets/props/masks/6/level_mask6.txd",
        texDir = "assets/props/masks/6", texExt = ".png", texMax = 7,
        attach = { bone = 1, x = 0.0, y = 0.012, z = 0.018, rx = 0, ry = 0, rz = 0 },
    },
    ["prop.mask7"] = {
        kind = "mask", slot = "extra2",
        dff = "assets/props/masks/7/level_mask7.dff", txd = "assets/props/masks/7/level_mask7.txd",
        texDir = "assets/props/masks/7", texExt = ".png", texMax = 1,
        attach = { bone = 1, x = 0.0, y = 0.012, z = 0.018, rx = 0, ry = 0, rz = 0 },
    },
}

config.propOrder = {
    "prop.hat5", "prop.hat6", "prop.hat7", "prop.hat8", "prop.hat9",
    "prop.mask1", "prop.mask2", "prop.mask3", "prop.mask4", "prop.mask5", "prop.mask6", "prop.mask7",
}

function config.isPropModel(modelName)
    return config.props[tostring(modelName or "")] ~= nil
end

function config.propUsesPedMesh(gender, modelName)
    if not config.isPropModel(modelName) then
        return false
    end
    local mats = config.getClothingMaterials(gender, modelName)
    for _, material in ipairs(mats) do
        if material and material ~= "" and material ~= modelName then
            return true
        end
    end
    return false
end

function config.getProp(modelName)
    return config.props[tostring(modelName or "")]
end

function config.propTextureRel(modelName, texId)
    local p = config.getProp(modelName)
    if not p then
        return nil
    end
    texId = math.floor(tonumber(texId) or 1)
    if texId < 1 then
        texId = 1
    end
    return ("%s/%s%s"):format(p.texDir, tostring(texId), p.texExt or ".png")
end

function config.propTexturePath(modelName, texId)
    local rel = config.propTextureRel(modelName, texId)
    if not rel then
        return nil
    end
    return config.assetPath(rel)
end
