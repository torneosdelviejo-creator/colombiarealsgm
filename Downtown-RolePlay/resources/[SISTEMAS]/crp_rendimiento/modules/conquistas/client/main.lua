local max = math.max
local min = math.min
local ceil = math.ceil
local floor = math.floor

-- Fallback si utils no cargó (evita crash de aritmética sobre nil)
if type(screen_scale) ~= "number" then
	local _, sh = guiGetScreenSize()
	sh = tonumber(sh) or 1080
	screen_width = screen_width or select(1, guiGetScreenSize())
	screen_height = sh
	screen_scale = math.max(0.6, sh / 1080)
end

--- @type table<string, dx-font>
local fonts = {
	bold = dxCreateFont((ConqRoot or "").."files/fonts/Roboto-Bold.ttf", ceil(screen_scale * 16), false, "cleartype_natural") or "default-bold",
	medium = dxCreateFont((ConqRoot or "").."files/fonts/Roboto-Medium.ttf", ceil(screen_scale * 14), false, "cleartype_natural") or "default",
	regular = dxCreateFont((ConqRoot or "").."files/fonts/Roboto-Regular.ttf", ceil(screen_scale * 12), false, "cleartype_natural") or "default",
}

local function _fh(f, fb)
	return isElement(f) and dxGetFontHeight(1, f) or fb
end

--- @type table<string, number>
local fonts_height = {
	bold = _fh(fonts.bold, 18),
	medium = _fh(fonts.medium, 16),
	regular = _fh(fonts.regular, 14),
}

--- @type table<string, texture>
local textures = {}

local padding = floor(screen_scale * 10)
local stroke = ceil(screen_scale * 2)
local offset = padding / 2
local rounded_corners = { window = floor(screen_scale * 20), grid = floor(screen_scale * 10) }

local ui_visible = false
local ui_progress = 0
local ui_tick = 0

local cursor = {
	x = 0,
	y = 0,
	entered = false,
	clicked = false,
}

local areas_ui = {
	x = 0,
	y = 0,
	width = floor(screen_scale * 780),
	height = floor(screen_scale * 500),
	children = {},
	draw = function(self, x, y)
		dxDrawRoundedRectangle(
			x,
			y,
			self.width,
			self.height,
			{ 25, 25, 25, 200 * ui_progress },
			{ rounded_corners.window, rounded_corners.window, rounded_corners.window, rounded_corners.window }
		)

		dxDrawRoundedRectangle(
			x,
			y,
			self.width,
			self.height,
			{ 255, 255, 255, 50 * ui_progress },
			{ rounded_corners.window, rounded_corners.window, rounded_corners.window, rounded_corners.window },
			true
		)
	end,
	render = function(self, parent_x, parent_y)
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		self:draw(x, y)
		for _, child in ipairs(self.children) do
			child:render(x, y)
		end
	end,
}

areas_ui.x, areas_ui.y = (screen_width - areas_ui.width) / 2, (screen_height - areas_ui.height) / 2

areas_ui.header = {
	x = 0,
	y = 0,
	width = areas_ui.width - padding * 4,
	height = floor(screen_scale * 50),
	children = {},
	text = "Panel de Áreas",
	draw = function(self, x, y)
		dxDrawRectangle(x, y + self.height - stroke, self.width, 1, tocolor(255, 255, 255, 50 * ui_progress))

		dxDrawText(
			self.text,
			x,
			y,
			x + self.width,
			y + self.height,
			tocolor(255, 255, 255, 100 * ui_progress),
			1,
			fonts.bold,
			"center",
			"center",
			true
		)
	end,
	render = function(self, parent_x, parent_y)
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		self:draw(x, y)
		for _, child in ipairs(self.children) do
			child:render(x, y)
		end
	end,
}

areas_ui.header.x = padding * 2

table.insert(areas_ui.children, areas_ui.header)

