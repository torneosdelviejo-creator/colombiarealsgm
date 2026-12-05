-- Target de cr_target. El mapa usa sistema-radarT.
local function gpsTo(x, y, z)
    local res = getResourceFromName("sistema-radarT")
    if res and getResourceState(res) == "running" and exports["sistema-radarT"] and exports["sistema-radarT"].createGPSRoute then
        exports["sistema-radarT"]:createGPSRoute(localPlayer, x, y, z)
    end
end

local function gpsClear()
    local res = getResourceFromName("sistema-radarT")
    if res and getResourceState(res) == "running" and exports["sistema-radarT"] and exports["sistema-radarT"].clearRadarRoute then
        exports["sistema-radarT"]:clearRadarRoute()
    end
end

local function closeOption()
    return {
        id = "cerrar",
        label = "Cerrar",
        description = "Cerrar este menu",
        icon = "icon_close_action",
        danger = true,
    }
end

local function refreshProfiles()
    if not exports.cr_target or not exports.cr_target.registerTargetProfile then return end
    local working = getElementData(localPlayer, "milkjob >> working") == true
    local collecting = getElementData(localPlayer, "milkjob_collecting") == true
    local recruiter = { closeOption() }
    if working then
        table.insert(recruiter, 1, {
            id = "cancelar",
            label = "Cancelar trabajo",
            description = "Dejas el turno de lechero",
            icon = "icon_close_action",
            clientEvent = "lechero:targetCancel",
        })
    else
        table.insert(recruiter, 1, {
            id = "iniciar",
            label = "Iniciar trabajo",
            description = "Ordeña en el pasto y vende la leche",
            icon = "icon_info",
            clientEvent = "lechero:targetStart",
        })
    end
    table.insert(recruiter, #recruiter, {
        id = "comprar",
        label = "Comprar balde vacio",
        description = "$" .. tostring((CONFIG and CONFIG.emptyBottlePrice) or 20),
        icon = "icon_chevron",
        clientEvent = "lechero:targetBuy",
    })
    exports.cr_target:registerTargetProfile("lechero_encargado", {
        label = "Encargado",
        subtitle = "Granja lechera",
        headerIcon = "icon_info",
        maxDistance = 3.5,
        options = recruiter,
    })
    exports.cr_target:registerTargetProfile("lechero_comprador", {
        label = "Comprador de leche",
        subtitle = "Paga el balde lleno",
        headerIcon = "icon_info",
        maxDistance = 3.5,
        options = {
            {
                id = "vender",
                label = "Vender leche",
                description = "$" .. tostring((CONFIG and CONFIG.milkPrice) or 50) .. " por balde",
                icon = "icon_chevron",
                clientEvent = "lechero:targetSell",
            },
            closeOption(),
        },
    })
    local leading = getElementData(localPlayer, "milkjob:leading") == true
    local cowOptions = { closeOption() }
    if working and not collecting then
        if leading then
            table.insert(cowOptions, 1, {
                id = "soltar",
                label = "Soltar vaca",
                description = "Quitas el lazo y vuelve al pasto",
                icon = "icon_close_action",
                clientEvent = "lechero:targetUnleash",
            })
            table.insert(cowOptions, 1, {
                id = "ordenar",
                label = "Ordeñar vaca",
                description = "Solo si está en un puesto",
                icon = "icon_chevron",
                clientEvent = "lechero:targetMilk",
            })
        else
            table.insert(cowOptions, 1, {
                id = "enlazar",
                label = "Enlazar vaca",
                description = "La llevas del lazo hasta un puesto",
                icon = "icon_chevron",
                clientEvent = "lechero:targetLeash",
            })
        end
    end
    exports.cr_target:registerTargetProfile("lechero_vaca", {
        label = "Vaca",
        subtitle = working and "Ordeño" or "Inicia el turno con el encargado",
        headerIcon = "icon_info",
        maxDistance = 3.5,
        options = cowOptions,
    })
end

