--[[ Cliente — prensa de weed (solo 51014) ]]

local CFG = Config.PrensaWeed or {}
local WEED_ITEM = tonumber(CFG.items and CFG.items.weed) or 74
local MAX_WEED = math.max(1, tonumber(CFG.maxWeedUnits) or 16)
local RES = getResourceName(getThisResource())

local UI = {}
local fontTitle, fontSmall

local loadActive = false
local loadElement = nil
local loadState = { count = 0, state = "empty", max = MAX_WEED }
local invWeedCount = 0
local renderHooked = false
local dragging = false

local function stopPrensaProgress(cancelled)
    local res = getResourceFromName("crp_progress")
    if res and getResourceState(res) == "running" then
        pcall(function()
            exports.crp_progress:stopProgress(cancelled == true)
        end)
    end
end

local function resourceAssetPath(rel)
    rel = tostring(rel or ""):gsub("^/", "")
    if rel:find(":") then
        return rel
    end
    return ":" .. RES .. "/" .. rel
end

do
    local cfgUi = CFG.ui or {}
    UI.panelBackground = resourceAssetPath(cfgUi.panelBackground or "assets/others/fondo_weed.png")
    UI.slotTarget = resourceAssetPath(cfgUi.slotTarget or "assets/others/slot_target_tray.png")
    UI.slotInv = resourceAssetPath(cfgUi.slotInv or "assets/others/slot_inv.png")
    UI.slotInvHover = resourceAssetPath(cfgUi.slotInvHover or "assets/others/slot_inv_hover.png")
    UI.slotInvActive = resourceAssetPath(cfgUi.slotInvActive or "assets/others/slot_inv_active.png")
    UI.btnClose = resourceAssetPath(cfgUi.btnClose or "assets/others/btn_close.png")
    UI.btnCloseHover = resourceAssetPath(cfgUi.btnCloseHover or "assets/others/btn_close_hover.png")
end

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

local function cachedFileExists(path)
    return path and fileExists(path) == true
end

local function drawImage(path, x, y, w, h, alpha)
    if cachedFileExists(path) then
        dxDrawImage(x, y, w, h, path, 0, 0, 0, tocolor(255, 255, 255, alpha or 255), true)
        return true
    end
    dxDrawRectangle(x, y, w, h, themeColor("card", alpha or 220), true)
    return false
end

local function drawText(text, x1, y1, x2, y2, color, font, alignX, alignY)
    dxDrawText(text, x1, y1, x2, y2, color, 1, font, alignX or "left", alignY or "center", true, false, true)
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

local function inBox(mx, my, x, y, w, h)
    return mx and my and mx >= x and mx <= x + w and my >= y and my <= y + h
end

local function resolveItemImagePath(id)
    local res = getResourceFromName("items")
    if res and getResourceState(res) == "running" then
        local ok, exportPath = pcall(function()
            return exports.items:getImage(id)
        end)
        if ok and exportPath and tostring(exportPath) ~= "" then
            return tostring(exportPath)
        end
    end
    return ":items/images/" .. tostring(id) .. ".png"
end

local ui = {}

local COL = {}

local function refreshThemeColors()
    COL.bg150 = themeColor("bg", 150)
    COL.bg200 = themeColor("bg", 200)
    COL.card = themeColor("card", 235)
    COL.cardHover = themeColor("cardHover", 200)
    COL.accent = themeColor("accent")
    COL.accentSoft = themeColor("accent", 45)
    COL.text = themeColor("text")
    COL.textDim = themeColor("textDim")
    COL.border = themeColor("border", 180)
end

local function drawSlotOutline(x, y, w, h, color, thickness)
    thickness = thickness or 2
    dxDrawRectangle(x, y, w, thickness, color, true)
    dxDrawRectangle(x, y + h - thickness, w, thickness, color, true)
    dxDrawRectangle(x, y, thickness, h, color, true)
    dxDrawRectangle(x + w - thickness, y, thickness, h, color, true)
end

