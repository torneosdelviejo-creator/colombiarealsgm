MeshTattooShopConfig = {
    pricePerCategory = 800,

    markers = {
        {
            -201.998046875,
            -6.76953125,
            1002.2734375,
            "Estudio de tatuajes",
            interior = 17,
            dimension = 2043,
        },
    },

    allowedSkins = { [7] = true, [9] = true },

    --- Cámara fija en preview (zoom con rueda, sin girar con arrastre)
    previewCamera = {
        cam = { -205.1732940674, -9.5332679749, 1003.5774536133 },
        look = { -140.0307159424, 62.2768096924, 979.0875244141 },
        roll = 0,
        fov = 70,
        zoom = 1.0,
        zoomMin = 0.5,
        zoomMax = 2.0,
        fixed = true,
    },

    --- Marcador visual en mundo (`dx_world_markers`): checkpoint + etiqueta.
    worldMarkers = {
        enabled = true,
        labelScale = 1.05,
        labelColor = { 255, 255, 255, 245 },
        auraRGB = { 220, 20, 20 },
        maxDrawDist = 38,
        floorAuraDist = 26,
        zOffset = 1.35,
        bounce = 0.18,
        showFloorAura = true,
    },

    theme = {
        panel = { 14, 14, 17 },
        card = { 20, 20, 24 },
        cardHover = { 30, 30, 35 },
        accent = { 220, 20, 20 },
        accentHover = { 235, 32, 28 },
        accentSoft = { 220, 20, 20, 45 },
        text = { 245, 245, 248 },
        textDim = { 150, 150, 156 },
        muted = { 150, 150, 156 },
        border = { 255, 255, 255 },
        shadow = { 0, 0, 0 },
    },
}

function MeshTattooShopConfig.isAllowedSkin(modelId)
    return MeshTattooShopConfig.allowedSkins[tonumber(modelId) or 0] == true
end

function MeshTattooShopConfig.getPrice()
    return tonumber(MeshTattooShopConfig.pricePerCategory) or 800
end
