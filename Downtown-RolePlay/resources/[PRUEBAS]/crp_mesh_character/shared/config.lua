--[[
    crp_mesh_character — personaje mesh híbrido (Male.dff / Female.dff).
    Assets locales en este recurso (sin depender de sqh_characters).
    Sin archivos .fx: reemplazo de textura vía dxCreateShader inline.
]]

config = {
    --- Personajes civiles con mesh híbrido (7 hombre, 9 mujer).
    integration = {
        enabled = true,
        civilSkins = { male = 7, female = 9 },
    },

    -- IDs de skin MTA (producción)
    models = {
        male = {
            id = 7,
            dff = "models/male/Male.dff",
            txd = "models/male/Male.txd",
        },
        female = {
            id = 9,
            dff = "models/female/Female.dff",
            txd = "models/female/Female.txd",
        },
    },

    textureRoot = "assets/textures",

    -- Materiales del DFF (referencia)
    materials = {
        male = {
            "body.feet", "body.cueca", "body.torso", "body.legs2", "body.hands1", "body.hands2",
            "body.legs1", "pe.sandalia", "body.heel", "body.coxa", "body.meio", "terno.meio",
            "terno.calca", "chapeu.tigas", "bandana.tigas", "mizuno.stars",
            "camisa.padrao", "bota.stars", "body.head", "body.arm1", "body.arm2", "Cabelo2",
            "bone.padrao", "terno.blusa", "calca.jeans", "pe.sapatosocial", "oculos.stars",
            "pmcalca.stars", "mangalonga.stars", "coldrecoxa.stars", "Cabelo5", "juju.stars",
            "anel.stars", "boneptras.stars", "relogio.stars", "jordanm.stars", "balaclava.stars", "calcalarga.stars",
            "bermuda.padrao", "Cabelo1",
            "radinho.stars", "palha.stars", "ls_camisa7", "ls_capuz1", "ls_jogger",
        },
        female = {
            "body.hands", "body.feet", "body.arm", "body.head", "body.biquinicima", "body.biquinibaixo",
            "body.legs", "body.torso", "body.tornozelo", "hair.3", "hair.1", "pe.sandalia",
            "camisa.padrao", "relogio.padrao", "jordan.padrao", "hair.4", "calcacargo.stars",
            "botapm.stars", "coldrecoxaf.stars", "calca.padrao", "jujuf.stars", "shortjeans.stars",
            "covidf.stars", "coletef.stars", "bracalf.stars", "bandanaf.stars", "mochila.padrao",
            "cintof.stars", "radinhof.stars", "relogio.stars",
        },
    },

    -- Modelo en assets/ vs nombre de material en el DFF (pueden diferir)
    clothingMaterials = {
        female = {
            ["relogio.padrao"] = { "relogio.padrao", "relogio.stars" },
            ["oculos.juliet"] = { "jujuf.stars" },
        },
        male = {
            ["relogio.stars"] = { "relogio.stars" },
            ["oculos.juliet"] = { "juju.stars", "oculos.stars" },
        },
    },

    bodyparts = {
        male = {
            torso = { "body.torso", "body.arm1", "body.arm2", "body.meio", "body.hands1", "body.hands2" },
            legs = { "body.legs1", "body.legs2", "body.coxa" },
            feet = { "body.feet", "body.heel" },
            head = { "body.head" },
        },
        female = {
            torso = { "body.torso", "body.arm", "body.hands", "body.biquinicima" },
            legs = { "body.legs", "body.biquinibaixo" },
            feet = { "body.feet", "body.tornozelo" },
            head = { "body.head" },
        },
    },

    skintone = {
        female = {
            { "torso", "body.torso", 1 },
            { "torso", "body.arm", 1 },
            { "torso", "body.hands", 1 },
            { "torso", "body.biquinicima", 1 },
            { "legs", "body.legs", 3 },
            { "legs", "body.biquinibaixo", 3 },
            { "legs", "body.tornozelo", 3 },
            { "feet", "body.feet", 3 },
            { "head", "body.head", 2 },
        },
        male = {
            { "torso", "body.torso", 1 },
            { "torso", "body.meio", 1 },
            { "torso", "body.arm1", 1 },
            { "torso", "body.arm2", 1 },
            { "torso", "body.hands1", 1 },
            { "torso", "body.hands2", 1 },
            { "legs", "body.legs1", 2 },
            { "legs", "body.legs2", 2 },
            { "legs", "body.coxa", 2 },
            { "head", "body.head", 4 },
            { "feet", "body.feet", 3 },
            { "feet", "body.heel", 3 },
        },
    },

  -- Al equipar ropa, ocultar partes del cuerpo (textura transparente)
    desctbody = {
        male = {
            ["camisa.padrao"] = { "body.torso", "body.meio" },
            ["ls_camisa7"] = { "body.torso", "body.arm1", "body.arm2" },
            ["mangalonga.stars"] = { "body.torso", "body.arm1", "body.arm2" },
            ["casaco.moletom"] = { "body.torso", "body.meio", "body.arm1", "body.arm2" },
            ["bermuda.padrao"] = { "body.coxa" },
            ["calcalarga.stars"] = { "body.legs1", "body.legs2", "body.coxa" },
            ["calca.jeans"] = { "body.legs1", "body.legs2", "body.coxa" },
            ["ls_jogger"] = { "body.legs1", "body.legs2", "body.coxa" },
            ["pmcalca.stars"] = { "body.legs1", "body.legs2", "body.coxa" },
            ["mizuno.stars"] = { "body.feet" },
            ["jordanm.stars"] = { "body.feet" },
            ["bota.stars"] = { "body.feet" },
            ["pe.sapatosocial"] = { "body.feet" },
            ["pe.sandalia"] = { "" },
            ["pe.chinelo"] = { "" },
            ["terno.blusa"] = { "body.torso", "body.arm1", "body.arm2" },
            ["terno.calca"] = { "body.coxa", "body.legs1", "body.legs2" },
            ["terno.meio"] = { "body.meio" },
        },
        female = {
            ["camisa.padrao"] = { "body.torso", "body.biquinicima" },
            ["casaco.frio"] = { "body.torso", "body.arm", "body.biquinicima" },
            ["calca.padrao"] = { "body.legs" },
            ["calcacargo.stars"] = { "body.legs" },
            ["shortjeans.stars"] = { "body.biquinibaixo" },
            ["jordan.padrao"] = { "body.feet" },
            ["botapm.stars"] = { "body.feet" },
            ["pe.sandalia"] = { "" },
        },
    },

    -- Capas faciales: overlays en facetextures/ (se componen sobre body.head)
    faceHeadMaterial = "body.head",
    faceLayers = { "eyes", "beard", "eyebrow", "lipstick", "blush", "makeup" },

    -- Al cambiar un slot, ocultar primero todos sus modelos posibles (evita zapatos/ropas superpuestos)
    slotWardrobe = {
        male = {
            feet = { "pe.sandalia", "pe.chinelo", "mizuno.stars", "jordanm.stars", "pe.sapatosocial", "bota.stars" },
            torso = { "camisa.padrao", "ls_camisa7", "mangalonga.stars", "casaco.moletom", "terno.blusa" },
            legs = { "body.cueca", "bermuda.padrao", "calca.jeans", "calcalarga.stars", "pmcalca.stars", "terno.calca", "ls_jogger" },
            head = { "Cabelo1", "Cabelo2", "Cabelo5", "bone.padrao", "boneptras.stars", "chapeu.tigas", "palha.stars", "balaclava.stars", "ls_capuz1" },
            terno = { "terno.meio" },
            legs2 = { "coldrecoxa.stars" },
            extra1 = { "oculos.stars", "juju.stars", "oculos.juliet" },
            extra2 = { "bandana.tigas" },
            extra5 = { "anel.stars" },
            extra6 = { "relogio.stars" },
            extra9 = { "radinho.stars" },
            extra10 = { "distintivo.stars" },
        },
        female = {
            feet = { "pe.sandalia", "jordan.padrao", "botapm.stars" },
            torso = { "camisa.padrao", "casaco.frio", "coletef.stars" },
            legs = { "shortjeans.stars", "calca.padrao", "calcacargo.stars" },
            head = { "hair.1", "hair.3", "hair.4" },
            legs2 = { "coldrecoxaf.stars" },
            torso2 = { "coletef.stars" },
            torso3 = { "mochila.padrao" },
            extra1 = { "jujuf.stars", "oculos.juliet" },
            extra2 = { "covidf.stars" },
            extra3 = { "relogio.padrao", "relogio.stars" },
            extra7 = { "bracalf.stars" },
            extra8 = { "cintof.stars" },
            extra9 = { "bandanaf.stars", "radinhof.stars" },
        },
    },

    -- Slots lógicos -> nombre de material en el DFF cuando model ~= 0
    slots = {
        "torso", "torso2", "torso3", "legs", "legs2", "feet", "head", "terno",
        "extra1", "extra2", "extra3", "extra5", "extra6", "extra7", "extra8", "extra9", "extra10",
    },

    -- Prendas / texturas restringidas (facciones — no en config pública de jugadores)
    blockedModels = {
        male = {
            ["casquete.stars"] = true,
            ["boina.stars"] = true,
            ["colete.stars"] = true,
            ["cinto.stars"] = true,
            ["bracal.stars"] = true,
            ["mochila.tigas"] = true,
            ["covid.stars"] = true,
        },
        female = {
            ["coletef.stars"] = true,
            ["cintof.stars"] = true,
            ["bracalf.stars"] = true,
            ["mochila.padrao"] = true,
            ["covidf.stars"] = true,
        },
    },

    blockedTextures = {
        male = {
            ["mangalonga.stars"] = { [6] = true, [7] = true, [8] = true, [9] = true, [10] = true, [11] = true },
            ["camisa.padrao"] = { [73] = true, [74] = true, [75] = true },
            ["ls_camisa7"] = { [27] = true },
            ["ls_capuz1"] = { [27] = true },
        },
        female = {
            ["camisa.padrao"] = { [13] = true, [14] = true, [15] = true, [16] = true, [17] = true, [18] = true, [19] = true },
        },
    },

    -- VIP 1 (colocar-vip / vip_tier1). `all` = todas las texturas salvo `free`.
    vipTier1Textures = {
        male = {
            ["ls_camisa7"] = {
                all = true,
                free = { [3] = true, [10] = true, [12] = true, [16] = true, [18] = true, [23] = true },
            },
            ["ls_jogger"] = {
                all = true,
                free = { [1] = true },
            },
        },
        female = {},
    },

    -- Balaclava por ítem (bandana id 24): no se compra en tienda
    balaclava = {
        model = "balaclava.stars",
        defaultTex = 1,
        keepHeadModels = {
            ["chapeu.tigas"] = true,
            ["palha.stars"] = true,
        },
        hideHeadModels = {
            "Cabelo1", "Cabelo2", "Cabelo5",
            "bone.padrao", "boneptras.stars",
        },
    },

    -- Exclusión cruzada con crp_accesorios / cascos / crp_barber
    -- Sombreros mesh que compiten con los sombreros de crp_accesorios (slot "head")
    crossHeadHatModels = {
        ["chapeu.tigas"] = true,
        ["palha.stars"] = true,
    },
    -- Gorras/cascos/boinas mesh: ocultan el cabello del barber
    hideHairHeadModels = {
        ["bone.padrao"] = true,
        ["boneptras.stars"] = true,
        ["chapeu.tigas"] = true,
        ["palha.stars"] = true,
        ["balaclava.stars"] = true,
        ["ls_capuz1"] = true,
    },
    -- Gafas mesh (slot extra1) que compiten con las gafas de crp_accesorios (versace)
    crossGlassesModels = {
        ["oculos.stars"] = true,
        ["juju.stars"] = true,
        ["jujuf.stars"] = true,
    },

    defaults = {
        male = {
            skintone = 1,
            torso = { model = "camisa.padrao", tex = 1 },
            legs = { model = "bermuda.padrao", tex = 1 },
            feet = { model = "pe.sandalia", tex = 6 },
            head = { model = "Cabelo2", tex = 1 },
            face = { eyes = 3, beard = 0, eyebrow = 1, makeup = 0 },
        },
        female = {
            skintone = 1,
            torso = { model = "camisa.padrao", tex = 11 },
            legs = { model = "shortjeans.stars", tex = 1 },
            feet = { model = "pe.sandalia", tex = 1 },
            head = { model = "hair.1", tex = 1 },
            face = { eyes = 4, eyebrow = 1, lipstick = 0, blush = 0, makeup = 0 },
        },
    },
}

