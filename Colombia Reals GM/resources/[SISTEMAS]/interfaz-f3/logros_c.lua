--[[
    Logros F3 — cliente. Interfaz tipo organizacion (anillo de nivel, stats, misiones semanales).
]]

F3LogrosUI = {
    data = nil,
    scroll = 0,
    hits = {},
    shownPct = 0,
    lastRequest = 0,
}

addEvent("f3logros:sync", true)
addEventHandler("f3logros:sync", root, function(payload)
    F3LogrosUI.data = payload
    if type(payload) ~= "table" or not payload.enabled then
        F3LogrosUI.shownPct = 0
    end
end)

function F3Logros_enabled()
    local d = F3LogrosUI.data
    return type(d) == "table" and d.enabled == true
end

function F3Logros_request(factionId)
    local now = getTickCount()
    if now - (F3LogrosUI.lastRequest or 0) < 400 then return end
    F3LogrosUI.lastRequest = now
    triggerServerEvent("f3logros:request", localPlayer, factionId)
end

local function moneyTxt(n)
    n = math.floor(tonumber(n) or 0)
    local s = tostring(n)
    local k
    while true do
        s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1.%2")
        if k == 0 then break end
    end
    return s
end

local function fmtReset(sec)
    sec = math.max(0, tonumber(sec) or 0)
    local d = math.floor(sec / 86400)
    local h = math.floor((sec % 86400) / 3600)
    local m = math.floor((sec % 3600) / 60)
    if d > 0 then
        return d .. "d " .. h .. "h"
    end
    return h .. "h " .. m .. "m"
end

local function col(rgb, a)
    a = a or 1
    return tocolor(rgb[1], rgb[2], rgb[3], math.floor(255 * a))
end

local function drawRing(cx, cy, radius, pct, level, xp, need, a)
    pct = math.max(0, math.min(1, pct or 0))
    local track = tocolor(42, 18, 22, math.floor(230 * a))
    local fill = tocolor(225, 29, 46, math.floor(255 * a))
    local inner = tocolor(16, 10, 12, math.floor(255 * a))
    local glow = tocolor(225, 29, 46, math.floor(55 * a))

    if dxDrawCircle then
        dxDrawCircle(cx, cy, radius + 6, 0, 360, glow, glow, 48)
        dxDrawCircle(cx, cy, radius, 0, 360, track, track, 64)
        local sweep = 360 * pct
        if sweep > 0.8 then
            dxDrawCircle(cx, cy, radius, -90, -90 + sweep, fill, tocolor(225, 80, 40, math.floor(180 * a)), math.max(12, math.floor(sweep / 5)))
        end
        dxDrawCircle(cx, cy, radius - 11, 0, 360, inner, inner, 48)
    else
        dxDrawRectangle(cx - radius, cy - radius, radius * 2, radius * 2, track)
        dxDrawRectangle(cx - radius + 10, cy - radius + 10, (radius - 10) * 2, (radius - 10) * 2, inner)
    end

    dxDrawText(tostring(level), cx - 40, cy - 28, cx + 40, cy + 8, col(F3.INK, a), 1, F3.fontHuge, "center", "center")
    dxDrawText("NIVEL", cx - 40, cy + 4, cx + 40, cy + 20, col(F3.ACCENT, a), 1, F3.fontBold, "center", "center")
    dxDrawText(tostring(xp) .. "/" .. tostring(need) .. " xp", cx - 50, cy + 22, cx + 50, cy + 38, col(F3.MUTED, a), 1, F3.fontRegular, "center", "center")
end

local function drawStat(x, y, w, h, iconKey, label, value, sub, a, accent)
    if not Components_plate("panels/stat_card", x, y, w, h, a, 8) then
        if type(UI_roundRect) == "function" then
            UI_roundRect(x, y, w, h, 22, 14, 16, math.floor(230 * a), 10)
        else
            dxDrawRectangle(x, y, w, h, tocolor(22, 14, 16, math.floor(230 * a)))
        end
    end
    if iconKey then
        Components_draw(iconKey, x + 10, y + (h - 18) / 2, 18, 18, a)
    end
    local tx = x + (iconKey and 34 or 12)
    dxDrawText(label, tx, y + 8, x + w - 10, y + 24, col(F3.MUTED, a), 1, F3.fontRegular, "left", "center")
    dxDrawText(value, tx, y + 24, x + w - 10, y + h - 8, col(accent and F3.ACCENT or F3.INK, a), 1, F3.fontBold, "left", "center")
    if sub and sub ~= "" then
        local vw = dxGetTextWidth(value, 1, F3.fontBold) or 40
        dxDrawText(sub, tx + vw + 8, y + 24, x + w - 10, y + h - 8, col(F3.MUTED2, a), 1, F3.fontRegular, "left", "center")
    end
end

