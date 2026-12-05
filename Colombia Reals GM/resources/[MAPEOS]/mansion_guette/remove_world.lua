--[[
  Aplica removeWorldObject del .map (mansion_guette no es resource type=map).
]]

local function applyRemoves(doRemove)
    local removes = getElementsByType("removeWorldObject", resourceRoot)
    for i = 1, #removes do
        local el = removes[i]
        local model = tonumber(getElementData(el, "model"))
        local lodModel = tonumber(getElementData(el, "lodModel")) or 0
        local radius = tonumber(getElementData(el, "radius")) or 80
        local x = tonumber(getElementData(el, "posX"))
        local y = tonumber(getElementData(el, "posY"))
        local z = tonumber(getElementData(el, "posZ"))
        local interior = tonumber(getElementData(el, "interior")) or -1
        if model and x and y and z then
            if doRemove then
                removeWorldModel(model, radius, x, y, z, interior)
                if lodModel and lodModel > 0 then
                    removeWorldModel(lodModel, radius, x, y, z, interior)
                end
            else
                restoreWorldModel(model, radius, x, y, z, interior)
                if lodModel and lodModel > 0 then
                    restoreWorldModel(lodModel, radius, x, y, z, interior)
                end
            end
        end
    end
    if doRemove and #removes > 0 then
        outputDebugString("[mansion_guette] Faro removido (" .. #removes .. " entradas).", 3)
    end
end

addEventHandler("onResourceStart", resourceRoot, function()
    applyRemoves(true)
end)

addEventHandler("onResourceStop", resourceRoot, function()
    applyRemoves(false)
end)
