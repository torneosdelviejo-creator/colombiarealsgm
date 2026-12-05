local files = {
    { "white_1.txd.pcrypt", 2044 },
    { "420_2.txd.pcrypt", 2035 },
    { "blessd_2.txd.pcrypt", 2045 },
    { "red_1.txd.pcrypt", 2036 },
    { "cap_1.dff.pcrypt", 2044 },
    { "cap_1.dff.pcrypt", 2036 },
    { "cap_2.dff.pcrypt", 2035 },
    { "cap_2.dff.pcrypt", 2045 },
}

local plainFiles = {}

local function loadModel(file, data, model)
    local ext = file:match("^.+(%..+)%..+$")
    if ext == ".dff" then
        local dff = engineLoadDFF(data)
        if dff then
            engineReplaceModel(dff, model)
        end
    elseif ext == ".txd" then
        local txd = engineLoadTXD(data)
        if txd then
            engineImportTXD(txd, model)
        end
    elseif ext == ".col" then
        local col = engineLoadCOL(data)
        if col then
            engineReplaceCOL(col, model)
        end
    end
end

local function loadPlainFile(file, model)
    local ext = file:match("^.+(%..+)$")
    if ext == ".dff" then
        local dff = engineLoadDFF(file)
        if dff then
            engineReplaceModel(dff, model)
        else
            outputDebugString("[caps_wmerch_2] No se pudo cargar DFF: " .. tostring(file), 1)
        end
    elseif ext == ".txd" then
        local txd = engineLoadTXD(file)
        if txd then
            engineImportTXD(txd, model)
        else
            outputDebugString("[caps_wmerch_2] No se pudo cargar TXD: " .. tostring(file), 1)
        end
    elseif ext == ".col" then
        local col = engineLoadCOL(file)
        if col then
            engineReplaceCOL(col, model)
        else
            outputDebugString("[caps_wmerch_2] No se pudo cargar COL: " .. tostring(file), 1)
        end
    end
end

local function loadAllModels()
    if type(pDecrypt) == "function" then
        local idx = 1
        local function nextEncrypted()
            local row = files[idx]
            if not row then
                for _, plain in ipairs(plainFiles) do
                    loadPlainFile(plain[1], plain[2])
                end
                collectgarbage()
                return
            end
            idx = idx + 1
            pDecrypt(row[1], function(data)
                loadModel(row[1], data, row[2])
                nextEncrypted()
            end)
        end
        nextEncrypted()
    else
        outputDebugString("[caps_wmerch_2] pDecrypt no disponible. No se cargaron modelos pcrypt.", 1)
        for _, plain in ipairs(plainFiles) do
            loadPlainFile(plain[1], plain[2])
        end
    end
end

loadAllModels()

-- Puente de compatibilidad: algunos scripts aún disparan este evento.
-- Redirige al sistema nuevo de accesorios y evita errores de "event is not added clientside".
addEvent("caps_wmerch:useItemEquip", true)
addEventHandler("caps_wmerch:useItemEquip", root, function(modelKey)
    if isElement(localPlayer) then
        triggerEvent("accesorios:equipFromItem", localPlayer, tostring(modelKey or ""))
    end
end)
