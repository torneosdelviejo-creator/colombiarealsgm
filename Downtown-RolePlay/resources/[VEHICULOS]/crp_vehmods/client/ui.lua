--[[ Panel DX de mods: estilo taller mecánico, carga bajo demanda. ]]

addEvent("vehmods:sizes", true)
addEvent("vehmods:ui", true)
addEvent("vehmods:clientState")

local sw, sh = guiGetScreenSize()
local SAVE_JSON = "@vehmods.json"
local SAVE_XML = "@vehmods_active.xml"
local SAVE_XML_OLD = "vehmods_active.xml"
local F, G = {}, {
	visible = false,
	cat = "all",
	query = "",
	sel = 1,
	scroll = 0,
	rows = {},
	state = {},
	wanted = {},
	wantAll = false,
	batch = { on = false, i = 0, n = 0 },
	hits = {},
	searchFocus = false,
	caretAt = 0,
	lupa = nil,
	fontTitle = "default-bold",
	fontBody = "default-bold",
	fontMini = "default",
	fonts = {},
	saveTimer = nil,
	restoring = false,
}

local function S(n)
	return n * math.max(0.7, math.min(sw / 1600, sh / 900))
end

local COL = {
	glass = { 18, 18, 24 },
	text = { 240, 242, 248 },
	textDim = { 150, 154, 168 },
	accent = { 46, 180, 90 },
	card = { 30, 30, 40 },
	red = { 225, 38, 48 },
	gold = { 240, 175, 40 },
}

local function c(t, a)
	return tocolor(t[1], t[2], t[3], a or 255)
end

local function txt(text, x1, y1, x2, y2, color, font, ax, ay, clip)
	dxDrawText(tostring(text or ""), x1, y1, x2 or x1, y2 or y1, color or tocolor(255, 255, 255), 1, font or "default-bold", ax or "left", ay or "top", clip == true, false, true)
end

local function roundFill(x, y, w, h, r, col)
	r = math.max(0, math.min(r or 0, math.floor(w / 2), math.floor(h / 2)))
	if w < 2 or h < 2 then
		return
	end
	if r <= 1 then
		dxDrawRectangle(x, y, w, h, col, true)
		return
	end
	dxDrawRectangle(x + r, y, w - r * 2, h, col, true)
	dxDrawRectangle(x, y + r, r, h - r * 2, col, true)
	dxDrawRectangle(x + w - r, y + r, r, h - r * 2, col, true)
	dxDrawCircle(x + r, y + r, r, 180, 270, col, col, 12, 1, true)
	dxDrawCircle(x + w - r, y + r, r, 270, 360, col, col, 12, 1, true)
	dxDrawCircle(x + r, y + h - r, r, 90, 180, col, col, 12, 1, true)
	dxDrawCircle(x + w - r, y + h - r, r, 0, 90, col, col, 12, 1, true)
end

local function round(x, y, w, h, r, col, edge)
	if edge then
		roundFill(x, y, w, h, r, edge)
		local b = 1.5
		roundFill(x + b, y + b, w - b * 2, h - b * 2, math.max(0, r - b), col)
		return
	end
	roundFill(x, y, w, h, r, col)
end

local STROKE = tocolor(255, 255, 255, 18)
local STROKE_HOT = tocolor(46, 180, 90, 140)

function F.inBox(px, py, x, y, w, h)
	return px >= x and py >= y and px <= x + w and py <= y + h
end

function F.cursor()
	if not isCursorShowing() then
		return -1, -1
	end
	local cx, cy = getCursorPosition()
	return cx * sw, cy * sh
end