addEvent("lechero:targetStart", true)
addEventHandler("lechero:targetStart", root, function()
    triggerServerEvent("milkjob >> startJob", localPlayer)
end)
addEvent("lechero:targetCancel", true)
addEventHandler("lechero:targetCancel", root, function()
    triggerServerEvent("milkjob >> cancelJob", localPlayer)
end)
addEvent("lechero:targetBuy", true)
addEventHandler("lechero:targetBuy", root, function()
    triggerServerEvent("milkjob >> buyBottle", localPlayer)
end)
addEvent("lechero:targetSell", true)
addEventHandler("lechero:targetSell", root, function()
    triggerServerEvent("milkjob >> sellMilk", localPlayer)
end)
addEvent("lechero:targetMilk", true)
addEventHandler("lechero:targetMilk", root, function(element)
    triggerServerEvent("milkjob >> milkCow", localPlayer, element)
end)
addEvent("lechero:targetLeash", true)
addEventHandler("lechero:targetLeash", root, function(element)
    triggerServerEvent("milkjob >> leashCow", localPlayer, element)
end)
addEvent("lechero:targetUnleash", true)
addEventHandler("lechero:targetUnleash", root, function(element)
    triggerServerEvent("milkjob >> unleashCow", localPlayer, element)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    refreshProfiles()
    triggerServerEvent("milkjob:requestState", localPlayer)
end)
addEventHandler("onClientResourceStart", root, function(res)
    if res and getResourceName(res) == "cr_target" then
        refreshProfiles()
    end
end)
addEventHandler("onClientElementDataChange", localPlayer, function(key)
    if key == "milkjob >> working" or key == "milkjob_collecting" or key == "milkjob:leading" then
        refreshProfiles()
    end
end)

addEventHandler("milkjob:showAllCowBlips", root, function()
    local p = CONFIG and CONFIG.cowPasture
    if not p then return end
    gpsTo((p.minX + p.maxX) * 0.5, (p.minY + p.maxY) * 0.5, p.z)
end)
addEventHandler("milkjob:milkDone", root, function()
    refreshProfiles()
end)
addEvent("milkjob:markBuyer", true)
addEventHandler("milkjob:markBuyer", root, function()
    local b = CONFIG and CONFIG.buyerPos
    if b then gpsTo(b.x, b.y, b.z) end
end)
addEventHandler("milkjob:cancelled", root, function()
    gpsClear()
    refreshProfiles()
end)

addEventHandler("milkjob:startMilking", root, function(cow)
    if not isElement(cow) then return end
    local x,y=getElementPosition(localPlayer)
    local cx,cy=getElementPosition(cow)
    setElementRotation(localPlayer,0,0,math.deg(math.atan2(-(cx-x),cy-y)))
end)
addEventHandler('onClientPedDamage',resourceRoot,function() cancelEvent() end)
local mooNextAllowed = 0

local herd = {}