function config.getGenderByModel(modelId)
    modelId = tonumber(modelId)
    if modelId == config.models.male.id then
        return "male"
    end
    if modelId == config.models.female.id then
        return "female"
    end
    return nil
end

function config.assetPath(relative)
    relative = relative:gsub("^/+", "")
    if type(fileExists) == "function" and fileExists(relative) then
        return relative
    end
    if type(getThisResource) == "function" and type(getResourceName) == "function" then
        local prefixed = ":" .. getResourceName(getThisResource()) .. "/" .. relative
        if fileExists(prefixed) then
            return prefixed
        end
        return prefixed
    end
    return relative
end

function config.clothingTexturePath(gender, modelName, texId)
    return config.assetPath(("%s/%s/%s/%s.dds"):format(
        config.textureRoot, gender, modelName, tostring(texId)
    ))
end

function config.bodyTexturePath(gender, skintone, variant)
    return config.assetPath(("%s/%s/bodytextures/%s/%s.dds"):format(
        config.textureRoot, gender, tostring(skintone), tostring(variant)
    ))
end

function config.faceTexturePath(gender, layer, texId)
    return config.assetPath(("%s/%s/facetextures/%s/%s.dds"):format(
        config.textureRoot, gender, layer, tostring(texId)
    ))
end

-- DDS se carga en su formato (DXT1/DXT3/DXT5). Forzar "argb" lo descomprime y anula el ahorro de VRAM.
function config.createImageTexture(path)
    local format = "argb"
    if type(path) == "string" and path:lower():sub(-4) == ".dds" then
        local f = fileOpen(path, true)
        if f then
            fileSetPos(f, 84)
            local cc = (fileRead(f, 4) or ""):lower()
            fileClose(f)
            if cc == "dxt1" or cc == "dxt3" or cc == "dxt5" then
                format = cc
            end
        end
    end
    return dxCreateTexture(path, format, false, "clamp")
