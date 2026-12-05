AKSKIN = {
    DATA_KEY = "akskin",
    DATA_M4 = "m4skin",
    WEAPON_ID = 30,
    WEAPON_M4 = 31,
    MODEL_ID = 355,
    MODEL_M4 = 356,
    TEXTURES = { "wood", "upper", "PBS" },
}

AKSKIN.ASSET_PREFIX = ""

function AKSkin_asset(rel)
    return (AKSKIN.ASSET_PREFIX or "") .. tostring(rel or "")
end

AKSKIN.TEX_TO_PNG = {
    wood = "wood", upper = "upper", pbs = "PBS",
    body_cr = "wood", add_cr = "upper",
    stock = "wood", grip = "wood",
    mag = "PBS", plate = "upper", ris = "upper",
    barrel = "PBS", foregrip = "PBS",
}

AKSKIN.M4_TEXTURES = { "stock", "upper", "grip", "mag", "plate", "ris", "barrel", "Foregrip", "wood" }

-- Fortnite rarity colors. Grey = default / common.
AKSKIN.RARITY = {
    comun      = { name = "COMÚN",      rgb = { 158, 158, 162 } },
    rara       = { name = "RARA",       rgb = {  58, 162, 234 } },
    exclusiva  = { name = "ÉPICA",      rgb = { 177,  76, 237 } },
    legendaria = { name = "LEGENDARIA", rgb = { 255, 176,  36 } },
}

AKSKIN.COLLECTIONS = {
    bandera  = "Bandera",
    juguete  = "Juguete",
    unicolor = "Unicolor",
    militar  = "Militar",
    nuevo    = "Nueva",
    clasico  = "Clásico",
    lujo     = "Lujo",
}

function AKSkin_season(skin)
    if skin and skin.season == "halloween" then
        return "Temporada 1 de Halloween"
    end
    return "Temporada Reals II"
end

