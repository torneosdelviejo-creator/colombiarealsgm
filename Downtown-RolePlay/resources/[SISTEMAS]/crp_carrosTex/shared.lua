--[[
    Sistema-SkinVeh — config compartida
    IDs consecutivos 1..N por modelo (orden alfabetico de DDS).
    Para agregar skins: pon el .dds en Files/Modelos/Desing/{modelo}/,
    agregalo aqui y en meta.xml.
]]

SKINVEH = {
    DATA_KEY = "vehskin",          -- elementData: id de skin (0 = default)
    VEHID_KEYS = { "vehicleID", "idveh", "dbid" }, -- claves de ID persistente
    MODEL_PATH = "Files/Modelos/Default/",
    DESIGN_PATH = "Files/Modelos/Desing/",

    -- Textura del TXD a reemplazar por modelo
    TARGETS = {
        [470] = { "bodybypaul98" },
        [497] = { "body" },
        [523] = { "Plot3" },
        [579] = { "body_template" },
        [597] = { "body_template" },
        [80024] = { "pd" }, -- PDDUC (newmodels / crp_vehicle_models)
    },

    -- Skins por modelo: id consecutivo → archivo (sin ruta)
    SKINS = {
        [470] = {
            [1] = "ejc.dds",
            [2] = "pd.dds",
        },
        [497] = {
            [1] = "hpejc.dds",
            [2] = "hppd.dds",
        },

        [579] = {
            [1]  = "ba.dds",
            [2]  = "cdc.dds",
            [3]  = "cdj.dds",
            [4]  = "cdm.dds",
            [5]  = "cds.dds",
            [6]  = "crips.dds",
            [7]  = "mfc.png",
            [8]  = "mfi.png",
            [9]  = "mr.png",
            [10] = "pb.png",
            [11] = "ykz.png",
            [12] = "fmv.png",
            [13] = "tda.png",
            [14] = "cdg.png",
            [15] = "crps.png",
            [16] = "6.5.png",
            [17] = "pd.png",
        },
        [597] = {
            [1] = "ejc.png",
            [2] = "pd.png",
        },
        [80024] = {
            [1] = "ejc.png",
            [2] = "pd.png",
            [3] = "sura.png",
            [4] = "tst.png",
        },
    },
}

--- Modelo real (custom newmodels). Sin esto, 80024 se ve como 586 (Wayfarer).
function SkinVeh_getVehicleModel(vehicle)
    if not isElement(vehicle) then
        return nil
    end
    local nm = exports.newmodels_red
    if nm then
        if nm.getElementCustomModel then
            local ok, customId = pcall(function()
                return nm:getElementCustomModel(vehicle)
            end)
            if ok and tonumber(customId) then
                return tonumber(customId)
            end
        end
        if nm.getElementModel then
            local ok, mid = pcall(function()
                return nm:getElementModel(vehicle)
            end)
            if ok and tonumber(mid) then
                return tonumber(mid)
            end
        end
    end
    return getElementModel(vehicle)
end

function SkinVeh_getModels()
    local list = {}
    for model in pairs(SKINVEH.SKINS) do
        list[#list + 1] = model
    end
    table.sort(list)
    return list
end

function SkinVeh_hasModel(model)
    return SKINVEH.SKINS[model] ~= nil
end

function SkinVeh_getSkinFile(model, skinId)
    local pack = SKINVEH.SKINS[model]
    if not pack then return nil end
    local file = pack[skinId]
    if not file then return nil end
    return SKINVEH.DESIGN_PATH .. model .. "/" .. file
end

function SkinVeh_getMaxSkin(model)
    local pack = SKINVEH.SKINS[model]
    if not pack then return 0 end
    local maxId = 0
    for id in pairs(pack) do
        if id > maxId then maxId = id end
    end
    return maxId
end

function SkinVeh_getTargets(model)
    return SKINVEH.TARGETS[model] or { "remap*" }
end

function SkinVeh_getPersistentId(vehicle)
    if not isElement(vehicle) then return nil end
    for i = 1, #SKINVEH.VEHID_KEYS do
        local v = getElementData(vehicle, SKINVEH.VEHID_KEYS[i])
        local n = tonumber(v)
        if n and n > 0 then
            return n
        end
    end
    return nil
end

function SkinVeh_skinLabel(model, skinId)
    local pack = SKINVEH.SKINS[model]
    if not pack or not pack[skinId] then return tostring(skinId) end
    return (pack[skinId]:gsub("%.%w+$", "")):upper()
end
