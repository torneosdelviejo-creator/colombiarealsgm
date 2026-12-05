--[[
  Apartamentos Isla Filipinas — edificio + ascensor con contraseña.
]]

AptosCfg = {
    buildingName = "Edificio Isla Filipinas",
    interior = 0,
    dimension = 0,

    -- Radio del hueco / zona frente a puertas
    shaftRadius = 4.5,
    floorZTolerance = 4.0,

    -- Offset medio de las puertas desde el eje + empuje hacia el pasillo
    -- (calculado de doors_config: puerta1/puerta2)
    doorFront = {
        midX = 0.30075,
        midY = -0.74375,
        push = 1.6,
    },

    -- Ejes por piso (mismos del ascensor)
    floors = {
        pb = { x = -3431.6628, y = -2408.2869, z = 1.9925209 },
        ["1"] = { x = -3431.5532, y = -2408.3228, z = 10.299387 },
        ["2"] = { x = -3431.5532, y = -2408.3228, z = 15.752324 },
        ["3"] = { x = -3431.5532, y = -2408.3228, z = 21.205261 },
        ["4"] = { x = -3431.5532, y = -2408.3228, z = 26.658198 },
        ["5"] = { x = -3431.5532, y = -2408.3228, z = 32.111135 },
        ["6"] = { x = -3431.5532, y = -2408.3228, z = 37.492077 },
        ["7"] = { x = -3431.5532, y = -2408.3228, z = 42.937016 },
        ["8"] = { x = -3431.5532, y = -2408.3228, z = 48.397953 },
        ["9"] = { x = -3431.5532, y = -2408.3228, z = 53.866886 },
        ["10"] = { x = -3431.5532, y = -2408.3228, z = 59.327824 },
        ["11"] = { x = -3431.5532, y = -2408.3228, z = 64.700706 },
        ["12"] = { x = -3431.5532, y = -2408.3228, z = 70.145638 },
        ["13"] = { x = -3431.5532, y = -2408.3228, z = 75.614586 },
        ["14"] = { x = -3431.5532, y = -2408.3228, z = 81.075523 },
        ["15"] = { x = -3431.5532, y = -2408.3228, z = 86.536461 },
        ["16"] = { x = -3431.5532, y = -2408.3228, z = 91.893364 },
        ["17"] = { x = -3431.5532, y = -2408.3228, z = 97.354301 },
        ["18"] = { x = -3431.5532, y = -2408.3228, z = 102.80724 },
        ["19"] = { x = -3431.5532, y = -2408.3228, z = 108.27619 },
        oficinas = { x = -3431.5532, y = -2408.3228, z = 113.71939 },
    },

    apartmentFloors = {
        "1", "2", "3", "4", "5", "6", "7", "8", "9", "10",
        "11", "12", "13", "14", "15", "16", "17", "18", "19",
        "oficinas",
    },

    publicFloors = {
        pb = true,
    },

    defaultSalePrice = 250000,
    minPasswordLen = 4,
    maxPasswordLen = 24,
    passwordSalt = "isla_cossi_v1",

    openKey = "e",
    ownerCommand = "edificio",
    passwordCommand = "aptoclave",
    maxBuildingManagers = 5,
}
