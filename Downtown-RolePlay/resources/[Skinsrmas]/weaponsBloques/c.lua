local weapons = {
    355, -- AK47
    336,
    367,
    346,
    -- 348 omitido: choca con [GM]/armas (Deagle/USP). Un solo dueño del modelId.
    356,
    335,
    326,
    349,
    351,
    372,
    352,
}

local currentIndex = 1

local WEAPONS_PER_BATCH = 2
local BATCH_DELAY = 500
local START_DELAY = 8000

local function loadWeaponBatch()

    for i = 1, WEAPONS_PER_BATCH do

        local weaponID = weapons[currentIndex]

        if not weaponID then
            outputDebugString("[ARMAS] Todas las armas cargadas.")
            return
        end

        local txd = engineLoadTXD("models/" .. weaponID .. ".txd")

        if txd then
            engineImportTXD(txd, weaponID)
        end

        local dff = engineLoadDFF("models/" .. weaponID .. ".dff")

        if dff then
            engineReplaceModel(dff, weaponID)
        end

        currentIndex = currentIndex + 1
    end

    if weapons[currentIndex] then
        setTimer(loadWeaponBatch, BATCH_DELAY, 1)
    end
end

addEventHandler(
    "onClientResourceStart",
    resourceRoot,
    function()
        setTimer(loadWeaponBatch, START_DELAY, 1)
    end
)