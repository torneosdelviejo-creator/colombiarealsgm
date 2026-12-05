-- Skins planas: skins/{id}.txd y skins/{id}.dff
-- Skins pcrypt: catalog/loader.lua (no usan este archivo)
-- Loader v3: headers DFF parcheados + cache=false en meta

local skins = {
    6,     -- Skin Ecopetrol
    -- 8 omitida: no está en meta.xml
    12,     -- [FACCIONES] [[EMS]] skinEms / 12
    13,     -- [VIP] skinsVip / 13
    15,     -- [FACCIONES] [[POLICIA]] skinPD / 15
    20,     -- Skin Transito
    36,     -- Skin Perma-David-leon
    40,     -- Catalogo-skin
    46,     -- Skin Perma-Kabrinha
    50,     -- [FACCIONES] [[MECA]] skinMeca / 50
    59,     -- [VIP] EL CABO JUAN MORILLO
    60,     -- Catalogo-skin
    63,     -- [FACCIONES] [[POLICIA]] skinPD / 63
    64,     -- [FACCIONES] [[POLICIA]] skinPD / 64
    66,     -- Skin Perma-Popeye-Recompensa-Staff
    67,     -- [FACCIONES] [[PROSEGUR]] 67-prosegur / 67
    73,     -- Catalogo-skin
    76,     -- Skin Perma-Nata-Recompensa-Staff
    79,     -- [FACCIONES] [[SkinsEJC]] ejc8 / 79
    83,     -- [FACCIONES] skinIlegal / 83
    84,     -- [FACCIONES] skinIlegal / 84
    95,     -- Catalogo-skin
    96,     -- [FACCIONES] [[SkinsEJC]] ejc7 / 96
    184,     -- [FACCIONES] [[SkinsEJC]] ejc7 / 184
    97,     -- Skin Perma-Habbi
    99,     -- [FACCIONES] [[POLICIA]] skinPD / 99
    101,     -- [FACCIONES] skinIlegal / 101
    105,     -- Skin Uniforme Preso
    112,     -- [VIP] skinsVip / 112
    119,     -- [FACCIONES] FACC ILEGAL
    120,     -- [FACCIONES] SCARFACE FACC ILEGAL
    121,     -- [FACCIONES] SKIN CCN
    -- 121 omitida: 121.dff no pasa engineReplaceModel (geometría/export inválido)
    122,     -- [FACCIONES] [[CATRINA]] 122-catrina / 122
    123,     -- [FACCIONES] SKIN CCN
    125,     -- [FACCIONES] skinIlegal / 125
    132,     -- [FACCIONES] [[SkinsEJC]] 132 / 132
    136,     -- [FACCIONES] skinIlegal / 136
    138,     -- [FACCIONES] [[EMS]] skinEms / 138
    142,     -- [FACCIONES] [[POLICIA]] skinPD / 142
    146,     -- [VIP] skinsVip / 146
    150,     -- [FACCIONES] [[POLICIA]] skinPD / 150
    168,     -- Skin-Bonice-Npc
    172,     -- [VIP] skinsVip / 172
    185,     -- [FACCIONES] skinIlegal / 185
    200,     -- [FACCIONES] skinIlegal / 200
    202,     -- Skin Perma-JoseMG
    206,     -- [FACCIONES] skinIlegal / 206
    221,     -- [FACCIONES] [[CATRINA]] 221-catrina / 221
    222,     -- [VIP] skinsVip / 222
    232,     -- [FACCIONES] [[MECA]] skinMeca / 232
    239,     -- [FACCIONES] [[CATRINA]] 239-catrina / 239
    242,     -- [VIP] skinsVip / 242
    253,     -- [FACCIONES] [[SkinsEJC]] ejc3 / 253
    254,     -- [FACCIONES] [[SkinsEJC]] ejcxd / 254
    57,     -- [FACCIONES] [[meca]] meca / 57
    58,     -- [FACCIONES] [[ejer]] ejer / 58
    255,     -- SKIN CJNG
    266,     -- [FACCIONES] [[POLICIA]] skinPD / 266
    268,     -- [FACCIONES] [[MECA]] skinMeca / 268
    272,     -- [FACCIONES] [[SkinsEJC]] ejc / 272
    274,     -- [FACCIONES] [[EMS]] skinEms / 274
    275,     -- [FACCIONES] [[EMS]] skinEms / 275
    276,     -- [FACCIONES] [[EMS]] skinEms / 276
    280,     -- [FACCIONES] [[POLICIA]] skinPD / 280
    281,     -- [FACCIONES] [[POLICIA]] skinPD / 281
    284,     -- [FACCIONES] [[POLICIA]] skinPD / 284
    289,     -- [FACCIONES] [[SkinsEJC]] skinejc9 / 289
    302,     -- [VIP] 302-high / 302
    305,     -- [FACCIONES] [[MECA]] skinMeca / 305
    307,     -- [FACCIONES] [[POLICIA]] skinPD / 307
    309,     -- [FACCIONES] [[MECA]] skinMeca / 309
    312,     -- [FACCIONES] [[POLICIA]] skinPD / 312
    16,      -- [FACCIONES] [[INTERASEO]] skinInteraseo / 16
    204,     -- [FACCIONES] Skin Tren Aragua / 204
    -- 131 omitida: skins/131.txd está corrupto (declara 6 texturas, solo 1 válida)
    23,      -- Skin Cartel De Medellin
    37,      -- Skin Tiendas Exito
    224,     -- Skin Facc Ilegal Trululu y Toto
    117,     -- SKIN FACCION ILEGAL ELN
    3,
    32,
    49,
    44,
    234,
    209, -- skin extraditable
    78,      -- [SKIN] skin_tony (maffb_1)
    87,      -- [SKIN] ByMalvaDonna_6
}

