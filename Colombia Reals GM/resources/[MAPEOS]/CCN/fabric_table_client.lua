--[[ CCN — target cliente para mesas de fabricación facción 68 ]]

local cfg = CcnFabricCfg or {}
local PROFILE = tostring(cfg.targetProfile or "fabrica_ccn")
local OBJECT_IDS = cfg.objectIds or {
    ["ccn_fabric_1"] = true,
    ["ccn_fabric_2"] = true,
}
local TABLE_POSITIONS = {
    { x = 204.7, y = 246.3, z = 2.6 },
    { x = 201.0, y = 246.4, z = 2.6 },
}

local function nearConfigured(obj)
    local x, y, z = getElementPosition(obj)
    for _, pos in ipairs(TABLE_POSITIONS) do
        if getDistanceBetweenPoints3D(x, y, z, pos.x, pos.y, pos.z) <= 1.5 then
            return true
        end
    end
    return false
end

function canShowCcnFabricTarget(element)
    if not isElement(element) or getElementType(element) ~= "object" then
        return false
    end
    local id = tostring(getElementID(element) or "")
    local isOurs = OBJECT_IDS[id] == true
        or getElementData(element, "ccn:fabricTable") == true
        or getElementData(element, "crp_target:profile") == PROFILE
        or (tonumber(getElementModel(element)) == 3383 and nearConfigured(element))
    if not isOurs then
        return false
    end
    return getElementData(localPlayer, "ccn:canFabric") == true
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
        subtitle = "CCN · AK y cargadores · solo materiales",
        headerIcon = "icon_info",
        maxDistance = cfg.maxDistance or 4.0,
        options = {
            {
                id = cfg.targetOption or "abrir_fabrica",
                label = "Abrir fabricación",
                description = "Panel CCN (AK / cargador AK)",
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
    if not isElement(obj) or getElementType(obj) ~= "object" then
        return false
    end
    local id = tostring(getElementID(obj) or "")
    return OBJECT_IDS[id] == true
        or (tonumber(getElementModel(obj)) == 3383 and nearConfigured(obj))
end

local function tagFabricTable(obj)
    if not isFabricTableObject(obj) then
        return
    end
    local profile = getElementData(obj, "crp_target:profile")
    if profile and profile ~= "" and profile ~= PROFILE then
        return
    end
    setElementData(obj, "ccn:fabricTable", true, false)
    setElementData(obj, "crp_target:profile", PROFILE, false)
end

local function scanFabricTables()
    for id in pairs(OBJECT_IDS) do
        local byId = getElementByID(id)
        if isElement(byId) then
            tagFabricTable(byId)
        end
    end
    for _, obj in ipairs(getElementsByType("object")) do
        tagFabricTable(obj)
    end
end

local function tryRegister()
    if registerFabricTargetProfile() then
        scanFabricTables()
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    tryRegister()
    setTimer(scanFabricTables, 2000, 1)
end)

addEventHandler("onClientResourceStart", root, function(res)
    if getResourceName(res) == "cr_target" then
        setTimer(tryRegister, 300, 1)
    end
end)

addEventHandler("onElementStreamIn", root, function()
    if getElementType(source) == "object" then
        tagFabricTable(source)
    end
end)
