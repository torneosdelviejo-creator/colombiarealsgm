local cfg = ConfigPuertas1492 or {}
local PROFILE_ID = tostring(cfg.profileId or "puerta_1492"):lower()
local MODEL_IDS = {}
do
    if type(cfg.modelIds) == "table" then
        for _, mid in ipairs(cfg.modelIds) do
            local n = tonumber(mid)
            if n then MODEL_IDS[n] = true end
        end
    end
    MODEL_IDS[tonumber(cfg.modelId) or 1492] = true
end

local doorPickList = {}

local function playerHasCeldasAccess()
    return getElementData(localPlayer, "puerta1492:celdasAccess") == true
end

function canPlayerUseDoor(element)
    if not isElement(element) then
        return false
    end
    if getElementData(element, "puerta1492:restricted") ~= true then
        return true
    end
    if playerHasCeldasAccess() then
        return true
    end
    local myCell = getElementData(localPlayer, "arrestos:celdaId")
    local doorCell = getElementData(element, "puerta1492:cellId")
    return myCell and doorCell and myCell == doorCell
end

local function isDoorObject(obj)
    return isElement(obj) and getElementType(obj) == "object" and MODEL_IDS[tonumber(getElementModel(obj)) or -1] == true
end

local function removeDoorFromPickList(obj)
    doorPickList[obj] = nil
end

local function addDoorToPickList(obj)
    if not isDoorObject(obj) then
        return
    end
    if not canPlayerUseDoor(obj) then
        removeDoorFromPickList(obj)
        return
    end
    doorPickList[obj] = true
    local profile = getElementData(obj, "crp_target:profile", true)
    if not profile or profile == "" then
        setElementData(obj, "crp_target:profile", PROFILE_ID, false)
    end
end

function getPickCandidates()
    local list = {}
    for obj in pairs(doorPickList) do
        if isElement(obj) then
            list[#list + 1] = obj
        else
            doorPickList[obj] = nil
        end
    end
    return list
end

local function registerDoorTargetProfile()
    local res = getResourceFromName("cr_target")
    if not res or getResourceState(res) ~= "running" then
        return false
    end
    if not exports.cr_target or not exports.cr_target.registerTargetProfile then
        return false
    end
    exports.cr_target:registerTargetProfile(PROFILE_ID, {
        label = "Puerta",
        subtitle = "Control de seguro",
        headerIcon = "icon_info",
        parentModelId = tonumber(cfg.modelId) or 1492,
        maxDistance = cfg.maxDistance or 4.0,
        options = {
            { id = "bloquear", label = "Poner seguro", description = "Bloquea la puerta", icon = "icon_close_action" },
            { id = "desbloquear", label = "Quitar seguro", description = "Permite empujar la puerta", icon = "icon_chevron" },
            { id = "cerrar", label = "Cerrar", description = "Cerrar menú", icon = "icon_close_action", danger = true },
        },
    })
    return true
end

local function ensureTargetProfile()
    if registerDoorTargetProfile() then
        return
    end
    setTimer(ensureTargetProfile, 500, 1)
end

local function playAtPosition(x, y, z, interior, dimension, soundType)
    local paths = cfg.sounds or {}
    local file = (soundType == "unlock") and paths.unlock or paths.lock
    local snd = nil

    if file and fileExists(file) then
        snd = playSound3D(file, x, y, z, false)
    end

    if not isElement(snd) then
        local fb = cfg.fallbackFrontEnd or {}
        local feId = (soundType == "unlock") and (fb.unlock or 33) or (fb.lock or 32)
        playSoundFrontEnd(tonumber(feId) or 32)
        return
    end

    setSoundMaxDistance(snd, tonumber(cfg.soundMaxDistance) or 28)
    setSoundVolume(snd, tonumber(cfg.soundVolume) or 0.85)
    setElementInterior(snd, tonumber(interior) or 0)
    setElementDimension(snd, tonumber(dimension) or 0)
end

addEvent("cr_puertas_1492:playSound", true)
addEventHandler("cr_puertas_1492:playSound", root, function(x, y, z, interior, dimension, soundType)
    local px, py, pz = getElementPosition(localPlayer)
    if getDistanceBetweenPoints3D(px, py, pz, tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0) > 45 then
        return
    end
    if getElementInterior(localPlayer) ~= (tonumber(interior) or 0) then
        return
    end
    if getElementDimension(localPlayer) ~= (tonumber(dimension) or 0) then
        return
    end
    playAtPosition(tonumber(x), tonumber(y), tonumber(z), interior, dimension, tostring(soundType or "lock"))
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    ensureTargetProfile()
    for _, obj in ipairs(getElementsByType("object", root, true)) do
        addDoorToPickList(obj)
    end
end)

addEventHandler("onClientElementStreamIn", root, function()
    addDoorToPickList(source)
end)

addEventHandler("onClientElementStreamOut", root, function()
    removeDoorFromPickList(source)
end)

addEventHandler("onClientElementDestroy", root, function()
    removeDoorFromPickList(source)
end)

addEventHandler("onClientElementDataChange", root, function(dataName)
    if dataName ~= "puerta1492:restricted" and dataName ~= "puerta1492:locked" then
        return
    end
    if isDoorObject(source) then
        addDoorToPickList(source)
    end
end)

addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
    if dataName ~= "puerta1492:celdasAccess" and dataName ~= "arrestos:celdaId" then
        return
    end
    for _, obj in ipairs(getElementsByType("object", root, true)) do
        addDoorToPickList(obj)
    end
end)
