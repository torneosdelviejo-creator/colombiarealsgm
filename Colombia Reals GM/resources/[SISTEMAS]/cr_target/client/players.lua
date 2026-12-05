--[[ cr_target — interacciones con jugadores ]]

TargetPlayers = TargetPlayers or {}

local roleState = {
    medicDuty = false,
    mechanicDuty = false,
    canInvite = false,
    lastSyncTick = 0,
}

local kidnapPermSyncTick = 0

local function requestKidnapPermSync(force)
    local now = getTickCount()
    if not force and (now - kidnapPermSyncTick) < 1200 then
        return
    end
    local res = getResourceFromName("crp_tomarehen")
    if not (res and getResourceState(res) == "running") then
        return
    end
    kidnapPermSyncTick = now
    triggerServerEvent("crp_tomarehen:requestPermission", getResourceRootElement(res))
end

local function requestRoleStateSync(force)
    local now = getTickCount()
    if not force and (now - roleState.lastSyncTick) < 1200 then
        return
    end
    roleState.lastSyncTick = now
    triggerServerEvent("crp_target:requestRoleState", localPlayer)
end

addEvent("crp_target:roleState", true)
addEventHandler("crp_target:roleState", root, function(medicDuty, mechanicDuty, canInvite)
    if source ~= localPlayer then
        return
    end
    roleState.medicDuty = medicDuty == true
    roleState.mechanicDuty = mechanicDuty == true
    roleState.canInvite = canInvite == true
end)

local function isBlockedUi()
    return getElementData(localPlayer, "crp_inventory:visible")
        or getElementData(localPlayer, "login:visible")
        or getElementData(localPlayer, "selector:visible")
        or getElementData(localPlayer, "accesorios:configOpen")
        or getElementData(localPlayer, "paintball:uiOpen")
end

local function isValidPlayerTarget(element)
    if not isElement(element) then
        return false
    end
    local elementType = getElementType(element)
    if elementType == "player" and element ~= localPlayer then
        return true
    end
    if elementType == "ped" and getElementData(element, "bot.fakePlayer") == true then
        return true
    end
    return false
end

local function isTargetDowned(target)
    if not isElement(target) then
        return false
    end
    if getElementData(target, "muerto") == true then
        return true
    end
    if isPedDead(target) then
        return true
    end
    local block, anim = getPedAnimation(target)
    if block == "crack" and (anim == "crckdeth2" or anim == "crckidle2") then
        return true
    end
    return false
end

local function canShowCargar(target)
    if getElementData(localPlayer, "panelInteractivo:isCarrying") == true then
        return false
    end
    return isTargetDowned(target)
end

local function canShowSoltar()
    return getElementData(localPlayer, "panelInteractivo:isCarrying") == true
end

local function canShowReanimar(target)
    if not isTargetDowned(target) then
        return false
    end
    if getElementData(target, "desmayoPorHambre") == true then
        return false
    end
    return roleState.medicDuty
end

local function canShowSuero(target)
    if not isElement(target) then
        return false
    end
    if getElementData(target, "desmayoPorHambre") ~= true then
        return false
    end
    return roleState.medicDuty
end

local function canShowCurar(target)
    if not isElement(target) then
        return false
    end
    if not roleState.medicDuty then
        return false
    end
    if isTargetDowned(target) then
        return false
    end
    local health = tonumber(getElementHealth(target)) or 100
    if health >= 100 then
        return false
    end
    if health < 1 or isPedDead(target) then
        return false
    end
    return true
end

local function canShowFacturar(target)
    if not isElement(target) or getElementType(target) ~= "player" then
        return false
    end
    if target == localPlayer then
        return false
    end
    return roleState.mechanicDuty
end

