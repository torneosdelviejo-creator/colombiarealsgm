--[[

    --» sᴄʀɪᴘᴛ ғᴇɪᴛᴏ ᴘᴏʀ » Pedrooooo#1554

--]]



for block, table in pairs(config.Animations) do 
    for i, v in ipairs(table) do addCommandHandler(v[2], 
        function(player)
            setAnim(player, v[1], v[3], block, v[4])
        end)  
    end 
end

vips = {
    'Maça',
    'Banana',
    'Goiaba',
    'Goiabão',
    'Patrocinador';
}

function getPlayerVIP (element)
    if not isElement(element) or getElementType(element) ~= 'player' then
        return false
    end
    local acc = getPlayerAccount(element)
    if not acc or isGuestAccount(acc) then
        return false
    end
    local accName = getAccountName(acc)
    if not accName then
        return false
    end
    for i, v in ipairs(vips) do
        local grp = aclGetGroup(v)
        if grp and isObjectInACLGroup('user.' .. accName, grp) then
            return true
        end
    end
    return false
end

local proposal, proposalData = {}, {}

local animAnchors = {}
local animAnchorCount = 0
local enforceTimer = nil
local ANIM_MOVE_CONTROLS = { "forwards", "backwards", "left", "right", "walk", "sprint" }
local ANCHOR_ENFORCE_MS = 500

local function getAnimPhysicsCfg()
    return (config and config.animPhysics) or {}
end

local enforceAnimAnchors

local function stopEnforceTimer()
    if isTimer(enforceTimer) then
        killTimer(enforceTimer)
    end
    enforceTimer = nil
end

local function startEnforceTimer()
    if isTimer(enforceTimer) then
        return
    end
    enforceTimer = setTimer(function()
        enforceAnimAnchors()
    end, ANCHOR_ENFORCE_MS, 0)
end

