--[[ Catálogo de tatuajes de la tienda: se obtiene de crp_mesh_character ]]

MeshTattooCatalog = {}

function MeshTattooCatalog.getGender()
    if not localPlayer or not isElement(localPlayer) then
        return "male"
    end
    local model = getElementModel(localPlayer)
    if model == 9 or model == 2 then
        return "female"
    end
    return "male"
end

--- Devuelve { areas = { { id, label, designs = { { id, label, variants={..} } } } } }
function MeshTattooCatalog.fetch(gender)
    local res = getResourceFromName("crp_mesh_character")
    if not res or getResourceState(res) ~= "running" then
        return { areas = {} }
    end
    local ok, catalog = pcall(function()
        return exports.crp_mesh_character:getMeshTattooCatalog(gender)
    end)
    if ok and type(catalog) == "table" and type(catalog.areas) == "table" then
        return catalog
    end
    return { areas = {} }
end