end

function config.getHeadBodyVariant(gender)
    local list = config.skintone[gender]
    if not list then return 1 end
    for _, row in ipairs(list) do
        if row[2] == config.faceHeadMaterial then
            return row[3] or 1
        end
    end
    return 1
end

function config.getClothingMaterials(gender, modelName)
    if not gender or not modelName or modelName == "" or modelName == "0" then
        return {}
    end
    local bucket = config.clothingMaterials and config.clothingMaterials[gender]
    if bucket and bucket[modelName] then
        return bucket[modelName]
    end
    return { modelName }
end

function config.getSlotWardrobe(gender, slotName)
    local bucket = config.slotWardrobe[gender]
    if not bucket then return {} end
    return bucket[slotName] or {}
end

function config.findSlotForModel(gender, modelName)
    if not gender or not modelName or modelName == "" or modelName == "0" then
        return nil
    end
    local bucket = config.slotWardrobe[gender]
    if not bucket then
        return nil
    end
    for slotName, models in pairs(bucket) do
        for _, name in ipairs(models) do
            if name == modelName then
                return slotName
            end
        end
    end
    return nil
end

function config.isClothingAllowed(gender, model, tex)
    if not gender or not model or model == "" or model == "0" then
        return true
    end

    local blockedModels = config.blockedModels and config.blockedModels[gender]
    if blockedModels and blockedModels[model] then
        return false
    end

    local texNum = tonumber(tex) or 0
    if texNum <= 0 then
        return true
    end

    local blockedTex = config.blockedTextures and config.blockedTextures[gender]
    blockedTex = blockedTex and blockedTex[model]
    if not blockedTex then
        return true
    end

    return not blockedTex[texNum]
