--[[
  Interiores custom (newmodels_red).
  garaje_premium = ID 51120 (después de con_house 51118).
]]

InteriorsModelsCfg = {
    baseModelId = 1337,

    list = {
        {
            key = "garaje_premium",
            id = 51120,
            dff = "models/garaje_premium.dff",
            txd = "models/garaje_premium.txd",
            col = "models/garaje_premium.col",
            name = "Garaje premium",
            alphaTransparency = true,
            disableAutoFree = true,
            lodDistance = 300,
            lighting = {
                enabled = true,
                timeHour = 0,
                timeMinute = 30,
                freezeTime = true,
                skyPeriod = "night",
                matchInterior = 15,
                matchX = 111.9658203125,
                matchY = -1385.783203125,
                matchZ = 1086.9466552734,
                matchRadius = 90,
            },
        },
    },
}
