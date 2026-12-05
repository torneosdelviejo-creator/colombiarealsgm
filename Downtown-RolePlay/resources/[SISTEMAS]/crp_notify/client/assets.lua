NotifyAssets = {}

local ICON_SIZE = Settings.Layout.iconSize or 14
local bgSvgCache = {}
local bgTemplate

local function rgbHex(c)
	return string.format("#%02X%02X%02X", c[1] or 0, c[2] or 0, c[3] or 0)
end

local function makeSvg(w, h, markup)
	if type(svgCreate) == "function" then
		return svgCreate(w, h, markup)
	end
	return false
end

local function readResourceFile(relPath)
	if fileExists(relPath) then
		local fh = fileOpen(relPath)
		if fh then
			local data = fileRead(fh, fileGetSize(fh))
			fileClose(fh)
			return data
		end
	end
	return false
end

local function getBgTemplate()
	if bgTemplate then
		return bgTemplate
	end
	bgTemplate = readResourceFile("assets/ui/notify_bg_template.svg")
	if not bgTemplate then
		bgTemplate = [[<svg xmlns="http://www.w3.org/2000/svg" width="__W__" height="__H__" viewBox="0 0 __W__ __H__"><defs><linearGradient id="bg" x1="0.5" y1="0" x2="0.5" y2="1"><stop offset="0%" stop-color="__C1__"/><stop offset="100%" stop-color="__C2__"/></linearGradient></defs><rect width="__W__" height="__H__" rx="__R__" fill="url(#bg)"/><rect x="8" y="5" width="__MW__" height="__MH__" rx="__R2__" fill="#6A6A72" fill-opacity="0.32"/></svg>]]
	end
	return bgTemplate
end

local function loadSvgFile(name)
	local path = "assets/icons/" .. name .. ".svg"
	local raw = readResourceFile(path)
	if raw then
		return makeSvg(ICON_SIZE, ICON_SIZE, raw)
	end
	return false
end

