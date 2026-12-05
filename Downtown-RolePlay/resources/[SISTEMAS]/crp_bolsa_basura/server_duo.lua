local JOB = CRP_BASURERO_JOB or {}
local ZONES = JOB.ZONES or {}

local shiftGroups = {}
local playerGroup = {}
local pendingInvites = {}
local pendingTeams = {}
local INVITE_MS = 60000

local function notify(player, msg, nType)
    if JOB.notify then
        JOB.notify(player, msg, nType)
    end
end

local function playerLabel(player)
    return isElement(player) and getPlayerName(player):gsub("_", " ") or "?"
end

local function lic(player)
    if type(licenseGuard) ~= "function" then
        return true
    end
    return licenseGuard(player or client)
end

local function getInviteRadius()
    return tonumber(BASURERO_JOB and BASURERO_JOB.DuoInviteRadius) or 25
end

local function distBetweenPlayers(a, b)
    if not isElement(a) or not isElement(b) then
        return math.huge
    end
    if getElementInterior(a) ~= getElementInterior(b) or getElementDimension(a) ~= getElementDimension(b) then
        return math.huge
    end
    local ax, ay, az = getElementPosition(a)
    local bx, by, bz = getElementPosition(b)
    return getDistanceBetweenPoints3D(ax, ay, az, bx, by, bz)
end

local function playersWithinInviteRange(a, b)
    return distBetweenPlayers(a, b) <= getInviteRadius()
end