-- price >= 100.000.000  |  lujo = 300.000.000  |  exclusivity: comun / rara / exclusiva / legendaria
AKSKIN.SKINS = {
    { id = 1,  key = "brazil",    label = "Bandera de Brasil",            listName = "AK-47 BRASIL",     category = "bandera",  aliases = { "ak1", "brasil", "brazil" },     price = 180000000, exclusivity = "exclusiva",  desc = "Aspecto de la bandera de Brasil." },
    { id = 2,  key = "colombia",  label = "Bandera de Colombia",          listName = "AK-47 COLOMBIA",   category = "bandera",  aliases = { "ak2", "colombia", "col" },      price = 190000000, exclusivity = "exclusiva",  desc = "Aspecto de la bandera de Colombia." },
    { id = 3,  key = "juguete",   label = "Juguete (rosa/cyan)",          listName = "AK-47 TOY",        category = "juguete",  aliases = { "ak3", "juguete", "toy" },       price = 130000000, exclusivity = "rara",       desc = "Acabado de juguete rosa y cyan." },
    { id = 4,  key = "juguete2",  label = "Juguete 2 (naranja/violeta)",  listName = "AK-47 TOY 2",      category = "juguete",  aliases = { "ak4", "juguete2", "toy2" },     price = 140000000, exclusivity = "rara",       desc = "Acabado de juguete naranja y violeta." },
    { id = 5,  key = "oro",       label = "Unicolor oro",                 listName = "AK-47 ORO",        category = "unicolor", aliases = { "ak5", "oro", "gold" },          price = 250000000, exclusivity = "legendaria", desc = "Baño de oro en todo el cuerpo del arma." },
    { id = 6,  key = "rojo",      label = "Unicolor rojo",                listName = "AK-47 ROJO",       category = "unicolor", aliases = { "ak6", "rojo", "red" },          price = 100000000, exclusivity = "comun",      desc = "Aspecto unicolor rojo." },
    { id = 7,  key = "azul",      label = "Unicolor azul",                listName = "AK-47 AZUL",       category = "unicolor", aliases = { "ak7", "azul", "blue" },         price = 100000000, exclusivity = "comun",      desc = "Aspecto unicolor azul." },
    { id = 8,  key = "verde",     label = "Unicolor verde",               listName = "AK-47 VERDE",      category = "unicolor", aliases = { "ak8", "verde", "green" },       price = 100000000, exclusivity = "comun",      desc = "Aspecto unicolor verde." },
    { id = 9,  key = "rosa",      label = "Unicolor rosa",                listName = "AK-47 ROSA",       category = "unicolor", aliases = { "ak9", "rosa", "pink" },         price = 110000000, exclusivity = "comun",      desc = "Aspecto unicolor rosa." },
    { id = 10, key = "blanco",    label = "Unicolor blanco",              listName = "AK-47 BLANCO",     category = "unicolor", aliases = { "ak10", "blanco", "white" },     price = 110000000, exclusivity = "comun",      desc = "Aspecto unicolor blanco." },
    { id = 11, key = "negro",     label = "Unicolor negro",               listName = "AK-47 NEGRO",      category = "unicolor", aliases = { "ak11", "negro", "black" },      price = 100000000, exclusivity = "comun",      desc = "Aspecto unicolor negro." },
    { id = 12, key = "morado",    label = "Unicolor morado",              listName = "AK-47 MORADO",     category = "unicolor", aliases = { "ak12", "morado", "purple" },    price = 110000000, exclusivity = "comun",      desc = "Aspecto unicolor morado." },
    { id = 13, key = "naranja",   label = "Unicolor naranja",             listName = "AK-47 NARANJA",    category = "unicolor", aliases = { "ak13", "naranja", "orange" },   price = 110000000, exclusivity = "comun",      desc = "Aspecto unicolor naranja." },
    { id = 14, key = "cyan",      label = "Unicolor cyan",                listName = "AK-47 CYAN",       category = "unicolor", aliases = { "ak14", "cyan" },                price = 110000000, exclusivity = "comun",      desc = "Aspecto unicolor cyan." },
    { id = 15, key = "camo",      label = "Camuflaje militar",            listName = "AK-47 MILITAR",    category = "militar",  aliases = { "ak15", "camo", "camuflaje" },   price = 240000000, exclusivity = "legendaria", desc = "Aspecto militar." },
    { id = 16, key = "digital",   label = "AK-47 Digital",                listName = "AK-47 DIGITAL",    category = "nuevo",    aliases = { "ak16", "digital" },             price = 190000000, exclusivity = "exclusiva",  desc = "Aspecto digital." },
    { id = 17, key = "calaveras", label = "Calaveras graffiti",           listName = "AK-47 CALAVERAS",  category = "nuevo",    aliases = { "ak17", "calaveras", "skulls" }, price = 250000000, exclusivity = "legendaria", season = "halloween", desc = "Graffiti de calaveras con lengua." },
    { id = 18, key = "vendaje",   label = "Vendaje oscuro",               listName = "AK-47 VENDAJE",    category = "nuevo",    aliases = { "ak18", "vendaje", "bandage" },  price = 200000000, exclusivity = "exclusiva",  season = "halloween", desc = "Vendaje envolviendo toda el arma." },
    { id = 19, key = "ranas",     label = "Vendaje ranas",                listName = "AK-47 RANAS",      category = "nuevo",    aliases = { "ak19", "ranas", "frogs" },      price = 230000000, exclusivity = "legendaria", season = "halloween", desc = "Vendaje verde con ranas." },
    { id = 20, key = "bocas",     label = "Calaveras de boca abierta",    listName = "AK-47 BOCAS",      category = "nuevo",    aliases = { "ak20", "bocas", "scream" },     price = 240000000, exclusivity = "legendaria", season = "halloween", desc = "Calaveras con la boca abierta." },
    { id = 21, key = "selva",     label = "Vendaje selva",                listName = "AK-47 SELVA",      category = "nuevo",    aliases = { "ak21", "selva", "pitbull" },    price = 250000000, exclusivity = "legendaria", season = "halloween", desc = "Vendaje verde y naranja envolvente." },
    { id = 22, key = "vaca",      label = "Vendaje rosa",                 listName = "AK-47 ROSA WRAP",  category = "nuevo",    aliases = { "ak22", "vaca", "cow" },         price = 210000000, exclusivity = "exclusiva",  season = "halloween", desc = "Vendaje rosa envolviendo el arma." },
    { id = 23, key = "pesadillas",label = "Vendaje Pesadillas",           listName = "AK-47 PESADILLAS", category = "nuevo",    aliases = { "ak23", "pesadillas", "mummy" }, price = 250000000, exclusivity = "legendaria", season = "halloween", desc = "Vendaje de pesadilla con brillo cyan." },
    { id = 24, key = "bn",        label = "Vendaje blanco y negro",       listName = "AK-47 B&N",        category = "nuevo",    aliases = { "ak24", "bn", "zebra" },         price = 200000000, exclusivity = "exclusiva",  season = "halloween", desc = "Vendaje con tiras negras y blancas." },
    { id = 25, key = "moschino",  label = "Moschino Toy Boy",             listName = "AK-47 MOSCHINO",   category = "lujo",     aliases = { "ak25", "moschino", "toyboy" },  price = 300000000, exclusivity = "legendaria", desc = "Osito Moschino negro, edición de lujo." },
    { id = 26, key = "moschino2", label = "Moschino Topboy",              listName = "AK-47 TOPBOY",     category = "lujo",     aliases = { "ak26", "topboy", "osito" },     price = 300000000, exclusivity = "legendaria", desc = "Osito Moschino rosa con cadenas." },
    { id = 27, key = "dragonball",label = "Esfera del Dragón",            listName = "AK-47 SHENRON",    category = "lujo",     aliases = { "ak27", "dragonball", "goku" },  price = 300000000, exclusivity = "legendaria", desc = "Esfera de 4 estrellas y Goku." },
    { id = 28, key = "boss",      label = "Hugo Boss",                    listName = "AK-47 BOSS",       category = "lujo",     aliases = { "ak28", "boss", "hugo" },        price = 300000000, exclusivity = "legendaria", desc = "Logo BOSS en acabado de lujo." },
    { id = 29, key = "ojos",      label = "Graffiti ojos",                listName = "AK-47 OJOS",       category = "nuevo",    aliases = { "ak29", "ojos", "spray" },       price = 120000000, exclusivity = "legendaria", season = "halloween", desc = "Vendaje en la culata, ojos y graffiti de colores." },
}