local svgFallbacks = {
	success = [[<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none"><circle cx="12" cy="12" r="9" stroke="#FFFFFF" stroke-width="1.8"/><path d="M7 12.5l3.2 3.2L17 8.5" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>]],
	error = [[<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none"><circle cx="12" cy="12" r="9" stroke="#FFFFFF" stroke-width="1.8"/><path d="M9 9l6 6M15 9l-6 6" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round"/></svg>]],
	warning = [[<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none"><path d="M12 4 21 20H3L12 4Z" stroke="#FFFFFF" stroke-width="1.8" stroke-linejoin="round"/><path d="M12 10v4M12 17v.5" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round"/></svg>]],
	info = [[<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none"><rect x="7" y="2.5" width="10" height="19" rx="2.2" stroke="#FFFFFF" stroke-width="1.7"/><circle cx="12" cy="17.8" r="1.05" fill="#FFFFFF"/><path d="M10 5.4h4" stroke="#FFFFFF" stroke-width="1.5" stroke-linecap="round"/></svg>]],
	default = [[<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none"><path d="M4.5 20V8.2L12 3.6l7.5 4.6V20H4.5Z" stroke="#FFFFFF" stroke-width="1.7" stroke-linejoin="round"/><path d="M10 20v-5.4h4V20" stroke="#FFFFFF" stroke-width="1.7" stroke-linejoin="round"/><path d="M9 10.2h1.2M13.8 10.2H15M9 13.4h1.2M13.8 13.4H15" stroke="#FFFFFF" stroke-width="1.6" stroke-linecap="round"/></svg>]],
	interact = [[<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none"><rect x="5" y="3" width="14" height="18" rx="2" stroke="#FFFFFF" stroke-width="1.8"/><path d="M9 8h6M9 12h4" stroke="#FFFFFF" stroke-width="1.8" stroke-linecap="round"/></svg>]],
	objective = [[<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none"><circle cx="12" cy="12" r="9" stroke="#FFFFFF" stroke-width="1.8"/><circle cx="12" cy="12" r="4" stroke="#FFFFFF" stroke-width="1.8"/><circle cx="12" cy="12" r="1.2" fill="#FFFFFF"/></svg>]],
	timer = [[<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none"><circle cx="12" cy="13" r="8" stroke="#FFFFFF" stroke-width="1.8"/><path d="M12 9v4l2.5 1.5M9 3h6" stroke="#FFFFFF" stroke-width="1.8" stroke-linecap="round"/></svg>]],
	announce = "",
	alert = "",
}

local function normalizeType(notifyType)
	local key = tostring(notifyType or "default"):lower()
	if key == "interact" or key == "objective" or key == "timer" then
		return key
	end
	if Settings.Gradients[key] or Settings.Colors[key:sub(1, 1):upper() .. key:sub(2)] then
		return key
	end
	return key
end

function NotifyAssets.init()
	local sw, sh = guiGetScreenSize()
	local scale = math.min(sw / 1920, sh / 1080)
	if scale < 0.62 then scale = 0.62 end
	if scale > 1 then scale = 1 end

	NotifyAssets.scale = scale
	if NotifyManager then
		NotifyManager.refreshScreen()
	end
	NotifyAssets.fontTitle = dxCreateFont("assets/font/sfprodisplay-bold.ttf", math.max(9, math.floor(12 * scale + 0.5))) or "default-bold"
	NotifyAssets.fontBody = dxCreateFont("assets/font/sfprodisplay-bold.ttf", math.max(8, math.floor(10 * scale + 0.5))) or "default"
	NotifyAssets.fontMini = dxCreateFont("assets/font/sfprodisplay-bold.ttf", math.max(8, math.floor(9 * scale + 0.5))) or "default"
	NotifyAssets.fontCounter = dxCreateFont("assets/font/sfprodisplay-bold.ttf", math.max(8, math.floor(10 * scale + 0.5))) or "default-bold"

	NotifyAssets.icons = {}
	for name in pairs(svgFallbacks) do
		local icon = dxCreateTexture("assets/icons/" .. name .. ".png", "argb", false, "clamp")
		NotifyAssets.icons[name] = (icon and isElement(icon)) and icon or false
	end

	if NotifyAssets.plates then
		for _, tex in pairs(NotifyAssets.plates) do
			if isElement(tex) then
				destroyElement(tex)
			end
		end
	end
	NotifyAssets.plates = {}
	for _, name in ipairs({ "top", "mid", "bottom" }) do
		local tex = dxCreateTexture("assets/ui/plate_" .. name .. ".png", "argb", false, "clamp")
		NotifyAssets.plates[name] = (tex and isElement(tex)) and tex or false
	end

	if Settings.Sound and Settings.Sound.file then
		NotifyAssets.soundFile = Settings.Sound.file
	end
end

local killPlateCache = {}

function NotifyAssets.killPlate(w, h)
	w = math.max(1, math.floor(w + 0.5))
	h = math.max(1, math.floor(h + 0.5))
	local key = w .. "x" .. h
	local cached = killPlateCache[key]
	if cached and isElement(cached) then
		return cached
	end
	local cut = math.max(8, math.min(14, math.floor(math.min(w, h) * 0.22)))
	if cut * 2 >= h then
		cut = math.max(4, math.floor(h / 4))
	end
	local path = string.format(
		"M1 1 H%d L%d %d V%d H%d L1 %d Z",
		w - cut, w - 1, cut, h - 1, cut, h - cut
	)
	local markup = string.format(
		'<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><path d="%s" fill="#121214" stroke="#4A1722" stroke-width="1.25"/></svg>',
		w, h, w, h, path
	)
	local svg = makeSvg(w, h, markup)
	if svg then
		killPlateCache[key] = svg
	end
	return svg
end

local killFrameCache = {}

function NotifyAssets.killIconFrame(size)
	size = math.max(8, math.floor(size + 0.5))
	local key = tostring(size)
	local cached = killFrameCache[key]
	if cached and isElement(cached) then
		return cached
	end
	local cut = math.max(6, math.floor(size * 0.2))
	if cut * 2 >= size then
		cut = math.max(4, math.floor(size / 4))
	end
	local path = string.format(
		"M1.5 1.5 H%d L%d %d V%d H%d L1.5 %d Z",
		size - cut, size - 1.5, cut, size - 1.5, cut, size - cut
	)
	local markup = string.format(
		'<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><path d="%s" fill="#1A0C10" stroke="#EF1C31" stroke-width="2"/></svg>',
		size, size, size, size, path
	)
	local svg = makeSvg(size, size, markup)
	if svg then
		killFrameCache[key] = svg
	end
	return svg
end

function NotifyAssets.drawPlate(x, y, w, h, alpha, postGui)
	local plates = NotifyAssets.plates
	local top = plates and plates.top
	local mid = plates and plates.mid
	local bottom = plates and plates.bottom
	if not (isElement(top) and isElement(mid) and isElement(bottom)) then
		dxDrawRectangle(x, y, w, h, tocolor(9, 11, 15, math.floor(alpha * 0.86)), postGui)
		return
	end
	local cap = math.floor(w * (36 / 800) + 0.5)
	if cap < 8 then cap = 8 end
	if cap * 2 > h then cap = math.floor(h / 2) end
	local color = tocolor(255, 255, 255, alpha)
	dxDrawImage(x, y, w, cap, top, 0, 0, 0, color, postGui)
	local midH = h - cap * 2
	if midH > 0 then
		dxDrawImage(x, y + cap, w, midH, mid, 0, 0, 0, color, postGui)
	end
	dxDrawImage(x, y + h - cap, w, cap, bottom, 0, 0, 0, color, postGui)
end

function NotifyAssets.getIcon(notifyType)
	local key = normalizeType(notifyType)
	return NotifyAssets.icons[key] or NotifyAssets.icons.default
end

function NotifyAssets.getColor(notifyType)
	local key = normalizeType(notifyType)
	local map = {
		success = Settings.Colors.Success,
		error = Settings.Colors.Error,
		warning = Settings.Colors.Warning,
		info = Settings.Colors.Info,
		interact = Settings.Colors.Info,
		objective = Settings.Colors.Info,
		timer = Settings.Colors.Warning,
		default = Settings.Colors.Default,
	}
	return map[key] or Settings.Colors.Default
end

function NotifyAssets.getMessageColor(notifyType)
	local key = normalizeType(notifyType)
	return Settings.MessageColors[key] or Settings.MessageColors.default
end

function NotifyAssets.getGradient(notifyType)
	local key = normalizeType(notifyType)
	return Settings.Gradients[key] or Settings.Gradients.default
end

function NotifyAssets.getBackground(notifyType, w, h, radius)
	if type(svgCreate) ~= "function" then
		return false
	end

	local wf = math.max(1, math.floor(w + 0.5))
	local hf = math.max(1, math.floor(h + 0.5))
	local cut = math.max(8, math.min(12, math.floor(math.min(wf, hf) * 0.16)))
	if cut * 2 >= hf then
		cut = math.max(4, math.floor(hf / 4))
	end
	local cacheKey = wf .. "x" .. hf .. "@" .. cut

	if bgSvgCache[cacheKey] and isElement(bgSvgCache[cacheKey]) then
		return bgSvgCache[cacheKey]
	end

	local path = string.format(
		"M1 1 H%d L%d %d V%d H%d L1 %d Z",
		wf - cut, wf - 1, cut, hf - 1, cut, hf - cut
	)
	local markup = string.format(
		'<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><path d="%s" fill="#090B0F" stroke="#4A1722" stroke-width="1"/></svg>',
		wf, hf, wf, hf, path
	)
	local svg = makeSvg(wf, hf, markup)
	if svg then
		bgSvgCache[cacheKey] = svg
	end
	return svg
end

function NotifyAssets.playSound()
	if not NotifyAssets.soundFile then return end
	local snd = playSound(NotifyAssets.soundFile, false)
	if isElement(snd) then
		setSoundVolume(snd, Settings.Sound.volume or 0.35)
	end
end

function NotifyAssets.destroy()
	for _, icon in pairs(NotifyAssets.icons or {}) do
		if isElement(icon) then
			destroyElement(icon)
		end
	end
	if NotifyAssets.plates then
		for _, tex in pairs(NotifyAssets.plates) do
			if isElement(tex) then
				destroyElement(tex)
			end
		end
	end
	NotifyAssets.plates = nil
	for _, bg in pairs(bgSvgCache) do
		if isElement(bg) then
			destroyElement(bg)
		end
	end
	bgSvgCache = {}
	for _, plate in pairs(killPlateCache) do
		if isElement(plate) then
			destroyElement(plate)
		end
	end
	killPlateCache = {}
	for _, frame in pairs(killFrameCache) do
		if isElement(frame) then
			destroyElement(frame)
		end
	end
	killFrameCache = {}
end
