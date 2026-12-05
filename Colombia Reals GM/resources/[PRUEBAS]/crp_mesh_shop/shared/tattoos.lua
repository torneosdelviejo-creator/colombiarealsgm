--[[
    Catálogo y helpers de tatuajes (modelo por diseño).

    Modelo de datos: appearance.tattoos = { [designName] = variant }
    - Cada diseño (frente, mejilla, antebrazo, pecho, etc.) es independiente y
      combinable con los demás; se pueden llevar varios a la vez.
    - variant es el número de textura (>=1). Ausente/0 = no aplicado.
    - Las variantes disponibles dependen del género (algunas solo existen para
      hombre o solo para mujer, y pueden tener huecos).
]]

local function seq(a, b)
    local t = {}
    for i = a, b do
        t[#t + 1] = i
    end
    return t
end

config.tattoos = {
    enabled = true,

    -- Zona base → materiales del DFF mesh
    zoneMaterials = {
        male = {
            rosto = { "body.head" },
            peito = { "body.torso" },
            barriga = { "body.meio" },
            braco = { "body.arm1", "body.arm2" },
            mao = { "body.hands1", "body.hands2" },
            coxa = { "body.coxa" },
            joelho = { "body.legs1", "body.legs2" },
            calcanhar = { "body.feet" },
        },
        female = {
            rosto = { "body.head" },
            peito = { "body.torso" },
            barriga = { "body.torso" },
            braco = { "body.arm" },
            mao = { "body.hands" },
            coxa = { "body.legs" },
            joelho = { "body.legs" },
            calcanhar = { "body.feet" },
        },
    },

    -- Registro de diseños. head=true → se compone en la cabeza (rebuildHeadFace).
    designs = {
        head_face_top   = { label = "Frente",            zones = { "rosto" }, head = true, male = { 1, 2, 3 },       female = {} },
        head_face_left  = { label = "Mejilla izquierda", zones = { "rosto" }, head = true, male = { 1, 2, 3, 4 },    female = {} },
        head_face_right = { label = "Mejilla derecha",   zones = { "rosto" }, head = true, male = { 1, 2, 3 },       female = {} },
        head_face_neck  = { label = "Cuello",            zones = { "rosto" }, head = true, male = { 1, 2, 3 },       female = {} },

        torso_arm_complete = { label = "Brazo completo",   zones = { "braco" }, male = { 1, 2, 3, 4, 5, 6, 7, 8, 10 ,11}, female = {} },
        torso_arm_top      = { label = "Brazo (superior)", zones = { "braco" }, male = seq(1, 7),  female = {} },
        torso_arm_bottom   = { label = "Antebrazo",        zones = { "braco" }, male = seq(1, 22), female = {} },
        torso_arm_hands    = { label = "Manos",            zones = { "mao" },   male = seq(1, 7),  female = {} },

        torso_chest_complete  = { label = "Pecho completo",  zones = { "peito" }, male = seq(1, 10), female = {} },
        torso_chest_top       = { label = "Pecho (centro)",  zones = { "peito" }, male = seq(1, 5),  female = seq(1, 12) },
        torso_chest_top_left  = { label = "Pecho izquierdo", zones = { "peito" }, male = seq(1, 13), female = { 1 } },
        torso_chest_top_right = { label = "Pecho derecho",   zones = { "peito" }, male = seq(1, 8),  female = { 1, 2, 3 } },

        torso_back_complete = { label = "Espalda completa", zones = { "peito" }, male = seq(1, 6), female = {} },
        torso_back_top      = { label = "Espalda alta",     zones = { "peito" }, male = { 1 },      female = { 1 } },
        torso_back_bottom   = { label = "Espalda baja",     zones = { "peito" }, male = seq(1, 9),  female = seq(1, 33) },

        torso_chest_bottom       = { label = "Abdomen (centro)",   zones = { "barriga" }, male = seq(1, 14), female = seq(1, 18) },
        torso_chest_bottom_left  = { label = "Abdomen izquierdo",  zones = { "barriga" }, male = {},         female = { 1 } },
        torso_chest_bottom_right = { label = "Abdomen derecho",    zones = { "barriga" }, male = {},         female = seq(1, 7) },

        legs_top = { label = "Pierna / muslo", zones = { "coxa", "joelho", "calcanhar" }, male = seq(1, 6), female = {} },
        -- Extra: solo aparecen en tienda si hay PNG (Clothes/Files/7/tattos o assets)
        legs_bottom = { label = "Pierna (inferior)", zones = { "joelho", "calcanhar" }, male = {}, female = {} },
        legs_left = { label = "Pierna izquierda", zones = { "coxa", "joelho" }, male = {}, female = {} },
        legs_right = { label = "Pierna derecha", zones = { "coxa", "joelho" }, male = {}, female = {} },
        torso_arm_shoulder = { label = "Hombro", zones = { "braco" }, male = {}, female = {} },
        head_face_chin = { label = "Mentón", zones = { "rosto" }, head = true, male = {}, female = {} },
        pack_extra = { label = "Nuevos", zones = { "peito", "braco" }, male = {}, female = {} },
    },

    -- Agrupación para la UI de la tienda (orden importa)
    areas = {
        { id = "head",    label = "Cara y cuello", designs = { "head_face_top", "head_face_left", "head_face_right", "head_face_neck", "head_face_chin" } },
        { id = "arm",     label = "Brazos",        designs = { "torso_arm_complete", "torso_arm_top", "torso_arm_bottom", "torso_arm_hands", "torso_arm_shoulder" } },
        { id = "chest",   label = "Pecho",         designs = { "torso_chest_complete", "torso_chest_top", "torso_chest_top_left", "torso_chest_top_right" } },
        { id = "back",    label = "Espalda",       designs = { "torso_back_complete", "torso_back_top", "torso_back_bottom" } },
        { id = "abdomen", label = "Abdomen",       designs = { "torso_chest_bottom", "torso_chest_bottom_left", "torso_chest_bottom_right" } },
        { id = "legs",    label = "Piernas",       designs = { "legs_top", "legs_bottom", "legs_left", "legs_right" } },
        { id = "nuevos",  label = "Nuevos",        designs = { "pack_extra" } },
    },
}

-- Orden estable de diseños (para compositar de forma determinista)
config.tattoos.designOrder = {}
for _, area in ipairs(config.tattoos.areas) do
    for _, designName in ipairs(area.designs) do
        config.tattoos.designOrder[#config.tattoos.designOrder + 1] = designName
    end
end

local function genderKey(gender)
    return gender == "female" and "female" or "male"
end

function config.getDesign(designName)
    return config.tattoos.designs[tostring(designName or "")]
end

local function uniqueSorted(values)
    local seen, out = {}, {}
    for _, v in ipairs(values or {}) do
        v = tonumber(v)
        if v and v > 0 and not seen[v] then
            seen[v] = true
            out[#out + 1] = v
        end
    end
    table.sort(out)
    return out
end

function config.getDesignVariants(gender, designName)
    local design = config.getDesign(designName)
    if not design then
        return {}
    end
    local listed = design[genderKey(gender)] or {}
    local found = {}
    for _, v in ipairs(listed) do
        found[#found + 1] = v
    end
    if type(fileExists) == "function" then
        for i = 1, 120 do
            if config.resolveTattooTexturePath(gender, designName, i) then
                found[#found + 1] = i
            end
        end
    end
    return uniqueSorted(found)
end

function config.isDesignAvailable(gender, designName)
    return #config.getDesignVariants(gender, designName) > 0
end

function config.isVariantAvailable(gender, designName, variant)
    variant = tonumber(variant) or 0
    if variant <= 0 or not config.getDesign(designName) then
        return false
    end
    for _, v in ipairs(config.getDesignVariants(gender, designName)) do
        if v == variant then
            return true
        end
    end
    if config.resolveTattooTexturePath(gender, designName, variant) then
        return true
    end
    -- Servidor: Clothes/assets pueden no ser visibles; no borrar tatuajes nuevos.
    if variant <= 80 and type(localPlayer) == "nil" then
        return true
    end
    return false
end

function config.getTattooMaterialsForZone(gender, zone)
    local bucket = config.tattoos.zoneMaterials[genderKey(gender)]
    if not bucket then
        return {}
    end
    return bucket[zone] or {}
end

function config.getDesignMaterials(gender, designName)
    local design = config.getDesign(designName)
    if not design then
        return {}
    end
    local out, seen = {}, {}
    for _, zone in ipairs(design.zones or {}) do
        for _, material in ipairs(config.getTattooMaterialsForZone(gender, zone)) do
            if not seen[material] then
                seen[material] = true
                out[#out + 1] = material
            end
        end
    end
    return out
end

function config.getSkintoneVariantForMaterial(gender, material)
    local list = config.skintone[genderKey(gender)]
    if not list then
        return 1
    end
    for _, row in ipairs(list) do
        if row[2] == material then
            return tonumber(row[3]) or 1
        end
    end
    return 1
end

local TATTOO_ASSET_ROOTS = {
    "assets/textures/tattos",
    ":Clothes/Files/7/tattos",
    ":Clothes/Files/7/tattoos",
    ":Clothes/Files/9/tattos",
    ":Clothes/Files/9/tattoos",
}

local function tattooFileCandidates(root, designName, variant, femaleFirst)
    local folder = tostring(root) .. "/" .. tostring(designName)
    local n = tostring(variant)
    local list
    if femaleFirst then
        list = {
            folder .. "/f_" .. n .. ".png",
            folder .. "/" .. n .. ".png",
            folder .. "/female_" .. n .. ".png",
        }
    else
        list = {
            folder .. "/" .. n .. ".png",
            folder .. "/f_" .. n .. ".png",
            folder .. "/male_" .. n .. ".png",
        }
    end
    if tostring(designName) == "pack_extra" then
        list[#list + 1] = tostring(root) .. "/" .. n .. ".png"
        list[#list + 1] = tostring(root) .. "/extra/" .. n .. ".png"
        list[#list + 1] = tostring(root) .. "/nuevos/" .. n .. ".png"
        if femaleFirst then
            list[#list + 1] = tostring(root) .. "/f_" .. n .. ".png"
        end
    end
    return list
end

function config.tattooTexturePath(gender, designName, variant)
    variant = tonumber(variant) or 1
    if variant <= 0 then
        variant = 1
    end
    local femaleFirst = genderKey(gender) == "female"
    local out = {}
    local seen = {}
    for _, root in ipairs(TATTOO_ASSET_ROOTS) do
        for _, rel in ipairs(tattooFileCandidates(root, designName, variant, femaleFirst)) do
            local path = config.assetPath(rel)
            if path and not seen[path] then
                seen[path] = true
                out[#out + 1] = path
            end
            if rel ~= path and not seen[rel] then
                seen[rel] = true
                out[#out + 1] = rel
            end
        end
    end
    return out
end

local tattooPathCache = {}

function config.resolveTattooTexturePath(gender, designName, variant)
    local key = tostring(gender or "") .. "|" .. tostring(designName or "") .. "|" .. tostring(variant or 0)
    local cached = tattooPathCache[key]
    if cached then
        return cached
    end
    for _, path in ipairs(config.tattooTexturePath(gender, designName, variant)) do
        if type(fileExists) == "function" and fileExists(path) then
            tattooPathCache[key] = path
            return path
        end
    end
    return nil
end

function config.sanitizeTattooVariant(gender, designName, variant)
    if config.isVariantAvailable(gender, designName, variant) then
        return tonumber(variant)
    end
    return 0
end

--- Normaliza el mapa de tatuajes: solo diseños válidos con variante disponible.
function config.sanitizeTattoos(gender, data)
    local out = {}
    if type(data) ~= "table" then
        return out
    end
    for designName, value in pairs(data) do
        if config.getDesign(designName) then
            local variant = value
            if type(value) == "table" then
                -- Compatibilidad con formato antiguo { model=, tex= }
                variant = value.tex or value[2] or 0
            end
            variant = config.sanitizeTattooVariant(gender, designName, variant)
            if variant > 0 then
                out[designName] = variant
            end
        end
    end
    return out
end

--- Overlays de una zona corporal (excluye la cabeza, que se hace aparte).
function config.collectTattooOverlaysForMaterial(gender, material, tattoos)
    local overlays = {}
    tattoos = type(tattoos) == "table" and tattoos or {}

    for _, designName in ipairs(config.tattoos.designOrder) do
        local variant = tonumber(tattoos[designName]) or 0
        local design = config.getDesign(designName)
        if design and not design.head and variant > 0 then
            for _, mat in ipairs(config.getDesignMaterials(gender, designName)) do
                if mat == material then
                    local path = config.resolveTattooTexturePath(gender, designName, variant)
                    if path then
                        overlays[#overlays + 1] = path
                    end
                    break
                end
            end
        end
    end

    return overlays
end

--- Conjunto de materiales corporales (no cabeza) con algún tatuaje activo.
function config.collectTattooBodyMaterials(gender, tattoos)
    local materials, order = {}, {}
    tattoos = type(tattoos) == "table" and tattoos or {}

    for _, designName in ipairs(config.tattoos.designOrder) do
        local variant = tonumber(tattoos[designName]) or 0
        local design = config.getDesign(designName)
        if design and not design.head and variant > 0 then
            for _, mat in ipairs(config.getDesignMaterials(gender, designName)) do
                if mat ~= config.faceHeadMaterial and not materials[mat] then
                    materials[mat] = true
                    order[#order + 1] = mat
                end
            end
        end
    end

    return order
end

--- Lista de rutas de overlays de la cabeza (frente + mejillas + cuello).
function config.collectHeadTattooOverlays(gender, tattoos)
    local overlays = {}
    tattoos = type(tattoos) == "table" and tattoos or {}

    for _, designName in ipairs(config.tattoos.designOrder) do
        local design = config.getDesign(designName)
        local variant = tonumber(tattoos[designName]) or 0
        if design and design.head and variant > 0 then
            local path = config.resolveTattooTexturePath(gender, designName, variant)
            if path then
                overlays[#overlays + 1] = path
            end
        end
    end

    if #overlays == 0 then
        return nil
    end
    return overlays
end

--- Catálogo estructurado para la tienda (solo diseños disponibles del género).
function config.buildTattooCatalog(gender)
    local out = { areas = {} }
    for _, area in ipairs(config.tattoos.areas) do
        local designs = {}
        for _, designName in ipairs(area.designs) do
            local variants = config.getDesignVariants(gender, designName)
            if #variants > 0 then
                local design = config.getDesign(designName)
                designs[#designs + 1] = {
                    id = designName,
                    label = design.label or designName,
                    variants = variants,
                }
            end
        end
        if #designs > 0 then
            out.areas[#out.areas + 1] = {
                id = area.id,
                label = area.label,
                designs = designs,
            }
        end
    end
    return out
end

function getMeshTattooCatalog(gender)
    return config.buildTattooCatalog(gender)
end