areas_ui.close = {
	x = 0,
	y = 0,
	width = floor(screen_scale * 30),
	height = floor(screen_scale * 30),
	progress = 0,
	tick = 0,
	cursor_click = function(self, button, pressed)
		if not ui_visible then
			return
		end
		if button ~= "left" then
			return
		end
		if pressed == "down" then
			self.selected = true
			self.tick = getTickCount()
		elseif pressed == "up" then
			if self.selected then
				self.selected = false
				self.tick = getTickCount()
				ToggleUI(false)
			end
		end
	end,
	cursor_enter = function(self)
		self.hovered = true
		self.tick = getTickCount()
	end,
	cursor_leave = function(self)
		self.hovered = false
		self.tick = getTickCount()
	end,
	draw = function(self, x, y)
		local current_tick = getTickCount()
		if self.selected then
			self.progress = interpolateBetween(
				self.progress,
				0,
				0,
				0.5,
				0,
				0,
				min(1, (current_tick - self.tick) / 200),
				"Linear"
			)
		elseif self.hovered then
			self.progress = interpolateBetween(
				self.progress,
				0,
				0,
				0.75,
				0,
				0,
				min(1, (current_tick - self.tick) / 200),
				"Linear"
			)
		else
			self.progress = interpolateBetween(
				self.progress,
				0,
				0,
				1,
				0,
				0,
				min(1, (current_tick - self.tick) / 200),
				"Linear"
			)
		end

		dxDrawRoundedRectangle(
			x,
			y,
			self.width,
			self.height,
			{ 255, 255, 255, 50 * (ui_progress * self.progress) },
			{ self.height / 2, self.height / 2, self.height / 2, self.height / 2 },
			true
		)

		dxDrawText(
			"×",
			x,
			y,
			x + self.width,
			y + self.height,
			tocolor(255, 255, 255, 100 * ui_progress),
			1,
			fonts.bold,
			"center",
			"center",
			true
		)
	end,
	render = function(self, parent_x, parent_y)
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		self:draw(x, y)
	end,
}

areas_ui.close.x, areas_ui.close.y = areas_ui.width - areas_ui.close.width - padding * 2, (areas_ui.header.height - areas_ui.close.height) / 2

table.insert(areas_ui.children, areas_ui.close)

areas_ui.footer = {
	x = 0,
	y = 0,
	width = areas_ui.width - padding * 4,
	height = floor(screen_scale * 50),
	children = {},
	draw = function(self, x, y)
		dxDrawRectangle(x, y, self.width, 1, tocolor(255, 255, 255, 50 * ui_progress))
	end,
	render = function(self, parent_x, parent_y)
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		self:draw(x, y)
		for _, child in ipairs(self.children) do
			child:render(x, y)
		end
	end,
}

areas_ui.footer.x, areas_ui.footer.y = padding * 2, areas_ui.height - areas_ui.footer.height - stroke

table.insert(areas_ui.children, areas_ui.footer)

areas_ui.middle = {
	x = 0,
	y = 0,
	width = 1,
	height = areas_ui.height - areas_ui.header.height - areas_ui.footer.height - padding * 4,
	children = {},
	draw = function(self, x, y)
		dxDrawRectangle(x, y, self.width, self.height, tocolor(255, 255, 255, 50 * ui_progress))
	end,
	render = function(self, parent_x, parent_y)
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		self:draw(x, y)
		for _, child in ipairs(self.children) do
			child:render(x, y)
		end
	end,
}

areas_ui.middle.x, areas_ui.middle.y =
	(areas_ui.width - areas_ui.middle.width) / 2, areas_ui.header.height + padding * 2

table.insert(areas_ui.children, areas_ui.middle)

