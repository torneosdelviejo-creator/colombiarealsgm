local panelVisible = false
local currentVehicle = nil
local controlsById = {}
local layoutItems = {}
local pending = {}
local hoverId = nil
local mouseWasDown = false
local layout = nil

local EVENT_TOGGLE_DOOR = "ventanas:toggleDoor"
local EVENT_SYNC_DOOR = "ventanas:syncDoor"
local EVENT_TOGGLE_WINDOW = "ventanas:toggleWindow"
local EVENT_SYNC_WINDOW = "ventanas:syncWindow"
local EVENT_ACTION_DENIED = "ventanas:actionDenied"

local function canUsePanel()
    local vehicle = getPedOccupiedVehicle(localPlayer)
    if not vehicle then
        return false, nil
    end

    local category = VehicleParts.getVehicleCategory(vehicle)
    if category == "bike" or category == "unsupported" or category == "none" then
        return false, vehicle
    end

    if Config.driverOnlyDoors and getPedOccupiedVehicleSeat(localPlayer) ~= 0 then
        if not Config.anyOccupantWindows then
            return false, vehicle
        end
    end

    return true, vehicle
end

local function getControlIconFile(ctrl, isOpen)
    local files = Config.IconFiles[ctrl.iconKey]
    if not files then
        return nil
    end
    return isOpen and files.cerrar or files.abrir
end

local function isPartOpen(vehicle, ctrl)
    if ctrl.kind == "door" then
        return VehicleParts.isDoorOpen(vehicle, ctrl.door)
    end
    return VehicleParts.isWindowOpen(vehicle, ctrl.window)
end

local function canClickControl(ctrl)
    local vehicle = getPedOccupiedVehicle(localPlayer)
    if not vehicle then
        return false
    end

    if ctrl.kind == "door" then
        if Config.driverOnlyDoors and getPedOccupiedVehicleSeat(localPlayer) ~= 0 then
            return false
        end
        return true
    end

    if Config.anyOccupantWindows then
        return true
    end

    return getPedOccupiedVehicleSeat(localPlayer) == 0
end

local function placeIcon(gridX, gridY, cellW, cellH, col, ctrl)
    local iconSize = UI.scale(Config.iconSize)
    local colGap = UI.scale(Config.colGap)
    local x = gridX + col * (cellW + colGap) + (cellW - iconSize) / 2
    local y = gridY + (cellH - iconSize) / 2
    table.insert(layoutItems, {
        ctrl = ctrl,
        x = x,
        y = y,
        w = iconSize,
        h = iconSize,
        hitX = gridX + col * (cellW + colGap),
        hitY = gridY,
        hitW = cellW,
        hitH = cellH,
    })
end

local function rebuildLayout(vehicle)
    controlsById = {}
    layoutItems = {}

    for _, ctrl in ipairs(VehicleParts.buildControls(vehicle)) do
        controlsById[ctrl.id] = ctrl
    end

    local category = VehicleParts.getVehicleCategory(vehicle)
    local sections = (category == "four_door") and Config.SectionsFourDoor or Config.SectionsTwoDoor

    local iconSize = UI.scale(Config.iconSize)
    local colGap = UI.scale(Config.colGap)
    local rowGap = UI.scale(Config.rowGap)
    local sectionGap = UI.scale(Config.sectionGap)
    local padX = UI.scale(Config.panelPadX)
    local padY = UI.scale(Config.panelPadY)
    local sectionLabelH = UI.scale(11)
    local headerH = UI.scale(22)
    local footerH = UI.scale(13)

    local cellW = iconSize + UI.scale(4)
    local cellH = iconSize + UI.scale(2)
    local gridW = cellW * 3 + colGap * 2

    local contentH = 0
    local sectionMeta = {}

    for _, section in ipairs(sections) do
        if section.label then
            contentH = contentH + sectionLabelH
        end
        contentH = contentH + #section.rows * cellH + (#section.rows - 1) * rowGap
        contentH = contentH + sectionGap
        table.insert(sectionMeta, section)
    end
    contentH = math.max(0, contentH - sectionGap)

    local panelW = gridW + padX * 2
    local panelH = headerH + contentH + footerH + padY * 2
    local sw, sh = guiGetScreenSize()
    local panelX = (sw - panelW) / 2
    local panelY = sh - panelH - UI.scale(Config.panelBottomOffset)
    local closeSize = UI.scale(Config.closeBtnSize or 20)

    local sectionLabels = {}
    local gridX = panelX + padX
    local cursorY = panelY + padY + headerH
    local closeBtn = {
        x = panelX + panelW - padX - closeSize,
        y = panelY + padY + (headerH - closeSize) / 2,
        w = closeSize,
        h = closeSize,
    }

    for si, section in ipairs(sectionMeta) do
        if section.label then
            table.insert(sectionLabels, {
                text = section.label,
                y = cursorY,
            })
            cursorY = cursorY + sectionLabelH
        end

        for ri, row in ipairs(section.rows) do
            for col = 0, 2 do
                local ctrlId = row[col + 1]
                if ctrlId and controlsById[ctrlId] then
                    placeIcon(gridX, cursorY, cellW, cellH, col, controlsById[ctrlId])
                end
            end
            cursorY = cursorY + cellH
            if ri < #section.rows then
                cursorY = cursorY + rowGap
            end
        end

        if si < #sectionMeta then
            cursorY = cursorY + sectionGap
        end
    end

    return {
        x = panelX,
        y = panelY,
        w = panelW,
        h = panelH,
        category = category,
        gridX = gridX,
        gridW = gridW,
        headerH = headerH,
        footerH = footerH,
        sectionLabels = sectionLabels,
        sectionLabelH = sectionLabelH,
        closeBtn = closeBtn,
    }
