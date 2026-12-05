--[[
  El HUD viejo sigue apagado. La barra no sale con Alt.
  Un toque en 1-5 usa el acceso, la muestra un momento y la oculta. Dos toques seguidos dejan el bind.
]]

InvHotbar = InvHotbar or {}

local HOTBAR_DISABLED = true

local SLOT_COUNT = 4
local XML_PATH = "hotbar.xml"
local slots = { false, false, false, false }
local flashUntil = { 0, 0, 0, 0 }
local hotbarEnabled = false
local saveTimer = nil
local hoverIndex = nil
local lastLayout = nil
local fontMedium, fontSmall
local slotTex, slotHoverTex
local imageCache = {}
local boundCharId = 0
local ready = false
local creationBlock = false
local renderHooked = false
local cachedHud, cachedList, cachedUiOpen
local cachedLayoutKey = ""
local hbRT, hbRTW, hbRTH
local lastRenderKey = ""
local lastHudOriginX, lastHudOriginY = 0, 0

local function cacheKey(data)
	if not data then
		return ""
	end
	return tostring(data.item) .. "|" .. tostring(data.value or "") .. "|" .. tostring(data.name or "")
end

local function slotCount()
	local n = tonumber(settings and settings.hotbar_slots) or SLOT_COUNT
	if n < 1 then
		n = 1
	elseif n > 5 then
		n = 5
	end
	return n
end

local function ensureFonts()
	if not fontMedium then
		fontMedium = dxCreateFont("Roboto-Medium", math.max(10, math.ceil(screen_scale * 12)), false, "cleartype_natural") or "default-bold"
	end
	if not fontSmall then
		fontSmall = dxCreateFont("Roboto-Regular", math.max(9, math.ceil(screen_scale * 10)), false, "cleartype_natural") or "default"
	end
end

local function ensureTextures()
	if not slotTex then
		slotTex = loadInvTexture("inv_slot", "argb", false, "clamp")
	end
	if not slotHoverTex then
		slotHoverTex = loadInvTexture("inv_slot_hover", "argb", false, "clamp")
	end
end

local function cloneItem(data)
	if type(data) ~= "table" or data.empty or data.type == "category" then
		return false
	end
	local item = tonumber(data.item)
	if not item then
		return false
	end
	return {
		item = item,
		value = data.value,
		name = data.name,
		value2 = data.value2,
	}
end

local function itemLabel(data)
	if not data then
		return ""
	end
	if tonumber(data.item) == 27 then
		local ok, name = pcall(function()
			return exports["muebles"]:getNombreMueble(data.value)
		end)
		if ok and name and name ~= "" then
			return tostring(name)
		end
	end
	if data.name and tostring(data.name) ~= "" then
		return tostring(data.name)
	end
	local ok, name = pcall(function()
		return exports["items"]:getName(data.item)
	end)
	if ok and name then
		return tostring(name)
	end
	return "Ítem"
end

local function itemImage(data)
	if not data then
		return nil
	end
	local key = cacheKey(data)
	local cached = imageCache[key]
	if cached ~= nil then
		return cached or nil
	end
	local name = itemLabel(data)
	local ok, image = pcall(function()
		return exports["items"]:getImage(data.item, data.value, name)
	end)
	if ok and type(image) == "string" and image ~= "" and fileExists(image) then
		imageCache[key] = image
		return image
	end
	imageCache[key] = false
	return nil
end

local skipPruneUntil = 0
local qtyCache, qtyCacheTick = {}, 0
local qtyHasSlots = false

local function decodeXmlField(v)
	if v == nil or v == false or v == "" then
		return nil
	end
	local n = tonumber(v)
	if n ~= nil and tostring(n) == tostring(v) then
		return n
	end
	return v
end

local function qtyKey(data)
	if not data then
		return ""
	end
	local id = tonumber(data.item) or 0
	local v = data.value
	if v == nil or v == false or v == "" then
		return tostring(id) .. "|"
	end
	local n = tonumber(v)
	if n then
		return tostring(id) .. "|" .. tostring(n)
	end
	return tostring(id) .. "|" .. tostring(v)
end

local function anySlotFilled()
	local n = slotCount()
	for i = 1, n do
		if slots[i] then
			return true
		end
	end
	return false
end

