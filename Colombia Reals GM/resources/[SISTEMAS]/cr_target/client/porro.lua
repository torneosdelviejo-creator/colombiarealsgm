--[[ Cliente — minijuego armar porro en mesa ]]

local CFG = Config.PorroCraft or {}
local ITEMS = CFG.items or {}
local RES = getResourceName(getThisResource())

local DEFAULT_TOOL_USES = tonumber(CFG.defaultToolUses) or 16
local HAMMER_HITS_NEED = tonumber(CFG.hammerHitsNeeded) or 6
local GRAMS_DRAGS_NEED = tonumber(CFG.gramsDragsNeeded) or 3
local ROLL_DURATION = tonumber(CFG.rollDurationMs) or 4500
local SOUND_FILES = CFG.sounds or {}
local HAMMER_SOUND = tostring(SOUND_FILES.hammer or "assets/sounds/golpes_martillo.mp3")
local ROLLING_SOUND = tostring(SOUND_FILES.rolling or "assets/sounds/rolling_paper.mp3")
local HAMMER_SOUND_VOLUME = tonumber(CFG.hammerSoundVolume) or 0.85
local ROLLING_SOUND_VOLUME = tonumber(CFG.rollingSoundVolume) or 0.75

local function resourceAssetPath(rel)
    rel = tostring(rel or ""):gsub("^/", "")
    if rel:find(":") then
        return rel
    end
    return ":" .. RES .. "/" .. rel
end

local UI_DEFAULTS = {
    panelBackground = "assets/others/fondo_weed.png",
    chipActive = "assets/others/chip_active.png",
    chipIdle = "assets/others/chip_idle.png",
    chipDone = "assets/others/chip_done.png",
    slotTray = "assets/others/slot_tray.png",
    slotPaper = "assets/others/slot_paper.png",
    slotTargetTray = "assets/others/slot_target_tray.png",
    slotTargetPaper = "assets/others/slot_target_paper.png",
    slotInv = "assets/others/slot_inv.png",
    slotInvHover = "assets/others/slot_inv_hover.png",
    slotInvActive = "assets/others/slot_inv_active.png",
    btnClose = "assets/others/btn_close.png",
    btnCloseHover = "assets/others/btn_close_hover.png",
}

local UI = {}
local uiReady = {}
do
    local cfgUi = CFG.ui or {}
    for key, default in pairs(UI_DEFAULTS) do
        UI[key] = resourceAssetPath(cfgUi[key] or default)
    end
end

local rollSound = nil
local rollFinishQueued = false
local fontTitle, fontSmall
local fileExistsCache = {}
local itemPathCache = {}

local function cachedFileExists(path)
    path = tostring(path or "")
    if path == "" then
        return false
    end
    local cached = fileExistsCache[path]
    if cached == nil then
        cached = fileExists(path) == true
        fileExistsCache[path] = cached
    end
    return cached
end

local rtBakeActive = false

local function porroPostGui(postGUI)
    if rtBakeActive then
        return false
    end
    return postGUI ~= false
end

local function fastRect(x, y, w, h, color, postGUI)
    dxDrawRectangle(x, y, w, h, color, porroPostGui(postGUI))
end

local function slotOutline(x, y, w, h, color, thickness)
    thickness = thickness or 2
    fastRect(x, y, w, thickness, color, true)
    fastRect(x, y + h - thickness, w, thickness, color, true)
    fastRect(x, y, thickness, h, color, true)
    fastRect(x + w - thickness, y, thickness, h, color, true)
end

local IMAGES = {
    bandeja_empty = ":items/images/75.png",
    bandeja_mono = ":" .. RES .. "/assets/others/bandeja_mono.png",
    bandeja_weed = ":" .. RES .. "/assets/others/bandeja_weed.png",
    bandeja_weed_1 = ":" .. RES .. "/assets/others/bandeja_weed_1.png",
    bandeja_weed_2 = ":" .. RES .. "/assets/others/bandeja_weed_2.png",
    gramos = ":" .. RES .. "/assets/others/gramos_weed.png",
    paper_base = ":items/images/papelweed.png",
    paper_1 = ":" .. RES .. "/assets/others/papel_weed_1.png",
    paper_2 = ":" .. RES .. "/assets/others/papel_weed_2.png",
    paper_3 = ":" .. RES .. "/assets/others/papel_weed_3.png",
}

local active = false
local tableElement = nil
local stage = "place_tray"
local counts = {}
local toolUses = { tray = DEFAULT_TOOL_USES, hammer = DEFAULT_TOOL_USES, max = DEFAULT_TOOL_USES }
local ui = {}
local slots = {}
local renderHooked = false

local trayOnTable = false
local trayState = "empty"
local paperPlaced = false
local gramsDrags = 0
local hammerHits = 0
local hammerEquipped = false
local hammerSwingUntil = 0
local trayShakeUntil = 0
local rolling = false
local rollStart = 0

local dragging = { active = false, kind = nil, itemId = nil, ox = 0, oy = 0 }

local GUIDE_GHOST = 42
local GUIDE_ACTIVE = 78

local STEPS = {
    { id = "place_tray", label = "Bandeja" },
    { id = "place_mono", label = "Moño" },
    { id = "hammer", label = "Martillo" },
    { id = "place_paper", label = "Papel" },
    { id = "grams", label = "Gramos" },
    { id = "roll", label = "Enrollar" },
}

local function currentStepIndex()
    if stage == "done" then
        return #STEPS
    end
    for i, s in ipairs(STEPS) do
        if s.id == stage then
            return i
        end
    end
    return 1
end

local function activeSourceKey()
    if stage == "place_tray" then
        return "base"
    end
    if stage == "place_mono" then
        return "mono"
    end
    if stage == "hammer" and not hammerEquipped then
        return "hammer"
    end
    if stage == "place_paper" then
        return "paper"
    end
    return nil
end

local function paperSlotRelevant()
    return paperPlaced or stage == "place_paper" or stage == "grams" or stage == "roll" or stage == "done"
end

local function itemId(key)
    return tonumber(ITEMS[key])
end

local function notify(kind, msg)
    if exports.crp_notify and exports.crp_notify["Add" .. kind] then
        exports.crp_notify["Add" .. kind](exports.crp_notify, "Mesa de porros", msg)
    end
