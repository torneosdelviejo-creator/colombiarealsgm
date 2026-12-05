--[[ Catálogo de tienda — prendas permitidas en crp_mesh_character ]]

MeshShopCatalog = {
    defaultPrice = 400000,
    faceMakeupMax = 45,

    categories = {
        { id = "wardrobe", label = "Armario" },
        { id = "nuevos", label = "Nuevos" },
        { id = "torso", label = "Torso" },
        { id = "legs", label = "Piernas" },
        { id = "feet", label = "Calzado" },
        { id = "extras", label = "Accesorios" },
        { id = "suit", label = "Formal" },
        { id = "face", label = "Rostro" },
    },

    male = {
        skintone = {
            { label = "Tono 1 (claro)", action = "skintone", value = 1 },
            { label = "Tono 2", action = "skintone", value = 2 },
            { label = "Tono 3", action = "skintone", value = 3 },
            { label = "Tono 4", action = "skintone", value = 4 },
            { label = "Tono 5", action = "skintone", value = 5 },
            { label = "Tono 6 (oscuro)", action = "skintone", value = 6 },
        },
        nuevos = {
            { label = "BMW M Motorsport", action = "slot", slot = "torso", model = "camisa.padrao", tex = 132, price = 12000000, nuevo = true },
            { label = "Colombia REALS", action = "slot", slot = "torso", model = "camisa.padrao", tex = 133, price = 11000000, nuevo = true },
            { label = "Burberry London", action = "slot", slot = "torso", model = "camisa.padrao", tex = 134, price = 14000000, nuevo = true },
            { label = "BOSS Black", action = "slot", slot = "torso", model = "camisa.padrao", tex = 135, price = 15000000, nuevo = true },
            { label = "BOSS White", action = "slot", slot = "torso", model = "camisa.padrao", tex = 136, price = 15000000, nuevo = true },
            { label = "BMW Motorsport", action = "slot", slot = "torso", model = "camisa.padrao", tex = 137, price = 12000000, nuevo = true },
            { label = "Viernes 13", action = "slot", slot = "torso", model = "camisa.padrao", tex = 138, price = 9000000, nuevo = true },
            { label = "Halloween REALS", action = "slot", slot = "torso", model = "camisa.padrao", tex = 139, price = 9000000, nuevo = true },
            { label = "REALS Gold", action = "slot", slot = "torso", model = "camisa.padrao", tex = 140, price = 10000000, nuevo = true },
            { label = "REALS Luxury", action = "slot", slot = "torso", model = "camisa.padrao", tex = 141, price = 13000000, nuevo = true },
            { label = "Undergold JNDGLD", action = "slot", slot = "torso", model = "camisa.padrao", tex = 142, price = 11000000, nuevo = true },
            { label = "Clemont Baroque", action = "slot", slot = "torso", model = "camisa.padrao", tex = 143, price = 14000000, nuevo = true },
            { label = "Clemont Parador", action = "slot", slot = "torso", model = "camisa.padrao", tex = 144, price = 14000000, nuevo = true },
            { label = "Gorra Coach", action = "slot", slot = "head", model = "bone.padrao", tex = 3, price = 10000000, nuevo = true },
            { label = "Coach atrás", action = "slot", slot = "head", model = "boneptras.stars", tex = 9, price = 10000000, nuevo = true },
            { label = "Chrome Hearts", action = "slot", slot = "head", model = "bone.padrao", tex = 4, price = 12000000, nuevo = true },
            { label = "Chrome Hearts atrás", action = "slot", slot = "head", model = "boneptras.stars", tex = 10, price = 12000000, nuevo = true },
            { label = "Pantalón Chrome Hearts", action = "slot", slot = "legs", model = "calcalarga.stars", tex = 42, price = 12000000, nuevo = true },
            { label = "Camisa LS", action = "slot", slot = "torso", model = "ls_camisa7", tex = 3, texMax = 60, price = 20000000, nuevo = true },
            { label = "Jogger", action = "slot", slot = "legs", model = "ls_jogger", tex = 1, texMax = 13, price = 40000000, nuevo = true },
        },
        torso = {
            { label = "Camisa estándar", action = "slot", slot = "torso", model = "camisa.padrao", tex = 1, texMax = 144, price = 350000 },
            { label = "Camisa LS", action = "slot", slot = "torso", model = "ls_camisa7", tex = 3, texMax = 60, price = 20000000 },
            { label = "Manga larga", action = "slot", slot = "torso", model = "mangalonga.stars", tex = 1, texMax = 11, price = 750000 },
            { label = "Blazer formal", action = "slot", slot = "torso", model = "terno.blusa", tex = 1, texMax = 5, price = 1200000 },
        },
        legs = {
            { label = "Bermuda", action = "slot", slot = "legs", model = "bermuda.padrao", tex = 1, texMax = 20, price = 600000 },
            { label = "Jeans", action = "slot", slot = "legs", model = "calca.jeans", tex = 1, texMax = 11, price = 850000 },
            { label = "Pantalón largo", action = "slot", slot = "legs", model = "calcalarga.stars", tex = 1, texMax = 42, price = 950000 },
            { label = "Jogger", action = "slot", slot = "legs", model = "ls_jogger", tex = 1, texMax = 13, price = 40000000 },
            { label = "Pantalón PM", action = "slot", slot = "legs", model = "pmcalca.stars", tex = 1, texMax = 6, price = 1100000 },
            { label = "Coldre muslo", action = "slot", slot = "legs2", model = "coldrecoxa.stars", tex = 1, texMax = 4, price = 450000 },
        },
        feet = {
            { label = "Sandalia", action = "slot", slot = "feet", model = "pe.sandalia", tex = 1, texMax = 9, price = 280000 },
            { label = "Mizuno", action = "slot", slot = "feet", model = "mizuno.stars", tex = 1, texMax = 12, price = 420000 },
            { label = "Jordan", action = "slot", slot = "feet", model = "jordanm.stars", tex = 1, texMax = 9, price = 550000 },
            { label = "Zapato social", action = "slot", slot = "feet", model = "pe.sapatosocial", tex = 1, texMax = 1, price = 500000 },
            { label = "Bota", action = "slot", slot = "feet", model = "bota.stars", tex = 1, texMax = 2, price = 480000 },
        },
        extras = {
            { label = "Gorra", action = "slot", slot = "head", model = "bone.padrao", tex = 1, texMax = 4, price = 320000 },
            { label = "Gorra atrás", action = "slot", slot = "head", model = "boneptras.stars", tex = 1, texMax = 10, price = 320000 },
            { label = "Sombrero", action = "slot", slot = "head", model = "chapeu.tigas", tex = 1, texMax = 29, price = 520000 },
            { label = "Palha", action = "slot", slot = "head", model = "palha.stars", tex = 1, texMax = 1, price = 450000 },
            { label = "Gafas", action = "slot", slot = "extra1", model = "oculos.stars", tex = 1, texMax = 1, price = 320000 },
            { label = "Juliette", action = "slot", slot = "extra1", model = "juju.stars", tex = 1, texMax = 6, price = 380000 },
            { label = "Gafas Juliet", action = "slot", slot = "extra1", model = "oculos.juliet", tex = 1, texMax = 9, price = 420000 },
            { label = "Bandana", action = "slot", slot = "extra2", model = "bandana.tigas", tex = 1, texMax = 28, price = 350000 },
            { label = "Anillo", action = "slot", slot = "extra5", model = "anel.stars", tex = 1, texMax = 2, price = 300000 },
            { label = "Reloj", action = "slot", slot = "extra6", model = "relogio.stars", tex = 1, texMax = 2, price = 400000 },
        },
        suit = {
            { label = "Medio traje", action = "slot", slot = "terno", model = "terno.meio", tex = 1, texMax = 1, price = 900000 },
            { label = "Blazer", action = "slot", slot = "torso", model = "terno.blusa", tex = 1, texMax = 5, price = 1200000 },
            { label = "Pantalón social", action = "slot", slot = "legs", model = "terno.calca", tex = 1, texMax = 9, price = 1100000 },
        },
        face = {
            { label = "Maquillaje", action = "face", key = "makeup", value = 0, texMax = 45, price = 0 },
        },
    },

    female = {
        skintone = {
            { label = "Tono 1", action = "skintone", value = 1 },
            { label = "Tono 2", action = "skintone", value = 2 },
            { label = "Tono 3", action = "skintone", value = 3 },
            { label = "Tono 4", action = "skintone", value = 4 },
            { label = "Tono 5", action = "skintone", value = 5 },
            { label = "Tono 6", action = "skintone", value = 6 },
        },
        nuevos = {},
        torso = {
            { label = "Camisa estándar", action = "slot", slot = "torso", model = "camisa.padrao", tex = 1, texMax = 19, price = 350000 },
            { label = "Camisa LOVE", action = "slot", slot = "torso", model = "camisa.padrao", tex = 11, texMax = 19, price = 380000 },
            { label = "Camisa ADIDAS", action = "slot", slot = "torso", model = "camisa.padrao", tex = 7, price = 420000 },
        },
        legs = {
            { label = "Short jeans", action = "slot", slot = "legs", model = "shortjeans.stars", tex = 1, texMax = 7, price = 600000 },
            { label = "Pantalón camo", action = "slot", slot = "legs", model = "calca.padrao", tex = 1, texMax = 7, price = 850000 },
            { label = "Pantalón cargo", action = "slot", slot = "legs", model = "calcacargo.stars", tex = 1, texMax = 6, price = 950000 },
            { label = "Coldre", action = "slot", slot = "legs2", model = "coldrecoxaf.stars", tex = 1, texMax = 4, price = 450000 },
        },
        feet = {
            { label = "Sandalia", action = "slot", slot = "feet", model = "pe.sandalia", tex = 1, texMax = 6, price = 280000 },
            { label = "Jordan rosa", action = "slot", slot = "feet", model = "jordan.padrao", tex = 9, texMax = 9, price = 550000 },
            { label = "Bota PM", action = "slot", slot = "feet", model = "botapm.stars", tex = 1, texMax = 2, price = 480000 },
        },
        extras = {
            { label = "Juliette", action = "slot", slot = "extra1", model = "jujuf.stars", tex = 5, texMax = 6, price = 380000 },
            { label = "Gafas Juliet", action = "slot", slot = "extra1", model = "oculos.juliet", tex = 1, texMax = 9, price = 420000 },
            { label = "Bandana", action = "slot", slot = "extra9", model = "bandanaf.stars", tex = 1, texMax = 28, price = 350000 },
            { label = "Reloj", action = "slot", slot = "extra3", model = "relogio.padrao", tex = 1, texMax = 1, price = 400000 },
        },
        suit = {},
        face = {
            { label = "Maquillaje", action = "face", key = "makeup", value = 0, texMax = 45, price = 0 },
        },
    },
}