areas_ui.content = {
	selected = false,
	scroll_x = 0,
	scroll_y = 0,
	scroll_to = 0,
	scroll_tick = 0,
	x = 0,
	y = 0,
	width = (areas_ui.width / 2) - padding * 4,
	height = areas_ui.middle.height,
	render_target = false,
	render_target_need_update = false,
	children = {},
	draw = function(self, x, y)
		dxDrawRoundedRectangle(
			x,
			y,
			self.width,
			self.height,
			{ 255, 255, 255, 50 * ui_progress },
			{ rounded_corners.grid, rounded_corners.grid, rounded_corners.grid, rounded_corners.grid },
			true
		)
		local previous_blend_mode = dxGetBlendMode()
		local render_target = self.render_target
		if not isElement(render_target) then
			return
		end
		dxSetBlendMode("add")
		dxDrawImage(x, y, self.width, self.height, render_target)
		dxSetBlendMode(previous_blend_mode)
	end,
	render = function(self, parent_x, parent_y)
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		local render_target = self.render_target
		if not isElement(render_target) then
			return
		end
		if self.render_target_need_update then
			self.render_target_need_update = false
			local scroll_x, scroll_y = self.scroll_x, self.scroll_y
			if scroll_y ~= self.scroll_to then
				local current_tick = getTickCount()
				scroll_y = interpolateBetween(
					self.scroll_to,
					0,
					0,
					scroll_y,
					0,
					0,
					min(1, (current_tick - self.scroll_tick) / 200),
					"Linear"
				)
			end
			dxSetRenderTarget(render_target, true)
			local previous_blend_mode = dxGetBlendMode()
			dxSetBlendMode("modulate_add")
			for i, child in ipairs(self.children) do
				if
					child.x + child.width - scroll_x >= 0
					and child.x - scroll_x <= self.width
					and child.y + child.height + scroll_y >= 0
					and child.y + scroll_y <= self.height
				then
					child:render(scroll_x, scroll_y)
				end
			end
			dxSetRenderTarget()
			dxSetBlendMode(previous_blend_mode)
		end
		self:draw(x, y)
	end,
	cursor_scroll = function(self, direction)
		local scroll_y = min(0, max(self.scroll_y - direction * (self.children[1].height + padding), -self.overflow_y))
		self.scroll_to = self.scroll_y
		self.scroll_y = scroll_y
		self.scroll_tick = getTickCount()
		self.render_target_need_update = true
	end,
}

areas_ui.content.x, areas_ui.content.y = padding * 2, areas_ui.header.height + padding * 2

table.insert(areas_ui.children, areas_ui.content)

local function clear_areas_list()
	areas_ui.content.children = {}
	areas_ui.content.selected = false
	areas_ui.content.scroll_y = 0
	areas_ui.content.scroll_to = 0
	areas_ui.content.overflow_y = 0
	if areas_ui.info_content then
		areas_ui.info_content.visible = false
	end
	areas_ui.content.render_target_need_update = true
end

function ConquistasLoadAreas(areas)
	clear_areas_list()
	if type(areas) ~= "table" then
		return
	end
	local index = 0
	for _, area in ipairs(areas) do
		index = index + 1
		local i = index
		local element = {
			x = 0,
			y = 0,
			width = areas_ui.content.width,
			height = floor(screen_scale * 52),
			parent = areas_ui.content,
			id = area.id,
			faction_name = area.faction_name,
			position = area.position,
			city = "",
			zone = "",
			color = area.color,
			progress = 0,
			tick = 0,
			cursor_click = function(self, button, pressed)
				if not ui_visible then
					return
				end
				if button ~= "left" then
					return
				end
				if not self.hovered and areas_ui.content.selected == self then
					rgb_values = { r = 0, g = 0, b = 0 }
					areas_ui.info_content.visible = false
					areas_ui.content.selected = false
					self.tick = getTickCount()
				end
				if pressed == "down" then
					local previous_selected = areas_ui.content.selected
					areas_ui.info.id = self.id
					areas_ui.info.color = self.color or { 0, 0, 0 }
					rgb_values.r = tonumber(self.color and self.color[1]) or 0
					rgb_values.g = tonumber(self.color and self.color[2]) or 0
					rgb_values.b = tonumber(self.color and self.color[3]) or 0
					areas_ui.info_content.visible = true
					areas_ui.content.selected = self
					areas_ui.content.selected.tick = getTickCount()
					if previous_selected and previous_selected ~= self then
						previous_selected.tick = getTickCount()
					end
				end
			end,
			cursor_enter = function(self)
				self.hovered = true
				self.tick = getTickCount()
			end,
			cursor_leave = function(self)
				self.hovered = false
				self.tick = getTickCount()
			end,
			draw = function(self, x, y)
				local current_tick = getTickCount()
				if areas_ui.content.selected == self then
					self.progress = interpolateBetween(
						self.progress,
						0,
						0,
						0.5,
						0,
						0,
						min(1, (current_tick - self.tick) / 200),
						"Linear"
					)
				elseif self.hovered then
					self.progress = interpolateBetween(
						self.progress,
						0,
						0,
						0.75,
						0,
						0,
						min(1, (current_tick - self.tick) / 200),
						"Linear"
					)
				else
					self.progress = interpolateBetween(
						self.progress,
						0,
						0,
						1,
						0,
						0,
						min(1, (current_tick - self.tick) / 200),
						"Linear"
					)
				end

				local new_width = self.width / 2

				dxDrawRectangle(
					x + new_width,
					y + self.height - stroke,
					self.width * (1 - self.progress),
					1,
					tocolor(255, 255, 255, 50 * ui_progress)
				)

				dxDrawRectangle(
					x + new_width - self.width * (1 - self.progress),
					y + self.height - stroke,
					self.width * (1 - self.progress),
					1,
					tocolor(255, 255, 255, 50 * ui_progress)
				)

				dxDrawText(
					self.faction_name,
					x + rounded_corners.grid,
					y + rounded_corners.grid * 0.5,
					x + self.width - padding * 6,
					y + self.height,
					tocolor(255, 255, 255, 100 * ui_progress),
					1,
					fonts.regular,
					"left",
					"top",
					true
				)

				dxDrawText(
					self.id,
					x,
					y + rounded_corners.grid * 0.5,
					x + self.width - rounded_corners.grid,
					y + self.height,
					tocolor(255, 255, 255, 100 * ui_progress),
					1,
					fonts.regular,
					"right",
					"top"
				)

				dxDrawText(
					self.city .. ", " .. self.zone,
					x + rounded_corners.grid,
					y,
					x + self.width,
					y + self.height - rounded_corners.grid * 0.5,
					tocolor(255, 255, 255, 100 * ui_progress),
					1,
					fonts.regular,
					"left",
					"bottom"
				)
			end,
			render = function(self, parent_x, parent_y)
				local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
				self:draw(x, y)
			end,
			cursor_scroll = function(self, direction)
				if not self.parent then
					return
				end
				self.parent:cursor_scroll(direction)
			end,
		}
		element.city = getZoneName(area.position[1], area.position[2], area.position[3], true)
		element.zone = getZoneName(area.position[1], area.position[2], area.position[3])
		element.y = (i - 1) * (element.height + padding)
		element.parent.overflow_y = max(0, element.y + element.height - element.parent.height)
		table.insert(areas_ui.content.children, element)
	end