end

local COL = {}

local function themeColor(name, alpha)
    local t = Config.Theme or {}
    local c = t[name]
    if not c then
        return tocolor(255, 255, 255, alpha or 255)
    end
    if alpha ~= nil then
        return tocolor(c[1], c[2], c[3], alpha)
    end
    return TargetUI.rgba(c, c[4] or 255)
end

local function refreshThemeColors()
    COL.white = tocolor(255, 255, 255, 255)
    COL.bg150 = themeColor("bg", 150)
    COL.text = themeColor("text")
    COL.textDim = themeColor("textDim")
    COL.textDim180 = themeColor("textDim", 180)
    COL.textDim95 = themeColor("textDim", 95)
    COL.textDim130 = themeColor("textDim", 130)
    COL.textDim220 = themeColor("textDim", 220)
    COL.text90 = themeColor("text", 90)
    COL.text120 = themeColor("text", 120)
    COL.text220 = themeColor("text", 220)
    COL.text240 = themeColor("textDim", 240)
    COL.border28 = themeColor("border", 28)
    COL.border30 = themeColor("border", 30)
    COL.accent155 = themeColor("accent", 155)
    COL.cardHover = themeColor("cardHover", 255)
    COL.accent = themeColor("accent")
end

local panelRt = nil
local panelRtW, panelRtH = 0, 0
local panelDirty = true
local panelHasBg = false
local cachedUsesText = ""

local function markPanelDirty()
    panelDirty = true
end

local function destroyPanelRt()
    if isElement(panelRt) then
        destroyElement(panelRt)
    end
    panelRt = nil
    panelRtW, panelRtH = 0, 0
    panelDirty = true
end

local function ensurePanelRt(pw, ph)
    pw = math.floor(pw + 0.5)
    ph = math.floor(ph + 0.5)
    if pw < 1 or ph < 1 then
        return false
    end
    if isElement(panelRt) and panelRtW == pw and panelRtH == ph then
        return true
    end
    destroyPanelRt()
    panelRt = dxCreateRenderTarget(pw, ph, true)
    panelRtW, panelRtH = pw, ph
    panelDirty = true
    return isElement(panelRt)
end

local function refreshCachedTexts()
    cachedUsesText = "Bandeja " .. (toolUses.tray or 0) .. "u  ·  Martillo " .. (toolUses.hammer or 0) .. "u"
end

local function offsetSlot(slot, ox, oy)
    if not slot then
        return slot
    end
    if (ox or 0) == 0 and (oy or 0) == 0 then
        return slot
    end
    return {
        x = slot.x - ox,
        y = slot.y - oy,
        w = slot.w,
        h = slot.h,
    }
end

local function fastProgressBar(x, y, w, h, progress)
    progress = math.max(0, math.min(1, progress or 0))
    fastRect(x, y, w, h, COL.cardHover or themeColor("cardHover", 255), true)
    if progress > 0 then
        fastRect(x + 1, y + 1, math.max(1, math.floor((w - 2) * progress + 0.5)), h - 2, COL.accent or themeColor("accent"), true)
    end
end

local function drawTextBox(text, x1, y1, x2, y2, color, font, alignX, alignY, wordBreak)
    if not text or text == "" then
        return
    end
    alignX = alignX or "left"
    alignY = alignY or "center"
    local clip = wordBreak == true
    dxDrawText(text, x1, y1, x2, y2, color, 1, font, alignX, alignY, clip, wordBreak == true, porroPostGui(true))
end

local function imageExists(path)
    return cachedFileExists(path)
end

local function drawImage(path, x, y, w, h, alpha, postGUI)
    alpha = alpha or 255
    postGUI = porroPostGui(postGUI)
    if imageExists(path) then
        dxDrawImage(x, y, w, h, path, 0, 0, 0, tocolor(255, 255, 255, alpha), postGUI)
        return true
    end
    fastRect(x, y, w, h, themeColor("card", alpha), postGUI)
    return false
end

local function drawImageSquareFit(path, x, y, w, h, alpha, postGUI)
    alpha = alpha or 255
    postGUI = porroPostGui(postGUI)
    local pad = 4
    local size = math.max(16, math.min(w, h) - pad * 2)
    local ix = x + (w - size) * 0.5
    local iy = y + (h - size) * 0.5
    return drawImage(path, ix, iy, size, size, alpha, postGUI)
end

local function inBox(mx, my, x, y, w, h)
    return mx and my and mx >= x and mx <= x + w and my >= y and my <= y + h
end

local function getCursor()
    if not isCursorShowing() then
        return nil
    end
    local cx, cy = getCursorPosition()
    if not cx then
        return nil
    end
    local sw, sh = guiGetScreenSize()
    return cx * sw, cy * sh
end

local function resolveItemImagePath(id)
    id = tonumber(id)
    if not id then
        return nil
    end
    local cached = itemPathCache[id]
    if cached ~= nil then
        return cached ~= false and cached or nil
    end

    local path
    if id == itemId("paper") then
        path = IMAGES.paper_base
    elseif id == itemId("base") then
        path = IMAGES.bandeja_empty
    else
        local res = getResourceFromName("items")
        if res and getResourceState(res) == "running" then
            local ok, exportPath = pcall(function()
                return exports.items:getImage(id)
            end)
            if ok and exportPath and tostring(exportPath) ~= "" then
                path = tostring(exportPath)
            end
        end
        if not path then
            path = ":items/images/" .. tostring(id) .. ".png"
        end
    end

    itemPathCache[id] = path or false
    cachedFileExists(path)
    return path
end

local function drawUiTexture(readyKey, path, x, y, w, h, alpha)
    if uiReady[readyKey] and path then
        dxDrawImage(x, y, w, h, path, 0, 0, 0, tocolor(255, 255, 255, alpha or 255), porroPostGui(true))
        return true
    end
    return false
end

local function warmupPorroAssets()
    for key, path in pairs(UI) do
        uiReady[key] = cachedFileExists(path)
    end
    for _, path in pairs(IMAGES) do
        cachedFileExists(path)
    end
    for _, key in ipairs({ "base", "mono", "hammer", "paper", "result" }) do
        resolveItemImagePath(itemId(key))
    end
    TargetUI.loadFonts()
    fontTitle = TargetUI.font("title")
    fontSmall = TargetUI.font("small")
    refreshThemeColors()
    markPanelDirty()