local function liveQuantity(data)
	if not data then
		return 0
	end
	if not qtyHasSlots then
		return 0
	end
	local now = getTickCount()
	if now - qtyCacheTick > 800 then
		qtyCache = {}
		qtyCacheTick = now
		local itemsRes = getResourceFromName("items")
		if itemsRes and getResourceState(itemsRes) == "running" then
			local raw = exports["items"]:get(localPlayer) or {}
			for i = 1, #raw do
				local it = raw[i]
				local id = it and tonumber(it.item)
				if id then
					local v = it.value
					local key
					if v == nil or v == false or v == "" then
						key = tostring(id) .. "|"
					else
						local n = tonumber(v)
						key = tostring(id) .. "|" .. (n and tostring(n) or tostring(v))
					end
					qtyCache[key] = (qtyCache[key] or 0) + math.max(1, tonumber(it.quantity) or 1)
					qtyCache[tostring(id)] = (qtyCache[tostring(id)] or 0) + math.max(1, tonumber(it.quantity) or 1)
				end
			end
		end
	end
	return qtyCache[qtyKey(data)] or qtyCache[tostring(tonumber(data.item) or 0)] or 0
end

local WEAPON_ITEM_IDS = {
	[29] = true,
}

local function isWeaponHotbarItem(data)
	return data and WEAPON_ITEM_IDS[tonumber(data.item) or 0] == true
end

local function weaponIdOf(data)
	if not isWeaponHotbarItem(data) then
		return nil
	end
	local id = tonumber(data.value)
	if not id or id < 1 then
		return nil
	end
	return id
end

local function weaponStillSlotted(weaponId, exceptIndex)
	weaponId = tonumber(weaponId)
	for i = 1, slotCount() do
		if i ~= exceptIndex and weaponIdOf(slots[i]) == weaponId then
			return true
		end
	end
	return false
end

local function pushHotbarWeapon(action, data)
	local wid = weaponIdOf(data)
	if not wid then
		return
	end
	triggerServerEvent("crp_inventory:hotbarWeapon", localPlayer, action, wid, tonumber(data.value2) or 1)
end

local function releaseHotbarWeapon(data, exceptIndex)
	local wid = weaponIdOf(data)
	if wid and not weaponStillSlotted(wid, exceptIndex) then
		pushHotbarWeapon("clear", data)
	end
end

local function mountHotbarWeapons()
	local seen = {}
	for i = 1, slotCount() do
		local wid = weaponIdOf(slots[i])
		if wid and not seen[wid] then
			seen[wid] = true
			pushHotbarWeapon("mount", slots[i])
		end
	end
end

local function getLoggedCharacterId()
	local cid = tonumber(getElementData(localPlayer, "characterID"))
	if not cid or cid <= 0 then
		return 0
	end
	local playersRes = getResourceFromName("players")
	if playersRes and getResourceState(playersRes) == "running" then
		local ok, logged = pcall(function()
			return exports.players:isLoggedIn()
		end)
		if ok and logged == false then
			return 0
		end
	end
	return cid
end

local function emptySlots()
	local n = slotCount()
	for i = 1, n do
		slots[i] = false
	end
	qtyHasSlots = false
end

local function findCharNode(xml, cid)
	local children = xmlNodeGetChildren(xml) or {}
	for i = 1, #children do
		local node = children[i]
		if xmlNodeGetName(node) == "char" and tonumber(xmlNodeGetAttribute(node, "id")) == cid then
			return node
		end
	end
	return nil
end

local function writeSlotsToNode(charNode)
	local existing = xmlNodeGetChildren(charNode) or {}
	for i = 1, #existing do
		xmlDestroyNode(existing[i])
	end
	local n = slotCount()
	for i = 1, n do
		local node = xmlCreateChild(charNode, "slot")
		xmlNodeSetAttribute(node, "n", tostring(i))
		local data = slots[i]
		if data then
			xmlNodeSetAttribute(node, "item", tostring(data.item))
			if data.value ~= nil then
				xmlNodeSetAttribute(node, "value", tostring(data.value))
			end
			if data.name and tostring(data.name) ~= "" then
				xmlNodeSetAttribute(node, "name", tostring(data.name))
			end
			if data.value2 ~= nil then
				xmlNodeSetAttribute(node, "value2", tostring(data.value2))
			end
		end
	end
end

local function readSlotsFromNode(charNode)
	emptySlots()
	local n = slotCount()
	local children = xmlNodeGetChildren(charNode) or {}
	for i = 1, #children do
		local node = children[i]
		if xmlNodeGetName(node) == "slot" then
			local idx = tonumber(xmlNodeGetAttribute(node, "n"))
			if idx and idx >= 1 and idx <= n then
				local item = tonumber(xmlNodeGetAttribute(node, "item"))
				if item then
					slots[idx] = {
						item = item,
						value = decodeXmlField(xmlNodeGetAttribute(node, "value")),
						name = decodeXmlField(xmlNodeGetAttribute(node, "name")),
						value2 = decodeXmlField(xmlNodeGetAttribute(node, "value2")),
					}
					qtyHasSlots = true
				end
			end
		end
	end
end