end

areas_ui.info_content = {
	visible = false,
	x = 0,
	y = 0,
	width = (areas_ui.width / 2) - padding * 4,
	height = areas_ui.middle.height,
	children = {},
	draw = function(self, x, y)
		dxDrawRoundedRectangle(
			x,
			y,
			self.width,
			self.height,
			{ 255, 255, 255, 50 * ui_progress },
			{ rounded_corners.grid, rounded_corners.grid, rounded_corners.grid, rounded_corners.grid },
			true
		)
	end,
	render = function(self, parent_x, parent_y)
		if not self.visible then
			return
		end
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		self:draw(x, y)
		for _, child in ipairs(self.children) do
			child:render(x, y)
		end
	end,
}

areas_ui.info_content.x, areas_ui.info_content.y =
	areas_ui.width - areas_ui.info_content.width - padding * 2, areas_ui.header.height + padding * 2

table.insert(areas_ui.children, areas_ui.info_content)

areas_ui.info = {
	x = 0,
	y = 0,
	width = areas_ui.info_content.width,
	height = floor(screen_scale * 120),
	children = {},
	id = 0,
	color = { 0, 0, 0 },
	draw = function(self, x, y)
		dxDrawText(
			"ID del Área",
			x,
			y + rounded_corners.grid,
			x + self.width,
			y + self.height,
			tocolor(255, 255, 255, 100 * ui_progress),
			1,
			fonts.bold,
			"center",
			"top",
			true
		)

		dxDrawText(
			self.id,
			x,
			y + rounded_corners.grid + fonts_height.bold,
			x + self.width,
			y + self.height,
			tocolor(255, 255, 255, 100 * ui_progress),
			1,
			fonts.regular,
			"center",
			"top",
			true
		)

		dxDrawText(
			"Color del Área (RGB)",
			x,
			y + rounded_corners.grid + fonts_height.bold + fonts_height.regular + padding,
			x + self.width,
			y + self.height,
			tocolor(255, 255, 255, 100 * ui_progress),
			1,
			fonts.bold,
			"center",
			"top",
			true
		)

		dxDrawText(
			self.color[1] .. ", " .. self.color[2] .. ", " .. self.color[3],
			x,
			y + rounded_corners.grid + fonts_height.bold + fonts_height.regular * 2 + padding + offset,
			x + self.width,
			y + self.height,
			tocolor(255, 255, 255, 100 * ui_progress),
			1,
			fonts.regular,
			"center",
			"top",
			true
		)
	end,
	render = function(self, parent_x, parent_y)
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		self:draw(x, y)
		for _, child in ipairs(self.children) do
			child:render(x, y)
		end
	end,
}

