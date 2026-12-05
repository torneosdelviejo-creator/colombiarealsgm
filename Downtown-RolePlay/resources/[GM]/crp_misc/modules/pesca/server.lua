local fishingPlayers = {}
local registeredModelIds = {}

local function resourcePath(rel)
    rel = tostring(rel or ""):gsub("^/+", "")
    if rel == "" then
        return nil
    end
    if rel:sub(1, 1) == ":" then
        return rel
    end
    return ":" .. getResourceName(getThisResource()) .. "/" .. rel
end

local function registerFishingModels()
    local cfg = FishingCfg or {}
    local rodId = tonumber(cfg.modelId)
    local rodBase = tonumber(cfg.baseModelId)
    local fishCfg = cfg.fish or {}
    local fishId = tonumber(fishCfg.modelId)
    local fishBase = tonumber(fishCfg.baseModelId)

    if not rodId or not rodBase or not cfg.dff or not cfg.txd then
        outputDebugString("[sistema-pesca] Config de caña incompleta.", 1)
        return false
    end
    if not fishId or not fishBase or not fishCfg.dff or not fishCfg.txd then
        outputDebugString("[sistema-pesca] Config de pez incompleta.", 1)
        return false
    end

    local nm = exports.newmodels_red
    if not nm or not nm.addExternalModels then
        outputDebugString("[sistema-pesca] newmodels_red no disponible.", 1)
        return false
    end

    local idsToRegister = { rodId, fishId }
    if nm.removeExternalModels then
        nm:removeExternalModels(idsToRegister)
    end

    local ok, err = nm:addExternalModels({
        {
            type = "object",
            id = rodId,
            base_id = rodBase,
            path = {
                dff = resourcePath(cfg.dff),
                txd = resourcePath(cfg.txd),
            },
            name = "cania_pesca",
            disableAutoFree = true,
        },
        {
            type = "ped",
            id = fishId,
            base_id = fishBase,
            path = {
                dff = resourcePath(fishCfg.dff),
                txd = resourcePath(fishCfg.txd),
            },
            name = "pez_pesca",
            disableAutoFree = true,
        },
    }, false)

    if not ok then
        outputDebugString("[sistema-pesca] addExternalModels falló: " .. tostring(err), 1)
        registeredModelIds = {}
        return false
    end

    registeredModelIds = idsToRegister
    outputDebugString("[sistema-pesca] Modelos registrados (caña " .. rodId .. ", pez " .. fishId .. ").", 3)
    return true
end

local function getSpots()
    if type(FishingCfg_getSpots) == "function" then
        local spots = FishingCfg_getSpots()
        if #spots > 0 then
            return spots
        end
    end
    local cfg = FishingCfg or {}
    if type(cfg.spots) == "table" and #cfg.spots > 0 then
        return cfg.spots
    end
    if cfg.spot then
        return { cfg.spot }
    end
    return {}
end

local function findNearestSpotIndex(player)
    local spots = getSpots()
    if #spots == 0 then
        return nil
    end
    local px, py, pz = getElementPosition(player)
    local radius = tonumber(FishingCfg.interactRadius) or 2.5
    local bestIndex, bestDist = nil, radius + 1
    for i = 1, #spots do
        local s = spots[i]
        local dist = getDistanceBetweenPoints3D(px, py, pz, s.x, s.y, s.z)
        if dist <= radius and dist < bestDist then
            bestDist = dist
            bestIndex = i
        end
    end
    return bestIndex
end

local function isNearSpot(player, spotIndex)
    local spots = getSpots()
    if #spots == 0 then
        return false
    end
    local index = tonumber(spotIndex)
    if not index then
        return findNearestSpotIndex(player) ~= nil
    end
    local spot = spots[index]
    if not spot then
        return false
    end
    local px, py, pz = getElementPosition(player)
    local radius = tonumber(FishingCfg.interactRadius) or 2.5
    return getDistanceBetweenPoints3D(px, py, pz, spot.x, spot.y, spot.z) <= radius
end

local function stopFishing(player, silent)
    if not isElement(player) or not fishingPlayers[player] then
        return
    end
    fishingPlayers[player] = nil
    removeElementData(player, "pesca.active")
    removeElementData(player, "pesca.spot")
    triggerClientEvent(root, "pesca:stopAnim", resourceRoot, player)
    if not silent then
        outputChatBox("Has dejado de pescar.", player, 200, 200, 200)
    end
end

local function startFishing(player)
    local cfg = FishingCfg or {}
    local modelId = tonumber(cfg.modelId)
    if not modelId then
        return
    end

    local spotIndex = findNearestSpotIndex(player)
    if not spotIndex then
        outputChatBox("Debes estar en la zona de pesca.", player, 255, 100, 100)
        return
    end

    if isPedInVehicle(player) then
        outputChatBox("Baja del vehículo para pescar.", player, 255, 100, 100)
        return
    end

    stopFishing(player, true)

    fishingPlayers[player] = spotIndex
    setElementData(player, "pesca.active", true, false)
    setElementData(player, "pesca.spot", spotIndex, false)

    triggerClientEvent(root, "pesca:playAnim", resourceRoot, player, spotIndex)
    outputChatBox("Estás pescando. Pulsa E de nuevo para parar.", player, 100, 200, 255)
end

addEvent("pesca:toggle", true)
addEventHandler("pesca:toggle", resourceRoot, function()
    local player = client
    if not isElement(player) then
        return
    end
    if fishingPlayers[player] then
        stopFishing(player)
    else
        startFishing(player)
    end
end)

addEvent("pesca:catchComplete", true)
addEventHandler("pesca:catchComplete", resourceRoot, function()
    local player = client
    if not isElement(player) or not fishingPlayers[player] then
        return
    end
    stopFishing(player, true)
    outputChatBox("¡Has pescado un pez!", player, 100, 255, 100)
end)

addEventHandler("onResourceStart", resourceRoot, function()
    registerFishingModels()
    setTimer(function()
        for _, player in ipairs(getElementsByType("player")) do
            if getElementData(player, "pesca.active") then
                local spotIndex = tonumber(getElementData(player, "pesca.spot")) or findNearestSpotIndex(player) or 1
                fishingPlayers[player] = spotIndex
                triggerClientEvent(root, "pesca:playAnim", resourceRoot, player, spotIndex)
            end
        end
    end, 400, 1)
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for player in pairs(fishingPlayers) do
        if isElement(player) then
            triggerClientEvent(player, "pesca:stopAnim", resourceRoot, player)
        end
    end
    fishingPlayers = {}
end)

addEventHandler("onPlayerQuit", root, function()
    fishingPlayers[source] = nil
    removeElementData(source, "pesca.active")
end)

addEventHandler("onCharacterLogout", root, function()
    stopFishing(source, true)
end)

addEventHandler("onPlayerWasted", root, function()
    stopFishing(source, true)
end)

setTimer(function()
    for player, spotIndex in pairs(fishingPlayers) do
        if isElement(player) and not isNearSpot(player, spotIndex) then
            stopFishing(player)
            outputChatBox("Te alejaste de la zona de pesca.", player, 255, 165, 0)
        end
    end
end, 1000, 0)

addEventHandler("onPlayerResourceStart", root, function(startedResource)
    if startedResource ~= resource then
        return
    end
    local nm = exports.newmodels_red
    if nm and nm.resyncCustomModelsForPlayer then
        nm:resyncCustomModelsForPlayer(source)
    end
    for player, spotIndex in pairs(fishingPlayers) do
        if isElement(player) then
            triggerClientEvent(source, "pesca:playAnim", resourceRoot, player, spotIndex)
        end
    end
end)
