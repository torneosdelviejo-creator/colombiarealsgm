-------------------------------------------------
-- 🔥 DATA
-------------------------------------------------
local robbing = false
local robPed = nil

local robStart = 0
local robTime = 0

local sx, sy =
    guiGetScreenSize()

local loadingTex =
    dxCreateTexture(
        "modules/sistema_robo/files/loading.png",
        "argb",
        true,
        "clamp"
    )

local ROB_MAX_DIST = 10
local NPC_LABEL_DIST = 25
local NPC_CHECK_MS = 500

local robberyPeds = {}
local nearbyRobberyPeds = {}
local npcLabelRenderActive = false
local progressRenderActive = false
local policeRenderActive = false

local syncNpcLabelRender
local syncProgressRender
local syncPoliceRender

-------------------------------------------------
-- 🔥 FONT
-------------------------------------------------
local font =
    dxCreateFont(
        "modules/sistema_robo/files/font.ttf",
        11
    ) or "default-bold"

local fontSmall =
    dxCreateFont(
        "modules/sistema_robo/files/font.ttf",
        8
    ) or "default"

-------------------------------------------------
-- 🔥 DISPARAR CERCA
-------------------------------------------------
addEventHandler(
    "onClientPlayerWeaponFire",
    localPlayer,

    function()

        -------------------------------------------------
        -- 🔥 YA ROBANDO
        -------------------------------------------------
        if robbing then
            return
        end

        -------------------------------------------------
        -- 🔥 POS PLAYER
        -------------------------------------------------
        local px, py, pz =
            getElementPosition(
                localPlayer
            )

        -------------------------------------------------
        -- 🔥 BUSCAR NPCS
        -------------------------------------------------
        for ped in pairs(robberyPeds) do

            if isElement(ped)
            and getElementData(
                ped,
                "storeRobbery:npc"
            ) then

                local x, y, z =
                    getElementPosition(ped)

                local dist =
                    getDistanceBetweenPoints3D(
                        px, py, pz,
                        x, y, z
                    )

                -------------------------------------------------
                -- 🔥 CERCA
                -------------------------------------------------
                if dist <= 8 then

                    triggerServerEvent(
                        "storeRobbery:start",
                        localPlayer,
                        ped
                    )

                    break
                end
            end
        end
    end
)

-------------------------------------------------
-- 🔥 SONIDO TIMBRE
-------------------------------------------------
addEvent(
    "storeRobbery:ring",
    true
)

addEventHandler(
    "storeRobbery:ring",
    root,

    function(ped)

        if not isElement(ped) then
            return
        end

        local x, y, z =
            getElementPosition(ped)

        local sound =
            playSound3D(
                "modules/sistema_robo/timbre.mp3",
                x,
                y,
                z,
                false
            )

        setSoundMaxDistance(
            sound,
            40
        )

        setSoundVolume(
            sound,
            0.5
        )
    end
)

-------------------------------------------------
-- 🔥 EMPEZAR ROBO
-------------------------------------------------
addEvent(
    "storeRobbery:progress",
    true
)

addEventHandler(
    "storeRobbery:progress",
    root,

    function(ped, time)

        robbing = true

        robPed = ped

        robStart =
            getTickCount()

        robTime = time
        syncProgressRender()
    end
)

-------------------------------------------------
-- 🔥 TERMINAR
-------------------------------------------------
addEvent(
    "storeRobbery:finish",
    true
)

addEventHandler(
    "storeRobbery:finish",
    root,

    function()

        robbing = false
        robPed = nil
        syncProgressRender()
    end
)