local function cowMooTick()
    if not CONFIG or not CONFIG.cowMooEnabled then return end
    local hearRadius = tonumber(CONFIG.cowMooHearRadius) or 140
    local now = getTickCount()
    if now < mooNextAllowed then return end
    mooNextAllowed = now + math.random(
        tonumber(CONFIG.cowMooNextMinMs) or 4000,
        tonumber(CONFIG.cowMooNextMaxMs) or 18000
    )

    local px, py, pz = getElementPosition(localPlayer)
    local candidates = {}
    for ped in pairs(herd) do
        if isElement(ped) and not getElementData(ped, "milkjob_milking") then
            local x, y, z = getElementPosition(ped)
            local d = getDistanceBetweenPoints3D(px, py, pz, x, y, z)
            if d <= hearRadius then
                candidates[#candidates + 1] = { ped = ped, dist = d }
            end
        end
    end
    if #candidates == 0 then return end

    table.sort(candidates, function(a, b) return a.dist < b.dist end)
    local topN = math.min(3, #candidates)
    local ped = candidates[math.random(topN)].ped
    local x, y, z = getElementPosition(ped)
    local res = getResourceName(getThisResource())
    local fname = (CONFIG and CONFIG.cowMooFile) or "cow_mooing.wav"
    local pathColon = ":" .. res .. "/" .. fname

    local snd = playSound3D(pathColon, x, y, z, false)
    if not isElement(snd) then
        snd = playSound3D(fname, x, y, z, false)
    end
    if isElement(snd) then
        setSoundMaxDistance(snd, hearRadius)
        setSoundMinDistance(snd, 12)
        setSoundVolume(snd, 1.0)
    else
        local px, py, pz = getElementPosition(localPlayer)
        local dist = getDistanceBetweenPoints3D(px, py, pz, x, y, z)
        if dist < 90 then
            local s2 = playSound(pathColon)
            if not isElement(s2) then s2 = playSound(fname) end
            if isElement(s2) then
                setSoundVolume(s2, math.max(0.08, 0.5 - dist / 200))
            end
        end
    end
end

setTimer(cowMooTick, tonumber(CONFIG and CONFIG.cowMooTickMs) or 1200, 0)

local function stopCowControls(ped)
    if not isElement(ped) then return end
    setPedControlState(ped, "forwards", false)
    setPedControlState(ped, "walk", false)
    setPedControlState(ped, "sprint", false)
end

local function walkCowToward(ped, x, y)
    local px, py = getElementPosition(ped)
    setPedCameraRotation(ped, math.deg(math.atan2(x - px, y - py)))
    setPedControlState(ped, "forwards", true)
    setPedControlState(ped, "walk", true)
    setPedControlState(ped, "sprint", false)
end

local function rememberCow(ped)
    if not isElement(ped) then return end
    local dest = getElementData(ped, "milkjob:walk")
    if type(dest) == "table" and dest[1] and dest[2] then
        herd[ped] = { dest[1], dest[2] }
    else
        herd[ped] = false
    end
end

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "ped" and getElementData(source, "milkjob_cow") then
        rememberCow(source)
    end
end)

addEventHandler("onClientElementStreamOut", root, function()
    if herd[source] ~= nil then
        stopCowControls(source)
        herd[source] = nil
    end
end)

addEventHandler("onClientElementDestroy", root, function()
    herd[source] = nil
end)

addEventHandler("onClientElementDataChange", root, function(key)
    if getElementType(source) ~= "ped" then return end
    if key == "milkjob_cow" then
        if getElementData(source, "milkjob_cow") and isElementStreamedIn(source) then
            rememberCow(source)
        else
            stopCowControls(source)
            herd[source] = nil
        end
    elseif key == "milkjob:walk" and herd[source] ~= nil then
        rememberCow(source)
        if not herd[source] then
            stopCowControls(source)
        end
    elseif key == "milkjob_milking" and getElementData(source, "milkjob_milking") then
        stopCowControls(source)
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    for _, ped in ipairs(getElementsByType("ped", root, true)) do
        if getElementData(ped, "milkjob_cow") then
            rememberCow(ped)
        end
    end
end)

setTimer(function()
    local px, py, pz = getElementPosition(localPlayer)
    for ped, dest in pairs(herd) do
        if not isElement(ped) then
            herd[ped] = nil
        elseif getElementData(ped, "milkjob:stall") or not dest or getElementData(ped, "milkjob_milking") then
            stopCowControls(ped)
            local stallIndex = tonumber(getElementData(ped, "milkjob:stall"))
            local stall = stallIndex and CONFIG and CONFIG.milkStalls and CONFIG.milkStalls[stallIndex]
            if stall then
                setPedAnimation(ped)
                setPedCameraRotation(ped, stall.rot)
            end
        else
            local x, y, z = getElementPosition(ped)
            if (px - x) ^ 2 + (py - y) ^ 2 + (pz - z) ^ 2 > 80 * 80 then
                stopCowControls(ped)
            else
                local dx, dy = dest[1] - x, dest[2] - y
                if dx * dx + dy * dy > 1.35 * 1.35 then
                    walkCowToward(ped, dest[1], dest[2])
                else
                    stopCowControls(ped)
                end
            end
        end
    end
end, 120, 0)

local leashed = {}
local ROPE = tocolor(92, 58, 33, 235)
local STALL_MARK = tocolor(239, 28, 49, 170)

local function trackLeash(ped)
    if not isElement(ped) then return end
    local leader = getElementData(ped, "milkjob:lead")
    if isElement(leader) then
        leashed[ped] = leader
    else
        leashed[ped] = nil
    end
end

addEventHandler("onClientElementDataChange", root, function(key)
    if key == "milkjob:lead" and getElementType(source) == "ped" then
        trackLeash(source)
    end
end)

local function boneOr(ped, bone, fallbackUp)
    local x, y, z = getPedBonePosition(ped, bone)
    if x and (x ~= 0 or y ~= 0 or z ~= 0) then
        return x, y, z
    end
    x, y, z = getElementPosition(ped)
    return x, y, z + fallbackUp
end

local LASSO_LEAD = {
    forward = 0.70,
    side = -0.04,
    up = 0.15,
    radius = 0.16,
    sag = 0.28,
    turn = 0,
}
local LASSO_STALL = {
    forward = 0.80,
    side = -0.12,
    up = 0.15,
    radius = 0.16,
    sag = 0.28,
    turn = 175,
}
local LASSO = LASSO_LEAD
local HITCH_LENGTH = 2.8
local lassoPanel = false
local lassoHits = {}
local lassoRows = {
    { key = "forward", label = "Adelante", min = -2.5, max = 2.5, step = 0.05 },
    { key = "side", label = "Lado", min = -1.2, max = 1.2, step = 0.02 },
    { key = "up", label = "Altura", min = 0.15, max = 2.4, step = 0.02 },
    { key = "radius", label = "Aro", min = 0.04, max = 0.55, step = 0.01 },
    { key = "sag", label = "Caida", min = 0, max = 1.2, step = 0.02 },
    { key = "turn", label = "Giro", min = -180, max = 180, step = 5 },
}
local screenW, screenH = guiGetScreenSize()

local function drawNeckLoop(x, y, z, rx, ry, rz, ux, uy, uz, radius)
    local prevx, prevy, prevz
    local firstx, firsty, firstz
    for i = 0, 7 do
        local a = (i / 8) * math.pi * 2
        local c, s = math.cos(a) * radius, math.sin(a) * radius
        local px = x + rx * c + ux * s
        local py = y + ry * c + uy * s
        local pz = z + rz * c + uz * s
        if prevx then
            dxDrawLine3D(prevx, prevy, prevz, px, py, pz, ROPE, 2)
        else
            firstx, firsty, firstz = px, py, pz
        end
        prevx, prevy, prevz = px, py, pz
    end
    if firstx then
        dxDrawLine3D(prevx, prevy, prevz, firstx, firsty, firstz, ROPE, 2)
    end
end

local function headingAxes(rot)
    local theta = math.rad(rot)
    local s, c = math.sin(theta), math.cos(theta)
    return s, c, 0, c, -s, 0
end

local function stallHeading(cow)
    local index = tonumber(getElementData(cow, "milkjob:stall"))
    local stall = index and CONFIG and CONFIG.milkStalls and CONFIG.milkStalls[index]
    if not stall then return end
    return stall.rot
end

local function lassoFor(cow)
    if cow and stallHeading(cow) then return LASSO_STALL end
    return LASSO_LEAD
end

local function cowFrame(cow)
    local cfg = lassoFor(cow)
    local ox, oy, oz = getElementPosition(cow)
    local fx, fy, fz = 0, 1, 0
    local rx, ry, rz = 1, 0, 0
    local parked = stallHeading(cow)
    if parked then
        setPedCameraRotation(cow, parked)
        fx, fy, fz, rx, ry, rz = headingAxes(parked + cfg.turn)
    else
        local m = getElementMatrix(cow)
        if m then
            fx, fy, fz = m[2][1], m[2][2], m[2][3]
            rx, ry, rz = m[1][1], m[1][2], m[1][3]
        end
    end
    local nx = ox + fx * cfg.forward + rx * cfg.side
    local ny = oy + fy * cfg.forward + ry * cfg.side
    local nz = oz + fz * cfg.forward + rz * cfg.side + cfg.up
    return nx, ny, nz, fx, fy, fz, rx, ry, rz, cfg
end

local function drawLineSag(ax, ay, az, bx, by, bz, sag)
    local px, py, pz = ax, ay, az
    for i = 1, 5 do
        local t = i / 5
        local x = ax + (bx - ax) * t
        local y = ay + (by - ay) * t
        local z = az + (bz - az) * t - math.sin(t * math.pi) * sag
        dxDrawLine3D(px, py, pz, x, y, z, ROPE, 2.2)
        px, py, pz = x, y, z
    end
end

local function drawRope(leader, cow)
    local hx, hy, hz = boneOr(leader, 25, 0.7)
    local nx, ny, nz, _, _, _, rx, ry, rz, cfg = cowFrame(cow)
    drawNeckLoop(nx, ny, nz, rx, ry, rz, 0, 0, 1, cfg.radius)
    drawLineSag(hx, hy, hz, nx, ny, nz, cfg.sag)
end

local function drawHitch(cow)
    local nx, ny, nz, fx, fy, fz, rx, ry, rz, cfg = cowFrame(cow)
    drawNeckLoop(nx, ny, nz, rx, ry, rz, 0, 0, 1, cfg.radius)
    local tx = nx + fx * HITCH_LENGTH
    local ty = ny + fy * HITCH_LENGTH
    local tz = nz - 0.35
    drawLineSag(nx, ny, nz, tx, ty, tz, cfg.sag)
    dxDrawLine3D(tx, ty, tz, tx, ty, tz - 0.55, ROPE, 2.2)
end

local function nearestCow()
    local px, py, pz = getElementPosition(localPlayer)
    local best, bestD = nil, 20 * 20
    for ped in pairs(herd) do
        if isElement(ped) then
            local x, y, z = getElementPosition(ped)
            local d = (x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2
            if d < bestD then
                best, bestD = ped, d
            end
        end
    end
    return best
end

local function drawLassoPreview()
    local cow = nearestCow()
    if not cow or leashed[cow] then return end
    if stallHeading(cow) then
        drawHitch(cow)
    else
        drawRope(localPlayer, cow)
    end
end

local function bindLassoPanel()
    local cow = nearestCow()
    if cow and stallHeading(cow) then
        LASSO = LASSO_STALL
    else
        LASSO = LASSO_LEAD
    end
end

local function drawLassoPanel()
    bindLassoPanel()
    lassoHits = {}
    local w, h = 292, 372
    local x = screenW - w - 22
    local y = math.floor(screenH * 0.18)
    dxDrawRectangle(x, y, w, h, tocolor(10, 10, 12, 235))
    dxDrawRectangle(x, y, w, 3, tocolor(239, 28, 49, 255))
    dxDrawText("Lazo", x + 14, y + 12, x + w - 14, y + 36, tocolor(255, 255, 255, 240), 1, "default-bold", "left", "center")
    dxDrawText(LASSO == LASSO_STALL and "Puesto" or "Llevando", x + 14, y + 12, x + w - 14, y + 36, tocolor(180, 180, 180, 220), 1, "default", "right", "center")
    local rowY = y + 48
    for i = 1, #lassoRows do
        local row = lassoRows[i]
        dxDrawText(row.label, x + 14, rowY, x + 110, rowY + 28, tocolor(220, 220, 220, 230), 1, "default", "left", "center")
        local minusX = x + 118
        local plusX = x + w - 42
        dxDrawRectangle(minusX, rowY, 28, 28, tocolor(28, 28, 32, 255))
        dxDrawRectangle(plusX, rowY, 28, 28, tocolor(28, 28, 32, 255))
        dxDrawText("-", minusX, rowY, minusX + 28, rowY + 28, tocolor(239, 28, 49, 255), 1, "default-bold", "center", "center")
        dxDrawText("+", plusX, rowY, plusX + 28, rowY + 28, tocolor(239, 28, 49, 255), 1, "default-bold", "center", "center")
        local shown = row.key == "turn" and string.format("%.0f", LASSO[row.key]) or string.format("%.2f", LASSO[row.key])
        dxDrawText(shown, minusX + 28, rowY, plusX, rowY + 28, tocolor(255, 255, 255, 240), 1, "default-bold", "center", "center")
        lassoHits[#lassoHits + 1] = { x = minusX, y = rowY, w = 28, h = 28, act = "sub", row = row }
        lassoHits[#lassoHits + 1] = { x = plusX, y = rowY, w = 28, h = 28, act = "add", row = row }
        rowY = rowY + 40
    end
    local btnW = (w - 36) / 2
    local btnY = y + h - 46
    dxDrawRectangle(x + 12, btnY, btnW, 32, tocolor(34, 219, 119, 255))
    dxDrawRectangle(x + 24 + btnW, btnY, btnW, 32, tocolor(239, 28, 49, 255))
    dxDrawText("Copiar", x + 12, btnY, x + 12 + btnW, btnY + 32, tocolor(10, 10, 12, 255), 1, "default-bold", "center", "center")
    dxDrawText("Cerrar", x + 24 + btnW, btnY, x + 24 + btnW + btnW, btnY + 32, tocolor(255, 255, 255, 255), 1, "default-bold", "center", "center")
    lassoHits[#lassoHits + 1] = { x = x + 12, y = btnY, w = btnW, h = 32, act = "copy" }
    lassoHits[#lassoHits + 1] = { x = x + 24 + btnW, y = btnY, w = btnW, h = 32, act = "close" }
end

addEventHandler("onClientRender", root, function()
    local px, py, pz = getElementPosition(localPlayer)
    for cow, leader in pairs(leashed) do
        if not isElement(cow) or not isElement(leader) then
            leashed[cow] = nil
        else
            local cx, cy, cz = getElementPosition(cow)
            if (cx - px) ^ 2 + (cy - py) ^ 2 + (cz - pz) ^ 2 < 45 * 45 then
                if stallHeading(cow) then
                    drawHitch(cow)
                else
                    drawRope(leader, cow)
                end
            end
        end
    end
    if lassoPanel then
        drawLassoPreview()
        drawLassoPanel()
    end
    if getElementData(localPlayer, "milkjob:leading") ~= true then return end
    local stalls = CONFIG and CONFIG.milkStalls
    if not stalls then return end
    for i = 1, #stalls do
        local s = stalls[i]
        if (s.x - px) ^ 2 + (s.y - py) ^ 2 < 40 * 40 then
            local prevx, prevy
            for k = 0, 8 do
                local a = (k / 8) * math.pi * 2
                local x = s.x + math.cos(a) * 0.5
                local y = s.y + math.sin(a) * 0.5
                if prevx then
                    dxDrawLine3D(prevx, prevy, s.z + 0.06, x, y, s.z + 0.06, STALL_MARK, 2)
                end
                prevx, prevy = x, y
            end
        end
    end
end)

addCommandHandler("lazo", function()
    lassoPanel = not lassoPanel
    showCursor(lassoPanel)
end)

addEventHandler("onClientClick", root, function(button, state)
    if not lassoPanel or button ~= "left" or state ~= "down" then return end
    bindLassoPanel()
    local cx, cy = getCursorPosition()
    if not cx then return end
    cx, cy = cx * screenW, cy * screenH
    for i = 1, #lassoHits do
        local hit = lassoHits[i]
        if cx >= hit.x and cx <= hit.x + hit.w and cy >= hit.y and cy <= hit.y + hit.h then
            if hit.act == "add" or hit.act == "sub" then
                local row = hit.row
                local value = LASSO[row.key] + (hit.act == "add" and row.step or -row.step)
                if row.key == "turn" then
                    value = (value + 180) % 360 - 180
                elseif value < row.min then
                    value = row.min
                elseif value > row.max then
                    value = row.max
                end
                LASSO[row.key] = value
            elseif hit.act == "copy" then
                local text = string.format(
                    "forward=%.2f side=%.2f up=%.2f radius=%.2f sag=%.2f turn=%.0f",
                    LASSO.forward, LASSO.side, LASSO.up, LASSO.radius, LASSO.sag, LASSO.turn
                )
                setClipboard(text)
                outputChatBox("Lazo copiado: " .. text, 34, 219, 119)
            elseif hit.act == "close" then
                lassoPanel = false
                showCursor(false)
            end
            return
        end
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if lassoPanel then
        showCursor(false)
    end
end)