function F.addHit(id, x, y, w, h, fn)
	G.hits[#G.hits + 1] = { id = id, x = x, y = y, w = w, h = h, fn = fn }
end

function F.statusOf(key)
	return G.state[key] or "off"
end

function F.rebuild()
	local q = string.lower(G.query or "")
	local out = {}
	for i = 1, #VehMods.list do
		local e = VehMods.list[i]
		if G.cat == "all" or e.cat == G.cat then
			if q == "" or string.find(e.search, q, 1, true) then
				out[#out + 1] = e
			end
		end
	end
	G.rows = out
	if G.sel > #out then
		G.sel = math.max(1, #out)
	end
end

function F.selected()
	return G.rows[G.sel]
end

function F.ask(action, key)
	triggerServerEvent("vehmods:req", localPlayer, action, key)
end

function F.activeBytes()
	local n = 0
	local bytes = 0
	for i = 1, #VehMods.list do
		local e = VehMods.list[i]
		if F.statusOf(e.key) == "on" then
			n = n + 1
			bytes = bytes + (e.bytes or 0)
		end
	end
	return n, bytes
end

function F.wantedKeys()
	local keys = {}
	for i = 1, #VehMods.list do
		local key = VehMods.list[i].key
		if G.wanted[key] then
			keys[#keys + 1] = key
		end
	end
	return keys
end

local function writePrivate(path, text)
	if fileExists(path) then
		fileDelete(path)
	end
	local fh = fileCreate(path)
	if not fh then
		return false
	end
	fileWrite(fh, tostring(text or ""))
	fileClose(fh)
	return true
end

local function readPrivate(path)
	if not fileExists(path) then
		return nil
	end
	local fh = fileOpen(path, true)
	if not fh then
		return nil
	end
	local size = fileGetSize(fh) or 0
	local data = size > 0 and fileRead(fh, size) or ""
	fileClose(fh)
	return data
end

local function collectXmlKeys(path)
	local xml = xmlLoadFile(path)
	if not xml then
		return nil
	end
	local keys = {}
	local children = xmlNodeGetChildren(xml) or {}
	for i = 1, #children do
		local key = xmlNodeGetAttribute(children[i], "key")
		if key and VehMods.get(key) then
			keys[#keys + 1] = key
		end
	end
	local all = xmlNodeGetAttribute(xml, "all") == "true"
	xmlUnloadFile(xml)
	return keys, all
end

function F.saveNow()
	local keys = F.wantedKeys()
	if G.wantAll then
		keys = {}
		for i = 1, #VehMods.list do
			keys[i] = VehMods.list[i].key
		end
	end
	local payload = toJSON({
		all = G.wantAll == true,
		keys = keys,
	})
	writePrivate(SAVE_JSON, payload)

	local xml = xmlLoadFile(SAVE_XML)
	if not xml then
		xml = xmlCreateFile(SAVE_XML, "mods")
	end
	if xml then
		xmlNodeSetAttribute(xml, "all", G.wantAll and "true" or "false")
		local children = xmlNodeGetChildren(xml) or {}
		for i = #children, 1, -1 do
			xmlDestroyNode(children[i])
		end
		for i = 1, #keys do
			local node = xmlCreateChild(xml, "mod")
			xmlNodeSetAttribute(node, "key", keys[i])
		end
		xmlSaveFile(xml)
		xmlUnloadFile(xml)
	end
end

function F.scheduleSave()
	if isTimer(G.saveTimer) then
		killTimer(G.saveTimer)
	end
	G.saveTimer = setTimer(F.saveNow, 200, 1)
end

function F.setWanted(key, on)
	if type(key) ~= "string" or not VehMods.get(key) then
		return
	end
	if on then
		G.wanted[key] = true
	else
		G.wanted[key] = nil
		G.wantAll = false
	end
end

function F.setState(key, st)
	if type(key) ~= "string" then
		return
	end
	G.state[key] = st
end

function F.markAllWanted()
	G.wantAll = true
	for i = 1, #VehMods.list do
		local key = VehMods.list[i].key
		G.wanted[key] = true
		if F.statusOf(key) ~= "on" then
			G.state[key] = "loading"
		end
	end
	F.saveNow()
end

function F.applySavedKeys(keys, all)
	G.wanted = {}
	G.wantAll = all == true or all == "true" or all == 1
	if G.wantAll then
		for i = 1, #VehMods.list do
			G.wanted[VehMods.list[i].key] = true
		end
		return
	end
	if type(keys) ~= "table" then
		return
	end
	for _, key in pairs(keys) do
		if type(key) == "string" and VehMods.get(key) then
			G.wanted[key] = true
		end
	end
end

function F.loadSaved()
	G.wanted = {}
	G.wantAll = false
	local raw = readPrivate(SAVE_JSON)
	if type(raw) == "string" and raw ~= "" then
		local parsed = fromJSON(raw)
		if type(parsed) == "table" and parsed[1] and type(parsed[1]) == "table" and parsed.keys == nil then
			parsed = parsed[1]
		end
		if type(parsed) == "table" then
			F.applySavedKeys(parsed.keys, parsed.all == true or parsed.all == "true" or parsed.all == 1)
			return
		end
	end
	local keys, all = collectXmlKeys(SAVE_XML)
	if not keys then
		keys, all = collectXmlKeys(SAVE_XML_OLD)
	end
	if keys then
		F.applySavedKeys(keys, all)
	end
end

function F.startRestore()
	local keys = F.wantedKeys()
	if #keys == 0 then
		G.restoring = false
		return
	end
	G.restoring = true
	for i = 1, #keys do
		if F.statusOf(keys[i]) ~= "on" then
			G.state[keys[i]] = "loading"
		end
	end
	if G.wantAll or #keys >= #VehMods.list then
		outputChatBox("Mods: restaurando todos los modelos guardados (" .. tostring(#VehMods.list) .. ").", 46, 180, 90)
		F.ask("all")
		return
	end
	outputChatBox("Mods: restaurando " .. tostring(#keys) .. " modelos de la sesión anterior.", 46, 180, 90)
	triggerServerEvent("vehmods:req", localPlayer, "restore", keys)
end

function F.retryMissing()
	if G.batch.on then
		setTimer(F.retryMissing, 4000, 1)
		return
	end
	local retry = {}
	for i = 1, #VehMods.list do
		local key = VehMods.list[i].key
		if G.wanted[key] and F.statusOf(key) ~= "on" then
			retry[#retry + 1] = key
			G.state[key] = "loading"
		end
	end
	G.restoring = false
	if #retry == 0 then
		return
	end
	triggerServerEvent("vehmods:req", localPlayer, "restore", retry)
end

function F.focusSearch()
	G.searchFocus = true
	G.caretAt = getTickCount()
	if G.visible then
		guiSetInputMode("no_binds")
	end
end

function F.blurSearch()
	G.searchFocus = false
	if G.visible then
		guiSetInputMode("allow_binds")
	end
end

function F.setQuery(text)
	G.query = tostring(text or ""):sub(1, 48)
	G.scroll = 0
	F.rebuild()
	G.caretAt = getTickCount()
end

function F.onCharacter(char)
	if not G.visible or not G.searchFocus then
		return
	end
	if type(char) ~= "string" or char == "" or char == "\n" or char == "\r" then
		return
	end
	if #G.query >= 48 then
		cancelEvent()
		return
	end
	F.setQuery(G.query .. char)
	cancelEvent()
end

function F.wheelUp()
	if G.visible then
		G.scroll = math.max(0, G.scroll - 3)
	end
end

function F.wheelDown()
	if G.visible then
		G.scroll = G.scroll + 3
	end
end

function F.close()
	if not G.visible then
		return
	end
	G.visible = false
	F.blurSearch()
	showCursor(false)
	guiSetInputMode("allow_binds")
	unbindKey("mouse_wheel_up", "down", F.wheelUp)
	unbindKey("mouse_wheel_down", "down", F.wheelDown)
	removeEventHandler("onClientRender", root, F.render)
	removeEventHandler("onClientClick", root, F.click)
	removeEventHandler("onClientKey", root, F.key)
	removeEventHandler("onClientCharacter", root, F.onCharacter)
end

function F.open()
	if G.visible then
		F.close()
		return
	end
	G.visible = true
	F.rebuild()
	if not isElement(G.lupa) then
		G.lupa = dxCreateTexture("images/lupa.png", "argb", true, "clamp")
	end
	showCursor(true)
	F.focusSearch()
	bindKey("mouse_wheel_up", "down", F.wheelUp)
	bindKey("mouse_wheel_down", "down", F.wheelDown)
	addEventHandler("onClientRender", root, F.render, true, "low-5")
	addEventHandler("onClientClick", root, F.click)
	addEventHandler("onClientKey", root, F.key)
	addEventHandler("onClientCharacter", root, F.onCharacter)
end

function F.rowLabel(e)
	if e.conce and e.conce ~= "" and e.conce ~= e.name then
		return e.conce .. "  ·  " .. e.name .. "  (" .. tostring(e.model) .. ")"
	end
	return e.name .. "  (" .. tostring(e.model) .. ")"
end

function F.stateLabel(st)
	if st == "on" then
		return "Sí"
	end
	if st == "loading" then
		return "..."
	end
	if st == "err" then
		return "Error"
	end
	return "No"
end

function F.stateColor(st)
	if st == "on" then
		return tocolor(80, 220, 130, 255)
	end
	if st == "loading" then
		return c(COL.gold, 255)
	end
	if st == "err" then
		return c(COL.red, 255)
	end
	return c(COL.textDim, 255)
end

function F.render()
	if not G.visible then
		return
	end
	G.hits = {}
	local cx, cy = F.cursor()
	local w, h = S(920), S(600)
	local x, y = (sw - w) / 2, (sh - h) / 2
	local pad = S(16)
	local headerH = S(70)

	dxDrawRectangle(0, 0, sw, sh, tocolor(0, 0, 0, 170), true)
	round(x, y, w, h, S(18), tocolor(16, 17, 22, 255), STROKE)

	txt("Mods de vehículos", x + pad, y + S(12), x + w - S(70), y + S(38), c(COL.text, 255), G.fontTitle, "left", "center", true)
	txt("Se guardan solos para la próxima sesión. Activar todos carga el catálogo completo.", x + pad, y + S(36), x + w - S(70), y + S(58), c(COL.textDim, 255), G.fontMini, "left", "center", true, true)
	dxDrawRectangle(x + pad, y + headerH - 2, w - pad * 2, 1, tocolor(46, 180, 90, 80), true)

	local closeX, closeY, closeS = x + w - S(46), y + S(18), S(30)
	local closeHot = F.inBox(cx, cy, closeX, closeY, closeS, closeS)
	round(closeX, closeY, closeS, closeS, closeS / 2, closeHot and tocolor(225, 38, 48, 255) or tocolor(32, 34, 42, 255), STROKE)
	txt("×", closeX, closeY, closeX + closeS, closeY + closeS, c(COL.text, 255), G.fontTitle, "center", "center")
	F.addHit("close", closeX, closeY, closeS, closeS, F.close)

	local searchX, searchY = x + pad, y + headerH + S(10)
	local searchW, searchH = w - pad * 2, S(42)
	local searchHot = F.inBox(cx, cy, searchX, searchY, searchW, searchH)
	round(searchX, searchY, searchW, searchH, S(10), tocolor(22, 24, 32, 255), (G.searchFocus or searchHot) and STROKE_HOT or STROKE)
	if isElement(G.lupa) then
		dxDrawImage(searchX + S(10), searchY + S(8), S(26), S(26), G.lupa, 0, 0, 0, tocolor(230, 235, 240, 255), true)
	end
	local typed = G.query or ""
	local textX = searchX + S(44)
	local textRight = searchX + searchW - S(12)
	if typed == "" and not G.searchFocus then
		txt("Buscar BMW, Sultan, ID...", textX, searchY, textRight, searchY + searchH, c(COL.textDim, 200), G.fontMini, "left", "center", true)
	else
		txt(typed, textX, searchY, textRight, searchY + searchH, c(COL.text, 255), G.fontBody, "left", "center", true)
	end
	if G.searchFocus then
		local blink = ((getTickCount() - (G.caretAt or 0)) % 1000) < 530
		if blink then
			local caretX = textX + dxGetTextWidth(typed, 1, G.fontBody)
			if caretX > textRight - 2 then
				caretX = textRight - 2
			end
			dxDrawRectangle(caretX, searchY + S(10), 2, searchH - S(20), tocolor(240, 242, 248, 230), true)
		end
	end
	F.addHit("search", searchX, searchY, searchW, searchH, F.focusSearch)

	local chipY = searchY + searchH + S(10)
	local chipX = x + pad
	local chipH = S(30)
	local chipMax = x + w - pad
	for i = 1, #VehMods.CATS do
		local cat = VehMods.CATS[i]
		local label = cat.label
		local chipW = S(28) + dxGetTextWidth(label, 1, G.fontMini)
		chipW = math.max(S(78), math.min(S(150), chipW))
		if chipX + chipW > chipMax and i > 1 then
			chipX = x + pad
			chipY = chipY + chipH + S(6)
		end
		local on = G.cat == cat.id
		local hot = F.inBox(cx, cy, chipX, chipY, chipW, chipH)
		round(chipX, chipY, chipW, chipH, S(8), on and tocolor(46, 180, 90, 255) or (hot and tocolor(36, 40, 52, 255) or tocolor(22, 24, 32, 255)), on and STROKE_HOT or STROKE)
		txt(label, chipX, chipY, chipX + chipW, chipY + chipH, on and tocolor(255, 255, 255, 255) or c(COL.text, 255), G.fontMini, "center", "center", true)
		F.addHit("cat_" .. cat.id, chipX, chipY, chipW, chipH, function()
			G.cat = cat.id
			G.scroll = 0
			F.rebuild()
		end)
		chipX = chipX + chipW + S(6)
	end

	local listY = chipY + chipH + S(10)
	local btnH = S(46)
	local listH = y + h - pad - btnH - S(14) - listY
	round(x + pad, listY, w - pad * 2, listH, S(12), tocolor(22, 24, 32, 255), STROKE)

	local colY = listY + S(8)
	local colH = S(26)
	local innerX = x + pad + S(12)
	local innerW = w - pad * 2 - S(24)
	local nameW = innerW * 0.52
	local pesoW = innerW * 0.26
	local actW = innerW * 0.22
	txt("NOMBRE", innerX, colY, innerX + nameW, colY + colH, c(COL.textDim, 255), G.fontMini, "left", "center")
	txt("PESO (DFF + TXD)", innerX + nameW, colY, innerX + nameW + pesoW, colY + colH, c(COL.textDim, 255), G.fontMini, "left", "center")
	txt("ACTIVO", innerX + nameW + pesoW, colY, innerX + innerW, colY + colH, c(COL.textDim, 255), G.fontMini, "center", "center")

	local rowY = colY + colH
	local rowH = S(34)
	local vis = math.max(1, math.floor((listY + listH - S(10) - rowY) / rowH))
	local maxScroll = math.max(0, #G.rows - vis)
	if G.scroll > maxScroll then
		G.scroll = maxScroll
	end
	for i = 1, vis do
		local idx = i + G.scroll
		local e = G.rows[idx]
		if e then
			local ry = rowY + (i - 1) * rowH
			local sel = G.sel == idx
			local hot = F.inBox(cx, cy, innerX, ry, innerW, rowH - 2)
			local fill = sel and tocolor(34, 48, 40, 255) or (hot and tocolor(32, 34, 44, 255) or tocolor(26, 28, 36, 255))
			round(innerX, ry, innerW, rowH - S(4), S(8), fill, sel and STROKE_HOT or STROKE)
			txt(F.rowLabel(e), innerX + S(10), ry, innerX + nameW, ry + rowH - S(4), c(COL.text, 255), G.fontBody, "left", "center", true)
			txt(VehMods.formatBytes(e.bytes), innerX + nameW, ry, innerX + nameW + pesoW, ry + rowH - S(4), c(COL.textDim, 255), G.fontMini, "left", "center", true)
			local st = F.statusOf(e.key)
			txt(F.stateLabel(st), innerX + nameW + pesoW, ry, innerX + innerW - S(8), ry + rowH - S(4), F.stateColor(st), G.fontBody, "center", "center")
			F.addHit("row_" .. idx, innerX, ry, innerW, rowH - S(4), function()
				local t = getTickCount()
				if G.sel == idx and G.lastClick and (t - G.lastClick) < 320 then
					F.setWanted(e.key, true)
					F.saveNow()
					G.state[e.key] = "loading"
					F.ask("on", e.key)
				end
				G.sel = idx
				G.lastClick = t
			end)
		end
	end

	if maxScroll > 0 then
		local barW = S(7)
		local barX = x + w - pad - S(14)
		local barY = rowY
		local barH = math.max(S(20), listY + listH - S(12) - rowY)
		roundFill(barX, barY, barW, barH, 3, tocolor(255, 255, 255, 22))
		local thumbH = math.max(S(24), barH * (vis / math.max(1, #G.rows)))
		local thumbY = barY + (barH - thumbH) * (G.scroll / maxScroll)
		roundFill(barX, thumbY, barW, thumbH, 3, tocolor(46, 180, 90, 210))
		F.addHit("scroll", barX - S(6), barY, barW + S(12), barH, function()
			local _, py = F.cursor()
			local t = 0
			if barH > 0 then
				t = (py - barY) / barH
			end
			if t < 0 then t = 0 elseif t > 1 then t = 1 end
			G.scroll = math.floor(t * maxScroll + 0.5)
		end)
	end

	local nOn, bytesOn = F.activeBytes()
	local foot = ("Activos %d / %d   ·   %s en memoria"):format(nOn, #VehMods.list, VehMods.formatBytes(bytesOn))
	if G.batch.on then
		foot = ("Cargando en bloque %d / %d  ·  %s"):format(G.batch.i, G.batch.n, foot)
	end
	txt(foot, x + pad, y + h - pad - btnH - S(16), x + w - pad, y + h - pad - btnH, c(COL.textDim, 255), G.fontMini, "left", "center", true)

	local bw = (w - pad * 2 - S(16)) / 3
	local by = y + h - pad - btnH
	local buttons = {
		{ id = "off", label = "Desactivar", col = tocolor(70, 28, 32, 255), edge = tocolor(225, 38, 48, 120) },
		{ id = "on", label = "Activar mod", col = tocolor(28, 48, 36, 255), edge = STROKE_HOT },
		{ id = "all", label = "Activar todos", col = tocolor(32, 34, 42, 255), edge = STROKE },
	}
	for i = 1, 3 do
		local b = buttons[i]
		local bx = x + pad + (i - 1) * (bw + S(8))
		local hot = F.inBox(cx, cy, bx, by, bw, btnH)
		round(bx, by, bw, btnH, S(10), hot and tocolor(40, 44, 56, 255) or b.col, b.edge)
		txt(b.label, bx, by, bx + bw, by + btnH, c(COL.text, 255), G.fontBody, "center", "center")
		F.addHit(b.id, bx, by, bw, btnH, function()
			if b.id == "all" then
				F.markAllWanted()
				outputChatBox("Mods: activando todos los modelos (" .. tostring(#VehMods.list) .. ").", 46, 180, 90)
				F.ask("all")
				return
			end
			local e = F.selected()
			if not e then
				outputChatBox("Selecciona un vehículo de la lista.", 255, 80, 80)
				return
			end
			if b.id == "on" then
				F.setWanted(e.key, true)
				F.saveNow()
				G.state[e.key] = "loading"
			else
				F.setWanted(e.key, false)
				F.saveNow()
			end
			F.ask(b.id, e.key)
		end)
	end
end

function F.click(btn, state)
	if not G.visible or btn ~= "left" or state ~= "down" then
		return
	end
	local cx, cy = F.cursor()
	for i = #G.hits, 1, -1 do
		local h = G.hits[i]
		if F.inBox(cx, cy, h.x, h.y, h.w, h.h) then
			if h.id ~= "search" then
				F.blurSearch()
			end
			h.fn()
			return
		end
	end
	F.blurSearch()
end

function F.key(key, down)
	if not G.visible or not down then
		return
	end
	if key == "escape" then
		if G.searchFocus and (G.query or "") ~= "" then
			F.setQuery("")
			cancelEvent()
			return
		end
		F.close()
		cancelEvent()
		return
	end
	if G.searchFocus then
		if key == "backspace" then
			local s = G.query or ""
			local i = #s
			while i > 1 and s:byte(i) and s:byte(i) >= 128 and s:byte(i) < 192 do
				i = i - 1
			end
			F.setQuery(s:sub(1, math.max(0, i - 1)))
			cancelEvent()
			return
		end
		if key == "enter" or key == "num_enter" then
			F.blurSearch()
			cancelEvent()
			return
		end
		if key ~= "arrow_u" and key ~= "arrow_d" and key ~= "mouse_wheel_up" and key ~= "mouse_wheel_down" then
			cancelEvent()
			return
		end
	end
	if key == "mouse_wheel_up" then
		G.scroll = math.max(0, G.scroll - 2)
	elseif key == "mouse_wheel_down" then
		G.scroll = G.scroll + 2
	elseif key == "arrow_u" then
		G.sel = math.max(1, G.sel - 1)
		if G.sel <= G.scroll then
			G.scroll = math.max(0, G.sel - 1)
		end
	elseif key == "arrow_d" then
		G.sel = math.min(#G.rows, G.sel + 1)
	end
end

addEventHandler("vehmods:sizes", resourceRoot, function(sizes)
	if type(sizes) ~= "table" then
		return
	end
	for i = 1, #VehMods.list do
		local e = VehMods.list[i]
		e.bytes = tonumber(sizes[e.key]) or e.bytes or 0
	end
end)

addEventHandler("vehmods:ui", resourceRoot, function(kind, a, b, c)
	if kind == "loading" and type(a) == "string" then
		F.setState(a, "loading")
	elseif kind == "off" and type(a) == "string" then
		F.setState(a, "off")
	elseif kind == "fail" then
		if type(a) == "string" and a ~= "" then
			F.setState(a, "err")
		end
		if type(b) == "string" and b ~= "" then
			outputChatBox("[Mods] " .. b, 255, 80, 80)
		end
	elseif kind == "batch" then
		G.batch.on = a == true
		G.batch.i = tonumber(b) or 0
		G.batch.n = tonumber(c) or 0
		if a ~= true and G.restoring then
			setTimer(F.retryMissing, 2500, 1)
		end
	end
end)

addEventHandler("vehmods:clientState", root, function(resName, model, on, ok)
	if source ~= localPlayer then
		return
	end
	model = tonumber(model)
	if type(resName) ~= "string" or not model then
		return
	end
	local key = resName .. ":" .. tostring(model)
	if not VehMods.get(key) then
		return
	end
	if on then
		F.setState(key, "on")
	elseif ok == false then
		F.setState(key, "err")
	else
		F.setState(key, "off")
	end
end)

addCommandHandler("mods", F.open)
addCommandHandler("vehmods", F.open)

local function makeFont(path, size, fallback)
	local f = dxCreateFont(path, size, false, "proof")
	if f and isElement(f) then
		G.fonts[#G.fonts + 1] = f
		return f
	end
	return fallback
end

local function loadFonts()
	local title = math.max(13, math.floor(S(17)))
	local body = math.max(11, math.floor(S(13)))
	local mini = math.max(10, math.floor(S(11)))
	G.fontTitle = makeFont("fonts/Poppins-SemiBold.ttf", title, "default-bold")
	G.fontBody = makeFont("fonts/Poppins-Medium.ttf", body, "default-bold")
	G.fontMini = makeFont("fonts/Poppins-Regular.ttf", mini, "default")
end

addEventHandler("onClientResourceStart", resourceRoot, function()
	loadFonts()
	F.rebuild()
	F.loadSaved()
	if next(G.wanted) then
		F.saveNow()
	end
	setTimer(F.startRestore, 1600, 1)
	setTimer(F.retryMissing, 18000, 1)
	outputChatBox("Mods de vehículos: escribe /mods para abrir el panel.", 46, 180, 90)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	F.saveNow()
	F.close()
	if isElement(G.lupa) then
		destroyElement(G.lupa)
	end
	for i = 1, #G.fonts do
		if isElement(G.fonts[i]) then
			destroyElement(G.fonts[i])
		end
	end
	G.fonts = {}
end)