table.insert(areas_ui.info_content.children, areas_ui.info)

rgb_values = { r = 0, g = 0, b = 0 }
for i, color in ipairs({ "r", "g", "b", "final" }) do
	local slider = {
		x = 0,
		y = 0,
		width = areas_ui.info_content.width - padding * 4,
		height = floor(screen_scale * 40),
		slider_height = ceil(screen_scale * 6),
		slider_circle_size = floor(screen_scale * 15),
		slider_circle_position = 0,
		color = 0,
		progress = 0,
		tick = 0,
		cursor_click = function(self, button, pressed, cursor_x)
			if not ui_visible then
				return
			end
			if button ~= "left" then
				return
			end
			if pressed == "down" then
				self.dragging = true
				self.drag_offset = cursor_x - (self.x + (self.color / 255) * self.width)
				self.selected = true
				self.tick = getTickCount()
			elseif pressed == "up" then
				self.dragging = false
				if self.selected then
					self.selected = false
					self.tick = getTickCount()
				end
			end
		end,
		cursor_move = function(self, cursor_x)
			if not self.dragging then
				return
			end
			local new_position = min(self.width, max(0, cursor_x - self.drag_offset))
			self.color = min(255, max(0, floor(new_position / self.width * 255)))
			self.tick = getTickCount()
			if color ~= "final" then
				rgb_values[color] = self.color
				-- areas_ui.info.color = { rgb_values.r, rgb_values.g, rgb_values.b }
			end
		end,
		cursor_enter = function(self)
			self.hovered = true
			self.tick = getTickCount()
		end,
		cursor_leave = function(self)
			self.hovered = false
			self.tick = getTickCount()
		end,
		draw = function(self, x, y)
			local current_tick = getTickCount()
			if self.selected then
				self.progress = interpolateBetween(
					self.progress,
					0,
					0,
					0.5,
					0,
					0,
					min(1, (current_tick - self.tick) / 200),
					"Linear"
				)
			elseif self.hovered then
				self.progress = interpolateBetween(
					self.progress,
					0,
					0,
					0.75,
					0,
					0,
					min(1, (current_tick - self.tick) / 200),
					"Linear"
				)
			else
				self.progress =
					interpolateBetween(self.progress, 0, 0, 1, 0, 0, min(1, (current_tick - self.tick) / 200), "Linear")
			end

			if color ~= "final" then
				dxDrawRoundedRectangle(x, y + self.height - self.slider_height, self.width, self.slider_height, {
					(color == "r" and self.color) or 0,
					(color == "g" and self.color) or 0,
					(color == "b" and self.color) or 0,
					200 * ui_progress,
				}, {
					self.slider_height / 2,
					self.slider_height / 2,
					self.slider_height / 2,
					self.slider_height / 2,
				})

				self.slider_circle_position =
					min(self.width - self.slider_circle_size, max(0, (self.color / 255) * self.width))

				dxDrawRoundedRectangle(
					x + self.slider_circle_position,
					y + self.height - self.slider_height + (self.slider_height - self.slider_circle_size) / 2,
					self.slider_circle_size,
					self.slider_circle_size,
					{ 255, 255, 255, 255 * (ui_progress * self.progress) },
					{
						self.slider_circle_size / 2,
						self.slider_circle_size / 2,
						self.slider_circle_size / 2,
						self.slider_circle_size / 2,
					}
				)

				dxDrawText(
					self.color,
					x,
					y,
					x + self.width - offset,
					y + self.height,
					tocolor(255, 255, 255, 100 * ui_progress),
					1,
					fonts.regular,
					"right",
					"top",
					true
				)
			end

			dxDrawText(
				color:upper(),
				x,
				y,
				x + self.width,
				y + self.height,
				tocolor(255, 255, 255, 100 * ui_progress),
				1,
				fonts.regular,
				"left",
				"top",
				true
			)

			if color == "final" then
				local hex = string.format("#%02X%02X%02X", rgb_values.r, rgb_values.g, rgb_values.b)
				dxDrawText(
					rgb_values.r .. ", " .. rgb_values.g .. ", " .. rgb_values.b .. " (" .. hex .. ")",
					x,
					y,
					x + self.width,
					y + self.height,
					tocolor(rgb_values.r, rgb_values.g, rgb_values.b, 100 * ui_progress),
					1,
					fonts.regular,
					"right",
					"top",
					true
				)
			end
		end,
		render = function(self, parent_x, parent_y)
			local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
			self:draw(x, y)
		end,
	}
	slider.x = (areas_ui.info_content.width - slider.width) / 2
	slider.y = areas_ui.info.height + (i - 1) * (slider.height + offset)
	table.insert(areas_ui.info_content.children, slider)
