MeshShopConfig = {
    pricePerChangedSlot = 400000,

    markers = {
        { 983.5830078125, -1603.5751953125, 13.951874732971, "Tienda de ropa" },
    },

    --- Cámara fija en preview (zoom con rueda, sin girar con arrastre)
    previewCamera = {
        cam = { 989.9808349609, -1603.0401611328, 14.9419870377 },
        look = { 890.7403564453, -1610.4842529297, 5.1482892036 },
        roll = 0,
        fov = 70,
        zoom = 1.0,
        zoomMin = 0.5,
        zoomMax = 2.0,
        fixed = true,
    },

    --- Solo skins civiles mesh
    allowedSkins = { [7] = true, [9] = true },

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
        bg = { 0, 0, 0 },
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
        success = { 72, 196, 120 },
    },
}

function MeshShopConfig.isAllowedSkin(modelId)
    return MeshShopConfig.allowedSkins[tonumber(modelId) or 0] == true
end

function MeshShopConfig.getPricePerSlot()
    return tonumber(MeshShopConfig.pricePerChangedSlot) or 500
end