local SLOT_CATS = { "nuevos", "torso", "legs", "feet", "extras", "suit" }

function MeshShopCatalog.getGender()
    if not localPlayer or not isElement(localPlayer) then
        return "male"
    end
    local model = getElementModel(localPlayer)
    if model == 9 or model == 2 then
        return "female"
    end
    return "male"
end

function MeshShopCatalog.itemKey(model, tex)
    return tostring(model or "") .. ":" .. tostring(math.floor(tonumber(tex) or 0))
end

-- Sin VIP 1: camisa 3/10/12/16/18/23 y jogger 1. VIP 1 puede todas.
MeshShopCatalog.vipTier1Free = {
    ["ls_camisa7"] = { [3] = true, [10] = true, [12] = true, [16] = true, [18] = true, [23] = true },
    ["ls_jogger"] = { [1] = true },
}

function MeshShopCatalog.requiresVip1(model, tex)
    local free = MeshShopCatalog.vipTier1Free[tostring(model or "")]
    if not free then
        return false
    end
    local texNum = tonumber(tex) or 0
    if texNum <= 0 then
        return false
    end
    return free[texNum] ~= true
end

function MeshShopCatalog.parseItemKey(key)
    key = tostring(key or "")
    local model, tex = key:match("^(.-):(%-?%d+)$")
    if not model then
        return nil, 0
    end
    return model, tonumber(tex) or 0
