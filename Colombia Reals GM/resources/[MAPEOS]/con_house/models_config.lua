--[[
  Casa playa (con_house) — modelos custom vía newmodels_red.
  Misma idea que mansion_guette / concess.
]]

ConHouseModelsCfg = {
    baseModelId = 1337,
    kitToken = "con_house",
    kitPrimary = "casa_playa",
    kitParts = {
        "casa_playa",
    },

    list = {
        {
            key = "casa_playa",
            id = 51118,
            dff = "models/casa_playa.dff",
            txd = "models/casa_playa.txd",
            col = "models/casa_playa.col",
            name = "Casa playa",
            alphaTransparency = true,
            disableAutoFree = true,
            lodDistance = 400,
        },
    },
}
