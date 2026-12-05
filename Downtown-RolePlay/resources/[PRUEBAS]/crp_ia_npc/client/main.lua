--[[ crp_ia_npc — cliente: walk nativo + aim/combate/loot ]]

addEvent("crp_ia_npc:pedReady", true)
addEvent("crp_ia_npc:react", true)
addEvent("crp_ia_npc:combatFocus", true)
addEvent("crp_ia_npc:firePulse", true)
addEvent("crp_ia_npc:combatStop", true)
addEvent("crp_ia_npc:checkLos", true)
addEvent("crp_ia_npc:lootHint", true)
addEvent("crp_ia_npc:lootProgress", true)
addEvent("crp_ia_npc:openLootPanel", true)
addEvent("crp_ia_npc:bulletHit", true)

local npcPed = nil
local combatActive = false
local focusPlayer = nil
local fireUntil = 0
local lastAimReport = 0
local AIM_REPORT_MS = 900

local function findNpcPed()
    if isElement(npcPed) and getElementType(npcPed) == "ped" and not isPedDead(npcPed) then
        return npcPed
    end
    npcPed = nil
    for _, ped in ipairs(getElementsByType("ped", root, true)) do
        if getElementData(ped, "crp_ia_npc") and not isPedDead(ped) then
            npcPed = ped
            return ped
        end
    end
    return nil
end

local function sameWorld(ped)
    if not isElement(ped) then
        return false
    end
    return getElementInterior(ped) == getElementInterior(localPlayer)
        and getElementDimension(ped) == getElementDimension(localPlayer)
end

local function isLocalAiming()
    if getPedControlState(localPlayer, "aim_weapon") then
        return true
    end
    local task = getPedTask and getPedTask(localPlayer, "secondary", 0)
    if type(task) == "string" and (task:find("AIM", 1, true) or task:find("Aim", 1, true)) then
        return true
    end
    return false
end

local function rotationTo(px, py, tx, ty)
    return -math.deg(math.atan2(tx - px, ty - py))
end

------------------------------------------------------------
-- Caminata (misma lógica que crp_npc_new)
------------------------------------------------------------

local function stopWalk(ped)
    if not isElement(ped) then
        return
    end
    setPedControlState(ped, "forwards", false)
    setPedControlState(ped, "walk", false)
    setPedControlState(ped, "sprint", false)
end

local function walkToward(ped, x, y)
    local px, py = getElementPosition(ped)
    setPedCameraRotation(ped, math.deg(math.atan2(x - px, y - py)))
    setPedControlState(ped, "forwards", true)

    local speed = getElementData(ped, WALK_SPEED) or "walk"
    if type(speed) == "number" then
        speed = "walk"
    end
    setPedControlState(ped, "walk", speed == "walk")
    setPedControlState(ped, "sprint", speed == "sprint" or speed == "sprintfast")
end

local function tickWalk()
    for _, ped in ipairs(getElementsByType("ped", root, true)) do
        if getElementData(ped, "crp_ia_npc") and not isPedDead(ped) then
            local mode = getElementData(ped, "crp_ia_npc:mode")
            if mode == "hostile" or mode == "collab" then
                stopWalk(ped)
            elseif getElementData(ped, WALK_ACTIVE) == true then
                local dest = getElementData(ped, WALK_DEST)
                if type(dest) == "table" and dest[1] and dest[2] then
                    local x, y = getElementPosition(ped)
                    local dx, dy = dest[1] - x, dest[2] - y
                    local arrive = tonumber(getElementData(ped, "crp_ia_npc:arrive"))
                        or (Config.Defaults and tonumber(Config.Defaults.arriveDistance))
                        or 1.25
                    if (dx * dx + dy * dy) > arrive * arrive then
                        walkToward(ped, dest[1], dest[2])
                    else
                        stopWalk(ped)
                    end
                else
                    stopWalk(ped)
                end
            else
                stopWalk(ped)
            end
        end
    end