end

local function drawItemIcon(x, y, w, h, id, alpha, postGUI)
    local path = resolveItemImagePath(id)
    if imageExists(path) then
        return drawImageSquareFit(path, x, y, w, h, alpha, postGUI)
    end
    fastRect(x, y, w, h, themeColor("card", alpha or 255), porroPostGui(postGUI))
    drawTextBox(tostring(id), x, y, x + w, y + h, themeColor("textDim", alpha or 255), fontSmall, "center", "center")
    return false
end

local function drawItemIconRotated(x, y, w, h, id, alpha, rot, offX, offY, postGUI)
    alpha = alpha or 255
    rot = rot or 0
    offX = offX or 0
    offY = offY or 0
    postGUI = porroPostGui(postGUI)
    local path = resolveItemImagePath(id)
    local pad = 4
    local size = math.max(16, math.min(w, h) - pad * 2)
    local ix = x + (w - size) * 0.5
    local iy = y + (h - size) * 0.5
    if imageExists(path) then
        dxDrawImage(ix + offX, iy + offY, size, size, path, rot, 0, 0, tocolor(255, 255, 255, alpha), postGUI)
        return true
    end
    fastRect(x, y, w, h, themeColor("card", alpha), postGUI)
    drawTextBox(tostring(id), x, y, x + w, y + h, themeColor("textDim", alpha), fontSmall, "center", "center")
    return false
end

local function drawGuideIcon(slot, id, customPath, alpha, ox, oy)
    if not slot then
        return
    end
    slot = offsetSlot(slot, ox, oy)
    alpha = alpha or GUIDE_GHOST
    local pad = 8
    local ix, iy = slot.x + pad, slot.y + pad
    local iw, ih = slot.w - pad * 2, slot.h - pad * 2
    if customPath then
        drawImageSquareFit(customPath, ix, iy, iw, ih, alpha, true)
    elseif id then
        drawItemIcon(ix, iy, iw, ih, id, alpha, true)
    end
end

local function drawBenchSlot(slot, kind, isTarget, ox, oy)
    if not slot or slot.w <= 0 then
        return
    end
    slot = offsetSlot(slot, ox, oy)
    local path, readyKey
    if isTarget then
        if kind == "paper" then
            path, readyKey = UI.slotTargetPaper, "slotTargetPaper"
        else
            path, readyKey = UI.slotTargetTray, "slotTargetTray"
        end
    elseif kind == "paper" then
        path, readyKey = UI.slotPaper, "slotPaper"
    else
        path, readyKey = UI.slotTray, "slotTray"
    end
    if drawUiTexture(readyKey, path, slot.x, slot.y, slot.w, slot.h) then
        return
    end
    fastRect(slot.x, slot.y, slot.w, slot.h, themeColor("card", isTarget and 255 or 230), true)
    if isTarget then
        slotOutline(slot.x + 2, slot.y + 2, slot.w - 4, slot.h - 4, themeColor("accent", 180), 2)
    end
end

local function drawInvSlot(slot, isSource, hover, disabled, ox, oy)
    if not slot then
        return
    end
    slot = offsetSlot(slot, ox, oy)
    if isSource then
        if hover and drawUiTexture("slotInvHover", UI.slotInvHover, slot.x, slot.y, slot.w, slot.h) then
            return
        end
        if drawUiTexture("slotInvActive", UI.slotInvActive, slot.x, slot.y, slot.w, slot.h) then
            return
        end
        fastRect(slot.x, slot.y, slot.w, slot.h, themeColor("accent", hover and 220 or 200), true)
        slotOutline(slot.x + 3, slot.y + 3, slot.w - 6, slot.h - 6, themeColor("text", 90), 1)
        return
    end
    if disabled then
        if drawUiTexture("slotInv", UI.slotInv, slot.x, slot.y, slot.w, slot.h, 115) then
            fastRect(slot.x, slot.y, slot.w, slot.h, tocolor(0, 0, 0, 60), true)
            return
        end
        fastRect(slot.x, slot.y, slot.w, slot.h, themeColor("card", 130), true)
        fastRect(slot.x, slot.y, slot.w, slot.h, tocolor(0, 0, 0, 75), true)
        return
    end
    if drawUiTexture("slotInv", UI.slotInv, slot.x, slot.y, slot.w, slot.h) then
        return
    end
    fastRect(slot.x, slot.y, slot.w, slot.h, themeColor("card", 220), true)
end

local function drawFlowArrow(x1, y1, x2, y2, alpha)
    alpha = alpha or 160
    local col = themeColor("accent", alpha)
    local postGUI = porroPostGui(true)
    dxDrawLine(x1, y1, x2, y2, col, 2.5, postGUI)
    local ang = math.atan2(y2 - y1, x2 - x1)
    local size = 8
    dxDrawLine(x2, y2, x2 - math.cos(ang - 0.5) * size, y2 - math.sin(ang - 0.5) * size, col, 2.5, postGUI)
    dxDrawLine(x2, y2, x2 - math.cos(ang + 0.5) * size, y2 - math.sin(ang + 0.5) * size, col, 2.5, postGUI)
end

local function slotCenter(slot)
    return slot.x + slot.w * 0.5, slot.y + slot.h * 0.5
end

local function drawStepGhost(ox, oy)
    if stage == "place_tray" and not trayOnTable then
        drawGuideIcon(slots.tray, itemId("base"), IMAGES.bandeja_empty, GUIDE_ACTIVE, ox, oy)
    elseif stage == "place_mono" and trayOnTable and trayState == "empty" then
        drawGuideIcon(slots.tray, itemId("mono"), IMAGES.bandeja_mono, GUIDE_ACTIVE, ox, oy)
    elseif stage == "place_paper" and not paperPlaced then
        drawGuideIcon(slots.paper, itemId("paper"), IMAGES.paper_base, GUIDE_ACTIVE, ox, oy)
    elseif stage == "grams" and paperPlaced and gramsDrags < GRAMS_DRAGS_NEED then
        drawGuideIcon(slots.paper, nil, IMAGES.gramos, GUIDE_ACTIVE, ox, oy)
    end