local function saveNow()
	local cid = tonumber(boundCharId) or 0
	if cid <= 0 or not ready then
		return false
	end
	local xml = xmlLoadFile(XML_PATH)
	if not xml then
		xml = xmlCreateFile(XML_PATH, "hotbar")
	end
	if not xml then
		return false
	end
	xmlNodeSetAttribute(xml, "enabled", hotbarEnabled and "1" or "0")
	local stale = xmlNodeGetChildren(xml) or {}
	for i = 1, #stale do
		if xmlNodeGetName(stale[i]) == "slot" then
			xmlDestroyNode(stale[i])
		end
	end
	local charNode = findCharNode(xml, cid)
	if not charNode then
		charNode = xmlCreateChild(xml, "char")
		xmlNodeSetAttribute(charNode, "id", tostring(cid))
	end
	writeSlotsToNode(charNode)
	xmlSaveFile(xml)
	xmlUnloadFile(xml)
	return true
end

local function scheduleSave()
	if not ready or boundCharId <= 0 then
		return
	end
	if isTimer(saveTimer) then
		killTimer(saveTimer)
	end
	saveTimer = setTimer(saveNow, 350, 1)
end

local function flushSave()
	if isTimer(saveTimer) then
		killTimer(saveTimer)
		saveTimer = nil
	end
	saveNow()
end

local function unloadHotbar()
	flushSave()
	local seen = {}
	for i = 1, slotCount() do
		local wid = weaponIdOf(slots[i])
		if wid and not seen[wid] then
			seen[wid] = true
			pushHotbarWeapon("clear", slots[i])
		end
	end
	emptySlots()
	boundCharId = 0
	ready = false
	hoverIndex = nil
	lastRenderKey = ""
end

local function loadForCharacter(cid)
	cid = tonumber(cid) or 0
	emptySlots()
	boundCharId = cid
	ready = cid > 0
	if cid <= 0 then
		return
	end
	local xml = xmlLoadFile(XML_PATH)
	if not xml then
		return
	end
	local enabledAttr = xmlNodeGetAttribute(xml, "enabled")
	hotbarEnabled = enabledAttr == "1"
	local charNode = findCharNode(xml, cid)
	if charNode then
		readSlotsFromNode(charNode)
	end
	xmlUnloadFile(xml)
	qtyHasSlots = anySlotFilled()
	skipPruneUntil = getTickCount() + 5000
	lastRenderKey = ""
	setTimer(mountHotbarWeapons, 600, 1)
end

local function bindToLoggedCharacter()
	local cid = getLoggedCharacterId()
	if cid <= 0 then
		if boundCharId > 0 then
			unloadHotbar()
		else
			emptySlots()
			ready = false
		end
		return
	end
	if boundCharId == cid and ready then
		return
	end
	if boundCharId > 0 and boundCharId ~= cid then
		flushSave()
	end
	loadForCharacter(cid)
end

local function accentRGB()
	if settings and settings.ui_color then
		return settings.ui_color[1], settings.ui_color[2], settings.ui_color[3]
	end
	return 239, 28, 49
end

local function slotRadius(w, h)
	local r = math.max(7, math.floor(math.min(w, h) * 0.16))
	return { r, r, r, r }
end

local function pointIn(px, py, r)
	return r and px >= r.x and py >= r.y and px <= r.x + r.w and py <= r.y + r.h
end

local function buildLayouts()
	local n = slotCount()
	local sw, sh = screen_width, screen_height
	local sc = math.max(0.6, sh / 1080)
	local gap = math.floor(sc * 10)
	local hudSize = math.floor(sc * 54)
	local hudW = n * hudSize + (n - 1) * gap
	local hudX = math.floor((sw - hudW) * 0.5)
	local hudY = sh - math.floor(sc * 34) - hudSize

	local hud = {}
	for i = 1, n do
		hud[i] = {
			x = hudX + (i - 1) * (hudSize + gap),
			y = hudY,
			w = hudSize,
			h = hudSize,
		}
	end

	local list = {}
	local uiOpen = InventoryIsUIOpen and InventoryIsUIOpen() or false
	if uiOpen then
		local box = math.floor(sc * 52)
		local titleH = math.floor(sc * 26)
		local totalW = n * box + (n - 1) * gap
		local listX = math.floor((sw - totalW) * 0.5)
		local listY = sh - math.floor(sc * 24) - box - titleH
		for i = 1, n do
			list[i] = {
				x = listX + (i - 1) * (box + gap),
				y = listY + titleH,
				w = box,
				h = box,
				box = box,
			}
		end
		local toggleW = math.floor(sc * 58)
		local toggleH = math.floor(sc * 20)
		list.headerX = listX
		list.headerY = listY
		list.headerW = totalW
		list.headerH = titleH
		list.panelH = titleH + box
		list.horizontal = true
		list.toggle = {
			x = listX + totalW - toggleW,
			y = listY + math.floor((titleH - toggleH) * 0.5),
			w = toggleW,
			h = toggleH,
		}
	end

	return hud, list, uiOpen
