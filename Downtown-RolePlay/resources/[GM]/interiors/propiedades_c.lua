local sw, sh = guiGetScreenSize()
local sc = math.max(0.78, math.min(sw / 1920, sh / 1080))

local ACCENT = { 239, 28, 49 }
local GREEN = { 34, 219, 119 }
local INK = { 244, 244, 245 }
local MUTED = { 155, 152, 148 }
local LINE = { 74, 23, 34 }
local PANEL = { 9, 9, 11 }
local CARD = { 16, 16, 18 }

local open = false
local anim = 0
local renderOn = false
local data = { sale = {}, mine = {}, money = 0, bank = 0, inactiveMonths = 2 }
local filter = "all"
local viewMode = "sale"
local listScroll = 0
local listMaxScroll = 0
local listTrackY, listTrackH, listThumbY, listThumbH = 0, 1, 0, 1
local listRT
local listRTW, listRTH = 0, 0
local openSec = { true, true, false }
local scroll = { 0, 0, 0 }
local selected
local pending
local hits = {}
local listRects = {}
local wasFrozen = false
local wantOpen = false
local wheelBound = false
local gpsRenderOn = false
local px, py = 16, 18
local dragging
local dragOffX, dragOffY = 0, 0
local clickMoved = false
local fonts = {}
local roundCache = {}
local icons = {}
local lastTick = 0

local preview = {
	on = false,
	yaw = 28,
	pitch = 16,
	dist = 8.5,
	auto = true,
	drag = false,
	lastX = 0,
	lastY = 0,
	ix = 0, iy = 0, iz = 0, iint = 0,
	px = 0, py = 0,
	follow = true,
}
local savedCam

local gps = { segsX = {}, segsY = {}, segsZ = {}, n = 0 }
local GPS_COL = tocolor(239, 28, 49, 220)
local GPS_END = tocolor(34, 219, 119, 220)

local function fs(n)
	return math.max(9, math.floor(n * sc + 0.5))
end

local function col(rgb, a)
	return tocolor(rgb[1], rgb[2], rgb[3], a or 255)
end

local function money(n)
	n = math.floor(tonumber(n) or 0)
	local neg = n < 0
	n = math.abs(n)
	local s = tostring(n)
	local k
	while true do
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		if k == 0 then
			break
		end
	end
	return (neg and "-$" or "$") .. s:gsub(",", ".")
end

local function tipoName(t)
	t = tonumber(t)
	if t == 1 then return "Casa"
	elseif t == 2 then return "Negocio"
	elseif t == 3 then return "Alquiler"
	elseif t == 0 then return "Interior"
	end
	return "Interior"
end

local function ensureFonts()
	if fonts.title then
		return
	end
	local function mk(size)
		local f
		pcall(function() f = dxCreateFont("RobotoL.ttf", size) end)
		if not f then
			pcall(function() f = dxCreateFont(":items/font/sfprodisplay-bold.ttf", size) end)
		end
		return f or "default-bold"
	end
	fonts.title = mk(fs(15))
	fonts.sec = mk(fs(12))
	fonts.body = mk(fs(11))
	fonts.small = mk(fs(10))
	fonts.big = mk(fs(18))
end

local function rounded(x, y, w, h, radius, color)
	local cut = math.floor(math.min(radius or 8, math.max(4, math.min(w, h) * 0.22)))
	if w < cut * 2 or h < cut * 2 then
		dxDrawRectangle(x, y, w, h, color, true)
		return
	end
	dxDrawRectangle(x, y, w - cut, h - cut, color, true)
	dxDrawRectangle(x + cut, y + h - cut, w - cut, cut, color, true)
	dxDrawRectangle(x + w - cut, y + cut, cut, h - cut, color, true)
end

