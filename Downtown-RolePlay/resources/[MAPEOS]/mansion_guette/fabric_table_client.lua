--[[ Mansión Guette — target cliente para mesa de fabricación privada ]]

local cfg = GuetteFabricCfg or {}
local PROFILE = tostring(cfg.targetProfile or "fabrica_guette")
local OBJECT_ID = tostring(cfg.objectId or "guette_204")

local profilesRegistered = false

function canShowGuetteFabricTarget(element)
    if not isElement(element) or getElementType(element) ~= "object" then
        return false
    end
    if tostring(getElementID(element)) ~= OBJECT_ID then
        return false
    end
    if getElementData(element, "crp_target:profile") ~= PROFILE then
        return false
    end
    -- Dueño o invitado con llave
    if getElementData(localPlayer, "mansionGuette:canFabric") == true then
        return true
    end
    if getElementData(localPlayer, "mansionGuette:isOwner") == true then
        return true
    end
    return getElementData(localPlayer, "mansionGuette:hasKey") == true
end

local function registerFabricTargetProfile()
    local targetRes = getResourceFromName("cr_target")
    if not targetRes or getResourceState(targetRes) ~= "running" then
        return false
    end
    if not exports.cr_target or not exports.cr_target.registerTargetProfile then
        return false
    end

    return exports.cr_target:registerTargetProfile(PROFILE, {
        label = "Mesa de fabricación",
        subtitle = "Mansión Guette · solo materiales",
        headerIcon = "icon_info",
        maxDistance = cfg.maxDistance or 4.0,
        options = {
            {
                id = cfg.targetOption or "abrir_fabrica",
                label = "Abrir fabricación",
                description = "Panel privado (dueño / invitados)",
                icon = "icon_chevron",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menú",
                icon = "icon_close_action",
                danger = true,
            },
        },
    }) == true
end

local function isFabricTableObject(obj)
    return isElement(obj)
        and getElementType(obj) == "object"
        and tostring(getElementID(obj)) == OBJECT_ID
end

local function tagFabricTable(obj)
    if not isFabricTableObject(obj) then
        return
    end
    local profile = getElementData(obj, "crp_target:profile")
    if profile and profile ~= "" and profile ~= PROFILE then
        return
    end
    setElementData(obj, "mansionGuette:fabricTable", true, false)
    setElementData(obj, "crp_target:profile", PROFILE, false)
end

local function scanFabricTables()
    local byId = getElementByID(OBJECT_ID)
    if isElement(byId) then
        tagFabricTable(byId)
    end
    for _, obj in ipairs(getElementsByType("object")) do
        tagFabricTable(obj)
    end
end

local function tryRegister()
    if registerFabricTargetProfile() then
        profilesRegistered = true
        scanFabricTables()
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    tryRegister()
end)

addEventHandler("onClientResourceStart", root, function(res)
    if getResourceName(res) == "cr_target" then
        profilesRegistered = false
        setTimer(tryRegister, 300, 1)
    end
end)

addEventHandler("onElementStreamIn", root, function()
    if getElementType(source) == "object" then
        tagFabricTable(source)
    end
end)