end

function config.clothingRequiresVip1(gender, model, tex)
    local bucket = config.vipTier1Textures and config.vipTier1Textures[gender]
    local rule = bucket and bucket[tostring(model or "")]
    if not rule then
        return false
    end
    local texNum = tonumber(tex) or 0
    if texNum <= 0 then
        return false
    end
    if rule.free and rule.free[texNum] then
        return false
    end
    return rule.all == true or (rule.list and rule.list[texNum] == true)
end

function config.isBalaclavaKeepHeadModel(modelName)
    return config.balaclava
        and config.balaclava.keepHeadModels
        and config.balaclava.keepHeadModels[tostring(modelName or "")] == true
end

function config.getBalaclavaHideHeadModels(gender)
    if gender ~= "male" or not config.balaclava then
        return {}
    end
    return config.balaclava.hideHeadModels or {}
end

function config.isCrossHeadHatModel(modelName)
    return config.crossHeadHatModels
        and config.crossHeadHatModels[tostring(modelName or "")] == true
end

function config.isHideHairHeadModel(modelName)
    return config.hideHairHeadModels
        and config.hideHairHeadModels[tostring(modelName or "")] == true
end

function config.isCrossGlassesModel(modelName)
    return config.crossGlassesModels
        and config.crossGlassesModels[tostring(modelName or "")] == true
