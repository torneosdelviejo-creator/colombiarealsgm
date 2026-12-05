local NPC = (BASURERO_NEW and BASURERO_NEW.Npc) or {}
local IDLE_BLOCK = tostring(NPC.idleBlock or "ped")
local IDLE_ANIM = tostring(NPC.idleAnim or "IDLE_stance")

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
    if getElementData(ped, "crp_basurero_new:npc") ~= true then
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
    setTimer(scanJobNpcs, 2500, 0)
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "ped" then
        applyNpcIdle(source)
    end
end)

addEventHandler("onClientElementDataChange", root, function(key)
    if key == "crp_basurero_new:npc" and getElementType(source) == "ped" then
        applyNpcIdle(source)
    end
end)

addEventHandler("onClientResourceStart", root, function(res)
    if res and getResourceName(res) == "crp_anims_02" then
        setTimer(scanJobNpcs, 500, 1)
    end
end)
