txd = engineLoadTXD ( "h_s_mod.txd" )
engineImportTXD ( txd, 5708 )
col = engineLoadCOL ( "h_s_mod.col" )
engineReplaceCOL ( col, 5708 )
dff = engineLoadDFF ( "h_s_mod.dff", 0 )
engineReplaceModel ( dff, 5708 )



engineSetModelLODDistance(5708,1857,4861, 900000000000000000000000000000000000000000000000000000000000000000000000000)








-- Onde estiver ID, coloque o ID do objeto que você quer substituir.
-- Onde estiver NOME, você coloca o nome dos arquivos na pasta "Skins".
-- No engineSetModelLODDistance você coloca a ID do objeto, logo em seguida a distância que você quer que ele renderize, o máximo permitido pelo MTA é 170.