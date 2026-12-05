--[[
  pcrypt → engineLoad* sobre el ID que reserva newmodels_red.
  Estilo loader oficial (coroutine + pDecrypt) + validación RW + fallback a disco temp.
]]

local cfg = GuetteModelsCfg or {}

local plainById = {}
local allocById = {}
local appliedAt = {}
local decryptDone = false
local CACHE_DIR = "pcrypt_cache"

local GUETTE_IDS = {}
for _, row in ipairs(cfg.list or {}) do
    local id = tonumber(row.id)
    if id then
        GUETTE_IDS[id] = true
    end
end

local function ensureCacheDir()
    if not fileExists(CACHE_DIR .. "/.keep") then
        local f = fileCreate(CACHE_DIR .. "/.keep")
        if f then
            fileWrite(f, "1")
            fileClose(f)
        end
    end
end

local function writeTemp(name, data)
    ensureCacheDir()
    local path = CACHE_DIR .. "/" .. name
    if fileExists(path) then
        fileDelete(path)
    end
    local f = fileCreate(path)
    if not f then
        return nil
    end
    fileWrite(f, data)
    fileClose(f)
    return path
end

local function patchDffIfNeeded(data)
    if type(data) ~= "string" or #data < 20 then
        return data
    end
    if data:byte(1) == 0x10 and data:byte(20) ~= 0 then
        return data:sub(1, 16) .. string.char(12, 0, 0, 0) .. data:sub(21)
    end
    return data
end

local function rwOk(kind, data)
    if type(data) ~= "string" or #data < 12 then
        return false
    end
    local b1 = data:byte(1)
    if kind == "txd" then
        return b1 == 0x16 -- rw TEXDICTIONARY
    elseif kind == "dff" then
        return b1 == 0x10 -- rw CLUMP
    elseif kind == "col" then
        local mag = data:sub(1, 4)
        return mag == "COLL" or mag == "COL2" or mag == "COL3" or mag == "COL4"
    end
    return true
end

local function hex4(data)
    if type(data) ~= "string" or #data < 4 then
        return "?"
    end
    return string.format("%02X %02X %02X %02X", data:byte(1, 4))
end

local function loadTxd(data, label)
    local txd = engineLoadTXD(data)
    if txd then
        return txd
    end
    -- Fallback: algunos builds fallan con TXD grandes en memoria
    local path = writeTemp(label .. ".txd", data)
    if not path then
        return nil
    end
    txd = engineLoadTXD(path)
    return txd
end

local function loadDff(data, label)
    data = patchDffIfNeeded(data)
    local dff = engineLoadDFF(data)
    if dff then
        return dff, data
    end
    local path = writeTemp(label .. ".dff", data)
    if path then
        dff = engineLoadDFF(path)
    end
    return dff, data
end

local function getCustomId(element)
    if not isElement(element) then
        return nil
    end
    local ok, customId = pcall(function()
        return exports.newmodels_red:getElementCustomModel(element)
    end)
    if ok then
        return tonumber(customId)
    end
    return nil
end

local function applyToAllocated(customId)
    local data = plainById[customId]
    local allocated = allocById[customId]
    if not data or not allocated then
        return false
    end
    if type(data.txd) ~= "string" or type(data.dff) ~= "string" then
        return false
    end

    if not rwOk("txd", data.txd) then
        outputDebugString(
            "[mansion_guette] TXD header inválido id=" .. tostring(customId) .. " bytes=[" .. hex4(data.txd) .. "]",
            1
        )
        return false
    end

    local txd = loadTxd(data.txd, "m" .. tostring(customId))
    if not txd then
        outputDebugString("[mansion_guette] pcrypt TXD inválido id=" .. tostring(customId), 1)
        return false
    end
    engineImportTXD(txd, allocated)

    if not rwOk("dff", data.dff) then
        outputDebugString(
            "[mansion_guette] DFF header inválido id=" .. tostring(customId) .. " bytes=[" .. hex4(data.dff) .. "]",
            1
        )
        return false
    end

    local dff = loadDff(data.dff, "m" .. tostring(customId))
    if not dff then
        outputDebugString("[mansion_guette] pcrypt DFF inválido id=" .. tostring(customId), 1)
        return false
    end
    if not engineReplaceModel(dff, allocated) then
        local dff2 = loadDff(data.dff, "m" .. tostring(customId) .. "b")
        if not (dff2 and engineReplaceModel(dff2, allocated, true)) then
            outputDebugString("[mansion_guette] pcrypt ReplaceModel falló id=" .. tostring(customId), 1)
            return false
        end
    end

    if type(data.col) == "string" and rwOk("col", data.col) then
        local col = engineLoadCOL(data.col)
        if not col then
            local path = writeTemp("m" .. tostring(customId) .. ".col", data.col)
            if path then
                col = engineLoadCOL(path)
            end
        end
        if col then
            engineReplaceCOL(col, allocated)
        end
    end

    if type(data.lod) == "number" then
        engineSetModelLODDistance(allocated, data.lod)
    end
    if type(data.phys) == "number" then
        engineSetModelPhysicalPropertiesGroup(allocated, data.phys)
    end

    appliedAt[customId] = allocated
    outputDebugString("[mansion_guette] pcrypt aplicado id=" .. tostring(customId) .. " → engine " .. tostring(allocated), 3)
    return true
end