local ICON_SVG = {
	house = '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32"><path fill="#FFF" d="M16 5 L29 16 h-4 v11 H7 V16 H3 Z M12 27 V19 h8 v8 Z"/></svg>',
	pin = '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32"><path fill="#FFF" d="M16 3 c-6 0-10 5-10 11 0 8 10 15 10 15 s10-7 10-15 c0-6-4-11-10-11 zm0 15 a4 4 0 1 1 0-8 a4 4 0 1 1 0 8z"/></svg>',
	tag = '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32"><path fill="#FFF" d="M4 18 L18 4 h10 v10 L14 28 Z M24 8 a2 2 0 1 1 0 0.1"/></svg>',
	cube = '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32"><path fill="#FFF" d="M16 4 L28 10 v12 L16 28 L4 22 V10 Z M16 6.5 L6.5 11.2 L16 16.2 L25.5 11.2 Z M6.2 13.2 L6.2 20.8 L15 26 V17 Z M25.8 13.2 L17 17 v9 l8.8-5.2 Z"/></svg>',
	chev = '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32"><path fill="#FFF" d="M10 12 l6 8 6-8"/></svg>',
	close = '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32"><path fill="#FFF" d="M8 10 L10 8 L24 22 L22 24 Z"/><path fill="#FFF" d="M22 8 L24 10 L10 24 L8 22 Z"/></svg>',
	lock = '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32"><path fill="#FFF" d="M10 14 h12 v12 H10 Z M12 14 V10 a4 4 0 0 1 8 0 v4"/></svg>',
	search = '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32"><circle cx="14" cy="14" r="7" fill="none" stroke="#FFF" stroke-width="3"/><path d="M19 19 L26 26" stroke="#FFF" stroke-width="3"/></svg>',
}

local function ensureIcons()
	if icons.house then
		return
	end
	if type(svgCreate) ~= "function" then
		return
	end
	for name, raw in pairs(ICON_SVG) do
		icons[name] = svgCreate(32, 32, raw)
	end
end

local function icon(name, x, y, s, color)
	local tex = icons[name]
	if tex and isElement(tex) then
		dxDrawImage(x, y, s, s, tex, 0, 0, 0, color, true)
	else
		dxDrawRectangle(x + s * 0.25, y + s * 0.25, s * 0.5, s * 0.5, color, true)
	end
end

local function cursorPos()
	if not isCursorShowing() then
		return
	end
	local cx, cy = getCursorPosition()
	if not cx then
		return
	end
	return cx * sw, cy * sh
end

local function over(x, y, w, h)
	local cx, cy = cursorPos()
	if not cx then
		return false
	end
	return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