end

areas_ui.info_confirm_changes = {
	x = 0,
	y = 0,
	width = areas_ui.info_content.width - padding * 4,
	height = floor(screen_scale * 40),
	progress = 0,
	tick = 0,
	cursor_click = function(self, button, pressed)
		if not ui_visible then
			return
		end
		if button ~= "left" then
			return
		end
		if pressed == "down" then
			self.selected = true
			self.tick = getTickCount()
		elseif pressed == "up" then
			if self.selected then
				self.selected = false
				self.tick = getTickCount()
				if self.callback then
					self:callback()
				end
			end
		end
	end,
	cursor_enter = function(self)
		self.hovered = true
		self.tick = getTickCount()
	end,
	cursor_leave = function(self)
		self.hovered = false
		self.tick = getTickCount()
	end,
	callback = function(self)
		local id = tonumber(areas_ui.info.id)
		if not id then
			outputChatBox("ID de área inválido.", 255, 0, 0)
			return
		end
		local r, g, b = tonumber(rgb_values.r), tonumber(rgb_values.g), tonumber(rgb_values.b)
		if r == nil or g == nil or b == nil then
			outputChatBox("Color inválido.", 255, 0, 0)
			return
		end
		areas_ui.info.color = { r, g, b }
		-- Debe dispararse sobre resourceRoot para que lo reciba el handler server en resourceRoot.
		triggerServerEvent("crp_conquistas->onUpdateAreaColor", resourceRoot, id, areas_ui.info.color)
	end,
	draw = function(self, x, y)
		local current_tick = getTickCount()
		if self.selected then
			self.progress = interpolateBetween(
				self.progress,
				0,
				0,
				0.5,
				0,
				0,
				min(1, (current_tick - self.tick) / 200),
				"Linear"
			)
		elseif self.hovered then
			self.progress = interpolateBetween(
				self.progress,
				0,
				0,
				0.75,
				0,
				0,
				min(1, (current_tick - self.tick) / 200),
				"Linear"
			)
		else
			self.progress = interpolateBetween(
				self.progress,
				0,
				0,
				1,
				0,
				0,
				min(1, (current_tick - self.tick) / 200),
				"Linear"
			)
		end

		dxDrawRoundedRectangle(
			x,
			y,
			self.width,
			self.height,
			{ 255, 255, 255, 50 * ui_progress },
			{ rounded_corners.grid, rounded_corners.grid, rounded_corners.grid, rounded_corners.grid },
			true
		)

		local new_width = self.width / 2

		dxDrawRoundedRectangle(
			x + new_width,
			y,
			self.width * (1 - self.progress),
			self.height,
			{ 255, 255, 255, 50 * ui_progress },
			{ 0, rounded_corners.grid, rounded_corners.grid, 0 }
		)

		dxDrawRoundedRectangle(
			x + new_width - self.width * (1 - self.progress),
			y,
			self.width * (1 - self.progress),
			self.height,
			{ 255, 255, 255, 50 * ui_progress },
			{ rounded_corners.grid, 0, 0, rounded_corners.grid }
		)

		dxDrawText(
			"Confirmar cambios",
			x,
			y,
			x + self.width,
			y + self.height,
			tocolor(255, 255, 255, 100 * ui_progress),
			1,
			fonts.regular,
			"center",
			"center",
			true
		)
	end,
	render = function(self, parent_x, parent_y)
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		self:draw(x, y)
	end,
}

areas_ui.info_confirm_changes.x = (areas_ui.info_content.width - areas_ui.info_confirm_changes.width) / 2
areas_ui.info_confirm_changes.y = areas_ui.info_content.height - areas_ui.info_confirm_changes.height - padding * 2