end

function config.isMeshHairModel(modelName)
    modelName = tostring(modelName or "0")
    if modelName == "0" or modelName == "" then
        return false
    end
    if modelName:sub(1, 6) == "Cabelo" or modelName:sub(1, 5) == "hair." then
        return true
    end
    return false
end

function config.sanitizeSlot(gender, model, tex)
    model = tostring(model or "0")
    tex = tonumber(tex) or 0
    if model == "0" or tex <= 0 then
        return { model = "0", tex = 0 }
    end
    if not config.isClothingAllowed(gender, model, tex) then
        return { model = "0", tex = 0 }
    end
    return { model = model, tex = tex }
end

function config.sanitizeAppearance(gender, data)
    gender = gender == "female" and "female" or "male"
    local defaults = config.defaults[gender] or {}
    data = type(data) == "table" and data or {}

    local out = {}
    out.skintone = tonumber(data.skintone) or defaults.skintone or 1

    out.face = {}
    if type(data.face) == "table" then
        for fk, fv in pairs(data.face) do
            out.face[fk] = fv
        end
    elseif type(defaults.face) == "table" then
        for fk, fv in pairs(defaults.face) do
            out.face[fk] = fv
        end
    end

    for _, slotName in ipairs(config.slots) do
        local slot = data[slotName]
        local model, tex
        if type(slot) == "table" then
            model = slot.model or slot[1]
            tex = slot.tex or slot[2]
        elseif type(defaults[slotName]) == "table" then
            model = defaults[slotName].model
            tex = defaults[slotName].tex
        else
            model = "0"
            tex = 0
        end

        local clean = config.sanitizeSlot(gender, model, tex)
        if config.balaclava and clean.model == config.balaclava.model then
            local def = defaults[slotName]
            if type(def) == "table" then
                clean = config.sanitizeSlot(gender, def.model, def.tex)
            else
                clean = { model = "0", tex = 0 }
            end
        end
        if clean.model ~= "0" and not config.findSlotForModel(gender, clean.model) then
            local def = defaults[slotName]
            if type(def) == "table" then
                clean = config.sanitizeSlot(gender, def.model, def.tex)
            else
                clean = { model = "0", tex = 0 }
            end
        end
        out[slotName] = clean
    end

    out.tattoos = config.sanitizeTattoos(gender, data.tattoos)

    return out
end

function config.getNextAllowedTexture(gender, model, current, delta, maxTex)
    maxTex = tonumber(maxTex) or 1
    current = tonumber(current) or 1
    delta = tonumber(delta) or 1
    if maxTex < 1 then
        return nil
    end

    local nextTex = current
    for _ = 1, maxTex do
        nextTex = nextTex + delta
        if nextTex < 1 then
            nextTex = maxTex
        elseif nextTex > maxTex then
            nextTex = 1
        end
        if config.isClothingAllowed(gender, model, nextTex) then
            return nextTex
        end
    end

    return nil
end

function isMeshClothingAllowed(gender, model, tex)
    return config.isClothingAllowed(gender, model, tex)
end

function isMeshClothingVip1(gender, model, tex)
    return config.clothingRequiresVip1(gender, model, tex)
end

function getNextMeshAllowedTexture(gender, model, current, delta, maxTex)
    return config.getNextAllowedTexture(gender, model, current, delta, maxTex)
end

function sanitizeMeshAppearance(gender, data)
    return config.sanitizeAppearance(gender, data)
end

function isMeshHairModel(modelName)
    return config.isMeshHairModel(modelName)
end
