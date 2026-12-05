
 txdReplace = {
    ["napoles"] = {9482},
}

function onResourceStart()
    for i, v in pairs(txdReplace) do
        local txd = engineLoadTXD(i..".txd")
        engineImportTXD(txd, txdReplace[i][1])
        if fileExists(i..".dff") then
            local dff = engineLoadDFF(i..".dff", txdReplace[i][1])
            engineReplaceModel(dff, txdReplace[i][1])
        end
        if fileExists(i..".col") then
            local col = engineLoadCOL(i..".col")
            engineReplaceCOL(col, txdReplace[i][1])
        end
    end
end
addEventHandler("onClientResourceStart", resourceRoot, onResourceStart)