end

local function getLayouts()
	local uiOpen = InventoryIsUIOpen and InventoryIsUIOpen() or false
	local key = (uiOpen and "1" or "0") .. "|" .. tostring(screen_width) .. "|" .. tostring(screen_height) .. "|" .. tostring(slotCount())
	if key ~= cachedLayoutKey then
		cachedHud, cachedList, cachedUiOpen = buildLayouts()
		cachedLayoutKey = key
	end
	return cachedHud, cachedList, cachedUiOpen
end

local function hitIndex(px, py, hud, list, uiOpen)
	if uiOpen and list then
		for i = 1, slotCount() do
			if pointIn(px, py, list[i]) then
				return i, "list"
			end
		end
		return nil
	end
	if hud then
		for i = 1, slotCount() do
			if pointIn(px, py, hud[i]) then
				return i, "hud"
			end
		end
	end
	return nil
end

local function canInteract()
	if not ready or boundCharId <= 0 then
		return false
	end
	if creationBlock then
		return false
	end
	if isChatBoxInputActive() or isConsoleActive() or isMainMenuActive() then
		return false
	end
	if InventoryIsSearchActive and InventoryIsSearchActive() then
		return false
	end
	return true
end

local function drawToggle(r, alpha)
	if not r then
		return
	end
	alpha = alpha or 1
	local ar, ag, ab = accentRGB()
	local on = hotbarEnabled
	local bgA = math.floor((on and 210 or 160) * alpha)
	if on then
		dxDrawRoundedRectangle(r.x, r.y, r.w, r.h, { ar, ag, ab, bgA }, slotRadius(r.w, r.h))
	else
		dxDrawRoundedRectangle(r.x, r.y, r.w, r.h, { 28, 28, 32, bgA }, slotRadius(r.w, r.h))
	end
	dxDrawRoundedRectangle(
		r.x, r.y, r.w, r.h,
		{ 255, 255, 255, math.floor((on and 210 or 140) * alpha) },
		slotRadius(r.w, r.h),
		true,
		0.012
	)
	dxDrawText(
		on and "ON" or "OFF",
		r.x, r.y, r.x + r.w, r.y + r.h,
		tocolor(255, 255, 255, math.floor(245 * alpha)),
		0.85, fontSmall, "center", "center", true
	)
end

local function drawHalloweenEmpty(x, y, w, h, rr, alpha, hovered)
	local fillA = math.floor((hovered and 200 or 170) * alpha)
	if dxDrawRoundedGradient then
		dxDrawRoundedGradient(x, y, w, h, rr, fillA)
	else
		dxDrawRoundedRectangle(x, y, w, h, { 255, 148, 20, fillA }, rr)
	end
end

local function drawSlotBox(x, y, w, h, index, hovered, flashing, alpha)
	alpha = alpha or 1
	local data = slots[index]
	local ar, ag, ab = accentRGB()
	local rr = slotRadius(w, h)
	if data then
		local fillA = math.floor((hovered and 150 or 127) * alpha)
		dxDrawRoundedRectangle(x, y, w, h, { 14, 14, 16, fillA }, rr)
		if hovered then
			dxDrawRoundedRectangle(x, y, w, h, { ar, ag, ab, math.floor(36 * alpha) }, rr)
		end
	else
		drawHalloweenEmpty(x, y, w, h, rr, alpha, hovered)
	end
	if flashing then
		dxDrawRoundedRectangle(x, y, w, 4, { ar, ag, ab, math.floor(230 * alpha) }, { 4, 4, 0, 0 })
	end
	local img = itemImage(data)
	if img then
		local pad = math.max(5, math.floor(w * 0.12))
		local ix, iy, iw, ih = x + pad, y + pad, w - pad * 2, h - pad * 2
		dxDrawImage(ix + 1, iy + 2, iw, ih, img, 0, 0, 0, tocolor(0, 0, 0, math.floor(80 * alpha)))
		dxDrawImage(ix, iy, iw, ih, img, 0, 0, 0, tocolor(255, 255, 255, math.floor(255 * alpha)))
	end
	local qty = liveQuantity(data)
	if data and qty > 1 then
		dxDrawText(tostring(qty), x, y + h - 15, x + w - 4, y + h - 2, tocolor(255, 255, 255, math.floor(235 * alpha)), 0.85, fontSmall, "right", "bottom", true)
	end
	dxDrawRoundedRectangle(
		x, y, w, h,
		{ 255, 255, 255, math.floor((hovered and 230 or 190) * alpha) },
		rr,
		true,
		0.011
	)
	dxDrawText(
		tostring(index),
		x, y + 2, x + w - 5, y + 18,
		tocolor(255, 255, 255, math.floor(250 * alpha)),
		1, fontMedium, "right", "top", true
	)
