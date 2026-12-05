local DOOR_MODEL_ID = 51242

local function newmodelsReady()
    local res = getResourceFromName("newmodels_red")
    return res and getResourceState(res) == "running" and exports.newmodels_red and exports.newmodels_red.addExternalModels
end

local function registerDoorModel()
    if not newmodelsReady() then
        return false
    end
    if exports.newmodels_red.removeExternalModels then
        exports.newmodels_red:removeExternalModels({ DOOR_MODEL_ID })
    end
    local base = ":" .. getResourceName(getThisResource()) .. "/puerta_entrega_fab"
    local ok, err = exports.newmodels_red:addExternalModels({
        {
            type = "object",
            id = DOOR_MODEL_ID,
            base_id = 1337,
            name = "puerta_entrega_fab",
            disableAutoFree = true,
            lodDistance = 300,
            loadFilesWithBaseModel = true,
            applyColAfterDff = true,
            path = {
                dff = base .. ".dff",
                txd = base .. ".txd",
                col = base .. ".col",
            },
        },
    }, false)
    if not ok then
        local msg = tostring(err or "")
        if not msg:find("duplicate", 1, true) then
            outputDebugString("[fabrica_modelo] No se registró puerta_entrega_fab: " .. msg, 1)
            return false
        end
    end
    outputDebugString("[fabrica_modelo] Puerta de entrega registrada como objeto " .. DOOR_MODEL_ID .. ".", 3)
    return true
end

addEventHandler("onResourceStart", resourceRoot, function()
    registerDoorModel()
end)

addEventHandler("onResourceStart", root, function(started)
    if getResourceName(started) == "newmodels_red" then
        setTimer(registerDoorModel, 300, 1)
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    if newmodelsReady() and exports.newmodels_red.removeExternalModels then
        exports.newmodels_red:removeExternalModels({ DOOR_MODEL_ID })
    end
end)