end

addEventHandler("onClientPreRender", root, tickWalk)

addEventHandler("onClientElementStreamOut", root, function()
    if getElementType(source) == "ped" and getElementData(source, "crp_ia_npc") then
        stopWalk(source)
    end
end)

------------------------------------------------------------
-- Combate visual
------------------------------------------------------------

local function getTargetPoint(target)
    if not isElement(target) then
        return nil
    end
    if getPedBonePosition then
        local bx, by, bz = getPedBonePosition(target, 3)
        if bx then
            return bx, by, bz + 0.15
        end
    end
    local x, y, z = getElementPosition(target)
    return x, y, z + 0.6
end

local function ensureNpcWeapon(ped)
    local wid = (Config and Config.Reaction and Config.Reaction.combat and tonumber(Config.Reaction.combat.weaponId)) or 22
    if givePedWeapon then
        givePedWeapon(ped, wid, 9999, true)
    end
    setPedWeaponSlot(ped, 2)
end

local function aimNpcAt(ped, target)
    if not isElement(ped) or not isElement(target) then
        return
    end
    local tx, ty, tz = getTargetPoint(target)
    if not tx then
        return
    end
    local px, py = getElementPosition(ped)
    setElementRotation(ped, 0, 0, rotationTo(px, py, tx, ty), "default", true)
    if setPedAimTarget then
        setPedAimTarget(ped, tx, ty, tz)
    end
    if getTickCount() > fireUntil then
        setPedAnimation(ped)
        ensureNpcWeapon(ped)
        setPedControlState(ped, "aim_weapon", true)
    end
end

local combatPed = nil

local function stopCombatVisual(ped)
    if isElement(ped) then
        setPedAnimation(ped)
        setPedControlState(ped, "aim_weapon", false)
        setPedControlState(ped, "fire", false)
    end
    if ped == combatPed or not ped then
        combatActive = false
        focusPlayer = nil
        combatPed = nil
        fireUntil = 0
    end
end

local function playRealShot(ped, target)
    if not isElement(ped) then
        return
    end
    setPedAnimation(ped)
    ensureNpcWeapon(ped)

    local tx, ty, tz
    if isElement(target) then
        tx, ty, tz = getTargetPoint(target)
    end
    if not tx then
        local x, y, z = getElementPosition(ped)
        local _, _, rz = getElementRotation(ped)
        local rad = math.rad(rz)
        tx = x - math.sin(rad) * 5
        ty = y + math.cos(rad) * 5
        tz = z + 0.5
    end

    local px, py = getElementPosition(ped)
    setElementRotation(ped, 0, 0, rotationTo(px, py, tx, ty), "default", true)
    if setPedAimTarget then
        setPedAimTarget(ped, tx, ty, tz)
    end
    setPedControlState(ped, "aim_weapon", true)
    setPedControlState(ped, "fire", true)

    if getPedWeaponMuzzlePosition and fxAddGunshot then
        local mx, my, mz = getPedWeaponMuzzlePosition(ped)
        if mx then
            local dx, dy, dz = tx - mx, ty - my, tz - mz
            local len = math.sqrt(dx * dx + dy * dy + dz * dz)
            if len > 0.01 then
                fxAddGunshot(mx, my, mz, dx / len, dy / len, dz / len, true)
            end
        end
    end
end

local function hasLosToPlayer(ped, player)
    if not isElement(ped) or not isElement(player) then
        return false
    end
    local nx, ny, nz = getElementPosition(ped)
    local tx, ty, tz = getElementPosition(player)
    nx, ny, nz = nx, ny, nz + 0.95
    tx, ty, tz = tx, ty, tz + 0.65

    if processLineOfSight then
        local hit, _, _, _, hitElement = processLineOfSight(
            nx, ny, nz, tx, ty, tz,
            true, true, false, true, true,
            false, false, false,
            ped
        )
        if not hit then
            return true
        end
        return hitElement == player
    end
    if isLineOfSightClear then
        return isLineOfSightClear(nx, ny, nz, tx, ty, tz, true, true, false, true, true, false, false, ped)
    end
    return false
