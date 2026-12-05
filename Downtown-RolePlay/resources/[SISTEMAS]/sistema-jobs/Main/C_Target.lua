--[[ Registro de perfiles cr_target en cliente ]]

local function registerProfiles()
    local targetRes = getResourceFromName("cr_target")
    if not targetRes or getResourceState(targetRes) ~= "running" then
        return
    end
    if not exports.cr_target or not exports.cr_target.registerTargetProfile then
        return
    end
    for profileId, def in pairs(ConfigJobs.TargetProfiles or {}) do
        exports.cr_target:registerTargetProfile(profileId, def)
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    registerProfiles()
end)

addEventHandler("onClientResourceStart", root, function(res)
    if getResourceName(res) == "cr_target" then
        registerProfiles()
    end
end)

addEventHandler("crp_target:profileRegistered", root, function()
    registerProfiles()
end)

addEvent("Samuelito:EntregaMesaOk", true)
addEventHandler("Samuelito:EntregaMesaOk", root, function()
    exports["crp_notify"]:AddDefault("success", "Trabajos Prision", "Puedes volver a cocina por otro plato (ojo + ALT).")
end)
