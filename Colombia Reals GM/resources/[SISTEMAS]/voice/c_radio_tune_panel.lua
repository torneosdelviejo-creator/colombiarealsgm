--[[ Panel /radiotune: solo animación de huesos al hablar por Z. Modelo 3D → crp_accesorios ]]

local PANEL_W, PANEL_H = 440, 520
local PANEL_X, PANEL_Y = 40, 80
local SCROLL_AREA_Y = 54
local SCROLL_AREA_H = 420
local ROW_H = 36
local SLIDER_H = 28

local panelOpen = false
local scrollOffset = 0
local draggingSlider = nil
local copyFlashUntil = 0
local fontSmall, fontTitle
local panelHitAreas = {}

local boneLabels = {
	[5] = "5 Cuello",
	[31] = "31 Torso izq.",
	[32] = "32 Hombro izq.",
	[33] = "33 Codo izq.",
	[34] = "34 Muñeca izq.",
	[35] = "35 Mano izq.",
	[36] = "36 Pulgar izq.",
}

local function round1(n)
	return math.floor(n * 10 + 0.5) / 10
end

local function clamp(v, a, b)
	if v < a then return a end
	if v > b then return b end
	return v
end

local function isCursorIn(x, y, w, h)
	if not isCursorShowing() then return false end
	local cx, cy = getCursorPosition()
	if not cx then return false end
	local sw, sh = guiGetScreenSize()
	cx, cy = cx * sw, cy * sh
	return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

