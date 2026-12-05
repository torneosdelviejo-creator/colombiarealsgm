--[[ crp_casino — perfiles cr_target (registro único, sin escaneos pesados) ]]

local TARGET_EVENT = "crp_casino:targetOpen"
local OBJECT_ACTIVATION = (CasinoConfig.interaction and CasinoConfig.interaction.objectActivation) or {}
local USE_TARGET = (CasinoConfig.interaction and CasinoConfig.interaction.useTarget) == true
local SHARED_MODEL_2325 = 2325
local profilesRegistered = false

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

local function buildPickModels()
    local set = {}
    for _, rule in pairs(OBJECT_ACTIVATION) do
        for _, modelId in ipairs(getRuleModels(rule)) do
            set[modelId] = true
        end
    end
    return set
end

local CASINO_PICK_MODELS = buildPickModels()

local function objectMatchesCasinoPickModel(obj)
    if not isElement(obj) then
        return false
    end
    local base = tonumber(getElementModel(obj)) or 0
    if CASINO_PICK_MODELS[base] then
        return true
    end
    if exports.newmodels_red then
        local ok, custom = pcall(function()
            return exports.newmodels_red:getElementCustomModel(obj)
        end)
        if ok and CASINO_PICK_MODELS[tonumber(custom)] then
            return true
        end
    end
    return false
end

function getCasinoPickCandidates()
    if not USE_TARGET then
        return {}
    end

    if not isElement(localPlayer) then
        return {}
    end

    local px, py, pz = getElementPosition(localPlayer)
    local range = 12
    local playerInterior = getElementInterior(localPlayer)
    local playerDimension = getElementDimension(localPlayer)
    local out = {}
    local seen = {}

    local function add(obj)
        if isElement(obj) and not seen[obj] and objectMatchesCasinoPickModel(obj) then
            seen[obj] = true
            out[#out + 1] = obj
        end
    end

    local function scan(interior, dimension)
        for _, obj in ipairs(getElementsWithinRange(px, py, pz, range, "object", interior, dimension)) do
            add(obj)
        end
    end

    scan(playerInterior, playerDimension)
    if playerInterior > 0 and playerDimension > 0 then
        scan(playerInterior, 0)
    end

    return out
end

local function closeOption()
    return {
        id = "cerrar",
        label = "Cerrar",
        description = "Cerrar este menú",
        icon = "icon_close_action",
        danger = true,
    }
end

local function playOption(id, label, description)
    return {
        id = id or "jugar",
        label = label or "Jugar",
        description = description or "Abrir el casino",
        icon = "jugador",
        clientEvent = TARGET_EVENT,
    }
end

local function buildProfile(label, subtitle, desc, modelId)
    local def = {
        label = label,
        subtitle = subtitle,
        headerIcon = "jugador",
        maxDistance = 4.0,
        options = {
            playOption("jugar", "Jugar", desc),
            closeOption(),
        },
    }
    if modelId then
        def.parentModelId = modelId
    end
    return def
end

local CASINO_TARGET_PROFILES = {
    casino_blackjack = buildProfile("Blackjack", "Mesa de cartas", "Sentarse en la mesa", 2188),
    casino_roulette = buildProfile("Ruleta", "Mesa de ruleta", "Apostar en la ruleta", 1978),
    casino_crazytime = buildProfile("Crazy Time", "Rueda de la suerte", "Apostar en Crazy Time", 1895),
    casino_duo_2325 = {
        label = "Minijuegos",
        subtitle = "Mines / Rasca y Gana",
        headerIcon = "jugador",
        parentModelId = SHARED_MODEL_2325,
        maxDistance = 4.0,
        options = {
            playOption("jugar_mines", "Mines", "Abrir minijuego Mines"),
            playOption("jugar_scratch", "Rasca y Gana", "Comprar un cartón"),
            closeOption(),
        },
    },
}

do
    local slotModels = getRuleModels(OBJECT_ACTIVATION.slots)
    if #slotModels == 0 then
        slotModels = { 2785 }
    end
    for index, modelId in ipairs(slotModels) do
        local profileId = index == 1 and "casino_slots" or ("casino_slots_" .. tostring(modelId))
        CASINO_TARGET_PROFILES[profileId] = buildProfile(
            "Slots",
            "Maquina tragamonedas",
            "Abrir maquina de slots",
            modelId
        )
    end
end

function isCasinoTargetEnabled()
    return USE_TARGET
end

function registerCasinoTargetProfiles()
    if profilesRegistered then
        return true
    end

    local targetRes = getResourceFromName("cr_target")
    if not targetRes or getResourceState(targetRes) ~= "running" then
        return false
    end
    if not exports.cr_target or not exports.cr_target.registerTargetProfile then
        return false
    end

    for profileId, def in pairs(CASINO_TARGET_PROFILES) do
        exports.cr_target:registerTargetProfile(profileId, def)
    end

    profilesRegistered = true
    return true
end

local function tryRegisterProfiles()
    if registerCasinoTargetProfiles() then
        return
    end
    setTimer(function()
        registerCasinoTargetProfiles()
    end, 1000, 1)
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    if USE_TARGET then
        tryRegisterProfiles()
    end
end)

addEventHandler("onResourceStart", root, function(startedResource)
    if not USE_TARGET then
        return
    end
    if startedResource and getResourceName(startedResource) == "cr_target" then
        profilesRegistered = false
        tryRegisterProfiles()
    end
end)
