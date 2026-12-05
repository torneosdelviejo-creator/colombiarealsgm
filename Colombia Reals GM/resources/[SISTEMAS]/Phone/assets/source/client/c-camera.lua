--[[ Cámara, Fotos y VikSEPAN — cliente iOS ]]

PhoneMedia = PhoneMedia or {}

local drawImage = function(...)
    if PhoneUI and PhoneUI.drawImage then return PhoneUI.drawImage(...) end
    return dxDrawImage(...)
end
local drawText = function(...)
    if PhoneUI and PhoneUI.drawText then return PhoneUI.drawText(...) end
    return dxDrawText(...)
end
local drawRectangle = function(...)
    if PhoneUI and PhoneUI.drawRectangle then return PhoneUI.drawRectangle(...) end
    return dxDrawRectangle(...)
end

local UI = "assets/archives/imgs/apps/ios/"
local CAM = "assets/archives/imgs/apps/camera/"
local ICON = "assets/archives/imgs/apps/icons/"
local VIBE = "assets/archives/imgs/apps/vibe/icons.png"
local GALLERY_DIR = "photos/"
local INDEX_FILE = "photos_index.json"
local MAX_GALLERY = 24
local PHOTO_W, PHOTO_H = 280, 280

local state = {
    facing = "rear",
    flash = false,
    mode = 3,
    zoom = 2,
    gallery = {},
    viewIndex = 1,
    igTab = "public",
    igPick = nil,
    igBusy = false,
    feed = {},
    mine = {},
    igIndex = 1,
    igTextures = {},
    pendingPublish = nil,
    liveOn = false,
    lives = {},
    lastShot = 0,
    captureFrames = 0,
    captureRes = nil,
}

local ZOOM_STEPS = { 0.5, 1, 2, 5 }
local ZOOM_LABELS = { ".5", "1x", "2x", "5x" }
local REAR_FOV = { 110, 72, 40, 16 }
local FRONT_FOV = { 88, 70, 48, 28 }
local FRONT_DIST = { 2.55, 1.35, 0.85, 0.50 }

local screenSrc, viewTex
local camSaved
local flashUntil = 0
local preOn = false
local vibeTex, vibeW, vibeH
local modes = { "CÁM. LENTA", "VÍDEO", "FOTO", "RETRATO", "PANO" }

local function asset(name)
    local p = UI .. name
    if fileExists(p) then return p end
    return nil
end

local function camAsset(name)
    local p = CAM .. name
    if fileExists(p) then return p end
    return nil
end

local function drawCamPng(name, x, y, w, h, alpha, color)
    local p = camAsset(name)
    if p then
        drawImage(x, y, w, h, p, 0, 0, 0, color or tocolor(255, 255, 255, alpha), true)
        return true
    end
    return false
end

local function drawVibeIcon(index, x, y, size, alpha)
    if not (vibeTex and isElement(vibeTex)) then
        vibeTex = dxCreateTexture(VIBE, "argb", false, "clamp")
        if vibeTex then
            vibeW, vibeH = dxGetMaterialSize(vibeTex)
        end
    end
    if not (vibeTex and isElement(vibeTex) and vibeW and vibeH and vibeW > 0) then
        return false
    end
    local cw, ch = vibeW / 3, vibeH / 2
    local col = (index - 1) % 3
    local row = math.floor((index - 1) / 3)
    local u, v = col * cw, row * ch
    if PhoneUI and PhoneUI.drawImageSection then
        PhoneUI.drawImageSection(x, y, size, size, u, v, cw, ch, vibeTex, 0, 0, 0, tocolor(255, 255, 255, alpha), true)
    else
        dxDrawImageSection(x, y, size, size, u, v, cw, ch, vibeTex, 0, 0, 0, tocolor(255, 255, 255, alpha), true)
    end
    return true
end

local function drawPng(name, x, y, w, h, alpha, color)
    local p = asset(name)
    if p then
        drawImage(x, y, w, h, p, 0, 0, 0, color or tocolor(255, 255, 255, alpha), true)
        return true
    end
    return false
end

local function soundsOn(resource)
    local s = resource and resource.data and resource.data.apps and resource.data.apps.settings
    if s and s.sound == false then return false end
    return true
end

local POWER_SND = "assets/archives/sounds/ios/phone_close.mp3"

local function playPower(resource)
    if not soundsOn(resource) then return end
    if fileExists(POWER_SND) then
        local snd = playSound(POWER_SND)
        if snd then setSoundVolume(snd, 0.55) end
    end
end