-------------------------------------------------
-- 🔥 DRAW LOCAL (no choca con crp_conquistas)
-- conquistas redefine dxDrawRoundedRectangle global
-- con color en tabla {r,g,b,a}; tocolor() rompe el render.
-------------------------------------------------
local function drawRoboRoundedRect(x, y, w, h, color, radius)
    radius = math.max(0, math.min(radius or 0, math.floor(math.min(w, h) / 2)))
    if radius <= 0 or w < 2 or h < 2 then
        dxDrawRectangle(x, y, w, h, color)
        return
    end

    dxDrawRectangle(x + radius, y, w - radius * 2, h, color)
    dxDrawRectangle(x, y + radius, radius, h - radius * 2, color)
    dxDrawRectangle(x + w - radius, y + radius, radius, h - radius * 2, color)

    dxDrawCircle(x + radius, y + radius, radius, 180, 270, color, color, 8)
    dxDrawCircle(x + w - radius, y + radius, radius, 270, 360, color, color, 8)
    dxDrawCircle(x + w - radius, y + h - radius, radius, 0, 90, color, color, 8)
    dxDrawCircle(x + radius, y + h - radius, radius, 90, 180, color, color, 8)
end

local function trackRobberyPed(ped)
    if isElement(ped) and getElementType(ped) == "ped" and getElementData(ped, "storeRobbery:npc") then
        robberyPeds[ped] = true
    end
end

local function untrackRobberyPed(ped)
    robberyPeds[ped] = nil
    nearbyRobberyPeds[ped] = nil
end

local function renderNpcRobberyLabels()
    if CrpMiscPerf and CrpMiscPerf.shouldRun and not CrpMiscPerf.shouldRun("crp_misc.robo.npc_labels", 1) then
        return
    end

    local px, py, pz = getElementPosition(localPlayer)

    for ped in pairs(nearbyRobberyPeds) do
        if not isElement(ped) then
            nearbyRobberyPeds[ped] = nil
        else
            local x, y, z = getElementPosition(ped)
            local dist = getDistanceBetweenPoints3D(px, py, pz, x, y, z)

            if dist <= NPC_LABEL_DIST then
                local sx3, sy3 = getScreenFromWorldPosition(x, y, z + 1.05)

                if sx3 and sy3 then
                    local alpha = math.floor(math.max(0, math.min(220, 220 - (dist * 7))))
                    local label = getElementData(ped, "storeRobbery:robbing") and "Robando..." or "Tienda Robar"
                    local r, g, b = 235, 235, 235

                    if getElementData(ped, "storeRobbery:robbing") then
                        r, g, b = 220, 90, 90
                    end

                    dxDrawText(
                        label,
                        sx3 + 1, sy3 + 1, sx3 + 1, sy3 + 1,
                        tocolor(0, 0, 0, math.floor(alpha * 0.7)),
                        1, fontSmall, "center", "bottom",
                        false, false, false, true
                    )
                    dxDrawText(
                        label,
                        sx3, sy3, sx3, sy3,
                        tocolor(r, g, b, alpha),
                        1, fontSmall, "center", "bottom",
                        false, false, false, true
                    )
                end
            else
                nearbyRobberyPeds[ped] = nil
            end
        end
    end

    if next(nearbyRobberyPeds) == nil then
        syncNpcLabelRender()
    end
end

syncNpcLabelRender = function()
    local any = next(nearbyRobberyPeds) ~= nil
    if any and not npcLabelRenderActive then
        npcLabelRenderActive = true
        addEventHandler("onClientRender", root, renderNpcRobberyLabels)
    elseif not any and npcLabelRenderActive then
        npcLabelRenderActive = false
        removeEventHandler("onClientRender", root, renderNpcRobberyLabels)
    end
end

local function checkNearbyRobberyNpcs()
    local px, py, pz = getElementPosition(localPlayer)
    local any = false

    for ped in pairs(robberyPeds) do
        if not isElement(ped) then
            robberyPeds[ped] = nil
            nearbyRobberyPeds[ped] = nil
        else
            local x, y, z = getElementPosition(ped)
            if getDistanceBetweenPoints3D(px, py, pz, x, y, z) <= NPC_LABEL_DIST then
                nearbyRobberyPeds[ped] = true
                any = true
            else
                nearbyRobberyPeds[ped] = nil
            end
        end
    end

    syncNpcLabelRender()
end

addEventHandler("onClientElementStreamIn", root, function()
    trackRobberyPed(source)
end)

addEventHandler("onClientElementStreamOut", root, function()
    untrackRobberyPed(source)
end)