end

local panelRenderAttached = false
local syncPanelRender

local function setPanelVisible(state)
    panelVisible = state == true
    if panelVisible then
        local ok, vehicle = canUsePanel()
        if not ok then
            panelVisible = false
            outputChatBox("No puedes usar el panel en este vehículo.", 255, 120, 80)
            showCursor(false)
            syncPanelRender()
            return
        end
        currentVehicle = vehicle
        layout = rebuildLayout(vehicle)
        if not layout then
            panelVisible = false
            outputChatBox("Este vehículo no tiene controles disponibles.", 255, 120, 80)
            showCursor(false)
            syncPanelRender()
            return
        end
        showCursor(true)
    else
        showCursor(false)
        hoverId = nil
        pending = {}
    end
    syncPanelRender()
end

local function togglePanel()
    setPanelVisible(not panelVisible)
end

local function onPartClick(ctrl)
    local vehicle = getPedOccupiedVehicle(localPlayer)
    if not vehicle or vehicle ~= currentVehicle then
        setPanelVisible(false)
        return
    end

    if not canClickControl(ctrl) or pending[ctrl.id] then
        return
    end

    local open = not isPartOpen(vehicle, ctrl)
    pending[ctrl.id] = true

    if ctrl.kind == "door" then
        triggerServerEvent(EVENT_TOGGLE_DOOR, resourceRoot, vehicle, ctrl.door, open)
    else
        triggerServerEvent(EVENT_TOGGLE_WINDOW, resourceRoot, vehicle, ctrl.window, open)
    end
end