local function rebuildLayout()
    local sw, sh = guiGetScreenSize()
    local pw = math.min(580, sw * 0.86)
    local ph = math.min(420, sh * 0.68)
    ui.px, ui.py, ui.pw, ui.ph = (sw - pw) * 0.5, (sh - ph) * 0.5, pw, ph
    ui.closeX, ui.closeY, ui.closeS = ui.px + pw - 44, ui.py + 16, 28

    local contentTop = ui.py + 82
    local slotSize = 96
    local targetSize = 116
    local gap = 56
    local rowW = slotSize + gap + targetSize
    local rowX = ui.px + (pw - rowW) * 0.5
    local slotY = contentTop + 34

    ui.invSection = {
        x = rowX - 12,
        y = contentTop - 8,
        w = slotSize + 24,
        h = targetSize + 52,
    }
    ui.targetSection = {
        x = rowX + slotSize + gap - 16,
        y = contentTop - 8,
        w = targetSize + 32,
        h = targetSize + 52,
    }

    ui.invSlot = { x = rowX + (slotSize - 84) * 0.5, y = slotY + 8, w = 84, h = 84 }
    ui.targetSlot = {
        x = rowX + slotSize + gap + (targetSize - 108) * 0.5,
        y = slotY,
        w = 108,
        h = 108,
    }
    ui.arrow = {
        x = rowX + slotSize + (gap - 32) * 0.5,
        y = slotY + 42,
        w = 32,
        h = 24,
    }
    ui.hintY = slotY + targetSize + 42
end

local function syncLoadHandlers(attach)
    if attach and not renderHooked then
        addEventHandler("onClientRender", root, onPrensaLoadRender)
        addEventHandler("onClientClick", root, onPrensaLoadClick)
        addEventHandler("onClientKey", root, onPrensaLoadKey)
        renderHooked = true
    elseif not attach and renderHooked then
        removeEventHandler("onClientRender", root, onPrensaLoadRender)
        removeEventHandler("onClientClick", root, onPrensaLoadClick)
        removeEventHandler("onClientKey", root, onPrensaLoadKey)
        renderHooked = false
    end
end

function PrensaWeed_closeLoad(forceServer)
    if not loadActive then
        return
    end
    loadActive = false
    loadElement = nil
    dragging = false
    syncLoadHandlers(false)
    showCursor(false)
    guiSetInputMode("allow_binds")
    if forceServer then
        triggerServerEvent("cr_target:prensa:cancelLoad", localPlayer)
    end
end

function onPrensaLoadClick(button, state)
    if not loadActive or button ~= "left" then
        return
    end
    local mx, my = getCursor()
    if state == "down" then
        if inBox(mx, my, ui.closeX, ui.closeY, ui.closeS, ui.closeS) then
            PrensaWeed_closeLoad(true)
            return
        end
        local slot = ui.invSlot
        if inBox(mx, my, slot.x, slot.y, slot.w, slot.h) and invWeedCount > 0 and loadState.count < MAX_WEED then
            dragging = true
        end
    elseif state == "up" then
        if dragging then
            local target = ui.targetSlot
            local sec = ui.targetSection
            local onTarget = inBox(mx, my, target.x, target.y, target.w, target.h)
                or inBox(mx, my, sec.x, sec.y, sec.w, sec.h)
            if onTarget and loadElement then
                triggerServerEvent("cr_target:prensa:addWeed", localPlayer, loadElement)
            end
        end
        dragging = false
    end
end

function onPrensaLoadKey(key, down)
    if not loadActive or not down then
        return
    end
    if key == "escape" or key == "backspace" then
        PrensaWeed_closeLoad(true)
        cancelEvent()
    end
end