local function canShowMontarme(target)
    if not isElement(target) or getElementType(target) ~= "player" then
        return false
    end
    if target == localPlayer then
        return false
    end
    if getElementData(localPlayer, "panelInteractivo:isMounted") == true then
        return false
    end
    if getElementData(localPlayer, "panelInteractivo:hasRider") == true then
        return false
    end
    if getElementData(localPlayer, "panelInteractivo:isCarrying") == true then
        return false
    end
    if getElementData(target, "panelInteractivo:hasRider") == true then
        return false
    end
    if getElementData(target, "panelInteractivo:isMounted") == true then
        return false
    end
    if isTargetDowned(target) or isTargetDowned(localPlayer) then
        return false
    end
    if isPedInVehicle(localPlayer) or isPedInVehicle(target) then
        return false
    end
    return true
end

local function alreadyKnows(target)
    local id = tonumber(getElementData(target, "characterID"))
    if not id then
        return false
    end
    local known = getElementData(localPlayer, "crp_known")
    if type(known) ~= "table" then
        return false
    end
    return known[id] == true or known[tostring(id)] == true
end

local function canShowConocer(target)
    if not isElement(target) or getElementType(target) ~= "player" or target == localPlayer then
        return false
    end
    if alreadyKnows(target) then
        return false
    end
    return true
end

local function canShowBajarme()
    return getElementData(localPlayer, "panelInteractivo:isMounted") == true
end

local function optionVisible(optionId, target, profileId)
    if profileId == "jugador_ped" then
        if optionId == "invitacion" or optionId == "facturar" or optionId == "montarme" or optionId == "bajarme" then
            return false
        end
    end

    if optionId == "conocer" then
        return canShowConocer(target)
    elseif optionId == "cargar" then
        return canShowCargar(target)
    elseif optionId == "soltar" then
        return canShowSoltar()
    elseif optionId == "montarme" then
        return canShowMontarme(target)
    elseif optionId == "bajarme" then
        return canShowBajarme()
    elseif optionId == "reanimar" then
        return canShowReanimar(target)
    elseif optionId == "suero" then
        return canShowSuero(target)
    elseif optionId == "curar" then
        return canShowCurar(target)
    elseif optionId == "facturar" then
        return canShowFacturar(target)
    elseif optionId == "cachear" then
        if not isElement(target) or getElementType(target) ~= "player" then
            return false
        end
        if getElementData(localPlayer, "account:gmduty") == true then
            return true
        end
        if getElementData(target, "muerto") == true or isPedDead(target) then
            return true
        end
        return getElementData(target, "apontar") == true
    elseif optionId == "invitacion" then
        return isElement(target) and getElementType(target) == "player" and roleState.canInvite
    elseif optionId == "tomar_rehen" then
        local res = getResourceFromName("crp_tomarehen")
        if not (res and getResourceState(res) == "running") then
            return false
        end
        if not exports.crp_tomarehen or not exports.crp_tomarehen.canTargetKidnap then
            return false
        end
        return exports.crp_tomarehen:canTargetKidnap(target) == true
    end

    return isElement(target) and (getElementType(target) == "player" or getElementData(target, "bot.fakePlayer") == true)
end

function TargetPlayers.isPlayerProfile(profileId)
    return profileId == "jugador" or profileId == "jugador_ped"
end

function TargetPlayers.canTargetPlayers()
    if isBlockedUi() then
        return false
    end
    if isPedDead(localPlayer) then
        return false
    end
    if isPedInVehicle(localPlayer) then
        return false
    end
    if isChatBoxInputActive() or isConsoleActive() or isMainMenuActive() then
        return false
    end
    return true
end

function TargetPlayers.resolveProfile(element)
    if not TargetPlayers.canTargetPlayers() then
        return nil
    end
    if not isValidPlayerTarget(element) then
        return nil
    end
    if getElementType(element) == "ped" then
        return "jugador_ped"
    end
    return "jugador"
end

function TargetPlayers.getTargetName(target)
    if not isElement(target) then
        return ""
    end
    if getElementType(target) == "player" then
        return getPlayerName(target):gsub("_", " ")
    end
    if getElementType(target) == "ped" and getElementData(target, "bot.fakePlayer") == true then
        return tostring(getElementData(target, "name") or "Bot Pruebas"):gsub("_", " ")
    end
    return ""
end