local function getGroupMembers(group)
    if not group then
        return {}
    end
    local members = {}
    if isElement(group.leader) then
        members[#members + 1] = group.leader
    end
    if isElement(group.partner) and group.partner ~= group.leader then
        members[#members + 1] = group.partner
    end
    if isElement(group.partner2) and group.partner2 ~= group.leader and group.partner2 ~= group.partner then
        members[#members + 1] = group.partner2
    end
    return members
end

local function isPlayerInPendingTeam(leader, player)
    local pending = pendingTeams[leader]
    if not pending or type(pending.collectors) ~= "table" then
        return false
    end
    for _, collector in ipairs(pending.collectors) do
        if collector == player then
            return true
        end
    end
    return false
end

local function clearPendingTeam(leader)
    local pending = pendingTeams[leader]
    if pending and type(pending.collectors) == "table" then
        for _, collector in ipairs(pending.collectors) do
            if isElement(collector) then
                notify(collector, "El conductor cancelo la formacion del equipo.", "warning")
            end
        end
    end
    pendingTeams[leader] = nil
    if isElement(leader) then
        triggerClientEvent(leader, "crp_bolsa_basura:trioPendingUpdate", resourceRoot, false)
    end
end

local function getNearbyTeammates(player, excludeNames)
    excludeNames = excludeNames or {}
    local list = {}
    local radius = getInviteRadius()
    for _, other in ipairs(getElementsByType("player")) do
        if other ~= player and isElement(other)
            and JOB.isOnShift(other) ~= true
            and JOB.isBasurero(other) then
            local username = getPlayerName(other)
            if not excludeNames[username] and not isPlayerInPendingTeam(player, other) then
                local dist = distBetweenPlayers(player, other)
                if dist <= radius then
                    list[#list + 1] = {
                        name = playerLabel(other),
                        username = username,
                        dist = dist,
                    }
                end
            end
        end
    end
    table.sort(list, function(a, b)
        return a.dist < b.dist
    end)
    return list
end

local function clearInvite(target)
    pendingInvites[target] = nil
    triggerClientEvent(target, "crp_bolsa_basura:duoInvite", resourceRoot, false)
end

local function detachPasajero(player)
    local res = getResourceFromName("crp_basurero_pasajero")
    if res and getResourceState(res) == "running" and exports.crp_basurero_pasajero and exports.crp_basurero_pasajero.forceDetachPasajero then
        pcall(function()
            exports.crp_basurero_pasajero:forceDetachPasajero(player)
        end)
    end
end

local function destroyGroup(groupId)
    local group = shiftGroups[groupId]
    if not group then
        return
    end
    for _, member in ipairs(getGroupMembers(group)) do
        if isElement(member) then
            playerGroup[member] = nil
            detachPasajero(member)
        end
    end
    shiftGroups[groupId] = nil
end

local function endTeamMemberShift(member, silent, reason)
    if not isElement(member) or not JOB.isOnShift(member) then
        return
    end
    if JOB.sendRouteEnd then
        JOB.sendRouteEnd(member)
    else
        triggerClientEvent(member, "crp_bolsa_basura:endRoute", resourceRoot)
    end
    if type(clearPlayerBagState) == "function" then
        clearPlayerBagState(member)
    end
    setElementData(member, JOB.SHIFT_KEY, false, true)
    setElementData(member, JOB.ZONE_KEY, "", true)
    setElementData(member, JOB.DUO_KEY, false, true)
    setElementData(member, JOB.GROUP_KEY, false, true)
    setElementData(member, JOB.ROLE_KEY, false, true)
    setElementData(member, JOB.SHIFT_MODE_KEY or "crp_basurero:shiftMode", false, true)
    JOB.shiftStats[member] = nil
    playerGroup[member] = nil
    detachPasajero(member)
    if not silent and reason then
        notify(member, reason, "warning")
    end
end

function getDuoCollectedBags(player)
    local gid = playerGroup[player]
    local group = gid and shiftGroups[gid]
    if group then
        group.collectedBags = group.collectedBags or {}
        return group.collectedBags
    end
    return nil
end

function isDuoJobTruck(player, vehicle)
    local gid = playerGroup[player]
    local group = gid and shiftGroups[gid]
    if not group or not isElement(group.leader) then
        return false
    end
    local truck = JOB.trucksByPlayer[group.leader]
    return truck == vehicle
end

function syncDuoRouteBagDone(player, bagIndex)
    local gid = playerGroup[player]
    local group = gid and shiftGroups[gid]
    if not group then
        return
    end
    group.collectedBags = group.collectedBags or {}
    group.collectedBags[bagIndex] = true
    for _, member in ipairs(getGroupMembers(group)) do
        if member ~= player and isElement(member) then
            triggerClientEvent(member, "crp_bolsa_basura:routeBagDone", resourceRoot, bagIndex)
        end
    end
    persistDuoShiftProgress(player)
end

function persistDuoShiftProgress(player)
    local gid = playerGroup[player]
    local group = gid and shiftGroups[gid]
    if not group then
        return
    end
    local bags = group.collectedBags or {}
    for _, member in ipairs(getGroupMembers(group)) do
        if isElement(member) then
            setElementData(member, JOB.DUO_COLLECTED_BAGS_KEY or "crp_basurero:duoCollectedBags", bags, false)
        end
    end
end

function restoreDuoShifts()
    local byGroup = {}
    for _, player in ipairs(getElementsByType("player")) do
        if getElementData(player, JOB.DUO_KEY) == true then
            local gid = tostring(getElementData(player, JOB.GROUP_KEY) or "")
            if gid ~= "" and gid ~= "false" then
                byGroup[gid] = byGroup[gid] or {}
                byGroup[gid][#byGroup[gid] + 1] = player
            end
        end
    end

    for gid, members in pairs(byGroup) do
        if #members >= 2 then
            local leader, partner, partner2
            for _, member in ipairs(members) do
                local role = tostring(getElementData(member, JOB.ROLE_KEY) or "")
                if role == "driver" then
                    leader = member
                elseif role == "partner" then
                    partner = member
                elseif role == "partner2" then
                    partner2 = member
                end
            end
            if not isElement(leader) then
                leader = members[1]
            end
            if not isElement(partner) then
                partner = members[2]
            end
            if not isElement(partner2) and #members >= 3 then
                partner2 = members[3]
            end
            if not isElement(leader) or not isElement(partner) or leader == partner then
                -- grupo invalido
            else
                local zoneId = JOB.getShiftZone(leader)
                local collected = getElementData(leader, JOB.DUO_COLLECTED_BAGS_KEY or "crp_basurero:duoCollectedBags") or {}
                if type(collected) ~= "table" then
                    collected = {}
                end

                shiftGroups[gid] = {
                    id = gid,
                    leader = leader,
                    partner = partner,
                    partner2 = partner2,
                    mode = isElement(partner2) and "trio" or "duo",
                    zoneId = zoneId,
                    collectedBags = collected,
                }
                for _, member in ipairs(getGroupMembers(shiftGroups[gid])) do
                    playerGroup[member] = gid
                end
            end
        end
    end
end

function endDuoPartnerShift(player, silent)
    local gid = playerGroup[player]
    if not gid then
        return
    end
    local group = shiftGroups[gid]
    if not group then
        playerGroup[player] = nil
        return
    end
    for _, member in ipairs(getGroupMembers(group)) do
        if member ~= player then
            endTeamMemberShift(member, silent, silent and nil or "El turno en equipo finalizo.")
        end
    end
    destroyGroup(gid)
end

function handleDuoAbandon(player)
    local gid = playerGroup[player]
    if not gid then
        return
    end
    local group = shiftGroups[gid]
    destroyGroup(gid)
    playerGroup[player] = nil

    for _, member in ipairs(getGroupMembers(group or {})) do
        if member ~= player and isElement(member) then
            playerGroup[member] = nil
            notify(member, "Tu companero abandono la ruta de basurero.", "warning")
            if JOB.abandonBasureroShiftSolo then
                JOB.abandonBasureroShiftSolo(member)
            end
        end
    end
end

function onDuoPlayerQuit(player)
    clearPendingTeam(player)
    for leader, pending in pairs(pendingTeams) do
        if type(pending.collectors) == "table" then
            for i, collector in ipairs(pending.collectors) do
                if collector == player then
                    table.remove(pending.collectors, i)
                    if isElement(leader) then
                        notify(leader, "Un recogedor pendiente abandono el servidor.", "warning")
                        triggerClientEvent(leader, "crp_bolsa_basura:trioPendingUpdate", resourceRoot, {
                            count = #pending.collectors,
                            needed = 2,
                            names = {},
                        })
                    end
                    break
                end
            end
        end
    end

    local gid = playerGroup[player]
    if not gid then
        clearInvite(player)
        return
    end
    local group = shiftGroups[gid]
    if group then
        for _, member in ipairs(getGroupMembers(group)) do
            if member ~= player and isElement(member) then
                notify(member, "Un companero abandono el servidor. Turno en equipo cancelado.", "warning")
                JOB.endShift(member, true)
            end
        end
    end
    destroyGroup(gid)
    clearInvite(player)
end

local function setupTeamMember(player, groupId, role, zoneId, shiftMode)
    setElementData(player, JOB.SHIFT_KEY, true, true)
    setElementData(player, JOB.ZONE_KEY, zoneId, true)
    setElementData(player, JOB.DUO_KEY, true, true)
    setElementData(player, JOB.GROUP_KEY, groupId, true)
    setElementData(player, JOB.ROLE_KEY, role, true)
    setElementData(player, JOB.SHIFT_MODE_KEY or "crp_basurero:shiftMode", shiftMode or "duo", true)
    JOB.shiftStats[player] = { collected = 0, earned = 0, zoneId = zoneId, collectedBags = {}, shiftMode = shiftMode or "duo" }
    playerGroup[player] = groupId
    JOB.syncZoneBagsForPlayer(player, zoneId)
end

local function validateTeamStart(leader, collectors, zoneId, truckPlate)
    zoneId = tostring(zoneId or "")
    local zone = ZONES[zoneId]
    if not zone or not isElement(leader) then
        return false, "Ruta invalida."
    end
    if type(collectors) ~= "table" or #collectors == 0 then
        return false, "Faltan recogedores."
    end

    if not JOB.isInBasureroFaction(leader) then
        return false, "Debes pertenecer a la empresa de aseo.", leader
    end
    if not JOB.hasBasureroUniform(leader) then
        return false, "Debes llevar el uniforme de basurero (skin 16).", leader
    end
    if JOB.isOnShift(leader) then
        return false, "Ya estas en turno.", leader
    end
    if isPedInVehicle(leader) then
        return false, "Debes estar a pie para empezar.", leader
    end

    for _, collector in ipairs(collectors) do
        if not isElement(collector) then
            return false, "Un recogedor ya no esta disponible.", leader
        end
        if not JOB.isInBasureroFaction(collector) then
            return false, "Todos deben pertenecer a la empresa de aseo.", leader
        end
        if not JOB.hasBasureroUniform(collector) then
            return false, "Todos deben llevar el uniforme de basurero (skin 16).", leader
        end
        if JOB.isOnShift(collector) then
            return false, "Alguien ya esta en turno.", leader
        end
        if isPedInVehicle(collector) then
            return false, "Todos deben estar a pie para empezar.", leader
        end
        if not playersWithinInviteRange(leader, collector) then
            local radius = getInviteRadius()
            return false, ("Todos deben estar cerca (max. %d m)."):format(radius), leader, collector
        end
    end

    return true, zone
end

local function assignLeaderTruck(leader, truckPlate)
    local veh
    if truckPlate and tostring(truckPlate) ~= "" and JOB.assignJobTruckByPlate then
        veh = JOB.assignJobTruckByPlate(leader, truckPlate)
    else
        veh = JOB.assignJobTruck(leader)
    end
    if not isElement(veh) then
        return nil
    end
    return veh
end

local function beginTeamShift(leader, collectors, zoneId, truckPlate, mode)
    local ok, zoneOrMsg, extra, extra2 = validateTeamStart(leader, collectors, zoneId, truckPlate)
    if not ok then
        if isElement(extra) then
            notify(extra, zoneOrMsg, "warning")
        end
        if isElement(extra2) then
            notify(extra2, ("Debes acercarte al basurero (max. %d m)."):format(getInviteRadius()), "warning")
        elseif isElement(leader) then
            notify(leader, zoneOrMsg, mode == "trio" and "error" or "warning")
        end
        return false
    end
    local zone = zoneOrMsg

    local veh = assignLeaderTruck(leader, truckPlate)
    if not isElement(veh) then
        notify(leader, "Ese camion ya no esta disponible. Elige otra matricula.", "error")
        return false
    end

    local groupId = tostring(getTickCount()) .. "_" .. tostring(getElementData(leader, "playerid") or leader)
    shiftGroups[groupId] = {
        id = groupId,
        leader = leader,
        partner = collectors[1],
        partner2 = collectors[2],
        mode = mode,
        zoneId = zoneId,
        collectedBags = {},
    }

    setupTeamMember(leader, groupId, "driver", zoneId, mode)
    setupTeamMember(collectors[1], groupId, "partner", zoneId, mode)
    if collectors[2] then
        setupTeamMember(collectors[2], groupId, "partner2", zoneId, mode)
    end

    JOB.pendingRouteStart[leader] = true
    for _, collector in ipairs(collectors) do
        JOB.pendingRouteStart[collector] = true
    end
    if JOB.setShiftRouteState then
        JOB.setShiftRouteState(leader, false, true)
        for _, collector in ipairs(collectors) do
            JOB.setShiftRouteState(collector, false, true)
        end
    end

    local emptyBags = {}
    for _, member in ipairs(getGroupMembers(shiftGroups[groupId])) do
        setElementData(member, JOB.DUO_COLLECTED_BAGS_KEY or "crp_basurero:duoCollectedBags", emptyBags, false)
    end

    local plate = JOB.showAssignedTruckBlip and JOB.showAssignedTruckBlip(leader, veh) or "?"
    if JOB.notifyShiftAssignment then
        JOB.notifyShiftAssignment(leader, plate, true)
    end
    for _, collector in ipairs(collectors) do
        if JOB.notifyDuoPartnerJoined then
            JOB.notifyDuoPartnerJoined(collector, playerLabel(leader))
        end
    end

    clearPendingTeam(leader)
    triggerClientEvent(leader, "crp_bolsa_basura:closeZoneMenu", resourceRoot)
    return true
end

local function startDuoShift(leader, partner, zoneId, truckPlate)
    return beginTeamShift(leader, { partner }, zoneId, truckPlate, "duo")
end

local function startTrioShift(leader, collector1, collector2, zoneId, truckPlate)
    return beginTeamShift(leader, { collector1, collector2 }, zoneId, truckPlate, "trio")
end

function onLeaderMountedForDuo(leader)
    local gid = playerGroup[leader]
    local group = gid and shiftGroups[gid]
    if not group then
        return
    end
    local zone = ZONES[group.zoneId]
    if not zone then
        return
    end

    for _, member in ipairs(getGroupMembers(group)) do
        if member ~= leader and isElement(member) and JOB.isOnShift(member) then
            JOB.sendRouteStart(member, zone)
            JOB.pendingRouteStart[member] = nil
            if JOB.setShiftRouteState then
                JOB.setShiftRouteState(member, true, false)
            end
        end
    end
    if JOB.setShiftRouteState then
        JOB.setShiftRouteState(leader, true, false)
    end
end

function finishDuoShiftReturn(driver)
    local gid = playerGroup[driver]
    local group = gid and shiftGroups[gid]
    if not group then
        JOB.endShift(driver)
        return
    end

    local zone = ZONES[group.zoneId]
    local shiftMode = group.mode or "duo"
    local totalBags = zone and (JOB.getZoneBagCount and JOB.getZoneBagCount(zone, shiftMode) or #(zone.bags or {})) or 0
    local routeCollected = 0
    local pays = {}
    local modeLabel = group.mode == "trio" and "equipo" or "duo"

    for _, member in ipairs(getGroupMembers(group)) do
        if isElement(member) and JOB.isOnShift(member) then
            local pay, collected = JOB.payShiftEarnings(member)
            pays[member] = pay
            routeCollected = math.max(routeCollected, collected)
        end
    end

    local routeComplete = zone and totalBags > 0 and routeCollected >= totalBags

    if routeComplete and zone and JOB.payFactionForRoute then
        JOB.payFactionForRoute(zone, shiftMode)
    end

    if routeComplete and JOB.registerRouteRanking then
        for _, member in ipairs(getGroupMembers(group)) do
            if isElement(member) then
                JOB.registerRouteRanking(member, routeCollected)
            end
        end
    end

    for _, member in ipairs(getGroupMembers(group)) do
        if member ~= driver and isElement(member) then
            local pay = pays[member] or 0
            if pay > 0 then
                local payTxt = formatMoney and formatMoney(pay) or tostring(pay)
                notify(member, ("Ruta %s finalizada. Cobraste $%s."):format(modeLabel, payTxt), "success")
            elseif totalBags > 0 then
                notify(member, ("Ruta incompleta (%d/%d bolsas). No hay pago."):format(routeCollected, totalBags), "warning")
            end
            endTeamMemberShift(member, true)
        end
    end

    destroyGroup(gid)

    JOB.endShift(driver, true)
    local payDriver = pays[driver] or 0
    if payDriver > 0 then
        local payTxt = formatMoney and formatMoney(payDriver) or tostring(payDriver)
        notify(driver, ("Ruta %s finalizada. Cobraste $%s."):format(modeLabel, payTxt), "success")
    elseif totalBags > 0 then
        notify(driver, ("Ruta incompleta (%d/%d bolsas). No hay pago."):format(routeCollected, totalBags), "warning")
    else
        notify(driver, ("Turno en %s finalizado."):format(modeLabel), "info")
    end
end

local function buildNearbyPayload(player, teamMode)
    local exclude = {}
    local pending = pendingTeams[player]
    if pending and type(pending.collectors) == "table" then
        for _, collector in ipairs(pending.collectors) do
            if isElement(collector) then
                exclude[getPlayerName(collector)] = true
            end
        end
    end

    local list = {}
    for _, entry in ipairs(getNearbyTeammates(player, exclude)) do
        list[#list + 1] = {
            name = entry.name,
            username = entry.username,
            dist = math.floor(entry.dist + 0.5),
        }
    end
    return list, getInviteRadius(), teamMode or "duo", pending and #pending.collectors or 0
end

addEvent("crp_bolsa_basura:requestNearbyTeammates", true)
addEventHandler("crp_bolsa_basura:requestNearbyTeammates", root, function(teamMode)
    local player = client
    if not isElement(player) or not lic(player) then
        return
    end
    local list, radius, mode, accepted = buildNearbyPayload(player, teamMode)
    triggerClientEvent(player, "crp_bolsa_basura:nearbyTeammates", resourceRoot, list, radius, mode, accepted)
end)

addEvent("crp_bolsa_basura:cancelPendingTeam", true)
addEventHandler("crp_bolsa_basura:cancelPendingTeam", root, function()
    local player = client
    if not isElement(player) or not lic(player) then
        return
    end
    clearPendingTeam(player)
end)

addEvent("crp_bolsa_basura:invitePartner", true)
addEventHandler("crp_bolsa_basura:invitePartner", root, function(targetName, zoneId, teamMode, truckPlate)
    local player = client
    if not isElement(player) or not lic(player) or not targetName or not zoneId then
        return
    end
    teamMode = tostring(teamMode or "duo")
    truckPlate = tostring(truckPlate or "")

    if JOB.isOnShift(player) then
        notify(player, "Ya estas en turno.", "warning")
        return
    end
    if not JOB.isInBasureroFaction(player) then
        notify(player, "Debes pertenecer a la empresa de aseo para invitar.", "error")
        return
    end
    if not JOB.hasBasureroUniform(player) then
        notify(player, "Debes llevar el uniforme de basurero para invitar.", "warning")
        return
    end
    if truckPlate == "" then
        notify(player, "Selecciona un camion antes de invitar.", "warning")
        return
    end

    local target = getPlayerFromName(tostring(targetName):gsub(" ", "_"))
    if not isElement(target) then
        notify(player, "Jugador no encontrado.", "error")
        return
    end
    if target == player then
        return
    end
    if JOB.isOnShift(target) then
        notify(player, "Ese jugador ya esta en turno.", "warning")
        return
    end
    if not JOB.isInBasureroFaction(target) then
        notify(player, "Ese jugador no pertenece a la empresa de aseo.", "warning")
        return
    end
    if not JOB.hasBasureroUniform(target) then
        notify(player, "Ese jugador no lleva el uniforme de basurero.", "warning")
        return
    end
    if not playersWithinInviteRange(player, target) then
        notify(player, ("Ese jugador esta muy lejos (max. %d m)."):format(getInviteRadius()), "warning")
        return
    end
    if pendingInvites[target] then
        notify(player, "Ese jugador ya tiene una invitacion pendiente.", "warning")
        return
    end
    if isPlayerInPendingTeam(player, target) then
        notify(player, "Ese jugador ya acepto unirse a tu equipo.", "warning")
        return
    end

    local zone = ZONES[tostring(zoneId)]
    if not zone then
        notify(player, "Ruta invalida.", "error")
        return
    end

    if teamMode == "trio" then
        pendingTeams[player] = pendingTeams[player] or {
            mode = "trio",
            zoneId = tostring(zoneId),
            truckPlate = truckPlate,
            collectors = {},
        }
        pendingTeams[player].zoneId = tostring(zoneId)
        pendingTeams[player].truckPlate = truckPlate
        if #pendingTeams[player].collectors >= 2 then
            notify(player, "Ya tienes los 2 recogedores. La ruta deberia iniciar al aceptar.", "info")
            return
        end
    else
        pendingTeams[player] = nil
    end

    pendingInvites[target] = {
        from = player,
        zoneId = tostring(zoneId),
        teamMode = teamMode,
        truckPlate = truckPlate,
        tick = getTickCount(),
    }

    notify(player, ("Invitacion enviada a %s."):format(playerLabel(target)), "success")
    if teamMode ~= "trio" then
        triggerClientEvent(player, "crp_bolsa_basura:closeZoneMenu", resourceRoot)
    end

    local estMinutes = teamMode == "trio"
        and (zone.estMinutesTrio or zone.estMinutesDuo or zone.estMinutes)
        or (zone.estMinutesDuo or zone.estMinutes)
    local teamPay = teamMode == "trio"
        and (zone.trioPay or zone.duoPay)
        or zone.duoPay
    local bagCount = teamMode == "trio"
        and (zone.bagCountTrio or (JOB.getZoneBagCount and JOB.getZoneBagCount(zone, "trio") or #(zone.bags or {})))
        or (zone.bagCount or #(zone.bags or {}))

    triggerClientEvent(target, "crp_bolsa_basura:duoInvite", resourceRoot, {
        fromName = playerLabel(player),
        fromPlayer = player,
        zoneId = tostring(zoneId),
        zoneLabel = zone.label,
        teamMode = teamMode,
        estMinutes = estMinutes,
        duoPay = teamPay,
        bagCount = bagCount,
        tick = getTickCount(),
        durationMs = INVITE_MS,
    })
end)

addEvent("crp_bolsa_basura:respondInvite", true)
addEventHandler("crp_bolsa_basura:respondInvite", root, function(accept)
    local player = client
    if not isElement(player) or not lic(player) then
        return
    end
    local invite = pendingInvites[player]
    if not invite then
        return
    end
    clearInvite(player)

    local leader = invite.from
    if accept ~= true then
        if isElement(leader) then
            notify(leader, ("%s rechazo la invitacion."):format(playerLabel(player)), "warning")
        end
        return
    end

    if not isElement(leader) then
        notify(player, "La invitacion ya no es valida.", "error")
        return
    end
    if getTickCount() - (invite.tick or 0) > INVITE_MS then
        notify(player, "La invitacion expiro.", "warning")
        notify(leader, "La invitacion expiro.", "warning")
        return
    end

    local teamMode = tostring(invite.teamMode or "duo")
    if teamMode == "trio" then
        local pending = pendingTeams[leader]
        if not pending then
            notify(player, "La invitacion ya no es valida.", "error")
            notify(leader, "La invitacion expiro. Vuelve a invitar.", "warning")
            return
        end
        pending.collectors = pending.collectors or {}
        pending.collectors[#pending.collectors + 1] = player

        local names = {}
        for _, collector in ipairs(pending.collectors) do
            names[#names + 1] = playerLabel(collector)
        end

        if #pending.collectors < 2 then
            notify(leader, ("%s acepto. Invita al segundo recogedor (%d/2)."):format(playerLabel(player), #pending.collectors), "success")
            notify(player, "Aceptaste. Espera a que el conductor invite al segundo recogedor.", "info")
            triggerClientEvent(leader, "crp_bolsa_basura:trioPendingUpdate", resourceRoot, {
                count = #pending.collectors,
                needed = 2,
                names = names,
            })
            return
        end

        if not startTrioShift(leader, pending.collectors[1], pending.collectors[2], invite.zoneId, invite.truckPlate) then
            notify(player, "No se pudo iniciar la ruta en equipo.", "error")
            notify(leader, "No se pudo iniciar la ruta en equipo.", "error")
            clearPendingTeam(leader)
        end
        return
    end

    if not startDuoShift(leader, player, invite.zoneId, invite.truckPlate) then
        notify(player, "No se pudo iniciar la ruta en duo.", "error")
        notify(leader, "No se pudo iniciar la ruta en duo.", "error")
    end
end)

addEvent("crp_bolsa_basura:cancelInvite", true)
addEventHandler("crp_bolsa_basura:cancelInvite", root, function()
    local player = client
    if not isElement(player) or not lic(player) then
        return
    end
    if pendingInvites[player] then
        local leader = pendingInvites[player].from
        clearInvite(player)
        if isElement(leader) then
            notify(leader, ("%s cancelo / ignoro la invitacion."):format(playerLabel(player)), "info")
        end
    end
end)

setTimer(function()
    local now = getTickCount()
    for target, invite in pairs(pendingInvites) do
        if now - (invite.tick or 0) > INVITE_MS then
            clearInvite(target)
            if isElement(invite.from) then
                notify(invite.from, "La invitacion de equipo expiro.", "warning")
            end
        end
    end
end, 5000, 0)
