-- Copia de la skin de vaca que en este servidor carga crp_core (modelo 124).
-- El encargado (73) y el comprador (221) son skins normales de GTA: no tienen archivo propio.
addEventHandler("onClientResourceStart", resourceRoot, function()
    if not fileExists("skins/124.txd") or not fileExists("skins/124.dff") then
        return
    end
    local txd = engineLoadTXD("skins/124.txd")
    local dff = engineLoadDFF("skins/124.dff")
    if txd then
        engineImportTXD(txd, 124)
    end
    if dff then
        engineReplaceModel(dff, 124)
    end
end)