local function buildSliderList()
	local list = {}
	for _, boneId in ipairs(RadioBoneConfig.boneOrder) do
		local rot = RadioBoneConfig.bones[boneId]
		if rot then
			local label = boneLabels[boneId] or ("Hueso " .. boneId)
			list[#list + 1] = { kind = "bone", bone = boneId, axis = 1, label = label .. " · Yaw", min = 0, max = 360, step = 0.5, get = function() return RadioBoneConfig.bones[boneId][1] end, set = function(v) RadioBoneConfig.bones[boneId][1] = round1(v) end }
			list[#list + 1] = { kind = "bone", bone = boneId, axis = 2, label = label .. " · Pitch", min = 0, max = 360, step = 0.5, get = function() return RadioBoneConfig.bones[boneId][2] end, set = function(v) RadioBoneConfig.bones[boneId][2] = round1(v) end }
			list[#list + 1] = { kind = "bone", bone = boneId, axis = 3, label = label .. " · Roll", min = 0, max = 360, step = 0.5, get = function() return RadioBoneConfig.bones[boneId][3] end, set = function(v) RadioBoneConfig.bones[boneId][3] = round1(v) end }
		end
	end
	return list
end

local function sliderValueFromCursor(slider, cx)
	local pct = clamp((cx - slider.x) / slider.w, 0, 1)
	local raw = slider.min + pct * (slider.max - slider.min)
	if slider.step >= 1 then
		return math.floor(raw / slider.step + 0.5) * slider.step
	end
	return math.floor(raw / slider.step + 0.5) * slider.step
end

local function drawVolumeSlider(slider, y)
	local x = PANEL_X + 16
	local w = PANEL_W - 32
	local trackY = y + 18
	local value = slider.get()

	dxDrawText(slider.label, x, y, x + w, y + 16, tocolor(220, 220, 220, 230), 0.85, fontSmall, "left", "top", true)
	dxDrawText(tostring(value), x, y, x + w - 4, y + 16, tocolor(140, 200, 255, 230), 0.85, fontSmall, "right", "top", true)

	dxDrawRectangle(x, trackY, w, 4, tocolor(45, 48, 58, 220), true)
	local pct = (value - slider.min) / (slider.max - slider.min)
	if pct > 0 then
		dxDrawRectangle(x, trackY, w * pct, 4, tocolor(70, 140, 230, 240), true)
	end

	local knobX = x + w * pct
	dxDrawRectangle(knobX - 7, trackY - 6, 14, 16, tocolor(245, 245, 245, 245), true)
	dxDrawRectangle(knobX - 7, trackY - 6, 14, 16, tocolor(255, 255, 255, 30), true)

	slider.x, slider.y, slider.w, slider.h = x, y, w, SLIDER_H
	return slider
end

local function buildExportText()
	local lines = {
		"-- Copiado desde /radiotune (posición del modelo → crp_accesorios config.lua)",
		"local RADIO_BONE_ANIM = {",
	}

	for _, boneId in ipairs(RadioBoneConfig.boneOrder) do
		local r = RadioBoneConfig.bones[boneId]
		if r then
			lines[#lines + 1] = string.format("\t[%d] = {%s, %s, %s},", boneId, r[1], r[2], r[3])
		end
	end
	lines[#lines + 1] = "}"

	return table.concat(lines, "\n")
end

local function copyConfigToClipboard()
	local text = buildExportText()
	if setClipboard(text) then
		copyFlashUntil = getTickCount() + 2500
		outputChatBox("#2C52B3[RADIO TUNE] #FFFFFFConfiguración copiada al portapapeles.", 255, 255, 255, true)
	else
		outputChatBox("#FF1919[RADIO TUNE] #FFFFFFNo se pudo copiar. Texto en consola F8:", 255, 80, 80, true)
		outputConsole(text)
	end
end

local function setPanelOpen(state)
	panelOpen = state == true
	RadioBoneConfig.previewActive = panelOpen
	if panelOpen then
		showCursor(true)
		guiSetInputMode("no_binds_when_editing")
		addEventHandler("onClientRender", root, renderRadioTunePanel)
		addEventHandler("onClientClick", root, onRadioTuneClick)
		addEventHandler("onClientCursorMove", root, onRadioTuneCursorMove)
	else
		showCursor(false)
		guiSetInputMode("allow_binds")
		removeEventHandler("onClientRender", root, renderRadioTunePanel)
		removeEventHandler("onClientClick", root, onRadioTuneClick)
		removeEventHandler("onClientCursorMove", root, onRadioTuneCursorMove)
		draggingSlider = nil
		RadioBoneConfig.previewActive = false
	end
	if type(syncRadioPoseHandler) == "function" then
		syncRadioPoseHandler()
	end
end

function renderRadioTunePanel()
	local x, y = PANEL_X, PANEL_Y
	dxDrawRectangle(x, y, PANEL_W, PANEL_H, tocolor(18, 20, 28, 235), true)
	dxDrawRectangle(x, y, PANEL_W, 42, tocolor(28, 32, 46, 245), true)
	dxDrawText("Ajuste Radio · Huesos (Z)", x + 14, y + 10, x + PANEL_W, y + 36, tocolor(255, 255, 255, 245), 1, fontTitle, "left", "center", true)
	dxDrawText("Modelo 3D: crp_accesorios → walkie_radio", x + 14, y + 44, x + PANEL_W - 14, y + 58, tocolor(180, 185, 195, 210), 0.78, fontSmall, "left", "top", true)

	local list = buildSliderList()
	local contentH = #list * ROW_H
	local maxScroll = math.max(0, contentH - SCROLL_AREA_H)
	scrollOffset = clamp(scrollOffset, 0, maxScroll)

	dxDrawRectangle(x + 8, y + SCROLL_AREA_Y - 4, PANEL_W - 16, SCROLL_AREA_H + 8, tocolor(24, 26, 34, 200), true)

	local startY = y + SCROLL_AREA_Y - scrollOffset
	for i, sliderDef in ipairs(list) do
		local rowY = startY + (i - 1) * ROW_H
		if rowY + ROW_H >= y + SCROLL_AREA_Y and rowY <= y + SCROLL_AREA_Y + SCROLL_AREA_H then
			sliderDef._index = i
			drawVolumeSlider(sliderDef, rowY)
		end
	end

	local footerY = y + PANEL_H - 52
	local copyBtn = { x + 14, footerY, 190, 34 }
	local closeBtn = { x + PANEL_W - 124, footerY, 110, 34 }

	local copyColor = getTickCount() < copyFlashUntil and tocolor(50, 130, 70, 240) or tocolor(45, 95, 160, 235)
	dxDrawRectangle(copyBtn[1], copyBtn[2], copyBtn[3], copyBtn[4], copyColor, true)
	dxDrawRectangle(closeBtn[1], closeBtn[2], closeBtn[3], closeBtn[4], tocolor(120, 50, 50, 235), true)
	dxDrawText(getTickCount() < copyFlashUntil and "¡Copiado!" or "Copiar config", copyBtn[1], copyBtn[2], copyBtn[1] + copyBtn[3], copyBtn[2] + copyBtn[4], tocolor(255, 255, 255, 240), 0.95, fontSmall, "center", "center", true)
	dxDrawText("Cerrar", closeBtn[1], closeBtn[2], closeBtn[1] + closeBtn[3], closeBtn[2] + closeBtn[4], tocolor(255, 255, 255, 240), 0.95, fontSmall, "center", "center", true)

	dxDrawText("Rueda del ratón: scroll  ·  /radiotune para abrir/cerrar", x + 14, y + PANEL_H - 18, x + PANEL_W - 14, y + PANEL_H - 4, tocolor(130, 135, 145, 200), 0.75, fontSmall, "left", "center", true)

	panelHitAreas.copyBtn = copyBtn
	panelHitAreas.closeBtn = closeBtn
end

function onRadioTuneClick(button, state)
	if not panelOpen or button ~= "left" then return end

	if state == "down" then
		local copyBtn = panelHitAreas.copyBtn
		if copyBtn and isCursorIn(copyBtn[1], copyBtn[2], copyBtn[3], copyBtn[4]) then
			copyConfigToClipboard()
			return
		end

		local closeBtn = panelHitAreas.closeBtn
		if closeBtn and isCursorIn(closeBtn[1], closeBtn[2], closeBtn[3], closeBtn[4]) then
		 setPanelOpen(false)
			return
		end

		local list = buildSliderList()
		local startY = PANEL_Y + SCROLL_AREA_Y - scrollOffset
		for i, sliderDef in ipairs(list) do
			local rowY = startY + (i - 1) * ROW_H
			sliderDef.x = PANEL_X + 16
			sliderDef.y = rowY
			sliderDef.w = PANEL_W - 32
			sliderDef.h = SLIDER_H
			if rowY + ROW_H >= PANEL_Y + SCROLL_AREA_Y and rowY <= PANEL_Y + SCROLL_AREA_Y + SCROLL_AREA_H then
				if isCursorIn(sliderDef.x, sliderDef.y, sliderDef.w, sliderDef.h) then
					draggingSlider = sliderDef
					local cx = getCursorPosition()
					if cx then
						local sw = guiGetScreenSize()
						sliderDef.set(sliderValueFromCursor(sliderDef, cx * sw))
					end
					return
				end
			end
		end
	elseif state == "up" then
		draggingSlider = nil
	end
end

function onRadioTuneCursorMove(_, _, ax, ay)
	if not panelOpen or not draggingSlider then return end
	draggingSlider.set(sliderValueFromCursor(draggingSlider, ax))
end

addCommandHandler("radiotune", function()
	if not exports.players:isLoggedIn() then
		outputChatBox("Debes estar logueado.", 255, 80, 80)
		return
	end
	setPanelOpen(not panelOpen)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	fontSmall = dxCreateFont("RobotoL.ttf", 10) or "default-bold-small"
	fontTitle = dxCreateFont("RobotoL.ttf", 12) or "default-bold"
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	if panelOpen then setPanelOpen(false) end
	if fontSmall and isElement(fontSmall) then destroyElement(fontSmall) end
	if fontTitle and isElement(fontTitle) then destroyElement(fontTitle) end
end)

addEventHandler("onClientKey", root, function(key, press)
	if not panelOpen or not press then return end
	if key == "mouse_wheel_up" then
		scrollOffset = scrollOffset - ROW_H * 2
	elseif key == "mouse_wheel_down" then
		scrollOffset = scrollOffset + ROW_H * 2
	end
end)