AKSKIN.CATEGORIES = {
    { id = "lujo",     title = "// LUJO" },
    { id = "nuevo",    title = "// NUEVOS" },
    { id = "bandera",  title = "// BANDERA" },
    { id = "juguete",  title = "// JUGUETE" },
    { id = "unicolor", title = "// UNICOLOR" },
    { id = "militar",  title = "// MILITAR" },
}

function AKSkin_rarity(skin)
    local e = (skin and skin.exclusivity) or "comun"
    return AKSKIN.RARITY[e] or AKSKIN.RARITY.comun
end

AKSKIN.RARITY_BG = {
    comun      = { 78,  80,  86 },
    rara       = { 28,  78, 140 },
    exclusiva  = { 88,  36, 128 },
    legendaria = { 150, 110,  28 },
}

function AKSkin_rarityBg(skin)
    local e = (skin and skin.exclusivity) or "comun"
    return AKSKIN.RARITY_BG[e] or AKSKIN.RARITY_BG.comun
end


function AKSkin_byId(id)
    id = tonumber(id)
    if not id then return nil end
    for i = 1, #AKSKIN.SKINS do
        if AKSKIN.SKINS[i].id == id then
            return AKSKIN.SKINS[i]
        end
    end
    return nil
end

function AKSkin_byKey(key)
    key = tostring(key or ""):lower()
    if key == "" or key == "0" or key == "default" or key == "off" then
        return { id = 0, key = "default", label = "Original", listName = "AK-47 ORIGINAL", price = 0, exclusivity = "comun", category = "clasico", desc = "El acabado original de fábrica." }
    end
    for i = 1, #AKSKIN.SKINS do
        local s = AKSKIN.SKINS[i]
        if s.key == key then
            return s
        end
        for a = 1, #s.aliases do
            if s.aliases[a] == key then
                return s
            end
        end
    end
    return nil
end

function AKSkin_resolve(arg)
    if arg == nil or arg == "" then
        return nil
    end
    local n = tonumber(arg)
    if n then
        if n == 0 then
            return AKSkin_byKey("default")
        end
        return AKSkin_byId(n)
    end
    return AKSkin_byKey(arg)
end

function AKSkin_menuRows()
    local rows = {}
    local cats = AKSKIN.CATEGORIES or {}
    for c = 1, #cats do
        local cat = cats[c]
        rows[#rows + 1] = { type = "header", title = cat.title, category = cat.id }
        for i = 1, #AKSKIN.SKINS do
            local s = AKSKIN.SKINS[i]
            if s.category == cat.id then
                rows[#rows + 1] = { type = "skin", skin = s, index = i }
            end
        end
    end
    return rows
end

function AKSkin_texPath(key, texName)
    local png = AKSKIN.TEX_TO_PNG[tostring(texName or ""):lower()] or tostring(texName or "wood")
    return AKSkin_asset("textures/" .. key .. "/" .. png .. ".png")
end

function AKSkin_previewPath(key, weap)
    key = tostring(key or "default")
    if weap == "m4" then
        return AKSkin_asset("previews/m4_" .. key .. ".png")
    end
    return AKSkin_asset("previews/" .. key .. ".png")
end

function AKSkin_previewAbs(key, weap)
    local res = "ak_skins"
    if type(getThisResource) == "function" and type(getResourceName) == "function" then
        res = getResourceName(getThisResource())
    end
    return ":" .. res .. "/" .. AKSkin_previewPath(key, weap)
end

function AKSkin_collection(skin)
    local id = (skin and skin.category) or "clasico"
    return AKSKIN.COLLECTIONS[id] or "Clásico"
end

function AKSkin_formatMoney(amount)
    local formatted = tostring(math.floor(tonumber(amount) or 0))
    while true do
        local k
        formatted, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1.%2")
        if k == 0 then break end
    end
    return formatted
end

function AKSkin_productionMs(skin)
    local e = (skin and skin.exclusivity) or "comun"
    local map = Config and Config.production and Config.production.msByExclusivity
    if map and map[e] then
        return tonumber(map[e]) or 60000
    end
    return (Config and Config.production and tonumber(Config.production.defaultMs)) or 60000
end

function AKSkin_alertCfg(skin)
    local e = (skin and skin.exclusivity) or "comun"
    local map = Config and Config.alertByExclusivity
    return (map and map[e]) or { chance = 0, gps = false }
end
