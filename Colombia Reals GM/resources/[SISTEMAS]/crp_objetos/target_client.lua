--[[ Menú contextual tipo target para objetos crp_objetos ]]

ObjectTarget = ObjectTarget or {}

local CFG = (Config and Config.Target) or {}
local UI_COL = (Config and Config.UI and Config.UI.colors) or {}

local menuW = CFG.menuW or 248
local rowH = CFG.rowH or 38
local headerH = CFG.headerH or 52
local pad = CFG.pad or 10
local margin = CFG.margin or 12

local active = false
local menuOpen = false
local menuHoverId = nil
local pickHoverElement = nil
local eyeSize = CFG.eyeSize or 28
local scanDist = CFG.scanDist or 32
local renderAttached = false
local hudAttached = false
local menu = {
    x = 0, y = 0,
    element = nil,
    uid = "",
    model = 0,
    modelToken = nil,
    isSaved = false,
    rows = {},
}

local onTargetRender
local onTargetHudRender

local function syncTargetLoops()
    local need = active or menuOpen
    if need and not renderAttached then
        addEventHandler("onClientRender", root, onTargetRender)
        renderAttached = true
    elseif not need and renderAttached then
        removeEventHandler("onClientRender", root, onTargetRender)
        renderAttached = false
    end
    if need and not hudAttached then
        addEventHandler("onClientHUDRender", root, onTargetHudRender)
        hudAttached = true
    elseif not need and hudAttached then
        removeEventHandler("onClientHUDRender", root, onTargetHudRender)
        hudAttached = false
    end
end

local OPTIONS = {
    { id = "edit",       label = "Editar posición",  danger = false },
    { id = "scale_up",   label = "Escala +5%",       danger = false },
    { id = "scale_down", label = "Escala -5%",       danger = false },
    { id = "duplicate",  label = "Duplicar objeto",  danger = false },
    { id = "copy",       label = "Copiar datos",      danger = false },
    { id = "delete",     label = "Eliminar",          danger = true },
    { id = "close",      label = "Cerrar",            danger = false },
}

local function tocolorRGBA(c, r, g, b, a)
    if type(c) == "table" then
        return tocolor(c[1], c[2], c[3], c[4] or (a or 255))
    end
    return tocolor(r or 255, g or 255, b or 255, a or 255)
end

local function col(name, r, g, b, a)
    return tocolorRGBA(UI_COL[name], r, g, b, a)
end

local function getScreen()
    return guiGetScreenSize()
end

local function uiStretch(name, x, y, w, h)
    if GizmoAssets and GizmoAssets.drawUi then
        return GizmoAssets.drawUi(name, x, y, w, h, tocolor(255, 255, 255, 255), false)
    end
    return false
end

local function uiText(txt, x1, y1, x2, y2, color, bold, ax, ay)
    if not txt or txt == "" then return end
    local font = "default"
    if GizmoAssets and GizmoAssets.getUiFont then
        font = GizmoAssets.getUiFont(bold == true)
    elseif bold then
        font = "default-bold"
    end
    dxDrawText(txt, x1, y1, x2, y2, color or col("text"), 1, font, ax or "left", ay or "center", true, false, false, false)
end

local function isEditableObject(el)
    return el and isElement(el) and getElementType(el) == "object" and getElementData(el, "crp_objetos:editable") == true
end

local function isEditorBusy()
    if type(ObjectTarget.isEditorBusy) == "function" then
        return ObjectTarget.isEditorBusy()
    end
    return false
end

local function isAltHeld()
    return getKeyState("lalt") or getKeyState("ralt")
end

local function updateTargetCursor()
    if not active or isEditorBusy() then return end
    guiSetInputMode("allow_binds")
    if menuOpen or isAltHeld() then
        showCursor(true)
    else
        showCursor(false)
    end
end

local function getPickScreenCoords()
    local sw, sh = getScreen()
    if isCursorShowing() then
        local mx, my = getCursorPosition()
        if mx then
            return mx * sw, my * sh
        end
    end
    return sw * 0.5, sh * 0.5
end

local function highlightColor(hover)
    local key = hover and "highlightColorHover" or "highlightColor"
    local c = CFG[key] or UI_COL[key] or UI_COL.accentBright
    if type(c) == "table" then
        return tocolor(c[1], c[2], c[3], c[4] or 255)
    end
    return col("accentBright")
end