end

addEventHandler("onClientRender", root, function()
    -- Detectar aim a cualquier NPC streameado
    if isLocalAiming() then
        local now = getTickCount()
        if now - lastAimReport >= AIM_REPORT_MS then
            local target = getPedTarget and getPedTarget(localPlayer)
            local aimedPed = nil

            if isElement(target) and getElementType(target) == "ped" and getElementData(target, "crp_ia_npc") then
                aimedPed = target
            else
                local tx, ty, tz
                if getPedTargetEnd then
                    tx, ty, tz = getPedTargetEnd(localPlayer)
                end
                if tx then
                    for _, ped in ipairs(getElementsByType("ped", root, true)) do
                        if getElementData(ped, "crp_ia_npc") and not isPedDead(ped) and sameWorld(ped) then
                            local mode = getElementData(ped, "crp_ia_npc:mode")
                            if mode ~= "hostile" and mode ~= "collab" then
                                local px, py, pz = getElementPosition(ped)
                                if getDistanceBetweenPoints3D(tx, ty, tz, px, py, pz + 0.5) < 1.8 then
                                    aimedPed = ped
                                    break
                                end
                            end
                        end
                    end
                end
            end

            if isElement(aimedPed) then
                local mode = getElementData(aimedPed, "crp_ia_npc:mode")
                if mode ~= "hostile" and mode ~= "collab" then
                    lastAimReport = now
                    triggerServerEvent("crp_ia_npc:aimed", localPlayer, aimedPed)
                end
            end
        end
    end

    if combatActive and isElement(combatPed) and sameWorld(combatPed) then
        if isElement(focusPlayer) and not isPedDead(focusPlayer) then
            aimNpcAt(combatPed, focusPlayer)
        end
        if getTickCount() > fireUntil then
            setPedControlState(combatPed, "fire", false)
        end
    end
end)

addEventHandler("crp_ia_npc:pedReady", resourceRoot, function(ped)
    if isElement(ped) then
        npcPed = ped
    end
end)

addEventHandler("crp_ia_npc:react", resourceRoot, function(ped, kind, focus)
    if not isElement(ped) then
        -- compat firma vieja
        kind, focus, ped = ped, kind, findNpcPed()
    end
    if kind == "hostile" then
        combatActive = true
        combatPed = ped
        focusPlayer = focus
        if isElement(ped) then
            stopWalk(ped)
            ensureNpcWeapon(ped)
        end
    elseif kind == "collab" then
        if ped == combatPed then
            combatActive = false
            combatPed = nil
        end
        if isElement(ped) then
            stopWalk(ped)
        end
    end
end)

addEventHandler("crp_ia_npc:combatFocus", resourceRoot, function(ped, focus)
    if focus == nil and isElement(ped) and getElementType(ped) == "player" then
        -- firma vieja: (focus)
        focusPlayer = ped
        return
    end
    if isElement(ped) then
        combatPed = ped
    end
    focusPlayer = focus
end)

addEventHandler("crp_ia_npc:firePulse", resourceRoot, function(ped, target, shotId)
    if not isElement(ped) or getElementType(ped) ~= "ped" then
        target, shotId, ped = ped, target, findNpcPed()
    end
    if not isElement(ped) or not sameWorld(ped) then
        return
    end
    combatPed = ped
    fireUntil = getTickCount() + 180
    playRealShot(ped, target or focusPlayer)
end)

addEventHandler("crp_ia_npc:checkLos", resourceRoot, function(ped, shotId)
    if not isElement(ped) then
        ped = findNpcPed()
    end
    triggerServerEvent("crp_ia_npc:losResult", localPlayer, ped, shotId, hasLosToPlayer(ped, localPlayer) == true)
end)

