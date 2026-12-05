local C = RoboFabricaConfig
local CRATE = C.crate
local CARRY_KEY = "crp_robo_fabrica:caja"
local PROFILE_ID = "caja_armas"
local DROP_PROFILE_ID = "descarga_cajas"

local carriers = {}
local carrierCount = 0
local bonesOn = false
local BLOCKED = { "sprint", "jump", "crouch", "fire", "aim_weapon", "enter_exit", "enter_passenger" }

local function isCarrier(ped)
    return isElement(ped) and getElementData(ped, CARRY_KEY) == true
end

local function setCarryControls(enabled)
    for i = 1, #BLOCKED do
        toggleControl(BLOCKED[i], enabled)
    end
end

local function streamedCarrier()
    for ped in pairs(carriers) do
        if isElement(ped) and isElementStreamedIn(ped) and isCarrier(ped) then
            return true
        end
    end
    return false
end

local function applyBones()
    local bones = CRATE.bones
    if type(bones) ~= "table" then
        return
    end
    local any = false
    for ped in pairs(carriers) do
        if not isElement(ped) or not isCarrier(ped) then
            carriers[ped] = nil
            carrierCount = math.max(0, carrierCount - 1)
        elseif isElementStreamedIn(ped) then
            any = true
            for bone, rot in pairs(bones) do
                setElementBoneRotation(ped, bone, rot[1], rot[2], rot[3])
            end
            updateElementRpHAnim(ped)
        end
    end
    if isCarrier(localPlayer) then
        setPedControlState(localPlayer, "sprint", false)
        setPedControlState(localPlayer, "jump", false)
    end
    if not any and bonesOn then
        removeEventHandler("onClientPedsProcessed", root, applyBones)
        bonesOn = false
    end
end

local function syncBones()
    if streamedCarrier() and not bonesOn then
        addEventHandler("onClientPedsProcessed", root, applyBones, false, "low-5")
        bonesOn = true
    elseif not streamedCarrier() and bonesOn then
        removeEventHandler("onClientPedsProcessed", root, applyBones)
        bonesOn = false
    end
end

local function track(ped, on)
    if not isElement(ped) or getElementType(ped) ~= "player" then
        return
    end
    if on and not carriers[ped] then
        carriers[ped] = true
        carrierCount = carrierCount + 1
    elseif not on and carriers[ped] then
        carriers[ped] = nil
        carrierCount = math.max(0, carrierCount - 1)
    end
    syncBones()
end

local function registerProfile()
    local res = getResourceFromName("cr_target")
    if not res or getResourceState(res) ~= "running" or not exports.cr_target or not exports.cr_target.registerTargetProfile then
        return
    end
    exports.cr_target:registerTargetProfile(PROFILE_ID, {
        label = "Caja de armas",
        subtitle = "Recoge la caja para cargarla",
        headerIcon = "icon_info",
        maxDistance = tonumber(CRATE.takeDistance) or 4,
        options = {
            {
                id = "tomar_caja",
                label = "Tomar caja de armas",
                description = "La cargas con las dos manos. No puedes correr.",
                icon = "icon_chevron",
                clientEvent = "crp_robo_fabrica:takeCrate",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menú",
                icon = "icon_close_action",
                danger = true,
            },
        },
    })
    local DROP = C.drop or {}
    exports.cr_target:registerTargetProfile(DROP_PROFILE_ID, {
        label = "Descarga",
        subtitle = "Entrega las cajas de la Huntley",
        headerIcon = "icon_info",
        maxDistance = tonumber(DROP.takeDistance) or 4,
        options = {
            {
                id = "descargar_cajas",
                label = "Bajar caja de armas",
                description = "Deja aquí la caja que traes caminando desde la Huntley.",
                icon = "icon_chevron",
                clientEvent = "crp_robo_fabrica:dropCrates",
            },
            {
                id = "cerrar",
                label = "Cerrar",
                description = "Cerrar este menú",
                icon = "icon_close_action",
                danger = true,
            },
        },
    })
end

addEvent("crp_robo_fabrica:takeCrate", true)
addEventHandler("crp_robo_fabrica:takeCrate", root, function(element)
    if not isElement(element) then
        return
    end
    triggerServerEvent("crp_robo_fabrica:takeCrate", resourceRoot, element)
end)

addEvent("crp_robo_fabrica:dropCrates", true)
addEventHandler("crp_robo_fabrica:dropCrates", root, function(element)
    if not isElement(element) then
        return
    end
    triggerServerEvent("crp_robo_fabrica:dropCrates", resourceRoot, element)
end)

addEventHandler("onClientKey", root, function(button, press)
    if not press or not isCarrier(localPlayer) then
        return
    end
    if isChatBoxInputActive() or isConsoleActive() or isMTAWindowFocused() == false then
        return
    end
    if button == "space" then
        cancelEvent()
        setCarryControls(false)
        setPedControlState(localPlayer, "sprint", false)
        setPedControlState(localPlayer, "jump", false)
        setTimer(function()
            if isCarrier(localPlayer) then
                setCarryControls(false)
            end
        end, 50, 1)
    end
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "player" and isCarrier(source) then
        track(source, true)
    elseif carriers[source] then
        syncBones()
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and isCarrier(localPlayer) then
        cancelEvent()
    end
end)

addEventHandler("onClientElementDataChange", root, function(key, _, value)
    if key ~= CARRY_KEY or getElementType(source) ~= "player" then
        return
    end
    local on = value == true
    track(source, on)
    if source == localPlayer then
        setCarryControls(not on)
        if on then
            setPedControlState(localPlayer, "sprint", false)
            setPedControlState(localPlayer, "jump", false)
        end
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    registerProfile()
    for _, player in ipairs(getElementsByType("player")) do
        if isCarrier(player) then
            track(player, true)
        end
    end
    if isCarrier(localPlayer) then
        setCarryControls(false)
    end
end)

addEventHandler("onClientResourceStart", root, function(started)
    if getResourceName(started) == "cr_target" then
        registerProfile()
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if bonesOn then
        removeEventHandler("onClientPedsProcessed", root, applyBones)
        bonesOn = false
    end
    setCarryControls(true)
end)
