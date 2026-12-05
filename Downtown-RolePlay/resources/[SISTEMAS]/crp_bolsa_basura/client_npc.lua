--[[ NPC basurero: anim idle crp_anims_02 (IDLE_stance) en cliente ]]

local NPC_CFG = (BASURERO_JOB and BASURERO_JOB.Npc) or {}
local IDLE_BLOCK = tostring(NPC_CFG.idleBlock or "ped")
local IDLE_ANIM = tostring(NPC_CFG.idleAnim or "IDLE_stance")
local REFRESH_MS = 2500

local function applyCrpAnims(ped)
    local res = getResourceFromName("crp_anims_02")
    if res and getResourceState(res) == "running" then
        pcall(function()
            exports.crp_anims_02:replaceAnimationsForPlayer(ped)
        end)
    end
end

local function applyNpcIdle(ped)
    if not isElement(ped) or getElementType(ped) ~= "ped" then
        return
    end
    if getElementData(ped, "crp_bolsa_basura:npc") ~= true then
        return
    end

    applyCrpAnims(ped)
    local block, anim = getPedAnimation(ped)
    if block ~= IDLE_BLOCK or anim ~= IDLE_ANIM then
        setPedAnimation(ped, IDLE_BLOCK, IDLE_ANIM, -1, true, false, false, false)
    end
end

local function scanJobNpcs()
    for _, ped in ipairs(getElementsByType("ped", root, true)) do
        applyNpcIdle(ped)
    end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    scanJobNpcs()
    setTimer(scanJobNpcs, REFRESH_MS, 0)
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "ped" then
        applyNpcIdle(source)
    end
end)

addEventHandler("onClientElementDataChange", root, function(key)
    if key == "crp_bolsa_basura:npc" and getElementType(source) == "ped" then
        applyNpcIdle(source)
    end
end)

addEventHandler("onClientResourceStart", root, function(res)
    if res and getResourceName(res) == "crp_anims_02" then
        setTimer(scanJobNpcs, 500, 1)
    end
end)
