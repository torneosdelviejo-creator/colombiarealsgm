txd = engineLoadTXD("MPG_AQV2.txd", 1901 )
engineImportTXD(txd, 1901)
dff = engineLoadDFF("MPG_AQV2.dff", 1901 )
engineReplaceModel(dff, 1901)
col = engineLoadCOL ( "MPG_AQV2.col" )
engineReplaceCOL ( col, 1901 )
engineSetModelLODDistance(1901, 500)

txd = engineLoadTXD("MPG_AQV1.txd", 1491 )
engineImportTXD(txd, 1491)
dff = engineLoadDFF("MPG_AQV1.dff", 1491 )
engineReplaceModel(dff, 1491)
col = engineLoadCOL ( "MPG_AQV1.col" )
engineReplaceCOL ( col, 1491 )
engineSetModelLODDistance(1491, 500) --ID do objeto e a distância que ele irá carregar - distancia está como 500

