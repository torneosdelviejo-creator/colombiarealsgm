local MIN_BET = (CasinoConfig.economy and CasinoConfig.economy.minBet) or 1000
local DEFAULT_MONEY_SOURCE = (CasinoConfig.economy and CasinoConfig.economy.defaultMoneySource) or "cash"
local MAX_BET = math.min(500000, tonumber(CasinoConfig.economy and CasinoConfig.economy.maxBet) or 500000)
local OBJECT_ACTIVATION = (CasinoConfig.interaction and CasinoConfig.interaction.objectActivation) or {}
local USE_TARGET = (CasinoConfig.interaction and CasinoConfig.interaction.useTarget) == true

local blackjackTables = {}
local rouletteTables = {}
local crazyTimeTables = {}
local configuredObjects = {}
local casinoObjects = {}
local dimensionMirrors = {}
local interiorDimPlayerCount = {}
local playerWorldKey = {}
local minesSessions = {}
local scratchSessions = {}
local syncedClients = {}
local slotsCooldown = {}

local ensureBlackjackTable, ensureRouletteTable, ensureCrazyTimeTable
local buildPublicCrazyTimeState

local BLACKJACK_NEAR_RADIUS = 8.0

local RED_NUMBERS = {
    [1] = true, [3] = true, [5] = true, [7] = true, [9] = true,
    [12] = true, [14] = true, [16] = true, [18] = true,
    [19] = true, [21] = true, [23] = true, [25] = true, [27] = true,
    [30] = true, [32] = true, [34] = true, [36] = true
}

local SHARED_MODEL_2325 = 2325