local function renderPanel()
    if not panelVisible then
        return
    end

    local ok, vehicle = canUsePanel()
    if not ok or vehicle ~= currentVehicle then
        setPanelVisible(false)
        return
    end

    if not layout or #layoutItems == 0 then
        layout = rebuildLayout(vehicle)
        if not layout then
            setPanelVisible(false)
            return
        end
    end

    hoverId = nil
    local tooltipText, tooltipColor
    local closeHovered = false

    UI.drawPanel(layout.x, layout.y, layout.w, layout.h)

    for _, item in ipairs(layoutItems) do
        local ctrl = item.ctrl
        local enabled = canClickControl(ctrl) and not pending[ctrl.id]
        local hovered = UI.isCursorOn(item.hitX or item.x, item.hitY or item.y, item.hitW or item.w, item.hitH or item.h)
        local hx, hy = item.hitX or item.x, item.hitY or item.y
        local hw, hh = item.hitW or item.w, item.hitH or item.h

        UI.drawIconCell(hx, hy, hw, hh, hovered, enabled)

        if hovered then
            hoverId = ctrl.id
            local isOpen = isPartOpen(vehicle, ctrl)
            local action = isOpen and "Cerrar" or "Abrir"
            tooltipText = action .. " · " .. ctrl.label
            tooltipColor = isOpen and UI.tocolor(Config.colorTooltipClose) or UI.tocolor(Config.colorTooltipOpen)
        end
    end

    for _, item in ipairs(layoutItems) do
        local ctrl = item.ctrl
        local isOpen = isPartOpen(vehicle, ctrl)
        local enabled = canClickControl(ctrl) and not pending[ctrl.id]
        local alpha = enabled and 255 or Config.colorIconDisabled[4]

        if not UI.drawPngIcon(getControlIconFile(ctrl, isOpen), item.x, item.y, item.w, alpha) then
            UI.drawText("?", item.x, item.y, item.x + item.w, item.y + item.h, tocolor(255, 255, 255, 180), "bold", "center", "center")
        end

        if pending[ctrl.id] then
            dxDrawRectangle(item.x, item.y, item.w, item.h, tocolor(0, 0, 0, 110), true)
        end
    end

    local categoryLabel = VehicleParts.getCategoryLabel(layout.category)
    local headerTop = layout.y + UI.scale(4)

    if layout.closeBtn then
        local cb = layout.closeBtn
        closeHovered = UI.isCursorOn(cb.x, cb.y, cb.w, cb.h)
        UI.drawIconCell(cb.x, cb.y, cb.w, cb.h, closeHovered, true)
        UI.drawText(
            "×",
            cb.x, cb.y, cb.x + cb.w, cb.y + cb.h,
            closeHovered and UI.tocolor(Config.colorCloseHover) or UI.tocolor(Config.colorClose),
            "bold", "center", "center"
        )
    end

    UI.drawText(
        "Control del vehículo",
        layout.x + UI.scale(12), headerTop,
        layout.x + layout.w - UI.scale(12), headerTop + layout.headerH,
        UI.tocolor(Config.colorHeader),
        "bold", "left", "center"
    )
    if categoryLabel ~= "" then
        local padX = UI.scale(6)
        local badgeH = UI.scale(16)
        local badgeY = headerTop + (layout.headerH - badgeH) / 2
        local tw = dxGetTextWidth(categoryLabel, 1, UI.getFont("medium"))
        local badgeW = tw + padX * 2
        local badgeX = layout.closeBtn.x - UI.scale(8) - badgeW
        UI.drawBadgeBg(badgeX, badgeY, badgeW, badgeH)
        UI.drawText(
            categoryLabel,
            badgeX + padX, badgeY,
            badgeX + badgeW - padX, badgeY + badgeH,
            UI.tocolor(Config.colorHeader),
            "medium", "center", "center"
        )
    end

    for _, sl in ipairs(layout.sectionLabels or {}) do
        UI.drawSectionLine(layout.gridX, sl.y + layout.sectionLabelH - 2, layout.gridW)
        UI.drawText(
            sl.text,
            layout.gridX, sl.y,
            layout.gridX + layout.gridW, sl.y + layout.sectionLabelH - 3,
            UI.tocolor(Config.colorSection),
            "medium", "center", "bottom"
        )
    end

    if tooltipText then
        UI.drawText(
            tooltipText,
            layout.x + UI.scale(8), layout.y + layout.h - layout.footerH - UI.scale(2),
            layout.x + layout.w - UI.scale(8), layout.y + layout.h - UI.scale(4),
            tooltipColor,
            "medium", "center", "bottom"
        )
    else
        UI.drawText(
            "F7, × o /vehiculo para cerrar",
            layout.x + UI.scale(8), layout.y + layout.h - layout.footerH - UI.scale(2),
            layout.x + layout.w - UI.scale(8), layout.y + layout.h - UI.scale(4),
            UI.tocolor(Config.colorHint),
            "regular", "center", "bottom"
        )
    end

    local mouseDown = getKeyState("mouse1")
    if mouseDown and not mouseWasDown then
        if closeHovered then
            setPanelVisible(false)
        elseif hoverId then
            for _, item in ipairs(layoutItems) do
                if item.ctrl.id == hoverId then
                    onPartClick(item.ctrl)
                    break
                end
            end
        end
    end
    mouseWasDown = mouseDown
end

syncPanelRender = function()
    if panelVisible and not panelRenderAttached then
        addEventHandler("onClientRender", root, renderPanel)
        panelRenderAttached = true
    elseif not panelVisible and panelRenderAttached then
        removeEventHandler("onClientRender", root, renderPanel)
        panelRenderAttached = false
    end
end

