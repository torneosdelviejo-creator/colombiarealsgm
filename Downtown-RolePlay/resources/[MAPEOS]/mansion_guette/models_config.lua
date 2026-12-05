--[[
  Mansión Guette — dos piezas, mismo pivot.

  usePcrypt = true → solo .pcrypt al cliente; mesh en memoria (no DFF/TXD descargables).
  newmodels reserva el ID; models_pcrypt_client aplica engineLoad* tras decrypt.
]]

GuetteModelsCfg = {
    baseModelId = 1337,
    usePcrypt = true,

    kitToken = "modernhouse1",
    kitPrimary = "modernhouse1",
    kitParts = {
        "modernhouse2",
        "modernhouse1",
    },

    list = {
        {
            key = "modernhouse1",
            id = 51115,
            dff = "models/mh1.dff",
            txd = "models/mh1.txd",
            col = "models/mh1.col",
            pcrypt = {
                dff = "mh1.dff.pcrypt",
                txd = "mh1.txd.pcrypt",
                col = "mh1.col.pcrypt",
            },
            name = "Mansión Guette (mh1)",
            physicalPropsGroup = -1,
            applyColAfterDff = true,
            disableAutoFree = true,
            lodDistance = 400,
        },
        {
            key = "modernhouse2",
            id = 51116,
            dff = "models/mh2.dff",
            txd = "models/mh2.txd",
            col = "models/mh2.col",
            pcrypt = {
                dff = "mh2.dff.pcrypt",
                txd = "mh2.txd.pcrypt",
                col = "mh2.col.pcrypt",
            },
            name = "Mansión Guette (mh2)",
            physicalPropsGroup = -1,
            applyColAfterDff = true,
            disableAutoFree = true,
            lodDistance = 400,
        },
        {
            key = "puerta_mansion",
            id = 51117,
            dff = "models/puerta_mansion.dff",
            txd = "models/puerta_mansion.txd",
            col = "models/puerta_mansion.col",
            pcrypt = {
                dff = "puerta_mansion.dff.pcrypt",
                txd = "puerta_mansion.txd.pcrypt",
                col = "puerta_mansion.col.pcrypt",
            },
            name = "Puerta garaje Mansión Guette",
            physicalPropsGroup = -1,
            applyColAfterDff = true,
            disableAutoFree = true,
            lodDistance = 200,
        },
    },
}