end

function MeshShopCatalog.getTexRange(item)
    local minTex = tonumber(item.texMin) or tonumber(item.tex) or 1
    local maxTex = tonumber(item.texMax) or minTex
    if minTex < 1 then minTex = 1 end
    if maxTex < minTex then maxTex = minTex end
    return minTex, maxTex
end

function MeshShopCatalog.itemContains(item, model, tex)
    if not item or item.action ~= "slot" then
        return false
    end
    if tostring(item.model) ~= tostring(model) then
        return false
    end
    tex = tonumber(tex) or 0
    local minTex, maxTex = MeshShopCatalog.getTexRange(item)
    return tex >= minTex and tex <= maxTex
end

function MeshShopCatalog.iterSlotItems(gender)
    gender = gender == "female" and "female" or "male"
    local bucket = MeshShopCatalog[gender] or {}
    local seen = {}
    local out = {}
    for _, cat in ipairs(SLOT_CATS) do
        local items = bucket[cat]
        if type(items) == "table" then
            for _, item in ipairs(items) do
                if item.action == "slot" and item.model then
                    local minTex, maxTex = MeshShopCatalog.getTexRange(item)
                    local key = tostring(item.model) .. ":" .. tostring(minTex) .. ":" .. tostring(maxTex)
                    if not seen[key] then
                        seen[key] = true
                        out[#out + 1] = item
                    end
                end
            end
        end
    end
    return out
end

function MeshShopCatalog.findItem(gender, model, tex)
    tex = tonumber(tex) or 0
    local ranged
    for _, item in ipairs(MeshShopCatalog.iterSlotItems(gender)) do
        if tostring(item.model) == tostring(model) then
            local minTex, maxTex = MeshShopCatalog.getTexRange(item)
            if minTex == maxTex and minTex == tex then
                return item
            end
            if tex >= minTex and tex <= maxTex and not ranged then
                ranged = item
            end
        end
    end
    return ranged
end

function MeshShopCatalog.getPrice(gender, model, tex)
    local item = MeshShopCatalog.findItem(gender, model, tex)
    if item then
        return math.max(0, math.floor(tonumber(item.price) or MeshShopCatalog.defaultPrice))
    end
    return math.floor(tonumber(MeshShopCatalog.defaultPrice) or 0)
end

function MeshShopCatalog.getCategories(gender)
    gender = gender or MeshShopCatalog.getGender()
    local out = {}
    for _, cat in ipairs(MeshShopCatalog.categories) do
        if cat.id == "skintone" then
            -- tono de piel solo en el selector
        elseif cat.id == "nuevos" then
            local items = (MeshShopCatalog[gender] or {}).nuevos
            if type(items) == "table" and #items > 0 then
                out[#out + 1] = cat
            end
        elseif cat.id == "suit" and gender == "female" then
            local items = MeshShopCatalog.female.suit
            if type(items) == "table" and #items > 0 then
                out[#out + 1] = cat
            end
        else
            out[#out + 1] = cat
        end
    end
    return out
end

function MeshShopCatalog.listOwned(gender, ownedSet)
    ownedSet = type(ownedSet) == "table" and ownedSet or {}
    local out = {}
    local keys = {}
    for key, flag in pairs(ownedSet) do
        if flag then
            keys[#keys + 1] = tostring(key)
        end
    end
    table.sort(keys)
    for i = 1, #keys do
        local model, tex = MeshShopCatalog.parseItemKey(keys[i])
        if model and tex > 0 then
            local vipLocked = MeshShopCatalog.requiresVip1(model, tex)
            local isVip = localPlayer and isElement(localPlayer) and (
                getElementData(localPlayer, "vip_tier1") == true
                or getElementData(localPlayer, "vip_colocado") == true
            )
            local src = MeshShopCatalog.findItem(gender, model, tex)
            if src and not (vipLocked and localPlayer and isElement(localPlayer) and not isVip) then
                out[#out + 1] = {
                    label = src.label,
                    action = "slot",
                    slot = src.slot,
                    model = model,
                    tex = tex,
                    price = 0,
                    ownedOnly = true,
                    nuevo = src.nuevo == true,
                }
            end
        end
    end
    return out
end

function MeshShopCatalog.getItems(categoryId, gender, ownedSet)
    gender = gender or MeshShopCatalog.getGender()
    local bucket = MeshShopCatalog[gender]
    if not bucket then
        return {}
    end

    if categoryId == "wardrobe" then
        return MeshShopCatalog.listOwned(gender, ownedSet)
    end

    local items = bucket[categoryId] or {}
    local filtered = {}
    for _, item in ipairs(items) do
        if item.action ~= "noop" then
            filtered[#filtered + 1] = item
        end
    end
    return filtered
end

function getClothingLabel(model, tex)
    model = tostring(model or "")
    tex = tonumber(tex) or 0
    if model == "" or model == "0" or type(MeshShopCatalog) ~= "table" then
        return false
    end
    local genders = { MeshShopCatalog.male, MeshShopCatalog.female }
    for g = 1, #genders do
        local groups = genders[g]
        if type(groups) == "table" then
            for _, items in pairs(groups) do
                if type(items) == "table" then
                    for i = 1, #items do
                        local item = items[i]
                        if type(item) == "table" and item.model == model and item.label and tostring(item.label) ~= "" then
                            local maxTex = tonumber(item.texMax) or 1
                            if maxTex > 1 and tex > 0 then
                                return tostring(item.label) .. " " .. tostring(tex)
                            end
                            return tostring(item.label)
                        end
                    end
                end
            end
        end
    end
    return false
end
