local playSound3D = function(path, ...)
    if type(path) == "string" then path = PoliFile(path) end
    return _G.playSound3D(path, ...)
end

function sonidoEject(sound, x, y, z)
    playSound3D(sound .. ".mp3", x, y, z)
end
addEvent("ejecutarSonidoPolicia", true)
addEventHandler("ejecutarSonidoPolicia", localPlayer, sonidoEject)

local function isLocalCuffed()
    return getElementData(localPlayer, "esposado") or getElementData(localPlayer, "player.Cuffed")
end

local function enforceLocalCuffControls()
    if not isLocalCuffed() then
        return
    end
    toggleControl("sprint", false)
    toggleControl("fire", false)
    toggleControl("jump", false)
    toggleControl("action", false)
    toggleControl("aim_weapon", false)
    toggleControl("next_weapon", false)
    toggleControl("previous_weapon", false)
    toggleControl("accelerate", false)
    toggleControl("brake_reverse", false)
    -- Con escolta: sin WASD. Si el oficial cae (cuffCanWalk), puede irse esposado
    if not getElementData(localPlayer, "cuffCanWalk") then
        toggleControl("forwards", false)
        toggleControl("backwards", false)
        toggleControl("left", false)
        toggleControl("right", false)
        toggleControl("walk", false)
    else
        toggleControl("forwards", true)
        toggleControl("backwards", true)
        toggleControl("left", true)
        toggleControl("right", true)
        toggleControl("walk", true)
    end
    if getPedWeaponSlot(localPlayer) ~= 0 then
        setPedWeaponSlot(localPlayer, 0)
    end
end

function moverBones()
    for i, player in pairs(getElementsByType("player")) do
        local object = getElementData(player, "esposado")
        if object then
            -- Left
            setElementBoneRotation(player, 32, 26.57374382019, 61.337575733622, 59.206573486328)
            setElementBoneRotation(player, 33, 27.843754291534, 15.3639249801636, 46.40625) -- y = 8.3639249801636
            setElementBoneRotation(player, 34, -81.018516340527, 342.87482380867, 326.11833715439)
            -- Right
            setElementBoneRotation(player, 22, 338.839179039, 53.49357098341, 298.45233917236)
            setElementBoneRotation(player, 23, 307.68748283386, 22.110015869141, 313.59375) -- y = 5.110015869141
            setElementBoneRotation(player, 24, 96.047592163086, 357.88313293457, 56.739406585693)
            updateElementRpHAnim(player)
        end
    end
    -- Otros scripts (items, recoil, zonas) pueden reactivar fire; mantener bloqueo mientras hay esposas
    enforceLocalCuffControls()
end
addEventHandler("onClientPedsProcessed", root, moverBones)

addEventHandler("onClientPlayerWeaponSwitch", localPlayer, function()
    if isLocalCuffed() or getElementData(localPlayer, "tazed") then
        setPedWeaponSlot(localPlayer, 0)
        toggleControl("fire", false)
        toggleControl("aim_weapon", false)
        toggleControl("next_weapon", false)
        toggleControl("previous_weapon", false)
    end
end)

addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
    if dataName == "esposado" or dataName == "player.Cuffed" or dataName == "cuffCanWalk" then
        enforceLocalCuffControls()
    end
end)

addEvent("onCacheRequest", true)
addEventHandler("onCacheRequest", localPlayer,
    function(cacheador)
        exports["crp_notify"]:AddDefault("info", "Cacheo", "El jugador "..getPlayerName(cacheador)..", quiere cachearte. /aceptarcacheo o /rechazarcacheo")
    end
)

addCommandHandler("aceptarcacheo", function()
    triggerServerEvent("onAcceptCacheRequest", localPlayer)
end)

addCommandHandler("rechazarcacheo", function()
    triggerServerEvent("onRejectCacheRequest", localPlayer)
end)

-- Blips de refuerzos (radar nativo + maximap)
local refBlips = {} -- id -> blip element

addEvent("policia:setRefBlip", true)
addEventHandler("policia:setRefBlip", root, function(targetPlayer, enable, kind)
    if source ~= localPlayer then return end
    if not isElement(targetPlayer) or getElementType(targetPlayer) ~= "player" then return end
    kind = tostring(kind or "ref")
    local id = kind .. "_" .. getPlayerName(targetPlayer)

    if enable then
        if isElement(refBlips[id]) then destroyElement(refBlips[id]) end
        refBlips[id] = createBlipAttachedTo(targetPlayer, 0, 2, 255, 200, 0, 255)
    else
        if isElement(refBlips[id]) then
            destroyElement(refBlips[id])
        end
        refBlips[id] = nil
    end
end)
