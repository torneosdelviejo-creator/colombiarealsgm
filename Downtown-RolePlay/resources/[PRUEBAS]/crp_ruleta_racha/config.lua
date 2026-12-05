--[[
    Ruleta y racha.
    Los pesos son partes de 10000. 100 = 1%.
    VIP y los $120.000.000 van al 1%.
    El resto del dinero es más común cuanto más bajo es el monto.
    Los carros del concesionario y las motos se reparten carBudget:
    mientras más caro el vehículo, menos peso.
    No entran los de los bloques vip ni exclusivos.
]]

RuletaConfig = {
    spinMs = 4600,
    carBudget = 4820,
    vipWeight = 100,
    vipFallback = 20000000,

    money = {
        { amount = 10000000, weight = 2200 },
        { amount = 20000000, weight = 1400 },
        { amount = 35000000, weight = 800 },
        { amount = 50000000, weight = 400 },
        { amount = 75000000, weight = 180 },
        { amount = 120000000, weight = 100 },
    },

    -- Concesionario y motos. Sin VIP (409, 410, 411, 415, 424, 429, 457, 458, 494, 496, 517, 561)
    -- y sin exclusivos (451, 478, 492, 495, 505, 507, 546, 550, 565).
    cars = {
        { model = 400, name = "Landstalker", price = 95000000 },
        { model = 401, name = "Bravura", price = 4500000 },
        { model = 402, name = "Buffalo", price = 12000000 },
        { model = 404, name = "Perennial", price = 3800000 },
        { model = 419, name = "Esperanto", price = 6200000 },
        { model = 422, name = "Bobcat", price = 18000000 },
        { model = 442, name = "Romero", price = 2500000 },
        { model = 467, name = "Oceanic", price = 15000000 },
        { model = 479, name = "Regina", price = 95000000 },
        { model = 480, name = "Comet", price = 3500000 },
        { model = 491, name = "Virgo", price = 7000000 },
        { model = 516, name = "Nebula", price = 8000000 },
        { model = 529, name = "Willard", price = 4200000 },
        { model = 540, name = "Vincent", price = 1700000 },
        { model = 543, name = "Sadler", price = 11000000 },
        { model = 551, name = "Merit", price = 9000000 },
        { model = 554, name = "Yosemite", price = 22000000 },
        { model = 555, name = "Windsor", price = 28000000 },
        { model = 558, name = "Uranus", price = 1300000 },
        { model = 560, name = "Sultan", price = 5990000 },
        { model = 566, name = "Tahoma", price = 5400000 },
        { model = 573, name = "Dune", price = 35000000 },
        { model = 580, name = "Stafford", price = 16000000 },
        { model = 587, name = "Euros", price = 14000000 },
        { model = 589, name = "Club", price = 3000000 },
        { model = 600, name = "Picador", price = 6500000 },
        { model = 603, name = "Phoenix", price = 19000000 },
        { model = 461, name = "PCJ-600", price = 12000000 },
        { model = 462, name = "Faggio", price = 870000 },
        { model = 463, name = "Freeway", price = 150000 },
        { model = 468, name = "Sanchez", price = 9000000 },
        { model = 521, name = "FCR-900", price = 40000000 },
        { model = 522, name = "NRG-500", price = 45000000 },
        { model = 581, name = "BF-400", price = 9500000 },
        { model = 586, name = "Wayfarer", price = 2000000 },
    },

    streaks = {
        { day = 1, money = 1000000 },
        { day = 3, money = 2500000 },
        { day = 7, money = 8000000 },
        { day = 14, money = 15000000 },
        { day = 30, money = 35000000 },
    },
}

local function moneyLabel(amount)
    local s = tostring(math.floor(tonumber(amount) or 0))
    local out = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
    if out:sub(1, 1) == "." then
        out = out:sub(2)
    end
    return "$" .. out
end

function RuletaConfig.moneyLabel(amount)
    return moneyLabel(amount)
end

function RuletaConfig.rarity(weight, total)
    local pct = (tonumber(weight) or 0) / math.max(1, tonumber(total) or 1) * 100
    if pct >= 8 then
        return "Común"
    end
    if pct >= 3 then
        return "Poco común"
    end
    if pct >= 1.2 then
        return "Raro"
    end
    return "Legendario"
end

function RuletaConfig.pool()
    if RuletaConfig._pool then
        return RuletaConfig._pool, RuletaConfig._total
    end
    local pool = {}
    local total = 0
    local function push(entry)
        entry.weight = math.max(1, math.floor(tonumber(entry.weight) or 1))
        total = total + entry.weight
        pool[#pool + 1] = entry
    end
    push({ kind = "vip", label = "VIP", weight = RuletaConfig.vipWeight, icon = "vip" })
    for _, row in ipairs(RuletaConfig.money) do
        push({
            kind = "money",
            label = moneyLabel(row.amount),
            amount = row.amount,
            weight = row.weight,
            icon = "money",
        })
    end
    local inv = 0
    for _, car in ipairs(RuletaConfig.cars) do
        inv = inv + (1 / math.max(1, car.price))
    end
    local budget = tonumber(RuletaConfig.carBudget) or 4820
    for _, car in ipairs(RuletaConfig.cars) do
        local share = (1 / math.max(1, car.price)) / inv
        push({
            kind = "car",
            label = car.name,
            model = car.model,
            price = car.price,
            weight = share * budget,
            icon = "car",
        })
    end
    for _, entry in ipairs(pool) do
        entry.rarity = RuletaConfig.rarity(entry.weight, total)
    end
    RuletaConfig._pool = pool
    RuletaConfig._total = total
    return pool, total
end

function RuletaConfig.roll()
    local pool, total = RuletaConfig.pool()
    local pick = math.random() * total
    local acc = 0
    for _, entry in ipairs(pool) do
        acc = acc + entry.weight
        if pick <= acc then
            return entry
        end
    end
    return pool[#pool]
end
