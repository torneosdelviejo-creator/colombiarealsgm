addEvent("crp_inventory:notice", true)
addEvent("crp_inventory:noticeList", true)
addEvent("crp_inventory:noticeAck", true)
addEvent("crp_inventory:evidenceList", true)

local max = math.max
local min = math.min
local ceil = math.ceil
local floor = math.floor

local padding = floor(screen_scale * 10)
local stroke = ceil(screen_scale * 2)
local offset = padding / 2

local stripe_thickness = ceil(screen_scale * 4)

local function getPaletteColors()
	local palette = settings and settings.ui_palette
	if type(palette) ~= "table" or not palette[1] then
		return { { settings.ui_color[1], settings.ui_color[2], settings.ui_color[3] } }
	end
	return palette
end

local function getAccentColor()
	local palette = getPaletteColors()
	if not settings.ui_tricolor_cycle then
		local c = settings.ui_color or palette[1]
		return c[1], c[2], c[3]
	end
	local t = getTickCount()
	local speed = settings.ui_tricolor_speed or 1200
	local idx = (floor(t / speed) % #palette) + 1
	local next_idx = (idx % #palette) + 1
	local progress = (t % speed) / speed
	local function lerp(a, b, p)
		return a + (b - a) * p
	end
	local r = floor(lerp(palette[idx][1], palette[next_idx][1], progress) + 0.5)
	local g = floor(lerp(palette[idx][2], palette[next_idx][2], progress) + 0.5)
	local b = floor(lerp(palette[idx][3], palette[next_idx][3], progress) + 0.5)
	return r, g, b
end

local function drawTricolorStripe(x, y, width, thickness, alpha)
	local palette = getPaletteColors()
	if #palette < 3 then
		return
	end
	local t = thickness or stripe_thickness
	local a = alpha or (220 * ui_progress)
	local w1 = floor(width / 3)
	local w2 = floor(width / 3)
	local w3 = width - (w1 + w2)
	dxDrawRectangle(x, y, w1, t, tocolor(palette[1][1], palette[1][2], palette[1][3], a))
	dxDrawRectangle(x + w1, y, w2, t, tocolor(palette[2][1], palette[2][2], palette[2][3], a))
	dxDrawRectangle(x + w1 + w2, y, w3, t, tocolor(palette[3][1], palette[3][2], palette[3][3], a))
end

--- @type table<string, number>
local rounded_corners = {
	window = floor(screen_scale * 12),
	cards = floor(screen_scale * 6),
	button = floor(screen_scale * 6),
}

-- Paleta Colombia Reals: negro, rojo solo de acento
local PALETTE_BG_MAIN = 9
local PALETTE_BG_PANEL = 12
local PALETTE_SLOT_HOVER = 18
local PALETTE_GLOW_ALPHA = 89
local TEXT_SECONDARY = { 155, 152, 148 }
local TEXT_MUTED = { 125, 123, 119 }

--- @type table<string, dx-font>
local function createSafeFont(path, size, fallback, bold)
	local safeSize = max(9, ceil(size))
	local font = dxCreateFont(path, safeSize, bold and true or false, "cleartype_natural")
	if not font then
		return fallback
	end
	return font
end

local fonts = {
	medium = createSafeFont("Roboto-Medium", screen_scale * 13, "default-bold"),
	regular = createSafeFont("Roboto-Regular", screen_scale * 11, "default"),
	und = createSafeFont("Roboto-Medium", screen_scale * 13, "default-bold", true),
}

-- (moved al final del archivo para capturar las referencias locales correctas)

--- @type table<string, number>
local fonts_height = {
	medium = dxGetFontHeight(1, fonts.medium),
	regular = dxGetFontHeight(1, fonts.regular),
	und = dxGetFontHeight(1, fonts.und),
}

--- @type table<string, dx-texture>
local textures = {
	inventory = loadInvTexture("inventory", "argb", true, "clamp"),
	logo = loadInvTexture("logo", "argb", true, "clamp"),
	target_inventory = loadInvTexture("target_inventory", "argb", true, "clamp"),
	panel_bg = loadInvTexture("inv_background_1", "argb", true, "clamp"),
	slot_bg = loadInvTexture("inv_slot", "argb", false, "clamp"),
	slot_hover = loadInvTexture("inv_slot_hover", "argb", false, "clamp"),
	slot_selected = loadInvTexture("inv_slot_selected", "argb", false, "clamp"),
	-- Legacy fallback si faltan los nuevos PNGs
	slot_bg_legacy = loadInvTexture("base_info", "argb", false, "clamp"),
	search = loadInvTexture("search", "argb", false, "clamp"),
	search_bg = loadInvTexture("inv_search_bg", "argb", false, "clamp"),
	search_focus = loadInvTexture("inv_search_focus", "argb", false, "clamp"),
	scroll_track = loadInvTexture("inv_scroll_track", "argb", false, "clamp"),
	scroll_thumb = loadInvTexture("inv_scroll_thumb", "argb", false, "clamp"),
	dialog_bg = loadInvTexture("inv_dialog_bg", "argb", true, "clamp"),
	input_bg = loadInvTexture("inv_input_bg", "argb", true, "clamp"),
	tooltip_bg = loadInvTexture("inv_tooltip_bg", "argb", true, "clamp"),
	btn_back = loadInvTexture("inv_btn_back", "argb", true, "clamp"),
	progress_track = loadInvTexture("inv_progress_track", "argb", false, "clamp"),
	progress_fill = loadInvTexture("inv_progress_fill", "argb", false, "clamp"),
	badge_bg = loadInvTexture("inv_badge_bg", "argb", false, "clamp"),
	btn_secondary = loadInvTexture("inv_btn_secondary", "argb", true, "clamp"),
}

for _, key in ipairs({ "slot_bg", "slot_hover", "slot_selected", "slot_bg_legacy" }) do
	if isElement(textures[key]) then
		dxSetTextureEdge(textures[key], "border", tocolor(0, 0, 0, 0))
	end
end

-- 9-slice: inv_background_1.png es 547x547 con borde redondeado ~27px
local PANEL_BG_SLICE = 27
local SLOT_BG_SLICE = 10
local DIALOG_BG_SLICE = 12
local INPUT_BG_SLICE = 6
local TOOLTIP_BG_SLICE = 6
local BTN_BG_SLICE = 6
local BADGE_BG_SLICE = 3

local function drawInvImage(tex, x, y, w, h, alpha)
	if not isElement(tex) or w <= 0 or h <= 0 then
		return false
	end
	dxDrawImage(x, y, w, h, tex, 0, 0, 0, tocolor(255, 255, 255, floor(255 * alpha)))
	return true
end

local function drawInvNine(tex, x, y, w, h, slice, alpha)
	if not isElement(tex) or w <= 0 or h <= 0 then
		return false
	end
	return dxDrawNineSlice(tex, x, y, w, h, slice, tocolor(255, 255, 255, floor(255 * alpha)))
end

local function drawInventoryPanelBg(x, y, w, h, alpha)
	if CRP_INV_CHROME then
		return
	end
	local a = floor(255 * alpha)
	if isElement(textures.panel_bg) then
		dxDrawNineSlice(textures.panel_bg, x, y, w, h, PANEL_BG_SLICE, tocolor(255, 255, 255, a))
		return
	end
	dxDrawRoundedRectangle(
		x, y, w, h,
		{ PALETTE_BG_PANEL, PALETTE_BG_PANEL, PALETTE_BG_PANEL, a },
		{ rounded_corners.window, rounded_corners.window, rounded_corners.window, rounded_corners.window },
		true
	)
end

local function drawInventorySlotBg(x, y, w, h, alpha, state)
	if CRP_INV_CHROME and isElement(CRP_INV_CELL) then
		local tex = CRP_INV_CELL
		if (state == "hover" or state == "selected") and isElement(CRP_INV_CELL_HOT) then
			tex = CRP_INV_CELL_HOT
		end
		dxDrawImage(x, y, w, h, tex, 0, 0, 0, tocolor(255, 255, 255, floor(255 * (alpha or 1))))
		return
	end
	local a = floor(255 * alpha)
	local tex = textures.slot_bg
	if state == "hover" and isElement(textures.slot_hover) then
		tex = textures.slot_hover
	elseif state == "selected" and isElement(textures.slot_selected) then
		tex = textures.slot_selected
	end
	if isElement(tex) then
		drawInvNine(tex, x, y, w, h, SLOT_BG_SLICE, alpha)
		return
	end
	-- Fallback: base_info + tintes (comportamiento anterior)
	if isElement(textures.slot_bg_legacy) then
		dxDrawSlotBg(textures.slot_bg_legacy, x, y, w, h, { 255, 255, 255, a })
		if state == "hover" then
			dxDrawSlotBg(textures.slot_bg_legacy, x, y, w, h, { 235, 235, 235, floor(a * 0.18) })
		elseif state == "selected" then
			dxDrawSlotBg(
				textures.slot_bg_legacy, x, y, w, h,
				{ settings.ui_color[1], settings.ui_color[2], settings.ui_color[3], floor(a * 0.28) }
			)
		end
		return
	end
	local bg = (state == "selected" or state == "hover") and PALETTE_SLOT_HOVER or PALETTE_BG_PANEL
	dxDrawRoundedRectangle(
		x, y, w, h,
		{ bg, bg, bg, floor(240 * alpha) },
		{ SLOT_RADIUS, SLOT_RADIUS, SLOT_RADIUS, SLOT_RADIUS },
		true
	)
end

local function drawInvProgressBar(x, y, w, h, progress, alpha)
	progress = max(0, min(1, progress or 0))
	local filled = floor(w * progress)
	local a = alpha or 1
	dxDrawRectangle(x, y, w, h, tocolor(28, 28, 32, floor(210 * a)))
	if filled > 0 then
		dxDrawRectangle(x, y, filled, h, tocolor(239, 28, 49, floor(235 * a)))
	end
end

local function drawInvBadgeBg(x, y, w, h, alpha)
	if drawInvNine(textures.badge_bg, x, y, w, h, BADGE_BG_SLICE, alpha) then
		return
	end
	dxDrawRectangle(x, y, w, h, tocolor(0, 0, 0, floor(180 * alpha)))
end

local SCROLLBAR_WIDTH = floor(screen_scale * 4)
local SCROLLBAR_MARGIN = floor(screen_scale * 4)
local SCROLL_FADE_HEIGHT = floor(screen_scale * 22)
local SCROLL_THUMB_MIN = floor(screen_scale * 22)

local function getScrollGutterWidth()
	return SCROLLBAR_WIDTH + SCROLLBAR_MARGIN * 2
end

local function getContentScrollY(content)
	local scroll_y = content.scroll_y or 0
	if scroll_y ~= content.scroll_to then
		scroll_y = interpolateBetween(
			content.scroll_to,
			0,
			0,
			scroll_y,
			0,
			0,
			min(1, (getTickCount() - (content.scroll_tick or 0)) / 200),
			"Linear"
		)
	end
	return scroll_y
end

local function drawScrollVerticalFade(x, y, w, h, alpha, strongAtBottom)
	local steps = 5
	local stepH = h / steps
	for i = 0, steps - 1 do
		local t = i / max(1, steps - 1)
		local a = strongAtBottom and t or (1 - t)
		dxDrawRectangle(x, y + i * stepH, w, stepH, tocolor(0, 0, 0, floor(130 * a * alpha)))
	end
end

local function drawContentScrollIndicator(content, x, y, alpha)
	local overflow = content.overflow_y or 0
	if overflow <= 1 or alpha <= 0 then
		return
	end

	local w, h = content.width, content.height
	local gutter = content.scroll_gutter or getScrollGutterWidth()
	local gridW = w - gutter
	local scroll_y = getContentScrollY(content)
	local accent = settings.ui_color

	if scroll_y < -2 then
		drawScrollVerticalFade(x, y, gridW, SCROLL_FADE_HEIGHT, alpha, false)
		dxDrawText(
			"▲",
			x, y + floor(screen_scale * 2),
			x + gridW, y + SCROLL_FADE_HEIGHT,
			tocolor(accent[1], accent[2], accent[3], floor(210 * alpha)),
			0.72, fonts.regular, "center", "top", false, false, false, true
		)
	end

	if scroll_y > -(overflow - 2) then
		drawScrollVerticalFade(x, y + h - SCROLL_FADE_HEIGHT, gridW, SCROLL_FADE_HEIGHT, alpha, true)
		dxDrawText(
			"▼",
			x, y + h - SCROLL_FADE_HEIGHT,
			x + gridW, y + h - floor(screen_scale * 2),
			tocolor(accent[1], accent[2], accent[3], floor(210 * alpha)),
			0.72, fonts.regular, "center", "bottom", false, false, false, true
		)
	end

	local trackX = x + gridW + SCROLLBAR_MARGIN
	local trackY = y + SCROLLBAR_MARGIN + floor(screen_scale * 8)
	local trackH = h - (SCROLLBAR_MARGIN + floor(screen_scale * 8)) * 2
	if trackH <= SCROLL_THUMB_MIN then
		return
	end

	if not drawInvImage(textures.scroll_track, trackX, trackY, SCROLLBAR_WIDTH, trackH, alpha * (170 / 255)) then
		dxDrawRectangle(trackX, trackY, SCROLLBAR_WIDTH, trackH, tocolor(24, 24, 24, floor(170 * alpha)))
	end

	local contentH = h + overflow
	local thumbH = max(SCROLL_THUMB_MIN, floor(trackH * (h / contentH)))
	local scrollRatio = min(1, max(0, (-scroll_y) / overflow))
	local thumbY = trackY + (trackH - thumbH) * scrollRatio

	if not drawInvImage(textures.scroll_thumb, trackX, thumbY, SCROLLBAR_WIDTH, thumbH, alpha * (230 / 255)) then
		dxDrawRectangle(
			trackX, thumbY, SCROLLBAR_WIDTH, thumbH,
			tocolor(accent[1], accent[2], accent[3], floor(230 * alpha))
		)
	end
end

-- Declaración anticipada para mantener la misma referencia local en todo el archivo
local inventory_ui

-- Helpers de mapeo y firma de items (corrigen el uso de slots reales sobre la lista agrupada)
-- NOTA: no dependemos de exports para evitar errores si el recurso items no expone normalizeValue en cliente
local function normalizeValueByItem(itemId, value)
	if itemId == 29 or itemId == 43 or itemId == 40 or itemId == 59 or itemId == 62 or itemId == 119
		or itemId == 183 or itemId == 184 or itemId == 185 or itemId == 186 or itemId == 187 or itemId == 188
		or itemId == 44 or itemId == 201 or itemId == 202 or itemId == 203 or itemId == 204 then
		return tonumber(value)
	end
	return value
end

-- Comprueba que la textura exista en el recurso (incluye rutas :items/... de otros recursos).
local function inventoryItemImageDrawable(path)
	if isElement(path) then
		return true
	end
	if type(path) ~= "string" or path == "" then
		return false
	end
	return fileExists(path) == true
end

local cashSlot = { image = "files/assets/efectivo.png" }

function cashSlot.texture()
	if isElement(cashSlot.tex) then
		return cashSlot.tex
	end
	if fileExists(cashSlot.image) then
		cashSlot.tex = dxCreateTexture(cashSlot.image, "argb", true, "clamp")
	end
	if isElement(cashSlot.tex) then
		return cashSlot.tex
	end
	return cashSlot.image
end

function cashSlot.is(data)
	return type(data) == "table" and data.cash == true
end

function cashSlot.make(amount, locked)
	amount = math.max(0, math.floor(tonumber(amount) or 0))
	return {
		cash = true,
		name = "Efectivo",
		value = amount,
		quantity = amount,
		cacheoLocked = locked == true,
	}
end

local function resolveSlotImage(items)
	if cashSlot.is(items) then
		return cashSlot.texture()
	end
	if not items or items.empty or items.type == "category" or not items.item then
		return false
	end
	local named = items.name
	if items.item == 27 then
		named = exports["muebles"]:getNombreMueble(items.value)
	elseif not named or tostring(named) == "" then
		named = exports["items"]:getName(items.item)
	end
	return exports["items"]:getImage(items.item, items.value, named)
end

-- Dinero sucio: lógica en cliente (items:isDineroSucioItemId es export de SERVIDOR).
local function isDineroSucioItem(itemId)
	local id = tonumber(itemId)
	if settings and settings.item_dinero_sucio_ids then
		for _, v in ipairs(settings.item_dinero_sucio_ids) do
			if id == tonumber(v) then
				return true
			end
		end
	end
	return id == 36 or id == 133
end

local function parseDineroSucioNumeric(val)
	local n = tonumber(val)
	if n then
		return math.floor(math.abs(n))
	end
	return math.floor(tonumber(tostring(val or ""):gsub("[^0-9]", "")) or 0)
end

local function invFormatMoneyAmount(val)
	local n = tonumber(val)
	if not n then
		n = tonumber(tostring(val or ""):gsub("[^0-9%-%.]", "")) or 0
	end
	n = math.floor(math.abs(n))
	local formatted = tostring(n)
	while true do
		local newf, rep = formatted:gsub("^(-?%d+)(%d%d%d)", "%1.%2")
		if rep == 0 then
			break
		end
		formatted = newf
	end
	return formatted
end

-- Formato corto para el slot ($1.5M, $250K) si no cabe el número completo
local function invFormatMoneyCompact(val)
	local n = parseDineroSucioNumeric(val)
	if n >= 1000000000 then
		local v = n / 1000000000
		if v >= 10 or v == math.floor(v) then
			return tostring(math.floor(v + 0.5)) .. "B"
		end
		return string.format("%.1fB", v):gsub("%.0B", "B")
	elseif n >= 1000000 then
		local v = n / 1000000
		if v >= 10 or v == math.floor(v) then
			return tostring(math.floor(v + 0.5)) .. "M"
		end
		return string.format("%.1fM", v):gsub("%.0M", "M")
	elseif n >= 100000 then
		return tostring(math.floor(n / 1000 + 0.5)) .. "K"
	elseif n >= 10000 then
		local v = n / 1000
		return string.format("%.1fK", v):gsub("%.0K", "K")
	end
	return invFormatMoneyAmount(val)
end

local function drawSlotMoneyBadge(slotX, slotY, slotW, slotH, amountVal, alpha)
	local pad = math.max(4, math.floor((screen_scale or 1) * 6))
	local maxW = slotW - pad * 2
	local font = fonts.regular
	local fullText = "$" .. invFormatMoneyAmount(amountVal)
	local compactText = "$" .. invFormatMoneyCompact(amountVal)
	local text = fullText
	local scale = 0.58

	local function tw(t, s)
		return dxGetTextWidth(t, s, font)
	end

	if tw(text, scale) > maxW then
		text = compactText
	end
	while scale > 0.4 and tw(text, scale) > maxW do
		scale = scale - 0.04
	end
	if tw(text, scale) > maxW then
		text = compactText
		scale = 0.52
		while scale > 0.4 and tw(text, scale) > maxW do
			scale = scale - 0.04
		end
	end

	local qh = fonts_height.regular * scale
	local qy = slotY + slotH - qh - pad
	local textColor = tocolor(201, 162, 74, floor(255 * alpha))
	local shadowColor = tocolor(0, 0, 0, floor(160 * alpha))
	-- Sin fondo: solo sombra de texto para no tapar el slot.
	dxDrawText(
		text,
		slotX + pad + 1, qy + 1,
		slotX + slotW - pad + 1, qy + qh + 1,
		shadowColor, scale, font, "right", "center", true, true
	)
	dxDrawText(
		text,
		slotX + pad, qy,
		slotX + slotW - pad, qy + qh,
		textColor, scale, font, "right", "center", true, true
	)
end

local function drawSlotUndBadge(slotX, slotY, slotW, slotH, qty, alpha, postGui)
	qty = math.max(1, tonumber(qty) or 1)
	local font = fonts.und or fonts.medium
	local fontH = fonts_height.und or fonts_height.medium
	local scale = 0.92
	local num = tostring(qty)
	local und = " UND"
	local numW = dxGetTextWidth(num, scale, font)
	local undW = dxGetTextWidth(und, scale, font)
	local h = fontH * scale
	local totalW = numW + undW
	local x = slotX + math.max(2, (slotW - totalW) * 0.5)
	local y = slotY + slotH - h - math.max(3, math.floor((screen_scale or 1) * 4))
	local a = floor(255 * (alpha or 1))
	local ar, ag, ab = 239, 28, 49
	if settings and settings.ui_color then
		ar, ag, ab = settings.ui_color[1], settings.ui_color[2], settings.ui_color[3]
	end
	dxDrawText(num, x + 1, y + 1, x + numW + 1, y + h + 1, tocolor(0, 0, 0, floor(a * 0.7)), scale, font, "left", "top", false, false, postGui and true or false)
	dxDrawText(num, x, y, x + numW, y + h, tocolor(255, 255, 255, a), scale, font, "left", "top", false, false, postGui and true or false)
	dxDrawText(und, x + numW + 1, y + 1, x + totalW + 1, y + h + 1, tocolor(0, 0, 0, floor(a * 0.7)), scale, font, "left", "top", false, false, postGui and true or false)
	dxDrawText(und, x + numW, y, x + totalW, y + h, tocolor(ar, ag, ab, a), scale, font, "left", "top", false, false, postGui and true or false)
end

local function drawKeyIdLabel(slotX, slotY, slotW, slotH, value, alpha)
	local idText = "#" .. tostring(value)
	local font = fonts.medium or fonts.regular
	local scale = 0.9
	local pad = math.max(8, math.floor(slotW * 0.1))
	while scale > 0.55 and dxGetTextWidth(idText, scale, font) > slotW - pad * 2 do
		scale = scale - 0.05
	end
	local fontH = fonts_height.medium or fonts_height.regular
	local h = fontH * scale
	local y = slotY + slotH - h - math.max(5, math.floor(slotH * 0.08))
	local a = floor(255 * (alpha or 1))
	dxDrawText(idText, slotX + 1, y + 1, slotX + slotW + 1, y + h + 1, tocolor(0, 0, 0, floor(a * 0.8)), scale, font, "center", "top", true, false, false)
	dxDrawText(idText, slotX, y, slotX + slotW, y + h, tocolor(244, 241, 236, a), scale, font, "center", "top", true, false, false)
end

local function getItemDisplayName(data)
    if not data then return "este objeto" end
    if cashSlot.is(data) then
        return "Efectivo — $" .. invFormatMoneyAmount(data.value)
    end
    if data.wearToken then
        return (data.name and tostring(data.name) ~= "" and data.name) or data.label or "Prenda"
    end
	if isDineroSucioItem(data.item) and not data.empty and data.type ~= "category" then
		local base = (data.name and tostring(data.name) ~= "") and data.name or nil
		if not base then
			local ok2, n = pcall(function() return exports["items"]:getName(data.item) end)
			base = (ok2 and n and tostring(n) ~= "") and n or "Dinero sucio"
		end
		return base
			.. " — $"
			.. invFormatMoneyAmount(data.value)
			.. "  |  U: unir  P: separar"
	end
    if data.item == 27 then
        local ok, name = pcall(function() return exports["muebles"]:getNombreMueble(data.value) end)
        if ok and name and tostring(name) ~= "" then return name end
    end
    -- Llaves (1=vehículo, 2=propiedad): formato "Nombre (ID/Matrícula)" o "Casa #ID - Zona"
    if data.item == 1 or data.item == 2 then
        local valStr = (data.value and tostring(data.value) ~= "") and tostring(data.value) or nil
        local customName = (data.name and tostring(data.name) ~= "") and data.name or nil
        if data.item == 1 then
            -- Vehículos: "Sultan (ABC123)" o "Llave vehículo (ABC123)"
            if customName and valStr then
                return customName .. " (" .. valStr .. ")"
            end
            if valStr then
                local ok, base = pcall(function() return exports["items"]:getName(1) end)
                return (ok and base and base ~= "") and (base .. " (" .. valStr .. ")") or ("Vehículo (" .. valStr .. ")")
            end
        elseif data.item == 2 then
            -- Propiedades: "Casa #201 - Vinewood" o "Casa #87"
            if valStr then
                if customName and customName ~= "Llaves de propiedad" then
                    return "Casa #" .. valStr .. " - " .. tostring(customName)
                end
                -- getInteriorName no existe en interiors; usar solo data.name si viene
                return "Casa #" .. valStr
            end
        end
        return customName or "Llave"
    end
    if data.name and tostring(data.name) ~= "" then return data.name end
    local ok2, base = pcall(function() return exports["items"]:getName(data.item) end)
    if ok2 and base and tostring(base) ~= "" then return base end
    return "este objeto"
end

local function buildItemSignature(data)
	if not data then return "" end
	return tostring(data.item)
		.. "|" .. tostring(normalizeValueByItem(data.item, data.value))
		.. "|" .. tostring(data.name or "")
		.. "|" .. tostring(data.value2 or "")
end

local GRID_ORDER_XML = "grid_order.xml"
local INV_SLOTS_BASE = 20
local INV_SLOTS_TOTAL = 30
local visualGrid = {}
local visualGridSaveTimer = nil

local function saveVisualGrid()
	local xml = xmlLoadFile(GRID_ORDER_XML)
	if not xml then
		xml = xmlCreateFile(GRID_ORDER_XML, "grid")
	end
	if not xml then
		return
	end
	local children = xmlNodeGetChildren(xml) or {}
	for i = 1, #children do
		xmlDestroyNode(children[i])
	end
	for i = 1, #visualGrid do
		local node = xmlCreateChild(xml, "cell")
		xmlNodeSetAttribute(node, "i", tostring(i))
		xmlNodeSetAttribute(node, "sig", tostring(visualGrid[i] or ""))
	end
	xmlSaveFile(xml)
	xmlUnloadFile(xml)
end

local function scheduleSaveVisualGrid()
	if isTimer(visualGridSaveTimer) then
		killTimer(visualGridSaveTimer)
	end
	visualGridSaveTimer = setTimer(saveVisualGrid, 400, 1)
end

local function loadVisualGrid()
	local xml = xmlLoadFile(GRID_ORDER_XML)
	if not xml then
		return
	end
	visualGrid = {}
	local children = xmlNodeGetChildren(xml) or {}
	for i = 1, #children do
		local node = children[i]
		if xmlNodeGetName(node) == "cell" then
			local idx = tonumber(xmlNodeGetAttribute(node, "i"))
			if idx then
				visualGrid[idx] = xmlNodeGetAttribute(node, "sig") or ""
			end
		end
	end
	xmlUnloadFile(xml)
end

local function arrangeItemsOnGrid(items)
	local cols = 5
	local queues = {}
	for i = 1, #items do
		local it = items[i]
		local sig = buildItemSignature(it)
		queues[sig] = queues[sig] or {}
		queues[sig][#queues[sig] + 1] = it
	end
	local n = math.max(#items, INV_SLOTS_TOTAL)
	if n % cols ~= 0 then
		n = n + (cols - (n % cols))
	end
	local out = {}
	for i = 1, n do
		local sig = visualGrid[i]
		if sig and sig ~= "" and queues[sig] and #queues[sig] > 0 then
			out[i] = table.remove(queues[sig], 1)
		else
			out[i] = { empty = true }
		end
	end
	for _, list in pairs(queues) do
		for j = 1, #list do
			local placed = false
			for i = 1, n do
				if out[i].empty then
					out[i] = list[j]
					placed = true
					break
				end
			end
			if not placed then
				n = n + 1
				out[n] = list[j]
			end
		end
	end
	if n % cols ~= 0 then
		local extra = cols - (n % cols)
		for _ = 1, extra do
			n = n + 1
			out[n] = { empty = true }
		end
	end
	visualGrid = {}
	for i = 1, n do
		out[i].visualIndex = i
		if out[i].empty then
			visualGrid[i] = ""
		else
			visualGrid[i] = buildItemSignature(out[i])
		end
	end
	return out
end

local function swapVisualGrid(fromIndex, toIndex)
	fromIndex, toIndex = tonumber(fromIndex), tonumber(toIndex)
	if not fromIndex or not toIndex or fromIndex == toIndex then
		return false
	end
	if fromIndex < 1 or toIndex < 1 then
		return false
	end
	visualGrid[fromIndex] = visualGrid[fromIndex] or ""
	visualGrid[toIndex] = visualGrid[toIndex] or ""
	visualGrid[fromIndex], visualGrid[toIndex] = visualGrid[toIndex], visualGrid[fromIndex]
	scheduleSaveVisualGrid()
	UpdatePlayerItems()
	return true
end

local function valuesMatch(a, b)
	if a == b then
		return true
	end
	if (a == nil or a == false or a == "") and (b == nil or b == false or b == "") then
		return true
	end
	local na, nb = tonumber(a), tonumber(b)
	if na and nb then
		return na == nb
	end
	return tostring(a or "") == tostring(b or "")
end

local function findRawPlayerSlot(data)
	if not data then return false end
	if data.slot then return data.slot end
	local raw = exports["items"]:get(localPlayer) or {}
	local itemId = tonumber(data.item)
	if not itemId then return false end
	local valueNorm = normalizeValueByItem(itemId, data.value)
	local fallback = false
	for i = #raw, 1, -1 do
		local it = raw[i]
		local itId = it and tonumber(it.item)
		if itId == itemId then
			local itValue = normalizeValueByItem(itId, it.value)
			if valuesMatch(itValue, valueNorm) then
				return i
			end
			if not fallback then
				fallback = i
			end
		end
	end
	return fallback
end

local function isItemImportant(data)
	local important = settings and settings.important_item_ids
	if type(important) ~= "table" then return false end
	for _, id in ipairs(important) do
		if id == data.item then return true end
	end
	return false
end

local function findGroupedIndex(tbl, data)
	if type(tbl) ~= "table" or not data then return false end
	local itemId = data.item
	local valueNorm = normalizeValueByItem(itemId, data.value)
	for i = 1, #tbl do
		local it = tbl[i]
		if it and it.item == itemId then
			local itValue = normalizeValueByItem(it.item, it.value)
			if itValue == valueNorm then return i end
		end
	end
	return false
end

local ui_visible = false
local onInventoryHoverRender
local ui_progress = 0
local ui_tick = 0

-- nil = objetos. 1 = solo llaves de vehiculo. 2 = solo llaves de casa.
local keyView = nil
local keys_expanded = { [1] = false, [2] = false }
local cacheoKeyView = nil
local cacheoKeys = { [1] = {}, [2] = {} }
local cacheoKeyBank = { [1] = {}, [2] = {} }

local function resetCacheoKeyBank()
	cacheoKeyBank = { [1] = {}, [2] = {} }
end

local function storeCacheoKeyRow(row)
	if type(row) ~= "table" then
		return
	end
	local id = tonumber(row.item)
	if id ~= 1 and id ~= 2 then
		return
	end
	local index = tonumber(row.index)
	local value = row.value
	local bucket = cacheoKeyBank[id]
	for i = 1, #bucket do
		local have = bucket[i]
		if (index and tonumber(have.index) == index) or (not index and tostring(have.value) == tostring(value) and tostring(have.name or "") == tostring(row.name or "")) then
			return
		end
	end
	bucket[#bucket + 1] = {
		item = id,
		value = value,
		name = row.name,
		value2 = row.value2,
		index = index,
		quantity = 1,
	}
end

function CRPInvSetKeyView(kind)
	kind = tonumber(kind)
	if kind ~= 1 and kind ~= 2 then
		return
	end
	if keyView == kind then
		keyView = nil
	else
		keyView = kind
	end
	UpdatePlayerItems()
end

function CRPInvClearKeyView()
	if not keyView then
		return
	end
	keyView = nil
	UpdatePlayerItems()
end

function CRPInvKeysOpen(kind)
	return keyView == tonumber(kind)
end

function CRPInvSetCacheoKeyView(kind)
	if not (inventory_ui and inventory_ui.target_background and inventory_ui.target_background.visible) then
		return
	end
	kind = tonumber(kind)
	if kind ~= 1 and kind ~= 2 then
		return
	end
	if cacheoKeyView == kind then
		cacheoKeyView = nil
	else
		cacheoKeyView = kind
	end
	if inventory_ui.target_content then
		inventory_ui.target_content.scroll_y = 0
		inventory_ui.target_content.scroll_to = 0
		inventory_ui.target_content.scroll_tick = getTickCount()
	end
	UpdateTargetItems(target_raw_items or {})
	if cacheoKeyView and isElement(TARGET_ELEMENT) and getElementType(TARGET_ELEMENT) == "player" then
		triggerServerEvent("crp_inventory:cacheoKeys", resourceRoot, TARGET_ELEMENT, 0)
	end
end

function CRPInvClearCacheoKeyView()
	if not cacheoKeyView then
		return
	end
	cacheoKeyView = nil
	if inventory_ui and inventory_ui.target_content then
		inventory_ui.target_content.scroll_y = 0
		inventory_ui.target_content.scroll_to = 0
		inventory_ui.target_content.scroll_tick = getTickCount()
	end
	if inventory_ui and inventory_ui.target_background and inventory_ui.target_background.visible then
		UpdateTargetItems(target_raw_items or {})
	end
end

function CRPInvCacheoKeysOpen(kind)
	return cacheoKeyView == tonumber(kind)
end

local function getPlayerActiveSlots()
	if getElementData(localPlayer, "vip_tier1") then
		return INV_SLOTS_TOTAL
	end
	return INV_SLOTS_BASE
end

local function getPlayerItemCap()
	if getElementData(localPlayer, "vip_tier1") then
		return 60
	end
	return 40
end

local player_items = {}
local player_items_count = 0
local player_max_items = INV_SLOTS_BASE

local target_items = {}
local target_items_count = 0
local target_max_items = 100
local target_raw_items = {}
local targetSourceRows = nil

local TARGET_ELEMENT = false
local TARGET_DROP_OBJECT = false
local IS_MALETERO = false
local MALETERO_VEHICLE_ID = nil

local function getMaleteroVehicleId()
	return lastMaleteroVehicleId
		or tonumber(getElementData(localPlayer, "mid"))
		or (function()
			local ok, vid = pcall(function()
				return exports["vehicles"]:getMaleteroCacheVehicleId()
			end)
			return ok and tonumber(vid) or nil
		end)()
		or MALETERO_VEHICLE_ID
end

local function normalizeStorageItems(items)
	local normalized = {}
	if type(items) ~= "table" then
		return normalized
	end
	for _, value in pairs(items) do
		if type(value) == "table" and value.item ~= nil then
			normalized[#normalized + 1] = value
		end
	end
	return normalized
end

local function requestMaleteroSync()
	local vehicleId = getMaleteroVehicleId()
	triggerServerEvent("crp_inventory:requestMaleteroSync", localPlayer, vehicleId)
end

local function storageTableCount(t)
	if type(t) ~= "table" then
		return 0
	end
	local count = 0
	for _ in pairs(t) do
		count = count + 1
	end
	return count
end
local IS_MOCHILA = false
local IS_MUEBLE = false
local IS_DROP_OBJECT = false
local IS_CACHEO = false -- solo ver inventario en cacheo, no sacar ni meter
local cacheoQuota = {}

local function cacheoIlegalKey(itemId, value)
	return tostring(tonumber(itemId) or "") .. ":" .. tostring(tonumber(value) or "")
end

local function cacheoStealLeft(itemId, value)
	return tonumber(cacheoQuota[cacheoIlegalKey(itemId, value)]) or 0
end

local function requestCacheoDespojar(data)
	if not IS_CACHEO or not data or data.empty or data.cacheoLocked or not isElement(TARGET_ELEMENT) then
		return
	end
	local itemId = tonumber(data.item)
	local staff = getElementData(localPlayer, "account:gmduty") == true
	if not staff and itemId ~= 36 and cacheoStealLeft(data.item, data.value) < 1 then
		return
	end
	triggerServerEvent("crp_inventory:cacheoDespojar", resourceRoot, TARGET_ELEMENT, tonumber(data.item), tonumber(data.value))
end
local IS_COPIA = false -- modo copia de llaves: panel derecho muestra llaves del jugador
local IS_TARGET_MOCHILA = false -- viendo mochila del objetivo durante cacheo
local TARGET_MAIN_ITEMS = nil -- backup del inventario principal del objetivo para volver
local TARGET_MOCHILA_ID = nil -- mochilaID de la mochila del objetivo que estamos viendo
local lastMaleteroSql = nil
local lastMaleteroVehicleId = nil
local maleteroOpenPending = false
local maleteroOpenRetries = 0
local MALETERO_OPEN_RETRY_MAX = 6
local MALETERO_OPEN_RETRY_MS = 100
local lastMochilaSql = nil
local lastMuebleSql = nil

local MOCHILA_MAX_ITEMS = 500
local MALETERO_MAX_ITEMS = 1000
local MUEBLE_MAX_ITEMS = 1000

local function getActiveTargetMaxItems()
	if IS_MOCHILA or IS_TARGET_MOCHILA then
		return MOCHILA_MAX_ITEMS
	end
	if IS_MALETERO then
		return MALETERO_MAX_ITEMS
	end
	if IS_MUEBLE then
		return MUEBLE_MAX_ITEMS
	end
	return player_max_items
end

local function syncTargetMaxItems()
	target_max_items = getActiveTargetMaxItems()
end

local function isAdminOnDuty()
	return getElementData(localPlayer, "account:gmduty") == true
end

local DROP_OBJECT_RANGE = 3
local function findNearbyDropObject()
	local px, py, pz = getElementPosition(localPlayer)
	local dim, int = getElementDimension(localPlayer), getElementInterior(localPlayer)
	for _, obj in ipairs(getElementsByType("object")) do
		if isElement(obj) and getElementModel(obj) == 1220 and not getElementData(obj, "crp_ia_npc:lootBox") then
			if getElementDimension(obj) == dim and getElementInterior(obj) == int then
				local ox, oy, oz = getElementPosition(obj)
				if getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz) <= DROP_OBJECT_RANGE then
					local items = getElementData(obj, "items")
					if items and type(items) == "table" and #items > 0 then
						return obj
					end
				end
			end
		end
	end
	return nil
end

local GIVE_TO_PLAYER_RANGE = 3
local function getClosestNearbyPlayer(maxDist)
	maxDist = maxDist or GIVE_TO_PLAYER_RANGE
	local px, py, pz = getElementPosition(localPlayer)
	local closest, bestDist = nil, maxDist
	for _, p in ipairs(getElementsByType("player")) do
		if p ~= localPlayer and isElement(p) then
			local x, y, z = getElementPosition(p)
			local d = getDistanceBetweenPoints3D(px, py, pz, x, y, z)
			if d <= maxDist and d < bestDist then
				bestDist = d
				closest = p
			end
		end
	end
	return closest
end

-- Refresca TARGET_DROP_OBJECT si estamos en modo caja y el elemento ya no es válido
local function refreshDropObject()
	if not IS_DROP_OBJECT then return end
	if not TARGET_DROP_OBJECT or not isElement(TARGET_DROP_OBJECT) then
		TARGET_DROP_OBJECT = findNearbyDropObject()
		if TARGET_DROP_OBJECT then
			UpdateTargetItems(getElementData(TARGET_DROP_OBJECT, "items") or {})
		end
	end
end

local cursor = {
	x = 0,
	y = 0,
	entered = false,
	clicked = false,
}

-- Tooltip simple
local current_tooltip = { text = "", visible = false }
local function setTooltip(text)
	current_tooltip.text = text or ""
	current_tooltip.visible = text and text ~= ""
end

-- Menú contextual
local context_menu = { visible = false, show = function() end, hide = function() end, render = function() end, onClick = function() return false end }

-- Estado de arrastre
local drag_state = {
	active = false,
	source = nil, -- "player" | "target"
	data = nil,
	image = nil,
	start_x = 0,
	start_y = 0,
	start_tick = 0,
}

local function pointInRect(px, py, x, y, w, h)
	return px >= x and py >= y and px <= x + w and py <= y + h
end

local function getAbsRect(el)
	local x, y, w, h = el.x or 0, el.y or 0, el.width or 0, el.height or 0
	local parent = el.parent
	while parent do
		x = x + (parent.x or 0)
		y = y + (parent.y or 0)
		parent = parent.parent
	end
	-- Sumar posición base del root
	x = x + inventory_ui.x
	y = y + inventory_ui.y
	return x, y, w, h
end

-- Evita que un click en el mundo (otro coche, mueble, etc.) reabra storage justo al cerrar.
local ignoreStorageOpenUntil = 0

local function shouldIgnoreStorageOpen()
	return getTickCount() < (ignoreStorageOpenUntil or 0)
end

local function isCursorOverInventoryPanels(cursor_x, cursor_y)
	if confirm_dialog.visible or quantity_dialog.visible or (give_picker and give_picker.visible) then
		return true
	end
	if cursor.entered then
		return true
	end
	local px, py, pw, ph = getAbsRect(inventory_ui.player_background)
	if pointInRect(cursor_x, cursor_y, px, py, pw, ph) then
		return true
	end
	if inventory_ui.target_background and inventory_ui.target_background.visible then
		local tx, ty, tw, th = getAbsRect(inventory_ui.target_background)
		if tw > 0 and th > 0 and pointInRect(cursor_x, cursor_y, tx, ty, tw, th) then
			return true
		end
	end
	if InvHotbarHitUI and InvHotbarHitUI(cursor_x, cursor_y) then
		return true
	end
	if CRPInvHotAt and CRPInvHotAt(cursor_x, cursor_y) then
		return true
	end
	if CRPInvNoticeAt and CRPInvNoticeAt(cursor_x, cursor_y) then
		return true
	end
	return false
end

-- Diálogo de confirmación
confirm_dialog = {
	visible = false,
	message = "",
	on_accept = nil,
	on_cancel = nil,
	show = function(self, msg, on_accept, on_cancel)
		self.visible = true
		self.message = msg or "¿Confirmar?"
		self.on_accept = on_accept
		self.on_cancel = on_cancel
	end,
	hide = function(self)
		self.visible = false
		self.message = ""
		self.on_accept = nil
		self.on_cancel = nil
	end,
	render = function(self)
		if not self.visible then return end
		local w = floor(screen_scale * 440)
		local h = floor(screen_scale * 156)
		local x = floor(screen_width / 2 - w / 2)
		local y = floor(screen_height / 2 - h / 2)
		dxDrawRectangle(0, 0, screen_width, screen_height, tocolor(0, 0, 0, 150), true)
		local plate = CRPInvModalImage and CRPInvModalImage("dialog")
		if isElement(plate) then
			dxDrawImage(x, y, w, h, plate, 0, 0, 0, tocolor(255, 255, 255, 255), true)
		else
			dxDrawRectangle(x, y, w, h, tocolor(9, 11, 15, 245), true)
		end
		dxDrawText(self.message, x + 28, y + 22, x + w - 28, y + h - 46, tocolor(244, 241, 236, 255), 1, fonts.medium, "center", "center", true, true, true)
		dxDrawText("ENTER  SI     ESC  NO", x + 28, y + h - 40, x + w - 28, y + h - 16, tocolor(155, 152, 148, 255), 1, fonts.regular, "center", "center", true, false, true)
	end,
}

-- Diálogo de cantidad
quantity_dialog = {
	visible = false,
	message = "¿Cantidad a soltar?",
	amount = 1,
	max = 1,
	on_confirm = nil,
	show = function(self, maxAmount, on_confirm, customMessage)
		self.visible = true
		self.max = max(1, tonumber(maxAmount) or 1)
		self.amount = 1
		self.on_confirm = on_confirm
		self.message = customMessage or "¿Cantidad a soltar?"
		-- Quitar el ghost del cursor al abrir el diálogo (evita que el ítem quede "pegado")
		drag_state.active = false
		drag_state.data = nil
		drag_state.source = nil
	end,
	hide = function(self)
		self.visible = false
		self.on_confirm = nil
	end,
	append_digit = function(self, ch)
		local n = tonumber(tostring(self.amount) .. tostring(ch))
		if n == nil or n < 0 then n = 0 end
		if n > self.max then n = self.max end
		self.amount = n
	end,
	backspace = function(self)
		local s = tostring(self.amount)
		s = s:sub(1, -2)
		local n = tonumber(s)
		if n == nil or n < 0 then n = 0 end
		self.amount = min(n, self.max)
	end,
	render = function(self)
		if not self.visible then return end
		local w = floor(screen_scale * 440)
		local h = floor(screen_scale * 188)
		local x = floor(screen_width / 2 - w / 2)
		local y = floor(screen_height / 2 - h / 2)
		dxDrawRectangle(0, 0, screen_width, screen_height, tocolor(0, 0, 0, 150), true)
		local plate = CRPInvModalImage and CRPInvModalImage("dialog")
		if isElement(plate) then
			dxDrawImage(x, y, w, h, plate, 0, 0, 0, tocolor(255, 255, 255, 255), true)
		else
			dxDrawRectangle(x, y, w, h, tocolor(9, 11, 15, 245), true)
		end
		local maxLabel = self.max >= 1000 and ("$" .. invFormatMoneyAmount(self.max)) or tostring(self.max)
		local header = self.message
		if not header:find("máx", 1, true) and not header:find("max", 1, true) then
			header = header .. "  (máx. " .. maxLabel .. ")"
		end
		dxDrawText(header, x + 28, y + 18, x + w - 28, y + 62, tocolor(244, 241, 236, 255), 0.95, fonts.medium, "center", "center", true, true, true)
		local ibw, ibh = w - 56, floor(screen_scale * 44)
		local ibx, iby = x + 28, y + 70
		local field = CRPInvModalImage and CRPInvModalImage("field")
		if isElement(field) then
			dxDrawImage(ibx, iby, ibw, ibh, field, 0, 0, 0, tocolor(255, 255, 255, 255), true)
		else
			dxDrawRectangle(ibx, iby, ibw, ibh, tocolor(12, 12, 14, 255), true)
		end
		local amtText = self.amount >= 1000 and ("$" .. invFormatMoneyAmount(self.amount)) or tostring(self.amount)
		local amtScale = 1
		while amtScale > 0.55 and dxGetTextWidth(amtText, amtScale, fonts.medium) > ibw - 16 do
			amtScale = amtScale - 0.06
		end
		dxDrawText(amtText, ibx, iby, ibx + ibw, iby + ibh, tocolor(244, 241, 236, 255), amtScale, fonts.medium, "center", "center", true, false, true)
		dxDrawText("ENTER  CONFIRMAR     ESC  CANCELAR", x + 28, y + h - 36, x + w - 28, y + h - 12, tocolor(155, 152, 148, 255), 1, fonts.regular, "center", "center", true, false, true)
	end,
}

local ITEMS_AGRUPABLES

local function isStackableItem(data)
	local itemId = tonumber(data and data.item)
	return itemId and ITEMS_AGRUPABLES and ITEMS_AGRUPABLES[itemId] == true
end

local function phoneResource()
	local res = getResourceFromName("Phone")
	if res and getResourceState(res) == "running" then
		return res
	end
	return false
end

local function phoneExportOpen()
	local res = phoneResource()
	if not res then
		return false
	end
	local ok, opened = pcall(function()
		return exports.Phone:isPhoneOpen() == true
	end)
	return ok and opened == true
end

local function closePhoneUi()
	local res = phoneResource()
	if not res then
		return
	end
	triggerEvent("Phone System >> Manager render", getResourceRootElement(res), false)
end

local function usePlayerInventorySlot(slot, data)
	if data and tonumber(data.item) == 200 then
		if CRPInvHideForEvidence then
			CRPInvHideForEvidence()
		end
		triggerServerEvent("crp_inventory:evidenceOpen", localPlayer, tonumber(data.index))
		return
	end
	if data and tonumber(data.item) == 29 then
		if exports["crp_notify"] then
			exports["crp_notify"]:AddError("Inventario", "Pon el arma en la barra rápida. La tecla del hueco la pasa a la mano o a la espalda.")
		end
		return
	end
	if data and tonumber(data.item) == 183 then
		local units = tonumber(data.value) or 0
		if units < 1 then
			outputChatBox("Este pack no tiene gomitas. Usa una bolsa vacía (ítem 188) para la mesa.", 255, 120, 80)
			return
		end
		quantity_dialog:show(units, function(amount)
			triggerServerEvent("items:gummyExtractPack", localPlayer, slot, amount)
			if ui_visible and not isStackableItem(data) then
				ToggleUI(false)
			elseif ui_visible then
				setTimer(UpdatePlayerItems, 100, 1)
			end
		end, "¿Cuántas Gomitas Don Gummy sacas?")
		return
	end
	if data and tonumber(data.item) == 7 then
		if phoneExportOpen() then
			closePhoneUi()
			if ui_visible then
				ToggleUI(false)
			end
			return
		end
		if ui_visible then
			ToggleUI(false)
		end
		triggerServerEvent("items:use", localPlayer, slot)
		return
	end
	triggerServerEvent("items:use", localPlayer, slot)
	if ui_visible and not isStackableItem(data) then
		ToggleUI(false)
	elseif ui_visible then
		setTimer(UpdatePlayerItems, 100, 1)
	end
end

function InventoryIsUIOpen()
	return ui_visible == true
end

function InventoryGetUIState()
	local px, py, pw, ph = 0, 0, 0, 0
	if inventory_ui and inventory_ui.player_background then
		px, py, pw, ph = getAbsRect(inventory_ui.player_background)
	end
	return ui_visible == true, ui_progress or 0, px, py, pw, ph
end

function InventoryUseHotbarItem(data)
	if not data then
		return false
	end
	local slot = findRawPlayerSlot(data)
	if not slot then
		return false
	end
	usePlayerInventorySlot(slot, data)
	return true
end

-- Helper: cantidad a transferir (ítems apilados o dinero sucio en $)
local function getTransferMaxQuantity(itemData)
	if not itemData or itemData.empty then
		return 1
	end
	if isDineroSucioItem(itemData.item) then
		return math.max(1, parseDineroSucioNumeric(itemData.value))
	end
	return math.max(1, tonumber(itemData.quantity) or 1)
end

local function transferWithQuantity(quantity, message, doTransfer, itemData)
	-- Priorizar ítem del maletero/objetivo (no el seleccionado en inventario personal).
	itemData = itemData
		or (drag_state and drag_state.data)
		or (inventory_ui.target_content.selected and inventory_ui.target_content.selected.data)
		or (inventory_ui.player_content.selected and inventory_ui.player_content.selected.data)
	local maxQty = 1
	if itemData then
		maxQty = getTransferMaxQuantity(itemData)
	elseif tonumber(quantity) then
		maxQty = math.max(1, tonumber(quantity))
	end
	if cashSlot.is(itemData) then
		local fromValue = math.floor(tonumber(itemData.value) or 0)
		local fromArg = math.floor(tonumber(quantity) or fromValue)
		local maxQty = math.max(1, math.min(fromValue > 0 and fromValue or fromArg, fromArg > 0 and fromArg or fromValue))
		local label = invFormatMoneyAmount(maxQty)
		quantity_dialog:show(maxQty, function(amount)
			amount = math.max(1, math.min(math.floor(tonumber(amount) or 0), maxQty))
			doTransfer(amount)
		end, message or ("¿Cuánto efectivo pasas?\n(máx. $" .. label .. ")"))
		return
	end
	if isDineroSucioItem(itemData and itemData.item) then
		local label = invFormatMoneyAmount(maxQty)
		quantity_dialog:show(maxQty, function(amount)
			amount = math.max(1, math.min(math.floor(tonumber(amount) or 0), maxQty))
			doTransfer(amount)
		end, message or ("¿Cuánto dinero sucio pasas?\n(máx. $" .. label .. ")"))
		return
	end
	if maxQty > 1 then
		quantity_dialog:show(maxQty, doTransfer, message or "¿Cantidad a transferir?")
	else
		doTransfer(1)
	end
end

give_picker = {
	visible = false,
	data = nil,
	rows = {},
	hits = {},
}

function give_picker:hide()
	self.visible = false
	self.data = nil
	self.rows = {}
	self.hits = {}
end

function give_picker:labelOf(player)
	local id = tonumber(getElementData(player, "characterID"))
	local known = getElementData(localPlayer, "crp_known")
	local knows = type(known) == "table" and id and (known[id] == true or known[tostring(id)] == true)
	if knows then
		return (getPlayerName(player) or ""):gsub("_", " ")
	end
	local code = tostring(getElementData(player, "idUnico") or ""):upper()
	if code:match("^[A-Z][A-Z][A-Z]$") then
		return "[#" .. code .. "]"
	end
	return "Desconocido"
end

function give_picker:show(data)
	if not data or data.empty or (not data.wearToken and not data.wear and not data.item and not cashSlot.is(data)) then
		if exports["crp_notify"] then
			exports["crp_notify"]:AddError("Inventario", "Eso no se entrega.")
		end
		return
	end
	self.data = data
	self.rows = {}
	self.hits = {}
	local px, py, pz = getElementPosition(localPlayer)
	local dim, int = getElementDimension(localPlayer), getElementInterior(localPlayer)
	local near = {}
	for _, p in ipairs(getElementsByType("player")) do
		if p ~= localPlayer and isElement(p) and getElementDimension(p) == dim and getElementInterior(p) == int then
			local x, y, z = getElementPosition(p)
			local d = getDistanceBetweenPoints3D(px, py, pz, x, y, z)
			if d <= GIVE_TO_PLAYER_RANGE then
				near[#near + 1] = { player = p, dist = d, label = self:labelOf(p) }
			end
		end
	end
	table.sort(near, function(a, b)
		return a.dist < b.dist
	end)
	local limit = math.min(6, #near)
	for i = 1, limit do
		self.rows[i] = near[i]
	end
	self.visible = true
end

function give_picker:pick(row)
	local data = self.data
	local player = row and row.player
	self:hide()
	if not isElement(player) or type(data) ~= "table" then
		return
	end
	if cashSlot.is(data) then
		cashSlot.askGive(player, data.value)
		return
	end
	if data.wearToken or data.wear then
		triggerServerEvent("crp_inventory:wearGive", localPlayer, data.uid or data.slotId, player, data.wear == true)
		setTimer(UpdatePlayerItems, 200, 1)
		return
	end
	local slot = findRawPlayerSlot(data)
	if not slot then
		return
	end
	transferWithQuantity(nil, "¿Cuánto pasas al jugador?", function(amount)
		triggerServerEvent("inventory->exchange_from_player", resourceRoot, slot, player, amount)
		setTimer(UpdatePlayerItems, 200, 1)
	end, data)
end

function give_picker:click(px, py)
	for i = 1, #self.hits do
		local hit = self.hits[i]
		if px >= hit.x and py >= hit.y and px <= hit.x + hit.w and py <= hit.y + hit.h then
			self:pick(hit.row)
			return
		end
	end
	self:hide()
end

function give_picker:render()
	if not self.visible then
		return
	end
	local rows = self.rows
	local count = math.max(1, #rows)
	local w = floor(screen_scale * 440)
	local rowH = floor(screen_scale * 44)
	local gap = floor(screen_scale * 8)
	local h = floor(screen_scale * 92) + count * rowH + math.max(0, count - 1) * gap
	local x = floor(screen_width / 2 - w / 2)
	local y = floor(screen_height / 2 - h / 2)
	dxDrawRectangle(0, 0, screen_width, screen_height, tocolor(0, 0, 0, 150), true)
	local plate = CRPInvModalImage and CRPInvModalImage("dialog")
	if isElement(plate) then
		dxDrawImage(x, y, w, h, plate, 0, 0, 0, tocolor(255, 255, 255, 255), true)
	else
		dxDrawRectangle(x, y, w, h, tocolor(9, 11, 15, 245), true)
	end
	dxDrawText("ENTREGAR", x + 28, y + 14, x + w - 28, y + 42, tocolor(244, 241, 236, 255), 1, fonts.medium, "left", "center", true, false, true)
	local hits = {}
	local field = CRPInvModalImage and CRPInvModalImage("field")
	local ry = y + floor(screen_scale * 50)
	local rx = x + 28
	local rw = w - 56
	if #rows == 0 then
		if isElement(field) then
			dxDrawImage(rx, ry, rw, rowH, field, 0, 0, 0, tocolor(255, 255, 255, 255), true)
		end
		dxDrawText("No hay nadie cerca.", rx, ry, rx + rw, ry + rowH, tocolor(155, 152, 148, 255), 1, fonts.regular, "center", "center", true, false, true)
	else
		local cx, cy
		if isCursorShowing() then
			cx, cy = getCursorPosition()
			if cx then
				cx, cy = cx * screen_width, cy * screen_height
			end
		end
		for i = 1, #rows do
			local row = rows[i]
			local hot = cx and cy and cx >= rx and cy >= ry and cx <= rx + rw and cy <= ry + rowH
			if isElement(field) then
				dxDrawImage(rx, ry, rw, rowH, field, 0, 0, 0, tocolor(255, 255, 255, 255), true)
			else
				dxDrawRectangle(rx, ry, rw, rowH, tocolor(12, 12, 14, 255), true)
			end
			if hot then
				dxDrawRectangle(rx + floor(screen_scale * 8), ry + floor(screen_scale * 8), floor(screen_scale * 3), rowH - floor(screen_scale * 16), tocolor(239, 28, 49, 255), true)
			end
			dxDrawText(row.label, rx + 18, ry, rx + rw - 14, ry + rowH, tocolor(244, 241, 236, 255), 1, fonts.medium, "left", "center", true, false, true)
			hits[#hits + 1] = { x = rx, y = ry, w = rw, h = rowH, row = row }
			ry = ry + rowH + gap
		end
	end
	self.hits = hits
	dxDrawText("ESC  CANCELAR", x + 28, y + h - 32, x + w - 28, y + h - 10, tocolor(155, 152, 148, 255), 1, fonts.regular, "center", "center", true, false, true)
end

function cashSlot.askGive(target, amount)
	amount = math.floor(tonumber(amount) or getPlayerMoney(localPlayer) or 0)
	if amount < 1 or not isElement(target) or getElementType(target) ~= "player" then
		if exports["crp_notify"] then
			exports["crp_notify"]:AddError("Inventario", "No tienes efectivo para entregar.")
		end
		return
	end
	transferWithQuantity(amount, "¿Cuánto efectivo le pasas?", function(n)
		triggerServerEvent("crp_inventory:darEfectivo", resourceRoot, target, n)
		setTimer(UpdatePlayerItems, 200, 1)
	end, cashSlot.make(amount, false))
end

function cashSlot.askSteal(target)
	local left
	if isAdminOnDuty() then
		left = math.floor(tonumber(CRP_INV_CACHEO_MONEY) or 0)
	else
		left = math.floor(tonumber(cacheoQuota and cacheoQuota["cash"]) or 0)
	end
	if left < 1 or not isElement(target) then
		return
	end
	triggerServerEvent("crp_inventory:cacheoEfectivo", resourceRoot, target, left)
	setTimer(function()
		UpdatePlayerItems()
		if ui_visible then
			UpdateTargetItems(target_raw_items or {})
		end
	end, 200, 1)
end

local mergeDineroSucioScheduled = false
local function scheduleSilentMergeDineroSucio()
	if mergeDineroSucioScheduled then return end
	local itemsRes = getResourceFromName("items")
	if not itemsRes or getResourceState(itemsRes) ~= "running" then return end
	mergeDineroSucioScheduled = true
	setTimer(function()
		mergeDineroSucioScheduled = false
		triggerServerEvent("items:mergeAllDineroSucioSilent", getResourceRootElement(itemsRes))
	end, 120, 1)
end

local function getRowDbIndex(row)
	if not row then return nil end
	return tonumber(row.index) or tonumber(row["index"]) or tonumber(row.Index)
end

local function targetItemsMatch(a, b)
	if not a or not b or not a.item or not b.item then return false end
	if a.item ~= b.item then return false end
	if ITEMS_AGRUPABLES[a.item] then
		return normalizeValueByItem(a.item, a.value) == normalizeValueByItem(b.item, b.value)
	end
	if normalizeValueByItem(a.item, a.value) ~= normalizeValueByItem(b.item, b.value) then return false end
	if tostring(a.value2 or "") ~= tostring(b.value2 or "") then return false end
	if tostring(a.name or "") ~= tostring(b.name or "") then return false end
	return true
end

-- Cuenta ítems coincidentes en target (maletero/mochila; puede venir agrupado del servidor)
local function countMatchingTargetItems(data)
	if not data then return 1 end
	local groupedQty = tonumber(data.quantity)
	if groupedQty and groupedQty > 1 then
		return groupedQty
	end
	local c = 0
	for i = 1, #target_raw_items do
		local it = target_raw_items[i]
		if it and targetItemsMatch(it, data) then
			c = c + math.max(1, tonumber(it.quantity) or 1)
		end
	end
	return max(1, c)
end

local function getTargetRowIndex(data)
	if not data then return nil end
	local dbIndex = getRowDbIndex(data)
	if dbIndex and dbIndex > 0 then
		return dbIndex
	end
	for i = 1, #target_raw_items do
		local it = target_raw_items[i]
		if it and targetItemsMatch(it, data) then
			return getRowDbIndex(it)
		end
	end
	return nil
end

-- Layout limpio: solo inv = 1 ventana | maletero = 2 ventanas
-- ui_layout "center" → lado a lado centrado | "vertical_right" → apilados a la derecha bajo el HUD
local GRID_COLUMNS = 5
local SLOT_ICON_RATIO = 0.68
local PANEL_WIDTH = min(floor(screen_scale * 515), floor(screen_width * 0.44))
local PANEL_HEIGHT = min(floor(screen_scale * 570), floor(screen_height * 0.78))
local PANEL_GAP = floor(screen_scale * 18)
local BTN_HEIGHT = floor(screen_scale * 38)
local BTN_GAP = floor(screen_scale * 6)
local HEADER_HEIGHT = floor(screen_scale * 48)
local SLOT_PADDING = floor(screen_scale * 5)
local SLOT_RADIUS = floor(screen_scale * 5)
local SEARCH_BOX_HEIGHT

local function getUiLayoutMode()
	local mode = settings and settings.ui_layout
	if mode == "vertical_right" or mode == "center" then
		return mode
	end
	return "center"
end

local function scaleLayoutPx(value, fallback)
	local v = tonumber(value)
	if not v then
		v = fallback or 0
	end
	return floor(screen_scale * v)
end

--- Inferior del HUD activo (avanzado o pro) + gap configurado
local function getHudProBottomY()
	local gap = scaleLayoutPx(settings and settings.ui_layout_gap_hud, 8)

	-- Preferir crp_hud_pro si está corriendo
	local resA = getResourceFromName("crp_hud_pro")
	if resA and getResourceState(resA) == "running" then
		local okA, ax, ay, aw, ah = pcall(function()
			return exports.crp_hud_pro:getHudAvanzadoRect()
		end)
		if okA and tonumber(ay) and tonumber(ah) then
			return math.floor(ay + ah + gap), tonumber(ax), tonumber(aw)
		end
		local okB, bottom = pcall(function()
			return exports.crp_hud_pro:getHudAvanzadoBottomY()
		end)
		if okB and tonumber(bottom) then
			return math.floor(bottom + gap), nil, nil
		end
	end

	local res = getResourceFromName("crp_hud_pro")
	if not res or getResourceState(res) ~= "running" then
		return floor(screen_height * 0.22) + gap, nil, nil
	end

	-- Solo exports estables (getHudProBarRect / getHudProWeaponRect).
	-- No usar call() ni getHudProFullRect: MTA imprime ERROR aunque vaya en pcall.
	local okW, wx, wy, ww, wh = pcall(function()
		return exports.crp_hud_pro:getHudProWeaponRect()
	end)
	if not okW or not tonumber(wy) or not tonumber(wh) then
		return floor(screen_height * 0.22) + gap, nil, nil
	end

	local x, y, w, h = wx, wy, ww, wh
	local okB, bx, by, bw = pcall(function()
		return exports.crp_hud_pro:getHudProBarRect()
	end)
	if okB and tonumber(bx) and tonumber(by) and tonumber(bw) then
		x, w = bx, bw
		y = by
		h = (wy + wh) - by
	end

	return floor(y + h + gap), tonumber(x), tonumber(w)
end

local function recreateContentRenderTarget(content)
	if not content or (content.height or 0) <= 0 or (content.width or 0) <= 0 then
		return
	end
	local rt = content.render_target
	local need_recreate = not rt or not isElement(rt)
	if not need_recreate then
		local rw, rh = dxGetMaterialSize(rt)
		need_recreate = not rw or not rh or (rw ~= content.width or rh ~= content.height)
	end
	if need_recreate then
		if rt and isElement(rt) then
			destroyElement(rt)
		end
		content.render_target = dxCreateRenderTarget(content.width, content.height, true)
	end
	content.render_target_need_update = true
end

local function applyPanelInnerLayout(panelBg, header, content, searchBox, opts)
	opts = opts or {}
	local margin = opts.margin or rounded_corners.window
	local header_h = header.height or HEADER_HEIGHT
	local btn_h = opts.btn_h or 0
	local exchange_h = opts.exchange_h or 0
	local hasSearch = searchBox ~= nil
	local searchH = SEARCH_BOX_HEIGHT or floor(screen_scale * 30)

	header.width = panelBg.width
	content.width = max(1, panelBg.width - margin * 2)
	content.x = margin

	if hasSearch then
		searchBox.x = margin
		searchBox.y = header_h + margin
		searchBox.width = max(1, panelBg.width - margin * 2)
	end

	local search_area_h = hasSearch and (searchH + margin) or 0
	local content_h = max(80, panelBg.height - header_h - search_area_h - margin * 2 - exchange_h - btn_h)
	content.height = content_h
	content.y = header_h + search_area_h + margin
	return content_h
end

inventory_ui = {
	x = 0,
	y = 0,
	width = 0,
	height = 0,
	children = {},
	draw = function(self, x, y) end,
	render = function(self, parent_x, parent_y)
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		for _, child in ipairs(self.children) do
			child:render(x, y)
		end
	end,
}
_G.inventory_ui = inventory_ui

-- Altura del bloque de botones (ya no se usan botones "Usar" ni "Soltar")
local BTN_ROW_HEIGHT = 0
inventory_ui.button_content = {
	selected = false,
	x = 0,
	y = 0,
	width = PANEL_WIDTH - rounded_corners.window * 2 - SLOT_PADDING * 2,
	height = BTN_ROW_HEIGHT,
	children = {},
	draw = function(self, x, y) end,  -- sin fondo, va dentro del panel
	render = function(self, parent_x, parent_y)
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		for _, child in ipairs(self.children) do
			child:render(x, y)
		end
		self:draw(x, y)
	end,
}

-- Input de búsqueda en tiempo real (filtra items por nombre)
inventory_ui.input = { text = "" }
local search_focused = false

local function setSearchBindsLocked(locked)
	if guiSetInputMode then
		guiSetInputMode(locked and "no_binds" or "allow_binds")
	end
end

local function setSearchFocus(active)
	search_focused = active == true
	setSearchBindsLocked(search_focused)
end

local function isSearchInputActive()
	return search_focused and not confirm_dialog.visible and not quantity_dialog.visible
end

function InventoryIsSearchActive()
	return isSearchInputActive()
end

local function appendSearchText(text)
	if not text or text == "" then
		return
	end
	local inp = inventory_ui.input or {}
	inp.text = (inp.text or "") .. text
	inventory_ui.input = inp
	UpdatePlayerItems()
end

inventory_ui.player_background = {
	x = rounded_corners.window,
	y = rounded_corners.window,
	width = PANEL_WIDTH - rounded_corners.window * 2,
	height = PANEL_HEIGHT - rounded_corners.window * 2,
	children = {},
	draw = function(self, x, y)
		drawInventoryPanelBg(x, y, self.width, self.height, ui_progress)
	end,
	render = function(self, parent_x, parent_y)
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		self:draw(x, y)
		for _, child in ipairs(self.children) do
			child:render(x, y)
		end
	end,
}

table.insert(inventory_ui.children, inventory_ui.player_background)

inventory_ui.player_content_header = {
	x = 0,
	y = 0,
	width = inventory_ui.player_background.width,
	height = HEADER_HEIGHT,
	icon_size = floor(screen_scale * 22),
	children = {},
	draw = function(self, x, y)
		if CRP_INV_CHROME then
			return
		end
		dxDrawImage(
			x + rounded_corners.window,
			y + rounded_corners.window,
			self.icon_size,
			self.icon_size,
			textures.inventory,
			0,
			0,
			0,
			tocolor(settings.ui_color[1], settings.ui_color[2], settings.ui_color[3], 255 * ui_progress)
		)

		dxDrawText(
			"INVENTARIO",
			x + self.icon_size + rounded_corners.window * 2,
			y + rounded_corners.window,
			x + self.width,
			y + self.height,
			tocolor(255, 255, 255, 255 * ui_progress),
			1,
			fonts.medium,
			"left",
			"top",
			true
		)

		local text_width = dxGetTextWidth(player_items_count .. " / " .. player_max_items, 1, fonts.medium)

		dxDrawText(
			player_items_count .. " / " .. player_max_items,
			x,
			y + rounded_corners.window,
			x + self.width - rounded_corners.window,
			y + self.height,
			tocolor(255, 255, 255, 255 * ui_progress),
			1,
			fonts.regular,
			"right",
			"top",
			true
		)

		local cap = tonumber(player_max_items) or 0
		local used = tonumber(player_items_count) or 0
		local fill = (cap > 0) and max(0, min(1, used / cap)) or 0
		drawInvProgressBar(x, y + self.height - stripe_thickness, self.width, stripe_thickness, fill, ui_progress)
	end,
	render = function(self, parent_x, parent_y)
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		for _, child in ipairs(self.children) do
			child:render(x, y)
		end
		self:draw(x, y)
	end,
}

table.insert(inventory_ui.player_background.children, inventory_ui.player_content_header)

inventory_ui.player_content_progress = {
	x = 0,
	y = 0,
	width = inventory_ui.player_content_header.width - rounded_corners.window * 2,
	height = padding,
	draw = function(self, x, y)
		if CRP_INV_CHROME then
			return
		end
		local progress = max(0, min(1, (player_items_count / player_max_items)))
		drawInvProgressBar(x, y, self.width, self.height, progress, ui_progress)
	end,
	render = function(self, parent_x, parent_y)
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		self:draw(x, y)
	end,
}

inventory_ui.player_content_progress.x, inventory_ui.player_content_progress.y =
	rounded_corners.window,
	inventory_ui.player_content_header.height - inventory_ui.player_content_progress.height - rounded_corners.window

-- Buscador en tiempo real para filtrar items (especialmente útil para llaves)
SEARCH_BOX_HEIGHT = floor(screen_scale * 30)
local SEARCH_ICON_SIZE = floor(screen_scale * 16)
local SEARCH_ICON_PAD = floor(screen_scale * 8)
inventory_ui.search_box = {
	x = rounded_corners.window,
	y = inventory_ui.player_content_header.height + padding,
	width = inventory_ui.player_background.width - rounded_corners.window * 2,
	height = SEARCH_BOX_HEIGHT,
	hovered = false,
	render = function(self, parent_x, parent_y)
		if CRP_INV_CHROME then
			return
		end
		local x = (parent_x or 0) + self.x
		local y = (parent_y or 0) + self.y
		local alpha = ui_progress
		if not drawInvImage(textures.search_bg, x, y, self.width, self.height, alpha * (220 / 255)) then
			dxDrawRectangle(x, y, self.width, self.height, tocolor(30, 30, 30, floor(220 * alpha)))
		end

		local iconX = x + SEARCH_ICON_PAD
		local iconY = y + (self.height - SEARCH_ICON_SIZE) * 0.5
		if isElement(textures.search) then
			local iconColor = search_focused and settings.ui_color or TEXT_MUTED
			dxDrawImage(
				iconX, iconY, SEARCH_ICON_SIZE, SEARCH_ICON_SIZE,
				textures.search, 0, 0, 0,
				tocolor(iconColor[1], iconColor[2], iconColor[3], floor(220 * alpha))
			)
		end

		local textX = iconX + SEARCH_ICON_SIZE + SEARCH_ICON_PAD
		local placeholder = "BUSCAR"
		local text = (inventory_ui.input and inventory_ui.input.text) or ""
		local display = (text == "" and placeholder) or text
		local color = (text == "" and TEXT_MUTED) or { 255, 255, 255 }
		dxDrawText(display, textX, y, x + self.width - padding, y + self.height,
			tocolor(color[1], color[2], color[3], floor(220 * alpha)), 1, fonts.regular, "left", "center", true)
		if search_focused then
			if not drawInvImage(textures.search_focus, x, y + self.height - 2, self.width, 2, alpha * (200 / 255)) then
				dxDrawRectangle(x, y + self.height - 2, self.width, 2,
					tocolor(settings.ui_color[1], settings.ui_color[2], settings.ui_color[3], floor(200 * alpha)))
			end
		end
	end,
	cursor_click = function(self, button, pressed)
		if button == "left" and pressed == "down" then
			setSearchFocus(true)
		end
	end,
}
table.insert(inventory_ui.player_background.children, inventory_ui.search_box)

inventory_ui.player_content = {
	selected = false,
	scroll_x = 0,
	scroll_y = 0,
	scroll_to = 0,
	scroll_tick = 0,
	x = 0,
	y = 0,
	width = inventory_ui.player_content_header.width - rounded_corners.window * 2,
	height = 0, -- se asigna en UpdateInventoryLayout
	children = {},
	render_target = false,
	render_target_need_update = false,
	draw = function(self, x, y)
		local previous_blend_mode = dxGetBlendMode()
		local render_target = self.render_target
		if not isElement(render_target) then
			dxSetBlendMode(previous_blend_mode)
			return
		end
		if not CRP_INV_CHROME then
			dxSetBlendMode("add")
			dxDrawImage(x, y, self.width, self.height, render_target)
		end
		dxSetBlendMode(previous_blend_mode)
		if not CRP_INV_CHROME then
			drawContentScrollIndicator(self, x, y, ui_progress)
		end
	end,
	render = function(self, parent_x, parent_y)
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		local render_target = self.render_target
		local scroll_x, scroll_y = self.scroll_x, getContentScrollY(self)
		if not isElement(render_target) then
			for _, child in ipairs(self.children) do
				if
					child.x + child.width + scroll_x >= 0
					and child.x + scroll_x <= self.width
					and child.y + child.height + scroll_y >= 0
					and child.y + scroll_y <= self.height
				then
					child:render(x + scroll_x, y + scroll_y)
				end
			end
			drawContentScrollIndicator(self, x, y, ui_progress)
			return
		end
		if self.render_target_need_update then
			self.render_target_need_update = false
			dxSetRenderTarget(render_target, true)
			local previous_blend_mode = dxGetBlendMode()
			dxSetBlendMode("modulate_add")
			for _, child in ipairs(self.children) do
				if
					child.x + child.width + scroll_x >= 0
					and child.x + scroll_x <= self.width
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
		local row_h = (self.children and self.children[1]) and (self.children[1].height + rounded_corners.window) or 50
		local scroll_y = min(
			0,
			max(self.scroll_y - direction * row_h, -(self.overflow_y or 0))
		)
		self.scroll_to = self.scroll_y
		self.scroll_y = scroll_y
		self.scroll_tick = getTickCount()
		self.render_target_need_update = true
	end,
}

inventory_ui.player_content.overflow_y = 0
inventory_ui.player_content.scroll_gutter = 0
inventory_ui.player_content.x = rounded_corners.window
table.insert(inventory_ui.player_background.children, inventory_ui.player_content)

inventory_ui.player_exchange_item = {
	visible = false, -- deshabilitado: usar doble clic derecho en slot para transferir
	x = 0,
	y = 0,
	width = inventory_ui.player_background.width,
	height = floor(screen_scale * 40),
	progress = 0,
	tick = 0,
	anim_tick = 0,
	anim_progress = 0,
	last_tick = 0,
	cursor_click = function(self, button, pressed)
		if button ~= "left" then
			return
		end
		if pressed == "down" then
			self.selected = true
			self.anim_tick = getTickCount()
		elseif pressed == "up" then
			if self.selected then
				self.selected = false
				self.anim_tick = getTickCount()
				if self.callback then
					self:callback()
				end
			end
		end
	end,
	cursor_enter = function(self)
		self.hovered = true
		self.anim_tick = getTickCount()
	end,
	cursor_leave = function(self)
		self.hovered = false
		self.anim_tick = getTickCount()
	end,
	callback = function(self)
		local selected = inventory_ui.player_content.selected
		if not selected then
			exports["crp_notify"]:AddError("Inventario", "Selecciona un item para moverlo")
			return
		end
		if self.last_tick and getTickCount() - self.last_tick < 1000 then
			exports["crp_notify"]:AddError("Inventario", "Espera un momento para mover otro item")
			return
		end
		self.last_tick = getTickCount()
		local slot = findRawPlayerSlot(selected.data)
		if IS_MALETERO then
			local idveh = getMaleteroVehicleId()
			if selected.data.item == 1 and tonumber(selected.data.value) == tonumber(idveh) then
				exports["crp_notify"]:AddError(
					"Inventario",
					"No puedes guardar la llave del vehículo en el maletero"
				)
				return
			end
			triggerServerEvent("items:giveToMaletero", localPlayer, slot, 1, getMaleteroVehicleId())
		elseif IS_DROP_OBJECT then
			refreshDropObject()
			if TARGET_DROP_OBJECT and isElement(TARGET_DROP_OBJECT) then
				triggerServerEvent("inventory->giveToDropObject", resourceRoot, TARGET_DROP_OBJECT, slot)
			end
		elseif IS_MOCHILA then
			triggerServerEvent("items:giveToMochila", localPlayer, slot)
			setTimer(UpdatePlayerItems, 100, 1)
			setTimer(UpdateMochilaItems, 100, 1)
		elseif IS_MUEBLE then
			local qty = (selected.data and selected.data.quantity) or 1
			transferWithQuantity(qty, "¿Cantidad a guardar en el armario?", function(amount)
				triggerServerEvent("items:giveToMueble", localPlayer, slot, amount)
				setTimer(UpdatePlayerItems, 100, 1)
				setTimer(UpdateMuebleItems, 100, 1)
			end)
		elseif TARGET_ELEMENT and (not IS_CACHEO or isAdminOnDuty()) then
			local qty = getTransferMaxQuantity(selected.data)
			transferWithQuantity(qty, "¿Cuánto pasas al jugador?", function(amount)
				triggerServerEvent("inventory->exchange_from_player", resourceRoot, slot, TARGET_ELEMENT, amount)
			end, selected.data)
		end
	end,
	draw = function(self, x, y)
		local current_tick = getTickCount()
		self.progress = interpolateBetween(
			self.visible and 0 or 1,
			0,
			0,
			self.visible and 1 or 0,
			0,
			0,
			min(1, (current_tick - self.tick) / 500),
			"Linear"
		)

		if self.selected then
			self.anim_progress = interpolateBetween(
				self.anim_progress,
				0,
				0,
				0.5,
				0,
				0,
				min(1, (current_tick - self.anim_tick) / 500),
				"Linear"
			)
		elseif self.hovered then
			self.anim_progress = interpolateBetween(
				self.anim_progress,
				0,
				0,
				0.75,
				0,
				0,
				min(1, (current_tick - self.anim_tick) / 500),
				"Linear"
			)
		else
			self.anim_progress = interpolateBetween(
				self.anim_progress,
				0,
				0,
				1,
				0,
				0,
				min(1, (current_tick - self.anim_tick) / 500),
				"Linear"
			)
		end

		local a = ui_progress * self.progress * self.anim_progress
		if not drawInvNine(textures.btn_secondary, x, y, self.width, self.height, BTN_BG_SLICE, a * (200 / 255)) then
			dxDrawRoundedRectangle(
				x,
				y,
				self.width,
				self.height,
				{ PALETTE_BG_PANEL, PALETTE_BG_PANEL, PALETTE_BG_PANEL, 200 * a },
				{
					rounded_corners.window / 2,
					rounded_corners.window / 2,
					rounded_corners.window / 2,
					rounded_corners.window / 2,
				}
			)
		end

		dxDrawText(
			"Mover item seleccionado >",
			x,
			y,
			x + self.width,
			y + self.height,
			tocolor(255, 255, 255, 255 * a),
			1,
			fonts.medium,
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

inventory_ui.player_exchange_item.y = 0
	-- No insertar player_exchange_item en children (botón removido)
table.insert(inventory_ui.player_background.children, inventory_ui.button_content)

inventory_ui.target_background = {
	visible = false,
	x = 0,  -- se asigna en UpdateInventoryLayout (a la derecha del botón)
	y = rounded_corners.window,
	width = PANEL_WIDTH - rounded_corners.window * 2,
	height = PANEL_HEIGHT - rounded_corners.window * 2,
	children = {},
	progress = 0,
	tick = 0,
	draw = function(self, x, y)
		local current_tick = getTickCount()
		self.progress = interpolateBetween(
			self.visible and 0 or 1,
			0,
			0,
			self.visible and 1 or 0,
			0,
			0,
			min(1, (current_tick - self.tick) / 500),
			"Linear"
		)

		drawInventoryPanelBg(x, y, self.width, self.height, ui_progress * self.progress)
	end,
	render = function(self, parent_x, parent_y)
		if not self.visible or self.width <= 0 or self.height <= 0 then return end
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		self:draw(x, y)
		for _, child in ipairs(self.children) do
			child:render(x, y)
		end
	end,
}
table.insert(inventory_ui.children, inventory_ui.target_background)

inventory_ui.target_content_header = {
	x = 0,
	y = 0,
	width = inventory_ui.target_background.width,
	height = inventory_ui.player_content_header.height,
	icon_size = floor(screen_scale * 25),
	children = {},
	draw = function(self, x, y)
		if CRP_INV_CHROME then
			return
		end
		local icon_offset = IS_TARGET_MOCHILA and 98 or 0
		dxDrawImage(
			x + rounded_corners.window + icon_offset,
			y + rounded_corners.window,
			self.icon_size,
			self.icon_size,
			textures.target_inventory,
			0,
			0,
			0,
			tocolor(
				settings.ui_color[1],
				settings.ui_color[2],
				settings.ui_color[3],
				255 * (ui_progress * inventory_ui.target_background.progress)
			)
		)

		dxDrawText(
			IS_TARGET_MOCHILA and ("MOCHILA DE " .. (TARGET_ELEMENT and isElement(TARGET_ELEMENT) and getPlayerName(TARGET_ELEMENT):gsub("_", " ") or "OBJETIVO")) or
			IS_COPIA and "LLAVES PARA COPIAR" or IS_MALETERO and "MALETERO" or IS_MOCHILA and "MOCHILA" or IS_MUEBLE and "ARMARIO" or (IS_DROP_OBJECT and TARGET_DROP_OBJECT and getElementData(TARGET_DROP_OBJECT, "crp_ia_npc:lootBox") and (getElementData(TARGET_DROP_OBJECT, "crp_ia_npc:lootLabel") or "CUERPO")) or IS_DROP_OBJECT and "OBJETOS EN EL SUELO" or "INVENTARIO",
			x + self.icon_size + rounded_corners.window * 2 + icon_offset,
			y + rounded_corners.window,
			x + self.width,
			y + self.height,
			tocolor(255, 255, 255, 255 * (ui_progress * inventory_ui.target_background.progress)),
			1,
			fonts.medium,
			"left",
			"top",
			true
		)

		local text_width = dxGetTextWidth(target_items_count .. " / " .. target_max_items, 1, fonts.medium)

		dxDrawText(
			target_items_count .. " / " .. target_max_items,
			x,
			y + rounded_corners.window,
			x + self.width - rounded_corners.window,
			y + self.height,
			tocolor(255, 255, 255, 255 * (ui_progress * inventory_ui.target_background.progress)),
			1,
			fonts.regular,
			"right",
			"top",
			true
		)

		local cap = tonumber(target_max_items) or 0
		local used = tonumber(target_items_count) or 0
		local fill = (cap > 0) and max(0, min(1, used / cap)) or 0
		local alpha = ui_progress * inventory_ui.target_background.progress
		drawInvProgressBar(x, y + self.height - stripe_thickness, self.width, stripe_thickness, fill, alpha)
	end,
	render = function(self, parent_x, parent_y)
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		for _, child in ipairs(self.children) do
			child:render(x, y)
		end
		self:draw(x, y)
	end,
}

inventory_ui.target_back_button = {
	x = rounded_corners.window,
	y = rounded_corners.window,
	width = 90,
	height = 26,
	visible = false,
	render = function(self, parent_x, parent_y)
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		self:draw(x, y)
	end,
	draw = function(self, x, y)
		if not IS_TARGET_MOCHILA then return end
		local alpha = ui_progress * inventory_ui.target_background.progress
		if not drawInvNine(textures.btn_back, x, y, self.width, self.height, 4, alpha) then
			dxDrawRoundedRectangle(x, y, self.width, self.height,
				{ PALETTE_BG_PANEL, PALETTE_BG_PANEL, PALETTE_BG_PANEL, floor(240 * alpha) },
				{ 4, 4, 4, 4 }, true)
		end
		dxDrawText("VOLVER", x, y, x + self.width, y + self.height,
			tocolor(255, 255, 255, floor(255 * alpha)), 1, fonts.medium, "center", "center", true)
	end,
	cursor_click = function(self, button, pressed)
		if button ~= "left" or pressed ~= "down" or not IS_TARGET_MOCHILA then return end
		IS_TARGET_MOCHILA = false
		TARGET_MOCHILA_ID = nil
		if TARGET_MAIN_ITEMS then
			UpdateTargetItems(TARGET_MAIN_ITEMS)
			TARGET_MAIN_ITEMS = nil
		end
		inventory_ui.target_content.render_target_need_update = true
	end,
	cursor_enter = function() setTooltip("Volver al inventario del objetivo") end,
	cursor_leave = function() setTooltip("") end,
}
table.insert(inventory_ui.target_content_header.children, inventory_ui.target_back_button)

table.insert(inventory_ui.target_background.children, inventory_ui.target_content_header)

inventory_ui.target_content_progress = {
	x = 0,
	y = 0,
	width = inventory_ui.target_content_header.width - rounded_corners.window * 2,
	height = padding,
	draw = function(self, x, y)
		if CRP_INV_CHROME then
			return
		end
		local progress = max(0, min(1, (target_items_count / target_max_items)))
		local alpha = ui_progress * inventory_ui.target_background.progress
		drawInvProgressBar(x, y, self.width, self.height, progress, alpha)
	end,
	render = function(self, parent_x, parent_y)
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		self:draw(x, y)
	end,
}

inventory_ui.target_content_progress.x, inventory_ui.target_content_progress.y =
	rounded_corners.window,
	inventory_ui.target_content_header.height - inventory_ui.target_content_progress.height - rounded_corners.window

inventory_ui.target_content = {
	selected = false,
	scroll_x = 0,
	scroll_y = 0,
	scroll_to = 0,
	scroll_tick = 0,
	x = 0,
	y = 0,
	width = inventory_ui.target_content_header.width - rounded_corners.window * 2,
	height = 0, -- se asigna en UpdateInventoryLayout
	children = {},
	render_target = false,
	render_target_need_update = false,
	draw = function(self, x, y)
		local previous_blend_mode = dxGetBlendMode()
		local render_target = self.render_target
		local alpha = ui_progress * inventory_ui.target_background.progress
		if not isElement(render_target) then
			dxSetBlendMode(previous_blend_mode)
			return
		end
		if not CRP_INV_CHROME then
			dxSetBlendMode("add")
			dxDrawImage(x, y, self.width, self.height, render_target)
		end
		dxSetBlendMode(previous_blend_mode)
		if not CRP_INV_CHROME then
			drawContentScrollIndicator(self, x, y, alpha)
		end
	end,
	render = function(self, parent_x, parent_y)
		local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
		local render_target = self.render_target
		local scroll_x, scroll_y = self.scroll_x, getContentScrollY(self)
		local alpha = ui_progress * inventory_ui.target_background.progress
		if not isElement(render_target) then
			for _, child in ipairs(self.children) do
				if
					child.x + child.width + scroll_x >= 0
					and child.x + scroll_x <= self.width
					and child.y + child.height + scroll_y >= 0
					and child.y + scroll_y <= self.height
				then
					child:render(x + scroll_x, y + scroll_y)
				end
			end
			drawContentScrollIndicator(self, x, y, alpha)
			return
		end
		if self.render_target_need_update then
			self.render_target_need_update = false
			dxSetRenderTarget(render_target, true)
			local previous_blend_mode = dxGetBlendMode()
			dxSetBlendMode("modulate_add")
			for _, child in ipairs(self.children) do
				if
					child.x + child.width + scroll_x >= 0
					and child.x + scroll_x <= self.width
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
		local row_h = (self.children and self.children[1]) and (self.children[1].height + rounded_corners.window) or 50
		local scroll_y = min(
			0,
			max(self.scroll_y - direction * row_h, -(self.overflow_y or 0))
		)
		self.scroll_to = self.scroll_y
		self.scroll_y = scroll_y
		self.scroll_tick = getTickCount()
		self.render_target_need_update = true
	end,
}

inventory_ui.target_content.overflow_y = 0
inventory_ui.target_content.scroll_gutter = 0
inventory_ui.target_content.x = rounded_corners.window
table.insert(inventory_ui.target_background.children, inventory_ui.target_content)

inventory_ui.target_exchange_item = {
	visible = false,
	x = 0,
	y = 0,
	width = inventory_ui.target_background.width,
	height = floor(screen_scale * 40),
	progress = 0,
	tick = 0,
	anim_tick = 0,
	anim_progress = 0,
	last_tick = 0,
	cursor_click = function(self, button, pressed)
		if button ~= "left" then
			return
		end
		if pressed == "down" then
			self.selected = true
			self.anim_tick = getTickCount()
		elseif pressed == "up" then
			if self.selected then
				self.selected = false
				self.anim_tick = getTickCount()
				if self.callback then
					self:callback()
				end
			end
		end
	end,
	cursor_enter = function(self)
		self.hovered = true
		self.anim_tick = getTickCount()
	end,
	cursor_leave = function(self)
		self.hovered = false
		self.anim_tick = getTickCount()
	end,
	callback = function(self)
		local selected = inventory_ui.target_content.selected
		if not selected then
			exports["crp_notify"]:AddError("Inventario", "Selecciona un item para moverlo")
			return
		end
		if self.last_tick and getTickCount() - self.last_tick < 1000 then
			exports["crp_notify"]:AddError("Inventario", "Espera un momento para mover otro item")
			return
		end
		self.last_tick = getTickCount()
		local function findRawTargetSlot(data)
			if not data then return false end
			local itemId = data.item
			local valueNorm = normalizeValueByItem(itemId, data.value)
			for i = #target_raw_items, 1, -1 do
				local it = target_raw_items[i]
				if it and it.item == itemId then
					local itValue = normalizeValueByItem(it.item, it.value)
					if itValue == valueNorm then
						return i
					end
				end
			end
			return false
		end
		local slot = findRawTargetSlot(selected.data)
		local quantity = (selected.data and selected.data.quantity) or countMatchingTargetItems(selected.data)
		if IS_MALETERO then
			local rowIndex = getTargetRowIndex(selected.data)
			if not rowIndex then
				exports["crp_notify"]:AddError("Inventario", "No se pudo identificar el item del maletero")
				return
			end
			transferWithQuantity(quantity, "¿Cantidad a sacar del maletero?", function(amount)
				triggerServerEvent("items:getFromMaletero", localPlayer, rowIndex, amount, getMaleteroVehicleId())
			end, selected.data)
		elseif IS_DROP_OBJECT and selected.data.index then
			refreshDropObject()
			if TARGET_DROP_OBJECT and isElement(TARGET_DROP_OBJECT) then
				transferWithQuantity(quantity, "¿Cantidad a sacar de la caja?", function(amount)
					triggerServerEvent("inventory->getFromDropObject", resourceRoot, TARGET_DROP_OBJECT, selected.data.index, amount)
				end)
			end
		elseif IS_MOCHILA then
			transferWithQuantity(quantity, "¿Cantidad a sacar de la mochila?", function(amount)
				triggerServerEvent("items:getFromMochila", localPlayer, selected.data.index, amount)
				setTimer(UpdatePlayerItems, 100, 1)
				setTimer(UpdateMochilaItems, 100, 1)
			end)
		elseif IS_MUEBLE and selected.data.index then
			transferWithQuantity(quantity, "¿Cantidad a sacar del armario?", function(amount)
				triggerServerEvent("items:getFromMueble", localPlayer, selected.data.index, amount)
				setTimer(UpdatePlayerItems, 100, 1)
				setTimer(UpdateMuebleItems, 100, 1)
			end)
		elseif TARGET_ELEMENT and (not IS_CACHEO or isAdminOnDuty()) and slot then
			transferWithQuantity(quantity, "¿Cantidad a tomar del jugador?", function(amount)
				triggerServerEvent("inventory->exchange_from_target", resourceRoot, slot, TARGET_ELEMENT, amount)
			end)
		end
	end,
	draw = function(self, x, y)
		local current_tick = getTickCount()
		self.progress = interpolateBetween(
			self.visible and 0 or 1,
			0,
			0,
			self.visible and 1 or 0,
			0,
			0,
			min(1, (current_tick - self.tick) / 500),
			"Linear"
		)

		if self.selected then
			self.anim_progress = interpolateBetween(
				self.anim_progress,
				0,
				0,
				0.5,
				0,
				0,
				min(1, (current_tick - self.anim_tick) / 500),
				"Linear"
			)
		elseif self.hovered then
			self.anim_progress = interpolateBetween(
				self.anim_progress,
				0,
				0,
				0.75,
				0,
				0,
				min(1, (current_tick - self.anim_tick) / 500),
				"Linear"
			)
		else
			self.anim_progress = interpolateBetween(
				self.anim_progress,
				0,
				0,
				1,
				0,
				0,
				min(1, (current_tick - self.anim_tick) / 500),
				"Linear"
			)
		end

		local a = ui_progress * self.progress * self.anim_progress
		if not drawInvNine(textures.btn_secondary, x, y, self.width, self.height, BTN_BG_SLICE, a * (200 / 255)) then
			dxDrawRoundedRectangle(
				x,
				y,
				self.width,
				self.height,
				{ PALETTE_BG_PANEL, PALETTE_BG_PANEL, PALETTE_BG_PANEL, 200 * a },
				{
					rounded_corners.window / 2,
					rounded_corners.window / 2,
					rounded_corners.window / 2,
					rounded_corners.window / 2,
				}
			)
		end

		dxDrawText(
			"< Mover item seleccionado",
			x,
			y,
			x + self.width,
			y + self.height,
			tocolor(255, 255, 255, 255 * a),
			1,
			fonts.medium,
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

inventory_ui.target_exchange_item.y = 0
	-- No insertar target_exchange_item en children (botón removido)

-- Layout: center (lado a lado) | vertical_right (apilados bajo HUD a la derecha)
function UpdateInventoryLayout()
	local margin = rounded_corners.window
	local target_visible = inventory_ui.target_background.visible
	local mode = getUiLayoutMode()
	local content_margin = margin
	local exchange_h = 0
	local btn_h = inventory_ui.button_content.height

	if mode == "vertical_right" then
		local topY, hudX, hudW = getHudProBottomY()
		local marginRight = scaleLayoutPx(settings.ui_layout_margin_right, 12)
		local marginBottom = scaleLayoutPx(settings.ui_layout_margin_bottom, 10)
		local gapPanels = scaleLayoutPx(settings.ui_layout_gap_panels, 8)
		local availH = max(160, screen_height - topY - marginBottom)

		local baseW = scaleLayoutPx(settings.ui_layout_width, 400)
		PANEL_WIDTH = min(baseW, floor(screen_width * 0.34), max(200, screen_width - marginRight - 8))

		-- Misma altura de panel con o sin target (no estirar el inventario solo hasta abajo)
		PANEL_GAP = gapPanels
		PANEL_HEIGHT = max(140, floor((availH - gapPanels) / 2))
		inventory_ui.width = PANEL_WIDTH
		if target_visible then
			inventory_ui.height = PANEL_HEIGHT * 2 + PANEL_GAP
		else
			inventory_ui.height = PANEL_HEIGHT
		end

		-- Alineado al borde derecho del HUD / pantalla
		if hudX and hudW and inventory_ui.width < hudW then
			inventory_ui.x = floor(hudX + hudW - inventory_ui.width)
		else
			inventory_ui.x = screen_width - marginRight - inventory_ui.width
		end
		inventory_ui.y = topY

		-- Panel personal (arriba)
		inventory_ui.player_background.x = 0
		inventory_ui.player_background.y = 0
		inventory_ui.player_background.width = PANEL_WIDTH
		inventory_ui.player_background.height = PANEL_HEIGHT

		inventory_ui.button_content.x = content_margin
		inventory_ui.button_content.y = PANEL_HEIGHT - btn_h - content_margin
		inventory_ui.button_content.width = max(1, PANEL_WIDTH - content_margin * 2)

		applyPanelInnerLayout(
			inventory_ui.player_background,
			inventory_ui.player_content_header,
			inventory_ui.player_content,
			inventory_ui.search_box,
			{ margin = content_margin, btn_h = btn_h, exchange_h = exchange_h }
		)
		inventory_ui.player_content_progress.width = max(1, inventory_ui.player_content_header.width - rounded_corners.window * 2)

		if target_visible then
			inventory_ui.target_background.x = 0
			inventory_ui.target_background.y = PANEL_HEIGHT + PANEL_GAP
			inventory_ui.target_background.width = PANEL_WIDTH
			inventory_ui.target_background.height = PANEL_HEIGHT
			inventory_ui.target_content_header.width = PANEL_WIDTH
			applyPanelInnerLayout(
				inventory_ui.target_background,
				inventory_ui.target_content_header,
				inventory_ui.target_content,
				nil,
				{ margin = content_margin, btn_h = 0, exchange_h = exchange_h }
			)
			inventory_ui.target_content_progress.width = max(1, inventory_ui.target_content_header.width - rounded_corners.window * 2)
			recreateContentRenderTarget(inventory_ui.target_content)
		else
			inventory_ui.target_background.x = 0
			inventory_ui.target_background.y = 0
			inventory_ui.target_background.width = 0
			inventory_ui.target_background.height = 0
			inventory_ui.target_content.height = 0
		end
	else
		-- Modo clásico: centrado / lado a lado
		PANEL_WIDTH = min(floor(screen_scale * 515), floor(screen_width * 0.44))
		PANEL_HEIGHT = min(floor(screen_scale * 570), floor(screen_height * 0.78))
		PANEL_GAP = floor(screen_scale * 18)

		inventory_ui.width = PANEL_WIDTH
		inventory_ui.height = PANEL_HEIGHT
		if target_visible then
			inventory_ui.width = PANEL_WIDTH + PANEL_GAP + PANEL_WIDTH
		end

		inventory_ui.x = floor((screen_width - inventory_ui.width) / 2)
		inventory_ui.y = floor((screen_height - inventory_ui.height) / 2)

		inventory_ui.player_background.x = margin
		inventory_ui.player_background.y = margin
		inventory_ui.player_background.width = PANEL_WIDTH - margin * 2
		inventory_ui.player_background.height = PANEL_HEIGHT - margin * 2

		inventory_ui.button_content.x = content_margin
		inventory_ui.button_content.y = inventory_ui.player_background.height - btn_h - content_margin
		inventory_ui.button_content.width = max(1, inventory_ui.player_background.width - content_margin * 2)

		applyPanelInnerLayout(
			inventory_ui.player_background,
			inventory_ui.player_content_header,
			inventory_ui.player_content,
			inventory_ui.search_box,
			{ margin = content_margin, btn_h = btn_h, exchange_h = exchange_h }
		)
		inventory_ui.player_content_progress.width = max(1, inventory_ui.player_content_header.width - rounded_corners.window * 2)

		if target_visible then
			inventory_ui.target_background.x = PANEL_WIDTH + PANEL_GAP
			inventory_ui.target_background.y = margin
			inventory_ui.target_background.width = PANEL_WIDTH - margin * 2
			inventory_ui.target_background.height = PANEL_HEIGHT - margin * 2
			inventory_ui.target_content_header.width = inventory_ui.target_background.width
			applyPanelInnerLayout(
				inventory_ui.target_background,
				inventory_ui.target_content_header,
				inventory_ui.target_content,
				nil,
				{ margin = content_margin, btn_h = 0, exchange_h = exchange_h }
			)
			inventory_ui.target_content_progress.width = max(1, inventory_ui.target_content_header.width - rounded_corners.window * 2)
			recreateContentRenderTarget(inventory_ui.target_content)
		else
			inventory_ui.target_background.x = 0
			inventory_ui.target_background.width = 0
			inventory_ui.target_background.height = 0
			inventory_ui.target_content.height = 0
		end
	end

	recreateContentRenderTarget(inventory_ui.player_content)
end

-- Llamar al cargar y cuando cambia la visibilidad del target
UpdateInventoryLayout()

local function PlayerItemsGridlist(columns, separation, tbl, scroll_gutter)
	scroll_gutter = scroll_gutter or 0
	inventory_ui.player_content.scroll_gutter = scroll_gutter
	inventory_ui.player_content.children = {}
	local grid_width = max(1, inventory_ui.player_content.width - scroll_gutter)
	local item_width = (grid_width - separation * (columns - 1)) / columns
	local item_height = item_width
	for i, items in ipairs(tbl) do
		local cachedImage = resolveSlotImage(items)
		local item = {
			x = (i - 1) % columns * (item_width + separation),
			y = floor((i - 1) / columns) * (item_height + separation),
			width = item_width,
			height = item_height,
			gridIndex = i,
			visualIndex = items.visualIndex,
			parent = inventory_ui.player_content,
			icon_size = floor((item_width - SLOT_PADDING * 2) * SLOT_ICON_RATIO),
			progress = 0,
			tick = 0,
			data = items,
			image = cachedImage,
			last_click_tick = 0,
			last_right_click_tick = 0,
			cursor_click = function(self, button, pressed)
				if pressed ~= "down" then return end
				if self.data and self.data.disabled then
					if exports["crp_notify"] then
						exports["crp_notify"]:AddError("Inventario", "Estos slots son de VIP 1.")
					end
					return
				end
				if self.data and self.data.wearToken then
					if button == "left" and pressed == "down" then
						local now = getTickCount()
						if self.last_click_tick ~= 0 and (now - self.last_click_tick) < 450 then
							drag_state.will_start = nil
							drag_state.active = false
							drag_state.data = nil
							drag_state.source = nil
							triggerServerEvent("crp_inventory:wearEquip", localPlayer, self.data.uid or self.data.slotId)
						end
						self.last_click_tick = now
					end
					inventory_ui.player_content.render_target_need_update = true
					return
				end
				-- Clic en categoría de llaves: expandir/colapsar
				if self.data and self.data.type == "category" then
					if button == "left" then
						keys_expanded[self.data.key] = not keys_expanded[self.data.key]
						inventory_ui.player_content.selected = false
						UpdatePlayerItems()
					end
					inventory_ui.player_content.render_target_need_update = true
					return
				end
				if button == "right" then
					if self.data and self.data.empty then return end
					if cashSlot.is(self.data) then
						if IS_MALETERO or IS_MOCHILA or IS_MUEBLE or IS_DROP_OBJECT then
							if exports["crp_notify"] then
								exports["crp_notify"]:AddError("Inventario", "El efectivo solo se entrega en mano.")
							end
						elseif TARGET_ELEMENT and not IS_CACHEO then
							cashSlot.askGive(TARGET_ELEMENT, self.data.value)
						else
							local near = getClosestNearbyPlayer(GIVE_TO_PLAYER_RANGE)
							if near then
								cashSlot.askGive(near, self.data.value)
							elseif exports["crp_notify"] then
								exports["crp_notify"]:AddError("Inventario", "No hay nadie cerca para entregarle el efectivo.")
							end
						end
						inventory_ui.player_content.render_target_need_update = true
						return
					end
					local now = getTickCount()
					if self.last_right_click_tick ~= 0 and (now - self.last_right_click_tick) < 400 then
						local slot = findRawPlayerSlot(self.data)
						if slot then
							local quantity = self.data.quantity or 1
							if IS_MALETERO then
								if self.data.item == 1 and tonumber(self.data.value) == tonumber(getMaleteroVehicleId()) then
									exports["crp_notify"]:AddError("Inventario", "No puedes guardar la llave del vehículo en el maletero")
								else
									transferWithQuantity(quantity, "¿Cantidad a guardar en el maletero?", function(amount)
										triggerServerEvent("items:giveToMaletero", localPlayer, slot, amount, getMaleteroVehicleId())
									end)
								end
							elseif IS_DROP_OBJECT then
								refreshDropObject()
								if TARGET_DROP_OBJECT and isElement(TARGET_DROP_OBJECT) then
									transferWithQuantity(quantity, "¿Cantidad a guardar en la caja?", function(amount)
										triggerServerEvent("inventory->giveToDropObject", resourceRoot, TARGET_DROP_OBJECT, slot, amount)
									end)
								end
							elseif IS_MOCHILA then
								transferWithQuantity(quantity, "¿Cantidad a guardar en la mochila?", function(amount)
									triggerServerEvent("items:giveToMochila", localPlayer, slot, amount)
									setTimer(UpdatePlayerItems, 100, 1)
									setTimer(UpdateMochilaItems, 100, 1)
								end)
							elseif IS_MUEBLE then
								transferWithQuantity(quantity, "¿Cantidad a guardar en el armario?", function(amount)
									triggerServerEvent("items:giveToMueble", localPlayer, slot, amount)
									setTimer(UpdatePlayerItems, 100, 1)
									setTimer(UpdateMuebleItems, 100, 1)
								end)
							elseif TARGET_ELEMENT and (not IS_CACHEO or isAdminOnDuty()) then
								transferWithQuantity(quantity, "¿Cuánto dinero sucio pasas?", function(amount)
									triggerServerEvent("inventory->exchange_from_player", resourceRoot, slot, TARGET_ELEMENT, amount)
								end, self.data)
							end
						end
					end
					self.last_right_click_tick = now
					inventory_ui.player_content.render_target_need_update = true
					return
				end
				if button ~= "left" then return end
				if pressed == "down" then
					if self.data and self.data.empty then return end
					if inventory_ui.button_content.selected then
						inventory_ui.button_content.selected.tick = getTickCount()
						inventory_ui.button_content.selected = false
					end
					local previous_selected = inventory_ui.player_content.selected
					inventory_ui.player_content.selected = self
					inventory_ui.player_content.selected.tick = getTickCount()
					if previous_selected and previous_selected ~= self then
						previous_selected.tick = getTickCount()
					end
					-- Log de depuración: qué item se está clicando
					if self.data then
						local ok, err = pcall(function()
							local itemId = tostring(self.data.item or "nil")
							local displayName = getItemDisplayName(self.data)
							local signature = buildItemSignature(self.data)
							outputDebugString(string.format("[mrp_inventory] Click en item: id=%s, nombre=%s, sig=%s", itemId, tostring(displayName), signature))
						end)
						if not ok then
							outputDebugString("[mrp_inventory] Error logeando click de item: " .. tostring(err))
						end
					end
					-- Mochila y resto: doble clic para usar (un clic solo selecciona, permite arrastrar)
					local now = getTickCount()
					local isDoubleClick = self.last_click_tick ~= 0 and (now - self.last_click_tick) < 450
					local useNow = isDoubleClick
					if useNow and cashSlot.is(self.data) then
						drag_state.will_start = nil
						drag_state.active = false
						drag_state.data = nil
						drag_state.source = nil
						if TARGET_ELEMENT and not IS_CACHEO and not IS_MALETERO and not IS_MOCHILA and not IS_MUEBLE and not IS_DROP_OBJECT then
							cashSlot.askGive(TARGET_ELEMENT, self.data.value)
						else
							local near = getClosestNearbyPlayer(GIVE_TO_PLAYER_RANGE)
							if near then
								cashSlot.askGive(near, self.data.value)
							end
						end
					elseif useNow then
						local slot = findRawPlayerSlot(self.data)
						if slot then
							drag_state.will_start = nil
							drag_state.active = false
							drag_state.data = nil
							drag_state.source = nil
							if isDineroSucioItem(self.data.item) then
								outputChatBox("Dinero sucio: $" .. invFormatMoneyAmount(self.data.value), 200, 255, 200)
							else
								if self.data.item == 12 and ui_visible then
									ToggleUI(false)
								end
								usePlayerInventorySlot(slot, self.data)
							end
						end
					end
					self.last_click_tick = now
				end
				inventory_ui.player_content.render_target_need_update = true
			end,
			cursor_enter = function(self)
				self.hovered = true
				self.tick = getTickCount()
				inventory_ui.player_content.render_target_need_update = true
				if self.data and self.data.disabled then
					setTooltip("VIP 1")
				elseif self.data and not self.data.empty and self.data.type ~= "category" then
					setTooltip(getItemDisplayName(self.data))
				end
			end,
			cursor_leave = function(self)
				self.hovered = false
				self.tick = getTickCount()
				inventory_ui.player_content.render_target_need_update = true
				setTooltip("")
			end,
			draw = function(self, x, y)
				local items = self.data
				local alpha = 1
				local isEmpty = items and items.empty
				-- Fila de categoría de llaves: texto corto + total en esquina
				if items and items.type == "category" then
					local slotState = self.hovered and "hover" or "normal"
					drawInventorySlotBg(x, y, self.width, self.height, alpha, slotState)
					dxDrawText(items.label or "", x + SLOT_PADDING, y, x + self.width - SLOT_PADDING - 24, y + self.height,
						tocolor(255, 255, 255, floor(255 * alpha)), 0.85, fonts.regular, "left", "center", true)
					-- Total en esquina (como badge de cantidad)
					local count = items.count or 0
					if count > 0 then
						local qw = dxGetTextWidth(tostring(count), 1, fonts.regular)
						local qh = fonts_height.regular
						local qx, qy = x + self.width - qw - SLOT_PADDING, y + self.height - qh - SLOT_PADDING
						drawInvBadgeBg(qx - 2, qy, qw + 4, qh, alpha)
						dxDrawText(tostring(count), qx, qy, qx + qw, qy + qh,
							tocolor(255, 255, 255, floor(255 * alpha)), 1, fonts.regular, "left", "top", true)
					end
					return
				end

				if items and items.wearToken then
					local slotState = "normal"
					if inventory_ui.player_content.selected == self then
						slotState = "selected"
					elseif self.hovered then
						slotState = "hover"
					end
					drawInventorySlotBg(x, y, self.width, self.height, alpha, slotState)
					local tex = CRPInvWearIcon and CRPInvWearIcon(items.icon)
					if isElement(tex) then
						dxDrawImage(x + (self.width - self.icon_size) / 2, y + self.height * 0.12,
							self.icon_size, self.icon_size, tex, 0, 0, 0, tocolor(255, 255, 255, floor(255 * alpha)))
					end
					dxDrawText(items.name or items.label or "", x + 2, y + self.height * 0.58, x + self.width - 2, y + self.height - 2,
						tocolor(244, 241, 236, floor(255 * alpha)), 0.62, fonts.regular, "center", "center", true, true)
					return
				end

				if items and items.disabled then
					drawInventorySlotBg(x, y, self.width, self.height, 0.38, "normal")
					local lockSize = floor(self.width * 0.28)
					local lockX = x + (self.width - lockSize) / 2
					local lockY = y + self.height * 0.22
					if isElement(CRP_INV_LOCK) then
						dxDrawImage(lockX, lockY, lockSize, lockSize, CRP_INV_LOCK, 0, 0, 0, tocolor(255, 255, 255, 150))
					end
					dxDrawText("VIP", x, y + self.height * 0.58, x + self.width, y + self.height - 4, tocolor(155, 152, 148, 180), 0.85, fonts.regular, "center", "center", true)
					return
				end

				local slotState = "normal"
				if inventory_ui.player_content.selected == self then
					slotState = "selected"
				elseif self.hovered then
					slotState = "hover"
				end
				drawInventorySlotBg(x, y, self.width, self.height, alpha, slotState)

				local isKey = items and (items.item == 1 or items.item == 2)
				if not isEmpty then
					local image = self.image
					if inventoryItemImageDrawable(image) then
						local imgY = y + math.max(4, floor(self.height * (isKey and 0.1 or 0.06)))
						dxDrawImage(x + (self.width - self.icon_size) / 2, imgY,
							self.icon_size, self.icon_size, image, 0, 0, 0, tocolor(255, 255, 255, floor(255 * alpha)))
					end
				end

				local quantity = (items and not items.empty and items.quantity) or 0
				if not isEmpty and cashSlot.is(items) then
					drawSlotMoneyBadge(x, y, self.width, self.height, items.value, alpha)
				elseif not isEmpty and isDineroSucioItem(items.item) then
					drawSlotMoneyBadge(x, y, self.width, self.height, items.value, alpha)
				elseif not isEmpty and items and items.type ~= "category" and not isKey then
					drawSlotUndBadge(x, y, self.width, self.height, math.max(1, quantity), alpha)
				end
				if not isEmpty and isKey and items.value then
					drawKeyIdLabel(x, y, self.width, self.height, items.value, alpha)
				end
			end,
			render = function(self, parent_x, parent_y)
				local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
				self:draw(x, y)
			end,
			cursor_scroll = function(self, direction)
				if self.parent then self.parent:cursor_scroll(direction) end
			end,
		}
		table.insert(inventory_ui.player_content.children, item)
	end
	local overflow = max(0, (ceil(#tbl / columns) * (item_height + separation)) - (inventory_ui.player_content.height + separation))
	inventory_ui.player_content.overflow_y = overflow
	return overflow
end

-- Armas (29), cargadores, materiales de cultivo y tijeras se agrupan por tipo con cantidad

ITEMS_AGRUPABLES = { 
	[3] = true,
	[4] = true,
	[10] = true,
	[18] = true,
	[19] = true,
	[20] = true,
	[21] = true,
	[22] = true,
	[29] = true, 
	[43] = true, 
	[40] = true, 
	[59] = true, 
	[62] = true, 
	[74] = true, 
	[75] = true,
	[82] = true,
	[86] = true,
	[87] = true,
	[117] = true,
	[119] = true,
	[127] = true,
	[155] = true,
	[157] = true,
	[169] = true,
	[179] = true,
	[180] = true,
	[183] = true,
	[184] = true,
	[185] = true,
	[186] = true,
	[187] = true,
	[188] = true,
	[44] = true,
	[201] = true,
	[202] = true,
	[203] = true,
	[204] = true,
	[207] = true,
}

local KEY_CATEGORY_LABELS = {
	[1] = { collapsed = "Vehiculos", expanded = "Vehículos" },
	[2] = { collapsed = "Casas", expanded = "Casas" },
}

local function countPhysicalNormalSlots(items)
	local total = 0
	if type(items) ~= "table" then
		return 0
	end
	for _, it in ipairs(items) do
		local itemId = tonumber(it and it.item)
		if itemId and itemId ~= 1 and itemId ~= 2 then
			total = total + math.max(1, tonumber(it.quantity) or 1)
		end
	end
	return total
end

function UpdatePlayerItems()
	local items = exports["items"]:get(localPlayer) or {}
	local items_table = {}
	local physical_normal_count = countPhysicalNormalSlots(items)
	local filter = (inventory_ui.input and inventory_ui.input.text or ""):lower()
	for slot, value in ipairs(items) do
		if ITEMS_AGRUPABLES[value.item] and type(value.value) ~= "number" then
			value.value = tonumber(value.value) or value.value
		end
		local itemName
		if value and value.item == 27 then
			itemName = exports["muebles"]:getNombreMueble(value.value)
		else
			itemName = (value.name and tostring(value.name) ~= "" and value.name) or exports["items"]:getName(value.item)
		end
		if value and (value.item == 1 or value.item == 2) and value.value then
			itemName = (itemName or "") .. " " .. tostring(value.value)
		end
		local pass = filter == "" or (tostring(itemName or ""):lower():find(filter, 1, true) ~= nil)
		if pass then
			local qty = tonumber(value.quantity) or 1
			if ITEMS_AGRUPABLES[value.item] then
				local valNorm = normalizeValueByItem(value.item, value.value)
				local found
				for i = 1, #items_table do
					local it = items_table[i]
					if it.item == value.item and normalizeValueByItem(it.item, it.value) == valNorm then
						found = i
						break
					end
				end
				if found then
					items_table[found].quantity = items_table[found].quantity + qty
				else
					local v = { item = value.item, value = value.value, name = value.name, value2 = value.value2 }
					v.quantity = qty
					table.insert(items_table, v)
				end
			else
				local v = { item = value.item, value = value.value, name = value.name, value2 = value.value2 }
				v.slot = slot
				v.quantity = qty
				table.insert(items_table, v)
			end
		end
	end
	player_items = items_table
	player_max_items = getPlayerItemCap()
	local slotEntries = 0
	for _, it in ipairs(items) do
		local itemId = tonumber(it and it.item)
		if itemId and itemId ~= 1 and itemId ~= 2 then
			slotEntries = slotEntries + 1
		end
	end
	player_items_count = slotEntries
	if InvHotbarInvalidateQty then
		InvHotbarInvalidateQty()
	end
	if InvHotbarPruneMissing then
		InvHotbarPruneMissing()
	end
	scheduleSilentMergeDineroSucio()

	-- Agrupar llaves por categoría: construir display_table con filas de categoría
	local keys_by_type = { [1] = {}, [2] = {} }
	local other_items = {}
	for _, v in ipairs(items_table) do
		if v.item == 1 then
			table.insert(keys_by_type[1], v)
		elseif v.item == 2 then
			table.insert(keys_by_type[2], v)
		else
			table.insert(other_items, v)
		end
	end
	local cashNow = getPlayerMoney(localPlayer) or 0
	if cashNow > 0 and (filter == "" or ("efectivo"):find(filter, 1, true)) then
		table.insert(other_items, 1, cashSlot.make(cashNow, false))
	end
	local display_table = {}
	local showingKeys = keyView == 1 or keyView == 2
	if showingKeys then
		local list = keys_by_type[keyView]
		for _, it in ipairs(list) do
			table.insert(display_table, it)
		end
		local cols = GRID_COLUMNS
		if #display_table == 0 then
			for _ = 1, cols do
				display_table[#display_table + 1] = { empty = true }
			end
		else
			while #display_table % cols ~= 0 do
				display_table[#display_table + 1] = { empty = true }
			end
		end
	else
		local grid = arrangeItemsOnGrid(other_items)
		scheduleSaveVisualGrid()
		local activeSlots = getPlayerActiveSlots()
		for i = 1, #grid do
			local cell = grid[i]
			local index = cell.visualIndex or i
			if cell.empty and index > activeSlots then
				cell.disabled = true
				cell.visualIndex = index
			end
			table.insert(display_table, cell)
		end
		local rawWardrobe = getElementData(localPlayer, "crp_inv_wardrobe")
		if type(rawWardrobe) == "string" then
			rawWardrobe = fromJSON(rawWardrobe)
		end
		if type(rawWardrobe) == "table" then
			for _ = 1, 3 do
				if type(rawWardrobe[1]) == "table" and not rawWardrobe[1].id and not rawWardrobe.piernas and not rawWardrobe.cabeza and not rawWardrobe.torso then
					rawWardrobe = rawWardrobe[1]
				else
					break
				end
			end
			local wearInfo = {
				cabeza = { icon = "hat", label = "CABEZA" },
				rostro = { icon = "head", label = "ROSTRO" },
				torso = { icon = "shirt", label = "TORSO" },
				piernas = { icon = "pants", label = "PIERNAS" },
				pies = { icon = "shoes", label = "PIES" },
				joya = { icon = "gem", label = "JOYA" },
				gafas = { icon = "glasses", label = "GAFAS" },
				corbata = { icon = "tie", label = "CORBATA" },
				reloj = { icon = "watch", label = "RELOJ" },
				anillo = { icon = "ring", label = "ANILLO" },
			}
			local entries = {}
			local listed = 0
			for i = 1, #rawWardrobe do
				local entry = rawWardrobe[i]
				if type(entry) == "table" and type(entry.id) == "string" and wearInfo[entry.id] and entry.held ~= true and entry.held ~= 1 then
					entries[#entries + 1] = entry
					listed = listed + 1
				end
			end
			if listed == 0 then
				for key, entry in pairs(rawWardrobe) do
					if type(key) == "string" and type(entry) == "table" and wearInfo[key] then
						entry.id = key
						entries[#entries + 1] = entry
					end
				end
			end
			local function wearPieceName(entry, fallback)
				local key = tostring(entry.key or "")
				if key ~= "" then
					local res = getResourceFromName("crp_accesorios")
					if res and getResourceState(res) == "running" then
						local ok, label = pcall(function()
							return exports.crp_accesorios:getVariantLabel(key)
						end)
						if ok and label and tostring(label) ~= "" and label ~= false then
							return tostring(label)
						end
					end
				end
				local model = tostring(entry.model or "")
				if model ~= "" and model ~= "0" then
					local res = getResourceFromName("crp_mesh_shop")
					if res and getResourceState(res) == "running" then
						local ok, label = pcall(function()
							return exports.crp_mesh_shop:getClothingLabel(model, entry.tex)
						end)
						if ok and label and tostring(label) ~= "" and label ~= false then
							return tostring(label)
						end
					end
					local pretty = model:gsub("[%.%_]", " ")
					local tex = tonumber(entry.tex) or 0
					if tex > 1 then
						pretty = pretty .. " " .. tostring(tex)
					end
					return pretty
				end
				return fallback
			end
			local tokens = {}
			for i = 1, #entries do
				local entry = entries[i]
				local info = wearInfo[entry.id]
				local pieceName = wearPieceName(entry, info.label)
				tokens[#tokens + 1] = {
					wearToken = true,
					slotId = entry.id,
					uid = tostring(entry.uid or entry.id),
					icon = info.icon,
					label = pieceName,
					name = pieceName,
				}
			end
			local nextToken = 1
			for i = 1, #display_table do
				local token = tokens[nextToken]
				local cell = display_table[i]
				if not token then
					break
				end
				if cell and cell.empty and not cell.disabled then
					token.visualIndex = cell.visualIndex or i
					display_table[i] = token
					nextToken = nextToken + 1
				end
			end
			while tokens[nextToken] do
				table.insert(display_table, 1, tokens[nextToken])
				nextToken = nextToken + 1
			end
		end
	end

	local sep = CRP_INV_CELL_GAP or rounded_corners.window
	if CRP_INV_CHROME then
		PlayerItemsGridlist(GRID_COLUMNS, sep, display_table, 0)
	else
		local overflow = PlayerItemsGridlist(GRID_COLUMNS, sep, display_table, 0)
		if overflow > 1 then
			PlayerItemsGridlist(GRID_COLUMNS, sep, display_table, getScrollGutterWidth())
		else
			inventory_ui.player_content.scroll_gutter = 0
		end
	end
	if showingKeys then
		local listed = #keys_by_type[keyView]
		CRP_INV_PLAYER_COUNT = listed
		CRP_INV_PLAYER_MAX = listed
	else
		CRP_INV_PLAYER_COUNT = player_items_count
		CRP_INV_PLAYER_MAX = player_max_items
	end
	inventory_ui.player_content.render_target_need_update = true
end

local function TargetItemsGridlist(columns, separation, tbl, scroll_gutter)
	scroll_gutter = scroll_gutter or 0
	inventory_ui.target_content.scroll_gutter = scroll_gutter
	inventory_ui.target_content.children = {}
	local grid_width = max(1, inventory_ui.target_content.width - scroll_gutter)
	local item_width = (grid_width - separation * (columns - 1)) / columns
	local item_height = item_width
	for i, items in ipairs(tbl) do
		local cachedImage = resolveSlotImage(items)
		local item = {
			x = (i - 1) % columns * (item_width + separation),
			y = floor((i - 1) / columns) * (item_height + separation),
			width = item_width,
			height = item_height,
			parent = inventory_ui.target_content,
			icon_size = floor((item_width - SLOT_PADDING * 2) * SLOT_ICON_RATIO),
			progress = 0,
			tick = 0,
			data = items,
			image = cachedImage,
			last_click_tick = 0,
			last_right_click_tick = 0,
			cursor_click = function(self, button, pressed)
				if pressed ~= "down" then return end
				if IS_CACHEO and self.data and self.data.cacheoLocked then
					return
				end
				if button == "right" then
					if IS_COPIA then return end
					if self.data and self.data.empty then return end
					local quantity = (self.data and self.data.quantity) or countMatchingTargetItems(self.data)
					if IS_MALETERO and self.data and not self.data.empty then
						local rowIndex = getTargetRowIndex(self.data)
						if rowIndex then
							transferWithQuantity(quantity, "¿Cantidad a sacar del maletero?", function(amount)
								triggerServerEvent("items:getFromMaletero", localPlayer, rowIndex, amount, getMaleteroVehicleId())
							end, self.data)
						end
					elseif IS_DROP_OBJECT and self.data and self.data.index then
						refreshDropObject()
						if TARGET_DROP_OBJECT and isElement(TARGET_DROP_OBJECT) then
							transferWithQuantity(quantity, "¿Cantidad a sacar de la caja?", function(amount)
								triggerServerEvent("inventory->getFromDropObject", resourceRoot, TARGET_DROP_OBJECT, self.data.index, amount)
							end)
						end
					elseif IS_MOCHILA and self.data and self.data.index then
						transferWithQuantity(quantity, "¿Cantidad a sacar de la mochila?", function(amount)
							triggerServerEvent("items:getFromMochila", localPlayer, self.data.index, amount)
							setTimer(UpdatePlayerItems, 100, 1)
							setTimer(UpdateMochilaItems, 100, 1)
						end)
					elseif IS_MUEBLE and self.data and self.data.index then
						transferWithQuantity(quantity, "¿Cantidad a sacar del armario?", function(amount)
							triggerServerEvent("items:getFromMueble", localPlayer, self.data.index, amount)
							setTimer(UpdatePlayerItems, 100, 1)
							setTimer(UpdateMuebleItems, 100, 1)
						end)
					elseif IS_TARGET_MOCHILA and isAdminOnDuty() and self.data and self.data.index and TARGET_MOCHILA_ID then
						transferWithQuantity(quantity, "¿Cantidad a retirar de la mochila? (Admin)", function(amount)
							triggerServerEvent("inventory->take_from_target_mochila", resourceRoot, self.data.index, TARGET_ELEMENT, TARGET_MOCHILA_ID, amount)
						end)
					elseif IS_CACHEO and TARGET_ELEMENT and cashSlot.is(self.data) then
						cashSlot.askSteal(TARGET_ELEMENT)
					elseif IS_CACHEO and TARGET_ELEMENT and self.data and not self.data.empty then
						requestCacheoDespojar(self.data)
					elseif TARGET_ELEMENT and (not IS_CACHEO or isAdminOnDuty()) then
						local function findRawTargetSlot(data)
							if not data then return false end
							local itemId = data.item
							local valueNorm = normalizeValueByItem(itemId, data.value)
							for i = #target_raw_items, 1, -1 do
								local it = target_raw_items[i]
								if it and it.item == itemId then
									local itValue = normalizeValueByItem(it.item, it.value)
									if itValue == valueNorm then return i end
								end
							end
							return false
						end
						local slot = findRawTargetSlot(self.data)
						if slot then
							transferWithQuantity(quantity, "¿Cantidad a tomar del jugador?", function(amount)
								triggerServerEvent("inventory->exchange_from_target", resourceRoot, slot, TARGET_ELEMENT, amount)
							end)
						end
					end
					inventory_ui.target_content.render_target_need_update = true
					return
				end
				if button ~= "left" then return end
				if pressed == "down" then
					-- Modo copia: clic en llave = copiar y cerrar
					if IS_COPIA and self.data and not self.data.empty and (self.data.item == 1 or self.data.item == 2) and self.data.index then
						triggerServerEvent("items:copy", localPlayer, self.data.index, 1)
						ToggleUI(false)
						setTimer(UpdatePlayerItems, 200, 1)
						return
					end
					if inventory_ui.button_content.selected then
						inventory_ui.button_content.selected.tick = getTickCount()
						inventory_ui.button_content.selected = false
					end
					local previous_selected = inventory_ui.target_content.selected
					inventory_ui.target_content.selected = self
					inventory_ui.target_content.selected.tick = getTickCount()
					if previous_selected and previous_selected ~= self then
						previous_selected.tick = getTickCount()
					end
					-- doble clic izquierdo: tomar del objetivo
					local now = getTickCount()
					if self.last_click_tick ~= 0 and (now - self.last_click_tick) < 400 then
						if self.data and not self.data.empty and isDineroSucioItem(self.data.item) then
							outputChatBox("Dinero sucio: $" .. invFormatMoneyAmount(self.data.value), 200, 255, 200)
							self.last_click_tick = now
							inventory_ui.target_content.render_target_need_update = true
							return
						end
						local quantity = (self.data and self.data.quantity) or countMatchingTargetItems(self.data)
						if IS_MALETERO and self.data and not self.data.empty then
							local rowIndex = getTargetRowIndex(self.data)
							if rowIndex then
								transferWithQuantity(quantity, "¿Cantidad a sacar del maletero?", function(amount)
									triggerServerEvent("items:getFromMaletero", localPlayer, rowIndex, amount, getMaleteroVehicleId())
								end, self.data)
							end
						elseif IS_DROP_OBJECT and self.data and self.data.index then
							refreshDropObject()
							if TARGET_DROP_OBJECT and isElement(TARGET_DROP_OBJECT) then
								transferWithQuantity(quantity, "¿Cantidad a sacar de la caja?", function(amount)
									triggerServerEvent("inventory->getFromDropObject", resourceRoot, TARGET_DROP_OBJECT, self.data.index, amount)
								end)
							end
						elseif IS_MOCHILA and self.data and self.data.index then
							transferWithQuantity(quantity, "¿Cantidad a sacar de la mochila?", function(amount)
								triggerServerEvent("items:getFromMochila", localPlayer, self.data.index, amount)
								setTimer(UpdatePlayerItems, 100, 1)
								setTimer(UpdateMochilaItems, 100, 1)
							end)
						elseif IS_MUEBLE and self.data and self.data.index then
							transferWithQuantity(quantity, "¿Cantidad a sacar del armario?", function(amount)
								triggerServerEvent("items:getFromMueble", localPlayer, self.data.index, amount)
								setTimer(UpdatePlayerItems, 100, 1)
								setTimer(UpdateMuebleItems, 100, 1)
							end)
						elseif IS_CACHEO and TARGET_ELEMENT and cashSlot.is(self.data) then
							cashSlot.askSteal(TARGET_ELEMENT)
						elseif IS_CACHEO and TARGET_ELEMENT and self.data and self.data.item == 12 and self.data.value2 then
							triggerServerEvent("inventory->request_target_mochila", resourceRoot, TARGET_ELEMENT, tonumber(self.data.value2))
						elseif IS_CACHEO and TARGET_ELEMENT and self.data and not self.data.empty then
							requestCacheoDespojar(self.data)
						elseif IS_TARGET_MOCHILA and isAdminOnDuty() and self.data and self.data.index and TARGET_MOCHILA_ID then
							transferWithQuantity(quantity, "¿Cantidad a retirar de la mochila? (Admin)", function(amount)
								triggerServerEvent("inventory->take_from_target_mochila", resourceRoot, self.data.index, TARGET_ELEMENT, TARGET_MOCHILA_ID, amount)
							end)
						elseif (not IS_CACHEO or isAdminOnDuty()) and TARGET_ELEMENT then
							local function findRawTargetSlot(data)
								if not data then return false end
								local itemId = data.item
								local valueNorm = normalizeValueByItem(itemId, data.value)
								for i = #target_raw_items, 1, -1 do
									local it = target_raw_items[i]
									if it and it.item == itemId then
										local itValue = normalizeValueByItem(it.item, it.value)
										if itValue == valueNorm then return i end
									end
								end
								return false
							end
							local slot = findRawTargetSlot(self.data)
							if slot then
								transferWithQuantity(quantity, "¿Cantidad a tomar del jugador?", function(amount)
									triggerServerEvent("inventory->exchange_from_target", resourceRoot, slot, TARGET_ELEMENT, amount)
								end)
							end
						end
					end
					self.last_click_tick = now
				end
				inventory_ui.target_content.render_target_need_update = true
			end,
			cursor_enter = function(self)
				self.hovered = true
				self.tick = getTickCount()
				inventory_ui.target_content.render_target_need_update = true
				if self.data and not self.data.empty and self.data.type ~= "category" then
					setTooltip(getItemDisplayName(self.data))
				end
			end,
			cursor_leave = function(self)
				self.hovered = false
				self.tick = getTickCount()
				inventory_ui.target_content.render_target_need_update = true
				setTooltip("")
			end,
			draw = function(self, x, y)
				local items = self.data
				local image = self.image or resolveSlotImage(items)
				local quantity = (items and items.quantity) or 0
				local locked = items and items.cacheoLocked
				local alpha = locked and 0.38 or 1

				local slotState = "normal"
				if not locked and inventory_ui.target_content.selected == self then
					slotState = "selected"
				elseif not locked and self.hovered then
					slotState = "hover"
				end
				drawInventorySlotBg(x, y, self.width, self.height, alpha, slotState)

				local isKey = items and (items.item == 1 or items.item == 2)
				if inventoryItemImageDrawable(image) then
					local imgY = isKey and (y + floor(self.height * 0.1)) or (y + (self.height - self.icon_size) / 2)
					dxDrawImage(x + (self.width - self.icon_size) / 2, imgY,
						self.icon_size, self.icon_size, image, 0, 0, 0, tocolor(255, 255, 255, floor(255 * alpha)))
				end

				-- Cantidad estilo FiveM: "7 UND"
				if items and not items.empty and (cashSlot.is(items) or isDineroSucioItem(items.item)) then
					drawSlotMoneyBadge(x, y, self.width, self.height, items.value, alpha)
				elseif items and not items.empty and items.item and items.item ~= 1 and items.item ~= 2 then
					drawSlotUndBadge(x, y, self.width, self.height, math.max(1, quantity), alpha)
				end
				if items and (items.item == 1 or items.item == 2) and items.value then
					drawKeyIdLabel(x, y, self.width, self.height, items.value, alpha)
				end
			end,
			render = function(self, parent_x, parent_y)
				local x, y = (parent_x or 0) + self.x, (parent_y or 0) + self.y
				self:draw(x, y)
			end,
			cursor_scroll = function(self, direction)
				if self.parent then self.parent:cursor_scroll(direction) end
			end,
		}
		table.insert(inventory_ui.target_content.children, item)
	end
	local overflow = max(0, (ceil(#tbl / columns) * (item_height + separation)) - (inventory_ui.target_content.height + separation))
	inventory_ui.target_content.overflow_y = overflow
	return overflow
end

function UpdateTargetItems(items)
	local items_table = {}
	target_raw_items = items or {}
	cacheoKeys = { [1] = {}, [2] = {} }
	local filter = (inventory_ui.input and inventory_ui.input.text or ""):lower()
	local rows = {}
	local seen = {}
	if type(items) == "table" then
		for _, value in ipairs(items) do
			if type(value) == "table" and value.item ~= nil then
				rows[#rows + 1] = value
				seen[value] = true
			end
		end
		for _, value in pairs(items) do
			if type(value) == "table" and value.item ~= nil and not seen[value] then
				rows[#rows + 1] = value
			end
		end
	end
	local bodyCount = 0
	for i = 1, #rows do
		local id = tonumber(rows[i].item)
		if id ~= 1 and id ~= 2 then
			bodyCount = bodyCount + 1
		end
	end
	if bodyCount > 0 then
		targetSourceRows = rows
	elseif cacheoKeyView ~= 1 and cacheoKeyView ~= 2 and targetSourceRows and #targetSourceRows > 0 then
		rows = targetSourceRows
	end
	for idx, value in ipairs(rows) do
		if value.item == 29 or value.item == 43 then
			value.value = tonumber(value.value)
		end
		local itemName
		if value and value.item == 27 then
			itemName = exports["muebles"]:getNombreMueble(value.value)
		else
			itemName = (value.name and tostring(value.name) ~= "" and value.name) or exports["items"]:getName(value.item)
		end
		if value and (value.item == 1 or value.item == 2) and value.value then
			itemName = (itemName or "") .. " " .. tostring(value.value)
		end
		local pass = filter == "" or (tostring(itemName or ""):lower():find(filter, 1, true) ~= nil)
		local itemId = tonumber(value and value.item)
		if itemId == 1 or itemId == 2 then
			local v = { item = itemId, value = value.value, name = value.name, value2 = value.value2 }
			v.index = getRowDbIndex(value) or idx
			v.quantity = tonumber(value.quantity) or 1
			storeCacheoKeyRow(v)
			table.insert(cacheoKeys[itemId], v)
		elseif pass then
			local qty = tonumber(value.quantity) or 1
			if ITEMS_AGRUPABLES[value.item] then
				local valNorm = normalizeValueByItem(value.item, value.value)
				local found
				for i = 1, #items_table do
					local it = items_table[i]
					if it.item == value.item and normalizeValueByItem(it.item, it.value) == valNorm then
						found = i
						break
					end
				end
				if found then
					items_table[found].quantity = items_table[found].quantity + qty
				else
					local v = { item = value.item, value = value.value, name = value.name, value2 = value.value2 }
					v.index = getRowDbIndex(value) or idx
					v.quantity = qty
					if IS_CACHEO then
						v.cacheoLocked = not isAdminOnDuty() and tonumber(v.item) ~= 36 and cacheoStealLeft(v.item, v.value) < 1
					end
					table.insert(items_table, v)
				end
			else
				local v = { item = value.item, value = value.value, name = value.name, value2 = value.value2 }
				v.index = getRowDbIndex(value) or idx
				v.quantity = qty
				if IS_CACHEO then
					v.cacheoLocked = not isAdminOnDuty() and tonumber(v.item) ~= 36 and cacheoStealLeft(v.item, v.value) < 1
				end
				table.insert(items_table, v)
			end
		end
	end
	if cacheoKeyView == 1 or cacheoKeyView == 2 then
		items_table = {}
		local seenKey = {}
		local function pushKey(row)
			if type(row) ~= "table" or tonumber(row.item) ~= cacheoKeyView then
				return
			end
			local sig = tostring(row.index or "") .. "|" .. tostring(row.value or "") .. "|" .. tostring(row.name or "")
			if seenKey[sig] then
				return
			end
			seenKey[sig] = true
			items_table[#items_table + 1] = row
		end
		if IS_CACHEO then
			for i = 1, #(cacheoKeyBank[cacheoKeyView] or {}) do
				pushKey(cacheoKeyBank[cacheoKeyView][i])
			end
		end
		for i = 1, #(cacheoKeys[cacheoKeyView] or {}) do
			pushKey(cacheoKeys[cacheoKeyView][i])
		end
		local cols = GRID_COLUMNS or 5
		if #items_table == 0 then
			for _ = 1, cols do
				items_table[#items_table + 1] = { empty = true }
			end
		else
			while #items_table % cols ~= 0 do
				items_table[#items_table + 1] = { empty = true }
			end
		end
	end
	if not (cacheoKeyView == 1 or cacheoKeyView == 2) and IS_CACHEO then
		local money = math.floor(tonumber(CRP_INV_CACHEO_MONEY) or 0)
		if money > 0 then
			local left = tonumber(cacheoQuota["cash"])
			local cashLocked = (tonumber(left) or 0) < 1
			table.insert(items_table, 1, cashSlot.make(money, cashLocked))
		end
	end
	target_items = items_table
	target_items_count = countPhysicalNormalSlots(items)
	syncTargetMaxItems()
	local sep = CRP_INV_CELL_GAP or rounded_corners.window
	if CRP_INV_CHROME then
		TargetItemsGridlist(GRID_COLUMNS, sep, items_table, 0)
	else
		local overflow = TargetItemsGridlist(GRID_COLUMNS, sep, items_table, 0)
		if overflow > 1 then
			TargetItemsGridlist(GRID_COLUMNS, sep, items_table, getScrollGutterWidth())
		else
			inventory_ui.target_content.scroll_gutter = 0
		end
	end
	CRP_INV_TARGET_COUNT = target_items_count
	CRP_INV_TARGET_MAX = target_max_items
	inventory_ui.target_content.render_target_need_update = true
end

function UpdateMaleteroItems()
	local vehicleId = getMaleteroVehicleId()
	local items = {}
	if vehicleId then
		if lastMaleteroVehicleId == vehicleId and type(lastMaleteroSql) == "table" then
			items = normalizeStorageItems(lastMaleteroSql)
		end
		if storageTableCount(items) == 0 then
			items = normalizeStorageItems(exports["vehicles"]:getMaletero(vehicleId) or {})
		end
		if storageTableCount(items) == 0 then
			local cacheVehicleId = nil
			pcall(function()
				cacheVehicleId = exports["vehicles"]:getMaleteroCacheVehicleId()
			end)
			if cacheVehicleId == vehicleId then
				items = normalizeStorageItems(exports["vehicles"]:getMaletero() or {})
			end
		end
	end
	target_raw_items = items
	UpdateTargetItems(items)
end

function ShowMaleteroItems(isRetry)
	if shouldIgnoreStorageOpen() then
		return
	end
	if TARGET_ELEMENT then TARGET_ELEMENT = nil; IS_CACHEO = false; IS_TARGET_MOCHILA = false; TARGET_MAIN_ITEMS = nil; TARGET_MOCHILA_ID = nil end
	local newVehicleId = getMaleteroVehicleId()
	if not newVehicleId then
		if not isRetry then
			maleteroOpenRetries = 0
			maleteroOpenPending = true
			triggerServerEvent("crp_inventory:requestMaleteroSync", localPlayer, getMaleteroVehicleId())
		end
		if maleteroOpenRetries < MALETERO_OPEN_RETRY_MAX then
			maleteroOpenRetries = maleteroOpenRetries + 1
			setTimer(function()
				ShowMaleteroItems(true)
			end, MALETERO_OPEN_RETRY_MS, 1)
			return
		end
		maleteroOpenPending = false
		maleteroOpenRetries = 0
		exports["crp_notify"]:AddError("Inventario", "No se detectó el vehículo. Haz clic de nuevo en el vehículo y abre el maletero.")
		return
	end
	maleteroOpenPending = false
	maleteroOpenRetries = 0
	MALETERO_VEHICLE_ID = newVehicleId
	-- IMPORTANTE: marcar target visible ANTES de ToggleUI para que UpdateInventoryLayout use layout de 2 ventanas
	if not inventory_ui.target_background.visible then
		inventory_ui.target_background.visible = true
		inventory_ui.target_background.tick = getTickCount()
	end
	IS_MALETERO = true
	cacheoKeyView = nil
	targetSourceRows = nil
	if CRPInvCloseStorageKeys then
		CRPInvCloseStorageKeys()
	end
	CRP_INV_STORAGE_TITLE = "MALETERO"
	IS_MOCHILA = false
	IS_MUEBLE = false
	IS_DROP_OBJECT = false
	IS_COPIA = false
	target_max_items = MALETERO_MAX_ITEMS
	if not ui_visible then
		ToggleUI(true)
	else
		UpdateInventoryLayout()
	end
	if not isRetry then
		requestMaleteroSync()
	end
	UpdateMaleteroItems()
	if storageTableCount(target_raw_items) == 0 then
		setTimer(UpdateMaleteroItems, 120, 1)
		setTimer(UpdateMaleteroItems, 300, 1)
	end
end

function UpdateMochilaItems()
	local items = exports["items"]:getMochila() or {}
	if #items == 0 and type(lastMochilaSql) == "table" and #lastMochilaSql > 0 then
		items = lastMochilaSql
	end
	target_raw_items = items
	UpdateTargetItems(items)
end

function ShowMochilaItems()
	if shouldIgnoreStorageOpen() then
		return
	end
	if TARGET_ELEMENT then TARGET_ELEMENT = nil; IS_CACHEO = false; IS_TARGET_MOCHILA = false; TARGET_MAIN_ITEMS = nil; TARGET_MOCHILA_ID = nil end
	if not inventory_ui.target_background.visible then
		inventory_ui.target_background.visible = true
		inventory_ui.target_background.tick = getTickCount()
	end
	IS_MOCHILA = true
	cacheoKeyView = nil
	targetSourceRows = nil
	if CRPInvCloseStorageKeys then
		CRPInvCloseStorageKeys()
	end
	CRP_INV_STORAGE_TITLE = "MOCHILA"
	IS_MALETERO = false
	IS_MUEBLE = false
	IS_DROP_OBJECT = false
	IS_COPIA = false
	target_max_items = MOCHILA_MAX_ITEMS
	if not ui_visible then
		ToggleUI(true)
	else
		UpdateInventoryLayout()
	end
	UpdateMochilaItems()
end

function UpdateMuebleItems()
	local items = exports["muebles"]:getMueble() or {}
	if #items == 0 and type(lastMuebleSql) == "table" and #lastMuebleSql > 0 then
		items = lastMuebleSql
	end
	target_raw_items = items
	UpdateTargetItems(items)
end

function ShowMuebleItems()
	if shouldIgnoreStorageOpen() then
		return
	end
	if TARGET_ELEMENT then TARGET_ELEMENT = nil; IS_CACHEO = false; IS_TARGET_MOCHILA = false; TARGET_MAIN_ITEMS = nil; TARGET_MOCHILA_ID = nil end
	if not inventory_ui.target_background.visible then
		inventory_ui.target_background.visible = true
		inventory_ui.target_background.tick = getTickCount()
	end
	IS_MUEBLE = true
	cacheoKeyView = nil
	targetSourceRows = nil
	if CRPInvCloseStorageKeys then
		CRPInvCloseStorageKeys()
	end
	CRP_INV_STORAGE_TITLE = "ARMARIO"
	IS_MALETERO = false
	IS_MOCHILA = false
	IS_DROP_OBJECT = false
	IS_COPIA = false
	target_max_items = MUEBLE_MAX_ITEMS
	triggerServerEvent("muebles:armarioUIState", resourceRoot, true)
	if not ui_visible then
		ToggleUI(true)
	else
		UpdateInventoryLayout()
	end
	UpdateMuebleItems()
end

function UpdateCopiasItems()
	local raw = exports["items"]:get(localPlayer) or {}
	local keys_list = {}
	for slot, v in ipairs(raw) do
		if v and (v.item == 1 or v.item == 2) then
			table.insert(keys_list, {
				item = v.item,
				value = v.value,
				name = v.name,
				value2 = v.value2,
				index = slot,
				quantity = 1
			})
		end
	end
	target_raw_items = raw
	UpdateTargetItems(keys_list)
end

function ShowCopiasKeys()
	if TARGET_ELEMENT then TARGET_ELEMENT = nil; IS_CACHEO = false; IS_TARGET_MOCHILA = false; TARGET_MAIN_ITEMS = nil; TARGET_MOCHILA_ID = nil end
	IS_MALETERO = false
	IS_MOCHILA = false
	IS_MUEBLE = false
	IS_DROP_OBJECT = false
	if not inventory_ui.target_background.visible then
		inventory_ui.target_background.visible = true
		inventory_ui.target_background.tick = getTickCount()
	end
	IS_COPIA = true
	cacheoKeyView = nil
	targetSourceRows = nil
	if CRPInvCloseStorageKeys then
		CRPInvCloseStorageKeys()
	end
	CRP_INV_STORAGE_TITLE = "LLAVES"
	if not ui_visible then
		ToggleUI(true)
	else
		UpdateInventoryLayout()
	end
	UpdateCopiasItems()
end

--- Abre el panel derecho como caja del suelo (objeto 1220 con elementData "items")
function OpenDropObjectPanel(dropObject)
	if not isElement(dropObject) or getElementType(dropObject) ~= "object" then
		return false
	end
	if TARGET_ELEMENT then
		TARGET_ELEMENT = nil
		IS_CACHEO = false
		IS_TARGET_MOCHILA = false
		TARGET_MAIN_ITEMS = nil
		TARGET_MOCHILA_ID = nil
	end
	IS_MALETERO = false
	IS_MOCHILA = false
	IS_MUEBLE = false
	IS_COPIA = false
	TARGET_DROP_OBJECT = dropObject
	IS_DROP_OBJECT = true
	cacheoKeyView = nil
	targetSourceRows = nil
	if CRPInvCloseStorageKeys then
		CRPInvCloseStorageKeys()
	end
	CRP_INV_STORAGE_TITLE = "EN EL SUELO"
	target_max_items = player_max_items
	if not inventory_ui.target_background.visible then
		inventory_ui.target_background.visible = true
		inventory_ui.target_background.tick = getTickCount()
	end
	UpdateInventoryLayout()
	UpdateTargetItems(getElementData(dropObject, "items") or {})
	if not ui_visible then
		ToggleUI(true)
	else
		UpdatePlayerItems()
	end
	return true
end


function RenderUI()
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
	-- Actualizar color de acento solo si hay ciclo (el naranja fijo no se recalcula cada frame)
	if settings.ui_tricolor_cycle then
		local ar, ag, ab = getAccentColor()
		settings.ui_color[1], settings.ui_color[2], settings.ui_color[3] = ar, ag, ab
	end
	if not ui_visible and ui_progress == 0 and not (CRPInvAnimBusy and CRPInvAnimBusy()) then
		removeEventHandler("onClientRender", root, RenderUI)
		removeEventHandler("onClientRender", root, onInventoryHoverRender)
		return
	end
	if CRP_INV_CHROME and CRPInvDrawChrome then
		CRP_INV_SHOW_CACHEO_KEYS = inventory_ui.target_background and inventory_ui.target_background.visible == true
		inventory_ui:render()
		dxSetBlendMode("blend")
		if CRPInvDrawChrome(ui_progress) and CRPInvRedrawSlots then
			CRPInvRedrawSlots()
			if CRPInvDrawScroll then
				CRPInvDrawScroll()
			end
			if CRPInvDrawKeychain then
				CRPInvDrawKeychain()
			end
			if CRPInvDrawCacheoKeys then
				CRPInvDrawCacheoKeys()
			end
			if CRPInvDrawWear then
				CRPInvDrawWear()
			end
			if CRPInvDrawTrash then
				CRPInvDrawTrash()
			end
			if CRPInvDrawHot then
				CRPInvDrawHot()
			end
			if CRPInvDrawNotices then
				CRPInvDrawNotices()
			end
		end
	else
		dxDrawRectangle(0, 0, screen_width, screen_height, tocolor(0, 0, 0, floor(155 * ui_progress)))
		inventory_ui:render()
	end

	-- Menú contextual
	context_menu:render()
	-- Diálogo de confirmación
	confirm_dialog:render()
	-- Diálogo de cantidad
	if quantity_dialog and quantity_dialog.render then quantity_dialog:render() end
	if give_picker and give_picker.render then give_picker:render() end

	-- Tooltip encima del inventario
	if current_tooltip.visible and current_tooltip.text ~= "" and isCursorShowing() then
		local text = current_tooltip.text
		local tw = dxGetTextWidth(text, 1, fonts.regular)
		local w = tw + padding * 2
		local h = fonts_height.regular + padding * 2
		local cx, cy = getCursorPosition()
		cx, cy = (cx or 0) * screen_width, (cy or 0) * screen_height
		local x = min(screen_width - w - 5, cx + 16)
		local y = min(screen_height - h - 5, cy + 16)
		dxDrawRectangle(x, y, w, h, tocolor(12, 12, 14, 230), true)
		dxDrawText(text, x + padding, y, x + w - padding, y + h, tocolor(244, 241, 236, 255), 1, fonts.regular, "left", "center", true, false, true)
	end

	-- El icono sigue el cursor mientras está sujeto y desaparece al soltar.
	if drag_state.active and drag_state.data and isCursorShowing() then
		local cx, cy = getCursorPosition()
		if cx then
			cx, cy = cx * screen_width, cy * screen_height
			if drag_state.source == "wear" or drag_state.data.wearToken then
				local tex = CRPInvWearIcon and CRPInvWearIcon(drag_state.data.icon)
				local size = floor(screen_scale * 72)
				if isElement(tex) then
					dxDrawImage(cx - size / 2, cy - size / 2, size, size, tex, 0, 0, 0, tocolor(255, 255, 255, 240), true)
				end
			else
			local new_item
			local image
			if cashSlot.is(drag_state.data) then
				image = cashSlot.texture()
			else
				if drag_state.data.item == 27 then
					new_item = exports["muebles"]:getNombreMueble(drag_state.data.value)
				else
					new_item = drag_state.data.name and tostring(drag_state.data.name) ~= "" and drag_state.data.name or exports["items"]:getName(drag_state.data.item)
				end
				image = exports["items"]:getImage(drag_state.data.item, drag_state.data.value, new_item)
			end
			local size = floor(screen_scale * 72)
			local gx, gy = cx - size / 2, cy - size / 2
			if inventoryItemImageDrawable(image) then
				dxDrawImage(gx, gy, size, size, image, 0, 0, 0, tocolor(255, 255, 255, 240), true)
			end
			if cashSlot.is(drag_state.data) or isDineroSucioItem(drag_state.data.item) then
				drawSlotMoneyBadge(gx, gy, size, size + floor(screen_scale * 14), drag_state.data.value, 1)
			else
				drawSlotUndBadge(gx, gy, size, size + floor(screen_scale * 14), math.max(1, drag_state.data.quantity or 1), 1, true)
			end
			end
		end
	end
end

local function closeInventoryWithM()
	if ui_visible then
		ToggleUI(false)
	end
end

function CRPInvHideForEvidence()
	if ui_visible then
		ToggleUI(false)
	end
end

function ToggleUI(status)
	if status and phoneExportOpen() then
		closePhoneUi()
	end
	ui_visible = status
	ui_tick = getTickCount()
	-- sync=true: el server (vehicles/muebles) debe saber si el inventario está abierto
	setElementData(localPlayer, "crp_inventory:visible", ui_visible, true)
	if not ui_visible then
		setSearchFocus(false)
		if CRPInvSeenNotices then
			CRPInvSeenNotices()
		end
	else
		setSearchBindsLocked(false)
	end
	-- Mostrar cursor explícitamente: onClientClick solo se dispara cuando el cursor está visible
	if ui_visible then
		showCursor(true)
		-- M (togglecursor) con inventario abierto debe cerrar y devolver el control normal
		unbindKey("m", "down", "togglecursor")
		bindKey("m", "down", closeInventoryWithM)
	else
		showCursor(false)
		unbindKey("m", "down", closeInventoryWithM)
		bindKey("m", "down", "togglecursor")
	end
	triggerEvent(ui_visible and "onCursor" or "offCursor", localPlayer)
	if ui_visible then
		if not IS_MALETERO and not IS_MOCHILA and not IS_MUEBLE and not TARGET_ELEMENT then
			local dropObj = findNearbyDropObject()
			if dropObj then
				TARGET_DROP_OBJECT = dropObj
				IS_DROP_OBJECT = true
				CRP_INV_STORAGE_TITLE = "EN EL SUELO"
				if not inventory_ui.target_background.visible then
					inventory_ui.target_background.visible = true
					inventory_ui.target_background.tick = getTickCount()
				end
			end
		end
		UpdateInventoryLayout()
		if IS_DROP_OBJECT and isElement(TARGET_DROP_OBJECT) then
			UpdateTargetItems(getElementData(TARGET_DROP_OBJECT, "items") or {})
		end
		UpdatePlayerItems()
		removeEventHandler("onClientRender", root, RenderUI)
		addEventHandler("onClientRender", root, RenderUI, false)
		removeEventHandler("onClientRender", root, onInventoryHoverRender)
		addEventHandler("onClientRender", root, onInventoryHoverRender, false)
	else
		CRP_INV_STORAGE_TITLE = nil
		setTooltip("")
		context_menu:hide()
		confirm_dialog:hide()
		quantity_dialog:hide()
		if give_picker then give_picker:hide() end
		if inventory_ui.target_background.visible then
			inventory_ui.target_background.visible = false
			inventory_ui.target_background.tick = getTickCount()
			UpdateInventoryLayout()

			inventory_ui.target_content.selected = false
			inventory_ui.target_content.children = {}
		end
		if TARGET_ELEMENT then
			if IS_CACHEO then
				triggerServerEvent("crp_inventory:cacheoCerrar", resourceRoot)
				triggerServerEvent("crp_target:stopCacheoAnim", localPlayer)
				cacheoQuota = {}
			end
			TARGET_ELEMENT = nil
			IS_CACHEO = false
			IS_TARGET_MOCHILA = false
			TARGET_MAIN_ITEMS = nil
			TARGET_MOCHILA_ID = nil
		end
		if IS_MALETERO then
			IS_MALETERO = false
			triggerServerEvent("onRolDeCerrarMaletero", localPlayer)
		end
		if IS_MOCHILA then
			IS_MOCHILA = false
			triggerServerEvent("onCerrarMochila", localPlayer)
		end
		if IS_MUEBLE then
			IS_MUEBLE = false
			triggerServerEvent("muebles:armarioUIState", resourceRoot, false)
			triggerServerEvent("onCerrarMueble", localPlayer)
		end
		if IS_DROP_OBJECT then
			local closedDrop = TARGET_DROP_OBJECT
			IS_DROP_OBJECT = false
			TARGET_DROP_OBJECT = nil
			triggerEvent("inventory:dropPanelClosed", localPlayer, closedDrop)
		end
		if IS_COPIA then
			IS_COPIA = false
		end
		target_max_items = player_max_items
	end
	if InvHotbarOnUiChanged then
		InvHotbarOnUiChanged(ui_visible == true)
	end
end

addEventHandler("onClientElementDataChange", localPlayer, function(key)
	if key == "vip_tier1" or key == "crp_inv_wardrobe" then
		UpdatePlayerItems()
	end
end)

bindKey("i", "down", function()
	-- No abrir inventario si está en creación de personajes
	if getElementData(localPlayer, "character_creation_active") then
		return
	end
	-- Con el buscador enfocado no_binds ya bloquea este bind; por si acaso no cerrar.
	if ui_visible and isSearchInputActive() then
		return
	end
	ToggleUI(not ui_visible)
end)

local function get_cursor_hovering_element(element, cursor_x, cursor_y)
	if not element then
		return false
	end
	if element.visible ~= nil and not element.visible then
		return false
	end
	cursor_x, cursor_y = cursor_x - element.x, cursor_y - element.y
	if element.render_target then
		if cursor_x < 0 or cursor_y < 0 or cursor_x > element.width or cursor_y > element.height then
			return false
		end
	end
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

onInventoryHoverRender = function()
	if not ui_visible then
		return
	end
	local cursor_x, cursor_y = -screen_width, -screen_height
	if isCursorShowing() then
		local x, y = getCursorPosition()
		cursor_x, cursor_y = x * screen_width, y * screen_height
	end
	cursor.x, cursor.y = cursor_x, cursor_y
	if inventory_ui.target_back_button then
		inventory_ui.target_back_button.visible = IS_TARGET_MOCHILA
	end
    local entered_element = cursor.entered
	local hovering_element = get_cursor_hovering_element(inventory_ui, cursor_x, cursor_y)
	if hovering_element ~= entered_element then
		if entered_element and entered_element.cursor_leave then
			entered_element.cursor_leave(entered_element, cursor_x, cursor_y)
		end
		cursor.entered = hovering_element
		if hovering_element and hovering_element.cursor_enter then
			hovering_element.cursor_enter(hovering_element, cursor_x, cursor_y)
		end
	end
	local tip = ""
	local tipData = hovering_element and hovering_element.data
	if tipData and tipData.disabled then
		tip = "VIP 1"
	elseif tipData and not tipData.empty and tipData.type ~= "category" then
		tip = tipData._tip
		if not tip then
			tip = getItemDisplayName(tipData)
			tipData._tip = tip
		end
	end
	if current_tooltip.text ~= tip then
		setTooltip(tip)
	end
    -- activar drag si hay intención y el cursor se movió lo suficiente
    if drag_state.will_start and not drag_state.active then
        local dx = math.abs(cursor_x - drag_state.will_start.x)
        local dy = math.abs(cursor_y - drag_state.will_start.y)
        if dx > 6 or dy > 6 then
            drag_state.active = true
            drag_state.source = drag_state.will_start.source
            drag_state.data = drag_state.will_start.data
            drag_state.visualIndex = drag_state.will_start.visualIndex
            drag_state.hotIndex = drag_state.will_start.hotIndex
            drag_state.start_x = drag_state.will_start.x
            drag_state.start_y = drag_state.will_start.y
            drag_state.start_tick = drag_state.will_start.tick
            drag_state.will_start = nil
        end
    end
end

addEventHandler("onClientKey", root, function(key, pressed)
	if not ui_visible then
		return
	end
	if not pressed then
		return
	end
	if key ~= "escape" and CRPInvAnimBusy and CRPInvAnimBusy() then
		cancelEvent()
		return
	end
	-- Diálogos primero: deben responder Enter/Esc aunque el cursor no esté sobre un elemento
	if give_picker and give_picker.visible then
		if key == "escape" then
			give_picker:hide()
			cancelEvent()
			return
		end
	end
	if confirm_dialog.visible then
		if key == "enter" then
			if confirm_dialog.on_accept then confirm_dialog.on_accept() end
			confirm_dialog:hide()
			cancelEvent()
			return
		end
		if key == "escape" then
			if confirm_dialog.on_cancel then confirm_dialog.on_cancel() end
			confirm_dialog:hide()
			cancelEvent()
			return
		end
	end
	if quantity_dialog.visible then
		if key == "enter" then
			if quantity_dialog.on_confirm then
				local amount = min(quantity_dialog.max, max(1, tonumber(quantity_dialog.amount) or 1))
				quantity_dialog.on_confirm(amount)
			end
			quantity_dialog:hide()
			cancelEvent()
			return
		end
		if key == "escape" then
			quantity_dialog:hide()
			drag_state.active = false
			drag_state.data = nil
			drag_state.source = nil
			cancelEvent()
			return
		end
		if key == "backspace" then
			quantity_dialog:backspace()
			cancelEvent()
			return
		end
		if #key == 1 and key >= "0" and key <= "9" then
			cancelEvent()
			return
		end
	end
	if key == "escape" and CRPInvEvidenceOpen and CRPInvEvidenceOpen() then
		if CRPInvEvidenceClose then
			CRPInvEvidenceClose()
		end
		cancelEvent()
		return
	end
	if key == "escape" then
		ToggleUI(false)
		cancelEvent()
		return
	end
	-- Buscador: prioridad sobre atajos del inventario
	if isSearchInputActive() then
		if key == "backspace" then
			local inp = inventory_ui.input or {}
			local s = inp.text or ""
			inp.text = s:sub(1, -2)
			inventory_ui.input = inp
			UpdatePlayerItems()
			cancelEvent()
			return
		end
		if key == "escape" then
			setSearchFocus(false)
			cancelEvent()
			return
		end
		cancelEvent()
		return
	end

	-- Atajo: Enter para usar el item seleccionado (mochila, llaves, etc.) - no requiere cursor sobre elemento
	if key == "enter" then
		local selected = inventory_ui.player_content.selected
		if selected and selected.data and not selected.data.empty then
			if isDineroSucioItem(selected.data.item) then
				outputChatBox(
					"Dinero sucio: $" .. invFormatMoneyAmount(selected.data.value),
					200,
					255,
					200
				)
			else
				local slot = findRawPlayerSlot(selected.data)
				if slot then
					usePlayerInventorySlot(slot, selected.data)
				end
			end
		end
		cancelEvent()
		return
	end
	-- Dinero sucio: U = unir | P = separar billete
	if (key == "u" or key == "U") and not isSearchInputActive() then
		local itemsRes = getResourceFromName("items")
		if itemsRes and getResourceState(itemsRes) == "running" then
			triggerServerEvent("items:mergeAllDineroSucio", getResourceRootElement(itemsRes))
			setTimer(UpdatePlayerItems, 150, 1)
			cancelEvent()
			return
		end
	end
	if (key == "p" or key == "P") and not isSearchInputActive() then
		local selected = inventory_ui.player_content.selected
		if selected and selected.data and not selected.data.empty then
			if isDineroSucioItem(selected.data.item) then
			local pdata = selected.data
			local tot = tonumber(pdata.value) or 0
			tot = math.floor(math.abs(tot))
			if tot < 2 then
				outputChatBox("Necesitas al menos $2 en ese billete para separarlo.", 255, 200, 0)
				cancelEvent()
				return
			end
			local itemsRes = getResourceFromName("items")
			if itemsRes and getResourceState(itemsRes) == "running" then
				local rootEl = getResourceRootElement(itemsRes)
				quantity_dialog:show(tot - 1, function(amount)
					local s2 = findRawPlayerSlot(pdata)
					if s2 then
						triggerServerEvent("items:splitDineroSucio", rootEl, s2, amount)
					end
					setTimer(UpdatePlayerItems, 150, 1)
				end, "¿Cuánto separas a un billete nuevo? (máx. " .. tostring(tot - 1) .. ")")
				cancelEvent()
				return
			end
			end
		end
	end
	-- Atajo: Supr para soltar
	if key == "delete" then
		local selected = inventory_ui.player_content.selected
		if selected and selected.data then
			local function doDrop()
				local slot = findRawPlayerSlot(selected.data)
				if slot then triggerServerEvent("inventory->drop", resourceRoot, slot) end
			end
			if isItemImportant(selected.data) then
				confirm_dialog:show("¿Seguro que quieres soltar este objeto?", doDrop)
			else
				doDrop()
			end
		end
		cancelEvent()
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
	if (key == "arrow_u" or key == "arrow_d") and entered_element.cursor_scroll then
		local direction = key == "arrow_u" and -1 or 1
		entered_element:cursor_scroll(direction)
	end
end, true, "high")

local function dropPlayerItemOnGround(data)
	if not data or data.wearToken or data.empty or cashSlot.is(data) then
		return
	end
	local quantity = data.quantity or 1
	local slot = findRawPlayerSlot(data)
	if not slot then
		return
	end
	if data.item == 12 and quantity <= 1 then
		triggerServerEvent("items:tirarMochilaDesdeSlot", localPlayer, slot)
		return
	end
	local function doDrop(amount)
		if slot then
			triggerServerEvent(amount and amount > 1 and "inventory->drop_quantity" or "inventory->drop", resourceRoot, slot, amount)
		end
	end
	local function askOrDrop()
		if quantity > 1 then
			quantity_dialog:show(quantity, function(amount) doDrop(amount) end)
		else
			doDrop(1)
		end
	end
	if isItemImportant(data) then
		local name = getItemDisplayName(data)
		confirm_dialog:show("¿Seguro que quieres soltar '" .. tostring(name) .. "'?", askOrDrop)
	else
		askOrDrop()
	end
end

addEventHandler("onClientClick", root, function(button, pressed, cursor_x, cursor_y)
	if CRPInvEvidenceOpen and CRPInvEvidenceOpen() then
		if button == "left" and pressed == "down" and CRPInvEvidenceClick then
			CRPInvEvidenceClick(cursor_x, cursor_y)
		end
		cancelEvent()
		return
	end
	if not ui_visible then
		return
	end
	if CRPInvAnimBusy and CRPInvAnimBusy() then
		cancelEvent()
		return
	end
	if give_picker and give_picker.visible then
		if button == "left" and pressed == "down" then
			give_picker:click(cursor_x, cursor_y)
		end
		cancelEvent()
		return
	end
	if button == "right" and pressed == "down" and CRPInvHotAt and InvHotbarClearIndex then
		local hotIndex = CRPInvHotAt(cursor_x, cursor_y)
		if hotIndex then
			InvHotbarClearIndex(hotIndex)
			cancelEvent()
			return
		end
	end
	if button == "left" and pressed == "down" and CRPInvHotAt and InvHotbarSlot then
		local hotIndex = CRPInvHotAt(cursor_x, cursor_y)
		local bound = hotIndex and InvHotbarSlot(hotIndex)
		if bound then
			drag_state.will_start = {
				source = "hotbar",
				data = bound,
				hotIndex = hotIndex,
				x = cursor_x,
				y = cursor_y,
				tick = getTickCount(),
			}
			cancelEvent()
			return
		end
	end
	if button == "left" and pressed == "down" and CRPInvNoticeTrashAt and CRPInvDropNotice then
		local noticeIndex = CRPInvNoticeTrashAt(cursor_x, cursor_y)
		if noticeIndex then
			CRPInvDropNotice(noticeIndex)
			cancelEvent()
			return
		end
	end
	if button == "left" and pressed == "down" and CRPInvClearAt and CRPInvClearAt(cursor_x, cursor_y) then
		if CRPInvClearNotices then
			CRPInvClearNotices()
		end
		cancelEvent()
		return
	end
	if button == "left" and pressed == "down" and CRPInvCacheoKeyClick and CRPInvCacheoKeyClick(cursor_x, cursor_y) then
		cancelEvent()
		return
	end
	if button == "left" and pressed == "down" and CRPInvKeychainClick and CRPInvKeychainClick() then
		cancelEvent()
		return
	end
	if button == "left" and pressed == "down" and CRPInvWearAt then
		local wearHit = CRPInvWearAt(cursor_x, cursor_y)
		if wearHit then
			if wearHit.worn then
				drag_state.will_start = {
					source = "wear",
					data = { wear = true, slotId = wearHit.id, icon = wearHit.icon, label = wearHit.label },
					x = cursor_x,
					y = cursor_y,
					tick = getTickCount(),
				}
			end
			cancelEvent()
			return
		end
	end
	-- Click fuera de inventario/maletero/mochila/cacheo/mueble → cerrar panel
	if button == "left" and pressed == "down" and not drag_state.active and not drag_state.will_start then
		if not isCursorOverInventoryPanels(cursor_x, cursor_y) then
			ignoreStorageOpenUntil = getTickCount() + 500
			setElementData(localPlayer, "crp_inventory:ignoreOpen", true, false)
			setTimer(function()
				if isElement(localPlayer) then
					setElementData(localPlayer, "crp_inventory:ignoreOpen", false, false)
				end
			end, 500, 1)
			ToggleUI(false)
			cancelEvent()
			return
		end
	end
	-- Al hacer clic fuera del buscador, quitar foco
	if search_focused and cursor.entered ~= inventory_ui.search_box then
		setSearchFocus(false)
	end
	-- S + click izquierdo = destruir objeto definitivamente (solo en inventario del jugador)
	if button == "left" and pressed == "down" and not isSearchInputActive() and getKeyState("s") and cursor.entered and cursor.entered.parent == inventory_ui.player_content and cursor.entered.data and not cursor.entered.data.empty and not cursor.entered.data.wearToken and cursor.entered.data.type ~= "category" then
		local slot = findRawPlayerSlot(cursor.entered.data)
		if slot then
			local name = getItemDisplayName(cursor.entered.data)
			confirm_dialog:show("¿Destruir '" .. name .. "'?", function()
				triggerServerEvent("items:destroy", localPlayer, slot)
				setTimer(UpdatePlayerItems, 100, 1)
			end)
			cursor.clicked = nil
			return
		end
	end
    -- deshabilitado menú contextual
	-- drag start
    -- drag start solo si se mantiene presionado: activamos bandera y validamos movimiento en mouse move
    -- En modo copia no permitir drag desde el panel de llaves
    if button == "left" and pressed == "down" and cursor.entered and cursor.entered.data and not cursor.entered.data.empty and cursor.entered.data.type ~= "category" then
        if IS_CACHEO and cursor.entered.parent == inventory_ui.target_content and cursor.entered.data.cacheoLocked then
        elseif not (IS_COPIA and cursor.entered.parent == inventory_ui.target_content) then
            drag_state.will_start = {
                source = (cursor.entered.parent == inventory_ui.target_content) and "target" or "player",
                data = cursor.entered.data,
                visualIndex = cursor.entered.visualIndex,
                x = cursor_x,
                y = cursor_y,
                tick = getTickCount(),
            }
        end
    end
	if pressed == "down" and cursor.entered then
		if cursor.entered.cursor_click then
			cursor.clicked = cursor.entered
			cursor.entered:cursor_click(button, pressed, cursor_x, cursor_y)
		end
    elseif pressed == "up" then
		if drag_state.source == "hotbar" and drag_state.active and drag_state.data then
			local fromIndex = drag_state.hotIndex
			local toIndex = CRPInvHotAt and CRPInvHotAt(cursor_x, cursor_y)
			if toIndex and fromIndex and InvHotbarMove then
				InvHotbarMove(fromIndex, toIndex)
			elseif fromIndex and InvHotbarClearIndex then
				local onInventory = false
				local px, py, pw, ph = getAbsRect(inventory_ui.player_background)
				if pointInRect(cursor_x, cursor_y, px, py, pw, ph) then
					onInventory = true
				end
				if inventory_ui.target_background and inventory_ui.target_background.visible then
					local tx, ty, tw, th = getAbsRect(inventory_ui.target_background)
					if tw > 0 and th > 0 and pointInRect(cursor_x, cursor_y, tx, ty, tw, th) then
						onInventory = true
					end
				end
				if onInventory then
					InvHotbarClearIndex(fromIndex)
				end
			end
			drag_state.active = false
			drag_state.data = nil
			drag_state.source = nil
			drag_state.visualIndex = nil
			drag_state.hotIndex = nil
			drag_state.will_start = nil
			return
		end
		if drag_state.source == "wear" and drag_state.active and drag_state.data then
			local bg = inventory_ui.player_background
			local px, py, pw, ph = getAbsRect(bg)
			if pointInRect(cursor_x, cursor_y, px, py, pw, ph) then
				triggerServerEvent("crp_inventory:wearUnequip", localPlayer, drag_state.data.slotId)
			end
			drag_state.active = false
			drag_state.data = nil
			drag_state.source = nil
			drag_state.visualIndex = nil
			drag_state.will_start = nil
			return
		end
        -- menú contextual deshabilitado
		if cursor.clicked then
		if cursor.clicked.cursor_click then
			cursor.clicked:cursor_click(button, pressed, cursor_x, cursor_y)
		end
            -- finalizar drag: soltar en panel opuesto o fuera para tirar
		if drag_state.active and drag_state.data then
			local dropped = false
			if CRPInvGiveAt and CRPInvGiveAt(cursor_x, cursor_y) then
				if (drag_state.source == "player" or drag_state.source == "wear") and drag_state.data then
					give_picker:show(drag_state.data)
				elseif exports["crp_notify"] then
					exports["crp_notify"]:AddError("Inventario", "Eso no se entrega.")
				end
				dropped = true
			elseif CRPInvTrashAt and CRPInvTrashAt(cursor_x, cursor_y) then
				if drag_state.data.wearToken then
					triggerServerEvent("crp_inventory:wearDrop", localPlayer, drag_state.data.uid or drag_state.data.slotId)
				elseif drag_state.source == "player" then
					dropPlayerItemOnGround(drag_state.data)
				end
				dropped = true
			elseif drag_state.data.wearToken then
				local hit = CRPInvWearAt and CRPInvWearAt(cursor_x, cursor_y)
				if hit and hit.id == drag_state.data.slotId then
					triggerServerEvent("crp_inventory:wearEquip", localPlayer, drag_state.data.uid or drag_state.data.slotId)
				end
				dropped = true
			elseif drag_state.source == "player" and CRPInvWearAt then
				local hit = CRPInvWearAt(cursor_x, cursor_y)
				if hit then
					local itemId = tonumber(drag_state.data.item)
					local itemWear = {
						[24] = "rostro",
						[158] = "joya",
						[191] = "joya",
						[192] = "joya",
						[189] = "anillo",
						[190] = "reloj",
						[193] = "reloj",
						[194] = "reloj",
						[195] = "reloj",
					}
					if itemWear[itemId] == hit.id then
						local slot = findRawPlayerSlot(drag_state.data)
						if slot then
							triggerServerEvent("crp_inventory:wearEquipItem", localPlayer, slot, hit.id)
						end
					end
					dropped = true
				end
			end
			if IS_COPIA then
				dropped = true
			end
			if not dropped and drag_state.source == "player" and CRPInvHotAt then
				local hotIndex = CRPInvHotAt(cursor_x, cursor_y)
				if hotIndex then
					if cashSlot.is(drag_state.data) then
						if exports["crp_notify"] then
							exports["crp_notify"]:AddError("Inventario", "El efectivo no va en la barra.")
						end
					elseif not drag_state.data.wearToken and InvHotbarAssign then
						InvHotbarAssign(hotIndex, drag_state.data)
					end
					dropped = true
				end
			end
			if not dropped and drag_state.source == "player" then
				local hover = get_cursor_hovering_element(inventory_ui, cursor_x, cursor_y)
				if hover and hover.parent == inventory_ui.player_content and hover.visualIndex and drag_state.visualIndex then
					if hover.data and hover.data.disabled then
						dropped = true
						if exports["crp_notify"] then
							exports["crp_notify"]:AddError("Inventario", "Estos slots son de VIP 1.")
						end
					elseif hover.visualIndex == drag_state.visualIndex then
						dropped = true
					elseif swapVisualGrid(drag_state.visualIndex, hover.visualIndex) then
						dropped = true
					end
				end
			end
			-- Si arrastró desde player al target panel
			local px, py, pw, ph = getAbsRect(inventory_ui.target_background)
			if not dropped and drag_state.source == "player" and inventory_ui.target_background.visible and pointInRect(cursor_x, cursor_y, px, py, pw, ph) then
				-- mover al target
				local quantity = drag_state.data.quantity or 1
				local slot = findRawPlayerSlot(drag_state.data)
				if cashSlot.is(drag_state.data) then
					if TARGET_ELEMENT and not IS_CACHEO and not IS_MALETERO and not IS_MOCHILA and not IS_MUEBLE and not IS_DROP_OBJECT then
						cashSlot.askGive(TARGET_ELEMENT, drag_state.data.value)
					elseif exports["crp_notify"] then
						exports["crp_notify"]:AddError("Inventario", "El efectivo solo se entrega en mano.")
					end
					dropped = true
				elseif IS_MALETERO and slot then
					transferWithQuantity(quantity, "¿Cantidad a guardar en el maletero?", function(amount)
						triggerServerEvent("items:giveToMaletero", localPlayer, slot, amount, getMaleteroVehicleId())
					end)
					dropped = true
				elseif IS_DROP_OBJECT then
					refreshDropObject()
					if TARGET_DROP_OBJECT and isElement(TARGET_DROP_OBJECT) and slot then
						transferWithQuantity(quantity, "¿Cantidad a guardar en la caja?", function(amount)
							triggerServerEvent("inventory->giveToDropObject", resourceRoot, TARGET_DROP_OBJECT, slot, amount)
						end)
						dropped = true
					end
				elseif IS_MOCHILA and slot then
					transferWithQuantity(quantity, "¿Cantidad a guardar en la mochila?", function(amount)
						triggerServerEvent("items:giveToMochila", localPlayer, slot, amount)
						setTimer(UpdatePlayerItems, 100, 1)
						setTimer(UpdateMochilaItems, 100, 1)
					end)
					dropped = true
				elseif IS_MUEBLE and slot then
					transferWithQuantity(quantity or 1, "¿Cantidad a guardar en el armario?", function(amount)
						triggerServerEvent("items:giveToMueble", localPlayer, slot, amount)
						setTimer(UpdatePlayerItems, 100, 1)
						setTimer(UpdateMuebleItems, 100, 1)
					end)
					dropped = true
				elseif TARGET_ELEMENT and (not IS_CACHEO or isAdminOnDuty()) and slot then
					transferWithQuantity(quantity, "¿Cuánto pasas al jugador?", function(amount)
						triggerServerEvent("inventory->exchange_from_player", resourceRoot, slot, TARGET_ELEMENT, amount)
					end, drag_state.data)
					dropped = true
				end
			end
			-- si arrastró desde target al panel del jugador (usar drag_state.data = item arrastrado)
			local qx, qy, qw, qh = getAbsRect(inventory_ui.player_background)
			local tx, ty, tw, th = getAbsRect(inventory_ui.target_background)
			local in_player = pointInRect(cursor_x, cursor_y, qx, qy, qw, qh)
			local in_target = pointInRect(cursor_x, cursor_y, tx, ty, tw, th)
			-- Contar como "soltar en jugador" si está sobre el panel jugador O si está en la ventana pero no sobre la caja (arrastró hacia el jugador)
			local takeToPlayer = (drag_state.source == "target") and (in_player or (pointInRect(cursor_x, cursor_y, inventory_ui.x, inventory_ui.y, inventory_ui.width, inventory_ui.height) and not in_target))
			if not dropped and takeToPlayer then
				local d = drag_state.data
				local targetIdx = d and getTargetRowIndex(d)
				local quantity = (d and d.quantity) or countMatchingTargetItems(d)
				if IS_MALETERO and targetIdx then
					transferWithQuantity(quantity, "¿Cantidad a sacar del maletero?", function(amount)
						triggerServerEvent("items:getFromMaletero", localPlayer, targetIdx, amount, getMaleteroVehicleId())
					end, d)
					dropped = true
				elseif IS_DROP_OBJECT and targetIdx then
					refreshDropObject()
					if TARGET_DROP_OBJECT and isElement(TARGET_DROP_OBJECT) then
						transferWithQuantity(quantity, "¿Cantidad a sacar de la caja?", function(amount)
							triggerServerEvent("inventory->getFromDropObject", resourceRoot, TARGET_DROP_OBJECT, targetIdx, amount)
						end)
						dropped = true
					end
				elseif IS_MOCHILA and targetIdx then
					transferWithQuantity(quantity, "¿Cantidad a sacar de la mochila?", function(amount)
						triggerServerEvent("items:getFromMochila", localPlayer, targetIdx, amount)
						setTimer(UpdatePlayerItems, 100, 1)
						setTimer(UpdateMochilaItems, 100, 1)
					end)
					dropped = true
				elseif IS_MUEBLE and targetIdx then
					local quantity = (drag_state.data and drag_state.data.quantity) or countMatchingTargetItems(drag_state.data)
					transferWithQuantity(quantity, "¿Cantidad a sacar del armario?", function(amount)
						triggerServerEvent("items:getFromMueble", localPlayer, targetIdx, amount)
						setTimer(UpdatePlayerItems, 100, 1)
						setTimer(UpdateMuebleItems, 100, 1)
					end)
					dropped = true
				elseif IS_TARGET_MOCHILA and isAdminOnDuty() and targetIdx and TARGET_MOCHILA_ID then
					local quantity = (drag_state.data and drag_state.data.quantity) or countMatchingTargetItems(drag_state.data)
					transferWithQuantity(quantity, "¿Cantidad a retirar de la mochila? (Admin)", function(amount)
						triggerServerEvent("inventory->take_from_target_mochila", resourceRoot, targetIdx, TARGET_ELEMENT, TARGET_MOCHILA_ID, amount)
					end)
					dropped = true
				elseif IS_CACHEO and TARGET_ELEMENT and cashSlot.is(d) and not d.cacheoLocked then
					cashSlot.askSteal(TARGET_ELEMENT)
					dropped = true
				elseif IS_CACHEO and TARGET_ELEMENT and d and not d.cacheoLocked then
					requestCacheoDespojar(d)
					dropped = true
				elseif TARGET_ELEMENT and (not IS_CACHEO or isAdminOnDuty()) then
					local function findRawTargetSlot(data)
						if not data then return false end
						local itemId = data.item
						local valueNorm = normalizeValueByItem(itemId, data.value)
						for i = #target_raw_items, 1, -1 do
							local it = target_raw_items[i]
							if it and it.item == itemId then
								local itValue = normalizeValueByItem(it.item, it.value)
								if itValue == valueNorm then return i end
							end
						end
						return false
					end
					local slot = findRawTargetSlot(drag_state.data)
					if slot then
						transferWithQuantity(quantity, "¿Cantidad a tomar del jugador?", function(amount)
							triggerServerEvent("inventory->exchange_from_target", resourceRoot, slot, TARGET_ELEMENT, amount)
						end)
						dropped = true
					end
				end
			end
			-- soltar fuera del inventario general = tirar o entregar a jugador cercano
			local ix, iy, iw, ih = inventory_ui.x, inventory_ui.y, inventory_ui.width, inventory_ui.height
            if not dropped and drag_state.source == "player" and not pointInRect(cursor_x, cursor_y, ix, iy, iw, ih) then
				-- Si solo hay inventario personal, intentar entregar a un jugador cercano
				local onlyPersonal = not inventory_ui.target_background.visible
				if cashSlot.is(drag_state.data) then
					local targetPlayer = getClosestNearbyPlayer(GIVE_TO_PLAYER_RANGE)
					if targetPlayer then
						cashSlot.askGive(targetPlayer, drag_state.data.value)
					elseif exports["crp_notify"] then
						exports["crp_notify"]:AddError("Inventario", "No hay nadie cerca para entregarle el efectivo.")
					end
					dropped = true
				elseif onlyPersonal then
					local targetPlayer = getClosestNearbyPlayer(GIVE_TO_PLAYER_RANGE)
					if targetPlayer then
						local slot = findRawPlayerSlot(drag_state.data)
						if slot then
							transferWithQuantity(nil, "¿Cuánto pasas al jugador?", function(amount)
								triggerServerEvent("inventory->exchange_from_player", resourceRoot, slot, targetPlayer, amount)
							end, drag_state.data)
							dropped = true
						end
					end
				end
				if not dropped then
					dropPlayerItemOnGround(drag_state.data)
					dropped = true
				end
            end
			drag_state.active = false
			drag_state.data = nil
			drag_state.source = nil
			drag_state.visualIndex = nil
		end
		end
        -- cancelar intención si no se activó
        drag_state.will_start = nil
	end
end, false)

addEventHandler("onClientCharacter", root, function(character)
	if not ui_visible then
		return
	end
	if not character then
		return
	end
	-- Buscador: aceptar texto cuando está enfocado
	if isSearchInputActive() then
		appendSearchText(character)
		cancelEvent()
		return
	end
	if cursor.clicked and cursor.clicked.update_text then
		cursor.clicked:update_text(character)
	end
	if quantity_dialog.visible then
		local ch = tonumber(character)
		if ch ~= nil then
			quantity_dialog:append_digit(ch)
			cancelEvent()
			return
		end
	end
end, true, "high")

addEventHandler("crp_inventory:notice", root, function(title, body)
	if source ~= localPlayer or not CRPInvPushNotice then
		return
	end
	if title == "MUERTE" and type(deathNoticeFresh) == "function" and not deathNoticeFresh() and string.find(tostring(body or ""), "Desconocido", 1, true) == 1 then
		return
	end
	CRPInvPushNotice(title, body)
end)

local deathBlow = nil

function deathNoticeFresh()
	return deathBlow ~= nil and getTickCount() - (deathBlow.tick or 0) < 15000
end
local deathPosted = false
local deathFromEvent = false
local deathTimer = nil

local DEATH_WEAPONS = {
	[0] = "los puños",
	[1] = "un puño americano",
	[2] = "un palo de golf",
	[3] = "una porra",
	[4] = "un cuchillo",
	[5] = "un bate",
	[6] = "una pala",
	[7] = "un taco de billar",
	[8] = "una katana",
	[9] = "una motosierra",
	[22] = "una Colt 45",
	[23] = "una pistola silenciada",
	[24] = "una Desert Eagle",
	[25] = "una escopeta",
	[26] = "una recortada",
	[27] = "una escopeta de combate",
	[28] = "una Uzi",
	[29] = "una MP5",
	[30] = "un AK-47",
	[31] = "una M4",
	[32] = "una Tec-9",
	[33] = "un rifle",
	[34] = "un francotirador",
	[35] = "un lanzacohetes",
	[36] = "un lanzacohetes teledirigido",
	[37] = "un lanzallamas",
	[38] = "una minigun",
	[49] = "un vehículo",
}

local function deathWeaponPhrase(weapon)
	weapon = tonumber(weapon) or 0
	if DEATH_WEAPONS[weapon] then
		return DEATH_WEAPONS[weapon]
	end
	local name = getWeaponNameFromID(weapon)
	if type(name) == "string" and name ~= "" and name ~= "Fist" then
		return name
	end
	return "un arma"
end

local function deathAttackerName(attacker)
	if isElement(attacker) and getElementType(attacker) == "vehicle" then
		attacker = getVehicleOccupant(attacker, 0)
	end
	if isElement(attacker) and getElementType(attacker) == "player" then
		return (getPlayerName(attacker) or "Desconocido"):gsub("_", " ")
	end
	local stored = getElementData(localPlayer, "muerto:killer")
	if type(stored) == "string" and stored ~= "" and stored ~= "Desconocido/A" then
		return stored:gsub("_", " ")
	end
	if isElement(attacker) then
		return "Desconocido"
	end
	return nil
end

local function rememberDeathBlow(attacker, weapon)
	local name = deathAttackerName(attacker)
	if not name or not isElement(attacker) then
		return
	end
	local vx, vy, vz = getElementPosition(localPlayer)
	local ax, ay, az = getElementPosition(attacker)
	deathBlow = {
		name = name,
		weapon = tonumber(weapon) or getPedWeapon(attacker) or 0,
		dist = getDistanceBetweenPoints3D(vx, vy, vz, ax, ay, az) or 0,
		tick = getTickCount(),
	}
end

local function publishDeathNotice()
	deathTimer = nil
	local down = getElementData(localPlayer, "muerto") == true or isPedDead(localPlayer) or deathFromEvent
	if deathPosted or not down or not CRPInvPushNotice then
		return
	end
	local now = getTickCount()
	local blow = deathBlow
	local fresh = blow and now - blow.tick < 15000
	if not fresh or not blow.name or blow.name == "" then
		return
	end
	local name = blow.name
	local weapon = blow.weapon or 0
	local text = name .. " te mató"
	if fresh then
		text = text .. " a " .. math.max(1, math.floor((blow.dist or 0) + 0.5)) .. " m"
	end
	text = text .. " con " .. deathWeaponPhrase(weapon) .. "."
	deathPosted = true
	CRPInvPushNotice("MUERTE", text)
end

local function scheduleDeathNotice()
	if deathPosted or isTimer(deathTimer) then
		return
	end
	deathTimer = setTimer(publishDeathNotice, 400, 1)
end

addEventHandler("onClientPlayerDamage", localPlayer, function(attacker, weapon)
	rememberDeathBlow(attacker, weapon)
end)

addEventHandler("onClientPlayerWasted", localPlayer, function(_, killer, weapon)
	rememberDeathBlow(killer, weapon)
	scheduleDeathNotice()
end)

addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
	if dataName ~= "muerto" and dataName ~= "muerto:killer" then
		return
	end
	if dataName == "muerto:killer" and getElementData(localPlayer, "muerto") == true and deathPosted then
		deathPosted = false
	end
	if getElementData(localPlayer, "muerto") == true then
		scheduleDeathNotice()
	else
		deathPosted = false
		deathFromEvent = false
		if isTimer(deathTimer) then
			killTimer(deathTimer)
			deathTimer = nil
		end
	end
end)

addEvent("onClientMuerto", true)
addEventHandler("onClientMuerto", root, function()
	if source ~= localPlayer then
		return
	end
	deathFromEvent = true
	scheduleDeathNotice()
end)

addEvent("inventory->update_items", true)
addEventHandler("inventory->update_items", resourceRoot, function()
	UpdatePlayerItems()
end)

-- Cuando items sincroniza el inventario (giveToMueble, getFromMueble, etc.), actualizar la UI al instante.
-- setTimer(0) asegura que items_c ya actualizó el caché antes de leer con get()
addEvent("syncItems", true)
addEventHandler("syncItems", root, function()
	if source == localPlayer then
		setTimer(UpdatePlayerItems, 0, 1)
	end
end)

addEvent("inventory->show_target_items", true)
addEventHandler("inventory->show_target_items", resourceRoot, function(target, items, cash)
	if shouldIgnoreStorageOpen() then
		return
	end
	TARGET_ELEMENT = target
	IS_CACHEO = true
	cacheoQuota = {}
	CRP_INV_CACHEO_MONEY = tonumber(cash)
	if isElement(target) and getElementType(target) == "player" then
		triggerServerEvent("crp_inventory:cacheoCash", resourceRoot, target)
		triggerServerEvent("crp_inventory:cacheoQuota", resourceRoot, target)
	end
	cacheoKeyView = nil
	targetSourceRows = nil
	resetCacheoKeyBank()
	if CRPInvCloseStorageKeys then
		CRPInvCloseStorageKeys()
	end
	CRP_INV_STORAGE_TITLE = "CACHEO"
	IS_TARGET_MOCHILA = false
	TARGET_MAIN_ITEMS = nil
	TARGET_MOCHILA_ID = nil
	if not inventory_ui.target_background.visible then
		inventory_ui.target_background.visible = true
		inventory_ui.target_background.tick = getTickCount()
		UpdateInventoryLayout()
	end
	target_max_items = player_max_items
	ToggleUI(true)
	UpdateTargetItems(items)
	if isElement(target) and getElementType(target) == "player" then
		triggerServerEvent("crp_inventory:cacheoKeys", resourceRoot, target, 0)
	end
	if getElementData(localPlayer, "crp_cacheo:plant") == true then
		setPedAnimation(localPlayer, "BOMBER", "BOM_Plant", -1, true, false, false, false)
	end
end)

addEvent("crp_inventory:cacheoCash", true)
addEventHandler("crp_inventory:cacheoCash", resourceRoot, function(amount)
	if not IS_CACHEO then
		return
	end
	CRP_INV_CACHEO_MONEY = tonumber(amount) or 0
end)

addEvent("crp_inventory:cacheoQuota", true)
addEventHandler("crp_inventory:cacheoQuota", resourceRoot, function(rows)
	if not IS_CACHEO then
		return
	end
	cacheoQuota = {}
	if type(rows) == "table" then
		for _, row in pairs(rows) do
			if type(row) == "table" and row.key then
				cacheoQuota[tostring(row.key)] = tonumber(row.left) or 0
			end
		end
	end
	if inventory_ui and inventory_ui.target_background and inventory_ui.target_background.visible then
		UpdateTargetItems(target_raw_items or {})
	end
end)

local function ingestCacheoKeyRows(rows)
	if not IS_CACHEO or type(rows) ~= "table" then
		return
	end
	for _, row in pairs(rows) do
		storeCacheoKeyRow(row)
	end
	if cacheoKeyView ~= 1 and cacheoKeyView ~= 2 then
		return
	end
	if inventory_ui and inventory_ui.target_content then
		inventory_ui.target_content.scroll_y = 0
		inventory_ui.target_content.scroll_to = 0
	end
	UpdateTargetItems(target_raw_items or {})
end

addEvent("crp_inventory:cacheoKeyBank", true)
addEventHandler("crp_inventory:cacheoKeyBank", resourceRoot, ingestCacheoKeyRows)

addEvent("crp_inventory:cacheoKeys", true)
addEventHandler("crp_inventory:cacheoKeys", resourceRoot, function(rows)
	ingestCacheoKeyRows(rows)
end)

addEvent("inventory->show_target_mochila", true)
addEventHandler("inventory->show_target_mochila", resourceRoot, function(items, mochilaID)
	if not TARGET_ELEMENT or not IS_CACHEO then return end
	TARGET_MAIN_ITEMS = {}
	for i, v in ipairs(target_raw_items or {}) do
		TARGET_MAIN_ITEMS[i] = type(v) == "table" and { item = v.item, value = v.value, name = v.name, value2 = v.value2, index = v.index, quantity = v.quantity } or v
	end
	TARGET_MOCHILA_ID = mochilaID
	IS_TARGET_MOCHILA = true
	target_max_items = MOCHILA_MAX_ITEMS
	UpdateTargetItems(items or {})
	inventory_ui.target_content.render_target_need_update = true
end)

addEvent("inventory->update_target_items", true)
addEventHandler("inventory->update_target_items", resourceRoot, function(items)
	UpdateTargetItems(items)
end)

addEvent("inventory->update_drop_items", true)
addEventHandler("inventory->update_drop_items", resourceRoot, function(items)
	UpdateTargetItems(items or {})
	if IS_DROP_OBJECT and (not items or #items == 0) then
		local closedDrop = TARGET_DROP_OBJECT
		IS_DROP_OBJECT = false
		TARGET_DROP_OBJECT = nil
		CRP_INV_STORAGE_TITLE = nil
		if inventory_ui.target_background.visible then
			inventory_ui.target_background.visible = false
			inventory_ui.target_background.tick = getTickCount()
			UpdateInventoryLayout()
		end
		-- Avisar a sistemas externos (crp_ia_npc) para liberar el cuerpo
		if isElement(closedDrop) or closedDrop ~= nil then
			triggerEvent("inventory:dropPanelClosed", localPlayer, closedDrop)
		end
	end
end)

-- onAbrirMochila tipo 2/3: servidor envía lista compacta tras sacar/guardar
addEventHandler("onAbrirMochila", root, function(mochilaID, tipo, sql)
	if source ~= localPlayer then return end
	if type(sql) == "table" then
		lastMochilaSql = sql
	end
	if tipo and (tipo == 2 or tipo == 3) and IS_MOCHILA then
		if type(sql) == "table" then
			UpdateTargetItems(sql)
		else
			UpdateMochilaItems()
		end
		UpdatePlayerItems()
	end
end)

-- onAbrirMueble tipo 2/3: refrescar armario tras sacar/guardar
addEventHandler("onAbrirMueble", root, function(player, muebleID, tipo, sql)
	if player ~= localPlayer then return end
	if type(sql) == "table" then
		lastMuebleSql = sql
	end
	if tipo and (tipo == 2 or tipo == 3) and IS_MUEBLE then
		target_max_items = MUEBLE_MAX_ITEMS
		if type(sql) == "table" then
			UpdateTargetItems(sql)
		else
			UpdateMuebleItems()
		end
		UpdatePlayerItems()
	end
end)

-- El servidor envía onAbrirMaletero al abrir/actualizar maletero (prioridad alta: después de vehicles)
addEventHandler("onAbrirMaletero", root, function(player, vehicleID, tipo, sql)
	if player ~= localPlayer then return end
	local vid = tonumber(vehicleID)
	if not vid then return end
	MALETERO_VEHICLE_ID = vid
	if type(sql) == "table" then
		lastMaleteroSql = normalizeStorageItems(sql)
		lastMaleteroVehicleId = vid
	end
	if maleteroOpenPending and not IS_MALETERO then
		setTimer(function()
			ShowMaleteroItems(true)
		end, 0, 1)
	end
	if IS_MALETERO then
		target_max_items = MALETERO_MAX_ITEMS
		if type(sql) == "table" then
			local items = normalizeStorageItems(sql)
			target_raw_items = items
			UpdateTargetItems(items)
		else
			UpdateMaleteroItems()
		end
		if tipo == 2 or tipo == 3 then
			UpdatePlayerItems()
		end
	end
end, true, "high")

addEventHandler("onClientRestore", root, function()
	UpdateInventoryLayout()
	inventory_ui.player_content.render_target_need_update = true
	inventory_ui.target_content.render_target_need_update = true
end)

addEvent("muebles:forceCerrarArmario", true)
addEventHandler("muebles:forceCerrarArmario", root, function()
	if ui_visible or IS_MUEBLE then
		ToggleUI(false)
	end
end)

addEvent("crp_inventory:onLayoutPrefChanged", false)
addEventHandler("crp_inventory:onLayoutPrefChanged", localPlayer, function()
	if not ui_visible then
		return
	end
	UpdatePlayerItems()
	if inventory_ui.target_background.visible then
		UpdateTargetItems(target_raw_items or {})
	end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	cashSlot.texture()
end)

-- Liberación de recursos DX al detener el resource (colocado al final para evitar nils)
addEventHandler("onClientResourceStop", resourceRoot, function()
	if isElement(cashSlot.tex) then
		destroyElement(cashSlot.tex)
		cashSlot.tex = nil
	end
	setSearchBindsLocked(false)
	unbindKey("m", "down", closeInventoryWithM)
	bindKey("m", "down", "togglecursor")
    if IS_MUEBLE or ui_visible then
        triggerServerEvent("muebles:armarioUIState", resourceRoot, false)
    end
    if textures then
        for _, tx in pairs(textures) do if isElement(tx) then destroyElement(tx) end end
    end
    if fonts then
        for _, ft in pairs(fonts) do if isElement(ft) then destroyElement(ft) end end
    end
    if inventory_ui and inventory_ui.player_content and isElement(inventory_ui.player_content.render_target) then
        destroyElement(inventory_ui.player_content.render_target)
    end
    if inventory_ui and inventory_ui.target_content and isElement(inventory_ui.target_content.render_target) then
        destroyElement(inventory_ui.target_content.render_target)
    end
	if isTimer(visualGridSaveTimer) then
		killTimer(visualGridSaveTimer)
		saveVisualGrid()
	end
end)

loadVisualGrid()