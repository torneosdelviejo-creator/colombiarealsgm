--[[ crp_gummy — perfil cr_target para mesas de procesamiento ]]

local C = GummyConfig

local function isFactionLeaderOrDirectivo()
    if not isElement(localPlayer) then
        return false
    end
    -- El export de factions es de servidor; el rol llega por element data.
    return getElementData(localPlayer, "crp_gummy:canOpen") == true
end

local function isFactionMember()
    if not isElement(localPlayer) then
        return false
    end
    return getElementData(localPlayer, "crp_gummy:member") == true
        or getElementData(localPlayer, "crp_gummy:canOpen") == true
end

local function isWorkerAtTable(tableElement)
    if not isElement(tableElement) then
        return false
    end
    local workers = getElementData(tableElement, "crp_gummy:workers")
    if type(workers) ~= "table" then
        return false
    end
    local serial = getPlayerSerial(localPlayer)
    for _, workerSerial in ipairs(workers) do
        if workerSerial == serial then
            return true
        end
    end
    return false
end

function canShowGummyTarget(tableElement)
    if not GummyTable.isStationObject(tableElement) then
        return false
    end
    if getElementData(tableElement, "crp_target:profile") ~= C.TARGET_PROFILE then
        return false
    end
    if isFactionLeaderOrDirectivo() then
        return true
    end
    if isWorkerAtTable(tableElement) then
        return true
    end
    local workerCount = tonumber(getElementData(tableElement, "crp_gummy:workerCount")) or 0
    if workerCount > 0 and isFactionMember() then
        return true
    end
    return false
end

local function registerGummyTargetProfile()
    local targetRes = getResourceFromName("cr_target")
    if not targetRes or getResourceState(targetRes) ~= "running" then
        return false
    end
    if not exports.cr_target or not exports.cr_target.registerTargetProfile then
        return false
    end

    return exports.cr_target:registerTargetProfile(C.TARGET_PROFILE, {
        label = "Mesa de gomitas",
        subtitle = "Procesamiento cooperativo (hasta 3 personas)",
        headerIcon = "agregar-maceta",
        maxDistance = C.TABLE_MAX_DISTANCE or 4.0,
        options = {
            {
                id = C.TARGET_OPTION,
                label = "Procesar gomitas",
                description = "Abrir la estación de trabajo",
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

local function tagGummyTable(obj)
    if not GummyTable.isStationObject(obj) then
        return
    end
    local profile = getElementData(obj, "crp_target:profile")
    if profile == "fabricav2" or profile == "fabrica_guette" or profile == "fabrica_ccn" then
        return
    end
    if profile and profile ~= "" and profile ~= C.TARGET_PROFILE then
        return
    end
    setElementData(obj, "crp_gummy:table", true, false)
    setElementData(obj, "crp_target:profile", C.TARGET_PROFILE, false)
end

local function scanGummyTables()
    for _, obj in ipairs(getElementsByType("object")) do
        tagGummyTable(obj)
    end
end

local function tryRegister()
    if registerGummyTargetProfile() then
        scanGummyTables()
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    tryRegister()
end)

addEventHandler("onClientResourceStart", root, function(res)
    if getResourceName(res) == "cr_target" then
        setTimer(tryRegister, 300, 1)
    end
end)

addEventHandler("onElementStreamIn", root, function()
    if getElementType(source) == "object" then
        tagGummyTable(source)
    end
end)

addEventHandler("onElementCreate", root, function()
    if getElementType(source) == "object" then
        tagGummyTable(source)
    end
end)
