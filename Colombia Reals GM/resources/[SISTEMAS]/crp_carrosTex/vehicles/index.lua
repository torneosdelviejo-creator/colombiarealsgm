--[[
    Indice de skins por modelo (mismo orden que shared.lua).
    Carpeta de imagenes: Files/Modelos/Desing/{modelo}/
    Al agregar un DDS nuevo:
      1) Copialo a Desing/{modelo}/
      2) Agrega la entrada en shared.lua (SKINVEH.SKINS)
      3) Agrega <file src="..."> en meta.xml
      4) restart Sistema-SkinVeh
]]

return {
    [470] = {
        target = "bodybypaul98",
        skins = { [1] = "ejc.dds", [2] = "pd.dds" },
    },
    [497] = {
        target = "body",
        skins = { [1] = "hpejc.dds", [2] = "hppd.dds" },
    },
    [523] = {
        target = "Plot3",
        skins = { [1] = "ejc.dds", [2] = "pd.dds", [3] = "sura.dds", [4] = "tst.dds" },
    },
    [579] = {
        target = "body_template",
        skins = {
            [1] = "ba.dds",
            [2] = "cdc.dds",
            [3] = "cdj.dds",
            [4] = "cdm.dds",
            [5] = "cds.dds",
            [6] = "crips.dds",
            [7] = "mfc.png",
            [8] = "mfi.png",
            [9] = "mr.png",
            [10] = "pb.png",
            [11] = "ykz.png",
            [12] = "fmv.png",
            [13] = "tda.png",
            [14] = "cdg.png",
            [15] = "crps.png",
            [16] = "6.5.png",
        },
    },
    [597] = {
        target = "plot_hilux2023",
        skins = { [1] = "ejc.dds", [2] = "pd.dds" },
    },
}