addEventHandler("onClientElementDestroy", root, function()
    untrackRobberyPed(source)
end)

addEventHandler("onClientElementDataChange", root, function(dataName)
    if dataName ~= "storeRobbery:npc" or getElementType(source) ~= "ped" then
        return
    end
    if getElementData(source, "storeRobbery:npc") then
        trackRobberyPed(source)
    else
        untrackRobberyPed(source)
    end
end)

for _, ped in ipairs(getElementsByType("ped", root, true)) do
    trackRobberyPed(ped)
end

setTimer(checkNearbyRobberyNpcs, NPC_CHECK_MS, 0)

-------------------------------------------------
-- 🔥 PROGRESS: loading + barra estilo conquistas
-- slot crp_perf: crp_misc.robo.progress (everyN=1, UI activa)
-------------------------------------------------
local function renderRobProgress()
    if not robbing then
        syncProgressRender()
        return
    end

    if CrpMiscPerf and CrpMiscPerf.shouldRun and not CrpMiscPerf.shouldRun("crp_misc.robo.progress", 1) then
        return
    end

    if not isElement(robPed) then
        robbing = false
        robPed = nil
        syncProgressRender()
        return
    end

    local px, py, pz = getElementPosition(localPlayer)
    local x, y, z = getElementPosition(robPed)
    local dist = getDistanceBetweenPoints3D(px, py, pz, x, y, z)

    if dist > ROB_MAX_DIST then
        triggerServerEvent("storeRobbery:cancel", localPlayer, robPed)
        robbing = false
        robPed = nil
        syncProgressRender()
        return
    end

    local elapsed = getTickCount() - robStart
    local progress = math.min(1, elapsed / math.max(1, robTime))
    local remainSec = math.max(0, math.ceil((robTime - elapsed) / 1000))
    local timeText = string.format("%d:%02d", math.floor(remainSec / 60), remainSec % 60)

    local sc = math.min(sx / 1920, sy / 1080)
    local padding = math.floor(10 * sc)
    local bottomOffset = math.floor(70 * sc)

    local spinSize = math.floor(26 * sc)
    local gap = math.floor(10 * sc)
    local bw = math.floor(280 * sc)
    local bh = math.floor(46 * sc)
    local radius = math.floor(10 * sc)

    local totalW = spinSize + gap + bw
    local groupX = (sx - totalW) / 2
    local groupY = sy - bh - padding - bottomOffset

    local spinX = groupX
    local spinY = groupY + (bh - spinSize) / 2
    local bx = groupX + spinSize + gap
    local by = groupY

    if isElement(loadingTex) then
        dxDrawImage(
            spinX, spinY, spinSize, spinSize,
            loadingTex,
            (getTickCount() / 8) % 360,
            0, 0,
            tocolor(255, 255, 255, 230),
            true
        )
    end

    drawRoboRoundedRect(bx, by, bw, bh, tocolor(25, 25, 25, 215), radius)
    dxDrawRectangle(bx + radius, by, bw - radius * 2, 1, tocolor(255, 255, 255, 55))
    dxDrawRectangle(bx + radius, by + bh - 1, bw - radius * 2, 1, tocolor(255, 255, 255, 30))
    dxDrawRectangle(bx, by + radius, 1, bh - radius * 2, tocolor(255, 255, 255, 28))
    dxDrawRectangle(bx + bw - 1, by + radius, 1, bh - radius * 2, tocolor(255, 255, 255, 28))

    local padX = math.floor(12 * sc)
    dxDrawText(
        "Robando tienda",
        bx + padX, by + math.floor(6 * sc),
        bx + bw - padX, by + math.floor(24 * sc),
        tocolor(255, 255, 255, 220),
        1, fontSmall, "left", "center"
    )
    dxDrawText(
        timeText,
        bx + padX, by + math.floor(6 * sc),
        bx + bw - padX, by + math.floor(24 * sc),
        tocolor(255, 255, 255, 140),
        1, fontSmall, "right", "center"
    )

    local barX = bx + padX
    local barW = bw - padX * 2
    local barH = math.max(4, math.floor(5 * sc))
    local barY = by + bh - barH - math.floor(9 * sc)
    local barR = math.max(2, math.floor(barH / 2))

    drawRoboRoundedRect(barX, barY, barW, barH, tocolor(255, 255, 255, 35), barR)
    local fillW = math.max(2, barW * progress)
    drawRoboRoundedRect(barX, barY, fillW, barH, tocolor(255, 255, 255, 210), barR)