end

local function drawStepper(px, py, pw)
    local stepIdx = currentStepIndex()
    local y = py + 82
    local h = 28
    local gap = 6
    local totalGap = gap * (#STEPS - 1)
    local chipW = math.floor((pw - 40 - totalGap) / #STEPS)
    local x = px + 20

    for i, step in ipairs(STEPS) do
        local cx = x + (i - 1) * (chipW + gap)
        local done = i < stepIdx or stage == "done"
        local active = i == stepIdx and stage ~= "done"
        local bg
        if active then
            bg = themeColor("accent", 200)
        elseif done then
            bg = themeColor("cardHover", 220)
        else
            bg = themeColor("card", 170)
        end
        local chipPath, chipKey
        if active then
            chipPath, chipKey = UI.chipActive, "chipActive"
        elseif done then
            chipPath, chipKey = UI.chipDone, "chipDone"
        else
            chipPath, chipKey = UI.chipIdle, "chipIdle"
        end
        if not drawUiTexture(chipKey, chipPath, cx, y, chipW, h) then
            fastRect(cx, y, chipW, h, bg, true)
            if active then
                fastRect(cx, y + h - 3, chipW, 2, themeColor("accentHover"), true)
            end
        end
        local labelCol = active and themeColor("text") or (done and themeColor("textDim") or themeColor("textDim", 140))
        drawTextBox(step.label, cx, y, cx + chipW, y + h, labelCol, fontSmall, "center", "center")
    end
end

local function applyToolUses(data)
    data = data or {}
    toolUses.tray = tonumber(data.trayUses) or toolUses.tray
    toolUses.hammer = tonumber(data.hammerUses) or toolUses.hammer
    toolUses.max = tonumber(data.toolMaxUses) or toolUses.max or DEFAULT_TOOL_USES
    markPanelDirty()
end

local function stopRollSound()
    if isElement(rollSound) then
        stopSound(rollSound)
    end
    rollSound = nil
end

local function startRollSound()
    if isElement(rollSound) then
        return
    end
    if not cachedFileExists(ROLLING_SOUND) then
        return
    end
    rollSound = playSound(ROLLING_SOUND, true)
    if isElement(rollSound) then
        setSoundVolume(rollSound, ROLLING_SOUND_VOLUME)
    else
        rollSound = nil
    end
end

local function playHammerFx()
    local now = getTickCount()
    hammerSwingUntil = now + 240
    trayShakeUntil = now + 180
    if cachedFileExists(HAMMER_SOUND) then
        local snd = playSound(HAMMER_SOUND, false)
        if isElement(snd) then
            setSoundVolume(snd, HAMMER_SOUND_VOLUME)
        end
    end
end

local function hammerSwingRot()
    local now = getTickCount()
    if now >= hammerSwingUntil then
        return 0, 0, 0
    end
    local t = 1 - ((hammerSwingUntil - now) / 240)
    local rot = -42 + math.sin(t * math.pi) * 78
    local oy = math.sin(t * math.pi) * 14
    return rot, 0, oy
end

local function trayShakeOffset()
    local now = getTickCount()
    if now >= trayShakeUntil then
        return 0, 0
    end
    local t = 1 - ((trayShakeUntil - now) / 180)
    local amp = 4 * t
    return math.sin(now * 0.08) * amp, math.cos(now * 0.07) * amp
end

local function trayImagePath()
    if trayState == "mono" then
        return IMAGES.bandeja_mono
    end
    if trayState == "weed" then
        return IMAGES.bandeja_weed
    end
    if trayState == "weed_1" then
        return IMAGES.bandeja_weed_1
    end
    if trayState == "weed_2" then
        return IMAGES.bandeja_weed_2
    end
    return IMAGES.bandeja_empty
end

local function paperImagePath()
    if not paperPlaced then
        return nil
    end
    if stage == "done" then
        return resolveItemImagePath(itemId("result"))
    end
    if gramsDrags >= 3 then
        return IMAGES.paper_3
    end
    if gramsDrags == 2 then
        return IMAGES.paper_2
    end
    if gramsDrags == 1 then
        return IMAGES.paper_1
    end
    return IMAGES.paper_base
end

local function layoutBenchSlots()
    local traySize = 118
    local paperSize = 88
    local gap = 22
    local baseY = ui.benchY + ui.benchH - traySize - 22

    if paperSlotRelevant() then
        local totalW = traySize + gap + paperSize
        local startX = ui.benchX + (ui.benchW - totalW) * 0.5
        slots.tray = {
            x = startX,
            y = baseY,
            w = traySize,
            h = traySize,
        }
        slots.paper = {
            x = startX + traySize + gap,
            y = baseY + (traySize - paperSize) * 0.5,
            w = paperSize,
            h = paperSize,
        }
    else
        slots.tray = {
            x = ui.benchX + ui.benchW * 0.5 - traySize * 0.5,
            y = baseY,
            w = traySize,
            h = traySize,
        }
        slots.paper = { x = 0, y = 0, w = 0, h = 0 }
    end
end

local function rebuildLayout()
    local sw, sh = guiGetScreenSize()
    local panelW = math.min(680, sw * 0.9)
    local panelH = math.min(448, sh * 0.68)
    local px, py = (sw - panelW) / 2, (sh - panelH) / 2
    ui.sw, ui.sh = sw, sh
    ui.px, ui.py, ui.pw, ui.ph = px, py, panelW, panelH
    ui.closeX = px + panelW - 40
    ui.closeY = py + 14
    ui.closeS = 28

    ui.benchX = px + 24
    ui.benchY = py + 118
    ui.benchW = panelW - 48
    ui.benchH = 172

    ui.invY = py + panelH - 108
    ui.invH = 72

    local invItems = {
        { id = itemId("base"), key = "base", label = "Bandeja" },
        { id = itemId("mono"), key = "mono", label = "Moño" },
        { id = itemId("hammer"), key = "hammer", label = "Martillo" },
        { id = itemId("paper"), key = "paper", label = "Papel" },
    }
    ui.invSlots = {}
    local gap = 14
    local slotW = 84
    local totalW = #invItems * slotW + (#invItems - 1) * gap
    local startX = px + (panelW - totalW) / 2
    for i, it in ipairs(invItems) do
        ui.invSlots[#ui.invSlots + 1] = {
            x = startX + (i - 1) * (slotW + gap),
            y = ui.invY + 4,
            w = slotW,
            h = ui.invH,
            id = it.id,
            key = it.key,
            label = it.label,
        }
    end

    layoutBenchSlots()
    markPanelDirty()
end

local function setupCamera()
    if not isElement(tableElement) then
        return
    end
    local px, py, pz = getElementPosition(localPlayer)
    local tx, ty, tz = getElementPosition(tableElement)
    local camZ = pz + 0.62
    local lookZ = tz + 0.42
    setCameraMatrix(px, py, camZ, tx, ty, lookZ)
end

local function restoreCamera()
    setCameraTarget(localPlayer)
end

local function resetCycleState(keepTray)
    if keepTray then
        stage = "place_mono"
        trayOnTable = true
        trayState = "empty"
    else
        stage = "place_tray"
        trayOnTable = false
        trayState = "empty"
    end
    paperPlaced = false
    gramsDrags = 0
    hammerHits = 0
    hammerEquipped = false
    rolling = false
    rollStart = 0
    rollFinishQueued = false
    stopRollSound()
    dragging.active = false
    dragging.kind = nil
    dragging.itemId = nil
    markPanelDirty()
end

local function syncHandlers(attach)
    if attach and not renderHooked then
        addEventHandler("onClientRender", root, onPorroRender)
        addEventHandler("onClientClick", root, onPorroClick)
        addEventHandler("onClientKey", root, onPorroKey)
        renderHooked = true
    elseif not attach and renderHooked then
        removeEventHandler("onClientRender", root, onPorroRender)
        removeEventHandler("onClientClick", root, onPorroClick)
        removeEventHandler("onClientKey", root, onPorroKey)
        renderHooked = false
    end
end

function PorroCraft_close(forceServer)
    if not active then
        return
    end
    active = false
    stopRollSound()
    syncHandlers(false)
    destroyPanelRt()
    showCursor(false)
    guiSetInputMode("allow_binds")
    restoreCamera()
    tableElement = nil
    triggerEvent("cr_target:porro:session", resourceRoot, false)
    if forceServer then
        triggerServerEvent("cr_target:porro:cancel", resourceRoot)
    end
end

local function tryFinish()
    triggerServerEvent("cr_target:porro:finish", resourceRoot)
end

local function stageHint()
    if stage == "place_tray" then
        return "Arrastra la bandeja al centro de la mesa."
    end
    if stage == "place_mono" then
        return "Coloca el moño de marihuana sobre la bandeja."
    end
    if stage == "hammer" then
        if hammerEquipped then
            return "Haz clic en la bandeja para golpear (" .. hammerHits .. "/" .. HAMMER_HITS_NEED .. ")."
        end
        return "Toma el martillo y golpea la bandeja para triturar."
    end
    if stage == "place_paper" then
        return "Coloca el papel especial en la mesa."
    end
    if stage == "grams" then
        return "Arrastra gramos desde la bandeja al papel (" .. gramsDrags .. "/" .. GRAMS_DRAGS_NEED .. ")."
    end
    if stage == "roll" then
        return "Mantén clic sobre el papel para enrollar."
    end
    if stage == "done" then
        return "Porro listo."
    end
    return ""
end

local function trayHitBox()
    local s = slots.tray
    return s.x - 8, s.y - 8, s.w + 16, s.h + 16
end

local function canDragFromInv(id, key)
    if not id then
        return false
    end
    if stage == "place_tray" and key == "base" and not trayOnTable then
        return (counts.base or 0) > 0 and (toolUses.tray or 0) > 0
    end
    if stage == "place_mono" and key == "mono" and trayOnTable and trayState == "empty" then
        return (counts.mono or 0) > 0
    end
    if stage == "hammer" and key == "hammer" and trayState == "mono" then
        return (counts.hammer or 0) > 0 and (toolUses.hammer or 0) > 0
    end
    if stage == "place_paper" and key == "paper" and not paperPlaced then
        return (counts.paper or 0) > 0
    end
    return false
end

local function trayHasGrams()
    return trayState == "weed" or trayState == "weed_1" or trayState == "weed_2"
end

local function canDragGrams()
    return stage == "grams" and trayHasGrams() and paperPlaced and gramsDrags < GRAMS_DRAGS_NEED
end

local function applyTrayDrop()
    trayOnTable = true
    trayState = "empty"
    stage = "place_mono"
    markPanelDirty()
end

local function applyMonoDrop()
    trayState = "mono"
    stage = "hammer"
    markPanelDirty()
end

local function applyPaperDrop()
    paperPlaced = true
    gramsDrags = 0
    stage = "grams"
    layoutBenchSlots()
    markPanelDirty()
end

local function applyGramDrop()
    gramsDrags = gramsDrags + 1
    if gramsDrags == 1 then
        trayState = "weed_1"
    elseif gramsDrags == 2 then
        trayState = "weed_2"
    elseif gramsDrags >= GRAMS_DRAGS_NEED then
        trayState = "empty"
        stage = "roll"
    end
    markPanelDirty()
end

local function registerHammerHit()
    if stage ~= "hammer" or trayState ~= "mono" then
        return
    end
    hammerHits = hammerHits + 1
    playHammerFx()
    if hammerHits >= HAMMER_HITS_NEED then
        trayState = "weed"
        stage = "place_paper"
        hammerEquipped = false
        layoutBenchSlots()
    end
    markPanelDirty()
end

function onPorroClick(button, state)
    if not active or button ~= "left" then
        return
    end
    local mx, my = getCursor()

    if state == "down" then
        if inBox(mx, my, ui.closeX, ui.closeY, ui.closeS, ui.closeS) then
            PorroCraft_close(true)
            return
        end

        if stage == "hammer" and hammerEquipped then
            local bx, by, bw, bh = trayHitBox()
            if inBox(mx, my, bx, by, bw, bh) then
                registerHammerHit()
                return
            end
        end

        if stage == "grams" and canDragGrams() and inBox(mx, my, slots.tray.x, slots.tray.y, slots.tray.w, slots.tray.h) then
            dragging.active = true
            dragging.kind = "gramos"
            dragging.itemId = nil
            dragging.ox = mx - slots.tray.x
            dragging.oy = my - slots.tray.y
            return
        end

        for _, inv in ipairs(ui.invSlots or {}) do
            if inBox(mx, my, inv.x, inv.y, inv.w, inv.h) and canDragFromInv(inv.id, inv.key) then
                dragging.active = true
                dragging.kind = "item"
                dragging.itemId = inv.id
                dragging.ox = mx - inv.x
                dragging.oy = my - inv.y
                if inv.key == "hammer" then
                    hammerEquipped = true
                end
                return
            end
        end
    elseif state == "up" then
        if dragging.active then
            if dragging.kind == "item" then
                if dragging.itemId == itemId("base") and inBox(mx, my, slots.tray.x, slots.tray.y, slots.tray.w, slots.tray.h) then
                    applyTrayDrop()
                elseif dragging.itemId == itemId("mono") and inBox(mx, my, slots.tray.x, slots.tray.y, slots.tray.w, slots.tray.h) then
                    applyMonoDrop()
                elseif dragging.itemId == itemId("paper") and inBox(mx, my, slots.paper.x, slots.paper.y, slots.paper.w, slots.paper.h) then
                    applyPaperDrop()
                elseif dragging.itemId == itemId("hammer") then
                    local bx, by, bw, bh = trayHitBox()
                    if inBox(mx, my, bx, by, bw, bh) then
                        registerHammerHit()
                    end
                end
            elseif dragging.kind == "gramos" then
                if inBox(mx, my, slots.paper.x - 6, slots.paper.y - 6, slots.paper.w + 12, slots.paper.h + 12) then
                    applyGramDrop()
                end
            end
        end

        dragging.active = false
        dragging.kind = nil
        dragging.itemId = nil
    end
end

function onPorroKey(key, down)
    if not active or not down then
        return
    end
    if key == "escape" or key == "backspace" then
        PorroCraft_close(true)
        cancelEvent()
    end
end

local function drawPorroPanel(px, py, pw, ph)
    if drawUiTexture("panelBackground", UI.panelBackground, px, py, pw, ph) then
        return true
    end
    fastRect(px, py, pw, ph, themeColor("panel", 245), true)
    fastRect(px + 16, py, pw - 32, 3, themeColor("accent"), true)
    fastRect(px + 16, py + 58, pw - 32, 1, themeColor("border", 40), true)
    return false
end

local function paintPanelRt()
    local px, py, pw, ph = ui.px, ui.py, ui.pw, ui.ph
    fastRect(0, 0, pw, ph, themeColor("panel", 255))
    panelHasBg = drawPorroPanel(0, 0, pw, ph)

    drawTextBox("ARMAR PORRO", 20, 12, pw - 48, 38, COL.text, fontTitle, "left", "center")
    drawTextBox(cachedUsesText, 20, 38, pw - 48, 54, COL.textDim, fontSmall, "left", "center")

    if not drawUiTexture("btnClose", UI.btnClose, pw - 40, 14, ui.closeS, ui.closeS) then
        fastRect(pw - 40, 14, ui.closeS, ui.closeS, themeColor("card"), true)
        drawTextBox("×", pw - 40, 14, pw - 40 + ui.closeS, 14 + ui.closeS, COL.text, fontTitle, "center", "center")
    end

    drawStepper(0, 0, pw)
    if not panelHasBg then
        fastRect(20, 114, pw - 40, 1, COL.border30, true)
    end

    local benchX, benchY, benchW, benchH = 24, 118, pw - 48, 172
    if not panelHasBg then
        fastRect(benchX, benchY, benchW, benchH, themeColor("card", 200), true)
    end
    drawTextBox("Mesa de trabajo", benchX, benchY + 6, benchX + benchW, benchY + 28, COL.textDim180, fontSmall, "center", "center")

    local trayDropTarget = (stage == "place_tray" and not trayOnTable)
        or (stage == "place_mono" and trayOnTable and trayState == "empty")
        or (stage == "hammer" and trayState == "mono")
    local traySource = stage == "grams" and canDragGrams()
    local paperDropTarget = (stage == "place_paper" and not paperPlaced)
        or (stage == "grams" and paperPlaced and gramsDrags < GRAMS_DRAGS_NEED)
    local paperActive = stage == "roll" or stage == "done"

    if traySource then
        drawBenchSlot(slots.tray, "tray", false, px, py)
    else
        drawBenchSlot(slots.tray, "tray", trayDropTarget, px, py)
    end

    if paperSlotRelevant() then
        drawBenchSlot(slots.paper, "paper", paperDropTarget or paperActive, px, py)
    end

    drawStepGhost(px, py)

    fastRect(20, ui.invY - py - 14, pw - 40, 1, COL.border28, true)
    drawTextBox("Materiales", 24, ui.invY - py - 32, pw - 24, ui.invY - py - 12, COL.textDim, fontSmall, "left", "center")

    for _, inv in ipairs(ui.invSlots or {}) do
        local count = counts[inv.key] or 0
        drawInvSlot(inv, false, false, true, px, py)
        local iconAlpha = count > 0 and 80 or GUIDE_GHOST
        drawItemIcon(inv.x - px, inv.y - py, inv.w, inv.h, inv.id, iconAlpha, true)
        drawTextBox(
            inv.label,
            inv.x - px, inv.y - py + inv.h + 4, inv.x - px + inv.w, inv.y - py + inv.h + 22,
            count > 0 and COL.textDim95 or COL.textDim130,
            fontSmall, "center", "center"
        )
        if count > 0 then
            drawTextBox(
                "x" .. count,
                inv.x - px + 4, inv.y - py + 2, inv.x - px + inv.w - 4, inv.y - py + 20,
                COL.text120,
                fontSmall, "left", "center"
            )
        end
    end
end

local function bakePanelRt()
    refreshCachedTexts()
    local pw, ph = ui.pw, ui.ph
    if not ensurePanelRt(pw, ph) then
        return false
    end
    rtBakeActive = true
    dxSetRenderTarget(panelRt, true)
    paintPanelRt()
    dxSetRenderTarget()
    rtBakeActive = false
    panelDirty = false
    return true
end

local function paintPanelScreen()
    local px, py, pw, ph = ui.px, ui.py, ui.pw, ui.ph
    panelHasBg = drawPorroPanel(px, py, pw, ph)

    drawTextBox("ARMAR PORRO", px + 20, py + 12, px + pw - 48, py + 38, COL.text, fontTitle, "left", "center")
    drawTextBox(cachedUsesText, px + 20, py + 38, px + pw - 48, py + 54, COL.textDim, fontSmall, "left", "center")

    if not drawUiTexture("btnClose", UI.btnClose, ui.closeX, ui.closeY, ui.closeS, ui.closeS) then
        fastRect(ui.closeX, ui.closeY, ui.closeS, ui.closeS, themeColor("card"), true)
        drawTextBox("×", ui.closeX, ui.closeY, ui.closeX + ui.closeS, ui.closeY + ui.closeS, COL.text, fontTitle, "center", "center")
    end

    drawStepper(px, py, pw)
    if not panelHasBg then
        fastRect(px + 20, py + 114, pw - 40, 1, COL.border30, true)
    end

    if not panelHasBg then
        fastRect(ui.benchX, ui.benchY, ui.benchW, ui.benchH, themeColor("card", 200), true)
    end
    drawTextBox("Mesa de trabajo", ui.benchX, ui.benchY + 6, ui.benchX + ui.benchW, ui.benchY + 28, COL.textDim180, fontSmall, "center", "center")

    local trayDropTarget = (stage == "place_tray" and not trayOnTable)
        or (stage == "place_mono" and trayOnTable and trayState == "empty")
        or (stage == "hammer" and trayState == "mono")
    local traySource = stage == "grams" and canDragGrams()
    local paperDropTarget = (stage == "place_paper" and not paperPlaced)
        or (stage == "grams" and paperPlaced and gramsDrags < GRAMS_DRAGS_NEED)
    local paperActive = stage == "roll" or stage == "done"

    if traySource then
        drawBenchSlot(slots.tray, "tray", false)
    else
        drawBenchSlot(slots.tray, "tray", trayDropTarget)
    end

    if paperSlotRelevant() then
        drawBenchSlot(slots.paper, "paper", paperDropTarget or paperActive)
    end

    drawStepGhost()

    fastRect(px + 20, ui.invY - 14, pw - 40, 1, COL.border28, true)
    drawTextBox("Materiales", px + 24, ui.invY - 32, px + pw - 24, ui.invY - 12, COL.textDim, fontSmall, "left", "center")

    for _, inv in ipairs(ui.invSlots or {}) do
        local count = counts[inv.key] or 0
        drawInvSlot(inv, false, false, true)
        local iconAlpha = count > 0 and 80 or GUIDE_GHOST
        drawItemIcon(inv.x, inv.y, inv.w, inv.h, inv.id, iconAlpha, true)
        drawTextBox(
            inv.label,
            inv.x, inv.y + inv.h + 4, inv.x + inv.w, inv.y + inv.h + 22,
            count > 0 and COL.textDim95 or COL.textDim130,
            fontSmall, "center", "center"
        )
        if count > 0 then
            drawTextBox(
                "x" .. count,
                inv.x + 4, inv.y + 2, inv.x + inv.w - 4, inv.y + 20,
                COL.text120,
                fontSmall, "left", "center"
            )
        end
    end
end

local function updateRolling(mx, my)
    if stage ~= "roll" or not paperPlaced or gramsDrags < GRAMS_DRAGS_NEED then
        if rolling then
            rolling = false
            stopRollSound()
        end
        return 0
    end

    local onPaper = inBox(mx, my, slots.paper.x - 8, slots.paper.y - 8, slots.paper.w + 16, slots.paper.h + 16)
    local holdingRoll = getKeyState("mouse1") and onPaper
    local rollFrac = 0

    if holdingRoll then
        if not rolling then
            rolling = true
            rollStart = getTickCount()
            startRollSound()
        end
        rollFrac = math.min(1, (getTickCount() - rollStart) / ROLL_DURATION)
        if rollFrac >= 1 and not rollFinishQueued then
            rollFinishQueued = true
            stage = "done"
            rolling = false
            stopRollSound()
            markPanelDirty()
            setTimer(tryFinish, 350, 1)
        end
    else
        stopRollSound()
        if rolling and rollStart > 0 then
            rollFrac = math.min(1, (getTickCount() - rollStart) / ROLL_DURATION)
        end
    end

    return rollFrac
end

function onPorroRender()
    if not active then
        return
    end

    if panelDirty then
        if not bakePanelRt() then
            refreshCachedTexts()
        end
    end

    local mx, my = getCursor()
    local sw, sh = ui.sw, ui.sh
    local px, py, pw, ph = ui.px, ui.py, ui.pw, ui.ph
    local stepIdx = currentStepIndex()

    fastRect(0, 0, sw, sh, COL.bg150 or themeColor("bg", 150), true)

    if isElement(panelRt) then
        dxDrawImage(px, py, pw, ph, panelRt, 0, 0, 0, COL.white or tocolor(255, 255, 255, 255), true)
    else
        paintPanelScreen()
    end

    drawTextBox(
        "Paso " .. stepIdx .. " de " .. #STEPS .. " · " .. stageHint(),
        px + 20, py + 54, px + pw - 20, py + 80,
        COL.textDim, fontSmall, "left", "center", true
    )

    local closeHover = inBox(mx, my, ui.closeX, ui.closeY, ui.closeS, ui.closeS)
    if closeHover then
        if not drawUiTexture("btnCloseHover", UI.btnCloseHover, ui.closeX, ui.closeY, ui.closeS, ui.closeS) then
            fastRect(ui.closeX, ui.closeY, ui.closeS, ui.closeS, themeColor("accentHover"), true)
            drawTextBox("×", ui.closeX, ui.closeY, ui.closeX + ui.closeS, ui.closeY + ui.closeS, COL.text, fontTitle, "center", "center")
        end
    end

    if trayOnTable then
        local shakeX, shakeY = trayShakeOffset()
        drawImageSquareFit(
            trayImagePath(),
            slots.tray.x + shakeX, slots.tray.y + shakeY, slots.tray.w, slots.tray.h,
            255, true
        )
    end

    if paperPlaced and paperSlotRelevant() then
        if stage == "done" then
            drawItemIcon(slots.paper.x, slots.paper.y, slots.paper.w, slots.paper.h, itemId("result"), 255, true)
        else
            local pPath = paperImagePath()
            if pPath then
                drawImageSquareFit(pPath, slots.paper.x, slots.paper.y, slots.paper.w, slots.paper.h, 255, true)
            end
        end
    end

    local barW = ui.benchW - 80
    local barX = ui.benchX + 40
    local barY = ui.benchY + ui.benchH - 22

    if stage == "hammer" then
        fastProgressBar(barX, barY, barW, 8, hammerHits / HAMMER_HITS_NEED)
    elseif stage == "grams" and paperPlaced then
        fastProgressBar(barX, barY, barW, 8, gramsDrags / GRAMS_DRAGS_NEED)
    elseif stage == "roll" and paperPlaced and gramsDrags >= GRAMS_DRAGS_NEED then
        fastProgressBar(barX, barY, barW, 8, updateRolling(mx, my))
    end

    local sourceKey = activeSourceKey()
    local sourceInv = nil
    local dropSlot = nil

    if sourceKey then
        for _, inv in ipairs(ui.invSlots or {}) do
            if inv.key == sourceKey then
                sourceInv = inv
                break
            end
        end
    end

    local trayDropTarget = (stage == "place_tray" and not trayOnTable)
        or (stage == "place_mono" and trayOnTable and trayState == "empty")
        or (stage == "hammer" and trayState == "mono")
    local paperDropTarget = (stage == "place_paper" and not paperPlaced)
        or (stage == "grams" and paperPlaced and gramsDrags < GRAMS_DRAGS_NEED)

    if trayDropTarget or (stage == "hammer" and trayState == "mono") then
        dropSlot = slots.tray
    elseif paperDropTarget and stage ~= "grams" then
        dropSlot = slots.paper
    end

    for _, inv in ipairs(ui.invSlots or {}) do
        local allowed = canDragFromInv(inv.id, inv.key)
        local count = counts[inv.key] or 0
        local isSource = sourceKey ~= nil and inv.key == sourceKey and allowed
        if isSource then
            local hover = inBox(mx, my, inv.x, inv.y, inv.w, inv.h)
            drawInvSlot(inv, true, hover, false)
            drawItemIcon(inv.x, inv.y, inv.w, inv.h, inv.id, count > 0 and 255 or GUIDE_GHOST, true)
            drawTextBox(
                inv.label,
                inv.x, inv.y + inv.h + 4, inv.x + inv.w, inv.y + inv.h + 22,
                COL.text240, fontSmall, "center", "center"
            )
            if count > 0 then
                drawTextBox(
                    "x" .. count,
                    inv.x + 4, inv.y + 2, inv.x + inv.w - 4, inv.y + 20,
                    COL.text, fontSmall, "left", "center"
                )
            end
        end
    end

    if not dragging.active then
        if stage == "grams" and canDragGrams() and paperSlotRelevant() then
            local sx, sy = slotCenter(slots.tray)
            local tx, ty = slotCenter(slots.paper)
            drawFlowArrow(sx, sy, tx, ty, 155)
        elseif sourceInv and dropSlot then
            local sx = sourceInv.x + sourceInv.w * 0.5
            local sy = sourceInv.y - 4
            local tx, ty = slotCenter(dropSlot)
            if ty >= ui.benchY + 8 then
                drawFlowArrow(sx, sy, tx, ty, 155)
            end
        end
    end

    local hammerRot, hammerOx, hammerOy = hammerSwingRot()

    if dragging.active then
        local dx, dy = mx - dragging.ox, my - dragging.oy
        if dragging.kind == "gramos" then
            drawImage(IMAGES.gramos, dx, dy, 56, 56, 230, true)
        elseif dragging.kind == "item" and dragging.itemId then
            if dragging.itemId == itemId("hammer") or hammerEquipped then
                drawItemIconRotated(dx, dy, 56, 56, itemId("hammer"), 230, hammerRot, hammerOx, hammerOy, true)
            elseif dragging.itemId == itemId("base") then
                drawImage(IMAGES.bandeja_empty, dx, dy, 56, 56, 230, true)
            elseif dragging.itemId == itemId("mono") then
                drawItemIcon(dx, dy, 56, 56, itemId("mono"), 230, true)
            elseif dragging.itemId == itemId("paper") then
                drawImage(IMAGES.paper_base, dx, dy, 56, 56, 230, true)
            else
                drawItemIcon(dx, dy, 56, 56, dragging.itemId, 230, true)
            end
        end
    elseif hammerEquipped and stage == "hammer" then
        drawItemIconRotated(mx - 28, my - 28, 56, 56, itemId("hammer"), 220, hammerRot, hammerOx, hammerOy, true)
    end
end

function PorroCraft_open(element, countData)
    if active then
        PorroCraft_close(false)
    end
    tableElement = element
    counts = countData or {}
    applyToolUses(countData)
    warmupPorroAssets()
    resetCycleState(false)
    rebuildLayout()
    setupCamera()
    active = true
    showCursor(true)
    guiSetInputMode("no_binds")
    syncHandlers(true)
    triggerEvent("cr_target:porro:session", resourceRoot, true)
end

function PorroCraft_continue(countData)
    counts = countData or counts
    applyToolUses(countData)
    resetCycleState(true)
    rebuildLayout()
end

addEvent("cr_target:porro:open", true)
addEventHandler("cr_target:porro:open", resourceRoot, function(element, countData)
    PorroCraft_open(element, countData)
end)

addEvent("cr_target:porro:continue", true)
addEventHandler("cr_target:porro:continue", resourceRoot, function(countData)
    if active then
        PorroCraft_continue(countData)
    end
end)

addEvent("cr_target:porro:forceClose", true)
addEventHandler("cr_target:porro:forceClose", resourceRoot, function()
    PorroCraft_close(false)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    PorroCraft_close(false)
end)

addEventHandler("onClientRestore", root, function()
    if active then
        destroyPanelRt()
        refreshThemeColors()
        markPanelDirty()
    end
end)