table.insert(areas_ui.info_content.children, areas_ui.info_confirm_changes)

local function recreateConquistasFonts()
	for _, font in pairs(fonts) do
		if isElement(font) then
			destroyElement(font)
		end
	end
	fonts.bold = dxCreateFont((ConqRoot or "").."files/fonts/Roboto-Bold.ttf", ceil(screen_scale * 16), false, "cleartype_natural") or "default-bold"
	fonts.medium = dxCreateFont((ConqRoot or "").."files/fonts/Roboto-Medium.ttf", ceil(screen_scale * 14), false, "cleartype_natural") or "default"
	fonts.regular = dxCreateFont((ConqRoot or "").."files/fonts/Roboto-Regular.ttf", ceil(screen_scale * 12), false, "cleartype_natural") or "default"
	fonts_height.bold = _fh(fonts.bold, 18)
	fonts_height.medium = _fh(fonts.medium, 16)
	fonts_height.regular = _fh(fonts.regular, 14)
end

local function recreateContentRenderTarget()
	if isElement(areas_ui.content.render_target) then
		destroyElement(areas_ui.content.render_target)
	end
	areas_ui.content.render_target = dxCreateRenderTarget(areas_ui.content.width, areas_ui.content.height, true)
	areas_ui.content.render_target_need_update = true
end

recreateContentRenderTarget()

local function restoreConquistasGpuResources()
	if type(restoreConquistasDxShaders) == "function" then
		restoreConquistasDxShaders()
	end
	recreateConquistasFonts()
	recreateContentRenderTarget()
end

addEventHandler("onClientRestore", root, function(didClearRenderTargets)
    if didClearRenderTargets == false then
        areas_ui.content.render_target_need_update = true
        return
    end
    restoreConquistasGpuResources()
end)

local function RenderUI()
	local current_tick = getTickCount()
	ui_progress = interpolateBetween(
		ui_visible and 0 or 1,
		0,
		0,
		ui_visible and 1 or 0,
		0,
		0,
		min(1, (current_tick - ui_tick) / 500),
		"Linear"
	)
	areas_ui.content.render_target_need_update = true
	if not ui_visible and ui_progress == 0 then
		removeEventHandler("onClientRender", root, RenderUI)
		return
	end
	areas_ui:render()
	-- Recompensas a la derecha (mismo hueco del editor de color)
	if type(ConquistasDrawRewardsInPanel) == "function" and areas_ui.info_content then
		ConquistasDrawRewardsInPanel(
			areas_ui.x + areas_ui.info_content.x,
			areas_ui.y + areas_ui.info_content.y,
			areas_ui.info_content.width,
			areas_ui.info_content.height,
			ui_progress,
			areas_ui.info_content.visible == true
		)
	end
end

function ToggleUI(status)
	ui_visible = status and true or false
	ui_tick = getTickCount()
	showCursor(ui_visible)
	if ui_visible then
		removeEventHandler("onClientRender", root, RenderUI)
		addEventHandler("onClientRender", root, RenderUI, false)
		areas_ui.content.render_target_need_update = true
		if type(ConquistasRewards_setPanelOpen) == "function" then
			ConquistasRewards_setPanelOpen(true)
		end
		triggerServerEvent("crp_conquistas->requestRewards", resourceRoot)
		removeEventHandler("onClientRender", root, conquistasCursorRender)
		addEventHandler("onClientRender", root, conquistasCursorRender, false)
	else
		removeEventHandler("onClientRender", root, conquistasCursorRender)
		if areas_ui.info_content then
			areas_ui.info_content.visible = false
		end
		areas_ui.content.selected = false
		if type(ConquistasRewards_setPanelOpen) == "function" then
			ConquistasRewards_setPanelOpen(false)
		end
	end
end

function isConquistasColorEditorOpen()
	return areas_ui.info_content and areas_ui.info_content.visible == true
end

function isConquistasAreasPanelOpen()
	return ui_visible == true
end