local function getObjectTopWorld(element)
    local x, y, z = getElementPosition(element)
    local minX, minY, minZ, maxX, maxY, maxZ = getElementBoundingBox(element)
    if maxZ then
        z = z + maxZ + 0.12
    else
        z = z + 0.35
    end
    return x, y, z
end

local function worldToScreen(x, y, z)
    return getScreenFromWorldPosition(x, y, z, 0.1, false)
end

local function drawEyeIcon(sx, sy, bright)
    if not sx or not sy then return end
    local name = bright and "target_eye_active" or "target_eye"
    local size = eyeSize
    local colTint = bright and tocolor(255, 255, 255, 255) or tocolorRGBA(CFG.eyeDimColor or UI_COL.accent, 201, 150, 46, 160)
    if GizmoAssets and GizmoAssets.drawUi then
        GizmoAssets.drawUi(name, sx - size * 0.5, sy - size * 0.5, size, size, colTint, true)
    end
end

local function drawHighlightBox(element, hover)
    local minX, minY, minZ, maxX, maxY, maxZ = getElementBoundingBox(element)
    if not minX then return end
    local pad = CFG.highlightPad or 0.06
    minX, minY, minZ = minX - pad, minY - pad, minZ - pad
    maxX, maxY, maxZ = maxX + pad, maxY + pad, maxZ + pad
    local ox, oy, oz = getElementPosition(element)
    local colLine = highlightColor(hover)
    local lw = CFG.highlightLine or 2.4

    local c = {
        { ox + minX, oy + minY, oz + minZ },
        { ox + maxX, oy + minY, oz + minZ },
        { ox + maxX, oy + maxY, oz + minZ },
        { ox + minX, oy + maxY, oz + minZ },
        { ox + minX, oy + minY, oz + maxZ },
        { ox + maxX, oy + minY, oz + maxZ },
        { ox + maxX, oy + maxY, oz + maxZ },
        { ox + minX, oy + maxY, oz + maxZ },
    }
    local edges = {
        {1,2},{2,3},{3,4},{4,1},
        {5,6},{6,7},{7,8},{8,5},
        {1,5},{2,6},{3,7},{4,8},
    }
    for _, e in ipairs(edges) do
        local a, b = c[e[1]], c[e[2]]
        dxDrawLine3D(a[1], a[2], a[3], b[1], b[2], b[3], colLine, lw, "postgui")
    end
end

local function getPickElementAtCursor()
    local sw, sh = getScreen()
    local sx, sy = getPickScreenCoords()
    local cx, cy, cz = getCameraMatrix()
    local wx, wy, wz = getWorldFromScreenPosition(sx, sy, 120)
    if not wx then return nil end
    local hit, _, _, _, hitElement = processLineOfSight(
        cx, cy, cz, wx, wy, wz,
        true, true, false, true, false, false, false, false, localPlayer
    )
    if hit and isEditableObject(hitElement) then
        return hitElement
    end
    return nil
end

