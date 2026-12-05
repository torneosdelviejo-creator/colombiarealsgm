--[[
	HUD de zona (diseno original) + calavera arriba.
	Solo cambio visual: color de la faccion duena.
]]

local screen_width, screen_height = guiGetScreenSize()
local screen_scale = math.min(screen_width / 1920, screen_height / 1080)

local max = math.max
local min = math.min
local ceil = math.ceil
local floor = math.floor

local function loadFont(name, size)
	local path = name
	if not name:find("[/\\]") and not name:lower():find("%.ttf$") then
		path = (ConqRoot or "").."files/fonts/" .. name .. ".ttf"
	end
	local f = dxCreateFont(path, size, false, "cleartype_natural")
	if isElement(f) then
		return f
	end
	return "default-bold"
end

local function loadSkull()
	local tex = dxCreateTexture((ConqRoot or "").."files/assets/skull.png")
	if isElement(tex) then
		return tex
	end
	return false
end

local fonts = {
	medium = loadFont("Roboto-Medium", ceil(screen_scale * 14)),
	regular = loadFont("Roboto-Regular", ceil(screen_scale * 12)),
}

local fonts_height = {
	medium = isElement(fonts.medium) and dxGetFontHeight(1, fonts.medium) or 16,
	regular = isElement(fonts.regular) and dxGetFontHeight(1, fonts.regular) or 14,
}

local padding = floor(screen_scale * 10)
local skullSize = floor(screen_scale * 48)
local skullTexture = loadSkull()

local ui_visible = false
local ui_progress = 0
local ui_tick = 0

local captureTime = 0
local capturing = false
local maxTime = 0
local timerCountdown = nil

local zoneColor = { 255, 255, 255 }

local zone_ui = {
	x = 0,
	y = 0,
	width = floor(screen_scale * 10),
	height = floor(screen_scale * 50),
	info = "Zona Conquistada",
	faction = "",

	draw = function(self, x, y)
		local alpha = 255 * ui_progress
		local spacing = 5
		local cr, cg, cb = zoneColor[1] or 255, zoneColor[2] or 255, zoneColor[3] or 255

		-- Calavera arriba (tint con color de faccion)
		if isElement(skullTexture) then
			local sx = x + (self.width - skullSize) / 2
			local sy = y - skullSize - floor(screen_scale * 6)
			dxDrawImage(sx, sy, skullSize, skullSize, skullTexture, 0, 0, 0, tocolor(cr, cg, cb, alpha))
		end

		dxDrawText(
			self.info,
			x, y,
			x + self.width, y + fonts_height.medium,
			tocolor(255, 255, 255, alpha),
			1, fonts.medium,
			"center", "top"
		)

		local bottomText = capturing and (tostring(captureTime) .. "s restantes") or self.faction
		dxDrawText(
			bottomText,
			x, y + fonts_height.medium + spacing,
			x + self.width, y + self.height,
			tocolor(cr, cg, cb, alpha),
			1, fonts.medium,
			"center", "top"
		)
	end,

	render = function(self, parent_x, parent_y)
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		self:draw(x, y)
	end,

	recalc = function(self)
		local info_width = dxGetTextWidth(self.info, 1, fonts.medium) or 120
		local faction_width = dxGetTextWidth(self.faction ~= "" and self.faction or "999s restantes", 1, fonts.medium) or 120
		self.width = max(info_width, faction_width, skullSize) + padding
		self.height = fonts_height.medium * 2 + 10
		self.x = (screen_width - self.width) / 2
		-- mas arriba para no tapar la barra de progreso / spray abajo
		self.y = screen_height - self.height - padding - floor(screen_scale * 140)
	end,
}

zone_ui:recalc()

local function RenderUI()
	local current_tick = getTickCount()
	ui_progress = interpolateBetween(
		ui_visible and 0 or 1, 0, 0,
		ui_visible and 1 or 0, 0, 0,
		min(1, (current_tick - ui_tick) / 200),
		"Linear"
	)

	if not ui_visible and ui_progress == 0 then
		removeEventHandler("onClientRender", root, RenderUI)
		return
	end

	zone_ui:render()
end

local function ToggleZoneUI(status)
	ui_visible = status and true or false
	ui_tick = getTickCount()
	if ui_visible then
		zone_ui:recalc()
		removeEventHandler("onClientRender", root, RenderUI)
		addEventHandler("onClientRender", root, RenderUI)
	end
end

addEventHandler("crp_conquistas->showZoneUI", root, function(info, faction, color)
	zone_ui.info = "Zona " .. tostring(info or "")
	zone_ui.faction = tostring(faction or "")
	if type(color) == "table" then
		zoneColor = {
			tonumber(color[1] or color.r) or 255,
			tonumber(color[2] or color.g) or 255,
			tonumber(color[3] or color.b) or 255,
		}
	else
		zoneColor = { 255, 255, 255 }
	end
	zone_ui:recalc()
	ToggleZoneUI(true)
end)

addEventHandler("crp_conquistas->hideZoneUI", root, function()
	ToggleZoneUI(false)
end)

addEventHandler("crp_conquistas->startTimer", root, function(time)
	maxTime = tonumber(time) or 0
	captureTime = maxTime
	capturing = true
	if isTimer(timerCountdown) then
		killTimer(timerCountdown)
	end
	if maxTime <= 0 then
		return
	end
	timerCountdown = setTimer(function()
		captureTime = captureTime - 1
		if captureTime <= 0 then
			capturing = false
			if isTimer(timerCountdown) then
				killTimer(timerCountdown)
			end
		end
	end, 1000, maxTime)
end)

addEventHandler("crp_conquistas->stopTimer", root, function()
	capturing = false
	captureTime = 0
	if isTimer(timerCountdown) then
		killTimer(timerCountdown)
	end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	if isElement(skullTexture) then
		destroyElement(skullTexture)
	end
end)