end

local function ensureHotbarRT(w, h)
	w, h = math.max(2, math.floor(w)), math.max(2, math.floor(h))
	if hbRT and isElement(hbRT) and hbRTW == w and hbRTH == h then
		return hbRT
	end
	if hbRT and isElement(hbRT) then
		destroyElement(hbRT)
	end
	hbRT = dxCreateRenderTarget(w, h, true)
	hbRTW, hbRTH = w, h
	lastRenderKey = ""
	return hbRT
end

local function hudStateKey(hud, hover)
	local n = slotCount()
	local parts = { tostring(hover or 0), tostring(n) }
	for i = 1, n do
		local d = slots[i]
		local flash = (getTickCount() < (flashUntil[i] or 0)) and 1 or 0
		parts[#parts + 1] = cacheKey(d) .. ":" .. tostring(liveQuantity(d)) .. ":" .. flash
	end
	local first = hud and hud[1]
	if first then
		parts[#parts + 1] = tostring(first.x) .. ":" .. tostring(first.y) .. ":" .. tostring(first.w)
	end
	return table.concat(parts, "|")
end

local function wantsRender()
	if HOTBAR_DISABLED then
		return false
	end
	if not ready or boundCharId <= 0 or creationBlock then
		return false
	end
	if InventoryIsUIOpen and InventoryIsUIOpen() then
		return true
	end
	return hotbarEnabled == true
end

local function renderHotbar()
	if not wantsRender() then
		return
	end
	ensureFonts()
	local hud, list, uiOpen = getLayouts()
	lastLayout = { hud = hud, list = list, uiOpen = uiOpen }
	local now = getTickCount()
	local cx, cy = -1, -1
	if isCursorShowing() then
		local rx, ry = getCursorPosition()
		if rx then
			cx, cy = rx * screen_width, ry * screen_height
		end
	end
	hoverIndex = hitIndex(cx, cy, hud, list, uiOpen)

	if uiOpen and list and list.headerX then
		local a = 1
		if InventoryGetUIState then
			local _, progress = InventoryGetUIState()
			a = tonumber(progress) or 1
		end
		dxDrawText(
			"Accesos rapidos",
			list.headerX, list.headerY,
			(list.toggle and list.toggle.x or list.headerX + list.headerW) - 8,
			list.headerY + (list.headerH or 20),
			tocolor(255, 255, 255, math.floor(245 * a)),
			1, fontMedium, "left", "center", true
		)
		drawToggle(list.toggle, a)
		for i = 1, slotCount() do
			local r = list[i]
			if r then
				drawSlotBox(r.x, r.y, r.w, r.h, i, hoverIndex == i, now < (flashUntil[i] or 0), a)
			end
		end
		return
	end

	if not hotbarEnabled then
		return
	end

	local n = slotCount()
	local first, last = hud[1], hud[n]
	if not first or not last then
		return
	end
	local ox, oy = first.x, first.y
	local rw = (last.x + last.w) - first.x
	local rh = first.h
	local rt = ensureHotbarRT(rw, rh)
	local key = hudStateKey(hud, hoverIndex)
	if rt and isElement(rt) and key ~= lastRenderKey then
		dxSetRenderTarget(rt, true)
		for i = 1, n do
			local r = hud[i]
			if r then
				drawSlotBox(r.x - ox, r.y - oy, r.w, r.h, i, hoverIndex == i, now < (flashUntil[i] or 0), 1)
			end
		end
		dxSetRenderTarget()
		lastRenderKey = key
		lastHudOriginX, lastHudOriginY = ox, oy
	end
	if rt and isElement(rt) then
		dxDrawImage(lastHudOriginX, lastHudOriginY, hbRTW, hbRTH, rt)
	else
		for i = 1, n do
			local r = hud[i]
			if r then
				drawSlotBox(r.x, r.y, r.w, r.h, i, hoverIndex == i, now < (flashUntil[i] or 0), 1)
			end
		end
	end
end

local function syncHotbarRender()
	local on = wantsRender()
	if on and not renderHooked then
		addEventHandler("onClientRender", root, renderHotbar, true, "low-5")
		renderHooked = true
	elseif not on and renderHooked then
		removeEventHandler("onClientRender", root, renderHotbar)
		renderHooked = false
		lastRenderKey = ""
	end
end

function InvHotbarInvalidateQty()
	qtyCacheTick = 0
	lastRenderKey = ""
end

function InvHotbarIsEnabled()
	return hotbarEnabled == true
end

function InvHotbarOnUiChanged()
	cachedLayoutKey = ""
	lastRenderKey = ""
	syncHotbarRender()
end

function InvHotbarSyncRender()
	InvHotbarOnUiChanged()
end

function InvHotbarHitUI(px, py)
	if not lastLayout or not lastLayout.uiOpen or not lastLayout.list then
		return false
	end
	local list = lastLayout.list
	if pointIn(px, py, list.toggle) then
		return true
	end
	if list.headerX and list.headerY then
		local h = list.panelH or ((list.headerH or 0) + 52)
		if px >= list.headerX and py >= list.headerY and px <= list.headerX + (list.headerW or 0) and py <= list.headerY + h then
			return true
		end
	end
	return false
end

function InvHotbarTryDrop(px, py, data)
	if not ready or boundCharId <= 0 then
		return false
	end
	local hud, list, uiOpen
	if lastLayout then
		hud, list, uiOpen = lastLayout.hud, lastLayout.list, lastLayout.uiOpen
	else
		hud, list, uiOpen = getLayouts()
	end
	local idx = hitIndex(px, py, hud, list, uiOpen)
	if not idx then
		return false
	end
	local cloned = cloneItem(data)
	if not cloned then
		return false
	end
	local prev = slots[idx]
	slots[idx] = cloned
	releaseHotbarWeapon(prev, idx)
	pushHotbarWeapon("mount", cloned)
	qtyHasSlots = true
	flashUntil[idx] = getTickCount() + 220
	lastRenderKey = ""
	scheduleSave()
	syncHotbarRender()
	return true
end

function InvHotbarClearIndex(index)
	index = tonumber(index)
	if not index or not slots[index] then
		return
	end
	local prev = slots[index]
	slots[index] = false
	releaseHotbarWeapon(prev, index)
	qtyHasSlots = anySlotFilled()
	lastRenderKey = ""
	scheduleSave()
end

function InvHotbarPruneMissing()
	if not ready or boundCharId <= 0 then
		return
	end
	if getTickCount() < skipPruneUntil then
		return
	end
	local itemsRes = getResourceFromName("items")
	if not itemsRes or getResourceState(itemsRes) ~= "running" then
		return
	end
	local raw = exports["items"]:get(localPlayer)
	if type(raw) ~= "table" then
		return
	end
	if #raw == 0 then
		return
	end
	qtyCacheTick = 0
	local changed = false
	for i = 1, slotCount() do
		local data = slots[i]
		if data and liveQuantity(data) <= 0 then
			InvHotbarClearIndex(i)
			changed = true
		end
	end
	if changed then
		qtyHasSlots = anySlotFilled()
		lastRenderKey = ""
		scheduleSave()
	end
end

function InvHotbarSlot(index)
	return slots[tonumber(index) or 0]
end

function InvHotbarIcon(index)
	return itemImage(slots[tonumber(index) or 0])
end

function InvHotbarCount(index)
	local data = slots[tonumber(index) or 0]
	if not data then
		return 0
	end
	return liveQuantity(data)
end

function InvHotbarAssign(index, data)
	index = tonumber(index)
	if not index or index < 1 or index > slotCount() then
		return false
	end
	if not ready or boundCharId <= 0 then
		return false
	end
	local cloned = cloneItem(data)
	if not cloned then
		return false
	end
	local prev = slots[index]
	slots[index] = cloned
	releaseHotbarWeapon(prev, index)
	pushHotbarWeapon("mount", cloned)
	qtyHasSlots = true
	flashUntil[index] = getTickCount() + 220
	qtyCacheTick = 0
	lastRenderKey = ""
	scheduleSave()
	return true
end

function InvHotbarMove(fromIndex, toIndex)
	fromIndex = tonumber(fromIndex)
	toIndex = tonumber(toIndex)
	local n = slotCount()
	if not fromIndex or not toIndex or fromIndex < 1 or toIndex < 1 or fromIndex > n or toIndex > n then
		return false
	end
	if fromIndex == toIndex then
		return true
	end
	local fromSlot = slots[fromIndex] or false
	local toSlot = slots[toIndex] or false
	slots[fromIndex] = toSlot
	slots[toIndex] = fromSlot
	qtyHasSlots = anySlotFilled()
	qtyCacheTick = 0
	lastRenderKey = ""
	scheduleSave()
	return true
end

function InvHotbarUse(index)
	index = tonumber(index)
	if not index or index < 1 or index > slotCount() then
		return false
	end
	if not canInteract() then
		return false
	end
	local data = slots[index]
	if not data then
		return false
	end
	if liveQuantity(data) <= 0 then
		InvHotbarClearIndex(index)
		return false
	end
	flashUntil[index] = getTickCount() + 180
	lastRenderKey = ""
	if isWeaponHotbarItem(data) then
		pushHotbarWeapon("toggle", data)
		return true
	end
	local used = false
	if InventoryUseHotbarItem then
		used = InventoryUseHotbarItem(data) == true
	end
	setTimer(function()
		InvHotbarInvalidateQty()
		if not slots[index] then
			return
		end
		if liveQuantity(slots[index]) <= 0 then
			InvHotbarClearIndex(index)
		end
	end, 250, 1)
	return used
end

local PEEK_IN = 380
local PEEK_HOLD = 3000
local PEEK_OUT = 380
local peekPhase = "closed"
local peekTick = 0
local peekHooked = false

local function easeOut(t)
	t = math.max(0, math.min(1, t))
	local inv = 1 - t
	return 1 - inv * inv * inv
end

local function easeIn(t)
	t = math.max(0, math.min(1, t))
	return t * t * t
end

local function inventoryShowsHotbar()
	if not InventoryIsUIOpen or not InventoryIsUIOpen() then
		return false
	end
	return not (inventory_ui and inventory_ui.target_background and inventory_ui.target_background.visible)
end

local function hotbarTyping()
	if quantity_dialog and quantity_dialog.visible then
		return true
	end
	if confirm_dialog and confirm_dialog.visible then
		return true
	end
	if InventoryIsSearchActive and InventoryIsSearchActive() then
		return true
	end
	return false
end

local function renderHotbarPeek()
	local now = getTickCount()
	local elapsed = now - peekTick
	local slide = 0
	if peekPhase == "in" then
		local t = elapsed / PEEK_IN
		if t >= 1 then
			peekPhase = "hold"
			peekTick = now
			slide = 1
		else
			slide = easeOut(t)
		end
	elseif peekPhase == "hold" then
		slide = 1
		if elapsed >= PEEK_HOLD then
			peekPhase = "out"
			peekTick = now
		end
	elseif peekPhase == "out" then
		local t = elapsed / PEEK_OUT
		if t >= 1 then
			peekPhase = "closed"
			slide = 0
		else
			slide = 1 - easeIn(t)
		end
	end
	CRP_INV_HOT_ARMED = peekPhase == "in" or peekPhase == "hold"
	if peekPhase == "closed" then
		CRP_INV_HOT_ARMED = false
		if peekHooked then
			removeEventHandler("onClientRender", root, renderHotbarPeek)
			peekHooked = false
		end
		return
	end
	if not inventoryShowsHotbar() and CRPInvDrawHotPeek then
		CRPInvDrawHotPeek(slide)
	end
end

local function openHotbarPeek()
	if hotbarEnabled or inventoryShowsHotbar() then
		return
	end
	if peekPhase == "hold" then
		peekTick = getTickCount()
		return
	end
	if peekPhase == "in" then
		return
	end
	peekPhase = "in"
	peekTick = getTickCount()
	if not peekHooked then
		addEventHandler("onClientRender", root, renderHotbarPeek)
		peekHooked = true
	end
end

local TAP_MS = 240
local tapWait = {}
local keyHeld = {}

local function slotHasItem(idx)
	local data = slots[idx]
	return data and liveQuantity(data) > 0
end

addEventHandler("onClientKey", root, function(button, press)
	local idx = tonumber(button)
	if not idx or idx < 1 or idx > slotCount() then
		return
	end
	if not press then
		keyHeld[idx] = false
		return
	end
	if keyHeld[idx] then
		return
	end
	keyHeld[idx] = true
	if hotbarTyping() then
		cancelEvent()
		return
	end
	if not canInteract() then
		return
	end
	if tapWait[idx] then
		if isTimer(tapWait[idx]) then
			killTimer(tapWait[idx])
		end
		tapWait[idx] = nil
		return
	end
	if not slotHasItem(idx) then
		return
	end
	cancelEvent()
	tapWait[idx] = setTimer(function()
		tapWait[idx] = nil
		if hotbarTyping() or not canInteract() or not slotHasItem(idx) then
			return
		end
		InvHotbarUse(idx)
		openHotbarPeek()
	end, TAP_MS, 1)
end, true)

addEventHandler("onClientKey", root, function(button, press)
	if HOTBAR_DISABLED then
		return
	end
	if not press then
		return
	end
	if button ~= "1" and button ~= "2" and button ~= "3" and button ~= "4" then
		return
	end
	if not hotbarEnabled then
		return
	end
	if not canInteract() then
		return
	end
	if InventoryIsSearchActive and InventoryIsSearchActive() then
		return
	end
	local idx = tonumber(button)
	if slots[idx] and InvHotbarUse(idx) then
		openHotbarPeek()
		cancelEvent()
	end
end, true)

addEventHandler("onClientClick", root, function(button, state)
	if HOTBAR_DISABLED then
		return
	end
	if state ~= "down" then
		return
	end
	if not lastLayout then
		return
	end
	if not isCursorShowing() then
		return
	end
	local rx, ry = getCursorPosition()
	if not rx then
		return
	end
	local px, py = rx * screen_width, ry * screen_height
	if lastLayout.uiOpen and lastLayout.list and pointIn(px, py, lastLayout.list.toggle) then
		hotbarEnabled = not hotbarEnabled
		lastRenderKey = ""
		scheduleSave()
		syncHotbarRender()
		cancelEvent()
		return
	end
	local idx = hitIndex(px, py, lastLayout.hud, lastLayout.list, lastLayout.uiOpen)
	if not idx then
		return
	end
	if button == "right" then
		slots[idx] = false
		qtyHasSlots = anySlotFilled()
		lastRenderKey = ""
		scheduleSave()
		cancelEvent()
		return
	end
	if button == "left" and hotbarEnabled and (not InventoryIsUIOpen or not InventoryIsUIOpen()) then
		if InvHotbarUse(idx) then
			openHotbarPeek()
		end
	end
end, true)

addEvent("players:onSpawn", true)
addEvent("players:spawnscreen", true)

addEventHandler("players:onSpawn", localPlayer, function()
	setTimer(function()
		bindToLoggedCharacter()
		syncHotbarRender()
	end, 80, 1)
end)

addEventHandler("players:spawnscreen", localPlayer, function()
	unloadHotbar()
	syncHotbarRender()
end)

addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
	if dataName == "characterID" then
		bindToLoggedCharacter()
		syncHotbarRender()
	elseif dataName == "character_creation_active" then
		creationBlock = getElementData(localPlayer, "character_creation_active") and true or false
		syncHotbarRender()
	elseif dataName == "muerto" and getElementData(localPlayer, "muerto") == true then
		stashHotbarOnDeath()
	end
end)

local deathStashTick = 0

local function pedWeaponAmmo(weaponId)
	local slot = getSlotFromWeapon(weaponId)
	local ammo = slot and getPedTotalAmmo(localPlayer, slot) or 0
	ammo = math.floor(tonumber(ammo) or 0)
	if ammo < 1 then
		return 1
	end
	return ammo
end

function stashHotbarOnDeath()
	if getElementData(localPlayer, "jugando") then
		return
	end
	local now = getTickCount()
	if now - deathStashTick < 2500 then
		return
	end
	if not anySlotFilled() then
		return
	end
	deathStashTick = now
	local payload = {}
	local seen = {}
	for i = 1, slotCount() do
		local data = slots[i]
		local wid = weaponIdOf(data)
		local tavor = false
		if not wid and data and tonumber(data.item) == 197 then
			wid = 31
			tavor = true
		end
		if wid and not seen[wid] then
			seen[wid] = true
			local ammo = pedWeaponAmmo(wid)
			local stored = tonumber(data and data.value2)
			if stored and stored > ammo then
				ammo = math.floor(stored)
			end
			payload[#payload + 1] = { weapon = wid, ammo = ammo, tavor = tavor }
		end
	end
	if #payload > 0 then
		triggerServerEvent("crp_inventory:hotbarDeathStash", localPlayer, payload)
	end
	emptySlots()
	lastRenderKey = ""
	saveNow()
	if peekPhase ~= "closed" then
		peekPhase = "closed"
	end
end

addEventHandler("onClientPlayerWasted", localPlayer, function()
	stashHotbarOnDeath()
end)

addCommandHandler("dararma", function(_, id)
	triggerServerEvent("items:darArma", localPlayer, id)
end)

addEvent("crp_inventory:hotbarForgetWeapon", true)
addEventHandler("crp_inventory:hotbarForgetWeapon", localPlayer, function(weaponId)
	weaponId = tonumber(weaponId)
	if not weaponId then
		return
	end
	local changed = false
	for i = 1, slotCount() do
		local data = slots[i]
		if data then
			local wid = weaponIdOf(data)
			local tavor = tonumber(data.item) == 197 and weaponId == 31
			if wid == weaponId or tavor then
				slots[i] = false
				changed = true
			end
		end
	end
	if not changed then
		return
	end
	qtyHasSlots = anySlotFilled()
	lastRenderKey = ""
	saveNow()
	syncHotbarRender()
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	creationBlock = getElementData(localPlayer, "character_creation_active") and true or false
	bindToLoggedCharacter()
	syncHotbarRender()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	flushSave()
	if renderHooked then
		removeEventHandler("onClientRender", root, renderHotbar)
		renderHooked = false
	end
	if isElement(fontMedium) then
		destroyElement(fontMedium)
	end
	if isElement(fontSmall) then
		destroyElement(fontSmall)
	end
	if isElement(slotTex) then
		destroyElement(slotTex)
	end
	if isElement(slotHoverTex) then
		destroyElement(slotHoverTex)
	end
	if hbRT and isElement(hbRT) then
		destroyElement(hbRT)
	end
end)