function onPrensaLoadRender()
    if not loadActive then
        return
    end
    refreshThemeColors()
    local mx, my = getCursor()
    local px, py, pw, ph = ui.px, ui.py, ui.pw, ui.ph
    local sw, sh = guiGetScreenSize()
    local count = tonumber(loadState.count) or 0
    local weedIcon = resolveItemImagePath(WEED_ITEM)

    dxDrawRectangle(0, 0, sw, sh, COL.bg200, true)
    drawImage(UI.panelBackground, px, py, pw, ph, 250)

    dxDrawRectangle(px + 1, py + 1, pw - 2, 3, COL.accent, true)
    drawText("CARGAR WEED", px + 24, py + 18, px + pw - 56, py + 46, COL.text, fontTitle, "left", "center")
    drawText(
        "Arrastra hoja meta (ítem 74) hacia la prensa",
        px + 24, py + 46, px + pw - 24, py + 68,
        COL.textDim, fontSmall, "left", "center"
    )

    if inBox(mx, my, ui.closeX, ui.closeY, ui.closeS, ui.closeS) then
        drawImage(UI.btnCloseHover, ui.closeX, ui.closeY, ui.closeS, ui.closeS, 255)
    else
        drawImage(UI.btnClose, ui.closeX, ui.closeY, ui.closeS, ui.closeS, 255)
    end

    local invSec = ui.invSection
    local tgtSec = ui.targetSection
    dxDrawRectangle(invSec.x, invSec.y, invSec.w, invSec.h, COL.card, true)
    dxDrawRectangle(tgtSec.x, tgtSec.y, tgtSec.w, tgtSec.h, COL.card, true)
    drawSlotOutline(invSec.x, invSec.y, invSec.w, invSec.h, COL.border, 1)
    drawSlotOutline(tgtSec.x, tgtSec.y, tgtSec.w, tgtSec.h, COL.border, 1)

    drawText("INVENTARIO", invSec.x, invSec.y + 10, invSec.x + invSec.w, invSec.y + 28, COL.textDim, fontSmall, "center", "center")
    drawText("PRENSA", tgtSec.x, tgtSec.y + 10, tgtSec.x + tgtSec.w, tgtSec.y + 28, COL.textDim, fontSmall, "center", "center")

    drawText("→", ui.arrow.x, ui.arrow.y, ui.arrow.x + ui.arrow.w, ui.arrow.y + ui.arrow.h, COL.accent, fontTitle, "center", "center")

    local target = ui.targetSlot
    drawImage(UI.slotTarget, target.x, target.y, target.w, target.h, 255)
    if count > 0 then
        drawImage(weedIcon, target.x + 22, target.y + 18, target.w - 44, target.h - 44, 255)
    end

    local badgeW, badgeH = 52, 22
    local badgeX = target.x + target.w - badgeW - 6
    local badgeY = target.y + 6
    dxDrawRectangle(badgeX, badgeY, badgeW, badgeH, COL.accentSoft, true)
    drawSlotOutline(badgeX, badgeY, badgeW, badgeH, COL.accent, 1)
    drawText(count .. " / " .. MAX_WEED, badgeX, badgeY, badgeX + badgeW, badgeY + badgeH, COL.text, fontSmall, "center", "center")

    local slot = ui.invSlot
    local hover = inBox(mx, my, slot.x, slot.y, slot.w, slot.h)
    if hover and invWeedCount > 0 and count < MAX_WEED then
        drawImage(UI.slotInvHover, slot.x, slot.y, slot.w, slot.h, 255)
    elseif invWeedCount > 0 then
        drawImage(UI.slotInvActive, slot.x, slot.y, slot.w, slot.h, 255)
    else
        drawImage(UI.slotInv, slot.x, slot.y, slot.w, slot.h, 200)
    end

    drawImage(weedIcon, slot.x + 14, slot.y + 10, slot.w - 28, slot.h - 32, invWeedCount > 0 and 255 or 90)
    drawText("x" .. invWeedCount, slot.x, slot.y + slot.h - 20, slot.x + slot.w, slot.y + slot.h - 4, COL.text, fontSmall, "center", "center")

    local hint = count >= MAX_WEED
        and "Prensa llena · cierra y usa Prensar weed"
        or (invWeedCount > 0 and "Suelta la hoja meta sobre la prensa" or "No tienes hoja meta (74) en el inventario")
    drawText(hint, px + 24, ui.hintY, px + pw - 24, ui.hintY + 24, COL.textDim, fontSmall, "center", "center")

    if dragging then
        drawImage(weedIcon, mx - 32, my - 32, 64, 64, 230)
    end
end

addEventHandler("onClientResourceStop", resourceRoot, function()
    PrensaWeed_closeLoad(false)
    stopPrensaProgress(true)
end)

function PrensaWeed_openLoad(element, state, weedCount)
    if loadActive then
        PrensaWeed_closeLoad(false)
    end
    TargetUI.loadFonts()
    fontTitle = TargetUI.font("title")
    fontSmall = TargetUI.font("small")
    refreshThemeColors()

    loadElement = element
    loadState = state or loadState
    invWeedCount = tonumber(weedCount) or 0
    rebuildLayout()
    loadActive = true
    showCursor(true)
    guiSetInputMode("no_binds")
    syncLoadHandlers(true)
end

addEventHandler("cr_target:prensa:openLoad", resourceRoot, function(element, state, weedCount)
    PrensaWeed_openLoad(element, state, weedCount)
end)

addEventHandler("cr_target:prensa:updateLoad", resourceRoot, function(state, weedCount)
    loadState = state or loadState
    invWeedCount = tonumber(weedCount) or invWeedCount
    rebuildLayout()
end)

addEventHandler("cr_target:prensa:forceClose", resourceRoot, function()
    PrensaWeed_closeLoad(false)
end)
