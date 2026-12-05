--[[ Selector de facción al invitar desde el target. ]]

InviteUI = {}

local ui = {
    open = false,
    target = nil,
    factions = {},
    hover = nil,
}

local function uiScale()
    local sw, sh = guiGetScreenSize()
    local s = math.min(sw / 1920, sh / 1080)
    return math.max(0.72, math.min(1.35, s)), sw, sh
end

local function sc(v)
    local s = uiScale()
    return math.max(1, math.floor(v * s + 0.5))
end

local function font(kind)
    return TargetAssets.getFont(kind or "body")
end

local function cursorPos()
    if not isCursorShowing() then
        return nil
    end
    local mx, my = getCursorPosition()
    if not mx then
        return nil
    end
    local sw, sh = guiGetScreenSize()
    return mx * sw, my * sh
end

local function hit(r, px, py)
    return r and px >= r.x and px <= r.x + r.w and py >= r.y and py <= r.y + r.h
end

local function layout()
    local _, sw, sh = uiScale()
    local count = math.max(1, math.min(#ui.factions, 8))
    local w = sc(420)
    local top = sc(64)
    local rowH = sc(40)
    local gap = sc(6)
    local pad = sc(12)
    local bot = sc(14)
    local rowW = w - sc(24)
    local rowsH = count * rowH + math.max(0, count - 1) * gap
    local h = top + pad + rowsH + gap + rowH + pad + bot
    local x = math.floor((sw - w) / 2)
    local y = math.floor(sh * 0.5 - h * 0.5)
    local rows = {}
    local ry = y + top + pad
    for i = 1, count do
        rows[i] = { x = x + sc(12), y = ry, w = rowW, h = rowH, index = i }
        ry = ry + rowH + gap
    end
    return {
        x = x, y = y, w = w, h = h, top = top,
        rows = rows,
        cancel = { x = x + sc(12), y = ry, w = rowW, h = rowH },
        close = {
            x = x + w - sc(14) - sc(12) - sc(26),
            y = y + math.max(sc(8), math.floor((top - sc(26)) / 2)),
            w = sc(26),
            h = sc(26),
        },
    }
end

local function drawText(text, x, y, w, h, color, kind, ax)
    dxDrawText(text, x, y, x + w, y + h, color, 1, font(kind), ax or "left", "center", true, false, true)
end

local function sendFaction(row)
    if not row or not isElement(ui.target) then
        InviteUI.close()
        return
    end
    local factionID = tonumber(row.id)
    if not factionID then
        return
    end
    local lookup = getPlayerName(ui.target):gsub("_", " ")
    triggerServerEvent("facc:sendInvite", localPlayer, factionID, lookup)
    InviteUI.close()
end

local function drawInvite()
    if not ui.open then
        return
    end
    local box = layout()
    local cx, cy = cursorPos()
    ui.hover = nil
    if cx then
        if hit(box.close, cx, cy) then
            ui.hover = "close"
        elseif hit(box.cancel, cx, cy) then
            ui.hover = "cancel"
        else
            for i = 1, #box.rows do
                if hit(box.rows[i], cx, cy) then
                    ui.hover = i
                    break
                end
            end
        end
    end

    TargetUI.drawChamfer(box.x, box.y, box.w, box.h, "#0A0C10", "#4A1722", true)
    TargetUI.drawAccentCorners(box.x, box.y, box.w, box.h, true)
    dxDrawRectangle(box.x + sc(14), box.y + box.top, box.w - sc(28), 1, tocolor(74, 23, 34, 255), true)

    local title = "INVITAR"
    local who = (TargetPlayers and TargetPlayers.menuTitle and isElement(ui.target) and TargetPlayers.menuTitle(ui.target)) or ""
    local titleRight = box.close.x - sc(8)
    drawText(title, box.x + sc(28), box.y + sc(6), titleRight - (box.x + sc(28)), sc(26), tocolor(244, 244, 245, 255), "title", "left")
    if who ~= "" then
        drawText(who, box.x + sc(28), box.y + sc(30), titleRight - (box.x + sc(28)), sc(24), tocolor(155, 152, 148, 255), "small", "left")
    end
    TargetAssets.drawPlate("close", box.close.x, box.close.y, box.close.w, box.close.h, true)

    for i, rect in ipairs(box.rows) do
        local faction = ui.factions[i]
        local plate = (ui.hover == i) and "row_on" or "row"
        TargetAssets.drawPlate(plate, rect.x, rect.y, rect.w, rect.h, true)
        local name = tostring(faction and faction.name or "Faccion")
        drawText(string.upper(name), rect.x + sc(14), rect.y, rect.w - sc(78), rect.h, tocolor(244, 244, 245, 255), "body", "left")
        drawText(tostring(faction and faction.id or ""), rect.x, rect.y, rect.w - sc(14), rect.h, tocolor(155, 152, 148, 255), "small", "right")
    end

    local cancelPlate = (ui.hover == "cancel") and "row_danger_on" or "row_danger"
    TargetAssets.drawPlate(cancelPlate, box.cancel.x, box.cancel.y, box.cancel.w, box.cancel.h, true)
    drawText("CANCELAR", box.cancel.x, box.cancel.y, box.cancel.w, box.cancel.h, tocolor(239, 28, 49, 255), "body", "center")
end

local function onClick(button, state)
    if not ui.open or button ~= "left" or state ~= "down" then
        return
    end
    local cx, cy = cursorPos()
    if not cx then
        return
    end
    local box = layout()
    if hit(box.close, cx, cy) or hit(box.cancel, cx, cy) then
        InviteUI.close()
        return
    end
    for i, rect in ipairs(box.rows) do
        if hit(rect, cx, cy) then
            sendFaction(ui.factions[i])
            return
        end
    end
    if not (cx >= box.x and cx <= box.x + box.w and cy >= box.y and cy <= box.y + box.h) then
        InviteUI.close()
    end
end

local function onKey(key, press)
    if not ui.open or not press then
        return
    end
    if key == "escape" then
        InviteUI.close()
        cancelEvent()
    end
end

function InviteUI.isOpen()
    return ui.open
end

function InviteUI.close()
    if not ui.open then
        return
    end
    ui.open = false
    ui.target = nil
    ui.factions = {}
    ui.hover = nil
    removeEventHandler("onClientRender", root, drawInvite)
    removeEventHandler("onClientClick", root, onClick)
    removeEventHandler("onClientKey", root, onKey)
    showCursor(false)
    guiSetInputMode("allow_binds")
end

function InviteUI.open(target, factions)
    InviteUI.close()
    ui.open = true
    ui.target = target
    ui.factions = factions or {}
    showCursor(true)
    guiSetInputMode("no_binds")
    addEventHandler("onClientRender", root, drawInvite)
    addEventHandler("onClientClick", root, onClick)
    addEventHandler("onClientKey", root, onKey, true, "high+100")
end

addEvent("crp_target:inviteOptions", true)
addEventHandler("crp_target:inviteOptions", root, function(target, factions)
    if source ~= localPlayer then
        return
    end
    if type(factions) ~= "table" or #factions == 0 or not isElement(target) then
        return
    end
    if #factions == 1 then
        local lookup = getPlayerName(target):gsub("_", " ")
        triggerServerEvent("facc:sendInvite", localPlayer, tonumber(factions[1].id), lookup)
        return
    end
    InviteUI.open(target, factions)
end)
