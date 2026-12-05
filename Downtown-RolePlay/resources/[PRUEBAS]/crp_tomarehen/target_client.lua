local holdingHostage = false
local permissionAllowed = false

addEvent("crp_tomarehen:permissionSync", true)
addEventHandler("crp_tomarehen:permissionSync", resourceRoot, function(allowed)
    permissionAllowed = allowed == true
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    triggerServerEvent("crp_tomarehen:requestPermission", resourceRoot)
end)

addEventHandler("onClientElementDataChange", localPlayer, function(key, _, newValue)
    if key == "crp_tomarehen:allowed" then
        permissionAllowed = newValue == true
    end
end)

local function hasWeaponOut()
    local pedWeapon = getPedWeapon(localPlayer)
    local armaEquipada = getElementData(localPlayer, "Arma-Equipada")
    return pedWeapon ~= 0 or (armaEquipada and armaEquipada ~= false)
end

local function isValidKidnapTarget(target)
    if not isElement(target) or getElementType(target) ~= "player" then
        return false
    end
    if target == localPlayer then
        return false
    end
    if isPedDead(localPlayer) or isPedDead(target) then
        return false
    end
    if getElementData(target, "muerto") == true then
        return false
    end
    return true
end

function canTargetKidnap(target)
    if not permissionAllowed and getElementData(localPlayer, "crp_tomarehen:allowed") ~= true then
        return false
    end
    if holdingHostage or not hasWeaponOut() then
        return false
    end
    return isValidKidnapTarget(target)
end

function runTargetKidnap(target)
    if not canTargetKidnap(target) then
        return false
    end
    triggerServerEvent("crp_tomarehen:tryKidnap", resourceRoot, target)
    return true
end

addEventHandler("kidnap:start", root, function(kidnapper)
    if kidnapper == localPlayer then
        holdingHostage = true
    end
end)

addEventHandler("kidnap:stopClient", root, function(kidnapper)
    if kidnapper == localPlayer then
        holdingHostage = false
    end
end)
