--[[ Mesas de fabricación CCN — facción 68 ]]

CcnFabricCfg = {
    factionId = 68,
    tableModel = 3383,
    targetProfile = "fabrica_ccn",
    targetOption = "abrir_fabrica",
    maxDistance = 2.0,
    objectIds = {
        ["ccn_fabric_1"] = true,
        ["ccn_fabric_2"] = true,
    },
    -- Solo estas recetas (ids de crp_fabricV2)
    allowedRecipes = {
        ak47 = true,
        cargador_ak47 = true,
    },
}