function PhoneMedia.playOpen(resource)
    playPower(resource)
end

function PhoneMedia.playClose(resource)
    playPower(resource)
end

local function playShutter(resource)
    if not soundsOn(resource) then return end
    if fileExists("assets/archives/sounds/ios/camera_sound.mp3") then
        local snd = playSound("assets/archives/sounds/ios/camera_sound.mp3")
        if snd then setSoundVolume(snd, 0.7) end
        return
    end
    if fileExists("assets/archives/sounds/ios/shutter.wav") then
        local snd = playSound("assets/archives/sounds/ios/shutter.wav")
        if snd then setSoundVolume(snd, 0.7) end
    end
end

local function destroyGalleryTex()
    for i = 1, #state.gallery do
        local t = state.gallery[i].tex
        if t and isElement(t) then destroyElement(t) end
        state.gallery[i].tex = nil
    end
end

local function readIndex()
    if not fileExists(INDEX_FILE) then return {} end
    local fh = fileOpen(INDEX_FILE, true)
    if not fh then return {} end
    local raw = fileRead(fh, fileGetSize(fh) or 0)
    fileClose(fh)
    local ok, data = pcall(fromJSON, raw or "[]")
    if not ok or type(data) ~= "table" then return {} end
    if data[1] then return data end
    local list = {}
    for _, v in pairs(data) do
        if type(v) == "string" then list[#list + 1] = v end
    end
    table.sort(list)
    return list
end

local function writeIndex(list)
    local names = {}
    for i = 1, #list do names[i] = list[i].path end
    local fh = fileCreate(INDEX_FILE)
    if not fh then return end
    fileWrite(fh, toJSON(names))
    fileClose(fh)
end

local function loadGallery()
    destroyGalleryTex()
    state.gallery = {}
    local names = readIndex()
    for i = 1, #names do
        local path = names[i]
        if type(path) == "string" and fileExists(path) then
            local tex = dxCreateTexture(path, "argb", false)
            state.gallery[#state.gallery + 1] = {
                path = path,
                tex = tex,
                name = path,
            }
        end
    end
    if state.viewIndex > #state.gallery then
        state.viewIndex = math.max(1, #state.gallery)
    end
end

local function lastThumb()
    local g = state.gallery[#state.gallery]
    return g and g.tex
end

local function ensureScreen()
    if not (screenSrc and isElement(screenSrc)) then
        screenSrc = dxCreateScreenSource(PHOTO_W, PHOTO_H)
    end
    return screenSrc
end

local function destroyScreen()
    if screenSrc and isElement(screenSrc) then destroyElement(screenSrc) end
    screenSrc = nil
    if viewTex and isElement(viewTex) then destroyElement(viewTex) end
    viewTex = nil
end

local function hideWorldPhone(hide)
    for _, obj in ipairs(getElementsByType("object", root, true)) do
        if getElementModel(obj) == 3300 then
            setElementAlpha(obj, hide and 0 or 255)
        end
    end
end

local function lookForward()
    local _, _, rz
    if isPedInVehicle(localPlayer) then
        local veh = getPedOccupiedVehicle(localPlayer)
        _, _, rz = getElementRotation(veh or localPlayer)
    else
        _, _, rz = getElementRotation(localPlayer)
    end
    local rad = math.rad(rz or 0)
    return -math.sin(rad), math.cos(rad)
end

local function headPos()
    local x, y, z = getElementPosition(localPlayer)
    return x, y, z + 0.64
end

local function applyCam()
    local z = math.max(1, math.min(#ZOOM_STEPS, state.zoom or 2))
    local bx, by, bz = headPos()
    local fx, fy = lookForward()
    if state.facing == "front" then
        local dist = FRONT_DIST[z]
        local cx = bx + fx * dist
        local cy = by + fy * dist
        local cz = bz + 0.04
        setCameraMatrix(cx, cy, cz, bx, by, bz, 0, FRONT_FOV[z])
        camSaved = true
        return
    end
    local ox = bx + fx * 0.18
    local oy = by + fy * 0.18
    local oz = bz + 0.05
    local look = 20
    setCameraMatrix(ox, oy, oz, ox + fx * look, oy + fy * look, oz, 0, REAR_FOV[z])
    camSaved = true
end

function PhoneMedia.isHidingUI()
    return (state.captureFrames or 0) > 0
end

function PhoneMedia.isLiveView()
    return preOn == true
end

local function restoreCam()
    if camSaved then
        setCameraTarget(localPlayer)
        camSaved = false
    end
end

local function fmtStamp()
    local t = getRealTime()
    return string.format("p_%04d%02d%02d_%02d%02d%02d", t.year + 1900, t.month + 1, t.monthday, t.hour, t.minute, t.second)
end

function PhoneMedia.cycleZoom(dir)
    dir = tonumber(dir) or 0
    state.zoom = math.max(1, math.min(#ZOOM_STEPS, (state.zoom or 2) + dir))
    if preOn then applyCam() end
end

local function syncPose()
    local selfie = state.facing == "front"
    hideWorldPhone(not selfie)
    if type(setPhoneHandPose) == "function" then
        setPhoneHandPose(selfie and "selfie" or "normal")
    end
    triggerServerEvent("Phone System >> Camera pose", localPlayer, selfie and "selfie" or "normal")
end

local function restorePhonePose()
    hideWorldPhone(false)
    if type(setPhoneHandPose) == "function" then
        setPhoneHandPose("normal")
    end
    triggerServerEvent("Phone System >> Camera pose", localPlayer, "normal")
end

local function finishCapture()
    if not ensureScreen() then
        state.captureFrames = 0
        hideWorldPhone(state.facing ~= "front")
        return
    end
    dxUpdateScreenSource(screenSrc, true)
    local pixels = dxGetTexturePixels(screenSrc)
    state.captureFrames = 0
    hideWorldPhone(state.facing ~= "front")
    if not pixels then return end
    local jpeg = dxConvertPixels(pixels, "jpeg", 72)
    if type(jpeg) ~= "string" or #jpeg < 32 then return end
    if #jpeg > 70000 then
        jpeg = dxConvertPixels(pixels, "jpeg", 55)
        if type(jpeg) ~= "string" then return end
    end
    local name = fmtStamp() .. ".jpg"
    local fh = fileCreate(name)
    if not fh then return end
    fileWrite(fh, jpeg)
    fileClose(fh)
    playShutter(state.captureRes)
    if state.flash then flashUntil = getTickCount() + 90 end
    local tex = dxCreateTexture(name, "argb", false)
    state.gallery[#state.gallery + 1] = { path = name, tex = tex, name = name }
    while #state.gallery > MAX_GALLERY do
        local old = table.remove(state.gallery, 1)
        if old.tex and isElement(old.tex) then destroyElement(old.tex) end
        if old.path and fileExists(old.path) then fileDelete(old.path) end
    end
    writeIndex(state.gallery)
    state.pendingPublish = jpeg
end

local function onPreRender()
    applyCam()
    pcall(setPedAnimationSpeed, localPlayer, "phone_in", 0)
    if state.facing == "front" then
        pcall(setPedAnimationProgress, localPlayer, "phone_in", 1)
    end
    if (state.captureFrames or 0) > 0 then
        state.captureFrames = state.captureFrames - 1
        if state.captureFrames <= 0 then
            finishCapture()
        end
    end
end

local function setPreview(on)
    if on and not preOn then
        syncPose()
        applyCam()
        addEventHandler("onClientPreRender", root, onPreRender, true, "high")
        preOn = true
    elseif (not on) and preOn then
        removeEventHandler("onClientPreRender", root, onPreRender)
        preOn = false
        restorePhonePose()
        restoreCam()
        destroyScreen()
    end
end

function PhoneMedia.shutdown()
    if state.liveOn then
        state.liveOn = false
        triggerServerEvent("PhoneMedia:liveToggle", localPlayer, false)
    end
    setPreview(false)
    restorePhonePose()
    restoreCam()
    destroyGalleryTex()
    for id, tex in pairs(state.igTextures) do
        if isElement(tex) then destroyElement(tex) end
        state.igTextures[id] = nil
    end
    if vibeTex and isElement(vibeTex) then
        destroyElement(vibeTex)
        vibeTex = nil
    end
end

local function footer(resource, alpha, buttons)
    drawImage(98, 527, 130, 6, "assets/archives/imgs/footer.png", 0, 0, 0, tocolor(255, 255, 255, alpha * 0.85), true)
    buttons.footer = {98, 527, 130, 6}
end

local function fmtDate(ts)
    local t = getRealTime(ts or getRealTime().timestamp)
    return string.format("%02d/%02d/%04d - %02d:%02d", t.monthday, t.month + 1, t.year + 1900, t.hour, t.minute)
end

local function takePhoto(resource)
    local now = getTickCount()
    if now - state.lastShot < 700 then return end
    if (state.captureFrames or 0) > 0 then return end
    state.lastShot = now
    state.captureRes = resource
    state.captureFrames = 3
end

function PhoneMedia.open(resource, app)
    resource.loadings = getTickCount()
    if app == "camera" then
        resource.window = "[load] camera"
    elseif app == "photos" then
        resource.window = "[load] photos"
    else
        resource.window = "[load] instagram"
    end
end

function PhoneMedia.drawLoad(alpha, resource, realAlpha, realDirection, app)
    if (getTickCount() - resource.loadings) > 420 then
        return "ready"
    end
    realAlpha = realAlpha + realDirection
    if realAlpha >= 100 then realAlpha = 100; realDirection = -1
    elseif realAlpha <= 30 then realDirection = 1; realAlpha = 30 end
    drawRectangle(40, 28, 246, 519, tocolor(0, 0, 0, alpha), true)
    local title = (app == "camera" and "Cámara") or (app == "photos" and "Fotos") or "Instagram"
    drawText(title, 40, 240, 246, 28, tocolor(255, 255, 255, alpha), 1, resource['libs']['fonts'][10], "center", "center", false, false, true, false, false)
    footer(resource, alpha * (realAlpha / 100), resource.buttons)
    return nil, realAlpha, realDirection
end

function PhoneMedia.finishLoad(resource, app)
    if app == "camera" then
        setPreview(true)
        applyCam()
        loadGallery()
        resource.window = "[home] camera"
    elseif app == "photos" then
        setPreview(false)
        loadGallery()
        resource.window = "[home] photos"
    else
        setPreview(false)
        loadGallery()
        state.igTab = "public"
        triggerServerEvent("PhoneMedia:requestFeed", localPlayer, "public")
        resource.window = "[home] instagram"
    end
end

local function drawCamera(resource, alpha, buttons)
    drawRectangle(40, 28, 246, 68, tocolor(0, 0, 0, math.floor(alpha * 0.72)), true)
    drawRectangle(40, 348, 246, 199, tocolor(0, 0, 0, math.floor(alpha * 0.55)), true)
    if getTickCount() < flashUntil then
        drawRectangle(40, 96, 246, 252, tocolor(255, 255, 255, alpha), true)
    end

    if state.flash then
        drawCamPng("flash_cam.png", 50, 66, 24, 24, alpha)
    else
        if not drawCamPng("flash_cam.png", 50, 66, 24, 24, math.floor(alpha * 0.45)) then
            drawText("⚡", 50, 64, 24, 26, tocolor(255, 255, 255, alpha), 1, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
        end
    end
    buttons["cam:flash"] = {46, 62, 32, 32}

    if state.flash then
        drawCamPng("flash_cam.png", 82, 66, 22, 22, alpha, tocolor(255, 214, 10, alpha))
    else
        if not drawCamPng("off_cam.png", 80, 67, 48, 20, alpha) then
            drawText("OFF", 80, 67, 48, 20, tocolor(255, 214, 10, alpha), 1, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
        end
    end

    drawCamPng("seila_cam.png", 236, 66, 22, 22, math.floor(alpha * 0.85))

    local zx = 58
    for i = 1, #ZOOM_STEPS do
        local on = (state.zoom == i)
        local bw = on and 44 or 36
        local bh = 18
        local bx = zx
        local by = 322
        drawRectangle(bx, by, bw, bh, tocolor(on and 255 or 20, on and 214 or 20, on and 10 or 20, math.floor(alpha * (on and 1 or 0.72))), true)
        drawText(ZOOM_LABELS[i], bx, by, bw, bh, tocolor(on and 20 or 255, on and 20 or 255, on and 20 or 255, alpha), 1, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
        buttons["cam:zoom:" .. i] = {bx - 2, by - 4, bw + 4, bh + 8}
        zx = zx + (on and 50 or 44)
    end

    if not drawCamPng("textosinferiores_cam.png", 44, 350, 238, 22, alpha) then
        local mx = 40
        for i = 1, #modes do
            local col = (i == state.mode) and tocolor(255, 214, 10, alpha) or tocolor(210, 210, 210, alpha)
            drawText(modes[i], mx, 352, 49, 16, col, 1, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
            mx = mx + 49
        end
    end
    local mx = 40
    for i = 1, #modes do
        buttons["cam:mode:" .. i] = {mx, 348, 49, 26}
        mx = mx + 49
    end

    local thumb = lastThumb()
    if thumb and isElement(thumb) then
        drawImage(52, 428, 40, 40, thumb, 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        drawRectangle(52, 428, 40, 1, tocolor(255, 255, 255, math.floor(alpha * 0.35)), true)
        drawRectangle(52, 467, 40, 1, tocolor(255, 255, 255, math.floor(alpha * 0.35)), true)
        drawRectangle(52, 428, 1, 40, tocolor(255, 255, 255, math.floor(alpha * 0.35)), true)
        drawRectangle(91, 428, 1, 40, tocolor(255, 255, 255, math.floor(alpha * 0.35)), true)
    else
        drawRectangle(52, 428, 40, 40, tocolor(70, 70, 72, math.floor(alpha * 0.55)), true)
    end
    buttons["cam:gallery"] = {50, 426, 44, 44}

    if not drawCamPng("takephoto_cam.png", 133, 412, 60, 60, alpha) then
        drawRectangle(141, 418, 44, 44, tocolor(255, 255, 255, alpha), true)
        drawRectangle(145, 422, 36, 36, tocolor(230, 230, 230, alpha), true)
    end
    buttons["cam:shutter"] = {130, 408, 66, 66}

    if not drawCamPng("cam_flip.png", 244, 428, 34, 34, alpha) then
        drawText("⟳", 244, 428, 34, 34, tocolor(255, 255, 255, alpha), 1, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
    end
    buttons["cam:flip"] = {240, 424, 40, 40}

    footer(resource, alpha, buttons)
end

local function drawPhotos(resource, alpha, buttons)
    drawRectangle(40, 28, 246, 519, tocolor(0, 0, 0, alpha), true)
    if not drawCamPng("cam_seta.png", 48, 70, 20, 20, alpha) then
        if not drawPng("back.png", 48, 72, 18, 18, alpha) then
            drawText("<", 48, 70, 22, 22, tocolor(10, 132, 255, alpha), 1, resource['libs']['fonts'][4], "left", "center", false, false, true, false, false)
        end
    end
    buttons["photos:back"] = {44, 66, 36, 28}

    local item = state.gallery[state.viewIndex]
    drawText("Recientes", 40, 68, 246, 20, tocolor(255, 255, 255, alpha), 1, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
    drawText(item and fmtDate() or "", 40, 88, 246, 14, tocolor(160, 160, 165, alpha), 1, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)

    if item and item.tex and isElement(item.tex) then
        drawImage(40, 110, 246, 330, item.tex, 0, 0, 0, tocolor(255, 255, 255, alpha), true)
    else
        drawText("No hay fotos", 40, 240, 246, 24, tocolor(140, 140, 145, alpha), 1, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
    end

    local n = #state.gallery
    drawText((n == 0 and "0 de 0" or (state.viewIndex .. " de " .. n)), 40, 448, 246, 16, tocolor(220, 220, 220, alpha), 1, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)

    drawText("<", 70, 478, 30, 24, tocolor(10, 132, 255, alpha), 1, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
    buttons["photos:prev"] = {64, 472, 42, 32}
    if not drawPng("trash.png", 150, 476, 22, 22, alpha) then
        drawText("⌫", 146, 474, 30, 26, tocolor(10, 132, 255, alpha), 1, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
    end
    buttons["photos:del"] = {140, 470, 42, 34}
    drawText(">", 226, 478, 30, 24, tocolor(10, 132, 255, alpha), 1, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
    buttons["photos:next"] = {220, 472, 42, 32}

    footer(resource, alpha, buttons)
end

local function currentFeed()
    return (state.igTab == "mine") and state.mine or state.feed
end

local function notifyIG(msg, kind)
    if exports.crp_notify then
        pcall(function()
            if kind == "error" and exports.crp_notify.AddError then
                exports.crp_notify:AddError("Instagram", msg)
            elseif kind == "success" and exports.crp_notify.AddSuccess then
                exports.crp_notify:AddSuccess("Instagram", msg)
            else
                exports.crp_notify:AddInfo("Instagram", msg)
            end
        end)
        return
    end
    outputChatBox("[Instagram] " .. msg, 220, 220, 230)
end

local function publishPhoto(path)
    if state.igBusy then return end
    if not path or not fileExists(path) then
        notifyIG("Elige una foto primero.", "error")
        return
    end
    local fh = fileOpen(path, true)
    if not fh then
        notifyIG("No se pudo leer la foto.", "error")
        return
    end
    local data = fileRead(fh, fileGetSize(fh) or 0)
    fileClose(fh)
    if type(data) ~= "string" or #data < 24 then
        notifyIG("La foto no es válida.", "error")
        return
    end
    local payload = data
    if encodeString then
        local ok, encoded = pcall(encodeString, "base64", data)
        if ok and type(encoded) == "string" and #encoded > 0 then
            payload = encoded
        end
    end
    if #payload > 90000 then
        notifyIG("La foto pesa demasiado.", "error")
        return
    end
    state.igBusy = true
    triggerServerEvent("PhoneMedia:publish", localPlayer, payload)
end

local function drawInstagram(resource, alpha, buttons)
    drawRectangle(40, 28, 246, 519, tocolor(0, 0, 0, alpha), true)
    drawText("Instagram", 52, 62, 160, 24, tocolor(255, 255, 255, alpha), 1, resource['libs']['fonts'][10], "left", "center", false, false, true, false, false)

    if state.igTab == "upload" then
        drawText("Nueva publicación", 40, 92, 246, 18, tocolor(255, 255, 255, alpha), 1, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
        if #state.gallery == 0 then
            drawText("Toma una foto en Cámara", 52, 250, 222, 20, tocolor(140, 140, 145, alpha), 1, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
        else
            local cols, size, gap = 3, 68, 6
            for i = 1, math.min(#state.gallery, 12) do
                local col = (i - 1) % cols
                local row = math.floor((i - 1) / cols)
                local x = 52 + col * (size + gap)
                local y = 118 + row * (size + gap)
                local g = state.gallery[i]
                if g.tex and isElement(g.tex) then
                    drawImage(x, y, size, size, g.tex, 0, 0, 0, tocolor(255, 255, 255, alpha), true)
                end
                if state.igPick == i then
                    drawRectangle(x, y, size, 3, tocolor(225, 48, 108, alpha), true)
                    drawRectangle(x, y + size - 3, size, 3, tocolor(225, 48, 108, alpha), true)
                end
                buttons["ig:pick:" .. i] = {x, y, size, size}
            end
            local ready = state.gallery[state.igPick]
            drawRectangle(70, 400, 186, 36, ready and tocolor(0, 149, 246, alpha) or tocolor(50, 50, 55, alpha), true)
            drawText(state.igBusy and "Publicando..." or "Publicar", 70, 400, 186, 36, tocolor(255, 255, 255, alpha), 1, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
            buttons["ig:publish"] = {70, 400, 186, 36}
        end
    else
        local list = currentFeed()
        local item = list[state.igIndex]
        if not item then
            drawText("Aún no hay publicaciones", 52, 230, 222, 20, tocolor(140, 140, 145, alpha), 1, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
            drawText("Pulsa + para subir una foto", 52, 254, 222, 16, tocolor(110, 110, 115, alpha), 1, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
        else
            drawRectangle(52, 92, 22, 22, tocolor(225, 48, 108, alpha), true)
            drawText(string.sub(item.name or "usuario", 1, 18), 80, 92, 150, 22, tocolor(255, 255, 255, alpha), 1, resource['libs']['fonts'][7], "left", "center", false, false, true, false, false)
            drawText("···", 250, 92, 24, 22, tocolor(200, 200, 200, alpha), 1, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
            local pid = tonumber(item.id) or item.id
            local tex = state.igTextures[pid]
            if tex and isElement(tex) then
                drawImage(40, 120, 246, 246, tex, 0, 0, 0, tocolor(255, 255, 255, alpha), true)
            else
                drawRectangle(40, 120, 246, 246, tocolor(18, 18, 18, alpha), true)
                drawText("Cargando...", 40, 230, 246, 20, tocolor(160, 160, 165, alpha), 1, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
            end
            drawVibeIcon(4, 48, 368, 30, alpha)
            buttons["ig:like"] = {44, 362, 40, 40}
            drawVibeIcon(5, 88, 368, 30, alpha)
            buttons["ig:dislike"] = {84, 362, 40, 40}
            if item.mine then
                drawVibeIcon(6, 236, 368, 28, alpha)
                buttons["ig:del"] = {228, 362, 40, 40}
            end
            drawText((item.likes or 0) .. " Me gusta", 52, 400, 200, 16, tocolor(255, 255, 255, alpha), 1, resource['libs']['fonts'][7], "left", "center", false, false, true, false, false)
            drawText((item.name or "usuario") .. "  ", 52, 416, 222, 14, tocolor(230, 230, 230, alpha), 1, resource['libs']['fonts'][7], "left", "center", false, false, true, false, false)
            drawText(fmtDate(item.created), 52, 432, 222, 12, tocolor(120, 120, 125, alpha), 1, resource['libs']['fonts'][7], "left", "center", false, false, true, false, false)
            drawText("<", 70, 448, 28, 20, tocolor(10, 132, 255, alpha), 1, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
            buttons["ig:prev"] = {62, 444, 40, 28}
            drawText(state.igIndex .. " / " .. #list, 40, 448, 246, 20, tocolor(180, 180, 185, alpha), 1, resource['libs']['fonts'][7], "center", "center", false, false, true, false, false)
            drawText(">", 228, 448, 28, 20, tocolor(10, 132, 255, alpha), 1, resource['libs']['fonts'][4], "center", "center", false, false, true, false, false)
            buttons["ig:next"] = {220, 444, 40, 28}
        end
    end

    drawRectangle(40, 492, 246, 1, tocolor(40, 40, 40, alpha), true)
    local tabIcons = {
        { id = "public", icon = 1, x = 72 },
        { id = "upload", icon = 2, x = 153 },
        { id = "mine", icon = 3, x = 234 },
    }
    for i = 1, #tabIcons do
        local t = tabIcons[i]
        local a = (state.igTab == t.id) and alpha or math.floor(alpha * 0.45)
        if not drawVibeIcon(t.icon, t.x, 496, 22, a) then
            drawText(t.id == "upload" and "+" or "•", t.x, 496, 22, 22, tocolor(255, 255, 255, a), 1, resource['libs']['fonts'][10], "center", "center", false, false, true, false, false)
        end
        buttons["ig:tab:" .. t.id] = {t.x - 12, 488, 46, 34}
    end
    footer(resource, alpha, buttons)
end

function PhoneMedia.render(resource, alpha, buttons, window)
    if window == "[home] camera" then
        drawCamera(resource, alpha, buttons)
    elseif window == "[home] photos" then
        drawPhotos(resource, alpha, buttons)
    elseif window == "[home] instagram" then
        drawInstagram(resource, alpha, buttons)
    end
end

local function requestCurrentImage()
    local list = currentFeed()
    local item = list[state.igIndex]
    if not item then return end
    local pid = tonumber(item.id) or item.id
    if state.igTextures[pid] then return end
    triggerServerEvent("PhoneMedia:requestImage", localPlayer, pid)
end

function PhoneMedia.handleClick(btn, resource)
    if not btn then return false end
    if btn == "footer" then
        if state.liveOn then
            state.liveOn = false
            triggerServerEvent("PhoneMedia:liveToggle", localPlayer, false)
        end
        setPreview(false)
        resource.window = "inicio"
        return true
    end
    if resource.window == "[home] camera" then
        if btn == "cam:flash" then state.flash = not state.flash return true end
        if btn == "cam:flip" or btn == "cam:facing" then
            state.facing = (state.facing == "rear") and "front" or "rear"
            syncPose()
            applyCam()
            return true
        end
        local zoomBtn = btn:match("^cam:zoom:(%d+)$")
        if zoomBtn then
            state.zoom = math.max(1, math.min(#ZOOM_STEPS, tonumber(zoomBtn) or 2))
            applyCam()
            return true
        end
        if btn == "cam:shutter" then takePhoto(resource) return true end
        if btn == "cam:gallery" then
            setPreview(false)
            loadGallery()
            state.viewIndex = math.max(1, #state.gallery)
            resource.window = "[home] photos"
            return true
        end
        local mode = btn:match("^cam:mode:(%d+)$")
        if mode then state.mode = tonumber(mode) return true end
        return true
    end
    if resource.window == "[home] photos" then
        if btn == "photos:back" then
            PhoneMedia.open(resource, "camera")
            PhoneMedia.finishLoad(resource, "camera")
            return true
        end
        if btn == "photos:prev" and state.viewIndex > 1 then state.viewIndex = state.viewIndex - 1 return true end
        if btn == "photos:next" and state.viewIndex < #state.gallery then state.viewIndex = state.viewIndex + 1 return true end
        if btn == "photos:del" then
            local item = state.gallery[state.viewIndex]
            if item then
                if item.tex and isElement(item.tex) then destroyElement(item.tex) end
                if item.path and fileExists(item.path) then fileDelete(item.path) end
                table.remove(state.gallery, state.viewIndex)
                writeIndex(state.gallery)
                state.viewIndex = math.max(1, math.min(state.viewIndex, #state.gallery))
            end
            return true
        end
        return true
    end
    if resource.window == "[home] instagram" then
        if btn == "ig:tab:public" then
            state.igTab = "public"
            triggerServerEvent("PhoneMedia:requestFeed", localPlayer, "public")
            return true
        end
        if btn == "ig:tab:upload" then
            state.igTab = "upload"
            loadGallery()
            if not state.igPick and #state.gallery > 0 then
                state.igPick = #state.gallery
            end
            return true
        end
        if btn == "ig:tab:mine" then
            state.igTab = "mine"
            triggerServerEvent("PhoneMedia:requestFeed", localPlayer, "mine")
            return true
        end
        if btn == "ig:prev" then
            state.igIndex = math.max(1, state.igIndex - 1)
            requestCurrentImage()
            return true
        end
        if btn == "ig:next" then
            state.igIndex = math.min(#currentFeed(), state.igIndex + 1)
            requestCurrentImage()
            return true
        end
        if btn == "ig:like" or btn == "ig:dislike" then
            local item = currentFeed()[state.igIndex]
            if item then triggerServerEvent("PhoneMedia:vote", localPlayer, item.id, btn == "ig:like" and 1 or -1) end
            return true
        end
        if btn == "ig:del" then
            local item = currentFeed()[state.igIndex]
            if item and item.mine then triggerServerEvent("PhoneMedia:deletePost", localPlayer, item.id) end
            return true
        end
        if btn == "ig:publish" then
            local g = state.gallery[state.igPick]
            if g then publishPhoto(g.path) else notifyIG("Elige una foto de la cuadrícula.", "error") end
            return true
        end
        local pick = btn:match("^ig:pick:(%d+)$")
        if pick then
            state.igPick = tonumber(pick)
            return true
        end
        return true
    end
    return false
end

addEvent("PhoneMedia:published", true)
addEventHandler("PhoneMedia:published", root, function(ok, msg)
    state.igBusy = false
    if ok then
        state.igTab = "public"
        state.igPick = nil
        notifyIG(msg or "Publicación subida.", "success")
        triggerServerEvent("PhoneMedia:requestFeed", localPlayer, "public")
    else
        notifyIG(msg or "No se pudo publicar.", "error")
    end
end)

addEvent("PhoneMedia:feed", true)
addEventHandler("PhoneMedia:feed", root, function(kind, list)
    if source ~= localPlayer then return end
    local keepId
    local onThisTab = (kind == "mine" and state.igTab == "mine") or (kind ~= "mine" and state.igTab == "public")
    if onThisTab then
        local cur = currentFeed()[state.igIndex]
        keepId = cur and cur.id
    end
    if kind == "mine" then state.mine = list or {} else state.feed = list or {} end
    local listNow = (kind == "mine") and state.mine or state.feed
    if keepId then
        local found = 1
        for i = 1, #listNow do
            if tonumber(listNow[i].id) == tonumber(keepId) then
                found = i
                break
            end
        end
        state.igIndex = found
    elseif onThisTab then
        state.igIndex = math.max(1, math.min(state.igIndex or 1, math.max(1, #listNow)))
        if #listNow == 0 then state.igIndex = 1 end
    end
    requestCurrentImage()
end)

addEvent("PhoneMedia:voteUpdate", true)
addEventHandler("PhoneMedia:voteUpdate", root, function(postId, likes, dislikes)
    postId = tonumber(postId)
    likes = tonumber(likes) or 0
    dislikes = tonumber(dislikes) or 0
    if not postId then return end
    for _, list in ipairs({ state.feed, state.mine }) do
        for i = 1, #list do
            if tonumber(list[i].id) == postId then
                list[i].likes = likes
                list[i].dislikes = dislikes
            end
        end
    end
end)

addEvent("PhoneMedia:lives", true)
addEventHandler("PhoneMedia:lives", root, function(list)
    state.lives = type(list) == "table" and list or {}
end)

addEvent("PhoneMedia:liveState", true)
addEventHandler("PhoneMedia:liveState", root, function(on)
    state.liveOn = on and true or false
end)

addEvent("PhoneMedia:image", true)
addEventHandler("PhoneMedia:image", root, function(postId, jpeg)
    if source ~= localPlayer then return end
    postId = tonumber(postId)
    if not postId or type(jpeg) ~= "string" then return end
    if state.igTextures[postId] and isElement(state.igTextures[postId]) then
        destroyElement(state.igTextures[postId])
    end
    local tmp = "ig_" .. tostring(postId) .. ".jpg"
    local fh = fileCreate(tmp)
    if not fh then return end
    fileWrite(fh, jpeg)
    fileClose(fh)
    local tex = dxCreateTexture(tmp, "argb", false)
    if tex then state.igTextures[postId] = tex end
    if fileExists(tmp) then fileDelete(tmp) end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if PhoneMedia and PhoneMedia.shutdown then
        PhoneMedia.shutdown()
    end
    setElementAlpha(localPlayer, 255)
end)
