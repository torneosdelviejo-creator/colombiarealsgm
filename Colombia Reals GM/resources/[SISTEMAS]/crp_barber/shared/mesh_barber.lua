--[[ Opciones mesh (crp_mesh_character) para la barbería — cabello DFF + capas faciales ]]

MeshBarber = {
    hair = {
        male = {
            { model = "0", label = "Sin cabello", texMax = 0 },
            { model = "Cabelo1", label = "Cabelo 1", texMax = 4 },
            { model = "Cabelo2", label = "Cabelo 2", texMax = 12 },
            { model = "Cabelo5", label = "Cabelo 5", texMax = 5 },
        },
        female = {
            { model = "0", label = "Sin cabello", texMax = 0 },
            { model = "hair.1", label = "Hair 1", texMax = 9 },
            { model = "hair.3", label = "Hair 3", texMax = 9 },
            { model = "hair.4", label = "Hair 4", texMax = 9 },
        },
    },

    schema = {
        male = {
            { label = "Cabello", kind = "head" },
            { label = "Ojos", kind = "face", key = "eyes", min = 0, max = 7 },
            { label = "Ceja", kind = "face", key = "eyebrow", min = 0, max = 9 },
            { label = "Barba", kind = "face", key = "beard", min = 0, max = 14 },
        },
        female = {
            { label = "Cabello", kind = "head" },
            { label = "Ojos", kind = "face", key = "eyes", min = 0, max = 6 },
            { label = "Ceja", kind = "face", key = "eyebrow", min = 0, max = 9 },
            { label = "Rubor", kind = "face", key = "blush", min = 0, max = 5 },
            { label = "Labial", kind = "face", key = "lipstick", min = 0, max = 9 },
        },
    },
}

function MeshBarber.getGenderByModel(modelId)
    modelId = tonumber(modelId) or 0
    if modelId == 9 or modelId == 2 then
        return "female"
    end
    return "male"
end

function MeshBarber.getHairList(gender)
    return MeshBarber.hair[gender] or MeshBarber.hair.male
end

function MeshBarber.getSchema(gender)
    return MeshBarber.schema[gender] or MeshBarber.schema.male
end

function MeshBarber.getHairIndex(gender, modelName)
    local list = MeshBarber.getHairList(gender)
    modelName = tostring(modelName or "0")
    for i, entry in ipairs(list) do
        if entry.model == modelName then
            return i
        end
    end
    return 1
end

function MeshBarber.getHairEntry(gender, index)
    local list = MeshBarber.getHairList(gender)
    index = math.max(1, math.min(#list, tonumber(index) or 1))
    return list[index]
end

function MeshBarber.defaultData(gender)
    gender = gender or "male"
    local firstHair = MeshBarber.getHairEntry(gender, 2)
    return {
        mesh = true,
        head = { model = firstHair and firstHair.model or "0", tex = 1 },
        face = { eyes = 0, eyebrow = 0, beard = 0, blush = 0, lipstick = 0, makeup = 0 },
    }
end

function MeshBarber.snapshotFromAppearance(appearance, gender)
    local head = type(appearance) == "table" and type(appearance.head) == "table" and appearance.head or {}
    local face = type(appearance) == "table" and type(appearance.face) == "table" and appearance.face or {}
    return {
        mesh = true,
        head = {
            model = tostring(head.model or "0"),
            tex = tonumber(head.tex) or 0,
        },
        face = {
            eyes = tonumber(face.eyes) or 0,
            eyebrow = tonumber(face.eyebrow) or 0,
            beard = tonumber(face.beard) or 0,
            blush = tonumber(face.blush) or 0,
            lipstick = tonumber(face.lipstick) or 0,
            makeup = tonumber(face.makeup) or 0,
        },
    }
end

function MeshBarber.applyToAppearance(appearance, data)
    if type(appearance) ~= "table" or type(data) ~= "table" then
        return appearance
    end
    if type(data.head) == "table" then
        appearance.head = {
            model = tostring(data.head.model or "0"),
            tex = tonumber(data.head.tex) or 0,
        }
    end
    if type(data.face) == "table" then
        appearance.face = appearance.face or {}
        for k, v in pairs(data.face) do
            appearance.face[k] = tonumber(v) or 0
        end
    end
    return appearance
end

function MeshBarber.deepCopy(tbl)
    if type(tbl) ~= "table" then
        return tbl
    end
    local out = {}
    for k, v in pairs(tbl) do
        out[k] = type(v) == "table" and MeshBarber.deepCopy(v) or v
    end
    return out
end
