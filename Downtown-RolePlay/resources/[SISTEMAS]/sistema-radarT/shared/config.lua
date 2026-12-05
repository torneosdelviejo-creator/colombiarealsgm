--[[
    crp_radar — configuración compartida.
    Valores visuales migrados desde sqh_custom/settings.lua (solo apariencia).
]]

Config = {
    map = {
        theme = "default",
        worldSize = 6000,
        -- Para cambiar el mapa: reemplaza radar.png o apunta 'path' a tu imagen.
        themes = {
            default = { path = "assets/images/radar.png" },
            gtav    = { path = "assets/images/map_gtav.png" },
            dark    = { path = "assets/images/map_dark.png" },
        },
    },

    radar = {
        enabled = true,
        requireVehicle = true,

        size = 0.7,
        -- Margen en píxeles base 1920×1080 (se escala automáticamente).
        margin = 35,
        position = 7,
        format = "square",
        -- Unidades del mundo visibles a lo ancho del radar (menor = más zoom).
        viewUnits = 850,
        -- Escala interna del render target (1 = pantalla; >1 más nítido pero más costoso).
        renderScale = 1.0,
        mapQuality = 1,
        minimapQuality = 1,
        detailLevel = 2,

        -- Perspectiva 3D OFF por defecto (mejor FPS). El jugador puede activarla en /panelradar.
        perspective = {
            enabled = false,
            intensity = 0.4,
            aspectRatio = 180 / 330,
            zoom = 12,
            arrowAnchorY = 0.65,
            mapCalibrateX = 0.0,
            mapCalibrateY = -0.001,
        },

        waterColor = { 18, 20, 23 },
        outlineColor = { 17, 16, 17, 255 },
        routeLineWidth = 4,
        routeLineColor = { 220, 42, 42, 245 },
        routeOutlineColor = { 70, 8, 8, 220 },
        routeOutlineExtra = 2,

        maskRectPath = "assets/images/mask_rec.png",
        maskCirclePath = "assets/images/mask.png",
        maskOctagonPath = "assets/images/mask_hexa.png",
        cornerCoverPath = "assets/images/corner_cover.png",
        overlayPath = "assets/images/overlay.png",
        playerArrowPath = "assets/images/player_arrow.png",
        playerArrowSize = 26,
        -- Fondo del minimapa cuando el formato es cuadrado.
        squareBgPath = "assets/images/radar_square_bg.png",
        -- Posición vertical de la flecha en modo 2D (0.5 = centro).
        arrowAnchorY2D = 0.5,
    },

    blips = {
        maxDrawDistance = 6000,
        scanInterval = 1000,
        -- En F11 se ignoran getBlipVisibleDistance cortos (ej. airdrop 300 u).
        bigmapMaxDistance = 6000,
        -- Tamaño base de iconos en el minimapa (píxeles lógicos 1920×1080).
        minimapSize = 22,
        -- Tamaño cuando detailLevel = 1 (menos blips, iconos un poco más pequeños).
        minimapSizeMinimal = 14,
        -- Tamaño de iconos en el mapa grande (F11).
        bigmapSize = 32,
        iconPath = "assets/blips/%d.png",
    },

    gps = {
        heuristicWeight = 1.3,
        maxExpansions = 60000,
        strayDistance = 35,
        recalcInterval = 1500,
    },

    -- Zonas estáticas (safe zones, territorios). API dinámica: createRadarZone.
    zones = {
    },

    -- Blips personalizados (POIs) propios del radar. Admiten cualquier icono de
    -- assets/blips/ (incluidos los > 63 que createBlip no soporta).
    -- Opcional: replaceNativeIcon + replaceRadius ocultan el blip nativo de ese
    -- icono que exista dentro del radio (para "reemplazar" un blip por defecto).
    
    customBlips = {
        -- SURA / Emergencia. replaceNativeIcon oculta el blip nativo 22 (hospital)
        -- que GTA crea junto a este punto.
        {
            name = "Sura - Emergencia",
            x = 1180.2,
            y = -1334.5,
            z = 14.1,
            icon = 70,
            replaceNativeIcon = 22,
            replaceRadius = 40,
        },

        { name = "Tránsito",                          x = 1242.125, y = -1830.0947265625, z = 13.5, icon = 34 },
        { name = "Bancolombia",                       x = 1716.0241699219, y = -1750.1871337891, z = 13.8, icon = 40 },
        { name = "Bancolombia",                       x = 938.51055908203, y = -1679.3798828125, z = 13.7, icon = 40 },
        { name = "Paintball",                         x = 1483.279296875, y = -2256.8466796875, z = 13.546875, icon = 56 },
        { name = "Trabajos públicos",                 x = 1801.7421875, y = -2005.087890625, z = 13.5, icon = 11 },
        { name = "Pizza",                             x = 2100.5, y = -1806.4, z = 13.5, icon = 53 },
        { name = "Taxi Reals",                        x = 2483.7, y = -2105.1, z = 13.5, icon = 71 },
        { name = "Mecanicos Reals",                   x = 1033.2, y = -1039.7, z = 31.6, icon = 72 },
        { name = "Bancolombia Reals",                 x = 1460.7, y = -1034.2, z = 23.6, icon = 73 },
        { name = "Prospectores Reals",                x = 1540.7, y = -1017.8, z = 24.0, icon = 74 },
        { name = "Concesionario de Autos Reals",      x = 1771.6, y = -1118.3, z = 25.1, icon = 75 },
        { name = "Edificio Reals",                    x = 1786.6, y = -1303.5, z = 13.6, icon = 76 },
        { name = "Joyería Reals",                     x = 1822.6, y = -1437.3, z = 13.6, icon = 36 },
        { name = "Motel Reals",                       x = 2219.5, y = -1143.7, z = 25.7, icon = 77 },
        { name = "Ejercito Militar de Colombia Reals", x = 2947.2, y = -684.8,  z = 1.4,  icon = 79 },
        { name = "Policia Nacional de Colombia Reals", x = 1536.5, y = -1675.3, z = 13.3, icon = 78 },
        { name = "Ayuntamiento de Colombia Reals",    x = 1475.3, y = -1737.8, z = 13.5, icon = 80 },
        { name = "Tienda de Ropa",                    x = 1001.1884765625, y = -1586.03515625, z = 13.553437232971, icon = 6 },
        { name = "Fabrica",                           x = 1390.8642578125, y = 379.2177734375, z = 19.789306640625, icon = 32 },
        { name = "Trabajo de lechero",                x = -1061.352, y = -1205.545, z = 129.756, icon = 82 },
        { name = "Comprador de leche",                x = 263.309, y = 21.981, z = 3.433, icon = 82 },

        -- Talleres de Reparación (varias ubicaciones).
        { name = "Talleres de Reparación", x = 2064.25,  y = -1831.90, z = 12.54,  icon = 19 },
        { name = "Talleres de Reparación", x = -2.64,    y = 1362.62,  z = 7.97,   icon = 19 },
        { name = "Talleres de Reparación", x = -653.36,  y = 954.13,   z = 11.22,  icon = 19 },
        { name = "Talleres de Reparación", x = 1144.65,  y = -929.54,  z = 42.30,  icon = 19 },
        { name = "Talleres de Reparación", x = 409.76,   y = -1319.55, z = 14.02,  icon = 19 },
        { name = "Talleres de Reparación", x = 1144.37,  y = -1362.5,  z = 12.90,  icon = 19 },
        { name = "Talleres de Reparación", x = 1031.07,  y = -1936.91, z = 12.20,  icon = 19 },
        { name = "Talleres de Reparación", x = 2430.36,  y = -1774.55, z = 12.70,  icon = 19 },
        { name = "Talleres de Reparación", x = 2910.57,  y = -804.70,  z = 10.14,  icon = 19 },
        { name = "Talleres de Reparación", x = 1954.17,  y = -2238.41, z = 12.75,  icon = 19 },
        { name = "Talleres de Reparación", x = 2529.49,  y = -2121.94, z = 12.82,  icon = 19 },
        { name = "Talleres de Reparación", x = -1093.47, y = -1213.94, z = 128.47, icon = 19 },
    },
}

Config.positions = {
    [1] = { x = "left",   y = "top" },
    [2] = { x = "center", y = "top" },
    [3] = { x = "right",  y = "top" },
    [4] = { x = "left",   y = "center" },
    [5] = { x = "center", y = "center" },
    [6] = { x = "right",  y = "center" },
    [7] = { x = "left",   y = "bottom" },
    [8] = { x = "center", y = "bottom" },
    [9] = { x = "right",  y = "bottom" },
}

function Config.getActiveTheme()
    return Config.map.themes[Config.map.theme] or Config.map.themes.default
end