local function registerStaffVehicleTargetProfile()
    local res = getResourceFromName("cr_target")
    if not res or getResourceState(res) ~= "running" then
        return
    end
    if not exports.cr_target or not exports.cr_target.registerTargetProfile then
        return
    end

    exports.cr_target:registerTargetProfile("vehiculo_staff_f7", {
        label = "Vehículo",
        subtitle = "Elige qué quieres hacer",
        headerIcon = "icon_info",
        options = {
            {
                id = "control_vehiculo",
                label = "Control del vehículo",
                description = "Puertas, ventanas, capó y maletero",
                icon = "icon_chevron_gold",
                clientEvent = "ventanas:openPanel",
            },
            {
                id = "localizar_jugadores",
                label = "Localizar jugadores",
                description = "Activar o desactivar el wall de staff",
                icon = "icon_info",
                clientEvent = "ventanas:requestStaffLocalizar",
            },
            {
                id = "cerrar",
                label = "Cancelar",
                description = "Cerrar este menú",
                icon = "icon_close_action",
                danger = true,
            },
        },
    })
end

local function openStaffVehicleMenu()
    local vehicle = getPedOccupiedVehicle(localPlayer)
    if not vehicle then
        return
    end

    local res = getResourceFromName("cr_target")
    if not res or getResourceState(res) ~= "running" then
        setPanelVisible(true)
        return
    end

    registerStaffVehicleTargetProfile()

    local sw, sh = guiGetScreenSize()
    if not exports.cr_target:openTargetMenu("vehiculo_staff_f7", vehicle, sw * 0.5, sh * 0.5) then
        setPanelVisible(true)
    end
end

local function onPanelKey()
    if panelVisible then
        setPanelVisible(false)
        return
    end
    triggerServerEvent("ventanas:f7Request", resourceRoot)
end

addEvent("ventanas:openPanel", true)
addEventHandler("ventanas:openPanel", root, function()
    setPanelVisible(true)
end)

addEvent("ventanas:showStaffVehicleMenu", true)
addEventHandler("ventanas:showStaffVehicleMenu", root, openStaffVehicleMenu)

addEvent("ventanas:noop", true)
addEventHandler("ventanas:noop", root, function() end)

addEvent("ventanas:requestStaffLocalizar", true)
addEventHandler("ventanas:requestStaffLocalizar", root, function()
    triggerServerEvent("ventanas:staffLocalizar", resourceRoot)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if panelRenderAttached then
        removeEventHandler("onClientRender", root, renderPanel)
        panelRenderAttached = false
    end
end)

addEventHandler("onClientVehicleEnter", root, function(player)
    if player ~= localPlayer then
        return
    end
    if panelVisible then
        currentVehicle = source
        layout = rebuildLayout(source)
    end
end)

addEventHandler("onClientVehicleExit", root, function(player)
    if player ~= localPlayer then
        return
    end
    setPanelVisible(false)
    currentVehicle = nil
    controlsById = {}
    layoutItems = {}
    layout = nil
end)

addEvent(EVENT_SYNC_DOOR, true)
addEventHandler(EVENT_SYNC_DOOR, root, function(vehicle, doorId, open)
    if not isElement(vehicle) then
        return
    end
    setVehicleDoorOpenRatio(vehicle, doorId, open and 1 or 0, 0.5)

    for _, item in ipairs(layoutItems) do
        if item.ctrl.kind == "door" and item.ctrl.door == doorId then
            pending[item.ctrl.id] = nil
        end
    end
end)

addEvent(EVENT_SYNC_WINDOW, true)
addEventHandler(EVENT_SYNC_WINDOW, root, function(vehicle, windowId, open)
    if not isElement(vehicle) then
        return
    end
    setVehicleWindowOpen(vehicle, windowId, open)

    for _, item in ipairs(layoutItems) do
        if item.ctrl.kind == "window" and item.ctrl.window == windowId then
            pending[item.ctrl.id] = nil
        end
    end
end)

addEvent("vehicleWindows:syncState", true)
addEventHandler("vehicleWindows:syncState", root, function(vehicle, windowId, open)
    triggerEvent(EVENT_SYNC_WINDOW, root, vehicle, windowId, open)
end)

addEvent(EVENT_ACTION_DENIED, true)
addEventHandler(EVENT_ACTION_DENIED, root, function(message)
    pending = {}
    if message and message ~= "" then
        outputChatBox(message, 255, 120, 80)
    end
end)

addEvent("vehicleWindows:toggleDenied", true)
addEventHandler("vehicleWindows:toggleDenied", root, function(_, message)
    triggerEvent(EVENT_ACTION_DENIED, root, message)
end)

for _, cmd in ipairs(Config.commands) do
    addCommandHandler(cmd, togglePanel)
end

bindKey(Config.panelKey or "F7", "down", onPanelKey)

addEventHandler("onClientResourceStart", resourceRoot, function()
    if panelVisible then
        setPanelVisible(false)
    end
    registerStaffVehicleTargetProfile()
end)