local currentSkinIndex = 1
local SKINS_PER_BATCH = 1
local BATCH_DELAY = 750
local START_DELAY = 8000
local failCount = 0
local okCount = 0

local function loadOneSkin(skinID)
    local txdPath = "skins/" .. skinID .. ".txd"
    local dffPath = "skins/" .. skinID .. ".dff"
    if not fileExists(txdPath) or not fileExists(dffPath) then
        outputDebugString("[SKINS v3] Faltan archivos skin " .. tostring(skinID), 1)
        failCount = failCount + 1
        return false
    end

    if type(engineStreamingRequestModel) == "function" then
        pcall(engineStreamingRequestModel, skinID)
    end

    local txd = engineLoadTXD(txdPath, true)
    if not txd then
        txd = engineLoadTXD(txdPath, false)
    end
    if not txd then
        outputDebugString("[SKINS v3] TXD no carga skin " .. tostring(skinID), 1)
        failCount = failCount + 1
        return false
    end
    engineImportTXD(txd, skinID)

    local dff = engineLoadDFF(dffPath, skinID)
    if not dff then
        dff = engineLoadDFF(dffPath)
    end
    if not dff then
        outputDebugString("[SKINS v3] DFF no carga skin " .. tostring(skinID), 1)
        failCount = failCount + 1
        return false
    end

    local replaced = engineReplaceModel(dff, skinID, false)
    if not replaced then
        dff = engineLoadDFF(dffPath, skinID) or engineLoadDFF(dffPath)
        if dff then
            replaced = engineReplaceModel(dff, skinID, true)
        end
    end
    if not replaced then
        outputDebugString("[SKINS v3] Replace fallo skin " .. tostring(skinID), 1)
        failCount = failCount + 1
        return false
    end

    okCount = okCount + 1
    return true
end

local function loadSkinBatch()
    local skinID = skins[currentSkinIndex]
    if not skinID then
        outputDebugString("[SKINS v3] Listo. OK=" .. tostring(okCount) .. " fallos=" .. tostring(failCount), 3)
        return
    end
    loadOneSkin(skinID)
    currentSkinIndex = currentSkinIndex + 1
    if skins[currentSkinIndex] then
        setTimer(loadSkinBatch, BATCH_DELAY, 1)
    else
        outputDebugString("[SKINS v3] Listo. OK=" .. tostring(okCount) .. " fallos=" .. tostring(failCount), 3)
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    outputDebugString("[SKINS v3] Carga progresiva (1 por lote)...", 3)
    setTimer(loadSkinBatch, START_DELAY, 1)
end)