local function lockAnimPosition(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    local cfg = getAnimPhysicsCfg()
    if cfg.freezePosition == false then
        return
    end
    local x, y, z = getElementPosition(player)
    if not animAnchors[player] then
        animAnchorCount = animAnchorCount + 1
    end
    animAnchors[player] = { x = x, y = y, z = z }
    -- Sin sincronizar: el ancla no debe viajar a todo el servidor.
    setElementData(player, "crp_anim:locked", true, false)
    setElementData(player, "crp_anim:anchor", { x, y, z }, false)
    if not isPedInVehicle(player) then
        setElementFrozen(player, true)
    end
    if cfg.disableMoveControls ~= false then
        for i = 1, #ANIM_MOVE_CONTROLS do
            toggleControl(player, ANIM_MOVE_CONTROLS[i], false)
        end
    end
    triggerClientEvent(player, "crp_anim:syncAnchor", player, x, y, z)
end

local function isPlayerUnconscious(player)
    if not isElement(player) then
        return true
    end
    return getElementData(player, "muerto") == true or isPedDead(player)
end

local function unlockAnimPosition(player)
    if not isElement(player) then
        if animAnchors[player] then
            animAnchors[player] = nil
            animAnchorCount = math.max(0, animAnchorCount - 1)
        end
        if animAnchorCount == 0 then
            stopEnforceTimer()
        end
        return
    end
    if animAnchors[player] then
        animAnchors[player] = nil
        animAnchorCount = math.max(0, animAnchorCount - 1)
    end
    removeElementData(player, "crp_anim:locked")
    removeElementData(player, "crp_anim:anchor")
    if not isPedInVehicle(player) then
        setElementFrozen(player, false)
    end
    -- No reactivar salto/movimiento si está inconsciente (lo gestiona medico).
    if not isPlayerUnconscious(player) then
        local cfg = getAnimPhysicsCfg()
        if cfg.disableMoveControls ~= false then
            for i = 1, #ANIM_MOVE_CONTROLS do
                toggleControl(player, ANIM_MOVE_CONTROLS[i], true)
            end
        end
    end
    triggerClientEvent(player, "crp_anim:syncAnchorClear", player)
    if animAnchorCount == 0 then
        stopEnforceTimer()
    end
end

enforceAnimAnchors = function()
    local cfg = getAnimPhysicsCfg()
    if cfg.freezePosition == false or animAnchorCount == 0 then
        stopEnforceTimer()
        return
    end
    local maxDrift = tonumber(cfg.maxDrift) or 0.06
    for player, anchor in pairs(animAnchors) do
        if not isElement(player) then
            animAnchors[player] = nil
            animAnchorCount = math.max(0, animAnchorCount - 1)
        elseif isPedInVehicle(player) then
            unlockAnimPosition(player)
        elseif getElementData(player, "crp_anim:locked") ~= true then
            unlockAnimPosition(player)
        else
            -- Congelado al iniciar. No reenviar la posición en bucle.
        end
    end
    if animAnchorCount == 0 then
        stopEnforceTimer()
    end
end

local function clearCouplePartnerData(player)
    if not isElement(player) then
        return
    end
    local partnerId = getElementData(player, "crp_anim:couplePartner")
    removeElementData(player, "crp_anim:couplePartner")
    removeElementData(player, "crp_anim:coupleSync")
    removeElementData(player, "crp_anim:coupleAnim")
    if partnerId then
        local partner = getPlayerFromID(partnerId)
        if isElement(partner) and partner ~= player then
            removeElementData(partner, "crp_anim:couplePartner")
            removeElementData(partner, "crp_anim:coupleSync")
            removeElementData(partner, "crp_anim:coupleAnim")
        end
    end
end

local function placeCoupleForDance(malePlayer, femalePlayer, distance)
    local x1, y1, z1 = getElementPosition(malePlayer)
    local x2, y2, z2 = getElementPosition(femalePlayer)
    local mx = (x1 + x2) / 2
    local my = (y1 + y2) / 2
    local mz = (z1 + z2) / 2
    local dx, dy = x2 - x1, y2 - y1
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 0.01 then
        dx, dy = 0, 1
        len = 1
    end
    dx, dy = dx / len, dy / len
    local half = (tonumber(distance) or 1.05) / 2
    local maleX = mx - dx * half
    local maleY = my - dy * half
    local femaleX = mx + dx * half
    local femaleY = my + dy * half
    setElementPosition(malePlayer, maleX, maleY, mz)
    setElementPosition(femalePlayer, femaleX, femaleY, mz)
    setPedRotation(malePlayer, -math.deg(math.atan2(femaleX - maleX, femaleY - maleY)))
    setPedRotation(femalePlayer, -math.deg(math.atan2(maleX - femaleX, maleY - femaleY)))
end

local function playersInAnimScope(player)
    local list = {}
    if not isElement(player) then
        return list
    end
    local dim = getElementDimension(player)
    local int = getElementInterior(player)
    for _, other in ipairs(getElementsByType("player")) do
        if getElementDimension(other) == dim and getElementInterior(other) == int then
            list[#list + 1] = other
        end
    end
    return list
end

local function triggerAnimSync(eventName, player, ...)
    local targets = playersInAnimScope(player)
    if #targets == 0 then
        return
    end
    triggerClientEvent(targets, eventName, root, ...)
end

local function playIfpCoupleOnPlayer(player, anim)
    lockAnimPosition(player)
    triggerAnimSync("Caio.onSetAnimation", player, player, anim)
end

local function linkCouplePartners(malePlayer, femalePlayer, syncTick, maleAnimName, femaleAnimName)
    local idM = getElementData(malePlayer, "ID")
    local idF = getElementData(femalePlayer, "ID")
    if idM then
        setElementData(malePlayer, "crp_anim:couplePartner", idF, true)
    end
    if idF then
        setElementData(femalePlayer, "crp_anim:couplePartner", idM, true)
    end
    setElementData(malePlayer, "crp_anim:coupleSync", syncTick, true)
    setElementData(femalePlayer, "crp_anim:coupleSync", syncTick, true)
    setElementData(malePlayer, "crp_anim:coupleAnim", maleAnimName, true)
    setElementData(femalePlayer, "crp_anim:coupleAnim", femaleAnimName, true)
end

local function startCoupleDance(inviter, receiver, coupleEntry)
    local c = coupleEntry.data
    if not c or not c.maleAnim or not c.femaleAnim then
        return false
    end
    local malePlayer = coupleEntry.role == "male" and inviter or receiver
    local femalePlayer = coupleEntry.role == "male" and receiver or inviter
    if not isElement(malePlayer) or not isElement(femalePlayer) then
        return false
    end
    placeCoupleForDance(malePlayer, femalePlayer, c.distance)
    local syncTick = getTickCount()
    local loopDuration = tonumber(c.loopDuration) or 2.0
    setTimer(function(mP, fP, maleAnim, femaleAnim, tick, duration)
        if not isElement(mP) or not isElement(fP) then
            return
        end
        playIfpCoupleOnPlayer(mP, maleAnim)
        playIfpCoupleOnPlayer(fP, femaleAnim)
        linkCouplePartners(mP, fP, tick, maleAnim[2], femaleAnim[2])
        triggerClientEvent(mP, "crp_anim:coupleDanceStart", resourceRoot, tick, maleAnim[2], duration)
        triggerClientEvent(fP, "crp_anim:coupleDanceStart", resourceRoot, tick, femaleAnim[2], duration)
        config.notify(mP, "Baile en pareja: rol masculino. Espacio para salir.", "info")
        config.notify(fP, "Baile en pareja: rol femenino. Espacio para salir.", "info")
    end, 50, 1, malePlayer, femalePlayer, c.maleAnim, c.femaleAnim, syncTick, loopDuration)
    return true
end

local function stopCoupleDanceForPlayer(player, stopPartner)
    if not isElement(player) then
        return
    end
    local partnerId = getElementData(player, "crp_anim:couplePartner")
    triggerClientEvent(player, "crp_anim:coupleDanceStop", player)
    clearCouplePartnerData(player)
    if stopPartner and partnerId then
        local partner = getPlayerFromID(partnerId)
        if isElement(partner) then
            unlockAnimPosition(partner)
            boneAnimation[partner] = nil
            setPedAnimation(partner, nil)
            triggerAnimSync("JOAO.stopAnimationsClient", partner, partner)
            triggerClientEvent(partner, "crp_anim:coupleDanceStop", partner)
            clearCouplePartnerData(partner)
            config.notify(partner, "Tu pareja de baile detuvo la animación.", "info")
        end
    end
end

local function clearDanceProposalClient(receiver)
    if isElement(receiver) then
        triggerClientEvent(receiver, "crp_anim:danceProposalEnd", receiver)
    end
end

addEvent('onPlayerInviteReceiverToDance', true)
addEventHandler('onPlayerInviteReceiverToDance', root, 
    function(player, danceCmd, danceName, targetID)



        if (client ~= player) then 



            return 



        end 



        local receiver = nil
        if targetID then
            receiver = getPlayerFromID(targetID)
        else
            receiver = getNearestElement(player, 'player', 5)
        end

        if (isElement(receiver)) then 

            

            local pos, pos2 = {getElementPosition(player)}, {getElementPosition(receiver)}

            if (getDistanceBetweenPoints3D(pos[1], pos[2], pos[3], pos2[1], pos2[2], pos2[3]) > 5) then  

                return config.notify(player, 'Estás demasiado lejos del jugador.', 'error')

            end

     

            if (isTimer(proposal[receiver])) then 

                return config.notify(player, 'Ese jugador ya tiene una invitación pendiente.', 'error')

            end 



            if receiver == player then
                return config.notify(player, 'No puedes invitarte a ti mismo.', 'error')
            end

            config.notify(player, 'Invitación enviada correctamente.', 'success')

            local coupleEntry = type(getCoupleDanceInfoByCmd) == "function" and getCoupleDanceInfoByCmd(danceCmd) or nil
            if coupleEntry then
                local partnerRole = coupleEntry.role == "male" and "femenino" or "masculino"
                local danceLabel = coupleEntry.data.name or "baile en pareja"
                config.notify(receiver, "Te invitan a " .. danceLabel .. " (rol " .. partnerRole .. "). [Y] aceptar / [N] rechazar.", "info")
            else
                config.notify(receiver, 'Invitación a bailar: pulsa [Y] para aceptar o [N] para rechazar.', 'info')
            end

            proposalData[receiver] = { danceCmd, player }

            triggerClientEvent(receiver, "crp_anim:danceProposalOffer", receiver, player)

            proposal[receiver] = setTimer(function(receiver)

                proposal[receiver] = nil
                proposalData[receiver] = nil

                if (isElement(receiver)) then

                    clearDanceProposalClient(receiver)

                end

            end, 15 * 1000, 1, receiver)

        else

            config.notify(player, 'No se encontró el jugador seleccionado o está fuera de rango.', 'error')

        end 

    end

)

addEvent("crp_anim:danceProposalResponse", true)
addEventHandler("crp_anim:danceProposalResponse", resourceRoot, function(accept)
    if not isElement(client) or getElementType(client) ~= "player" then
        return
    end
    local receiver = client
    if not isTimer(proposal[receiver]) or type(proposalData[receiver]) ~= "table" then
        return
    end
    local data = proposalData[receiver]
    local danceCmd = data[1]
    local inviter = data[2]
    killTimer(proposal[receiver])
    proposal[receiver] = nil
    proposalData[receiver] = nil
    clearDanceProposalClient(receiver)
    if accept == true then
        config.notify(receiver, "Invitación aceptada correctamente.", "success")
        if isElement(inviter) then
            config.notify(inviter, getPlayerName(receiver) .. " aceptó tu invitación.", "success")
        end
        if danceCmd and isElement(inviter) and isElement(receiver) then
            local coupleEntry = type(getCoupleDanceInfoByCmd) == "function" and getCoupleDanceInfoByCmd(danceCmd) or nil
            setTimer(function(cmd, p1, p2, couple)
                if not isElement(p1) or not isElement(p2) then
                    return
                end
                if couple and not startCoupleDance(p1, p2, couple) then
                    executeCommandHandler(cmd, p1)
                    executeCommandHandler(cmd, p2)
                elseif not couple then
                    executeCommandHandler(cmd, p1)
                    executeCommandHandler(cmd, p2)
                end
            end, 50, 1, danceCmd, inviter, receiver, coupleEntry)
        end
    else
        config.notify(receiver, "Has rechazado la invitación a bailar.", "info")
        if isElement(inviter) then
            config.notify(inviter, getPlayerName(receiver) .. " rechazó la invitación a bailar.", "info")
        end
    end
end)

function getPlayerFromID(id)

    for i, v in ipairs(getElementsByType('player')) do

        if not isGuestAccount(getPlayerAccount(v)) and getElementData(v, 'ID') == tonumber(id) then

            return v

        end

    end

    return false

end

modelObject = {} boneAnimation = {}

-- Qué recurso enganchó el objeto (solo ese debe hacer detach; nunca destruir el object sin detach antes).
local propObjectAttachMode = {}

-- Igual que anim-f2/server.lua: solo pAttach (matriz de hueso del ped, coherente con setElementBoneRotation).
-- Fallback: goiaba_bandoleiraattach → attachElements (sin hueso).

local function offsetTableHasSevenNumbers(offsetTbl)
    if type(offsetTbl) ~= "table" then
        return false
    end
    for i = 1, 7 do
        if tonumber(offsetTbl[i]) == nil and tonumber(offsetTbl[tostring(i)]) == nil then
            return false
        end
    end
    return true
end

-- Nunca usar unpack(offsetTbl) solo: tablas JSON suelen tener #tbl == 0 aunque existan claves 1..7.
local function readOffsetSeven(offsetTbl)
    if type(offsetTbl) ~= "table" then
        return nil
    end
    local b = tonumber(offsetTbl[1] or offsetTbl["1"])
    if b == nil then
        return nil
    end
    local ox = tonumber(offsetTbl[2] or offsetTbl["2"]) or 0
    local oy = tonumber(offsetTbl[3] or offsetTbl["3"]) or 0
    local oz = tonumber(offsetTbl[4] or offsetTbl["4"]) or 0
    local rx = tonumber(offsetTbl[5] or offsetTbl["5"]) or 0
    local ry = tonumber(offsetTbl[6] or offsetTbl["6"]) or 0
    local rz = tonumber(offsetTbl[7] or offsetTbl["7"]) or 0
    return b, ox, oy, oz, rx, ry, rz
end

-- Igual que anim-f2/server.lua: solo recurso `pAttach` con sintaxis exports["pAttach"]:attach(...)
-- Solo recurso oficial `pAttach` (como anim-f2). No usar `crp_attach` aquí: es otro stack y no debemos acoplar animaciones a él.
local function tryPAttachPack(obj, ped, offsetTbl)
    if not isElement(obj) or getElementType(obj) ~= "object" then
        return false
    end
    if not isElement(ped) then
        return false
    end
    local pt = getElementType(ped)
    if pt ~= "player" and pt ~= "ped" then
        return false
    end
    local rp = getResourceFromName("pAttach")
    if not (rp and getResourceState(rp) == "running" and exports.pAttach and exports.pAttach.attach) then
        return false
    end
    local b, ox, oy, oz, rx, ry, rz = readOffsetSeven(offsetTbl)
    if b == nil then
        return false
    end
    local ok = exports["pAttach"]:attach(obj, ped, b, ox, oy, oz, rx, ry, rz)
    if ok then
        propObjectAttachMode[obj] = "pAttach"
    end
    return ok and true or false
end

local function attachHeldObjectToPlayer(obj, player, offsetTbl)
    if not isElement(obj) or not isElement(player) or type(offsetTbl) ~= "table" then
        return false
    end
    local ok = false
    if offsetTableHasSevenNumbers(offsetTbl) then
        local b, ox, oy, oz, rx, ry, rz = readOffsetSeven(offsetTbl)
        if b ~= nil then
            ok = attachElements(obj, player, ox, oy, oz, rx, ry, rz)
        end
    else
        local n = #offsetTbl
        if n == 6 then
            ok = attachElements(obj, player, unpack(offsetTbl))
        end
    end
    if ok then
        propObjectAttachMode[obj] = "elements"
    end
    return ok
end

local function attachObjectPropToPed(obj, ped, offsetTbl)
    if not isElement(obj) or not isElement(ped) or type(offsetTbl) ~= "table" then
        return false
    end
    if offsetTableHasSevenNumbers(offsetTbl) then
        if tryPAttachPack(obj, ped, offsetTbl) then
            return true
        end
        local bandRes = getResourceFromName("goiaba_bandoleiraattach")
        if bandRes and getResourceState(bandRes) == "running" and exports["goiaba_bandoleiraattach"] and exports["goiaba_bandoleiraattach"].attach then
            local b, ox, oy, oz, rx, ry, rz = readOffsetSeven(offsetTbl)
            if b == nil then
                return attachHeldObjectToPlayer(obj, ped, offsetTbl)
            end
            local ok = exports["goiaba_bandoleiraattach"].attach(obj, ped, b, ox, oy, oz, rx, ry, rz)
            if ok then
                propObjectAttachMode[obj] = "bandoleira"
            end
            return ok and true or false
        end
    end
    return attachHeldObjectToPlayer(obj, ped, offsetTbl)
end

local function detachObjectProp(obj, ped)
    if obj == nil or not isElement(obj) or getElementType(obj) ~= "object" then
        return
    end
    local el = obj
    local mode = propObjectAttachMode[el]
    propObjectAttachMode[el] = nil
    pcall(function()
        if not isElement(el) or getElementType(el) ~= "object" then
            return
        end
        local boneRes = getResourceFromName("bone_attach")
        if boneRes and getResourceState(boneRes) == "running" and exports.bone_attach and exports.bone_attach.detachElementFromBone then
            exports.bone_attach.detachElementFromBone(el)
        end
    end)
    pcall(function()
        if not isElement(el) or getElementType(el) ~= "object" then
            return
        end
        if mode == "pAttach" and exports.pAttach and exports.pAttach.detach then
            pcall(function()
                exports["pAttach"]:detach(el)
            end)
        elseif mode == "bandoleira" and exports["goiaba_bandoleiraattach"] and exports["goiaba_bandoleiraattach"].detach then
            exports["goiaba_bandoleiraattach"].detach(el)
        end
    end)
    if isElement(el) and getElementType(el) == "object" and isElement(ped) then
        local att = getElementAttachedTo(el)
        if att == ped then
            detachElements(el, ped)
        end
    end
end

local UPPER_BONE_OK = {
    [2] = true, [3] = true, [4] = true, [5] = true, [6] = true, [7] = true, [8] = true,
    [21] = true, [22] = true, [23] = true, [24] = true, [25] = true, [26] = true,
    [31] = true, [32] = true, [33] = true, [34] = true, [35] = true, [36] = true,
}

local function sanitizeUpperBones(bones)
    if type(bones) ~= "table" then
        return nil
    end
    local out = {}
    local count = 0
    for id, rot in pairs(bones) do
        id = tonumber(id)
        if id and UPPER_BONE_OK[id] and type(rot) == "table" then
            local x = tonumber(rot[1])
            local y = tonumber(rot[2])
            local z = tonumber(rot[3])
            if x and y and z and x == x and y == y and z == z then
                out[id] = { x, y, z }
                count = count + 1
                if count >= 22 then
                    break
                end
            end
        end
    end
    if count < 6 then
        return nil
    end
    return out
end

addEvent("Caio.onUpperBodyReady", true)
addEventHandler("Caio.onUpperBodyReady", root, function(bones)
    if client and client ~= source then
        return
    end
    local player = client or source
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    bones = sanitizeUpperBones(bones)
    if not bones then
        return
    end
    if boneAnimation[player] then
        triggerAnimSync("JOAO.stopAnimationsClient", player, player)
    end
    boneAnimation[player] = true
    setPedAnimation(player, nil)
    triggerAnimSync("Caio.onSetBonePosition", player, player, bones)
end)

addEvent('Caio.onPararAnimation', true)
addEventHandler('Caio.onPararAnimation', root, function ()
    if client and (client ~= source) then 
        return 
    end
    stopPlayerAnim(source)
end)

function stopPlayerAnim(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    if (getElementData(player, 'teaser:caido')) then 
        return false
    end
    if (getElementData(player, 'Caio.PlayerCaido')) then 
        return false
    end
    if isElement(modelObject[player]) then
        detachObjectProp(modelObject[player], player)
        destroyElement(modelObject[player])
        modelObject[player] = nil
    end
    if not isPlayerUnconscious(player) then
        toggleControl(player, 'fire', true)
        toggleControl(player, 'aim_weapon', true)
        toggleControl(player, 'jump', true)
        toggleControl(player, 'enter_passenger', true)
    end
    stopCoupleDanceForPlayer(player, true)
    boneAnimation[player] = nil
    unlockAnimPosition(player)
    if getElementData(player, "apontar") == true then
        removeElementData(player, "apontar")
    end
    if isPlayerUnconscious(player) then
        setPedAnimation(player, "crack", "crckidle4", -1, true, false, false, true)
        local medRes = getResourceFromName("medico")
        if medRes and getResourceState(medRes) == "running" and exports.medico and exports.medico.bloquearArmasMuerto then
            exports.medico:bloquearArmasMuerto(player)
        end
    else
        setPedAnimation(player, nil)
    end
    triggerAnimSync('JOAO.stopAnimationsClient', player, player)
    return true
end

function stopPanelAnim(player)
    if client and client ~= player then
        return false
    end
    return stopPlayerAnim(player)
end

local delay = {}
local savedWalk = {}
local DEFAULT_WALK = 0

local function isHeavyWeapon(weapon)
	weapon = tonumber(weapon) or 0
	if weapon < 1 then
		return false
	end
	local slot = getSlotFromWeapon(weapon)
	return slot and slot >= 3 and slot <= 7
end

local function playerHasHeavyOut(player)
	return isElement(player) and isHeavyWeapon(getPedWeapon(player))
end

local function applyHeavyWalk(player)
	if not isElement(player) or getElementType(player) ~= "player" then
		return
	end
	if playerHasHeavyOut(player) then
		local current = getPedWalkingStyle(player)
		if current ~= DEFAULT_WALK then
			savedWalk[player] = current
			setPedWalkingStyle(player, DEFAULT_WALK)
		end
		return
	end
	local style = savedWalk[player]
	savedWalk[player] = nil
	if style and style ~= DEFAULT_WALK then
		setPedWalkingStyle(player, style)
	end
end

addEventHandler("onPlayerWeaponSwitch", root, function()
	applyHeavyWalk(source)
end)

addEventHandler("onPlayerQuit", root, function()
	savedWalk[source] = nil
end)

setTimer(function()
	for _, player in ipairs(getElementsByType("player")) do
		if playerHasHeavyOut(player) and getPedWalkingStyle(player) ~= DEFAULT_WALK then
			applyHeavyWalk(player)
		end
	end
end, 1000, 0)

local skipAnimDelay = false
local silentAnimNotify = false

function setAnim(player, nome, anim, tipo, int)
    local skipDelay = skipAnimDelay
    local silent = silentAnimNotify
    skipAnimDelay = false
    silentAnimNotify = false
    if (client and client ~= player) then 
        return 
    end
    if isPlayerUnconscious(player) then
        config.notify(player, 'No puedes usar animaciones estando inconsciente.', 'error')
        return
    end
    if not skipDelay then
        if (isTimer(delay[player])) then 
            return 
        end
        delay[player] = setTimer(function() end, 2 * 1000, 1)
    end
    if tipo == 'Estilo de marcha' then
        if not isPedInVehicle(player) then
            local style = tonumber(anim) or DEFAULT_WALK
            if playerHasHeavyOut(player) and style ~= DEFAULT_WALK then
                savedWalk[player] = style
                setPedWalkingStyle(player, DEFAULT_WALK)
                config.notify(player, 'Con un arma pesada en la mano solo puedes usar el andar Predeterminado.', 'info')
            else
                savedWalk[player] = nil
                setPedWalkingStyle(player, style)
                config.notify(player, 'Has cambiado tu estilo de marcha a: '..nome..'.', 'info')
            end
        end
    elseif tipo == 'Estilo de combate' then
        if getPlayerVIP(player) then
            setPedFightingStyle(player, tonumber(anim))
            config.notify(player, 'Has cambiado tu estilo de combate a: '..nome..'.', 'info')
        else
            config.notify(player, 'Necesitas ser VIP para usar esta acción.', 'error')
        end
    else 
        if int == 'IFP' then
            if type(anim) == "table" and anim.upper == true then
                if boneAnimation[player] then
                    triggerAnimSync('JOAO.stopAnimationsClient', player, player)
                    boneAnimation[player] = false
                end
                unlockAnimPosition(player)
                toggleControl(player, "fire", false)
                toggleControl(player, "aim_weapon", false)
                triggerAnimSync('Caio.onSetUpperBodyAnim', player, player, anim)
                if anim[2] == "ncrp_render" then
                    setElementData(player, "apontar", true, true)
                end
                if not silent then
                    config.notify(player, 'Has activado la animación: '..nome..'.', 'info')
                end
            else
                if getElementData(player, "apontar") == true then
                    removeElementData(player, "apontar")
                end
                lockAnimPosition(player)
                triggerAnimSync('Caio.onSetAnimation', player, player, anim)
                if not silent then
                    config.notify(player, 'Has activado la animación: '..nome..'.', 'info')
                end
            end
        elseif int == 'Custom' then
            if getElementData(player, "apontar") == true then
                removeElementData(player, "apontar")
            end
            local customCategory = type(anim) == "table" and anim[1] or nil
            local customName = type(anim) == "table" and anim[2] or nil
            local customCategoryTable = type(customCategory) == "string" and CUSTOM_ANIMATIONS[customCategory] or nil
            local customAnim = type(customCategoryTable) == "table" and customCategoryTable[customName] or nil

            if not customAnim then
                outputDebugString(string.format(
                    "[LDs] Custom animation invalida. nombre='%s' categoria='%s' anim='%s'",
                    tostring(nome),
                    tostring(customCategory),
                    tostring(customName)
                ), 2)
                config.notify(player, 'No se pudo activar la animación (configuración Custom inválida).', 'error')
                return
            end

            if customAnim then

                if customAnim.blockAttack then

                    toggleControl(player, 'fire', false)

                end

                if customAnim.blockJump then

                    toggleControl(player, 'jump', false)

                end

                if customAnim.blockVehicle then

                    toggleControl(player, 'enter_passenger', false)

                end

                -- BonesRotation solo si hay entradas ({} no cuenta). Si no, reproducir IFP del menú v[3] (p. ej. paraguas).
                local boneRot = customAnim.BonesRotation
                local useBones = type(boneRot) == "table" and next(boneRot) ~= nil
                if useBones then

                    if boneAnimation[player] then

                        triggerAnimSync('JOAO.stopAnimationsClient', player, player)

                        boneAnimation[player] = false

                    end

                    boneAnimation[player] = true

                    triggerAnimSync('Caio.onSetBonePosition', player, player, customAnim.BonesRotation)

                    config.notify(player, 'Has activado la animación: '..nome..'.', 'info')

                else

                    if boneAnimation[player] then

                        triggerAnimSync('JOAO.stopAnimationsClient', player, player)

                        boneAnimation[player] = false

                    end

                    if type(anim) == "table" and anim[1] and anim[2] then
                        lockAnimPosition(player)
                        applyPedAnimation(player, anim)
                    end

                    config.notify(player, 'Has activado la animación: '..nome..'.', 'info')

                end

                if customAnim.Object then

                    if isElement(modelObject[player]) then
                        detachObjectProp(modelObject[player], player)
                        destroyElement(modelObject[player])
                        modelObject[player] = nil
                    end

                    modelObject[player] = createObject(customAnim.Object.Model, getElementPosition(player))

                    if isElement(modelObject[player]) then

                        setElementInterior(modelObject[player], getElementInterior(player))

                        setElementDimension(modelObject[player], getElementDimension(player))

                        if customAnim.Object.Scale then

                            setObjectScale(modelObject[player], customAnim.Object.Scale)

                        end

                        setElementCollisionsEnabled(modelObject[player], false)

                        attachObjectPropToPed(modelObject[player], player, customAnim.Object.Offset)

                        config.notify(player, 'Has cogido el objeto: '..nome..'.', 'info')

                    else
                        modelObject[player] = nil
                    end

                end

            end

        elseif int == 'Padrao' then
            if getElementData(player, "apontar") == true then
                removeElementData(player, "apontar")
            end
            lockAnimPosition(player)
            applyPedAnimation(player, anim)
            config.notify(player, 'Has activado la animación: '..nome..'.', 'info')

        end

    end

end
addEvent('Schootz.setAnim', true)
addEventHandler('Schootz.setAnim', root, setAnim)

function playPanelAnim(player, cmd)
    if client and client ~= player then
        return false
    end
    if not isElement(player) or getElementType(player) ~= "player" or type(cmd) ~= "string" then
        return false
    end
    if type(config) ~= "table" or type(config.Animations) ~= "table" then
        return false
    end
    for tipo, list in pairs(config.Animations) do
        if type(list) == "table" then
            for i = 1, #list do
                local entry = list[i]
                if type(entry) == "table" and entry[2] == cmd then
                    skipAnimDelay = true
                    silentAnimNotify = true
                    setAnim(player, entry[1], entry[3], tipo, entry[4])
                    skipAnimDelay = false
                    silentAnimNotify = false
                    return true
                end
            end
        end
    end
    return false
end

addEventHandler('onPlayerWasted', root, function ()

    if isElement(modelObject[source]) then
        detachObjectProp(modelObject[source], source)
        destroyElement(modelObject[source])
        modelObject[source] = nil
    end

    toggleControl(source, 'fire', true)
    toggleControl(source, 'aim_weapon', true)

    toggleControl(source, 'jump', true)

    toggleControl(source, 'enter_passenger', true)

    stopCoupleDanceForPlayer(source, true)
    boneAnimation[source] = nil
    unlockAnimPosition(source)
    setPedAnimation(source, nil)

    triggerAnimSync('JOAO.stopAnimationsClient', source, source)

end)



addEventHandler('onPlayerQuit', root, function ()

    if isElement(modelObject[source]) then
        detachObjectProp(modelObject[source], source)
        destroyElement(modelObject[source])
        modelObject[source] = nil
    end
    stopCoupleDanceForPlayer(source, true)
    boneAnimation[source] = nil
    unlockAnimPosition(source)

end)



function getNearestElement(player, elemType, distance)

    local result = false

    local dist = nil

    if player and isElement(player) then

        local px, py, pz = getElementPosition(player)

        local elements = getElementsWithinRange(px, py, pz, distance, elemType, getElementInterior(player), getElementDimension(player))

        if type(elements) ~= 'table' then

            return false

        end

        for i = 1, #elements do

            local element = elements[i]



            if (element ~= player) then 

                local ex, ey, ez = getElementPosition(element)



                if not dist then

                    result = element

                    dist = getDistanceBetweenPoints3D(px, py, pz, ex, ey, ez)

                else

                    local newDist = getDistanceBetweenPoints3D(px, py, pz, ex, ey, ez)

                    if newDist <= dist then

                        result = element

                        dist = newDist

                    end

                end

                

            end

        end

    end

    return result

end

