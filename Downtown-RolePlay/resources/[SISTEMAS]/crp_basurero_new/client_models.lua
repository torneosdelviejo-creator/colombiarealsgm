local MODEL = 17689
local BASE = "files/models/17689"

local function applyModel()
    local txd = engineLoadTXD(BASE .. ".txd")
    if txd then
        engineImportTXD(txd, MODEL)
    end
    local dff = engineLoadDFF(BASE .. ".dff", MODEL)
    if dff then
        engineReplaceModel(dff, MODEL)
    end
    local col = engineLoadCOL(BASE .. ".col")
    if col then
        engineReplaceCOL(col, MODEL)
    end
    engineSetModelLODDistance(MODEL, 300)
end

local function restoreModel()
    engineRestoreModel(MODEL)
    engineRestoreCOL(MODEL)
    engineRestoreModel(17679)
end

addEventHandler("onClientResourceStart", resourceRoot, applyModel)
addEventHandler("onClientResourceStop", resourceRoot, restoreModel)