addEventHandler("crp_ia_npc:combatStop", resourceRoot, function(ped)
    stopCombatVisual(ped or combatPed or findNpcPed())
end)

addEventHandler("crp_ia_npc:bulletHit", localPlayer, function(weaponId, bodypart)
    if playSoundFrontEnd then
        playSoundFrontEnd(3)
    end
end)

------------------------------------------------------------
-- Loot
------------------------------------------------------------

local lootHint = false
local lootBusy = false
local lastLootTry = 0

local function getLootableCorpse()
    local lootCfg = Config and Config.Reaction and Config.Reaction.loot
    if lootCfg and lootCfg.enabled == false then
        return nil
    end
    local maxDist = (lootCfg and tonumber(lootCfg.distance)) or 2.2
    local px, py, pz = getElementPosition(localPlayer)
    local best, bestD = nil, maxDist
    for _, ped in ipairs(getElementsByType("ped", root, true)) do
        if getElementData(ped, "crp_ia_npc:lootKeys") and isPedDead(ped) then
            if getElementInterior(ped) == getElementInterior(localPlayer)
                and getElementDimension(ped) == getElementDimension(localPlayer) then
                local x, y, z = getElementPosition(ped)
                local d = getDistanceBetweenPoints3D(px, py, pz, x, y, z)
                if d <= bestD then
                    best, bestD = ped, d
                end
            end
        end
    end
    return best
end

local function tryLootKeys()
    if lootBusy then
        return
    end
    if getElementData(localPlayer, "muerto") or isPedDead(localPlayer) then
        return
    end
    local now = getTickCount()
    if now - lastLootTry < 800 then
        return
    end
    lastLootTry = now
    local ped = getLootableCorpse()
    if not isElement(ped) then
        return
    end
    if getElementData(ped, "crp_ia_npc:beingLooted") then
        return
    end
    triggerServerEvent("crp_ia_npc:lootKeys", localPlayer, ped)
end

bindKey("e", "down", tryLootKeys)

addEventHandler("crp_ia_npc:lootHint", resourceRoot, function(show)
    lootHint = show == true
end)

addEventHandler("crp_ia_npc:lootProgress", resourceRoot, function(busy)
    lootBusy = busy == true
end)

addEventHandler("crp_ia_npc:openLootPanel", resourceRoot, function(lootBox)
    if not isElement(lootBox) then
        return
    end
    local inv = getResourceFromName("crp_inventory")
    if not inv or getResourceState(inv) ~= "running" then
        return
    end
    if exports.crp_inventory and exports.crp_inventory.OpenDropObjectPanel then
        exports.crp_inventory:OpenDropObjectPanel(lootBox)
    end
end)

addEventHandler("inventory:dropPanelClosed", localPlayer, function(closedDrop)
    triggerServerEvent("crp_ia_npc:closeLootPanel", localPlayer, closedDrop)
end)

addEventHandler("onClientRender", root, function()
    local ped = getLootableCorpse()
    if not isElement(ped) then
        return
    end
    if getElementData(ped, "crp_ia_npc:beingLooted") then
        local sx, sy = getScreenFromWorldPosition(getElementPosition(ped))
        if sx then
            dxDrawText("Alguien lo está revisando...", sx - 100, sy - 40, sx + 100, sy, tocolor(255, 180, 120, 220), 1.05, "default-bold", "center", "center")
        end
        return
    end
    local sx, sy = getScreenFromWorldPosition(getElementPosition(ped))
    if sx then
        dxDrawText("E - Revisar cuerpo", sx - 80, sy - 40, sx + 80, sy, tocolor(255, 220, 120, 220), 1.1, "default-bold", "center", "center")
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    triggerServerEvent("crp_ia_npc:clientReady", localPlayer)
    triggerServerEvent("crp_ia_npc:requestPed", localPlayer)
    setTimer(findNpcPed, 500, 8)
end)
