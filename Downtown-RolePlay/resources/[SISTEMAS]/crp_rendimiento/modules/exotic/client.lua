local function cfg()
    return (type(ExoticConfig) == "table" and ExoticConfig) or {}
end

local sw, sh = guiGetScreenSize()
local sc = math.min(sw / 1920, sh / 1080)

local logo = dxCreateTexture((ExoticRoot or "") .. "assets/logo.png") or dxCreateTexture((ExoticRoot or "") .. "assets/logo.jpg")
local fontTitle, fontBody, fontHud, fontDist

local job
local panel
local panelKind
local gpsBlip
local gpsTarget
local renderOn = false
local gpsSegs = { x = {}, y = {}, z = {} }
local gpsN = 0
local gpsTimer = nil
local hitMarkers = {}
local GPS_REBUILD_MS = 420
local GPS_COL = tocolor(255, 90, 160, 220)
local GPS_COL_END = tocolor(255, 55, 120, 220)
local nearPeds = {}
local nearTimer = nil

local ACCENT = { 180, 255, 70 }
local INK = { 245, 247, 248 }

local function fs(n)
    return math.max(8, math.floor(n * sc + 0.5))
end

local function interactRange()
    return tonumber(cfg().interactRange) or 12
end

local function fonts()
    if not isElement(fontTitle) then
        fontTitle = dxCreateFont(":items/font/sfprodisplay-bold.ttf", fs(16)) or "default-bold"
    end
    if not isElement(fontBody) then
        fontBody = dxCreateFont(":items/font/sfprodisplay-bold.ttf", fs(12)) or "default-bold"
    end
    if not isElement(fontHud) then
        fontHud = dxCreateFont(":items/font/sfprodisplay-bold.ttf", fs(20)) or "default-bold"
    end
    if not fontDist or (type(fontDist) == "userdata" and not isElement(fontDist)) then
        fontDist = dxCreateFont((ExoticRoot or "") .. "assets/pricedown.ttf", fs(34))
            or dxCreateFont((PbRoot or "") .. "assets/fonts/pricedown.ttf", fs(34))
            or dxCreateFont(":items/font/sfprodisplay-bold.ttf", fs(28))
            or "pricedown"
    end
end

local roundCache = {}
local function roundedRect(x, y, w, h, radius, color)
    local wf = math.max(1, math.floor(w + 0.5))
    local hf = math.max(1, math.floor(h + 0.5))
    local rx = math.min(radius or 12, wf / 2, hf / 2)
    local key = wf .. ":" .. hf .. ":" .. string.format("%.2f", rx)
    local tex = roundCache[key]
    if (not tex or not isElement(tex)) and type(svgCreate) == "function" then
        local markup = string.format(
            '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d"><rect width="%d" height="%d" rx="%s" fill="#FFFFFF"/></svg>',
            wf, hf, wf, hf, rx
        )
        tex = svgCreate(wf, hf, markup)
        roundCache[key] = tex
    end
    if tex and isElement(tex) then
        dxDrawImage(x, y, w, h, tex, 0, 0, 0, color, true)
    else
        dxDrawRectangle(x, y, w, h, color, true)
    end
end

local function cursorOn(x, y, w, h)
    if not isCursorShowing() then
        return false
    end
    local cx, cy = getCursorPosition()
    if not cx then
        return false
    end
    cx, cy = cx * sw, cy * sh
    return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

local function panelBox()
    local w, h = 420 * sc, 250 * sc
    local x, y = (sw - w) / 2, (sh - h) / 2
    return x, y, w, h
end

local function setPanel(kind)
    panelKind = kind
    panel = kind ~= nil
    showCursor(panel)
end

local function setRadarGps(x, y, z)
    local res = getResourceFromName("sistema-radarT")
    if not res or getResourceState(res) ~= "running" then
        return
    end
    pcall(function()
        exports["sistema-radarT"]:createGPSRoute(localPlayer, x, y, z or 0)
    end)
end

local function clearRadarGps()
    local res = getResourceFromName("sistema-radarT")
    if not res or getResourceState(res) ~= "running" then
        return
    end
    pcall(function()
        exports["sistema-radarT"]:clearRadarRoute()
    end)
end

local function clearHitMarker()
    for i = 1, #hitMarkers do
        if isElement(hitMarkers[i]) then
            destroyElement(hitMarkers[i])
        end
    end
    hitMarkers = {}
