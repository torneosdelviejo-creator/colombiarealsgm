local txdCache = {}

local function loadTxd(path, filtering)
    local key = path .. (filtering == false and "|nf" or "")
    if txdCache[key] == nil then
        txdCache[key] = engineLoadTXD(path, filtering ~= false) or false
    end
    return txdCache[key]
end

local function loadGroup(name, group)
    local base = "models/" .. name .. "/"

    for _, m in ipairs(group.models or {}) do
        if m.txd then
            local txd = loadTxd(base .. m.txd, m.filtering)
            if txd then
                engineImportTXD(txd, m.id)
            else
                outputDebugString("[modelosPack] TXD fallo: " .. base .. m.txd, 2)
            end
        end
        if m.dff then
            local dff = engineLoadDFF(base .. m.dff)
            if dff then
                engineReplaceModel(dff, m.id, m.alpha == true)
            else
                outputDebugString("[modelosPack] DFF fallo: " .. base .. m.dff, 2)
            end
        end
        if m.col then
            local col = engineLoadCOL(base .. m.col)
            if col then
                engineReplaceCOL(col, m.id)
            else
                outputDebugString("[modelosPack] COL fallo: " .. base .. m.col, 2)
            end
        end
        if m.lod then
            engineSetModelLODDistance(m.id, m.lod)
        end
    end

    for model, dist in pairs(group.lods or {}) do
        engineSetModelLODDistance(model, dist)
    end

    for _, s in ipairs(group.shaders or {}) do
        local shader = dxCreateShader(base .. s.fx)
        if shader then
            engineApplyShaderToWorldTexture(shader, s.texture)
        end
    end

    for _, r in ipairs(group.removeWorld or {}) do
        removeWorldModel(r.model, r.radius, r.x, r.y, r.z, r.interior or 0)
    end

    if group.disableOcclusions then
        setOcclusionsEnabled(false)
    end

    for _, u in ipairs(group.unique or {}) do
        loadUnique(base, u)
    end
end

-- Modelos únicos: clon del modelo base en un ID libre, aplicado solo a los objetos en 'at'.
local uniques = {}
local applied = {}

local function matchUnique(obj)
    local model = getElementModel(obj)
    for _, u in ipairs(uniques) do
        if model == u.base then
            local x, y, z = getElementPosition(obj)
            local a = u.at
            if getDistanceBetweenPoints3D(x, y, z, a.x, a.y, a.z) <= (a.radius or 3) then
                return u
            end
        end
    end
end

local function applyUnique(obj)
    if applied[obj] or not isElement(obj) then
        return
    end
    local u = matchUnique(obj)
    if u and setElementModel(obj, u.id) then
        applied[obj] = u.base
    end
end

function loadUnique(base, u)
    if not u.base or type(u.at) ~= "table" then
        return
    end
    local id = engineRequestModel("object", u.base)
    if not id then
        outputDebugString("[modelosPack] engineRequestModel fallo para base " .. u.base, 2)
        return
    end
    if u.txd then
        local txd = loadTxd(base .. u.txd, u.filtering)
        if txd then
            engineImportTXD(txd, id)
        end
    end
    if u.col then
        local col = engineLoadCOL(base .. u.col)
        if col then
            engineReplaceCOL(col, id)
        end
    end
    if u.dff then
        local dff = engineLoadDFF(base .. u.dff)
        if dff then
            engineReplaceModel(dff, id, u.alpha == true)
        end
    end
    if u.lod then
        engineSetModelLODDistance(id, u.lod)
    end
    uniques[#uniques + 1] = { id = id, base = u.base, at = u.at }
end

addEventHandler("onClientElementStreamIn", root, function()
    if #uniques > 0 and getElementType(source) == "object" then
        applyUnique(source)
    end
end)

addEventHandler("onClientElementDestroy", root, function()
    applied[source] = nil
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    for obj, baseModel in pairs(applied) do
        if isElement(obj) then
            setElementModel(obj, baseModel)
        end
    end
    applied = {}
    for _, u in ipairs(uniques) do
        engineFreeModel(u.id)
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    local names = {}
    for name in pairs(ModelsConfig or {}) do
        names[#names + 1] = name
    end
    table.sort(names)
    for _, name in ipairs(names) do
        local group = ModelsConfig[name]
        if group and group.enabled == true then
            loadGroup(name, group)
        end
    end
    if #uniques > 0 then
        for _, obj in ipairs(getElementsByType("object")) do
            applyUnique(obj)
        end
    end
end)