local function getRuleModels(rule)
    if type(rule) ~= "table" then
        return {}
    end

    local models = {}
    local seen = {}

    local function add(modelId)
        modelId = tonumber(modelId)
        if modelId and not seen[modelId] then
            seen[modelId] = true
            models[#models + 1] = modelId
        end
    end

    if type(rule.models) == "table" then
        for _, modelId in ipairs(rule.models) do
            add(modelId)
        end
    end

    add(rule.model)
    return models
end

local function buildCasinoModelSet()
    local set = {}
    for _, rule in pairs(OBJECT_ACTIVATION) do
        for _, modelId in ipairs(getRuleModels(rule)) do
            set[modelId] = true
        end
    end
    return set
end

local CASINO_MODELS = buildCasinoModelSet()

local TARGET_PROFILE_BY_GAME = {
    slots = "casino_slots",
    blackjack = "casino_blackjack",
    roulette = "casino_roulette",
    crazytime = "casino_crazytime",
}

local DUO_2325_PROFILE = "casino_duo_2325"

local function getObjectModels(obj)
    local base = tonumber(getElementModel(obj)) or 0
    local custom = base
    if exports.newmodels_red then
        local ok, mid = pcall(function()
            return exports.newmodels_red:getElementCustomModel(obj)
        end)
        if ok and tonumber(mid) then
            custom = tonumber(mid)
        end
    end
    return base, custom
end

local function objectMatchesModel(obj, expectedModel)
    expectedModel = tonumber(expectedModel)
    if not expectedModel or not isElement(obj) then
        return false
    end
    local base, custom = getObjectModels(obj)
    return base == expectedModel or custom == expectedModel
end

local function objectMatchesRule(obj, rule)
    if not isElement(obj) or type(rule) ~= "table" then
        return false
    end
    for _, modelId in ipairs(getRuleModels(rule)) do
        if objectMatchesModel(obj, modelId) then
            return true
        end
    end
    return false
end

local function ruleIsShared2325(rule)
    local models = getRuleModels(rule)
    return #models == 1 and models[1] == SHARED_MODEL_2325
end

local function isCasinoModelObject(obj)
    if not isElement(obj) then
        return false
    end
    local base, custom = getObjectModels(obj)
    return CASINO_MODELS[base] or CASINO_MODELS[custom] or false
end

local function trackCasinoObject(obj)
    if isElement(obj) then
        casinoObjects[obj] = true
    end
end

local function untrackCasinoObject(obj)
    casinoObjects[obj] = nil
end

local function forEachCasinoObject(callback)
    for obj in pairs(casinoObjects) do
        if isElement(obj) then
            callback(obj)
        else
            casinoObjects[obj] = nil
        end
    end
end

local tagCasinoObject
local scanAndTagCasinoObjects

local function isTemplateMapDimension(dimension)
    return (tonumber(dimension) or 0) <= 0
end

local function isSharedInteriorMapObject(obj)
    if not isElement(obj) then
        return false
    end
    return getElementInterior(obj) > 0 and isTemplateMapDimension(getElementDimension(obj))
end

local function isInstancedInteriorPlayer(player)
    if not isElement(player) then
        return false
    end
    return getElementInterior(player) > 0 and getElementDimension(player) > 0
end

local function isPlayerSameWorldAsObject(player, obj)
    if not isElement(player) or not isElement(obj) then
        return false
    end
    if getElementInterior(player) ~= getElementInterior(obj) then
        return false
    end
    local playerDim = getElementDimension(player)
    local objectDim = getElementDimension(obj)
    if playerDim == objectDim then
        return true
    end
    return playerDim > 0 and isSharedInteriorMapObject(obj)
end

local function worldKey(interior, dimension)
    return tostring(tonumber(interior) or 0) .. ":" .. tostring(tonumber(dimension) or 0)
end

local function parseWorldKey(key)
    if not key then
        return nil, nil
    end
    local interior, dimension = key:match("^(%d+):(%d+)$")
    return tonumber(interior), tonumber(dimension)
end

local function destroyMirrorsForKey(key)
    local bucket = dimensionMirrors[key]
    if not bucket then
        return
    end
    for _, clone in pairs(bucket) do
        if isElement(clone) then
            configuredObjects[clone] = nil
            untrackCasinoObject(clone)
            destroyElement(clone)
        end
    end
    dimensionMirrors[key] = nil
end

local function createMirrorClone(sourceObj, interior, dimension)
    if not isElement(sourceObj) or getElementData(sourceObj, "casino:dimMirror") then
        return nil
    end

    local x, y, z = getElementPosition(sourceObj)
    local rx, ry, rz = getElementRotation(sourceObj)
    local model = getElementModel(sourceObj)
    local clone = createObject(model, x, y, z, rx, ry, rz)
    if not clone then
        return nil
    end

    setElementInterior(clone, interior)
    setElementDimension(clone, dimension)
    setElementAlpha(clone, 0)
    setElementFrozen(clone, true)
    setObjectBreakable(clone, false)
    setElementCollisionsEnabled(clone, false)
    setElementData(clone, "casino:dimMirror", true, true)

    local srcConfigId = getElementData(sourceObj, "casino:configId")
    if not srcConfigId or srcConfigId == "" then
        srcConfigId = "obj_" .. tostring(getElementID(sourceObj))
    end
    setElementData(clone, "casino:configId", srcConfigId .. "_dim_" .. tostring(dimension), true)

    local srcGameType = getElementData(sourceObj, "casino:gameType")
    if srcGameType then
        setElementData(clone, "casino:gameType", srcGameType, true)
    end

    configuredObjects[clone] = nil
    tagCasinoObject(clone)
    return clone
end

local function ensureMirrorsForInteriorDimension(interior, dimension)
    interior = tonumber(interior) or 0
    dimension = tonumber(dimension) or 0
    if interior <= 0 or dimension <= 0 then
        return
    end

    local key = worldKey(interior, dimension)
    if dimensionMirrors[key] then
        return
    end

    dimensionMirrors[key] = {}
    local bucket = dimensionMirrors[key]

    forEachCasinoObject(function(obj)
        if isSharedInteriorMapObject(obj)
            and getElementInterior(obj) == interior
            and isTemplateMapDimension(getElementDimension(obj)) then
            local clone = createMirrorClone(obj, interior, dimension)
            if clone then
                bucket[obj] = clone
            end
        end
    end)
end

local function applyWorldKeyDelta(key, delta)
    if not key then
        return
    end

    local interior, dimension = parseWorldKey(key)
    if not interior or interior <= 0 or not dimension or dimension <= 0 then
        return
    end

    interiorDimPlayerCount[key] = (interiorDimPlayerCount[key] or 0) + delta
    if interiorDimPlayerCount[key] <= 0 then
        interiorDimPlayerCount[key] = nil
        destroyMirrorsForKey(key)
    elseif delta > 0 and interiorDimPlayerCount[key] == 1 then
        setTimer(function()
            if (interiorDimPlayerCount[key] or 0) > 0 then
                ensureMirrorsForInteriorDimension(interior, dimension)
            end
        end, 50, 1)
    end
end

local function syncPlayerWorld(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end

    local newKey = worldKey(getElementInterior(player), getElementDimension(player))
    local oldKey = playerWorldKey[player]
    if oldKey == newKey then
        return
    end

    if oldKey then
        applyWorldKeyDelta(oldKey, -1)
    end
    playerWorldKey[player] = newKey
    applyWorldKeyDelta(newKey, 1)
end

local function refreshAllPlayerWorlds()
    for _, player in ipairs(getElementsByType("player")) do
        syncPlayerWorld(player)
    end
end

local function destroyAllMirrors()
    for key in pairs(dimensionMirrors) do
        destroyMirrorsForKey(key)
    end
    interiorDimPlayerCount = {}
end

local function scrubCasinoTargetElementData(obj)
    if USE_TARGET or not isElement(obj) then
        return
    end
    setElementData(obj, "crp_target:profile", nil, true)
end

local function applyTargetProfile(obj, gameType)
    if not USE_TARGET or not isElement(obj) then
        if isElement(obj) then
            setElementData(obj, "crp_target:profile", nil, true)
        end
        return
    end

    local profileId = TARGET_PROFILE_BY_GAME[gameType]
    if objectMatchesModel(obj, SHARED_MODEL_2325) then
        profileId = DUO_2325_PROFILE
    end

    if not profileId then
        return
    end

    setElementData(obj, "crp_target:profile", profileId, true)
    if isSharedInteriorMapObject(obj) then
        setElementData(obj, "crp_target:sharedInteriorMap", true, true)
    end

    local targetRes = getResourceFromName("cr_target")
    if targetRes and getResourceState(targetRes) == "running"
        and exports.cr_target and exports.cr_target.setElementTargetProfile then
        exports.cr_target:setElementTargetProfile(obj, profileId)
    end
end

local function getModelForGameType(gameType)
    local rule = OBJECT_ACTIVATION[gameType]
    if not rule then
        return nil
    end
    return tonumber(rule.model)
end

local function getGameDefaults(gameType)
    local section = CasinoConfig[gameType]
    return (section and section.defaults) or {}
end

local function round(value, decimals)
    local p = 10 ^ (decimals or 2)
    return math.floor((tonumber(value) or 0) * p + 0.5) / p
end

local function clampMinBet(value)
    local v = tonumber(value) or MIN_BET
    return math.max(1, math.min(v, MAX_BET))
end

local function clampMaxBet(value, fallback)
    local f = tonumber(fallback) or MAX_BET
    local v = tonumber(value) or f
    local capped = math.max(1, math.min(v, MAX_BET))
    if CasinoTreasury and CasinoTreasury.getEffectiveMaxBet then
        capped = math.min(capped, CasinoTreasury.getEffectiveMaxBet(capped))
    end
    return capped
end

local function getMachineConfig(gameType, machineId)
    local defs = getGameDefaults(gameType)
    local minBet = clampMinBet(defs.minBet)
    local maxBet = clampMaxBet(defs.maxBet, MAX_BET)
    if maxBet < minBet then
        maxBet = minBet
    end

    return {
        id = machineId or "default",
        name = defs.name or gameType,
        minBet = minBet,
        maxBet = maxBet,
        maxSeats = defs.maxSeats,
        joinCountdownSec = defs.joinCountdownSec
    }
end

local function resolveObjectGameType(obj)
    if not obj or not isElement(obj) then
        return nil
    end

    local tagged = getElementData(obj, "casino:gameType")
    if tagged == "slots" or tagged == "blackjack" or tagged == "roulette" or tagged == "mines" or tagged == "scratch" then
        return tagged
    end

    if objectMatchesModel(obj, SHARED_MODEL_2325) then
        return nil
    end

    for gameType, rule in pairs(OBJECT_ACTIVATION) do
        if not ruleIsShared2325(rule) and objectMatchesRule(obj, rule) then
            return gameType
        end
    end

    return nil
end

local function objectSupportsGameType(obj, gameType)
    if not obj or not isElement(obj) or not gameType then
        return false
    end

    local objGame = resolveObjectGameType(obj)
    if objGame == gameType then
        return true
    end

    if objectMatchesModel(obj, SHARED_MODEL_2325) and (gameType == "mines" or gameType == "scratch") then
        return true
    end

    return false
end

local function getObjectActivationRange(gameType, fallbackRadius)
    local rule = gameType and OBJECT_ACTIVATION[gameType]
    local fromRule = rule and tonumber(rule.range)
    local fb = tonumber(fallbackRadius) or 2.5
    return math.max(fromRule or 0, fb)
end

local function normalizeConfigId(configId)
    if configId == nil then
        return nil
    end
    local value = tostring(configId)
    if value == "" then
        return nil
    end
    return value:gsub("_dim_%d+$", "")
end

local function configIdsMatch(a, b)
    if a == nil or b == nil then
        return false
    end
    local sa = normalizeConfigId(a) or tostring(a)
    local sb = normalizeConfigId(b) or tostring(b)
    return sa ~= "" and sb ~= "" and sa == sb
end

local function findTableEntry(tables, tableId)
    if not tables or tableId == nil then
        return nil, nil
    end

    if tables[tableId] then
        return tables[tableId], tableId
    end

    local baseId = normalizeConfigId(tableId)
    if baseId and tables[baseId] then
        return tables[baseId], baseId
    end

    for id, data in pairs(tables) do
        if configIdsMatch(id, tableId) then
            return data, id
        end
    end

    return nil, nil
end

local function getProximityDistance(player, obj)
    local px, py, pz = getElementPosition(player)
    local ox, oy, oz = getElementPosition(obj)
    local dist2d = getDistanceBetweenPoints2D(px, py, ox, oy)
    if isInstancedInteriorPlayer(player) then
        return dist2d
    end
    if dist2d <= 0.01 then
        return dist2d
    end
    return math.min(dist2d, getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz))
end

local function getEffectiveActivationRange(player, gameType, fallbackRadius)
    local range = getObjectActivationRange(gameType, fallbackRadius)
    if isInstancedInteriorPlayer(player) then
        range = range + 2.5
    end
    return range
end

local function getCasinoTableObject(tableData)
    if not tableData then
        return nil
    end

    if tableData.object and isElement(tableData.object) then
        return tableData.object
    end

    local wantId = tostring(tableData.id or "")
    if wantId == "" then
        return nil
    end

    local found = nil
    forEachCasinoObject(function(obj)
        if not found and configIdsMatch(getElementData(obj, "casino:configId"), wantId) then
            tableData.object = obj
            found = obj
        end
    end)

    return found
end

local function isPlayerNearObject(player, obj, gameType, fallbackRadius)
    if not player or not isElement(player) or not obj or not isElement(obj) then
        return false
    end
    if not isPlayerSameWorldAsObject(player, obj) then
        return false
    end

    local range = getEffectiveActivationRange(player, gameType, fallbackRadius)
    return getProximityDistance(player, obj) <= range
end

local function ensureCasinoObjectTagged(obj)
    if not isElement(obj) or not isCasinoModelObject(obj) then
        return false
    end
    if not getElementData(obj, "casino:interactive") then
        tagCasinoObject(obj)
    end
    return getElementData(obj, "casino:interactive") == true
end

local function scoreCasinoCandidate(player, obj, dist, gameTypeFilter)
    local score = dist
    if getElementDimension(obj) == getElementDimension(player) then
        score = score - 1000
    end
    if gameTypeFilter and resolveObjectGameType(obj) == gameTypeFilter then
        score = score - 100
    end
    return score
end

local function findNearestCasinoObject(player, gameTypeFilter, fallbackRadius)
    if not player or not isElement(player) then
        return nil
    end

    local best = nil
    local bestScore = nil

    forEachCasinoObject(function(obj)
        if not isPlayerSameWorldAsObject(player, obj) then
            return
        end
        if gameTypeFilter and not objectSupportsGameType(obj, gameTypeFilter) then
            return
        end

        local rule = gameTypeFilter and OBJECT_ACTIVATION[gameTypeFilter]
        if gameTypeFilter and not (rule and objectMatchesRule(obj, rule)) then
            return
        end

        local range = getEffectiveActivationRange(
            player,
            gameTypeFilter or resolveObjectGameType(obj),
            fallbackRadius
        )
        local dist = getProximityDistance(player, obj)
        if dist > range then
            return
        end

        local score = scoreCasinoCandidate(player, obj, dist, gameTypeFilter)
        if not best or score < bestScore then
            bestScore = score
            best = {
                object = obj,
                gameType = gameTypeFilter or resolveObjectGameType(obj),
                configId = getElementData(obj, "casino:configId"),
                dist = dist
            }
        end
    end)

    return best
end

local function isPlayerNearGameObject(player, gameType, configId, fallbackRadius)
    if not player or not isElement(player) or not gameType then
        return false
    end

    if configId then
        local found = false
        forEachCasinoObject(function(obj)
            if not found and configIdsMatch(getElementData(obj, "casino:configId"), configId) then
                if objectSupportsGameType(obj, gameType) then
                    found = isPlayerNearObject(player, obj, gameType, fallbackRadius)
                end
            end
        end)
        return found
    end

    return findNearestCasinoObject(player, gameType, fallbackRadius) ~= nil
end

local function isPlayerNearCasinoTable(player, tableData, gameType, fallbackRadius)
    if not player or not isElement(player) or not tableData then
        return false
    end

    local obj = getCasinoTableObject(tableData)
    if obj then
        return isPlayerNearObject(player, obj, gameType, fallbackRadius)
    end

    return isPlayerNearGameObject(player, gameType, tableData.id, fallbackRadius)
end

local function resolveMachineForPlayer(player, gameType, machineId, fallbackRadius)
    local near = findNearestCasinoObject(player, gameType, fallbackRadius)
    if not near then
        return nil, nil
    end

    if machineId and not configIdsMatch(near.configId, machineId) then
        if not isPlayerNearGameObject(player, gameType, machineId, fallbackRadius) then
            return nil, nil
        end
        local resolvedId = normalizeConfigId(machineId) or machineId
        return resolvedId, getMachineConfig(gameType, resolvedId)
    end

    local resolvedNearId = normalizeConfigId(near.configId) or near.configId
    return resolvedNearId, getMachineConfig(gameType, resolvedNearId)
end

function tagCasinoObject(obj)
    if not obj or not isElement(obj) or getElementType(obj) ~= "object" then
        return
    end

    if not isCasinoModelObject(obj) then
        return
    end

    if configuredObjects[obj] then
        trackCasinoObject(obj)
        if isSharedInteriorMapObject(obj) then
            setElementData(obj, "casino:sharedInteriorMap", true, true)
            setElementData(obj, "crp_target:sharedInteriorMap", true, true)
        end
        return
    end

    local gameType = getElementData(obj, "casino:gameType")

    if objectMatchesModel(obj, SHARED_MODEL_2325) then
        if gameType ~= "mines" and gameType ~= "scratch" then
            local defaultType = (CasinoConfig.interaction
                and CasinoConfig.interaction.sharedModel2325
                and CasinoConfig.interaction.sharedModel2325.defaultGameType) or "mines"
            gameType = defaultType
        end
        setElementData(obj, "casino:gameType", gameType, true)
        setElementData(obj, "casino:shared2325", true, true)
    else
        for gt, rule in pairs(OBJECT_ACTIVATION) do
            if not ruleIsShared2325(rule) and objectMatchesRule(obj, rule) then
                if gameType ~= gt then
                    setElementData(obj, "casino:gameType", gt, true)
                end
                gameType = gt
                break
            end
        end
    end

    gameType = resolveObjectGameType(obj)
    if not gameType then
        return
    end

    local rule = OBJECT_ACTIVATION[gameType]
    if not rule or not objectMatchesRule(obj, rule) then
        return
    end

    local configId = getElementData(obj, "casino:configId")
    if not configId or configId == "" then
        configId = "obj_" .. tostring(getElementID(obj))
        setElementData(obj, "casino:configId", configId, true)
    end

    setElementData(obj, "casino:interactive", true, true)
    configuredObjects[obj] = true
    trackCasinoObject(obj)
    if isSharedInteriorMapObject(obj) then
        setElementData(obj, "casino:sharedInteriorMap", true, true)
    end
    scrubCasinoTargetElementData(obj)
    applyTargetProfile(obj, gameType)

    if gameType == "blackjack" then
        ensureBlackjackTable(configId, obj)
    elseif gameType == "roulette" then
        ensureRouletteTable(configId, nil, obj)
    elseif gameType == "crazytime" then
        ensureCrazyTimeTable(configId, nil, obj)
    end

    if isSharedInteriorMapObject(obj) and not getElementData(obj, "casino:dimMirror") then
        local interior = getElementInterior(obj)
        for key, count in pairs(interiorDimPlayerCount) do
            if count > 0 then
                local int, dim = parseWorldKey(key)
                if int == interior and dim and dim > 0 then
                    dimensionMirrors[key] = dimensionMirrors[key] or {}
                    if not dimensionMirrors[key][obj] then
                        local clone = createMirrorClone(obj, int, dim)
                        if clone then
                            dimensionMirrors[key][obj] = clone
                        end
                    end
                end
            end
        end
    end
end

function scanAndTagCasinoObjects()
    for _, obj in ipairs(getElementsByType("object", root)) do
        if isElement(obj) and not configuredObjects[obj] then
            tagCasinoObject(obj)
        elseif isElement(obj) and isCasinoModelObject(obj) then
            trackCasinoObject(obj)
            scrubCasinoTargetElementData(obj)
        end
    end
end

local function findNearestTableForPlayer(player, tables, fallbackRadius, gameType)
    local near = findNearestCasinoObject(player, gameType, fallbackRadius)
    if not near or not near.configId then
        return nil, nil
    end

    local tableData = findTableEntry(tables, near.configId)
    if not tableData then
        local baseId = normalizeConfigId(near.configId) or near.configId
        if gameType == "blackjack" then
            tableData = ensureBlackjackTable(baseId, near.object)
        elseif gameType == "roulette" then
            tableData = ensureRouletteTable(baseId, nil, near.object)
        elseif gameType == "crazytime" then
            tableData = ensureCrazyTimeTable(baseId, nil, near.object)
        end
    end

    if tableData then
        return tableData.id or normalizeConfigId(near.configId) or near.configId, tableData
    end

    return nil, nil
end

local function findPlayerBlackjackTable(player)
    if not player or not isElement(player) then
        return nil, nil
    end

    for tableId, tableData in pairs(blackjackTables) do
        for i = 1, tableData.maxSeats do
            if tableData.seats[i].player == player then
                return tableId, tableData
            end
        end
    end

    return nil, nil
end

local function formatMoney(value)
    local amount = tonumber(value) or 0
    local sign = amount < 0 and "-" or ""
    local num = tostring(math.floor(math.abs(amount) + 0.5))
    local out = num

    while true do
        local count = 0
        out, count = out:gsub("^(%-?%d+)(%d%d%d)", "%1.%2")
        if count == 0 then
            break
        end
    end

    return sign .. "$" .. out
end

local NOTIFY_TITLE = "Casino"
local NOTIFY_EXTRA = { anchor = "left-center", postGui = true }

local function notify(player, msg, kind)
    if not player or not isElement(player) then return end
    kind = kind or "info"
    msg = tostring(msg or "")

    local res = getResourceFromName("crp_notify")
    if res and getResourceState(res) == "running" then
        pcall(function()
            if kind == "success" and exports.crp_notify and exports.crp_notify.AddSuccess then
                exports.crp_notify:AddSuccess(player, NOTIFY_TITLE, msg, NOTIFY_EXTRA)
            elseif kind == "error" and exports.crp_notify and exports.crp_notify.AddError then
                exports.crp_notify:AddError(player, NOTIFY_TITLE, msg, NOTIFY_EXTRA)
            elseif kind == "warning" and exports.crp_notify and exports.crp_notify.AddWarning then
                exports.crp_notify:AddWarning(player, NOTIFY_TITLE, msg, NOTIFY_EXTRA)
            elseif exports.crp_notify and exports.crp_notify.AddInfo then
                exports.crp_notify:AddInfo(player, NOTIFY_TITLE, msg, NOTIFY_EXTRA)
            end
        end)
    end

    triggerClientEvent(player, "casino:notify", resourceRoot, msg, kind)
end

local function getCashBalance(player)
    if exports.players and exports.players.getMoney then
        return tonumber(exports.players:getMoney(player)) or 0
    end

    local customMoney = tonumber(getElementData(player, "money"))
    if customMoney then
        return customMoney
    end

    return tonumber(getPlayerMoney(player)) or 0
end

local function getBankBalance(player)
    if exports.bank and exports.bank.getDinero then
        return tonumber(exports.bank:getDinero(player)) or 0
    end

    return 0
end

local function takeCashBalance(player, amount)
    local value = tonumber(amount) or 0
    if value <= 0 then
        return false
    end

    if exports.players and exports.players.takeMoney then
        return exports.players:takeMoney(player, value)
    end

    local customMoney = tonumber(getElementData(player, "money"))
    if customMoney then
        if customMoney < value then
            return false
        end

        setElementData(player, "money", customMoney - value)
        return true
    end

    return takePlayerMoney(player, value)
end

local function giveCashBalance(player, amount)
    local value = tonumber(amount) or 0
    if value <= 0 then
        return false
    end

    if exports.players and exports.players.giveMoney then
        return exports.players:giveMoney(player, value)
    end

    local customMoney = tonumber(getElementData(player, "money"))
    if customMoney then
        setElementData(player, "money", customMoney + value)
        return true
    end

    return givePlayerMoney(player, value)
end

local function takeBankBalance(player, amount)
    local value = tonumber(amount) or 0
    if value <= 0 then
        return false
    end

    if not (exports.bank and exports.bank.getDinero and exports.players and exports.players.getCharacterID and exports.sql and exports.sql.query_free) then
        return false
    end

    local bankMoney = tonumber(exports.bank:getDinero(player)) or 0
    if bankMoney < value then
        return false
    end

    local characterID = tonumber(exports.players:getCharacterID(player))
    if not characterID then
        return false
    end

    local newBalance = bankMoney - value
    local updated = exports.sql:query_free("UPDATE characters SET banco = " .. newBalance .. " WHERE characterID = " .. characterID)
    return updated and true or false
end

local function giveBankBalance(player, amount)
    local value = tonumber(amount) or 0
    if value <= 0 then
        return false
    end

    if not (exports.bank and exports.bank.getDinero and exports.players and exports.players.getCharacterID and exports.sql and exports.sql.query_free) then
        return false
    end

    local bankMoney = tonumber(exports.bank:getDinero(player)) or 0
    local characterID = tonumber(exports.players:getCharacterID(player))
    if not characterID then
        return false
    end

    local newBalance = bankMoney + value
    local updated = exports.sql:query_free("UPDATE characters SET banco = " .. newBalance .. " WHERE characterID = " .. characterID)
    return updated and true or false
end

local function getPlayerMoneySource(player, source)
    local mode = source == "bank" and "bank" or "cash"

    if mode == "bank" then
        return getBankBalance(player), takeBankBalance, giveBankBalance, mode
    end

    return getCashBalance(player), takeCashBalance, giveCashBalance, mode
end

local function tryTakeMoney(player, amount, source, game)
    local bal, takeFn = getPlayerMoneySource(player, source)
    local value = tonumber(amount) or 0

    if value <= 0 then
        return false, "Monto invalido.", source
    end

    if bal < value then
        return false, "Saldo insuficiente.", source
    end

    if not takeFn(player, value) then
        return false, "No fue posible descontar el dinero.", source
    end

    if CasinoTreasury and CasinoTreasury.recordWager then
        CasinoTreasury.recordWager(player, value, game or "unknown", source)
    end

    return true, nil, source
end

local function giveMoney(player, amount, source, game)
    local value = tonumber(amount) or 0
    if value <= 0 then
        return false
    end

    if CasinoTreasury and CasinoTreasury.payWin then
        local ok, paid, partial = CasinoTreasury.payWin(player, value, game or "unknown", source)
        if not ok then
            if player and isElement(player) then
                notify(player, "El casino no puede cubrir ese premio en este momento.", "error")
            end
            return false
        end
        if partial and player and isElement(player) then
            notify(player, "Premio ajustado por reserva del casino: " .. formatMoney(paid) .. ".", "warning")
        end
        return paid > 0
    end

    local _, _, giveFn = getPlayerMoneySource(player, source)
    return giveFn(player, value)
end

CasinoTreasury.setMoneyBridge({
    give = function(player, amount, source)
        local _, _, giveFn = getPlayerMoneySource(player, source)
        return giveFn(player, tonumber(amount) or 0)
    end
})

local function refundMoney(player, amount, source, game)
    local value = tonumber(amount) or 0
    if value <= 0 then
        return false
    end

    if CasinoTreasury and CasinoTreasury.refundWager then
        local ok = CasinoTreasury.refundWager(player, value, game or "unknown", source)
        return ok
    end

    local _, _, giveFn = getPlayerMoneySource(player, source)
    return giveFn(player, value)
end

local function pickWeightedSlotSymbol(reel, weights)
    if not reel or #reel == 0 then
        return "seven"
    end

    local total = 0
    local pool = {}
    for _, sym in ipairs(reel) do
        local w = math.max(1, tonumber(weights and weights[sym]) or 1)
        total = total + w
        pool[#pool + 1] = { sym = sym, w = w }
    end

    local roll = math.random() * total
    local acc = 0
    for _, entry in ipairs(pool) do
        acc = acc + entry.w
        if roll <= acc then
            return entry.sym
        end
    end

    return pool[#pool].sym
end

local function getPlayerNameSafe(player)
    if not player or not isElement(player) then
        return "Desconocido"
    end
    return (getPlayerName(player) or "Jugador"):gsub("_", " ")
end

local function findPlayerBySerial(serial)
    if not serial or serial == "" then
        return nil
    end

    for _, player in ipairs(getElementsByType("player")) do
        if getPlayerSerial(player) == serial then
            return player
        end
    end

    return nil
end

local function getInitials(name)
    local clean = tostring(name or ""):gsub("_", " ")
    local initials = {}
    for part in clean:gmatch("%S+") do
        initials[#initials + 1] = part:sub(1, 1):upper()
        if #initials >= 2 then
            break
        end
    end

    if #initials == 0 then
        return "?"
    end

    return table.concat(initials, "")
end

local function makeRouletteCellKey(betType, betValue)
    local t = tostring(betType or "")
    local v = 0
    if t == "number" or t == "dozen" then
        v = tonumber(betValue) or 0
    end

    return t .. ":" .. tostring(v), v
end

local function buildPublicBlackjackState(tableData)
    local seats = {}
    for i = 1, tableData.maxSeats do
        local seat = tableData.seats[i]
        seats[i] = {
            index = i,
            player = seat.player and getPlayerNameSafe(seat.player) or nil,
            bet = round(seat.bet, 2),
            standing = seat.standing and true or false,
            busted = seat.busted and true or false,
            cards = seat.hand
        }
    end

    return {
        id = tableData.id,
        name = tableData.name,
        stage = tableData.stage,
        maxSeats = tableData.maxSeats,
        minBet = tableData.minBet,
        maxBet = tableData.maxBet,
        joinCountdownEnd = tableData.joinCountdownEnd,
        currentSeat = tableData.currentSeat,
        dealerCards = tableData.dealerHand,
        seats = seats
    }
end

local function buildPublicRouletteState(tableData)
    local betPreview = {}
    local cellBetsByKey = {}

    for key, list in pairs(tableData.betsByPlayer) do
        local total = 0
        local playerName = tableData.playerNames[key] or key
        local playerInitials = getInitials(playerName)

        for _, bet in ipairs(list) do
            total = total + bet.amount

            local cellKey, normalizedValue = makeRouletteCellKey(bet.betType, bet.betValue)
            if not cellBetsByKey[cellKey] then
                cellBetsByKey[cellKey] = {
                    key = cellKey,
                    betType = tostring(bet.betType or ""),
                    betValue = normalizedValue,
                    total = 0,
                    players = {}
                }
            end

            local entry = cellBetsByKey[cellKey]
            entry.total = entry.total + (tonumber(bet.amount) or 0)
            entry.players[#entry.players + 1] = {
                name = playerName,
                initials = playerInitials,
                amount = round(bet.amount, 2)
            }
        end

        betPreview[#betPreview + 1] = {
            key = key,
            name = playerName,
            total = round(total, 2)
        }
    end

    local cellBets = {}
    for _, cell in pairs(cellBetsByKey) do
        cell.total = round(cell.total, 2)
        cellBets[#cellBets + 1] = cell
    end

    return {
        id = tableData.id,
        name = tableData.name,
        minBet = tableData.minBet,
        maxBet = tableData.maxBet,
        spinAt = tableData.spinAt,
        lockAt = tableData.lockAt,
        lastResult = tableData.lastResult,
        players = betPreview,
        cellBets = cellBets
    }
end

local function buildPublicState()
    local blackjack = {}
    for id, tableData in pairs(blackjackTables) do
        blackjack[id] = buildPublicBlackjackState(tableData)
    end

    local roulette = {}
    for id, tableData in pairs(rouletteTables) do
        roulette[id] = buildPublicRouletteState(tableData)
    end

    local crazytime = {}
    for id, tableData in pairs(crazyTimeTables) do
        crazytime[id] = buildPublicCrazyTimeState(tableData)
    end

    return {
        serverTime = getRealTime().timestamp,
        blackjack = blackjack,
        roulette = roulette,
        crazytime = crazytime
    }
end

local function findNearestTablesForPlayer(player)
    local nearBlackjack, nearRoulette, nearCrazyTime = nil, nil, nil
    local bestBjScore, bestRlScore, bestCtScore = nil, nil, nil
    local nearBjObj, nearRlObj, nearCtObj = nil, nil, nil

    forEachCasinoObject(function(obj)
        if not isPlayerSameWorldAsObject(player, obj) then
            return
        end

        local gameType = resolveObjectGameType(obj)
        local dist = getProximityDistance(player, obj)

        if gameType == "blackjack" then
            local rule = OBJECT_ACTIVATION.blackjack
            if rule and objectMatchesRule(obj, rule) then
                local range = getEffectiveActivationRange(player, "blackjack", BLACKJACK_NEAR_RADIUS)
                if dist <= range then
                    local score = scoreCasinoCandidate(player, obj, dist, "blackjack")
                    if not nearBlackjack or score < bestBjScore then
                        bestBjScore = score
                        nearBlackjack = normalizeConfigId(getElementData(obj, "casino:configId"))
                            or getElementData(obj, "casino:configId")
                        nearBjObj = obj
                    end
                end
            end
        elseif gameType == "roulette" then
            local rule = OBJECT_ACTIVATION.roulette
            if rule and objectMatchesRule(obj, rule) then
                local range = getEffectiveActivationRange(player, "roulette", 4.5)
                if dist <= range then
                    local score = scoreCasinoCandidate(player, obj, dist, "roulette")
                    if not nearRoulette or score < bestRlScore then
                        bestRlScore = score
                        nearRoulette = normalizeConfigId(getElementData(obj, "casino:configId"))
                            or getElementData(obj, "casino:configId")
                        nearRlObj = obj
                    end
                end
            end
        elseif gameType == "crazytime" then
            local rule = OBJECT_ACTIVATION.crazytime
            if rule and objectMatchesRule(obj, rule) then
                local range = getEffectiveActivationRange(player, "crazytime", 4.5)
                if dist <= range then
                    local score = scoreCasinoCandidate(player, obj, dist, "crazytime")
                    if not nearCrazyTime or score < bestCtScore then
                        bestCtScore = score
                        nearCrazyTime = normalizeConfigId(getElementData(obj, "casino:configId"))
                            or getElementData(obj, "casino:configId")
                        nearCtObj = obj
                    end
                end
            end
        end
    end)

    if nearBlackjack and nearBjObj and not findTableEntry(blackjackTables, nearBlackjack) then
        ensureBlackjackTable(nearBlackjack, nearBjObj)
    end
    if nearRoulette and nearRlObj and not findTableEntry(rouletteTables, nearRoulette) then
        ensureRouletteTable(nearRoulette, nil, nearRlObj)
    end
    if nearCrazyTime and nearCtObj and not findTableEntry(crazyTimeTables, nearCrazyTime) then
        ensureCrazyTimeTable(nearCrazyTime, nil, nearCtObj)
    end

    return nearBlackjack, nearRoulette, nearCrazyTime
end

local function buildPlayerState(player)
    local seatedBlackjackId = select(1, findPlayerBlackjackTable(player))
    local nearBlackjackId, nearRouletteId, nearCrazyTimeId = findNearestTablesForPlayer(player)

    return {
        cash = round(getCashBalance(player), 2),
        bank = round(getBankBalance(player), 2),
        autoBlackjackTableId = seatedBlackjackId or nearBlackjackId,
        autoRouletteTableId = nearRouletteId,
        autoCrazyTimeTableId = nearCrazyTimeId
    }
end

local function pushState(player)
    if not player or not isElement(player) or not syncedClients[player] then
        return
    end

    triggerClientEvent(player, "casino:state", resourceRoot, buildPublicState(), buildPlayerState(player))
end

local function pushPublicStateAll(skipPlayer)
    local publicState = buildPublicState()
    for player in pairs(syncedClients) do
        if isElement(player) then
            if player ~= skipPlayer then
                triggerClientEvent(player, "casino:state", resourceRoot, publicState, nil)
            end
        else
            syncedClients[player] = nil
        end
    end
end

local function pushStateWithPublicOthers(player)
    pushState(player)
    pushPublicStateAll(player)
end

local function pushStateAll()
    local publicState = buildPublicState()
    for player in pairs(syncedClients) do
        if isElement(player) then
            triggerClientEvent(player, "casino:state", resourceRoot, publicState, buildPlayerState(player))
        else
            syncedClients[player] = nil
        end
    end
end

local function initDeck()
    local ranks = { "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K" }
    local suits = { "S", "H", "D", "C" }
    local deck = {}

    for _, rank in ipairs(ranks) do
        for _, suit in ipairs(suits) do
            deck[#deck + 1] = rank .. suit
        end
    end

    for i = #deck, 2, -1 do
        local j = math.random(i)
        deck[i], deck[j] = deck[j], deck[i]
    end

    return deck
end

local function hashTextSeed(text)
    local s = tostring(text or "")
    local h = 0
    for i = 1, #s do
        h = (h * 131 + string.byte(s, i)) % 2147483647
    end
    return h
end

local function nextRouletteRandom(tableData, minValue, maxValue)
    local minV = tonumber(minValue) or 0
    local maxV = tonumber(maxValue) or minV
    if maxV < minV then
        minV, maxV = maxV, minV
    end

    tableData.rngState = (1103515245 * (tableData.rngState or 1) + 12345) % 2147483647
    local span = (maxV - minV) + 1
    return minV + (tableData.rngState % span)
end

local function cardValue(rank)
    if rank == "A" then
        return 11
    end
    if rank == "K" or rank == "Q" or rank == "J" then
        return 10
    end
    return tonumber(rank) or 0
end

local function handValue(hand)
    local total = 0
    local aces = 0

    for _, card in ipairs(hand or {}) do
        local rank = tostring(card):sub(1, -2)
        total = total + cardValue(rank)
        if rank == "A" then
            aces = aces + 1
        end
    end

    while total > 21 and aces > 0 do
        total = total - 10
        aces = aces - 1
    end

    return total
end

local function drawCard(tableData)
    if #tableData.deck == 0 then
        tableData.deck = initDeck()
    end
    return table.remove(tableData.deck, 1)
end

local function getActiveSeats(tableData)
    local seats = {}
    for i = 1, tableData.maxSeats do
        local seat = tableData.seats[i]
        if seat.player and seat.bet > 0 then
            seats[#seats + 1] = i
        end
    end
    return seats
end

local function pickNextBlackjackSeat(tableData)
    local start = tableData.currentSeat or 0
    for offset = 1, tableData.maxSeats do
        local idx = ((start + offset - 1) % tableData.maxSeats) + 1
        local seat = tableData.seats[idx]
        if seat.player and seat.bet > 0 and (not seat.standing) and (not seat.busted) and handValue(seat.hand) < 21 then
            tableData.currentSeat = idx
            return idx
        end
    end

    tableData.currentSeat = nil
    return nil
end

local function isNaturalBlackjack(hand)
    return #(hand or {}) == 2 and handValue(hand) == 21
end

local function sendBlackjackResult(player, outcome, payout, playerTotal, dealerTotal)
    if player and isElement(player) then
        triggerClientEvent(player, "casino:blackjackResult", resourceRoot, {
            outcome = outcome,
            payout = payout or 0,
            playerTotal = playerTotal or 0,
            dealerTotal = dealerTotal or 0,
        })
    end
end

local function resetBlackjackRound(tableData)
    for i = 1, tableData.maxSeats do
        local seat = tableData.seats[i]
        seat.hand = {}
        seat.standing = false
        seat.busted = false
        seat.betSource = nil
        seat.bet = 0
    end

    tableData.dealerHand = {}
    tableData.deck = initDeck()
    tableData.stage = "waiting"
    tableData.joinCountdownEnd = nil
    tableData.currentSeat = nil
    tableData.dealerAnim = nil
end

local function settleBlackjack(tableData)
    local dealerTotal = handValue(tableData.dealerHand)
    local dealerBust = dealerTotal > 21
    local dealerNatural = isNaturalBlackjack(tableData.dealerHand)

    for i = 1, tableData.maxSeats do
        local seat = tableData.seats[i]
        if seat.player and isElement(seat.player) and seat.bet > 0 then
            local playerTotal = handValue(seat.hand)
            local source = seat.betSource or DEFAULT_MONEY_SOURCE

            if seat.busted then
                sendBlackjackResult(seat.player, "bust", 0, playerTotal, dealerTotal)
                notify(seat.player, "Te pasaste con " .. tostring(playerTotal) .. ".", "error")
            else
                if dealerBust or playerTotal > dealerTotal then
                    local payout = seat.bet * 2
                    if isNaturalBlackjack(seat.hand) and not dealerNatural then
                        payout = math.floor(seat.bet * 2.5 + 0.5)
                    end
                    giveMoney(seat.player, payout, source, "blackjack")
                    sendBlackjackResult(seat.player, "win", payout, playerTotal, dealerTotal)
                    if dealerBust then
                        notify(seat.player, "Crupier se pasa (" .. dealerTotal .. "). Ganaste " .. formatMoney(payout), "success")
                    elseif isNaturalBlackjack(seat.hand) and not dealerNatural then
                        notify(seat.player, "BLACKJACK! " .. formatMoney(payout), "success")
                    else
                        notify(seat.player, "Ganaste " .. formatMoney(payout) .. " (" .. playerTotal .. " vs " .. dealerTotal .. ")", "success")
                    end
                elseif playerTotal == dealerTotal then
                    refundMoney(seat.player, seat.bet, source, "blackjack")
                    sendBlackjackResult(seat.player, "push", seat.bet, playerTotal, dealerTotal)
                    notify(seat.player, "Empate " .. playerTotal .. " vs " .. dealerTotal .. ". Apuesta devuelta.", "info")
                else
                    sendBlackjackResult(seat.player, "lose", 0, playerTotal, dealerTotal)
                    notify(seat.player, "Perdiste " .. playerTotal .. " vs crupier " .. dealerTotal .. ".", "error")
                end
            end

            seat.bet = 0
            seat.betSource = nil
            seat.hand = {}
            seat.standing = false
            seat.busted = false
        end
    end

    tableData.dealerHand = {}
    tableData.deck = initDeck()
    tableData.stage = "waiting"
    tableData.joinCountdownEnd = nil
    tableData.currentSeat = nil
    tableData.dealerAnim = nil
end

local function beginDealerTurn(tableData)
    tableData.stage = "dealer"
    tableData.currentSeat = nil
    tableData.dealerAnim = {
        phase = "reveal",
        nextAt = getRealTime().timestamp + 1,
    }
end

local function processDealerAnim(tableData)
    if tableData.stage ~= "dealer" or not tableData.dealerAnim then
        return false
    end

    local nowTs = getRealTime().timestamp
    local anim = tableData.dealerAnim
    if nowTs < anim.nextAt then
        return false
    end

    if anim.phase == "reveal" then
        anim.phase = "draw"
        anim.nextAt = nowTs + 1
        return true
    end

    if anim.phase == "draw" then
        local total = handValue(tableData.dealerHand)
        if total < 17 then
            tableData.dealerHand[#tableData.dealerHand + 1] = drawCard(tableData)
            anim.nextAt = nowTs + 1
        else
            anim.phase = "settle"
            anim.nextAt = nowTs + 1
        end
        return true
    end

    if anim.phase == "settle" then
        settleBlackjack(tableData)
        return true
    end

    return false
end

local function advanceBlackjack(tableData)
    if pickNextBlackjackSeat(tableData) then
        return
    end

    beginDealerTurn(tableData)
end

local function startBlackjackRound(tableData)
    local activeSeats = getActiveSeats(tableData)
    if #activeSeats == 0 then
        tableData.stage = "waiting"
        tableData.joinCountdownEnd = nil
        return
    end

    tableData.stage = "playing"
    tableData.joinCountdownEnd = nil
    tableData.deck = initDeck()
    tableData.dealerHand = { drawCard(tableData), drawCard(tableData) }

    for _, idx in ipairs(activeSeats) do
        local seat = tableData.seats[idx]
        seat.hand = { drawCard(tableData), drawCard(tableData) }
        local v = handValue(seat.hand)
        seat.busted = v > 21
        seat.standing = v == 21
    end

    tableData.currentSeat = 0
    advanceBlackjack(tableData)
end

local function ensureBlackjackCountdown(tableData)
    if tableData.stage ~= "waiting" then
        return
    end

    local occupied = 0
    for i = 1, tableData.maxSeats do
        if tableData.seats[i].player then
            occupied = occupied + 1
        end
    end

    if occupied <= 0 then
        tableData.joinCountdownEnd = nil
        return
    end

    tableData.stage = "countdown"
    tableData.joinCountdownEnd = getRealTime().timestamp + (tableData.joinCountdownSec or 15)
end

ensureBlackjackTable = function(configId, sourceObj)
    configId = normalizeConfigId(configId) or configId
    if blackjackTables[configId] then
        if sourceObj and isElement(sourceObj) then
            blackjackTables[configId].object = sourceObj
        end
        return blackjackTables[configId]
    end

    local defs = getGameDefaults("blackjack")
    local minBet = clampMinBet(defs.minBet)
    local maxBet = clampMaxBet(defs.maxBet, MAX_BET)
    if maxBet < minBet then
        maxBet = minBet
    end

    local tableData = {
        id = configId,
        object = (sourceObj and isElement(sourceObj)) and sourceObj or nil,
        name = defs.name or "Blackjack",
        maxSeats = math.max(1, math.min(5, tonumber(defs.maxSeats) or 5)),
        minBet = minBet,
        maxBet = maxBet,
        joinCountdownSec = tonumber(defs.joinCountdownSec) or 15,
        seats = {},
        stage = "waiting",
        joinCountdownEnd = nil,
        currentSeat = nil,
        dealerHand = {},
        deck = initDeck()
    }

    for i = 1, tableData.maxSeats do
        tableData.seats[i] = {
            player = nil,
            hand = {},
            bet = 0,
            betSource = nil,
            standing = false,
            busted = false
        }
    end

    blackjackTables[configId] = tableData
    return tableData
end

local function initBlackjackTables()
    blackjackTables = {}
end

local function makeRouletteRound(tableData, firstOffsetSec)
    local nowTs = getRealTime().timestamp
    local spinInterval = tonumber(CasinoConfig.roulette and CasinoConfig.roulette.spinIntervalSec) or 25
    local lockLast = tonumber(CasinoConfig.roulette and CasinoConfig.roulette.lockBetsLastSec) or 5
    local offset = tonumber(firstOffsetSec) or 0

    tableData.spinAt = nowTs + spinInterval + offset
    tableData.lockAt = tableData.spinAt - lockLast
end

ensureRouletteTable = function(configId, firstOffsetSec, sourceObj)
    configId = normalizeConfigId(configId) or configId
    if rouletteTables[configId] then
        if sourceObj and isElement(sourceObj) then
            rouletteTables[configId].object = sourceObj
        end
        return rouletteTables[configId]
    end

    local defs = getGameDefaults("roulette")
    local minBet = clampMinBet(defs.minBet)
    local maxBet = clampMaxBet(defs.maxBet, MAX_BET)
    if maxBet < minBet then
        maxBet = minBet
    end

    local idText = tostring(configId)
    local baseSeed = (getTickCount() + hashTextSeed(idText) + (#idText * 977)) % 2147483647
    if baseSeed <= 0 then
        baseSeed = 1
    end

    local tableData = {
        id = configId,
        object = (sourceObj and isElement(sourceObj)) and sourceObj or nil,
        name = defs.name or "Ruleta",
        minBet = minBet,
        maxBet = maxBet,
        betsByPlayer = {},
        playerNames = {},
        spinAt = 0,
        lockAt = 0,
        lastResult = nil,
        rngState = baseSeed
    }

    makeRouletteRound(tableData, firstOffsetSec or 0)
    rouletteTables[configId] = tableData
    return tableData
end

local function initRouletteTables()
    rouletteTables = {}
end

local function rouletteMultiplier(resultNumber, betType, betValue)
    if betType == "number" then
        local target = tonumber(betValue)
        if target and target >= 0 and target <= 36 and target == resultNumber then
            return 35
        end
        return 0
    end

    if betType == "red" then
        return (resultNumber ~= 0 and RED_NUMBERS[resultNumber]) and 1 or 0
    end

    if betType == "black" then
        return (resultNumber ~= 0 and not RED_NUMBERS[resultNumber]) and 1 or 0
    end

    if betType == "odd" then
        return (resultNumber ~= 0 and (resultNumber % 2 == 1)) and 1 or 0
    end

    if betType == "even" then
        return (resultNumber ~= 0 and (resultNumber % 2 == 0)) and 1 or 0
    end

    if betType == "low" then
        return (resultNumber >= 1 and resultNumber <= 18) and 1 or 0
    end

    if betType == "high" then
        return (resultNumber >= 19 and resultNumber <= 36) and 1 or 0
    end

    if betType == "dozen" then
        local dz = tonumber(betValue)
        if dz == 1 and resultNumber >= 1 and resultNumber <= 12 then
            return 2
        end
        if dz == 2 and resultNumber >= 13 and resultNumber <= 24 then
            return 2
        end
        if dz == 3 and resultNumber >= 25 and resultNumber <= 36 then
            return 2
        end
        return 0
    end

    return 0
end

local function getRouletteSpinDurationMs()
    return tonumber(CasinoConfig.roulette and CasinoConfig.roulette.spinDurationMs) or 7000
end

local function getRouletteSpinDurationSec()
    return math.ceil(getRouletteSpinDurationMs() / 1000)
end

local function spinRoulette(tableData)
    local resultNumber = nextRouletteRandom(tableData, 0, 36)
    local resultAt = getRealTime().timestamp
    tableData.lastResult = {
        number = resultNumber,
        color = (resultNumber == 0 and "green") or (RED_NUMBERS[resultNumber] and "red" or "black"),
        at = resultAt
    }

    -- La ventana de apuestas del proximo giro empieza cuando termina la animacion del cliente.
    makeRouletteRound(tableData, getRouletteSpinDurationSec())

    local spinNotify = {
        tableId = tableData.id,
        number = resultNumber,
        color = tableData.lastResult.color,
        at = resultAt,
        spinAt = tableData.spinAt,
        lockAt = tableData.lockAt,
    }

    local spinRecipients = {}
    for key, _ in pairs(tableData.betsByPlayer) do
        local betPlayer = findPlayerBySerial(key)
        if betPlayer and isElement(betPlayer) then
            spinRecipients[betPlayer] = true
        end
    end

    for _, player in ipairs(getElementsByType("player")) do
        if isElement(player) and isPlayerNearCasinoTable(player, tableData, "roulette", 8.0) then
            spinRecipients[player] = true
        end
    end

    for player, _ in pairs(spinRecipients) do
        triggerClientEvent(player, "casino:rouletteSpin", resourceRoot, spinNotify)
    end

    for key, bets in pairs(tableData.betsByPlayer) do
        local player = findPlayerBySerial(key)
        local totalPayout = 0

        for _, bet in ipairs(bets) do
            local multiplier = rouletteMultiplier(resultNumber, bet.betType, bet.betValue)
            if multiplier > 0 then
                totalPayout = totalPayout + (bet.amount * (multiplier + 1))
            end
        end

        if player and isElement(player) then
            triggerClientEvent(player, "casino:rouletteResult", resourceRoot, {
                tableId = tableData.id,
                number = resultNumber,
                color = tableData.lastResult.color,
                at = resultAt,
                payout = round(totalPayout, 2),
                won = totalPayout > 0
            })

            if totalPayout > 0 then
                giveMoney(player, totalPayout, bets[1] and bets[1].source or DEFAULT_MONEY_SOURCE, "roulette")
                setTimer(function()
                    if isElement(player) then
                        notify(player, "Ganaste en ruleta: " .. formatMoney(totalPayout), "success")
                    end
                end, getRouletteSpinDurationMs(), 1)
            else
                setTimer(function()
                    if isElement(player) then
                        notify(player, "Ruleta: no hubo premio esta ronda.", "error")
                    end
                end, getRouletteSpinDurationMs(), 1)
            end
        end
    end

    tableData.betsByPlayer = {}
    tableData.playerNames = {}
end

local function updateRoulette()
    local nowTs = getRealTime().timestamp

    for _, tableData in pairs(rouletteTables) do
        if nowTs >= tableData.spinAt then
            spinRoulette(tableData)
        end
    end
end

local removePlayerFromBlackjackTable

local function updateBlackjack()
    local nowTs = getRealTime().timestamp
    local dirty = false

    for _, tableData in pairs(blackjackTables) do
        for i = 1, tableData.maxSeats do
            local seat = tableData.seats[i]
            local player = seat.player
            if player and isElement(player) then
                local graceUntil = tonumber(seat.nearGraceUntil) or 0
                if nowTs >= graceUntil and not isPlayerNearCasinoTable(player, tableData, "blackjack", BLACKJACK_NEAR_RADIUS) then
                    if removePlayerFromBlackjackTable(player, tableData, "Te alejaste de la mesa y saliste del blackjack.") then
                        dirty = true
                    end
                end
            end
        end

        if tableData.stage == "countdown" and tableData.joinCountdownEnd and nowTs >= tableData.joinCountdownEnd then
            startBlackjackRound(tableData)
            dirty = true
        end

        if tableData.stage == "dealer" and processDealerAnim(tableData) then
            dirty = true
        end
    end

    return dirty
end

local function updateRoulette()
    local nowTs = getRealTime().timestamp
    local dirty = false

    for _, tableData in pairs(rouletteTables) do
        if nowTs >= tableData.spinAt then
            spinRoulette(tableData)
            dirty = true
        end
    end

    return dirty
end

-- =====================================================================
--  CRAZY TIME (mismo modelo de rondas por temporizador que la ruleta)
-- =====================================================================
local CRAZY_CFG = CasinoConfig.crazytime or {}
local CRAZY_WHEEL = CRAZY_CFG.wheel or {}
local CRAZY_WHEEL_N = #CRAZY_WHEEL
local CRAZY_NUMBER_PAYOUTS = CRAZY_CFG.numberPayouts or {}

buildPublicCrazyTimeState = function(tableData)
    local betPreview = {}
    local cellBetsByKey = {}

    for key, list in pairs(tableData.betsByPlayer) do
        local total = 0
        local playerName = tableData.playerNames[key] or key
        local playerInitials = getInitials(playerName)

        for _, bet in ipairs(list) do
            total = total + bet.amount
            local cellKey = tostring(bet.betType or "")
            if not cellBetsByKey[cellKey] then
                cellBetsByKey[cellKey] = {
                    key = cellKey,
                    betType = cellKey,
                    total = 0,
                    players = {}
                }
            end
            local entry = cellBetsByKey[cellKey]
            entry.total = entry.total + (tonumber(bet.amount) or 0)
            entry.players[#entry.players + 1] = {
                name = playerName,
                initials = playerInitials,
                amount = round(bet.amount, 2)
            }
        end

        betPreview[#betPreview + 1] = {
            key = key,
            name = playerName,
            total = round(total, 2)
        }
    end

    local cellBets = {}
    for _, cell in pairs(cellBetsByKey) do
        cell.total = round(cell.total, 2)
        cellBets[#cellBets + 1] = cell
    end

    return {
        id = tableData.id,
        name = tableData.name,
        minBet = tableData.minBet,
        maxBet = tableData.maxBet,
        spinAt = tableData.spinAt,
        lockAt = tableData.lockAt,
        lastResult = tableData.lastResult,
        bonusPhase = tableData.bonusPhase,
        bonusPickEndsAt = tableData.bonusPickEndsAt,
        bonusResolveAt = tableData.bonusResolveAt,
        flapperResults = tableData.flapperResults,
        bonusSegment = tableData.bonusSegment,
        bonusMult = tableData.bonusMult,
        players = betPreview,
        cellBets = cellBets
    }
end

local CRAZY_BONUS_WHEEL_RAW = CRAZY_CFG.bonusWheel or {}
local CRAZY_BONUS_MULTS = {}
local CRAZY_BONUS_HUES = {}

local function pushCrazyBonusEntry(index, entry, legacyHues)
    if type(entry) == "table" then
        CRAZY_BONUS_MULTS[index] = tostring(entry.mult or entry[1] or "2x")
        CRAZY_BONUS_HUES[index] = tostring(entry.hue or entry.color or entry[2] or "blue"):lower()
    else
        CRAZY_BONUS_MULTS[index] = tostring(entry)
        CRAZY_BONUS_HUES[index] = tostring((legacyHues or {})[index] or "blue"):lower()
    end
end

for i, entry in ipairs(CRAZY_BONUS_WHEEL_RAW) do
    pushCrazyBonusEntry(i, entry, CRAZY_CFG.bonusWheelHues or CRAZY_CFG.bonusWheelColors)
end

local CRAZY_BONUS_N = #CRAZY_BONUS_MULTS
local CRAZY_COLORS = CRAZY_CFG.colors or { "blue", "green", "yellow" }
local CRAZY_COLOR_SET = {}
for _, col in ipairs(CRAZY_COLORS) do
    CRAZY_COLOR_SET[tostring(col)] = true
end

local function getCrazySpinDurationMs()
    return tonumber(CRAZY_CFG.spinDurationMs) or 7000
end

local function getCrazySpinDurationSec()
    return math.ceil(getCrazySpinDurationMs() / 1000)
end

local function makeCrazyTimeRound(tableData, firstOffsetSec)
    local nowTs = getRealTime().timestamp
    local spinInterval = tonumber(CRAZY_CFG.spinIntervalSec) or 25
    local lockLast = tonumber(CRAZY_CFG.lockBetsLastSec) or 5
    local offset = tonumber(firstOffsetSec) or 0
    tableData.spinAt = nowTs + spinInterval + offset
    tableData.lockAt = tableData.spinAt - lockLast
end

local function getCrazyBonusSpinDurationMs()
    return tonumber(CRAZY_CFG.bonusSpinDurationMs) or 5000
end

local function getCrazyBonusSpinDurationSec()
    return math.ceil(getCrazyBonusSpinDurationMs() / 1000)
end

local function parseCrazyBonusMultiplier(segment)
    segment = tostring(segment or "")
    if segment == "double" then
        return 2
    end
    if segment == "triple" then
        return 3
    end
    local n = tonumber(segment:match("^(%d+)x$"))
    return n or 1
end

local function crazyTimeHasBonusBets(tableData)
    for _, bets in pairs(tableData.betsByPlayer) do
        for _, bet in ipairs(bets) do
            if bet.betType == "crazytime" then
                return true
            end
        end
    end
    return false
end

local function crazySpinRecipients(tableData)
    local recipients = {}
    for key, _ in pairs(tableData.betsByPlayer) do
        local betPlayer = findPlayerBySerial(key)
        if betPlayer and isElement(betPlayer) then
            recipients[betPlayer] = true
        end
    end
    for _, player in ipairs(getElementsByType("player")) do
        if isElement(player) and isPlayerNearCasinoTable(player, tableData, "crazytime", 8.0) then
            recipients[player] = true
        end
    end
    return recipients
end

local function notifyCrazySpin(tableData, payload)
    for player, _ in pairs(crazySpinRecipients(tableData)) do
        triggerClientEvent(player, "casino:crazyTimeSpin", resourceRoot, payload)
    end
end

local function notifyCrazyBonusSpin(tableData, payload)
    for player, _ in pairs(crazySpinRecipients(tableData)) do
        triggerClientEvent(player, "casino:crazyTimeBonusSpin", resourceRoot, payload)
    end
end

local function rollCrazyMiniBonusMultiplier(tableData, segment)
    local ranges = CRAZY_CFG.bonusMultipliers or {}
    local r = ranges[segment]
    if not r then
        return 0
    end
    return nextRouletteRandom(tableData, tonumber(r.min) or 1, tonumber(r.max) or 1)
end

local function crazyLabel(segment)
    local labels = CRAZY_CFG.labels or {}
    return labels[segment] or tostring(segment or "")
end

local function finalizeCrazyMiniBonusRound(tableData, segment, bonusMult, resultIndex, resultAt)
    bonusMult = tonumber(bonusMult) or 0

    for key, bets in pairs(tableData.betsByPlayer) do
        local player = findPlayerBySerial(key)
        local totalPayout = 0

        for _, bet in ipairs(bets) do
            if bet.betType == segment then
                totalPayout = totalPayout + (bet.amount * (bonusMult + 1))
            end
        end

        if player and isElement(player) then
            triggerClientEvent(player, "casino:crazyTimeResult", resourceRoot, {
                tableId = tableData.id,
                index = resultIndex,
                segment = segment,
                bonusMult = bonusMult,
                at = resultAt,
                payout = round(totalPayout, 2),
                won = totalPayout > 0
            })

            if totalPayout > 0 then
                giveMoney(player, totalPayout, bets[1] and bets[1].source or DEFAULT_MONEY_SOURCE, "crazytime")
                setTimer(function()
                    if isElement(player) then
                        notify(player, crazyLabel(segment) .. " x" .. tostring(bonusMult) .. ": " .. formatMoney(totalPayout), "success")
                    end
                end, getCrazySpinDurationMs(), 1)
            else
                setTimer(function()
                    if isElement(player) then
                        notify(player, "Crazy Time: no hubo premio esta ronda.", "error")
                    end
                end, getCrazySpinDurationMs(), 1)
            end
        end
    end

    tableData.betsByPlayer = {}
    tableData.playerNames = {}
    tableData.bonusColorPicks = {}
    makeCrazyTimeRound(tableData, getCrazySpinDurationSec())
end

local function finalizeCrazyNumberRound(tableData, segment, resultIndex, resultAt)
    for key, bets in pairs(tableData.betsByPlayer) do
        local player = findPlayerBySerial(key)
        local totalPayout = 0

        for _, bet in ipairs(bets) do
            if bet.betType == segment then
                local mult = tonumber(CRAZY_NUMBER_PAYOUTS[segment]) or 0
                if mult > 0 then
                    totalPayout = totalPayout + (bet.amount * (mult + 1))
                end
            end
        end

        if player and isElement(player) then
            triggerClientEvent(player, "casino:crazyTimeResult", resourceRoot, {
                tableId = tableData.id,
                index = resultIndex,
                segment = segment,
                at = resultAt,
                payout = round(totalPayout, 2),
                won = totalPayout > 0
            })

            if totalPayout > 0 then
                giveMoney(player, totalPayout, bets[1] and bets[1].source or DEFAULT_MONEY_SOURCE, "crazytime")
                setTimer(function()
                    if isElement(player) then
                        notify(player, "Ganaste en Crazy Time: " .. formatMoney(totalPayout), "success")
                    end
                end, getCrazySpinDurationMs(), 1)
            else
                setTimer(function()
                    if isElement(player) then
                        notify(player, "Crazy Time: no hubo premio esta ronda.", "error")
                    end
                end, getCrazySpinDurationMs(), 1)
            end
        end
    end

    tableData.betsByPlayer = {}
    tableData.playerNames = {}
    tableData.bonusColorPicks = {}
    makeCrazyTimeRound(tableData, getCrazySpinDurationSec())
end

local function rollCrazyFlapperResults(tableData)
    local results = {}
    for _, flapper in ipairs(CRAZY_COLORS) do
        local idx = CRAZY_BONUS_N > 0 and nextRouletteRandom(tableData, 1, CRAZY_BONUS_N) or 1
        local segment = CRAZY_BONUS_MULTS[idx] or "2x"
        results[flapper] = {
            index = idx,
            segment = segment,
            mult = parseCrazyBonusMultiplier(segment),
            hue = CRAZY_BONUS_HUES[idx] or "blue",
        }
    end
    return results
end

local function startCrazyBonusPick(tableData, resultIndex, segment, resultAt)
    tableData.bonusPhase = "pick_color"
    tableData.bonusPickEndsAt = resultAt + (tonumber(CRAZY_CFG.colorPickSec) or 12)
    tableData.bonusResolveAt = 0
    tableData.bonusColorPicks = {}
    tableData.flapperResults = nil
    tableData.bonusSegment = nil
    tableData.bonusMult = nil
    tableData.spinAt = 0
    tableData.lockAt = 0

    notifyCrazySpin(tableData, {
        tableId = tableData.id,
        index = resultIndex,
        segment = segment,
        at = resultAt,
        bonusPhase = "pick_color",
        bonusPickEndsAt = tableData.bonusPickEndsAt,
    })
end

local function resolveCrazyBonusPick(tableData)
    if tableData.bonusPhase ~= "pick_color" then
        return
    end

    if not crazyTimeHasBonusBets(tableData) then
        tableData.bonusPhase = nil
        tableData.betsByPlayer = {}
        tableData.playerNames = {}
        tableData.bonusColorPicks = {}
        makeCrazyTimeRound(tableData, getCrazySpinDurationSec())
        return
    end

    local nowTs = getRealTime().timestamp
    local colorCount = #CRAZY_COLORS
    if colorCount <= 0 then
        tableData.bonusPhase = nil
        tableData.betsByPlayer = {}
        tableData.playerNames = {}
        makeCrazyTimeRound(tableData, getCrazySpinDurationSec())
        return
    end

    tableData.flapperResults = rollCrazyFlapperResults(tableData)
    local pickFlapper = CRAZY_COLORS[1] or "blue"
    local lead = tableData.flapperResults[pickFlapper] or {}
    local bonusIndex = tonumber(lead.index) or 1
    local bonusSegment = lead.segment or "2x"
    local bonusMult = tonumber(lead.mult) or parseCrazyBonusMultiplier(bonusSegment)

    tableData.bonusSegment = bonusSegment
    tableData.bonusMult = bonusMult
    tableData.bonusPhase = "bonus_spin"
    tableData.bonusResolveAt = nowTs + getCrazyBonusSpinDurationSec()

    if tableData.lastResult then
        tableData.lastResult.bonusSegment = bonusSegment
        tableData.lastResult.bonusMult = bonusMult
        tableData.lastResult.bonusIndex = bonusIndex
        tableData.lastResult.flapperResults = tableData.flapperResults
    end

    notifyCrazyBonusSpin(tableData, {
        tableId = tableData.id,
        flapperResults = tableData.flapperResults,
        bonusIndex = bonusIndex,
        bonusSegment = bonusSegment,
        bonusMult = bonusMult,
        at = nowTs,
        bonusResolveAt = tableData.bonusResolveAt,
    })
end

local function finalizeCrazyBonusRound(tableData)
    if tableData.bonusPhase ~= "bonus_spin" then
        return
    end

    local resultAt = getRealTime().timestamp

    for key, bets in pairs(tableData.betsByPlayer) do
        local player = findPlayerBySerial(key)
        local pick = tableData.bonusColorPicks[key]
        local fr = pick and tableData.flapperResults and tableData.flapperResults[pick]
        local totalPayout = 0

        if fr then
            for _, bet in ipairs(bets) do
                if bet.betType == "crazytime" then
                    totalPayout = totalPayout + (bet.amount * ((tonumber(fr.mult) or 0) + 1))
                end
            end
        end

        if player and isElement(player) then
            triggerClientEvent(player, "casino:crazyTimeResult", resourceRoot, {
                tableId = tableData.id,
                segment = "crazytime",
                bonusColor = pick,
                bonusSegment = fr and fr.segment or nil,
                bonusMult = fr and fr.mult or 0,
                flapperResults = tableData.flapperResults,
                at = resultAt,
                payout = round(totalPayout, 2),
                won = totalPayout > 0
            })

            if totalPayout > 0 then
                giveMoney(player, totalPayout, bets[1] and bets[1].source or DEFAULT_MONEY_SOURCE, "crazytime")
                setTimer(function()
                    if isElement(player) then
                        notify(player, "Bonus Crazy Time: " .. formatMoney(totalPayout), "success")
                    end
                end, getCrazyBonusSpinDurationMs(), 1)
            else
                setTimer(function()
                    if isElement(player) then
                        local msg = "Crazy Time: no hubo premio esta ronda."
                        if not pick then
                            msg = "Bonus Crazy Time: no elegiste flapper."
                        end
                        notify(player, msg, "error")
                    end
                end, getCrazyBonusSpinDurationMs(), 1)
            end
        end
    end

    tableData.bonusPhase = nil
    tableData.bonusPickEndsAt = 0
    tableData.bonusResolveAt = 0
    tableData.flapperResults = nil
    tableData.bonusSegment = nil
    tableData.bonusMult = nil
    tableData.bonusColorPicks = {}
    tableData.betsByPlayer = {}
    tableData.playerNames = {}
    makeCrazyTimeRound(tableData, getCrazySpinDurationSec())
end

ensureCrazyTimeTable = function(configId, firstOffsetSec, sourceObj)
    configId = normalizeConfigId(configId) or configId
    if crazyTimeTables[configId] then
        if sourceObj and isElement(sourceObj) then
            crazyTimeTables[configId].object = sourceObj
        end
        return crazyTimeTables[configId]
    end

    local defs = getGameDefaults("crazytime")
    local minBet = clampMinBet(defs.minBet)
    local maxBet = clampMaxBet(defs.maxBet, MAX_BET)
    if maxBet < minBet then
        maxBet = minBet
    end

    local idText = tostring(configId)
    local baseSeed = (getTickCount() + hashTextSeed(idText) + (#idText * 977)) % 2147483647
    if baseSeed <= 0 then
        baseSeed = 1
    end

    local tableData = {
        id = configId,
        object = (sourceObj and isElement(sourceObj)) and sourceObj or nil,
        name = defs.name or "Crazy Time",
        minBet = minBet,
        maxBet = maxBet,
        betsByPlayer = {},
        playerNames = {},
        spinAt = 0,
        lockAt = 0,
        lastResult = nil,
        bonusPhase = nil,
        bonusPickEndsAt = 0,
        bonusResolveAt = 0,
        bonusColorPicks = {},
        flapperResults = nil,
        bonusSegment = nil,
        bonusMult = nil,
        rngState = baseSeed
    }

    makeCrazyTimeRound(tableData, firstOffsetSec or 0)
    crazyTimeTables[configId] = tableData
    return tableData
end

local function initCrazyTimeTables()
    crazyTimeTables = {}
end

local function crazyIsCrazyTimeSegment(segment)
    return segment == "crazytime"
end

local CRAZY_MINI_BONUS_SEGMENTS = {
    coinflip = true,
    cashhunt = true,
    pachinko = true,
}

local function crazyIsMiniBonusSegment(segment)
    return CRAZY_MINI_BONUS_SEGMENTS[segment] == true
end

local function spinCrazyWheelIndex(tableData)
    if tonumber(CRAZY_CFG.forzarcrazy) == 1 then
        for i, seg in ipairs(CRAZY_WHEEL) do
            if seg == "crazytime" then
                return i
            end
        end
    end
    return nextRouletteRandom(tableData, 1, CRAZY_WHEEL_N)
end

local function spinCrazyTime(tableData)
    if CRAZY_WHEEL_N <= 0 or tableData.bonusPhase then
        return
    end

    local resultIndex = spinCrazyWheelIndex(tableData)
    local segment = CRAZY_WHEEL[resultIndex]
    local resultAt = getRealTime().timestamp

    tableData.lastResult = {
        index = resultIndex,
        segment = segment,
        at = resultAt
    }

    if crazyIsCrazyTimeSegment(segment) then
        if crazyTimeHasBonusBets(tableData) then
            startCrazyBonusPick(tableData, resultIndex, segment, resultAt)
        else
            notifyCrazySpin(tableData, {
                tableId = tableData.id,
                index = resultIndex,
                segment = segment,
                at = resultAt,
            })
            for key, bets in pairs(tableData.betsByPlayer) do
                local player = findPlayerBySerial(key)
                if player and isElement(player) then
                    triggerClientEvent(player, "casino:crazyTimeResult", resourceRoot, {
                        tableId = tableData.id,
                        index = resultIndex,
                        segment = segment,
                        at = resultAt,
                        payout = 0,
                        won = false
                    })
                end
            end
            tableData.betsByPlayer = {}
            tableData.playerNames = {}
            makeCrazyTimeRound(tableData, getCrazySpinDurationSec())
        end
        return
    end

    if crazyIsMiniBonusSegment(segment) then
        local bonusMult = rollCrazyMiniBonusMultiplier(tableData, segment)
        tableData.lastResult.bonusMult = bonusMult

        notifyCrazySpin(tableData, {
            tableId = tableData.id,
            index = resultIndex,
            segment = segment,
            bonusMult = bonusMult,
            at = resultAt,
            spinAt = tableData.spinAt,
            lockAt = tableData.lockAt,
        })

        finalizeCrazyMiniBonusRound(tableData, segment, bonusMult, resultIndex, resultAt)
        return
    end

    notifyCrazySpin(tableData, {
        tableId = tableData.id,
        index = resultIndex,
        segment = segment,
        at = resultAt,
        spinAt = tableData.spinAt,
        lockAt = tableData.lockAt,
    })

    finalizeCrazyNumberRound(tableData, segment, resultIndex, resultAt)
end

local function updateCrazyTime()
    local nowTs = getRealTime().timestamp
    local dirty = false

    for _, tableData in pairs(crazyTimeTables) do
        if tableData.bonusPhase == "pick_color" and nowTs >= (tableData.bonusPickEndsAt or 0) then
            resolveCrazyBonusPick(tableData)
            dirty = true
        elseif tableData.bonusPhase == "bonus_spin" and nowTs >= (tableData.bonusResolveAt or 0) then
            finalizeCrazyBonusRound(tableData)
            dirty = true
        elseif not tableData.bonusPhase and nowTs >= tableData.spinAt then
            spinCrazyTime(tableData)
            dirty = true
        end
    end

    return dirty
end

local function updateGames()
    local dBlackjack = updateBlackjack()
    local dRoulette = updateRoulette()
    local dCrazy = updateCrazyTime()
    local dirty = dBlackjack or dRoulette or dCrazy

    if dirty and next(syncedClients) then
        pushStateAll()
    end
end

local function countBlackjackOccupiedSeats(tableData)
    local occupied = 0
    for i = 1, tableData.maxSeats do
        if tableData.seats[i].player then
            occupied = occupied + 1
        end
    end
    return occupied
end

local function reconcileBlackjackTableAfterLeave(tableData)
    if not tableData then
        return
    end

    local occupied = countBlackjackOccupiedSeats(tableData)
    local stage = tableData.stage

    if occupied == 0 then
        if stage == "playing" or stage == "dealer" then
            resetBlackjackRound(tableData)
        else
            tableData.stage = "waiting"
            tableData.joinCountdownEnd = nil
        end
        return
    end

    if stage == "playing" then
        if #getActiveSeats(tableData) == 0 then
            beginDealerTurn(tableData)
            return
        end

        local currentIdx = tableData.currentSeat
        local currentSeat = currentIdx and tableData.seats[currentIdx]
        if not currentSeat or not currentSeat.player or currentSeat.bet <= 0
            or currentSeat.standing or currentSeat.busted then
            if not pickNextBlackjackSeat(tableData) then
                beginDealerTurn(tableData)
            end
        end
    elseif stage == "countdown" then
        local hasBet = false
        for i = 1, tableData.maxSeats do
            local seat = tableData.seats[i]
            if seat.player and seat.bet > 0 then
                hasBet = true
                break
            end
        end
        if not hasBet then
            tableData.stage = "waiting"
            tableData.joinCountdownEnd = nil
        end
    end
end

removePlayerFromBlackjackTable = function(player, tableData, leaveMessage)
    if not player or not isElement(player) or not tableData then
        return false
    end

    local changed = false
    for i = 1, tableData.maxSeats do
        local seat = tableData.seats[i]
        if seat.player == player then
            if seat.bet > 0 and (tableData.stage == "waiting" or tableData.stage == "countdown") then
                refundMoney(player, seat.bet, seat.betSource or DEFAULT_MONEY_SOURCE, "blackjack")
            end

            seat.player = nil
            seat.bet = 0
            seat.betSource = nil
            seat.hand = {}
            seat.standing = false
            seat.busted = false
            seat.nearGraceUntil = nil
            changed = true
        end
    end

    if changed then
        if leaveMessage and player and isElement(player) then
            notify(player, tostring(leaveMessage), "info")
        end
        reconcileBlackjackTableAfterLeave(tableData)
    end

    return changed
end

local function removePlayerFromAllBlackjackTables(player, leaveMessage)
    local changed = false
    for _, tableData in pairs(blackjackTables) do
        if removePlayerFromBlackjackTable(player, tableData, leaveMessage) then
            changed = true
        end
    end
    return changed
end

addEvent("casino:blackjackAutoLeave", true)
addEventHandler("casino:blackjackAutoLeave", resourceRoot, function()
    if not client or not isElement(client) then
        return
    end

    if removePlayerFromAllBlackjackTables(client, "Saliste del blackjack.") then
        pushStateAll()
    end
end)

addEvent("casino:requestBootstrap", true)
addEventHandler("casino:requestBootstrap", resourceRoot, function()
    if not client or not isElement(client) then
        return
    end

    findNearestTableForPlayer(client, blackjackTables, BLACKJACK_NEAR_RADIUS, "blackjack")
    findNearestTableForPlayer(client, rouletteTables, 4.5, "roulette")
    findNearestTableForPlayer(client, crazyTimeTables, 4.5, "crazytime")

    local bootstrap = {
        localPlayerName = getPlayerNameSafe(client),
        config = CasinoConfig,
        publicState = buildPublicState(),
        playerState = buildPlayerState(client)
    }

    triggerClientEvent(client, "casino:bootstrap", resourceRoot, bootstrap)
end)

addEvent("casino:releaseSync", true)
addEventHandler("casino:releaseSync", resourceRoot, function()
    if client and isElement(client) then
        syncedClients[client] = nil
    end
end)

addEvent("casino:requestState", true)
addEventHandler("casino:requestState", resourceRoot, function()
    if client and isElement(client) then
        syncPlayerWorld(client)
        syncedClients[client] = true
        pushState(client)
    end
end)

addEvent("casino:slotsSpin", true)
addEventHandler("casino:slotsSpin", resourceRoot, function(machineId, amount, source)
    local player = client

    if not isElement(player) then
        return
    end

    local machineId, machine = resolveMachineForPlayer(client, "slots", machineId, 2.2)
    if not machine then
        notify(client, "Debes estar frente a la maquina de slots.", "error")
        return
    end

    local cooldownMs = tonumber(CasinoConfig.slots and CasinoConfig.slots.spinCooldownMs) or 2800
    local nextSpin = slotsCooldown[client] or 0
    if getTickCount() < nextSpin then
        notify(client, "Espera un momento antes de girar de nuevo.", "error")
        return
    end

    local bet = tonumber(amount) or 0
    local machineMinBet = clampMinBet(machine.minBet)
    local machineMaxBet = clampMaxBet(machine.maxBet, MAX_BET)
    if machineMaxBet < machineMinBet then
        machineMaxBet = machineMinBet
    end

    if bet < machineMinBet or bet > machineMaxBet then
        notify(client, "Apuesta fuera de rango.", "error")
        return
    end

    local src = source == "bank" and "bank" or DEFAULT_MONEY_SOURCE
    local ok, err = tryTakeMoney(client, bet, src, "slots")
    if not ok then
        notify(client, err or "No fue posible apostar.", "error")
        return
    end

    local reel = (CasinoConfig.slots and CasinoConfig.slots.reel) or {}
    local weights = (CasinoConfig.slots and CasinoConfig.slots.symbolWeights) or {}
    if #reel == 0 then
        notify(client, "No hay simbolos configurados en slots.", "error")
        refundMoney(client, bet, src, "slots")
        return
    end

    local symbols = {}
    for i = 1, 5 do
        symbols[i] = pickWeightedSlotSymbol(reel, weights)
    end

    local countBySymbol = {}
    for _, sym in ipairs(symbols) do
        countBySymbol[sym] = (countBySymbol[sym] or 0) + 1
    end

    local bestSymbol = nil
    local bestCount = 0
    for sym, count in pairs(countBySymbol) do
        if count > bestCount then
            bestSymbol = sym
            bestCount = count
        end
    end

    local payoutMult = 0
    local payoutByMatch = (CasinoConfig.slots and CasinoConfig.slots.payoutByMatch) or { [3] = 2.0, [4] = 4.5, [5] = 10.0 }
    local payoutByThree = (CasinoConfig.slots and CasinoConfig.slots.payoutByThree) or {}
    local payoutByTwo = (CasinoConfig.slots and CasinoConfig.slots.payoutByTwo) or {}

    if bestCount >= 5 then
        payoutMult = tonumber(payoutByMatch[5]) or 10.0
    elseif bestCount == 4 then
        payoutMult = tonumber(payoutByMatch[4]) or 4.5
    elseif bestCount == 3 then
        payoutMult = tonumber(payoutByMatch[3]) or tonumber(payoutByThree[bestSymbol]) or 2.0
    elseif bestCount == 2 and bestSymbol then
        payoutMult = tonumber(payoutByTwo[bestSymbol]) or 0
    end

    local winIndices = {}
    if payoutMult > 0 and bestSymbol then
        for idx, sym in ipairs(symbols) do
            if sym == bestSymbol then
                winIndices[#winIndices + 1] = idx
            end
        end
    end

    local payout = round(bet * payoutMult, 2)
    if payout > 0 then
        giveMoney(client, payout, src, "slots")
    end

    triggerClientEvent(client, "casino:slotsResult", resourceRoot, {
        machineId = machineId,
        symbols = symbols,
        bet = bet,
        payout = payout,
        multiplier = payoutMult,
        matchCount = bestCount,
        winSymbol = bestSymbol,
        winIndices = winIndices
    })

    slotsCooldown[client] = getTickCount() + cooldownMs
    pushState(client)
end)

addEvent("casino:blackjackJoin", true)
addEventHandler("casino:blackjackJoin", resourceRoot, function(tableId, seatIndex)
    if not client or not isElement(client) then
        return
    end

    local nearTableId, tableData = nil, nil

    tableData, nearTableId = findTableEntry(blackjackTables, tableId)
    if tableData and isPlayerNearCasinoTable(client, tableData, "blackjack", BLACKJACK_NEAR_RADIUS) then
        nearTableId = nearTableId or tableData.id
    elseif tableId and isPlayerNearGameObject(client, "blackjack", tableId, BLACKJACK_NEAR_RADIUS) then
        nearTableId = normalizeConfigId(tableId) or tableId
        tableData = tableData or ensureBlackjackTable(nearTableId)
    end

    if not tableData then
        nearTableId, tableData = findNearestTableForPlayer(client, blackjackTables, BLACKJACK_NEAR_RADIUS, "blackjack")
    end

    if tableData and not nearTableId then
        nearTableId = tableData.id
    end

    if not nearTableId or not tableData then
        notify(client, "Debes estar cerca de una mesa de blackjack.", "error")
        return
    end

    local seat = tonumber(seatIndex)
    if not seat or seat < 1 or seat > tableData.maxSeats then
        notify(client, "Asiento invalido.", "error")
        return
    end

    removePlayerFromAllBlackjackTables(client)

    if tableData.seats[seat].player and tableData.seats[seat].player ~= client then
        notify(client, "Ese asiento ya esta ocupado.", "error")
        return
    end

    tableData.seats[seat].player = client
    tableData.seats[seat].bet = 0
    tableData.seats[seat].betSource = nil
    tableData.seats[seat].hand = {}
    tableData.seats[seat].standing = false
    tableData.seats[seat].busted = false
    tableData.seats[seat].nearGraceUntil = getRealTime().timestamp + 8

    ensureBlackjackCountdown(tableData)
    pushStateWithPublicOthers(client)
end)

addEvent("casino:blackjackLeave", true)
addEventHandler("casino:blackjackLeave", resourceRoot, function(tableId)
    if not client or not isElement(client) then
        return
    end

    if removePlayerFromAllBlackjackTables(client) then
        pushStateWithPublicOthers(client)
    end
end)

addEvent("casino:blackjackSetBet", true)
addEventHandler("casino:blackjackSetBet", resourceRoot, function(tableId, amount, source)
    local player = client

    if not isElement(player) then
        return
    end

    local seatedTableId, tableData = findPlayerBlackjackTable(client)
    if not seatedTableId or not tableData then
        notify(client, "Primero debes tomar un asiento.", "error")
        return
    end

    if not isPlayerNearCasinoTable(client, tableData, "blackjack", BLACKJACK_NEAR_RADIUS) then
        notify(client, "Debes estar cerca de la mesa de blackjack.", "error")
        return
    end

    if not (tableData.stage == "waiting" or tableData.stage == "countdown") then
        notify(client, "La ronda ya esta en curso.", "error")
        return
    end

    local seatFound = nil
    for i = 1, tableData.maxSeats do
        if tableData.seats[i].player == client then
            seatFound = tableData.seats[i]
            break
        end
    end

    if not seatFound then
        notify(client, "Primero debes tomar un asiento.", "error")
        return
    end

    local bet = tonumber(amount) or 0
    if bet < tableData.minBet or bet > tableData.maxBet then
        notify(client, "Apuesta fuera de rango de la mesa.", "error")
        return
    end

    if seatFound.bet > 0 then
        refundMoney(client, seatFound.bet, seatFound.betSource or DEFAULT_MONEY_SOURCE, "blackjack")
        seatFound.bet = 0
        seatFound.betSource = nil
    end

    local src = source == "bank" and "bank" or DEFAULT_MONEY_SOURCE
    local ok, err = tryTakeMoney(client, bet, src, "blackjack")
    if not ok then
        notify(client, err or "No fue posible tomar la apuesta.", "error")
        return
    end

    seatFound.bet = bet
    seatFound.betSource = src

    notify(client, "Apuesta blackjack fijada en " .. formatMoney(bet), "success")
    ensureBlackjackCountdown(tableData)
    pushStateWithPublicOthers(client)
end)

addEvent("casino:blackjackStartNow", true)
addEventHandler("casino:blackjackStartNow", resourceRoot, function(tableId)
    if not client or not isElement(client) then
        return
    end

    local seatedTableId, tableData = findPlayerBlackjackTable(client)
    if not seatedTableId or not tableData then
        notify(client, "Debes estar sentado en una mesa.", "error")
        return
    end

    if not isPlayerNearCasinoTable(client, tableData, "blackjack", BLACKJACK_NEAR_RADIUS) then
        notify(client, "Debes estar cerca de la mesa de blackjack.", "error")
        return
    end

    if not (tableData.stage == "waiting" or tableData.stage == "countdown") then
        return
    end

    local hasSeated = false
    for i = 1, tableData.maxSeats do
        if tableData.seats[i].player == client then
            hasSeated = true
            break
        end
    end

    if not hasSeated then
        notify(client, "Debes estar sentado en la mesa.", "error")
        return
    end

    startBlackjackRound(tableData)
    pushStateAll()
end)

addEvent("casino:blackjackHit", true)
addEventHandler("casino:blackjackHit", resourceRoot, function(tableId)
    if not client or not isElement(client) then
        return
    end

    local tableData = blackjackTables[tableId]
    if not tableData or tableData.stage ~= "playing" then
        return
    end

    local idx = tableData.currentSeat
    if not idx then
        return
    end

    local seat = tableData.seats[idx]
    if not seat or seat.player ~= client then
        return
    end

    seat.hand[#seat.hand + 1] = drawCard(tableData)
    local value = handValue(seat.hand)

    if value > 21 then
        seat.busted = true
        seat.standing = true
        advanceBlackjack(tableData)
    elseif value == 21 then
        seat.standing = true
        advanceBlackjack(tableData)
    end

    pushStateAll()
end)

addEvent("casino:blackjackDouble", true)
addEventHandler("casino:blackjackDouble", resourceRoot, function(tableId)
    local player = client

    if not isElement(player) then
        return
    end

    local tableData = blackjackTables[tableId]
    if not tableData or tableData.stage ~= "playing" then
        return
    end

    local idx = tableData.currentSeat
    if not idx then
        return
    end

    local seat = tableData.seats[idx]
    if not seat or seat.player ~= client then
        return
    end

    if seat.standing or seat.busted or handValue(seat.hand) >= 21 then
        return
    end

    if not seat.bet or seat.bet <= 0 then
        notify(client, "No tienes apuesta para doblar.", "error")
        return
    end

    if #seat.hand ~= 2 then
        notify(client, "Solo puedes doblar con 2 cartas.", "error")
        return
    end

    local extraBet = seat.bet
    local source = seat.betSource or DEFAULT_MONEY_SOURCE
    local ok, err = tryTakeMoney(client, extraBet, source, "blackjack")
    if not ok then
        notify(client, err or "No fue posible doblar la apuesta.", "error")
        return
    end

    seat.bet = seat.bet + extraBet
    seat.hand[#seat.hand + 1] = drawCard(tableData)

    local total = handValue(seat.hand)
    seat.standing = true
    if total > 21 then
        seat.busted = true
    end

    notify(client, "Doblaste tu apuesta a " .. formatMoney(seat.bet) .. ".", "success")
    advanceBlackjack(tableData)
    pushStateAll()
end)

addEvent("casino:blackjackStand", true)
addEventHandler("casino:blackjackStand", resourceRoot, function(tableId)
    if not client or not isElement(client) then
        return
    end

    local tableData = blackjackTables[tableId]
    if not tableData or tableData.stage ~= "playing" then
        return
    end

    local idx = tableData.currentSeat
    if not idx then
        return
    end

    local seat = tableData.seats[idx]
    if not seat or seat.player ~= client then
        return
    end

    seat.standing = true
    advanceBlackjack(tableData)
    pushStateAll()
end)

addEvent("casino:roulettePlaceBet", true)
addEventHandler("casino:roulettePlaceBet", resourceRoot, function(tableId, betType, betValue, amount, source)
    local player = client

    if not isElement(player) then
        return
    end

    local nearRouletteId, tableData = nil, nil

    if tableId and isPlayerNearGameObject(client, "roulette", tableId, 4.5) then
        nearRouletteId = normalizeConfigId(tableId) or tableId
        tableData = select(1, findTableEntry(rouletteTables, tableId)) or ensureRouletteTable(nearRouletteId)
    end

    if not tableData then
        nearRouletteId, tableData = findNearestTableForPlayer(client, rouletteTables, 4.5, "roulette")
    end

    if not nearRouletteId or not tableData then
        notify(client, "Debes estar cerca de una ruleta.", "error")
        return
    end

    local nowTs = getRealTime().timestamp
    if nowTs >= tableData.lockAt then
        notify(client, "Las apuestas estan cerradas para esta ronda.", "error")
        return
    end

    local betAmount = tonumber(amount) or 0
    if betAmount < tableData.minBet or betAmount > tableData.maxBet then
        notify(client, "Apuesta fuera del rango permitido.", "error")
        return
    end

    local src = source == "bank" and "bank" or DEFAULT_MONEY_SOURCE
    local ok, err = tryTakeMoney(client, betAmount, src, "roulette")
    if not ok then
        notify(client, err or "No fue posible apostar.", "error")
        return
    end

    local playerKey = getPlayerSerial(client)
    tableData.betsByPlayer[playerKey] = tableData.betsByPlayer[playerKey] or {}
    tableData.playerNames[playerKey] = getPlayerNameSafe(client)

    tableData.betsByPlayer[playerKey][#tableData.betsByPlayer[playerKey] + 1] = {
        betType = tostring(betType or ""),
        betValue = betValue,
        amount = betAmount,
        source = src
    }

    notify(client, "Apuesta registrada en ruleta: " .. formatMoney(betAmount), "success")
    pushStateAll()
end)

addEvent("casino:rouletteClearBets", true)
addEventHandler("casino:rouletteClearBets", resourceRoot, function(tableId)
    if not client or not isElement(client) then
        return
    end

    local nearRouletteId, tableData = nil, nil

    if tableId and isPlayerNearGameObject(client, "roulette", tableId, 4.5) then
        nearRouletteId = normalizeConfigId(tableId) or tableId
        tableData = select(1, findTableEntry(rouletteTables, tableId)) or ensureRouletteTable(nearRouletteId)
    end

    if not tableData then
        nearRouletteId, tableData = findNearestTableForPlayer(client, rouletteTables, 4.5, "roulette")
    end

    if not nearRouletteId or not tableData then
        notify(client, "Debes estar cerca de una ruleta.", "error")
        return
    end

    local nowTs = getRealTime().timestamp
    if nowTs >= tableData.lockAt then
        notify(client, "No se puede limpiar apuestas: ventana cerrada.", "error")
        return
    end

    local key = getPlayerSerial(client)
    local list = tableData.betsByPlayer[key]
    if not list then
        return
    end

    for _, bet in ipairs(list) do
        refundMoney(client, bet.amount, bet.source or DEFAULT_MONEY_SOURCE, "roulette")
    end

    tableData.betsByPlayer[key] = nil
    tableData.playerNames[key] = nil
    notify(client, "Apuestas de ruleta devueltas.", "info")
    pushStateAll()
end)

-- ===================== CRAZY TIME (apuestas) =====================

local CRAZY_VALID_SPOTS = {}
for _, spot in ipairs(CRAZY_CFG.betSpots or {}) do
    CRAZY_VALID_SPOTS[tostring(spot)] = true
end

local CRAZY_MAX_BET_SPOTS = math.max(1, tonumber(CRAZY_CFG.maxBetSpots) or 3)

local function countCrazyPlayerDistinctSpots(list)
    local seen = {}
    local total = 0
    for _, bet in ipairs(list or {}) do
        local spot = tostring(bet.betType or "")
        if spot ~= "" and not seen[spot] then
            seen[spot] = true
            total = total + 1
        end
    end
    return total, seen
end

addEvent("casino:crazyTimePlaceBet", true)
addEventHandler("casino:crazyTimePlaceBet", resourceRoot, function(tableId, betType, amount, source)
    local player = client

    if not isElement(player) then
        return
    end

    betType = tostring(betType or "")
    if not CRAZY_VALID_SPOTS[betType] then
        notify(client, "Apuesta de Crazy Time invalida.", "error")
        return
    end

    local nearId, tableData = nil, nil
    if tableId and isPlayerNearGameObject(client, "crazytime", tableId, 4.5) then
        nearId = normalizeConfigId(tableId) or tableId
        tableData = select(1, findTableEntry(crazyTimeTables, tableId)) or ensureCrazyTimeTable(nearId)
    end
    if not tableData then
        nearId, tableData = findNearestTableForPlayer(client, crazyTimeTables, 4.5, "crazytime")
    end

    if not nearId or not tableData then
        notify(client, "Debes estar cerca de una mesa de Crazy Time.", "error")
        return
    end

    local nowTs = getRealTime().timestamp
    if nowTs >= tableData.lockAt then
        notify(client, "Las apuestas estan cerradas para esta ronda.", "error")
        return
    end

    if tableData.bonusPhase then
        notify(client, "Ronda de bonus en curso.", "error")
        return
    end

    local betAmount = tonumber(amount) or 0
    if betAmount < tableData.minBet or betAmount > tableData.maxBet then
        notify(client, "Apuesta fuera del rango permitido.", "error")
        return
    end

    local playerKey = getPlayerSerial(client)
    local existing = tableData.betsByPlayer[playerKey] or {}
    local distinctCount, seenSpots = countCrazyPlayerDistinctSpots(existing)
    if not seenSpots[betType] and distinctCount >= CRAZY_MAX_BET_SPOTS then
        notify(client, "Solo puedes apostar en " .. tostring(CRAZY_MAX_BET_SPOTS) .. " opciones por ronda.", "error")
        return
    end

    local src = source == "bank" and "bank" or DEFAULT_MONEY_SOURCE
    local ok, err = tryTakeMoney(client, betAmount, src, "crazytime")
    if not ok then
        notify(client, err or "No fue posible apostar.", "error")
        return
    end

    tableData.betsByPlayer[playerKey] = existing
    tableData.playerNames[playerKey] = getPlayerNameSafe(client)
    existing[#existing + 1] = {
        betType = betType,
        amount = betAmount,
        source = src
    }

    notify(client, "Apuesta registrada en Crazy Time: " .. formatMoney(betAmount), "success")
    pushStateAll()
end)

addEvent("casino:crazyTimeClearBets", true)
addEventHandler("casino:crazyTimeClearBets", resourceRoot, function(tableId)
    if not client or not isElement(client) then
        return
    end

    local nearId, tableData = nil, nil
    if tableId and isPlayerNearGameObject(client, "crazytime", tableId, 4.5) then
        nearId = normalizeConfigId(tableId) or tableId
        tableData = select(1, findTableEntry(crazyTimeTables, tableId)) or ensureCrazyTimeTable(nearId)
    end
    if not tableData then
        nearId, tableData = findNearestTableForPlayer(client, crazyTimeTables, 4.5, "crazytime")
    end

    if not nearId or not tableData then
        notify(client, "Debes estar cerca de una mesa de Crazy Time.", "error")
        return
    end

    local nowTs = getRealTime().timestamp
    if nowTs >= tableData.lockAt then
        notify(client, "No se puede limpiar apuestas: ventana cerrada.", "error")
        return
    end

    if tableData.bonusPhase then
        notify(client, "No se puede limpiar apuestas durante el bonus.", "error")
        return
    end

    local key = getPlayerSerial(client)
    local list = tableData.betsByPlayer[key]
    if not list then
        return
    end

    for _, bet in ipairs(list) do
        refundMoney(client, bet.amount, bet.source or DEFAULT_MONEY_SOURCE, "crazytime")
    end

    tableData.betsByPlayer[key] = nil
    tableData.playerNames[key] = nil
    notify(client, "Apuestas de Crazy Time devueltas.", "info")
    pushStateAll()
end)

addEvent("casino:crazyTimePickColor", true)
addEventHandler("casino:crazyTimePickColor", resourceRoot, function(tableId, color)
    if not client or not isElement(client) then
        return
    end

    color = tostring(color or ""):lower()
    if not CRAZY_COLOR_SET[color] then
        notify(client, "Color invalido.", "error")
        return
    end

    local nearId, tableData = nil, nil
    if tableId and isPlayerNearGameObject(client, "crazytime", tableId, 4.5) then
        nearId = normalizeConfigId(tableId) or tableId
        tableData = select(1, findTableEntry(crazyTimeTables, tableId)) or ensureCrazyTimeTable(nearId)
    end
    if not tableData then
        nearId, tableData = findNearestTableForPlayer(client, crazyTimeTables, 4.5, "crazytime")
    end

    if not nearId or not tableData then
        notify(client, "Debes estar cerca de Crazy Time.", "error")
        return
    end

    if tableData.bonusPhase ~= "pick_color" then
        notify(client, "No hay seleccion de color activa.", "error")
        return
    end

    local nowTs = getRealTime().timestamp
    if nowTs >= (tableData.bonusPickEndsAt or 0) then
        notify(client, "Tiempo de seleccion agotado.", "error")
        return
    end

    local key = getPlayerSerial(client)
    local bets = tableData.betsByPlayer[key]
    local hasCrazyBet = false
    for _, bet in ipairs(bets or {}) do
        if bet.betType == "crazytime" then
            hasCrazyBet = true
            break
        end
    end

    if not hasCrazyBet then
        notify(client, "Necesitas apostar a CRAZY para elegir color.", "error")
        return
    end

    tableData.bonusColorPicks[key] = color
    local labels = CRAZY_CFG.labels or {}
    notify(client, "Color elegido: " .. tostring(labels[color] or color), "success")

    local allPicked = true
    for betKey, betList in pairs(tableData.betsByPlayer) do
        local needsPick = false
        for _, bet in ipairs(betList) do
            if bet.betType == "crazytime" then
                needsPick = true
                break
            end
        end
        if needsPick and not tableData.bonusColorPicks[betKey] then
            allPicked = false
            break
        end
    end
    if allPicked then
        resolveCrazyBonusPick(tableData)
    end

    pushStateAll()
end)

-- ===================== MINES =====================

local function minesNextMultiplier(totalCells, mines, safePicked)
    -- Multiplicador acumulado justo (house edge ~ 1%) basado en probabilidad inversa
    local safeCells = totalCells - mines
    local mult = 1.0
    local edge = 0.99
    for i = 0, safePicked - 1 do
        local remaining = totalCells - i
        local remainingSafe = safeCells - i
        if remainingSafe <= 0 then
            break
        end
        mult = mult * (remaining / remainingSafe)
    end
    return round(mult * edge, 4)
end

local minesSessionSeq = 0

local function nextMinesSessionId()
    minesSessionSeq = (minesSessionSeq + 1) % 2147483647
    if minesSessionSeq <= 0 then
        minesSessionSeq = 1
    end
    return minesSessionSeq
end

local function buildMinesActivePayload(session, extra)
    extra = extra or {}
    local payload = {
        sessionId = session.sessionId,
        machineId = session.machineId,
        active = true,
        bet = session.bet,
        mines = session.mines,
        gridSize = session.gridSize,
        safePicked = session.safePicked,
        currentMultiplier = session.currentMultiplier,
        nextMultiplier = minesNextMultiplier(session.gridSize, session.mines, session.safePicked + 1),
        cashout = round(session.bet * session.currentMultiplier, 2),
    }
    for key, value in pairs(extra) do
        payload[key] = value
    end
    return payload
end

local function clearMinesSession(player)
    if player and minesSessions[player] then
        minesSessions[player] = nil
    end
end

addEvent("casino:minesAbandon", true)
addEventHandler("casino:minesAbandon", resourceRoot, function()
    if not client or not isElement(client) then
        return
    end
    clearMinesSession(client)
end)

addEvent("casino:minesStart", true)
addEventHandler("casino:minesStart", resourceRoot, function(machineId, amount, mineCount, source, startNonce)
    local player = client

    if not isElement(player) then
        return
    end

    startNonce = tonumber(startNonce) or 0

    local machineId, machine = resolveMachineForPlayer(client, "mines", machineId, 2.2)
    if not machine then
        notify(client, "Debes estar frente a la maquina de Mines.", "error")
        return
    end

    local existingSession = minesSessions[client]
    if existingSession and not existingSession.finished then
        if startNonce > 0 and startNonce == existingSession.startNonce then
            triggerClientEvent(client, "casino:minesUpdate", resourceRoot, buildMinesActivePayload(existingSession, { startAck = true }))
            return
        end
        clearMinesSession(client)
    end

    local bet = tonumber(amount) or 0
    local minBet = clampMinBet(machine.minBet)
    local maxBet = clampMaxBet(machine.maxBet, MAX_BET)
    if maxBet < minBet then
        maxBet = minBet
    end
    if bet < minBet or bet > maxBet then
        notify(client, "Apuesta fuera de rango.", "error")
        return
    end

    local gridSize = tonumber(CasinoConfig.mines and CasinoConfig.mines.gridSize) or 25
    local minMines = tonumber(CasinoConfig.mines and CasinoConfig.mines.minMines) or 1
    local maxMines = tonumber(CasinoConfig.mines and CasinoConfig.mines.maxMines) or (gridSize - 1)
    local mines = tonumber(mineCount) or (CasinoConfig.mines and CasinoConfig.mines.defaultMines) or 3
    mines = math.max(minMines, math.min(maxMines, math.floor(mines)))

    local src = source == "bank" and "bank" or DEFAULT_MONEY_SOURCE
    local ok, err = tryTakeMoney(client, bet, src, "mines")
    if not ok then
        notify(client, err or "No fue posible apostar.", "error")
        return
    end

    -- generar posiciones de minas
    local mineSet = {}
    local placed = 0
    while placed < mines do
        local pos = math.random(gridSize)
        if not mineSet[pos] then
            mineSet[pos] = true
            placed = placed + 1
        end
    end

    minesSessions[client] = {
        machineId = machineId,
        bet = bet,
        source = src,
        mines = mines,
        gridSize = gridSize,
        mineSet = mineSet,
        revealed = {},
        safePicked = 0,
        currentMultiplier = 1.0,
        finished = false,
        sessionId = nextMinesSessionId(),
        startNonce = startNonce,
    }

    triggerClientEvent(client, "casino:minesUpdate", resourceRoot, buildMinesActivePayload(minesSessions[client], { startAck = true }))
    pushState(client)
end)

addEvent("casino:minesPick", true)
addEventHandler("casino:minesPick", resourceRoot, function(cellIndex)
    if not client or not isElement(client) then
        return
    end

    local session = minesSessions[client]
    if not session or session.finished then
        notify(client, "No tienes una partida activa.", "error")
        return
    end

    local idx = tonumber(cellIndex)
    if not idx or idx < 1 or idx > session.gridSize then
        return
    end

    if session.revealed[idx] then
        return
    end

    session.revealed[idx] = true

    if session.mineSet[idx] then
        -- bomba: pierde
        session.finished = true
        local fullBoard = {}
        for i = 1, session.gridSize do
            fullBoard[i] = session.mineSet[i] and "mine" or "gem"
        end
        triggerClientEvent(client, "casino:minesUpdate", resourceRoot, {
            sessionId = session.sessionId,
            machineId = session.machineId,
            active = false,
            lost = true,
            hitIndex = idx,
            board = fullBoard,
            bet = session.bet,
            mines = session.mines,
            gridSize = session.gridSize,
            safePicked = session.safePicked,
            currentMultiplier = session.currentMultiplier,
            cashout = 0
        })
        notify(client, "Mines: tocaste una bomba y perdiste " .. formatMoney(session.bet) .. ".", "error")
        clearMinesSession(client)
        pushState(client)
        return
    end

    -- celda segura
    session.safePicked = session.safePicked + 1
    session.currentMultiplier = minesNextMultiplier(session.gridSize, session.mines, session.safePicked)
    local cashout = round(session.bet * session.currentMultiplier, 2)
    local safeTotal = session.gridSize - session.mines

    -- si destapó todas las seguras, gana automático
    if session.safePicked >= safeTotal then
        giveMoney(client, cashout, session.source, "mines")
        session.finished = true
        local fullBoard = {}
        for i = 1, session.gridSize do
            fullBoard[i] = session.mineSet[i] and "mine" or "gem"
        end
        triggerClientEvent(client, "casino:minesUpdate", resourceRoot, {
            sessionId = session.sessionId,
            machineId = session.machineId,
            active = false,
            won = true,
            board = fullBoard,
            bet = session.bet,
            mines = session.mines,
            gridSize = session.gridSize,
            safePicked = session.safePicked,
            currentMultiplier = session.currentMultiplier,
            cashout = cashout
        })
        notify(client, "Mines: limpiaste el tablero! Ganaste " .. formatMoney(cashout) .. ".", "success")
        clearMinesSession(client)
        pushState(client)
        return
    end

    triggerClientEvent(client, "casino:minesUpdate", resourceRoot, buildMinesActivePayload(session, { pickIndex = idx }))
    pushState(client)
end)

addEvent("casino:minesCashout", true)
addEventHandler("casino:minesCashout", resourceRoot, function()
    if not client or not isElement(client) then
        return
    end

    local session = minesSessions[client]
    if not session or session.finished then
        notify(client, "No tienes una partida activa de Mines.", "error")
        return
    end

    if session.safePicked <= 0 then
        notify(client, "Destapa al menos una casilla antes de retirar.", "error")
        return
    end

    local cashout = round(session.bet * session.currentMultiplier, 2)
    giveMoney(client, cashout, session.source, "mines")
    session.finished = true

    local fullBoard = {}
    for i = 1, session.gridSize do
        fullBoard[i] = session.mineSet[i] and "mine" or "gem"
    end

    triggerClientEvent(client, "casino:minesUpdate", resourceRoot, {
        sessionId = session.sessionId,
        machineId = session.machineId,
        active = false,
        won = true,
        board = fullBoard,
        bet = session.bet,
        mines = session.mines,
        gridSize = session.gridSize,
        safePicked = session.safePicked,
        currentMultiplier = session.currentMultiplier,
        cashout = cashout
    })
    notify(client, "Mines: retiraste " .. formatMoney(cashout) .. " (x" .. tostring(session.currentMultiplier) .. ").", "success")
    clearMinesSession(client)
    pushState(client)
end)

-- ===================== RASCA Y GANA =====================

local function pickScratchSymbol()
    local prizes = (CasinoConfig.scratch and CasinoConfig.scratch.prizes) or {}
    local totalWeight = 0
    for _, p in ipairs(prizes) do
        totalWeight = totalWeight + (tonumber(p.weight) or 1)
    end
    if totalWeight <= 0 then
        return prizes[1]
    end

    local roll = math.random() * totalWeight
    local acc = 0
    for _, p in ipairs(prizes) do
        acc = acc + (tonumber(p.weight) or 1)
        if roll <= acc then
            return p
        end
    end
    return prizes[#prizes]
end

local function findScratchPrizeBySymbol(symbol)
    for _, p in ipairs((CasinoConfig.scratch and CasinoConfig.scratch.prizes) or {}) do
        if p.symbol == symbol then
            return p
        end
    end
    return nil
end

addEvent("casino:scratchBuy", true)
addEventHandler("casino:scratchBuy", resourceRoot, function(machineId, amount, source)
    local player = client

    if not isElement(player) then
        return
    end

    local pending = scratchSessions[client]
    if pending and not pending.claimed then
        notify(client, "Termina de raspar el carton actual antes de comprar otro.", "error")
        return
    end

    local machineId, machine = resolveMachineForPlayer(client, "scratch", machineId, 2.2)
    if not machine then
        notify(client, "Debes estar frente a la maquina de Rasca y Gana.", "error")
        return
    end

    local bet = tonumber(amount) or 0
    local minBet = machine.minBet
    local maxBet = machine.maxBet
    if bet < minBet or bet > maxBet then
        notify(client, "Precio fuera de rango.", "error")
        return
    end

    local src = source == "bank" and "bank" or DEFAULT_MONEY_SOURCE
    local ok, err = tryTakeMoney(client, bet, src, "scratch")
    if not ok then
        notify(client, err or "No fue posible comprar el carton.", "error")
        return
    end

    -- Decidir si es premio (un solo símbolo ganador requiere 3 iguales)
    local prize = pickScratchSymbol()
    local cells = {}

    if prize and (tonumber(prize.multiplier) or 0) > 0 then
        -- 3 iguales del símbolo ganador + 6 de relleno que no formen otro trío
        for i = 1, 3 do
            cells[i] = prize.symbol
        end
        local fillers = { "cherry", "lemon", "bell", "bar", "seven", "diamond" }
        local fillCount = {}
        for i = 4, 9 do
            local sym
            local attempts = 0
            repeat
                sym = fillers[math.random(#fillers)]
                attempts = attempts + 1
            until (sym ~= prize.symbol and (fillCount[sym] or 0) < 2) or attempts > 20
            cells[i] = sym
            fillCount[sym] = (fillCount[sym] or 0) + 1
        end
    else
        -- carton perdedor: ningun simbolo aparece 3 veces
        local fillers = { "cherry", "lemon", "bell", "bar", "seven", "diamond" }
        local fillCount = {}
        for i = 1, 9 do
            local sym
            local attempts = 0
            repeat
                sym = fillers[math.random(#fillers)]
                attempts = attempts + 1
            until (fillCount[sym] or 0) < 2 or attempts > 30
            cells[i] = sym
            fillCount[sym] = (fillCount[sym] or 0) + 1
        end
    end

    -- mezclar las celdas
    for i = #cells, 2, -1 do
        local j = math.random(i)
        cells[i], cells[j] = cells[j], cells[i]
    end

    -- calcular premio real segun el contenido del carton
    local counts = {}
    for _, sym in ipairs(cells) do
        counts[sym] = (counts[sym] or 0) + 1
    end

    local winSymbol = nil
    for sym, c in pairs(counts) do
        if c >= 3 then
            winSymbol = sym
            break
        end
    end

    local payout = 0
    local multiplier = 0
    if winSymbol then
        local p = findScratchPrizeBySymbol(winSymbol)
        multiplier = p and (tonumber(p.multiplier) or 0) or 0
        payout = round(bet * multiplier, 2)
    end

    scratchSessions[client] = {
        machineId = machineId,
        bet = bet,
        source = src,
        cells = cells,
        winSymbol = winSymbol,
        payout = payout,
        multiplier = multiplier,
        claimed = false,
    }

    triggerClientEvent(client, "casino:scratchResult", resourceRoot, {
        machineId = machineId,
        cells = cells,
        bet = bet,
        payout = payout,
        multiplier = multiplier,
        winSymbol = winSymbol
    })

    pushState(client)
end)

addEvent("casino:scratchClaim", true)
addEventHandler("casino:scratchClaim", resourceRoot, function()
    if not client or not isElement(client) then
        return
    end

    local session = scratchSessions[client]
    if not session or session.claimed then
        return
    end

    session.claimed = true
    local payout = tonumber(session.payout) or 0

    if payout > 0 then
        giveMoney(client, payout, session.source or DEFAULT_MONEY_SOURCE, "scratch")
        notify(client, "Rasca y Gana: ganaste " .. formatMoney(payout) .. "!", "success")
    end

    scratchSessions[client] = nil
    pushState(client)
end)

addEventHandler("onPlayerQuit", root, function()
    local session = scratchSessions[source]
    if session and not session.claimed and (tonumber(session.payout) or 0) > 0 then
        giveMoney(source, session.payout, session.source or DEFAULT_MONEY_SOURCE, "scratch")
    end

    removePlayerFromAllBlackjackTables(source)

    for _, tableData in pairs(rouletteTables) do
        local key = getPlayerSerial(source)
        tableData.betsByPlayer[key] = nil
        tableData.playerNames[key] = nil
    end

    for _, tableData in pairs(crazyTimeTables) do
        local key = getPlayerSerial(source)
        tableData.betsByPlayer[key] = nil
        tableData.playerNames[key] = nil
        if tableData.bonusColorPicks then
            tableData.bonusColorPicks[key] = nil
        end
    end

    minesSessions[source] = nil
    scratchSessions[source] = nil
    syncedClients[source] = nil
    slotsCooldown[source] = nil

    local key = playerWorldKey[source]
    playerWorldKey[source] = nil
    if key then
        applyWorldKeyDelta(key, -1)
    end

    pushStateAll()
end)

addEventHandler("onResourceStart", resourceRoot, function()
    math.randomseed(getTickCount())
    initBlackjackTables()
    initRouletteTables()
    initCrazyTimeTables()
    setTimer(updateGames, 1000, 0)
    pcall(scanAndTagCasinoObjects)
    setTimer(refreshAllPlayerWorlds, 500, 1)
    setTimer(function()
        scanAndTagCasinoObjects()
        refreshAllPlayerWorlds()
    end, 5000, 1)
end)

addEventHandler("onElementDimensionChange", root, function()
    if getElementType(source) == "player" then
        syncPlayerWorld(source)
    end
end)

addEventHandler("onElementInteriorChange", root, function()
    if getElementType(source) == "player" then
        syncPlayerWorld(source)
    end
end)

addEventHandler("onResourceStart", root, function(startedResource)
    if not USE_TARGET then
        return
    end
    if startedResource and getResourceName(startedResource) == "cr_target" then
        setTimer(scanAndTagCasinoObjects, 1000, 1)
    elseif startedResource and getResourceName(startedResource) == "mapas" then
        configuredObjects = {}
        destroyAllMirrors()
        playerWorldKey = {}
        setTimer(function()
            scanAndTagCasinoObjects()
            refreshAllPlayerWorlds()
        end, 1500, 1)
    end
end)

addEventHandler("onElementDestroy", root, function()
    if getElementType(source) == "object" then
        configuredObjects[source] = nil
        untrackCasinoObject(source)
    end
end)

addEventHandler("onElementCreate", root, function()
    if getElementType(source) ~= "object" then
        return
    end

    local base = tonumber(getElementModel(source)) or 0
    if CASINO_MODELS[base] then
        tagCasinoObject(source)
        return
    end

    if exports.newmodels_red then
        local ok, custom = pcall(function()
            return exports.newmodels_red:getElementCustomModel(source)
        end)
        if ok and CASINO_MODELS[tonumber(custom)] then
            tagCasinoObject(source)
        end
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    configuredObjects = {}
    casinoObjects = {}
    destroyAllMirrors()
    playerWorldKey = {}
end)

addCommandHandler("casinostate", function(player)
    if player and isElement(player) and not hasObjectPermissionTo(player, "command.kick", false) then
        return
    end

    pushStateAll()
end)
