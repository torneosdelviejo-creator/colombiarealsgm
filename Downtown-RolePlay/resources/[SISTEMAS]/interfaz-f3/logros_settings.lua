--[[
    Logros semanales F3 — SOLO facciones ilegales (tipo 3 mafia, 4 cartel, 5 ganga).

    Edita metas (goal), XP y recompensas (money + items) aqui.
    Semana: lunes 00:00 hora Colombia (UTC-5).
]]

F3LogrosSettings = {
    allowedTypes = {
        [3] = true, -- mafia
        [4] = true, -- cartel
        [5] = true, -- ganga
    },

    lore = "Nacidos en las calles y forjados entre patrullas y traicion. Completen actos ilegales esta semana, suban de nivel y cobren el botin. No hay salida del ghetto: solo poder dentro de el.",

    -- XP que pide cada nivel (nivel 4 = 160, como el anillo de referencia)
    xpForLevel = function(level)
        level = math.max(1, tonumber(level) or 1)
        return 80 + (level * 20)
    end,

    rankTitles = {
        { min = 1,  title = "Recluta" },
        { min = 3,  title = "Soldado" },
        { min = 5,  title = "Sicario" },
        { min = 7,  title = "Capo" },
        { min = 9,  title = "Padrino" },
        { min = 12, title = "Leyenda" },
    },

    -- XP extra por cada acto (ademas del XP al completar el logro)
    xpPerAct = 2,

    -- Recompensas extra al subir de nivel (se entregan automaticamente)
    levelRewards = {
        [5]  = { money = 8000000,  items = { { item = 56, val = 1, qty = 5, name = "Vendas" } } },
        [8]  = { money = 15000000, items = { { item = 46, val = 1, qty = 1, name = "Chaleco Antibalas" } } },
        [12] = { money = 30000000, items = { { item = 47, val = 1, qty = 1, name = "Kit de Ganzuas" }, { item = 46, val = 1, qty = 2, name = "Chaleco Antibalas" } } },
    },

    --
    -- acts: goal = cantidad semanal, money = efectivo limpio, items = inventario
    -- item 36 = Dinero Sucio (val = monto), 46 = Chaleco, 47 = Kit Ganzuas, 56 = Vendas, 129 = Ganzua
    --
    acts = {
        {
            id = "joyeria",
            name = "Robos a joyeria",
            desc = "Saquea vitrinas de la joyeria de Chamberlain Hills.",
            goal = 30,
            xp = 80,
            money = 25000000,
            items = {
                { item = 46, val = 1, qty = 2, name = "Chaleco Antibalas" },
            },
        },
        {
            id = "tiendas",
            name = "Robos a tiendas",
            desc = "Apunta al tendero y termina el atraco.",
            goal = 40,
            xp = 70,
            money = 18000000,
            items = {
                { item = 47, val = 1, qty = 1, name = "Kit de Ganzuas" },
            },
        },
        {
            id = "lavado",
            name = "Lavados de dinero",
            desc = "Convierte dinero sucio en efectivo limpio.",
            goal = 10,
            xp = 90,
            money = 22000000,
            items = {
                { item = 36, val = 8000000, qty = 1, name = "Dinero Sucio" },
            },
        },
        {
            id = "banco",
            name = "Cajas del banco",
            desc = "Abre cajas fuertes del banco central.",
            goal = 9,
            xp = 100,
            money = 30000000,
            items = {
                { item = 46, val = 1, qty = 1, name = "Chaleco Antibalas" },
                { item = 56, val = 1, qty = 8, name = "Vendas" },
            },
        },
        {
            id = "narco",
            name = "Misiones de narcotrafico",
            desc = "Entrega el camion y la caja en el punto marcado.",
            goal = 8,
            xp = 95,
            money = 20000000,
            items = {
                { item = 37, val = 1, qty = 2, name = "Faldo Cocaina" },
            },
        },
        {
            id = "coca",
            name = "Entregas de coca ( Camion )",
            desc = "Asegura la carga al final de la produccion.",
            goal = 6,
            xp = 85,
            money = 16000000,
            items = {
                { item = 36, val = 5000000, qty = 1, name = "Dinero Sucio" },
            },
        },
        {
            id = "drogas",
            name = "Fabricacion de drogas",
            desc = "Cocina en la mesa ilegal de fabricacion.",
            goal = 25,
            xp = 60,
            money = 12000000,
            items = {
                { item = 21, val = 1, qty = 4, name = "Metanfetamina" },
            },
        },
        {
            id = "barco",
            name = "Asaltos al barco",
            desc = "Completa el hackeo del asalto al barco.",
            goal = 5,
            xp = 110,
            money = 28000000,
            items = {
                { item = 47, val = 1, qty = 1, name = "Kit de Ganzuas" },
                { item = 46, val = 1, qty = 1, name = "Chaleco Antibalas" },
            },
        },
        {
            id = "cajas",
            name = "Cajas fuertes ( Hotel y bodega )",
            desc = "Fuerza las cajas fuertes del hotel y de la bodega. El progreso es de toda la faccion; cada miembro reclama 1 vez por semana.",
            goal = 1,
            xp = 75,
            money = 15000000,
            items = {
                { item = 129, val = 1, qty = 3, name = "Ganzua" },
            },
        },
    },
}

function F3LogrosSettings.getAct(actId)
    for i = 1, #F3LogrosSettings.acts do
        if F3LogrosSettings.acts[i].id == actId then
            return F3LogrosSettings.acts[i]
        end
    end
    return nil
end

function F3LogrosSettings.getRankTitle(level)
    level = tonumber(level) or 1
    local title = "Recluta"
    for i = 1, #F3LogrosSettings.rankTitles do
        local row = F3LogrosSettings.rankTitles[i]
        if level >= row.min then
            title = row.title
        end
    end
    return title
end

function F3LogrosSettings.isTypeAllowed(factionType)
    factionType = tonumber(factionType)
    return factionType and F3LogrosSettings.allowedTypes[factionType] == true
end