local function noteAllocation(customId, allocated)
    if not customId or not allocated or not GUETTE_IDS[customId] then
        return
    end
    local baseId = tonumber(cfg.baseModelId) or 1337
    if allocated == baseId or allocated == customId then
        return
    end
    allocById[customId] = allocated
    if decryptDone and appliedAt[customId] ~= allocated then
        applyToAllocated(customId)
    end
end

local function resolveAllocFromNewmodels(customId)
    local ok, alloc = pcall(function()
        return exports.newmodels_red:getAllocatedModelId(customId)
    end)
    if ok and tonumber(alloc) then
        noteAllocation(customId, tonumber(alloc))
        return true
    end
    return false
end

local function scanStreamedObjects()
    for customId in pairs(GUETTE_IDS) do
        resolveAllocFromNewmodels(customId)
    end
    for _, obj in ipairs(getElementsByType("object", root, true)) do
        local customId = getCustomId(obj)
        if customId and GUETTE_IDS[customId] then
            if not resolveAllocFromNewmodels(customId) then
                noteAllocation(customId, getElementModel(obj))
            end
        end
    end
end

local function tryApplyAll()
    scanStreamedObjects()
    for customId in pairs(plainById) do
        applyToAllocated(customId)
    end
end

local function finishDecrypt(ok)
    decryptDone = ok == true
    setElementData(localPlayer, "mansionGuette:pcryptReady", decryptDone, false)
    triggerServerEvent("mansion_guette:pcryptClientReady", localPlayer, decryptDone)
    if decryptDone then
        outputDebugString("[mansion_guette] pcrypt: descifrado OK", 3)
        tryApplyAll()
        setTimer(tryApplyAll, 500, 8)
    else
        outputDebugString("[mansion_guette] pcrypt: fallo al descifrar", 1)
    end
end

-- pDecrypt con rutas candidatas (basename como el loader oficial)
local function pDecryptFile(encName, kind, onDone)
    local candidates = { encName, "pcrypted/" .. encName }
    local i = 1

    local function tryNext()
        if i > #candidates then
            onDone(nil)
            return
        end
        local path = candidates[i]
        i = i + 1
        local started = pDecrypt(path, function(data)
            if type(data) == "string" and #data >= 12 and rwOk(kind, data) then
                onDone(data)
                return
            end
            outputDebugString(
                "[mansion_guette] decrypt malo " .. tostring(path)
                    .. " kind=" .. tostring(kind)
                    .. " len=" .. tostring(type(data) == "string" and #data or data)
                    .. " head=[" .. hex4(data) .. "]",
                2
            )
            tryNext()
        end)
        if started == false then
            tryNext()
        end
    end
    tryNext()
end

local function decryptAll()
    if type(pDecrypt) ~= "function" then
        outputDebugString("[mansion_guette] pDecrypt no disponible (falta key.pcrypt).", 1)
        finishDecrypt(false)
        return
    end

    local jobs = {}
    for _, row in ipairs(cfg.list or {}) do
        local id = tonumber(row.id)
        local pc = row.pcrypt
        if id and type(pc) == "table" and pc.dff and pc.txd then
            jobs[#jobs + 1] = {
                id = id,
                dff = pc.dff,
                txd = pc.txd,
                col = pc.col,
                lod = row.lodDistance,
                phys = row.physicalPropsGroup,
            }
        end
    end

    if #jobs == 0 then
        finishDecrypt(false)
        return
    end

    -- Coroutine como el loader oficial de mtaclub
    local cor
    cor = coroutine.create(function()
        for j = 1, #jobs do
            local job = jobs[j]
            local bag = { lod = job.lod, phys = job.phys }
            local order = {
                { key = "txd", enc = job.txd, kind = "txd" },
                { key = "dff", enc = job.dff, kind = "dff" },
                { key = "col", enc = job.col, kind = "col" },
            }

            for s = 1, #order do
                local item = order[s]
                if item.enc then
                    pDecryptFile(item.enc, item.kind, function(data)
                        if not data then
                            if item.kind == "col" then
                                -- COL opcional si el magic no matchea
                                bag[item.key] = nil
                                coroutine.resume(cor)
                                return
                            end
                            outputDebugString("[mansion_guette] pcrypt vacío: " .. tostring(item.enc), 1)
                            finishDecrypt(false)
                            coroutine.resume(cor)
                            return
                        end
                        bag[item.key] = data
                        coroutine.resume(cor)
                    end)
                    coroutine.yield()
                    if item.kind ~= "col" and not bag[item.key] then
                        return
                    end
                end
            end

            plainById[job.id] = bag
            outputDebugString(
                "[mansion_guette] decrypt id=" .. tostring(job.id)
                    .. " txd=" .. tostring(#bag.txd)
                    .. " dff=" .. tostring(#bag.dff),
                3
            )
        end
        finishDecrypt(true)
    end)
    coroutine.resume(cor)
end

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) ~= "object" then
        return
    end
    local el = source
    setTimer(function()
        if not isElement(el) then
            return
        end
        local customId = getCustomId(el)
        if customId and GUETTE_IDS[customId] then
            noteAllocation(customId, getElementModel(el))
        end
    end, 200, 1)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    if cfg.usePcrypt == true then
        decryptAll()
    else
        setElementData(localPlayer, "mansionGuette:pcryptReady", true, false)
        triggerServerEvent("mansion_guette:pcryptClientReady", localPlayer, true)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    plainById = {}
    allocById = {}
    appliedAt = {}
end)
