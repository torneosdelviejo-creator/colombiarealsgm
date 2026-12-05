local objects = {
    12843,
    12944,
    5628,
    4003,
    5418,
    6364,
    5040,
    1341,
    3556,
    3655,
    7910,
    3601,
    5521,
}

local currentIndex = 1

local OBJECTS_PER_BATCH = 3
local BATCH_DELAY = 500
local START_DELAY = 5000

local function loadTextureBatch()

    for i = 1, OBJECTS_PER_BATCH do

        local objectID = objects[currentIndex]

        if not objectID then
            outputDebugString("[TEXTURAS] Todas las texturas cargadas.")
            return
        end

        local txd = engineLoadTXD("texturas/" .. objectID .. ".txd")

        if txd then
            engineImportTXD(txd, objectID)
        else
            outputDebugString("[TEXTURAS] No existe TXD para ID "..objectID, 2)
        end

        currentIndex = currentIndex + 1
    end

    if objects[currentIndex] then
        setTimer(loadTextureBatch, BATCH_DELAY, 1)
    end
end

addEventHandler("onClientResourceStart", resourceRoot,
    function()
        setTimer(loadTextureBatch, START_DELAY, 1)
    end
)