--- @param element Element
--- @param cursor_x number
--- @param cursor_y number
--- @return Element | boolean
local function get_cursor_hovering_element(element, cursor_x, cursor_y)
	if not element then
		return false
	end
	if element.visible ~= nil and not element.visible then
		return false
	end
	cursor_x, cursor_y = cursor_x - element.x, cursor_y - element.y
	if element.children then
		local scroll_x, scroll_y = element.scroll_x or 0, element.scroll_y or 0
		for i = #element.children, 1, -1 do
			if
				not isElement(element.render_target)
				or element.children[i].x + element.children[i].width + scroll_x >= 0
					and element.children[i].x + scroll_x <= element.width
					and element.children[i].y + element.children[i].height + scroll_y >= 0
					and element.children[i].y + scroll_y <= element.height
			then
				local hovered_child =
					get_cursor_hovering_element(element.children[i], cursor_x - scroll_x, cursor_y - scroll_y)
				if hovered_child then
					return hovered_child
				end
			end
		end
	end
	if cursor_x < 0 or cursor_y < 0 or cursor_x > element.width or cursor_y > element.height then
		return false
	end
	return element
end

function conquistasCursorRender()
	if not ui_visible then
		return
	end
	local cursor_x, cursor_y = -screen_width, -screen_height
	if isCursorShowing() then
		local x, y = getCursorPosition()
		cursor_x, cursor_y = x * screen_width, y * screen_height
	end
	cursor.x, cursor.y = cursor_x, cursor_y
	local entered_element = cursor.entered
	local hovering_element = get_cursor_hovering_element(areas_ui, cursor_x, cursor_y)
	if hovering_element ~= entered_element then
		if entered_element and entered_element.cursor_leave then
			entered_element.cursor_leave(entered_element, cursor_x, cursor_y)
		end
		cursor.entered = hovering_element
		if hovering_element and hovering_element.cursor_enter then
			hovering_element.cursor_enter(hovering_element, cursor_x, cursor_y)
		end
	end
end

addEventHandler("onClientClick", root, function(button, pressed, cursor_x, cursor_y)
	if not ui_visible then
		return
	end
	if pressed == "down" and cursor.entered then
		if cursor.entered.cursor_click then
			cursor.clicked = cursor.entered
			cursor.entered:cursor_click(button, pressed, cursor_x, cursor_y)
		end
	elseif pressed == "up" and cursor.clicked then
		if cursor.clicked.cursor_click then
			cursor.clicked:cursor_click(button, pressed, cursor_x, cursor_y)
		end
	end
end, false)

addEventHandler("onClientCursorMove", root, function(_, _, cursor_x, cursor_y)
	if not ui_visible then
		return
	end
	if cursor.clicked then
		if cursor.clicked.cursor_move then
			cursor.clicked:cursor_move(cursor_x, cursor_y)
		end
	end
end, false)

addEventHandler("onClientKey", root, function(key, pressed)
	if not ui_visible then
		return
	end
	if not pressed then
		return
	end
	local entered_element = cursor.entered
	if not entered_element then
		return
	end
	if (key == "mouse_wheel_up" or key == "mouse_wheel_down") and entered_element.cursor_scroll then
		local direction = key == "mouse_wheel_up" and -1 or 1
		entered_element:cursor_scroll(direction)
	end
end, false)

addEvent("crp_conquistas->onReceiveConquestedAreas", true)
addEventHandler("crp_conquistas->onReceiveConquestedAreas", resourceRoot, function(areas)
	-- areas_boot.lua abre el panel; aqui solo cargamos la lista del diseño original
	if type(ConquistasLoadAreas) == "function" then
		ConquistasLoadAreas(type(areas) == "table" and areas or {})
	end
end)

addEvent("crp_conquistas->onAreaColorUpdated", true)
addEventHandler("crp_conquistas->onAreaColorUpdated", resourceRoot, function(id, r, g, b)
	id = tonumber(id)
	if not id then
		return
	end
	areas_ui.info.color = { r, g, b }
	for _, child in ipairs(areas_ui.content.children) do
		if tonumber(child.id) == id then
			child.color = { r, g, b }
			break
		end
	end
	areas_ui.content.render_target_need_update = true
	outputChatBox("Área #" .. id .. " actualizada con el color " .. r .. ", " .. g .. ", " .. b, 0, 255, 0)
end)

addEvent("crp_conquistas->onAreaColorUpdateFailed", true)
addEventHandler("crp_conquistas->onAreaColorUpdateFailed", resourceRoot, function(msg)
	outputChatBox(msg or "No se pudo actualizar el color del área.", 255, 80, 80)
end)