function F3Logros_drawTile(tX, drawY, tile, a)
    local d = F3LogrosUI.data
    local done = (d and d.completed) or 0
    local total = (d and d.total) or 11
    local lv = (d and d.level) or 1
    dxDrawText(done .. "/" .. total .. "  ·  Nv. " .. lv, tX + 14, drawY + 42, tX + tile.w - 14, drawY + 64, F3.themeCol(F3.MUTED, a), 1, F3.fontRegular, "left", "center")
    local imgSize = math.min(78, math.floor(tile.w * 0.28), math.floor(tile.h * 0.55))
    local imgX = tX + tile.w - imgSize - 8
    local imgY = drawY + tile.h - imgSize - 8
    if fileExists("imgs/card_logros.png") then
        dxDrawImage(imgX, imgY, imgSize, imgSize, "imgs/card_logros.png", 0, 0, 0, tocolor(255, 255, 255, math.floor(220 * a)))
    end
end

function F3Logros_draw(mainX, mainY, fullW, fullH, contentY)
    if type(F3) ~= "table" then return end
    local d = F3LogrosUI.data
    F3LogrosUI.hits = {}
    local a = 1
    local padX = mainX + 16
    local innerW = fullW - 32

    if type(d) ~= "table" or not d.enabled then
        dxDrawText("Cargando logros de la organizacion...", padX, contentY + 40, mainX + fullW - 22, contentY + 80, col(F3.MUTED, a), 1, F3.fontBold, "left", "center")
        return
    end

    local bannerY, bannerH = contentY + 8, 118
    local ringReserve = 112
    local textRight = padX + innerW - ringReserve
    if not Components_draw("panels/banner", mainX + 12, bannerY, fullW - 24, bannerH, a) then
        dxDrawRectangle(mainX + 12, bannerY, fullW - 24, bannerH, tocolor(51, 19, 28, 230))
    end

    local name = string.upper(tostring(d.factionName or "ORGANIZACION"))
    local tag = tostring(d.factionTag or "")
    if tag ~= "" and tag:sub(1, 1) ~= "#" then
        tag = "#" .. tag
    end
    local nw = dxGetTextWidth(name, 1, F3.fontTitle) or 80
    local nameEnd = math.min(padX + nw + 2, textRight - 72)
    dxDrawText(name, padX, bannerY + 10, nameEnd, bannerY + 34, col(F3.INK, a), 1, F3.fontTitle, "left", "center", true)
    if tag ~= "" then
        dxDrawText(tag, nameEnd + 8, bannerY + 12, textRight, bannerY + 34, col(F3.ACCENT, a), 1, F3.fontBig, "left", "center", true)
    end
    local onlineTxt = tostring(d.membersOnline or 0) .. "/" .. tostring(d.membersTotal or 0) .. " miembros en linea"
    dxDrawText("•  " .. onlineTxt, padX, bannerY + 36, padX + 250, bannerY + 54, tocolor(34, 219, 119, 255), 1, F3.fontBold, "left", "center", true)
    dxDrawText("Reset semanal en  " .. fmtReset(d.resetIn), padX + 250, bannerY + 36, textRight, bannerY + 54, col(F3.MUTED, a), 1, F3.fontRegular, "right", "center", true)

    local lore = d.lore or ""
    dxDrawText(lore, padX, bannerY + 58, textRight, bannerY + bannerH - 10, col(F3.MUTED, a * 0.95), 1, F3.fontRegular, "left", "top", true, true)

    local ringR = 36
    local ringCx = mainX + fullW - 64
    local ringCy = bannerY + math.floor(bannerH / 2) - 4
    local need = math.max(1, tonumber(d.xpNeed) or 160)
    local xp = tonumber(d.xp) or 0
    local targetPct = xp / need
    local dt = 0.08
    F3LogrosUI.shownPct = F3LogrosUI.shownPct + (targetPct - F3LogrosUI.shownPct) * dt
    drawRing(ringCx, ringCy, ringR, F3LogrosUI.shownPct, d.level or 1, xp, need, a)

    local listTop = bannerY + bannerH + 26
    local listBottom = mainY + fullH - 52
    local rowH = 64
    local rowGap = 5
    local acts = d.acts or {}
    local visH = math.max(1, listBottom - listTop)
    local visRows = math.max(1, math.floor((visH + rowGap) / (rowH + rowGap)))
    local maxScroll = math.max(0, #acts - visRows)
    if F3LogrosUI.scroll > maxScroll then F3LogrosUI.scroll = maxScroll end
    if F3LogrosUI.scroll < 0 then F3LogrosUI.scroll = 0 end

    dxDrawText("MISIONES SEMANALES", padX, listTop - 20, padX + 300, listTop - 2, col(F3.MUTED2, a), 1, F3.fontBold, "left", "center")
    local pending = tonumber(d.pendingClaims) or 0
    if pending > 0 then
        dxDrawText(pending .. " recompensa(s) lista(s)", padX + 220, listTop - 20, padX + innerW, listTop - 2, col(F3.GREEN, a), 1, F3.fontBold, "left", "center")
    end

    for slot = 1, visRows do
        local i = F3LogrosUI.scroll + slot
        local act = acts[i]
        if not act then break end
        local ry = listTop + (slot - 1) * (rowH + rowGap)
        local hovered = isMouseInPosition(padX, ry, innerW, rowH)
        if not Components_draw(hovered and "panels/row_selected" or "panels/row", padX, ry, innerW, rowH, a) then
            dxDrawRectangle(padX, ry, innerW, rowH, hovered and tocolor(40, 22, 26, 240) or tocolor(20, 16, 18, 230))
        end

        local pct = 0
        if (act.goal or 0) > 0 then
            pct = math.min(100, ((act.progress or 0) / act.goal) * 100)
        end
        local done = (act.progress or 0) >= (act.goal or 1)
        Components_draw("icons/ic_trophy", padX + 12, ry + 12, 22, 22, a, done and 34 or F3.ACCENT[1], done and 197 or F3.ACCENT[2], done and 94 or F3.ACCENT[3])

        local textEnd = padX + innerW - 176
        dxDrawText(act.name or "Logro", padX + 42, ry + 6, textEnd, ry + 24, col(F3.INK, a), 1, F3.fontBold, "left", "center", true)
        dxDrawText(act.desc or "", padX + 42, ry + 24, textEnd, ry + 40, col(F3.MUTED, a), 1, F3.fontRegular, "left", "center", true)

        local rewardBits = { "$" .. moneyTxt(act.money or 0) }
        if type(act.items) == "table" then
            for j = 1, #act.items do
                rewardBits[#rewardBits + 1] = act.items[j]
            end
        end
        dxDrawText(table.concat(rewardBits, "  ·  ") .. "  ·  +" .. tostring(act.xp or 0) .. " XP", padX + 42, ry + 42, textEnd, ry + 58, col(F3.GREEN, a * 0.95), 1, F3.fontRegular, "left", "center", true)

        local meterX = padX + innerW - 168
        Components_progress(meterX, ry + 16, 58, 8, pct, a)
        local progCol = done and F3.GREEN or F3.INK
        dxDrawText((act.progress or 0) .. "/" .. (act.goal or 0), meterX, ry + 28, meterX + 58, ry + 46, col(progCol, a), 1, F3.fontBold, "center", "center")

        local btnX, btnY, btnW, btnH = padX + innerW - 100, ry + 16, 88, 32
        if act.claimed then
            Components_button("secondary", btnX, btnY, btnW, btnH, "COBRADO", 0.7, false, F3.fontKicker)
        elseif done then
            local btnHover = isMouseInPosition(btnX, btnY, btnW, btnH)
            Components_button("green", btnX, btnY, btnW, btnH, "RECLAMAR", 1, btnHover, F3.fontKicker)
            F3LogrosUI.hits[#F3LogrosUI.hits + 1] = { x = btnX, y = btnY, w = btnW, h = btnH, kind = "claim", id = act.id }
        else
            Components_button("secondary", btnX, btnY, btnW, btnH, "EN CURSO", 0.55, false, F3.fontKicker)
        end
    end

    -- footer
    local fy = mainY + fullH - 44
    dxDrawLine(mainX + 14, fy - 6, mainX + fullW - 14, fy - 6, tocolor(76, 29, 41, 255), 1)
    local claimAllW = 160
    local claimAllX = mainX + fullW - 22 - claimAllW
    local canAll = pending > 0
    local allHover = canAll and isMouseInPosition(claimAllX, fy, claimAllW, 32)
    Components_button(canAll and "green" or "secondary", claimAllX, fy, claimAllW, 32, "RECLAMAR TODO", canAll and 1 or 0.45, allHover, F3.fontKicker)
    if canAll then
        F3LogrosUI.hits[#F3LogrosUI.hits + 1] = { x = claimAllX, y = fy, w = claimAllW, h = 32, kind = "claimAll" }
    end
    dxDrawText((d.rankTitle or "Recluta") .. "  ·  Boost " .. tostring(d.boost or 1), padX, fy, claimAllX - 12, fy + 32, col(F3.MUTED, a), 1, F3.fontBold, "left", "center")
end

function F3Logros_click()
    local hits = F3LogrosUI.hits or {}
    for i = 1, #hits do
        local h = hits[i]
        if isMouseInPosition(h.x, h.y, h.w, h.h) then
            if type(F3) == "table" and F3.playUiClick then F3.playUiClick() end
            if h.kind == "claim" then
                triggerServerEvent("f3logros:claim", localPlayer, h.id)
            elseif h.kind == "claimAll" then
                triggerServerEvent("f3logros:claimAll", localPlayer)
            end
            return true
        end
    end
    return false
end

function F3Logros_scroll(delta)
    local d = F3LogrosUI.data
    local n = (d and d.acts and #d.acts) or 0
    F3LogrosUI.scroll = math.max(0, math.min(n, (F3LogrosUI.scroll or 0) + delta))
end
