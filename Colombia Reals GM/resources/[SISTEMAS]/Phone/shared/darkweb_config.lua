--[[ Dark Web — catálogo y puntos de entrega (Phone) ]]

Config = Config or {}

Config.DarkWeb = {
    npcSkin = 26,
    interactDistance = 3.5,
    mochilaItemId = 12,
    mochilaModel = 2081,
    mochilaName = "Mochila Dark Web",
    orderExpireMinutes = 45,
    oneActiveOrderPerPlayer = true,

    -- Aviso a policía (13) y EJC (1) sin blip en el mapa
    lawAlert = {
        enabled = true,
        factions = { 1, 13 },
        excludeBuyer = false,
        notifyType = "info",
        title = "Informacion",
        message = "Se reporta a una persona dirigiéndose a retirar un cargamento de procedencia desconocida.",
    },

    dropPoints = {
        { x = 2791.6328125, y = -1094.9912109375, z = 30.71875 },
        { x = 2684.3876953125, y = -1391.6318359375, z = 30.765008926392 },
        { x = 2628.123046875, y = -1599.5830078125, z = 12.584276199341 },
        { x = 2247.3642578125, y = -1813.224609375, z = 13.546875 },
        { x = 2165.1337890625, y = -1659.3056640625, z = 15.0859375 },
        { x = 1966.4599609375, y = -1589.8681640625, z = 13.573471069336 },
        { x = 1005.5283203125, y = -908.8642578125, z = 42.171249389648 },
        { x = 879.2099609375, y = -1118.048828125, z = 24.064393997192 },
        { x = 840.3056640625, y = -1267.9169921875, z = 14.143560409546 },
        { x = 1143.4169921875, y = -1343.16015625, z = 13.63627243042 },
        { x = 1544.5537109375, y = -2095.57421875, z = 25.515625 },
        { x = 1198.6591796875, y = -2152.619140625, z = 62.401851654053 },
        { x = 557.021484375, y = -1357.2734375, z = 15.234336853027 },
        { x = 672.244140625, y = -1431.0849609375, z = 14.858425140381 },
        { x = 1248.177734375, y = -1230.4052734375, z = 13.6796875 },
    },

    catalog = {
        -- Cultivo marihuana (shop maria)
        { id = "weed_seed", itemID = 82, itemValue = 1, itemValue2 = 1, name = "Semilla de Marihuana", description = "Semilla de marihuana para plantar.", price = 750000, category = "cultivo" },
        { id = "weed_seed", itemID = 82, itemValue = 1, itemValue2 = 1, name = "Semilla de Meta", description = "Semilla de meta para plantar.", price = 850000, category = "cultivo" },
        { id = "tray", itemID = 75, itemValue = 16, name = "Bandeja", description = "Sirve para enrollar hasta 16 porros.", price = 750000, category = "cultivo" },
        { id = "water_can", itemID = 182, itemValue = 8, name = "Regadera de plantas", description = "Regadera con agua para 8 plantas.", price = 600000, category = "cultivo" },
        { id = "scissors", itemID = 119, itemValue = 8, name = "Tijera", description = "Sirve para cultivar hasta 8 plantas.", price = 600000, category = "cultivo" },
        { id = "rolling_paper", itemID = 86, itemValue = 1, name = "Papel de enrollar", description = "Para armar porros.", price = 50000, category = "cultivo" },
        { id = "hammer", itemID = 155, itemValue = 16, name = "Martillo", description = "Herramienta · 16 usos.", price = 150000, category = "cultivo" },
        { id = "Flowerpot", itemID = 87, itemValue = 1, name = "Maceta", description = "Maceta para fabricar.", price = 150000, category = "cultivo" },
        
        -- Materiales (cargadoresPC)
        { id = "iron", itemID = 106, itemValue = 1, itemValue2 = 1, name = "Hierro", description = "Material de fabricación.", price = 189999, category = "materiales" },
        { id = "lead", itemID = 125, itemValue = 1, itemValue2 = 1, name = "Plomo", description = "Material de fabricación.", price = 194950, category = "materiales" },
        -- Partes de armas (necesarios)
        { id = "ak_stock", itemID = 110, itemValue = 1, name = "Culata AK47", description = "Parte de un arma.", price = 7500000, category = "armas" },
        { id = "ak_barrel", itemID = 112, itemValue = 1, name = "Cañon AK47", description = "Parte de un arma.", price = 7500000, category = "armas" },
        { id = "colt_barrel", itemID = 113, itemValue = 1, name = "Cañon Colt", description = "Parte de un arma.", price = 2500000, category = "armas" },
        { id = "colt_grip", itemID = 114, itemValue = 1, name = "Culeta Colt", description = "Parte de un arma.", price = 2500000, category = "armas" },
        { id = "tec9_body", itemID = 120, itemValue = 1, name = "Cuerpo tec9", description = "Parte de un arma.", price = 5000000, category = "armas" },
        { id = "tec9_barrel", itemID = 122, itemValue = 1, name = "Cañon tec9", description = "Parte de un arma.", price = 5000000, category = "armas" },
        -- Robos (maletín D1 + herramientas de hackeo)
        { id = "maletin_robo", itemID = 124, itemValue = 1, name = "Maletin", description = "Maletín para guardar el botín de un robo.", price = 1500000, category = "robos" },
        { id = "portatil_hackeo", itemID = 171, itemValue = 1, name = "Portátil de Hackeo", description = "Portátil especializado para hackear sistemas (asalto al barco).", price = 2500000, category = "robos" },
        { id = "usb_hackeo", itemID = 172, itemValue = 1, name = "USB de Hackeo", description = "USB con software de intrusión para usar junto al portátil.", price = 1500000, category = "robos" },

    },
}

DarkWebCatalog = DarkWebCatalog or {}

function DarkWebCatalog.getConfig()
    return Config.DarkWeb or {}
end

function DarkWebCatalog.getProducts()
    local cfg = DarkWebCatalog.getConfig()
    return cfg.catalog or {}
end

function DarkWebCatalog.findProduct(productId)
    productId = tostring(productId or "")
    for _, row in ipairs(DarkWebCatalog.getProducts()) do
        if tostring(row.id) == productId then
            return row
        end
    end
    return nil
end

function DarkWebCatalog.pickDropPoint()
    local points = DarkWebCatalog.getConfig().dropPoints or {}
    if #points == 0 then
        return nil
    end
    return points[math.random(1, #points)]
end