local function hit(id, x, y, w, h, extra)
	hits[#hits + 1] = { id = id, x = x, y = y, w = w, h = h, extra = extra }
	return over(x, y, w, h)
end

local function panelSize()
	return math.floor(520 * sc), math.floor(620 * sc)
end

local function placeUnderChat()
	local w, h = panelSize()
	local base = math.max(0.7, math.min(1.35, math.min(sw / 1920, sh / 1080)))
	local chatH = math.floor(320 * base + 0.5)
	local margin = math.max(8, math.floor(28 * base + 0.5))
	px = margin
	py = margin + chatH + math.floor(12 * sc)
	if py + h > sh - 8 then
		py = math.max(8, sh - h - 8)
	end
end

local concealed

local function revealPreviewBody()
	if isElement(localPlayer) then
		setElementData(localPlayer, "propiedades:preview", false, false)
	end
	if not concealed then
		return
	end
	if isElement(localPlayer) then
		local alpha = concealed and concealed.ped or 255
		if alpha < 1 then
			alpha = 255
		end
		setElementAlpha(localPlayer, alpha)
	end
	for el, alpha in pairs(concealed.objs) do
		if isElement(el) then
			setElementAlpha(el, alpha or 255)
		end
	end
	concealed = nil
end

local function concealPreviewBody()
	if not isElement(localPlayer) then
		return
	end
	if not concealed then
		concealed = { ped = getElementAlpha(localPlayer), objs = {} }
	end
	setElementAlpha(localPlayer, 0)
	setPedWeaponSlot(localPlayer, 0)
	local stuck = getAttachedElements(localPlayer)
	if stuck then
		for i = 1, #stuck do
			local el = stuck[i]
			if isElement(el) then
				if concealed.objs[el] == nil then
					concealed.objs[el] = getElementAlpha(el)
				end
				setElementAlpha(el, 0)
			end
		end
	end
end

local function restoreCamera()
	revealPreviewBody()
	preview.on = false
	preview.drag = false
	setCameraTarget(localPlayer)
	setCameraInterior(getElementInterior(localPlayer) or 0)
	triggerServerEvent("propiedades:previewEnd", localPlayer, wasFrozen == true)
	savedCam = nil
end

addEventHandler("onClientPreRender", root, function()
	if preview.on then
		concealPreviewBody()
	end
end, false, "low")

local function startPreview(item)
	if not open or not item then
		return
	end
	if not concealed then
		concealed = { ped = getElementAlpha(localPlayer), objs = {} }
	end
	preview.on = false
	setElementData(localPlayer, "propiedades:preview", true, false)
	triggerServerEvent("propiedades:preview", localPlayer, item.id)
	if preview.follow then
		local w = panelSize()
		preview.px = px + w + 18 * sc
		preview.py = py + 70 * sc
	end
end

local function applyPreviewCam()
	if not preview.on then
		return
	end
	local radY = math.rad(preview.yaw)
	local radP = math.rad(preview.pitch)
	local dist = preview.dist
	local cx = preview.ix + math.cos(radP) * math.sin(radY) * dist
	local cy = preview.iy + math.cos(radP) * math.cos(radY) * dist
	local cz = preview.iz + 1.05 + math.sin(radP) * dist * 0.45
	setCameraMatrix(cx, cy, cz, preview.ix, preview.iy, preview.iz + 0.62)
end

local function previewBox()
	local w, h = 560 * sc, 360 * sc
	return preview.px, preview.py, w, h
end

local function setRadarGps(x, y, z)
	local res = getResourceFromName("sistema-radarT")
	if res and getResourceState(res) == "running" then
		pcall(function()
			exports["sistema-radarT"]:createGPSRoute(localPlayer, x, y, z or 0)
		end)
	end
end

local function clearRadarGps()
	local res = getResourceFromName("sistema-radarT")
	if res and getResourceState(res) == "running" then
		pcall(function()
			exports["sistema-radarT"]:clearRadarRoute()
		end)
	end
end

local function clearGps()
	if isElement(gps.blip) then
		destroyElement(gps.blip)
	end
	gps.blip, gps.target, gps.n = nil, nil, 0
	if isTimer(gps.timer) then
		killTimer(gps.timer)
		gps.timer = nil
	end
	clearRadarGps()
	setGpsRender(false)
end

local function rebuildGps()
	gps.n = 0
	if not gps.target then
		return
	end
	local dx, dy, dz = gps.target.x, gps.target.y, gps.target.z
	local veh = getPedOccupiedVehicle(localPlayer)
	local px_, py_, pz_
	if veh then
		px_, py_, pz_ = getElementPosition(veh)
	else
		px_, py_, pz_ = getElementPosition(localPlayer)
	end
	local dist3 = getDistanceBetweenPoints3D(px_, py_, pz_, dx, dy, dz)
	if dist3 < 8 then
		clearGps()
		return
	end
	local dist2 = getDistanceBetweenPoints2D(px_, py_, dx, dy)
	local n = dist2 < 40 and 6 or (dist2 < 120 and 8 or 10)
	local probeZ = math.max(pz_, dz) + 12
	for i = 1, n do
		local t = i / n
		local x = px_ + (dx - px_) * t
		local y = py_ + (dy - py_) * t
		local gz = getGroundPosition(x, y, probeZ)
		if type(gz) ~= "number" or gz < -50 then
			gz = pz_ + (dz - pz_) * t
		end
		gps.segsX[i], gps.segsY[i], gps.segsZ[i] = x, y, gz + 0.22
	end
	gps.n = n
end

local function setGps(x, y, z, name)
	clearGps()
	gps.target = { x = x, y = y, z = z, name = name }
	gps.blip = createBlip(x, y, z, 31, 2, 80, 255, 120, 255, 0, 99999)
	setRadarGps(x, y, z)
	rebuildGps()
	if not isTimer(gps.timer) then
		gps.timer = setTimer(rebuildGps, 420, 0)
	end
	setGpsRender(not open)
end

local function drawGpsLine()
	if gps.n < 1 then
		return
	end
	local veh = getPedOccupiedVehicle(localPlayer)
	local px_, py_, pz_
	if veh then
		px_, py_, pz_ = getElementPosition(veh)
	else
		px_, py_, pz_ = getElementPosition(localPlayer)
	end
	dxDrawLine3D(px_, py_, pz_ + 0.32, gps.segsX[1], gps.segsY[1], gps.segsZ[1], GPS_COL, 4.2)
	for i = 1, gps.n - 1 do
		dxDrawLine3D(gps.segsX[i], gps.segsY[i], gps.segsZ[i], gps.segsX[i + 1], gps.segsY[i + 1], gps.segsZ[i + 1], GPS_COL, 4.2)
	end
	local i = gps.n
	dxDrawLine3D(gps.segsX[i], gps.segsY[i], gps.segsZ[i], gps.segsX[i], gps.segsY[i], gps.segsZ[i] + 1.6, GPS_END, 2.6)
end

function setGpsRender(on)
	on = on == true
	if on == gpsRenderOn then
		return
	end
	gpsRenderOn = on
	if on then
		addEventHandler("onClientRender", root, drawGpsLine, true, "low-5")
	else
		removeEventHandler("onClientRender", root, drawGpsLine)
	end
end

local function filteredSale()
	local out = {}
	for _, it in ipairs(data.sale or {}) do
		local ok = true
		if filter == "sale" then
			ok = it.status == "sale"
		elseif filter == "inactive" then
			ok = it.status == "inactive"
		elseif filter == "casa" then
			ok = tonumber(it.tipo) == 1
		elseif filter == "negocio" then
			ok = tonumber(it.tipo) == 2
		end
		if ok then
			out[#out + 1] = it
		end
	end
	return out
end

local function listFor(sec)
	if sec == 1 then
		return filteredSale()
	end
	return data.mine or {}
end

local ui = {}

local function loadUi()
	if ui.ready then
		return
	end
	local root = "files/ui/"
	local function tex(path)
		local image = dxCreateTexture(path, "argb", false, "clamp")
		return (image and isElement(image)) and image or false
	end
	ui.dialog = tex(root .. "dialog.png")
	ui.field = tex(root .. "field.png")
	ui.fieldOn = tex(root .. "field_on.png")
	ui.chip = tex(root .. "chip.png")
	ui.chipOn = tex(root .. "chip_on.png")
	ui.chipOk = tex(root .. "chip_ok.png")
	ui.house = tex(root .. "icons/house.png")
	ui.close = tex(root .. "icons/close.png")
	ui.up = tex(root .. "icons/chevron_up.png")
	ui.down = tex(root .. "icons/chevron_down.png")
	ui.map = tex(root .. "icons/map.png")
	ui.title = dxCreateFont(root .. "bold.ttf", fs(15), false, "cleartype") or "default-bold"
	ui.body = dxCreateFont(root .. "regular.ttf", fs(11), false, "cleartype") or "default"
	ui.small = dxCreateFont(root .. "regular.ttf", fs(10), false, "cleartype") or "default"
	ui.ready = true
end

local function paint(image, x, y, w, h, color, post)
	if isElement(image) then
		dxDrawImage(x, y, w, h, image, 0, 0, 0, color or tocolor(255, 255, 255, 255), post ~= false)
	end
end

local function activeItems()
	if viewMode == "sell" then
		local out = {}
		for _, it in ipairs(data.mine or {}) do
			if it.sellable ~= false then
				out[#out + 1] = it
			end
		end
		return out
	end
	if viewMode == "mine" then
		return data.mine or {}
	end
	return filteredSale()
end

local function drawPanel()
	loadUi()
	hits = {}
	listRects = {}
	local w, h = panelSize()
	local x = math.floor(px)
	local y = math.floor(py)
	paint(ui.dialog, x, y, w, h, tocolor(255, 255, 255, 168))

	if preview.on then
		hit("orbit", 0, 0, sw, sh, "3d")
		hit("panel", x, y, w, h)
	end
	hit("header", x, y, w - 48 * sc, 64 * sc)
	dxDrawText("PROPIEDADES", x + 28 * sc, y + 16 * sc, x + w, y + 38 * sc, col(INK), 1, ui.title, "left", "center", false, false, true)
	dxDrawText("MARGEN " .. tostring(data.inactiveMonths or 5) .. " MESES", x + 28 * sc, y + 38 * sc, x + w, y + 56 * sc, col(ACCENT), 1, ui.small, "left", "center", false, false, true)
	local close = { x = x + w - 46 * sc, y = y + 18 * sc, w = 24 * sc, h = 24 * sc }
	local closeHot = hit("close", close.x, close.y, close.w, close.h)
	paint(ui.close, close.x, close.y, close.w, close.h, closeHot and col(ACCENT) or col(INK))

	local tabs = {
		{ "sale", "INACTIVAS" },
		{ "mine", "MIS PROPIEDADES" },
		{ "sell", "VENDER" },
	}
	local tabX = x + 22 * sc
	local tabY = y + 68 * sc
	local tabW, tabH = 148 * sc, 26 * sc
	for _, tab in ipairs(tabs) do
		local on = viewMode == tab[1]
		local hot = hit("view", tabX, tabY, tabW, tabH, tab[1])
		paint(on and ui.chipOn or ui.chip, tabX, tabY, tabW, tabH)
		dxDrawText(tab[2], tabX, tabY, tabX + tabW, tabY + tabH, on and col(INK) or col(MUTED), 1, ui.small, "center", "center", true, false, true)
		tabX = tabX + tabW + 8 * sc
	end

	local listY = y + 108 * sc
	if viewMode == "sale" then
		local chips = {
			{ "all", "TODOS" },
			{ "inactive", "INACTIVOS" },
			{ "casa", "CASAS" },
			{ "negocio", "NEGOCIOS" },
		}
		local chipX = x + 22 * sc
		local chipY = y + 102 * sc
		local chipW = 108 * sc
		for _, c in ipairs(chips) do
			local on = filter == c[1]
			hit("filter", chipX, chipY, chipW, 22 * sc, c[1])
			paint(on and ui.chipOn or ui.chip, chipX, chipY, chipW, 22 * sc)
			dxDrawText(c[2], chipX, chipY, chipX + chipW, chipY + 22 * sc, on and col(INK) or col(MUTED), 1, ui.small, "center", "center", true, false, true)
			chipX = chipX + chipW + 8 * sc
		end
		listY = y + 136 * sc
	end

	local items = activeItems()
	local rowH = 72 * sc
	local stride = rowH + 8 * sc
	local rowW = w - 48 * sc
	local listH = math.max(rowH, (y + h - 48 * sc) - listY)
	local contentH = math.max(stride, #items * stride)
	listMaxScroll = math.max(0, contentH - listH)
	if listScroll > listMaxScroll then listScroll = listMaxScroll end
	if listScroll < 0 then listScroll = 0 end
	listRects[1] = { x = x + 16 * sc, y = listY, w = rowW, h = listH }

	local rtW, rtH = math.max(1, math.floor(rowW)), math.max(1, math.floor(listH))
	if not isElement(listRT) or listRTW ~= rtW or listRTH ~= rtH then
		if isElement(listRT) then destroyElement(listRT) end
		listRT = dxCreateRenderTarget(rtW, rtH, true)
		listRTW, listRTH = rtW, rtH
	end
	if isElement(listRT) then
		dxSetRenderTarget(listRT, true)
		if #items == 0 then
			dxDrawText("NADA EN ESTA LISTA.", 0, 24 * sc, rtW, 60 * sc, col(MUTED), 1, ui.body, "center", "center", false, false, false)
		end
		for i = 1, #items do
			local it = items[i]
			local ry = (i - 1) * stride - listScroll
			if ry + rowH >= 0 and ry <= listH then
				local sel = selected and tonumber(selected.id) == tonumber(it.id)
				paint(sel and ui.fieldOn or ui.field, 0, ry, rowW - 8 * sc, rowH, nil, false)
				paint(ui.house, 12 * sc, ry + 22 * sc, 26 * sc, 26 * sc, col(ACCENT), false)
				dxDrawText((it.name or "INTERIOR"):upper(), 48 * sc, ry + 8 * sc, rowW - 200 * sc, ry + 30 * sc, col(INK), 1, ui.body, "left", "center", true, false, false)
				local space = it.space and it.space:upper() or tipoName(it.tipo):upper()
				local sub = space .. "  ·  ID " .. tostring(it.id)
				if it.status == "inactive" then
					sub = "INACTIVO  ·  " .. tostring(it.owner or "DUEÑO"):upper()
				end
				dxDrawText(sub, 48 * sc, ry + 28 * sc, rowW * 0.58, ry + 46 * sc, col(MUTED), 1, ui.small, "left", "center", true, false, false)
				local priceLabel, priceCol = money(it.pay or it.price), INK
				if it.sellable == false then
					priceLabel, priceCol = "NO SE VENDE", MUTED
				elseif viewMode == "sell" then
					priceLabel, priceCol = "RECIBES " .. money(it.refund), GREEN
				end
				dxDrawText(priceLabel, 48 * sc, ry + 44 * sc, 230 * sc, ry + 66 * sc, col(priceCol), 1, ui.small, "left", "center", true, false, false)
				local bw, bh = 92 * sc, 24 * sc
				local bx = rowW - 8 * sc - bw - 10 * sc
				local by = ry + (rowH - bh) / 2
				local screenY = listY + ry
				local function shown(sy, sh)
					return sy >= listY and sy + sh <= listY + listH
				end
				if shown(screenY, rowH) then
					hit("card", x + 16 * sc, math.max(screenY, listY), rowW - 8 * sc, math.min(rowH, listY + listH - math.max(screenY, listY)), it.id)
				end
				local locHot = shown(screenY + (rowH - bh) / 2, bh) and hit("locate", x + 16 * sc + bx, screenY + (rowH - bh) / 2, bw, bh, it.id)
				paint(locHot and ui.chipOn or ui.chip, bx, by, bw, bh, nil, false)
				dxDrawText("LOCALIZAR", bx, by, bx + bw, by + bh, col(INK), 1, ui.small, "center", "center", false, false, false)
				if viewMode ~= "mine" and it.sellable ~= false then
					local b2 = bx - bw - 8 * sc
					if viewMode == "sale" then
						local armed = pending and pending.kind == "buy" and tonumber(pending.id) == tonumber(it.id)
						local hot = shown(screenY + (rowH - bh) / 2, bh) and hit("buy", x + 16 * sc + b2, screenY + (rowH - bh) / 2, bw, bh, it.id)
						paint((hot or armed) and ui.chipOn or ui.chip, b2, by, bw, bh, nil, false)
						dxDrawText(armed and "CONFIRMAR" or (it.status == "inactive" and "RECLAMAR" or "COMPRAR"), b2, by, b2 + bw, by + bh, col(INK), 1, ui.small, "center", "center", true, false, false)
					elseif viewMode == "sell" then
						local armed = pending and pending.kind == "sell" and tonumber(pending.id) == tonumber(it.id)
						local hot = shown(screenY + (rowH - bh) / 2, bh) and hit("sell", x + 16 * sc + b2, screenY + (rowH - bh) / 2, bw, bh, it.id)
						paint((hot or armed) and ui.chipOk or ui.chip, b2, by, bw, bh, nil, false)
						dxDrawText(armed and "CONFIRMAR" or "VENDER", b2, by, b2 + bw, by + bh, armed and tocolor(9, 9, 11, 255) or col(INK), 1, ui.small, "center", "center", true, false, false)
					end
				end
			end
		end
		dxSetRenderTarget()
		dxDrawImage(x + 16 * sc, listY, rtW, rtH, listRT, 0, 0, 0, tocolor(255, 255, 255, 255), true)
	end

	local trackX = x + w - 18 * sc
	local trackW = 4 * sc
	listTrackY, listTrackH = listY, listH
	dxDrawRectangle(trackX, listY, trackW, listH, tocolor(74, 23, 34, 160), true)
	if listMaxScroll > 0 then
		listThumbH = math.max(36 * sc, listH * (listH / contentH))
		listThumbY = listY + (listH - listThumbH) * (listScroll / listMaxScroll)
		dxDrawRectangle(trackX - 1, listThumbY, trackW + 2, listThumbH, tocolor(239, 28, 49, 230), true)
		hit("scroll", trackX - 8 * sc, listThumbY, trackW + 16 * sc, listThumbH)
	else
		listThumbY, listThumbH = listY, listH
	end
	dxDrawText(#items .. " PROPIEDADES", x + 180 * sc, y + h - 36 * sc, x + w - 22 * sc, y + h - 14 * sc, col(MUTED), 1, ui.small, "right", "center", false, false, true)
	dxDrawText("EFECTIVO  " .. money(data.money), x + 22 * sc, y + h - 36 * sc, x + w - 22 * sc, y + h - 14 * sc, col(GREEN), 1, ui.body, "left", "center", false, false, true)
end

local function findItem(id)
	id = tonumber(id)
	for _, it in ipairs(data.sale or {}) do
		if tonumber(it.id) == id then
			return it
		end
	end
	for _, it in ipairs(data.mine or {}) do
		if tonumber(it.id) == id then
			return it
		end
	end
end

local function closePanel()
	if not open and anim <= 0 then
		return
	end
	open = false
	wantOpen = false
	pending = nil
	restoreCamera()
	showCursor(false)
	if wheelBound then
		unbindKey("mouse_wheel_up", "down", onWheelUp)
		unbindKey("mouse_wheel_down", "down", onWheelDown)
		wheelBound = false
	end
	setGpsRender(gps.target ~= nil)
end

local function setRender(on)
	on = on == true
	if on == renderOn then
		return
	end
	renderOn = on
	if on then
		addEventHandler("onClientRender", root, onRender, true, "low-5")
		addEventHandler("onClientClick", root, onClick)
		addEventHandler("onClientCursorMove", root, onCursorMove)
		addEventHandler("onClientKey", root, onKey)
	else
		removeEventHandler("onClientRender", root, onRender)
		removeEventHandler("onClientClick", root, onClick)
		removeEventHandler("onClientCursorMove", root, onCursorMove)
		removeEventHandler("onClientKey", root, onKey)
	end
end

function onWheelUp()
	if not open then
		return
	end
	local w, h = panelSize()
	if preview.on and not over(px, py, w, h) then
		preview.dist = math.max(1.4, preview.dist - 0.35)
		preview.auto = false
		return
	end
	if over(px, py, w, h) then
		listScroll = math.max(0, listScroll - 64 * sc)
	end
end

function onWheelDown()
	if not open then
		return
	end
	local w, h = panelSize()
	if preview.on and not over(px, py, w, h) then
		preview.dist = math.min(5.4, preview.dist + 0.35)
		preview.auto = false
		return
	end
	if over(px, py, w, h) then
		listScroll = math.min(listMaxScroll, listScroll + 64 * sc)
	end
end

function onRender()
	local now = getTickCount()
	local dt = math.min(0.05, (now - (lastTick == 0 and now or lastTick)) / 1000)
	lastTick = now

	local target = open and 1 or 0
	if anim < target then
		anim = math.min(1, anim + dt * 6.2)
	elseif anim > target then
		anim = math.max(0, anim - dt * 7.2)
	if anim <= 0 then
		if preview.on then
			restoreCamera()
		end
		setRender(false)
		return
	end
	end

	if preview.on then
		concealPreviewBody()
		if preview.auto and not preview.drag then
			preview.yaw = (preview.yaw + dt * 18) % 360
		end
		applyPreviewCam()
	end

	if anim > 0 then
		drawPanel()
	end
end

local function hitAt(cx, cy)
	for i = #hits, 1, -1 do
		local hrec = hits[i]
		if cx >= hrec.x and cx <= hrec.x + hrec.w and cy >= hrec.y and cy <= hrec.y + hrec.h then
			return hrec
		end
	end
end

function onClick(btn, state, cx, cy)
	if btn ~= "left" or anim < 0.8 then
		return
	end
	if state == "down" then
		clickMoved = false
		local hrec = hitAt(cx, cy)
		if hrec and hrec.id == "header" then
			dragging = "panel"
			dragOffX, dragOffY = cx - px, cy - py
			return
		end
		if hrec and hrec.id == "prevdrag" then
			dragging = "preview"
			dragOffX, dragOffY = cx - preview.px, cy - preview.py
			preview.follow = false
			return
		end
		if hrec and hrec.id == "orbit" then
			preview.drag = true
			preview.auto = false
			preview.lastX, preview.lastY = cx, cy
			return
		end
		if hrec and hrec.id == "scroll" then
			dragging = "scroll"
			dragOffY = cy - listThumbY
			return
		end
		return
	end

	if dragging then
		dragging = nil
		if clickMoved then
			return
		end
	end
	if preview.drag then
		preview.drag = false
		if clickMoved then
			return
		end
	end

	local hrec = hitAt(cx, cy)
	if not hrec then
		return
	end
	if hrec.id == "close" then
		closePanel()
	elseif hrec.id == "filter" then
		filter = hrec.extra
		listScroll = 0
	elseif hrec.id == "view" then
		viewMode = hrec.extra
		listScroll = 0
	elseif hrec.id == "card" then
		local it = findItem(hrec.extra)
		if it then
			selected = it
			startPreview(it)
		end
	elseif hrec.id == "locate" then
		local it = findItem(hrec.extra)
		if it then
			selected = it
			startPreview(it)
			triggerServerEvent("propiedades:locate", localPlayer, it.id)
		end
	elseif hrec.id == "buy" then
		local it = findItem(hrec.extra)
		if not it then
			return
		end
		selected = it
		startPreview(it)
		if pending and pending.kind == "buy" and tonumber(pending.id) == tonumber(it.id) then
			pending = nil
			triggerServerEvent("propiedades:buy", localPlayer, it.id)
		else
			pending = { kind = "buy", id = it.id }
			local due = tonumber(it.pay) or tonumber(it.price) or 0
			local verb = it.status == "inactive" and "Reclamar" or "Comprar"
			local note = "Pulsa " .. verb .. " otra vez para confirmar " .. money(due) .. "."
			if due > 0 and due < (tonumber(it.price) or 0) then
				note = note:sub(1, -2) .. " (VIP)."
			end
			outputChatBox(note, 255, 180, 80)
		end
	elseif hrec.id == "sell" then
		local it = findItem(hrec.extra)
		if not it then
			return
		end
		selected = it
		startPreview(it)
		if pending and pending.kind == "sell" and tonumber(pending.id) == tonumber(it.id) then
			pending = nil
			triggerServerEvent("propiedades:sell", localPlayer, it.id)
		else
			pending = { kind = "sell", id = it.id }
			outputChatBox("Confirma de nuevo para vender y recibir " .. money(it.refund) .. ".", 255, 180, 80)
		end
	end
end

function onCursorMove(_, _, cx, cy)
	if dragging == "panel" then
		clickMoved = true
		px = math.max(6, math.min(sw - 120, cx - dragOffX))
		py = math.max(6, math.min(sh - 120, cy - dragOffY))
		if preview.follow and preview.on then
			local w = panelSize()
			preview.px = px + w + 18 * sc
			preview.py = py + 70 * sc
		end
	elseif dragging == "preview" then
		clickMoved = true
		preview.px = math.max(6, math.min(sw - 200, cx - dragOffX))
		preview.py = math.max(6, math.min(sh - 160, cy - dragOffY))
	elseif dragging == "scroll" then
		clickMoved = true
		local travel = listTrackH - listThumbH
		if travel > 1 and listMaxScroll > 0 then
			local t = (cy - dragOffY - listTrackY) / travel
			listScroll = math.max(0, math.min(listMaxScroll, t * listMaxScroll))
		end
	elseif preview.drag then
		clickMoved = true
		local dx = cx - preview.lastX
		local dy = cy - preview.lastY
		preview.yaw = (preview.yaw + dx * 0.35) % 360
		preview.pitch = math.max(-4, math.min(28, preview.pitch + dy * 0.18))
		preview.lastX, preview.lastY = cx, cy
	end
end

function onKey(key, down)
	if not down or not open then
		return
	end
	if key == "escape" then
		closePanel()
		cancelEvent()
	end
end

local function openPanel()
	placeUnderChat()
	wantOpen = true
	open = true
	anim = math.max(anim, 0.02)
	wasFrozen = isElementFrozen(localPlayer)
	setElementFrozen(localPlayer, true)
	showCursor(true)
	setGpsRender(false)
	if not wheelBound then
		bindKey("mouse_wheel_up", "down", onWheelUp)
		bindKey("mouse_wheel_down", "down", onWheelDown)
		wheelBound = true
	end
	setRender(true)
	triggerServerEvent("propiedades:request", localPlayer)
end

addEvent("propiedades:data", true)
addEventHandler("propiedades:data", root, function(payload)
	if not wantOpen and not open then
		return
	end
	data = payload or data
	data.sale = data.sale or {}
	data.mine = data.mine or {}
	openSec[2] = true
	if selected then
		local fresh = findItem(selected.id)
		if fresh then
			selected = fresh
		else
			selected = nil
			restoreCamera()
		end
	end
	if not selected then
		local insideId = tonumber(data.insideId)
		if insideId and insideId > 0 then
			local it = findItem(insideId)
			if it then
				selected = it
				startPreview(it)
			end
		end
	end
	showCursor(true)
	setRender(true)
end)

addEvent("propiedades:previewGo", true)
addEventHandler("propiedades:previewGo", root, function(info)
	if type(info) ~= "table" or not open then
		preview.on = false
		setCameraTarget(localPlayer)
		triggerServerEvent("propiedades:previewEnd", localPlayer, wasFrozen == true)
		return
	end
	preview.on = true
	preview.ix = tonumber(info.ix) or 0
	preview.iy = tonumber(info.iy) or 0
	preview.iz = tonumber(info.iz) or 0
	preview.iint = tonumber(info.iint) or 0
	preview.yaw = (tonumber(info.heading) or 0) + 155
	preview.pitch = 7
	preview.dist = (preview.iint == 0) and 4.2 or 2.55
	preview.auto = true
	concealPreviewBody()
	setCameraInterior(preview.iint)
	applyPreviewCam()
end)

addEvent("propiedades:previewBack", true)
addEventHandler("propiedades:previewBack", root, function(interior)
	preview.on = false
	preview.drag = false
	revealPreviewBody()
	setCameraTarget(localPlayer)
	setCameraInterior(tonumber(interior) or getElementInterior(localPlayer) or 0)
end)

addEvent("propiedades:gps", true)
addEventHandler("propiedades:gps", root, function(x, y, z, name)
	if x then
		setGps(x, y, z, name)
	end
end)

addCommandHandler("propiedades", function()
	if open then
		closePanel()
	else
		openPanel()
	end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	if open or preview.on then
		restoreCamera()
		showCursor(false)
		if isElementFrozen(localPlayer) and not wasFrozen then
			setElementFrozen(localPlayer, false)
		end
	end
	clearGps()
	if isElement(listRT) then
		destroyElement(listRT)
		listRT = nil
	end
end)

addEventHandler("onClientPlayerWasted", localPlayer, function()
	if open then
		closePanel()
	end
end)