local function collectAltEyeObjects()
    local px, py, pz = getElementPosition(localPlayer)
    local out = {}
    for _, obj in ipairs(getElementsByType("object", root, true)) do
        if isEditableObject(obj) then
            local x, y, z = getElementPosition(obj)
            if getDistanceBetweenPoints3D(px, py, pz, x, y, z) <= scanDist then
                out[#out + 1] = obj
            end
        end
    end
    return out
end

local function drawTargetWorldHints()
    if not active or menuOpen or isEditorBusy() then return end

    local alt = isAltHeld()
    local hoverEl = pickHoverElement

    if alt then
        for _, obj in ipairs(collectAltEyeObjects()) do
            if isElement(obj) then
                local tx, ty, tz = getObjectTopWorld(obj)
                local sx, sy = worldToScreen(tx, ty, tz)
                local isHover = (obj == hoverEl)
                drawEyeIcon(sx, sy, isHover)
                if isHover then
                    drawHighlightBox(obj, true)
                end
            end
        end
    elseif hoverEl and isElement(hoverEl) then
        drawHighlightBox(hoverEl, true)
        local tx, ty, tz = getObjectTopWorld(hoverEl)
        local sx, sy = worldToScreen(tx, ty, tz)
        drawEyeIcon(sx, sy, true)
    end
end

function ObjectTarget.updatePickHover()
    if not active or menuOpen or isEditorBusy() then
        pickHoverElement = nil
        return
    end
    pickHoverElement = getPickElementAtCursor()
end

local function readObjectMeta(el)
    local uid = tostring(getElementData(el, "crp_objetos:uid") or "")
    local model = tonumber(getElementModel(el)) or 0
    if exports and exports.newmodels_red and exports.newmodels_red.getElementModel then
        local ok, mid = pcall(function()
            return exports.newmodels_red:getElementModel(el)
        end)
        if ok and tonumber(mid) then
            model = tonumber(mid)
        end
    end
    local token = getElementData(el, "crp_objetos:modelToken")
    local isSaved = uid ~= "" and not uid:find("^base:")
    return uid, model, token, isSaved
end

local function clampMenuPos(px, py, totalH)
    local sw, sh = getScreen()
    local x = px + 14
    local y = py + 14
    if x + menuW > sw - margin then
        x = px - menuW - 14
    end
    if x < margin then x = margin end
    if y + totalH > sh - margin then
        y = sh - totalH - margin
    end
    if y < margin then y = margin end
    return x, y
end

local function rebuildMenuRows(menuX, menuY)
    menu.rows = {}
    local y = menuY + headerH
    for _, opt in ipairs(OPTIONS) do
        menu.rows[#menu.rows + 1] = {
            id = opt.id,
            label = opt.label,
            danger = opt.danger,
            x = menuX,
            y = y,
            w = menuW,
            h = rowH,
        }
        y = y + rowH
    end
    return y - menuY
end

local function closeMenu()
    menuOpen = false
    menu.element = nil
    menuHoverId = nil
    pickHoverElement = nil
    menu.rows = {}
    updateTargetCursor()
    syncTargetLoops()
end

function ObjectTarget.isActive()
    return active
end

function ObjectTarget.isOpen()
    return menuOpen
end

function ObjectTarget.setActive(state, silent)
    local wasActive = active
    active = state == true
    if not active then
        closeMenu()
        if not isEditorBusy() then
            showCursor(false)
            guiSetInputMode("allow_binds")
        end
    else
        guiSetInputMode("allow_binds")
        showCursor(false)
        if not silent and not wasActive then
            Notify.interact("Mira un objeto y clic para opciones. Mantén ALT para ver iconos.", "ALT")
        end
    end
    syncTargetLoops()
end

function ObjectTarget.openForElement(element, px, py)
    if not isEditableObject(element) then
        Notify.error("Ese objeto no pertenece a crp_objetos.")
        return false
    end
    if isEditorBusy() then
        Notify.warning("Cierra el editor antes de usar el target.")
        return false
    end

    local uid, model, token, isSaved = readObjectMeta(element)
    menu.element = element
    menu.uid = uid
    menu.model = model
    menu.modelToken = token
    menu.isSaved = isSaved

    local totalH = headerH + rowH * #OPTIONS
    menu.x, menu.y = clampMenuPos(px or getScreen() * 0.5, py or getScreen() * 0.5, totalH)
    rebuildMenuRows(menu.x, menu.y)
    menuOpen = true
    menuHoverId = nil
    updateTargetCursor()
    syncTargetLoops()
    return true
end

function ObjectTarget.close()
    closeMenu()
end

local function runAction(id)
    local el = menu.element
    if not isEditableObject(el) then
        closeMenu()
        return
    end
    if id == "close" then
        closeMenu()
        return
    end
    if id == "edit" then
        closeMenu()
        triggerServerEvent("crp_objetos:targetEdit", localPlayer, el)
        return
    end
    if id == "scale_up" then
        closeMenu()
        triggerServerEvent("crp_objetos:targetSetScale", localPlayer, el, 1.05)
        return
    end
    if id == "scale_down" then
        closeMenu()
        triggerServerEvent("crp_objetos:targetSetScale", localPlayer, el, 1 / 1.05)
        return
    end
    if id == "duplicate" then
        closeMenu()
        triggerServerEvent("crp_objetos:targetDuplicate", localPlayer, el)
        return
    end
    if id == "copy" then
        triggerServerEvent("crp_objetos:targetCopy", localPlayer, el)
        closeMenu()
        return
    end
    if id == "delete" then
        closeMenu()
        triggerServerEvent("crp_objetos:targetDelete", localPlayer, el)
        return
    end
end

local function hitMenuRow(px, py)
    for i = #menu.rows, 1, -1 do
        local r = menu.rows[i]
        if px >= r.x and px <= r.x + r.w and py >= r.y and py <= r.y + r.h then
            return r
        end
    end
    return nil
end

function ObjectTarget.handleClick(button, state, clickedElement, cursorX, cursorY)
    if button ~= "left" then return false end

    if menuOpen then
        if state == "down" then
            local hit = hitMenuRow(cursorX, cursorY)
            if hit then
                runAction(hit.id)
                return true
            end
            if not (cursorX >= menu.x and cursorX <= menu.x + menuW and cursorY >= menu.y and cursorY <= menu.y + headerH + rowH * #OPTIONS) then
                closeMenu()
            end
            return true
        end
        return true
    end

    if not active or state ~= "down" then return false end
    local targetEl = clickedElement
    if not isEditableObject(targetEl) then
        targetEl = pickHoverElement
    end
    if not isEditableObject(targetEl) then
        Notify.error("Clic en un objeto que no es de crp_objetos.")
        return true
    end
    return ObjectTarget.openForElement(targetEl, cursorX, cursorY)
end

function ObjectTarget.updateHover(cursorX, cursorY)
    if not menuOpen then
        menuHoverId = nil
        return
    end
    local hit = hitMenuRow(cursorX, cursorY)
    menuHoverId = hit and hit.id or nil
end

function ObjectTarget.draw()
    if not menuOpen or not menu.element then return end
    if not isElement(menu.element) then
        closeMenu()
        return
    end

    local x, y = menu.x, menu.y
    local totalH = headerH + rowH * #OPTIONS

    uiStretch("target_panel", x, y, menuW, 8)
    uiStretch("target_header", x, y, menuW, headerH)

    local title = menu.isSaved and ("Objeto #" .. menu.uid) or "Objeto del mapa"
    uiText(title, x + pad + 4, y + 10, x + menuW - pad, y + 28, col("accentBright"), true, "left", "center")
  local sub = "Modelo " .. tostring(menu.model)
    if menu.modelToken and tostring(menu.modelToken) ~= "" then
        sub = sub .. " · " .. tostring(menu.modelToken)
    end
    if menu.element and isElement(menu.element) then
        sub = sub .. " · escala " .. string.format("%.2f", getObjectScale(menu.element) or 1)
    end
    if not menu.isSaved then
        sub = sub .. " · solo esta sesión"
    end
    uiText(sub, x + pad + 4, y + 28, x + menuW - pad, y + headerH - 6, col("textDim"), false, "left", "center")

    for _, row in ipairs(menu.rows) do
        local hover = (menuHoverId == row.id)
        local tex = "target_row"
        if row.danger then
            tex = hover and "target_row_danger_hover" or "target_row_danger"
        elseif hover then
            tex = "target_row_hover"
        end
        uiStretch(tex, row.x, row.y, row.w, row.h)
        local labelCol = row.danger and (hover and col("error") or col("footerCancel")) or (hover and col("accentBright") or col("text"))
        uiText(row.label, row.x + pad + 8, row.y, row.x + row.w - pad, row.y + row.h, labelCol, false, "left", "center")
    end

    uiStretch("target_panel", x, y + totalH - 4, menuW, 8)
end

onTargetRender = function()
    ObjectTarget.draw()
end

onTargetHudRender = function()
    ObjectTarget.updatePickHover()
    updateTargetCursor()
    drawTargetWorldHints()
end

addEventHandler("onClientResourceStop", resourceRoot, function()
    if renderAttached then
        removeEventHandler("onClientRender", root, onTargetRender)
        renderAttached = false
    end
    if hudAttached then
        removeEventHandler("onClientHUDRender", root, onTargetHudRender)
        hudAttached = false
    end
end)

addEventHandler("onClientKey", root, function(key, pressed)
    if not pressed then return end
    if menuOpen and (key == "escape" or key == "backspace") then
        closeMenu()
        cancelEvent()
    end
end)

-- Export para un crp_target externo futuro
function addCrpObjetosTargetOptions(element)
    if isEditableObject(element) then
        local sw, sh = getScreen()
        local cx, cy = sw * 0.5, sh * 0.5
        if isCursorShowing() then
            local mx, my = getCursorPosition()
            if mx then cx, cy = mx * sw, my * sh end
        end
        ObjectTarget.setActive(true)
        ObjectTarget.openForElement(element, cx, cy)
        return true
    end
    return false
end