end

local function updateHitMarker()
    clearHitMarker()
    if not job or not job.gps or not job.gps.x then
        return
    end
    if job.state ~= "hit" and job.state ~= "return" then
        return
    end
    local x, y, z = job.gps.x, job.gps.y, job.gps.z
    for i = 0, 3 do
        local m = createMarker(x, y, z - 1.0 + i * 2.15, "checkpoint", 6.0, 220, 20, 20, 165)
        if m then
            hitMarkers[#hitMarkers + 1] = m
        end
    end
end

local function hitDistLabel()
    if not job or not job.gps or (job.state ~= "hit" and job.state ~= "return") then
        return
    end
    local veh = getPedOccupiedVehicle(localPlayer)
    local px, py, pz
    if veh then
        px, py, pz = getElementPosition(veh)
    else
        px, py, pz = getElementPosition(localPlayer)
    end
    local dist = getDistanceBetweenPoints3D(px, py, pz, job.gps.x, job.gps.y, job.gps.z)
    local sx, sy = getScreenFromWorldPosition(job.gps.x, job.gps.y, job.gps.z + 4.2, 0.12)
    if not sx then
        return
    end
    local txt = ("Te falta %dm"):format(math.floor(dist + 0.5))
    local f = fontDist or fontHud or "default-bold"
    dxDrawText(txt, sx - 158, sy - 20, sx + 162, sy + 22, tocolor(0, 0, 0, 200), 1, f, "center", "center", false, false, false, true)
    dxDrawText(txt, sx - 160, sy - 22, sx + 160, sy + 20, tocolor(255, 95, 155, 255), 1, f, "center", "center", false, false, false, true)
end

local function clearGps()
    if isElement(gpsBlip) then
        destroyElement(gpsBlip)
    end
    gpsBlip, gpsTarget = nil, nil
    gpsN = 0
    if isTimer(gpsTimer) then
        killTimer(gpsTimer)
        gpsTimer = nil
    end
    clearRadarGps()
    clearHitMarker()
end

local function gpsDest()
    if job and job.holding then
        for _, v in ipairs(getElementsByType("vehicle", root, true)) do
            if getElementData(v, "exotic:owner") == localPlayer then
                local x, y, z = getElementPosition(v)
                return x, y, z
            end
        end
    end
    if gpsTarget and gpsTarget.x then
        return gpsTarget.x, gpsTarget.y, gpsTarget.z
    end
end

local function rebuildGps()
    gpsN = 0
    if not job then
        return
    end
    local dx, dy, dz = gpsDest()
    if not dx then
        return
    end
    local veh = getPedOccupiedVehicle(localPlayer)
    local px, py, pz
    if veh then
        px, py, pz = getElementPosition(veh)
    else
        px, py, pz = getElementPosition(localPlayer)
    end
    local dist2 = getDistanceBetweenPoints2D(px, py, dx, dy)
    local dist3 = getDistanceBetweenPoints3D(px, py, pz, dx, dy, dz)
    if dist3 < 3 then
        return
    end
    local n = dist2 < 40 and 6 or (dist2 < 120 and 8 or 10)
    local probeZ = math.max(pz, dz) + 12
    for i = 1, n do
        local t = i / n
        local x = px + (dx - px) * t
        local y = py + (dy - py) * t
        local gz = getGroundPosition(x, y, probeZ)
        if type(gz) ~= "number" or gz < -50 then
            gz = pz + (dz - pz) * t
        end
        gpsSegs.x[i] = x
        gpsSegs.y[i] = y
        gpsSegs.z[i] = gz + 0.22
    end
    gpsN = n
end

local function syncGpsTimer()
    if job and gpsTarget then
        if not isTimer(gpsTimer) then
            rebuildGps()
            gpsTimer = setTimer(rebuildGps, GPS_REBUILD_MS, 0)
        else
            rebuildGps()
        end
    elseif isTimer(gpsTimer) then
        killTimer(gpsTimer)
        gpsTimer = nil
        gpsN = 0
    end
end

local function drawGpsLine()
    if gpsN < 1 or not job then
        return
    end
    local veh = getPedOccupiedVehicle(localPlayer)
    local px, py, pz
    if veh then
        px, py, pz = getElementPosition(veh)
    else
        px, py, pz = getElementPosition(localPlayer)
    end
    dxDrawLine3D(px, py, pz + 0.32, gpsSegs.x[1], gpsSegs.y[1], gpsSegs.z[1], GPS_COL, 4.2)
    for i = 1, gpsN - 1 do
        dxDrawLine3D(gpsSegs.x[i], gpsSegs.y[i], gpsSegs.z[i], gpsSegs.x[i + 1], gpsSegs.y[i + 1], gpsSegs.z[i + 1], GPS_COL, 4.2)
    end
    local i = gpsN
    dxDrawLine3D(gpsSegs.x[i], gpsSegs.y[i], gpsSegs.z[i], gpsSegs.x[i], gpsSegs.y[i], gpsSegs.z[i] + 1.6, GPS_COL_END, 2.6)
end

local function refreshNearPeds()
    nearPeds = {}
    if not job and not panel then
        return
    end
    local px, py, pz = getElementPosition(localPlayer)
    for _, ped in ipairs(getElementsByType("ped", root, true)) do
        local kind = getElementData(ped, "exotic:kind")
        if kind then
            local x, y, z = getElementPosition(ped)
            if getDistanceBetweenPoints3D(px, py, pz, x, y, z) <= 18 then
                nearPeds[#nearPeds + 1] = { ped = ped, kind = kind, x = x, y = y, z = z }
            end
        end
    end
end

local function syncNearTimer()
    local need = job or panel
    if need then
        if not isTimer(nearTimer) then
            refreshNearPeds()
            nearTimer = setTimer(refreshNearPeds, 400, 0)
        end
    elseif isTimer(nearTimer) then
        killTimer(nearTimer)
        nearTimer = nil
        nearPeds = {}
    end
end

local function setGps(data)
    clearGps()
    if not data or not data.x then
        syncGpsTimer()
        return
    end
    gpsTarget = data
    gpsBlip = createBlip(data.x, data.y, data.z, 41, 2, ACCENT[1], ACCENT[2], ACCENT[3], 255, 0, 99999)
    setRadarGps(data.x, data.y, data.z)
    syncGpsTimer()
end

local function setRender(on)
    on = on == true
    if on == renderOn then
        return
    end
    renderOn = on
    if on then
        addEventHandler("onClientRender", root, drawExotic, true, "low")
    else
        removeEventHandler("onClientRender", root, drawExotic)
    end
end

local function wantRender()
    return panel or (job and true) or false
end

local function drawRouteBar()
    local total = 4
    local done = tonumber(job.done) or 0
    if tonumber(job.total) and tonumber(job.total) > 0 then
        total = tonumber(job.total)
    end
    local frac = math.max(0, math.min(1, done / total))
    local panelW, panelH = 460 * sc, 72 * sc
    local icon = 56 * sc
    local gap = 10 * sc
    local px = (sw - (panelW + gap + icon)) / 2
    local py = sh * 0.80 - panelH / 2

    roundedRect(px, py, panelW, panelH, 10 * sc, tocolor(14, 14, 16, 242))
    dxDrawRectangle(px + 1, py + 1, panelW - 2, 2, tocolor(220, 20, 20, 255), true)
    dxDrawRectangle(px + 6 * sc, py + 12 * sc, 3 * sc, panelH - 24 * sc, tocolor(220, 20, 20, 255), true)

    local contentX = px + 18 * sc
    local contentW = panelW - 28 * sc
    dxDrawText("Misión : Recoger Dealer", contentX, py + 10 * sc, contentX + contentW - 50 * sc, py + 30 * sc, tocolor(255, 255, 255, 245), 1, fontTitle, "left", "center", true, false, true)
    dxDrawText(done .. "/" .. total, contentX + contentW - 70 * sc, py + 8 * sc, contentX + contentW, py + 32 * sc, tocolor(235, 32, 28, 255), 1, fontHud, "right", "center", false, false, true)

    local trackY = py + panelH - 22 * sc
    local trackH = 8 * sc
    dxDrawRectangle(contentX, trackY, contentW, trackH, tocolor(28, 28, 32, 230), true)
    local fillW = math.floor(contentW * frac)
    if fillW > 0 then
        dxDrawRectangle(contentX, trackY, fillW, trackH, tocolor(220, 20, 20, 255), true)
    end

    local ix = px + panelW + gap
    local iy = py + (panelH - icon) / 2
    if isElement(logo) then
        dxDrawImage(ix, iy, icon, icon, logo, 0, 0, 0, tocolor(255, 255, 255, 245), true)
    else
        roundedRect(ix, iy, icon, icon, 8 * sc, tocolor(30, 40, 18, 230))
    end
    if job.holding then
        dxDrawText("Sube la paca al furgón (click o E)", 0, py + panelH + 6 * sc, sw, py + panelH + 26 * sc, tocolor(255, 210, 80, 240), 1, fontBody, "center", "top", false, false, true)
    end
end

function drawExotic()
    fonts()
    if job then
        drawGpsLine()
        drawRouteBar()
        hitDistLabel()
    end

    for i = 1, #nearPeds do
        local n = nearPeds[i]
        if n then
            local sx, sy = getScreenFromWorldPosition(n.x, n.y, n.z + 1.1, 0.12)
            if sx then
                local label = "Click"
                if n.kind == "mission" then
                    label = "Click · Exotic"
                elseif n.kind == "van" then
                    label = "Click · Furgón"
                else
                    label = "Click · Dealer"
                end
                dxDrawText(label, sx - 80, sy - 10, sx + 80, sy + 12, tocolor(255, 255, 255, 230), 1, "default-bold", "center", "center")
            end
        end
    end

    if not panel then
        return
    end
    local x, y, w, h = panelBox()
    roundedRect(x - 3, y - 3, w + 6, h + 6, 18 * sc, tocolor(0, 0, 0, 90))
    roundedRect(x, y, w, h, 16 * sc, tocolor(12, 14, 16, 240))
    roundedRect(x + 20 * sc, y, w - 40 * sc, 3 * sc, 2 * sc, tocolor(ACCENT[1], ACCENT[2], ACCENT[3], 255))

    local need = tonumber(cfg().dealersPerRun) or 1
    local title, body, left, right = "", "", "ACEPTAR", "CANCELAR"
    if panelKind == "mission" then
        title = "EXOTIC RUN"
        body = tostring(need) .. " dealer(s) al azar te van a pasar la merca.\nPide el furgón, choca cada parada, recibe la paca\ny súbela a la camioneta. Al final devuélvela."
        left, right = "ACEPTAR", "CANCELAR"
    elseif panelKind == "van" then
        title = "BERKLEY RC VAN"
        body = "Te presto el furgón para la corrida.\nNo lo revientes. Cuando termines, tráelo de vuelta."
        left, right = "SACAR CARRO", "CERRAR"
    elseif panelKind == "dealer" then
        title = "DEALER"
        body = job and job.dealerName and ("Punto: " .. job.dealerName) or "Te paso la paca. Manos y ya."
        if job and job.hitReady then
            left, right = "RECIBIR", "CERRAR"
        else
            left, right = nil, "CERRAR"
            body = "Primero choca el furgón en el punto de parada."
        end
    elseif panelKind == "return" then
        title = "DEVOLVER FURGÓN"
        body = "Merca lista. Deja el furgón y cobra porro + seta."
        left, right = "ENTREGAR", "CERRAR"
    end

    dxDrawText(title, x + 22 * sc, y + 18 * sc, x + w - 22 * sc, y + 48 * sc, tocolor(255, 255, 255, 255), 1, fontTitle, "left", "center", false, false, true)
    dxDrawText(body, x + 22 * sc, y + 54 * sc, x + w - 22 * sc, y + h - 80 * sc, tocolor(210, 214, 218, 240), 1, fontBody, "left", "top", false, true, true)

    local bw, bh = (w - 56 * sc) / 2, 46 * sc
    local yb = y + h - bh - 18 * sc
    if left then
        local col = cursorOn(x + 18 * sc, yb, bw, bh) and tocolor(200, 255, 90, 255) or tocolor(170, 220, 60, 235)
        roundedRect(x + 18 * sc, yb, bw, bh, 12 * sc, col)
        dxDrawText(left, x + 18 * sc, yb, x + 18 * sc + bw, yb + bh, tocolor(20, 22, 18, 255), 1, fontTitle, "center", "center", false, false, true)
    end
    local rx = left and (x + 38 * sc + bw) or (x + 18 * sc)
    local rw = left and bw or (w - 36 * sc)
    local col2 = cursorOn(rx, yb, rw, bh) and tocolor(90, 40, 40, 255) or tocolor(70, 32, 32, 235)
    roundedRect(rx, yb, rw, bh, 12 * sc, col2)
    dxDrawText(right, rx, yb, rx + rw, yb + bh, tocolor(255, 255, 255, 255), 1, fontTitle, "center", "center", false, false, true)
end

addEvent("exotic:sync", true)
addEventHandler("exotic:sync", localPlayer, function(data)
    job = data or nil
    if job and job.gps then
        setGps(job.gps)
    else
        clearGps()
    end
    updateHitMarker()
    if not job then
        setPanel(nil)
    end
    syncGpsTimer()
    syncNearTimer()
    setRender(wantRender())
end)

addEvent("exotic:panel", true)
addEventHandler("exotic:panel", localPlayer, function(kind)
    setPanel(kind)
    syncNearTimer()
    setRender(wantRender())
end)

local function clickPanel(cx, cy)
    if not panel then
        return false
    end
    local x, y, w, h = panelBox()
    local bw, bh = (w - 56 * sc) / 2, 46 * sc
    local yb = y + h - bh - 18 * sc
    local leftOn = panelKind ~= "dealer" or (job and job.hitReady)
    if panelKind == "dealer" and not (job and job.hitReady) then
        leftOn = false
    end
    if leftOn then
        if cx >= x + 18 * sc and cx <= x + 18 * sc + bw and cy >= yb and cy <= yb + bh then
            if panelKind == "mission" then
                triggerServerEvent("exotic:accept", localPlayer)
            elseif panelKind == "van" then
                triggerServerEvent("exotic:spawnVan", localPlayer)
            elseif panelKind == "dealer" then
                triggerServerEvent("exotic:talkDealer", localPlayer)
            elseif panelKind == "return" then
                triggerServerEvent("exotic:returnVan", localPlayer)
            end
            setPanel(nil)
            setRender(wantRender())
            return true
        end
    end
    local rx = leftOn and (x + 38 * sc + bw) or (x + 18 * sc)
    local rw = leftOn and bw or (w - 36 * sc)
    if cx >= rx and cx <= rx + rw and cy >= yb and cy <= yb + bh then
        if panelKind == "mission" then
            triggerServerEvent("exotic:cancel", localPlayer)
        end
        setPanel(nil)
        setRender(wantRender())
        return true
    end
    if cx < x or cy < y or cx > x + w or cy > y + h then
        setPanel(nil)
        setRender(wantRender())
        return true
    end
    return true
end

addEventHandler("onClientClick", root, function(btn, state, cx, cy, _, _, _, el)
    if btn ~= "left" or state ~= "down" then
        return
    end
    if panel then
        clickPanel(cx, cy)
        return
    end
    if isElement(el) and getElementType(el) == "vehicle" and getElementData(el, "exotic:owner") == localPlayer then
        triggerServerEvent("exotic:loadVan", localPlayer)
        return
    end
    local kind
    if isElement(el) and getElementType(el) == "ped" then
        kind = getElementData(el, "exotic:kind")
    end
    if not kind then
        local px, py, pz = getElementPosition(localPlayer)
        local best, bestD
        for _, ped in ipairs(getElementsByType("ped", root, true)) do
            local k = getElementData(ped, "exotic:kind")
            if k then
                local x, y, z = getElementPosition(ped)
                local d = getDistanceBetweenPoints3D(px, py, pz, x, y, z)
                if d <= interactRange() and (not bestD or d < bestD) then
                    best, bestD, kind = ped, d, k
                    el = ped
                end
            end
        end
    end
    if kind then
        local routeId = isElement(el) and getElementData(el, "exotic:route") or nil
        local dealerId = isElement(el) and getElementData(el, "exotic:dealer") or nil
        triggerServerEvent("exotic:clickPed", localPlayer, kind, routeId, dealerId)
    end
end)

addEventHandler("onClientKey", root, function(key, press)
    if not press then
        return
    end
    if key == "e" and job and job.holding then
        triggerServerEvent("exotic:loadVan", localPlayer)
        cancelEvent()
    elseif key == "escape" and panel then
        setPanel(nil)
        setRender(wantRender())
        cancelEvent()
    end
end)

addEventHandler("onClientPedDamage", root, function()
    if getElementData(source, "exotic:kind") then
        cancelEvent()
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if isTimer(gpsTimer) then
        killTimer(gpsTimer)
    end
    if isTimer(nearTimer) then
        killTimer(nearTimer)
    end
    clearGps()
    clearHitMarker()
    showCursor(false)
end)