end

syncProgressRender = function()
    if robbing and not progressRenderActive then
        progressRenderActive = true
        addEventHandler("onClientRender", root, renderRobProgress)
    elseif not robbing and progressRenderActive then
        progressRenderActive = false
        removeEventHandler("onClientRender", root, renderRobProgress)
    end
end


-------------------------------------------------
-- 🔥 POLICE HUD
-------------------------------------------------
local policeStart = 0
local policeTime = 0
local showPoliceHUD = false

-------------------------------------------------
-- 🔥 MOSTRAR
-------------------------------------------------
addEvent(
    "storeRobbery:showPolice",
    true
)

addEventHandler(
    "storeRobbery:showPolice",
    root,

    function(time)

        policeStart =
            getTickCount()

        policeTime =
            time

        showPoliceHUD = true
        syncPoliceRender()
    end
)

-------------------------------------------------
-- 🔥 OCULTAR
-------------------------------------------------
addEvent(
    "storeRobbery:hidePolice",
    true
)

addEventHandler(
    "storeRobbery:hidePolice",
    root,

    function()

        showPoliceHUD = false
        syncPoliceRender()
    end
)

-------------------------------------------------
-- 🔥 RENDER HUD — slot crp_perf: crp_misc.robo.police_hud (everyN=1)
-------------------------------------------------
local policeFont =
    dxCreateFont(
        "modules/sistema_robo/files/font.ttf",
        10
    ) or "default-bold"

local function renderPoliceHud()
    if not showPoliceHUD then
        syncPoliceRender()
        return
    end

    if CrpMiscPerf and CrpMiscPerf.shouldRun and not CrpMiscPerf.shouldRun("crp_misc.robo.police_hud", 1) then
        return
    end

    local elapsed = getTickCount() - policeStart
    local remain = math.max(0, policeTime - elapsed)

    if remain <= 0 then
        showPoliceHUD = false
        syncPoliceRender()
        return
    end

    local seconds = math.floor(remain / 1000)
    local minutes = math.floor(seconds / 60)
    seconds = seconds % 60

    local timerText = string.format("%02d:%02d", minutes, seconds)
    local w, h = 155, 32
    local x = (sx - w) / 2
    local y = sy - 75

    drawRoboRoundedRect(x - 2, y - 2, w + 4, h + 4, tocolor(0, 0, 0, 130), 8)
    drawRoboRoundedRect(x, y, w, h, tocolor(38, 38, 38, 240), 8)
    drawRoboRoundedRect(x, y, w, h, tocolor(180, 35, 35, 35), 8)

    dxDrawImage(
        x + 8, y + 6, 20, 20,
        "font/logo.png",
        0, 0, 0,
        tocolor(255, 255, 255, 255)
    )

    dxDrawText(
        "PD GPS • "..timerText,
        x + 36, y, x + w, y + h,
        tocolor(235, 235, 235, 255),
        1, policeFont, "left", "center"
    )
end

syncPoliceRender = function()
    if showPoliceHUD and not policeRenderActive then
        policeRenderActive = true
        addEventHandler("onClientRender", root, renderPoliceHud)
    elseif not showPoliceHUD and policeRenderActive then
        policeRenderActive = false
        removeEventHandler("onClientRender", root, renderPoliceHud)
    end
end

addEventHandler("onClientResourceStop", resourceRoot, function()
    if npcLabelRenderActive then
        removeEventHandler("onClientRender", root, renderNpcRobberyLabels)
    end
    if progressRenderActive then
        removeEventHandler("onClientRender", root, renderRobProgress)
    end
    if policeRenderActive then
        removeEventHandler("onClientRender", root, renderPoliceHud)
    end
end)