function TargetPlayers.filterOptions(profileId, target, options)
    requestRoleStateSync(false)
    requestKidnapPermSync(false)
    local filtered = {}
    for _, opt in ipairs(options or {}) do
        if opt.id == "cerrar" or optionVisible(opt.id, target, profileId) then
            filtered[#filtered + 1] = opt
        end
    end
    return filtered
end

function TargetPlayers.hasInteractableOptions(profileId, target)
    local def = Config and Config.Targets and Config.Targets[profileId]
    if not def then
        return false
    end
    requestKidnapPermSync(false)
    return #TargetPlayers.filterOptions(profileId, target, def.options or {}) > 1
end

function TargetPlayers.menuTitle(target)
    local code = tostring(getElementData(target, "idUnico") or "")
    if code:match("^[A-Za-z][A-Za-z][A-Za-z]$") then
        code = code:upper()
    else
        code = ""
    end
    local staff = getElementData(localPlayer, "account:gmduty") == true
    if staff then
        local name = TargetPlayers.getTargetName(target)
        if code ~= "" then
            return "[#" .. code .. "] " .. name
        end
        return name
    end
    if code ~= "" then
        local tag = "[#" .. code .. "]"
        if getElementData(target, "mascara") then
            return tag
        end
        if alreadyKnows(target) then
            return TargetPlayers.getTargetName(target)
        end
        return tag
    end
    return "JUGADOR"
end

function TargetPlayers.prepareMenu(profileId, target)
    requestRoleStateSync(true)
    requestKidnapPermSync(true)
    return TargetPlayers.menuTitle(target)
end

function TargetPlayers.runAction(optionId, target)
    if not isElement(target) then
        return false
    end

    if optionId == "conocer" then
        triggerServerEvent("crp_target:conocerRequest", localPlayer, target)
        return true
    end

    if optionId == "invitacion" then
        triggerServerEvent("crp_target:requestInviteOptions", localPlayer, target)
        return true
    end

    if optionId == "dni" or optionId == "licencias" or optionId == "esposar"
        or optionId == "curar" or optionId == "facturar" or optionId == "cachear"
        or optionId == "cargar" or optionId == "soltar" or optionId == "suero" then
        triggerServerEvent("crp_target:playerAction", localPlayer, optionId, target)
        return true
    end

    if optionId == "montarme" then
        triggerServerEvent("panelInteractivo:requestMontarme", resourceRoot, target)
        return true
    elseif optionId == "bajarme" then
        triggerServerEvent("panelInteractivo:requestBajarme", resourceRoot)
        return true
    elseif optionId == "reanimar" then
        triggerServerEvent("panelInteractivo:requestReanimar", resourceRoot, target)
        return true
    elseif optionId == "tomar_rehen" then
        local res = getResourceFromName("crp_tomarehen")
        if res and getResourceState(res) == "running" and exports.crp_tomarehen and exports.crp_tomarehen.runTargetKidnap then
            return exports.crp_tomarehen:runTargetKidnap(target)
        end
        return false
    end

    return false
end

local cacheoPlantOn = false

local function applyCacheoPlant()
    if not isElement(localPlayer) then
        return
    end
    setPedAnimation(localPlayer, "BOMBER", "BOM_Plant", -1, true, false, false, false)
end

local function keepCacheoPlant()
    if getElementData(localPlayer, "crp_cacheo:plant") ~= true then
        return
    end
    local _, anim = getPedAnimation(localPlayer)
    if string.lower(tostring(anim or "")) ~= "bom_plant" then
        applyCacheoPlant()
    end
end

local function syncCacheoPlant()
    local want = getElementData(localPlayer, "crp_cacheo:plant") == true
    if want then
        applyCacheoPlant()
        if not cacheoPlantOn then
            cacheoPlantOn = true
            addEventHandler("onClientPreRender", root, keepCacheoPlant, false, "low-999")
        end
        return
    end
    if cacheoPlantOn then
        cacheoPlantOn = false
        removeEventHandler("onClientPreRender", root, keepCacheoPlant)
    end
end

addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
    if dataName ~= "crp_cacheo:plant" and dataName ~= "crp_inventory:visible" then
        return
    end
    setTimer(syncCacheoPlant, 0, 1)
end)
