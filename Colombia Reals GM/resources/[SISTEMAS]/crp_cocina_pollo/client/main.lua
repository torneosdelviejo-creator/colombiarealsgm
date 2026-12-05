local CFG = CocinaPollo
local sx, sy = guiGetScreenSize()
local sc = math.min(sx / 1920, sy / 1080)

local RES = ":" .. getResourceName(getThisResource()) .. "/"
local texChicken, texCheck, texKnife, texOven
local fontTitle, fontBody, fontMini, fontBig, fontCount
local fontProg, fontProgSmall
local progSvg = {}

local step = "idle"
jobStep = "idle"
local chopProgress = 0
local chopLockUntil = 0
local chopWarnUntil = 0
local successUntil = 0
local renderOn = false
local smokeFx = {}
local startMarker
local ovenMarker
local pickupMarker
local tableMarkers = {}
local eLockUntil = 0
editorOn = false
jobActive = false
local jobHud = nil
local texPlate, texChick

local function fontSize(n)
	return math.max(8, math.floor(n * sc + 0.5))
end

local function loadFonts()
	local path = "assets/font/sfprodisplay-bold.ttf"
	if not isElement(fontTitle) then
		fontTitle = dxCreateFont(path, fontSize(15)) or "default-bold"
	end
	if not isElement(fontBody) then
		fontBody = dxCreateFont(path, fontSize(12)) or "default-bold"
	end
	if not isElement(fontMini) then
		fontMini = dxCreateFont(path, fontSize(10)) or "default"
	end
	if not isElement(fontCount) then
		fontCount = dxCreateFont(path, fontSize(14)) or "default-bold"
	end
	if not isElement(fontBig) then
		fontBig = dxCreateFont(path, fontSize(22)) or "default-bold"
	end
	if not isElement(fontProg) then
		fontProg = dxCreateFont(":crp_progress/fonts/bold.ttf", fontSize(13)) or fontTitle
	end
	if not isElement(fontProgSmall) then
		fontProgSmall = dxCreateFont(":crp_progress/fonts/medium.ttf", fontSize(11)) or fontBody
	end
end

local function F(kind)
	if kind == "big" then
		return (isElement(fontBig) or type(fontBig) == "string") and fontBig or "default-bold"
	end
	if kind == "title" then
		return (isElement(fontTitle) or type(fontTitle) == "string") and fontTitle or "default-bold"
	end
	if kind == "mini" then
		return (isElement(fontMini) or type(fontMini) == "string") and fontMini or "default"
	end
	if kind == "count" then
		return (isElement(fontCount) or type(fontCount) == "string") and fontCount or "default-bold"
	end
	if kind == "prog" then
		return (isElement(fontProg) or type(fontProg) == "string") and fontProg or "default-bold"
	end
	if kind == "progs" then
		return (isElement(fontProgSmall) or type(fontProgSmall) == "string") and fontProgSmall or "default"
	end
	return (isElement(fontBody) or type(fontBody) == "string") and fontBody or "default-bold"
end

local function loadSvg(rel, w, h)
	local path = ":crp_progress/" .. rel
	if not fileExists(path) or type(svgCreate) ~= "function" then
		return nil
	end
	local fh = fileOpen(path, true)
	if not fh then
		return nil
	end
	local data = fileRead(fh, fileGetSize(fh) or 0)
	fileClose(fh)
	if not data or data == "" then
		return nil
	end
	return svgCreate(w, h, data)
end

local function loadProgAssets()
	if isElement(progSvg.panel) then
		return
	end
	progSvg.panel = loadSvg("assets/ui/progress_panel.svg", 400, 72)
	progSvg.track = loadSvg("assets/ui/progress_track.svg", 360, 10)
	progSvg.fill = loadSvg("assets/ui/progress_fill.svg", 360, 10)
	progSvg.accent = loadSvg("assets/ui/progress_accent_bar.svg", 3, 56)
	progSvg.pointer = loadSvg("assets/ui/progress_accent_pointer.svg", 10, 12)
end

local function loadTex()
	if not isElement(texChicken) then
		texChicken = dxCreateTexture(RES .. "assets/chicken.png", "argb", false)
	end
	if not isElement(texCheck) then
		texCheck = dxCreateTexture(RES .. "assets/check.png", "argb", false)
	end
	if not isElement(texKnife) then
		texKnife = dxCreateTexture(RES .. "assets/knife.png", "argb", false)
	end
	if not isElement(texOven) then
		texOven = dxCreateTexture(RES .. "assets/oven.png", "argb", false)
	end
	if not isElement(texPlate) then
		texPlate = dxCreateTexture(RES .. "assets/plate.png", "argb", false)
	end
	if not isElement(texChick) then
		texChick = dxCreateTexture(RES .. "assets/chick.png", "argb", false)
	end
end

local function notify(kind, msg)
	local res = getResourceFromName("crp_notify")
	if res and getResourceState(res) == "running" then
		triggerEvent("crp_notify:push", localPlayer, kind or "info", "Cocina", msg, { anchor = "left-center" })
		return
	end
	outputChatBox("[Cocina] " .. tostring(msg), 255, 255, 255, true)
end

local function distTo(pos)
	local x, y, z = getElementPosition(localPlayer)
	return getDistanceBetweenPoints3D(x, y, z, pos.x, pos.y, pos.z)
end

local function setChopControls(on)
	toggleControl("fire", not on)
	toggleControl("action", not on)
	toggleControl("aim_weapon", not on)
	toggleControl("next_weapon", not on)
	toggleControl("previous_weapon", not on)
end

local function restoreMove()
	setChopControls(false)
	if step ~= "chop" then
		setElementFrozen(localPlayer, false)
	end
	if step ~= "carry" and step ~= "deliver_hold" and step ~= "chop" then
		setPedAnimation(localPlayer)
		showCursor(false)
	end
end

local function drawWorldHint(pos, title, sub, r, g, b)
	local wx, wy = getScreenFromWorldPosition(pos.x, pos.y, pos.z + 0.45, 0.12)
	if not wx then
		return
	end
	local bounce = math.sin(getTickCount() / 220) * 6
	dxDrawText(title, wx - 180, wy - 32 + bounce, wx + 180, wy - 8 + bounce, tocolor(r, g, b, 245), 1, F("title"), "center", "center", false, false, false)
	if sub then
		dxDrawText(sub, wx - 180, wy - 6 + bounce, wx + 180, wy + 16 + bounce, tocolor(255, 255, 255, 235), 1, F("body"), "center", "center", false, false, false)
	end
end

local function chickenScreen()
	return getScreenFromWorldPosition(CFG.chicken.x, CFG.chicken.y, CFG.chicken.z + 0.08, 0.18)
end

local function clickHitsChicken(cx, cy)
	local wx, wy = chickenScreen()
	if not wx then
		return false
	end
	local r = 118 * sc
	local dx, dy = cx - wx, cy - wy
	return (dx * dx + dy * dy) <= (r * r)
end

local smokeRefreshTimer
local function clearSmoke()
	if isTimer(smokeRefreshTimer) then
		killTimer(smokeRefreshTimer)
	end
	smokeRefreshTimer = nil
	for i = 1, #smokeFx do
		if isElement(smokeFx[i]) then
			destroyElement(smokeFx[i])
		end
	end
	smokeFx = {}
end

local function spawnSmokeOnce()
	for i = 1, #smokeFx do
		if isElement(smokeFx[i]) then
			destroyElement(smokeFx[i])
		end
	end
	smokeFx = {}
	local p = CFG.smoke
	local kinds = { "steam", "vent", "smoke30lit", "overheat_car" }
	for i = 1, #kinds do
		local fx = createEffect(kinds[i], p.x + (i - 2.5) * 0.18, p.y, p.z, 0, 0, 0, 80)
		if fx then
			pcall(setEffectDensity, fx, 2)
			pcall(setEffectSpeed, fx, 0.65)
			smokeFx[#smokeFx + 1] = fx
		end
	end
end

local function startSmoke()
	spawnSmokeOnce()
	if isTimer(smokeRefreshTimer) then
		killTimer(smokeRefreshTimer)
	end
	smokeRefreshTimer = setTimer(spawnSmokeOnce, 6000, 0)
end

local ovenSteamFx = {}
local ovenSteamTimer
local function clearOvenSteam()
	if isTimer(ovenSteamTimer) then
		killTimer(ovenSteamTimer)
	end
	ovenSteamTimer = nil
	for i = 1, #ovenSteamFx do
		if isElement(ovenSteamFx[i]) then
			destroyElement(ovenSteamFx[i])
		end
	end
	ovenSteamFx = {}
end

local function spawnOvenSteamOnce()
	for i = 1, #ovenSteamFx do
		if isElement(ovenSteamFx[i]) then
			destroyElement(ovenSteamFx[i])
		end
	end
	ovenSteamFx = {}
	local o = CFG.oven
	local kinds = { "steam", "vent", "overheat_car", "smoke30lit" }
	for i = 1, #kinds do
		local fx = createEffect(kinds[i], o.x + (i - 2.5) * 0.14, o.y, o.z + 0.4, 0, 0, 0, 80)
		if fx then
			pcall(setEffectDensity, fx, 2)
			pcall(setEffectSpeed, fx, 0.6)
			ovenSteamFx[#ovenSteamFx + 1] = fx
		end
	end
end

local function startOvenSteam()
	spawnOvenSteamOnce()
	if isTimer(ovenSteamTimer) then
		killTimer(ovenSteamTimer)
	end
	ovenSteamTimer = setTimer(spawnOvenSteamOnce, 5000, 0)
end

local function playChopIdle()
	setPedAnimation(localPlayer)
end

local function playChopAnim()
	setPedAnimation(localPlayer, "KNIFE", "knife_1", 700, false, false, false, false)
	setTimer(function()
		if step == "chop" then
			setPedAnimation(localPlayer)
		end
	end, 300, 1)
end

local function playOvenAnim()
	setPedAnimation(localPlayer, "BAR", "Barserve_bottle", 2200, false, false, false, false)
	setTimer(function()
		if isElement(localPlayer) then
			setElementFrozen(localPlayer, false)
		end
	end, 2300, 1)
end

local function playSauceAnim()
	setPedAnimation(localPlayer, "PARK", "Tai_Chi_Loop", 2000, true, false, false, false)
end

local function playCarryAnim()
	setPedAnimation(localPlayer, "CARRY", "crry_prtial", 0, true, true, false, true)
end

local function startOvenBar(ms)
	ms = tonumber(ms) or CFG.ovenMs or 20000
	local res = getResourceFromName("crp_progress")
	if res and getResourceState(res) == "running" then
		exports.crp_progress:startProgress(ms, "Cocinando pollo", {
			icon = RES .. "assets/oven.png",
			subtitle = "El horno está trabajando",
		})
	end
end

local function stopOvenBar(cancelled)
	local res = getResourceFromName("crp_progress")
	if res and getResourceState(res) == "running" then
		pcall(function()
			exports.crp_progress:stopProgress(cancelled == true)
		end)
	end
end

local function drawProgressBar(frac, title, subtitle, icon)
	local panelW, panelH = 400 * sc, 72 * sc
	local px = (sx - panelW) / 2
	local py = sy * 0.80 - panelH / 2
	local pad = 16 * sc
	local accentW = 3 * sc
	local trackH = 8 * sc
	local white = tocolor(255, 255, 255, 255)
	local post = true

	if isElement(progSvg.panel) then
		dxDrawImage(px, py, panelW, panelH, progSvg.panel, 0, 0, 0, white, post)
	else
		dxDrawRectangle(px, py, panelW, panelH, tocolor(14, 14, 16, 242), post)
		dxDrawRectangle(px + 1, py + 1, panelW - 2, 2, tocolor(220, 20, 20, 255), post)
	end

	local accentX = px + 6 * sc
	local accentTop = py + 12 * sc
	local accentH = panelH - 24 * sc
	if isElement(progSvg.accent) then
		dxDrawImage(accentX, accentTop, accentW, accentH, progSvg.accent, 0, 0, 0, white, post)
	else
		dxDrawRectangle(accentX, accentTop, accentW, accentH, tocolor(220, 20, 20, 255), post)
	end
	if isElement(progSvg.pointer) then
		dxDrawImage(accentX + accentW + 1 * sc, accentTop + accentH * 0.5 - 6 * sc, 8 * sc, 12 * sc, progSvg.pointer, 0, 0, 0, white, post)
	end

	local contentX = px + pad + accentW + 8 * sc
	local contentW = panelW - pad * 2 - accentW - 8 * sc
	local titleX = contentX
	if icon and isElement(icon) then
		local iconS = 22 * sc
		dxDrawImage(contentX, py + 12 * sc, iconS, iconS, icon, 0, 0, 0, white, post)
		titleX = contentX + iconS + 8 * sc
	end

	local pct = math.floor(math.min(1, frac) * 100 + 0.5) .. "%"
	dxDrawText(pct, contentX + contentW - 42 * sc, py + 14 * sc, contentX + contentW, py + 32 * sc, tocolor(235, 32, 28, 255), 1, F("prog"), "right", "top", false, false, post)
	dxDrawText(title, titleX, py + 14 * sc, contentX + contentW - 44 * sc, py + 32 * sc, tocolor(255, 255, 255, 245), 1, F("prog"), "left", "top", true, false, post)
	if subtitle and subtitle ~= "" then
		dxDrawText(subtitle, contentX, py + 32 * sc, contentX + contentW, py + panelH - pad - trackH - 4 * sc, tocolor(180, 180, 185, 220), 1, F("progs"), "left", "top", true, false, post)
	end

	local trackY = py + panelH - pad - trackH
	if isElement(progSvg.track) then
		dxDrawImage(contentX, trackY, contentW, trackH, progSvg.track, 0, 0, 0, white, post)
	else
		dxDrawRectangle(contentX, trackY, contentW, trackH, tocolor(28, 28, 32, 230), post)
	end
	local fillW = math.floor(contentW * math.min(1, math.max(0, frac)))
	if fillW > 0 then
		if isElement(progSvg.fill) then
			dxDrawImage(contentX, trackY, fillW, trackH, progSvg.fill, 0, 0, 0, white, post)
		else
			dxDrawRectangle(contentX, trackY, fillW, trackH, tocolor(255, 255, 255, 255), post)
		end
	end
end

local drawCocina
local function setUiHook(on)
	if on and not renderOn then
		addEventHandler("onClientRender", root, drawCocina, false, "low")
		renderOn = true
	elseif not on and renderOn then
		removeEventHandler("onClientRender", root, drawCocina)
		renderOn = false
	end
end

drawCocina = function()
	local now = getTickCount()
	if step == "idle" and now > successUntil and not jobHud then
		setUiHook(false)
		return
	end

	if step == "goto_chop" then
		if distTo(CFG.chicken) <= (CFG.rangeStart or 2.2) or distTo(CFG.chopStand) <= (CFG.rangeStart or 2.2) then
			if now >= eLockUntil then
				eLockUntil = now + 800
				triggerServerEvent("crp_cocina_pollo:arriveChop", resourceRoot)
			end
		end
		drawWorldHint(CFG.chicken, "Mesa", "Ve a picar el pollo", 245, 158, 11)
	elseif step == "chop" then
		local wx, wy = chickenScreen()
		if wx then
			local bounce = math.sin(now / 160) * 7
			local size = 54 * sc
			if isElement(texChicken) then
				dxDrawImage(wx - size / 2, wy - size - 28 * sc + bounce, size, size, texChicken)
			end
			dxDrawText("CLIC EN EL POLLO", wx - 160, wy - 22 * sc + bounce, wx + 160, wy + 4 + bounce, tocolor(245, 158, 11, 250), 1, F("title"), "center", "center")
			dxDrawText("Saca el mouse y clic en la carne", wx - 180, wy + 6 + bounce, wx + 180, wy + 26 + bounce, tocolor(255, 255, 255, 230), 1, F("mini"), "center", "center")
		end
		drawProgressBar(chopProgress, "Picando pollo", "Saca el mouse y clic en la carne", texChicken)
	elseif step == "oven_in" then
		drawWorldHint(CFG.oven, "Horno", "[E] Meter pollo", 255, 140, 40)
	elseif step == "oven_wait" then
		drawWorldHint(CFG.oven, "Horno", "Cocinando...", 255, 180, 70)
	elseif step == "oven_out" then
		drawWorldHint(CFG.oven, "Horno", "[E] Sacar pollo", 80, 220, 120)
	elseif step == "sauce1" then
		drawWorldHint(CFG.bottles[1], "Salsa 1", "[E] Agarrar", 245, 158, 11)
	elseif step == "sauce2" then
		drawWorldHint(CFG.bottles[2], "Salsa 2", "[E] Agarrar", 245, 158, 11)
	elseif step == "pour1" or step == "pour2" then
		drawWorldHint(CFG.chicken, "Echar salsa encima", "[E] Verter", 255, 90, 70)
	elseif step == "carry" then
		drawWorldHint(CFG.pickup, "Mostrador", "[E] Dejar plato", 80, 220, 120)
	elseif step == "deliver" then
		drawWorldHint(CFG.pickup, "Recoger plato", "[E] Agarrar", 245, 158, 11)
	elseif step == "deliver_hold" then
		local idx = jobHud and tonumber(jobHud.targetTable)
		local t = idx and CFG.tables[idx] or CFG.tables[1]
		if t then
			drawWorldHint(t, "Mesa", "[E] Dejar plato", 80, 220, 120)
		end
	end

	if jobHud then
		local icon = isElement(texChick) and texChick or texChicken
		local cur, need
		if jobHud.role == "delivery" or step == "deliver" or step == "deliver_hold" then
			cur, need = jobHud.delivered or 0, jobHud.deliverNeed or 6
		else
			cur, need = jobHud.cooked or 0, jobHud.cookNeed or 6
		end
		local panelH = 72 * sc
		local barY = sy * 0.80 - panelH / 2
		local s = 34 * sc
		local hy = barY - 10 * sc
		dxDrawImage((sx - s) / 2, hy - s, s, s, icon, 0, 0, 0, tocolor(255, 255, 255, 245))
		dxDrawText(cur .. " / " .. need, 0, hy, sx, hy + 24 * sc, tocolor(255, 255, 255, 250), 1, F("count"), "center", "top")
	end

	if now < successUntil and (math.floor(now / 250) % 2) == 0 then
		dxDrawRectangle(0, 0, sx, sy, tocolor(22, 163, 74, 100))
		local s = 168 * sc
		if isElement(texCheck) then
			dxDrawImage((sx - s) / 2, (sy - s) / 2 - 40 * sc, s, s, texCheck)
		end
		dxDrawText("POLLO PREPARADO", 0, sy / 2 + 56 * sc, sx, sy / 2 + 96 * sc, tocolor(255, 255, 255, 255), 1, F("big"), "center", "center")
	end
end

local function attachWorldIcon(marker, image, label, rgb, size)
	if not isElement(marker) then
		return
	end
	local r = getResourceFromName("dx_world_markers")
	if not r or getResourceState(r) ~= "running" then
		return
	end
	exports.dx_world_markers:attachWorldIcon(marker, {
		image = image,
		label = label,
		size = size or 48,
		zOffset = 1.2,
		bounce = 0.2,
		auraRGB = rgb,
		iconColor = { 255, 255, 255, 255 },
		maxDrawDist = 42,
		floorAuraDist = 22,
		showFloorAura = true,
	})
end

local function destroyLocalMarker(m)
	if not isElement(m) then
		return
	end
	pcall(function()
		exports.dx_world_markers:detachWorldIcon(m)
	end)
	destroyElement(m)
end

local function makeWorkMarker(x, y, z, size, r, g, b, a)
	local m = createMarker(x, y, z - 1, "cylinder", 0.7, r or 255, g or 255, b or 255, 0)
	if m then
		setElementInterior(m, getElementInterior(localPlayer))
		setElementDimension(m, getElementDimension(localPlayer))
		setMarkerColor(m, r or 255, g or 255, b or 255, 0)
	end
	return m
end

local function destroyWorkMarkers()
	destroyLocalMarker(startMarker)
	startMarker = nil
	destroyLocalMarker(ovenMarker)
	ovenMarker = nil
	destroyLocalMarker(pickupMarker)
	pickupMarker = nil
	for i = 1, #tableMarkers do
		destroyLocalMarker(tableMarkers[i])
	end
	tableMarkers = {}
end

local function refreshWorkMarkers()
	destroyWorkMarkers()
	if step == "idle" then
		return
	end

	local cookKitchen = step == "goto_chop" or step == "chop" or step == "oven_in" or step == "oven_wait" or step == "oven_out"
		or step == "sauce1" or step == "sauce2" or step == "pour1" or step == "pour2"
	if cookKitchen then
		local p = CFG.start
		startMarker = makeWorkMarker(p.x, p.y, p.z, 0.5, 245, 158, 11, 160)
		attachWorldIcon(startMarker, RES .. "assets/chicken.png", "Pollo", { 245, 158, 11 }, 48)
	end

	if step == "oven_in" or step == "oven_wait" or step == "oven_out" then
		local o = CFG.oven
		ovenMarker = makeWorkMarker(o.x, o.y, o.z, 0.5, 255, 140, 40, 170)
		attachWorldIcon(ovenMarker, RES .. "assets/oven.png", "Horno", { 255, 140, 40 }, 36)
	end

	if step == "carry" or step == "deliver" then
		local p = CFG.pickup
		pickupMarker = makeWorkMarker(p.x, p.y, p.z, 0.5, 245, 158, 11, 160)
		attachWorldIcon(pickupMarker, RES .. "assets/plate.png", "Platos", { 245, 158, 11 }, 42)
	end

	if step == "deliver_hold" then
		local idx = jobHud and tonumber(jobHud.targetTable)
		local t = idx and CFG.tables[idx]
		if t then
			local m = makeWorkMarker(t.x, t.y, t.z, 0.5, 255, 255, 255, 150)
			tableMarkers[1] = m
			attachWorldIcon(m, RES .. "assets/plate.png", "", { 255, 255, 255 }, 34)
		end
	end
end

addEvent("crp_cocina_pollo:applyLayout", true)
addEventHandler("crp_cocina_pollo:applyLayout", resourceRoot, function(pack)
	CocinaPollo.apply(pack)
	if CocinaPollo_refreshNpcArea then
		CocinaPollo_refreshNpcArea()
	end
	setTimer(refreshWorkMarkers, 200, 1)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	triggerServerEvent("crp_cocina_pollo:requestLayout", resourceRoot)
end)

addEventHandler("onClientResourceStart", root, function(res)
	if getResourceName(res) == "dx_world_markers" then
		setTimer(refreshWorkMarkers, 200, 1)
	end
end)

local function tryJobE()
	if editorOn or isChatBoxInputActive() or isConsoleActive() then
		return
	end
	local now = getTickCount()
	if now < eLockUntil then
		return
	end
	if step == "idle" then
		return
	end
	if step == "goto_chop" then
		if distTo(CFG.chicken) <= (CFG.rangeStart or 2.2) or distTo(CFG.chopStand) <= (CFG.rangeStart or 2.2) then
			eLockUntil = now + 800
			triggerServerEvent("crp_cocina_pollo:arriveChop", resourceRoot)
		end
		return
	end
	if step == "oven_in" and distTo(CFG.oven) <= CFG.rangeOven then
		eLockUntil = now + 2400
		triggerServerEvent("crp_cocina_pollo:ovenPut", resourceRoot)
	elseif step == "oven_out" and distTo(CFG.oven) <= CFG.rangeOven then
		eLockUntil = now + 2400
		triggerServerEvent("crp_cocina_pollo:ovenTake", resourceRoot)
	elseif step == "sauce1" and distTo(CFG.bottles[1]) <= CFG.rangeBottle then
		eLockUntil = now + 500
		triggerServerEvent("crp_cocina_pollo:grabBottle", resourceRoot, 1)
	elseif step == "sauce2" and distTo(CFG.bottles[2]) <= CFG.rangeBottle then
		eLockUntil = now + 500
		triggerServerEvent("crp_cocina_pollo:grabBottle", resourceRoot, 2)
	elseif (step == "pour1" or step == "pour2") and distTo(CFG.chicken) <= CFG.rangePour then
		eLockUntil = now + 2400
		triggerServerEvent("crp_cocina_pollo:pourBottle", resourceRoot)
	elseif step == "carry" and distTo(CFG.pickup) <= (CFG.rangePickup or 1.7) then
		eLockUntil = now + 600
		triggerServerEvent("crp_cocina_pollo:dropChicken", resourceRoot)
	elseif step == "deliver" and distTo(CFG.pickup) <= (CFG.rangePickup or 1.7) then
		eLockUntil = now + 500
		triggerServerEvent("crp_cocina_pollo:pickPlate", resourceRoot)
	elseif step == "deliver_hold" then
		local idx = jobHud and tonumber(jobHud.targetTable)
		local t = idx and CFG.tables[idx]
		if t and distTo(t) <= (CFG.rangeTable or 1.55) then
			eLockUntil = now + 500
			triggerServerEvent("crp_cocina_pollo:dropTable", resourceRoot, idx)
		end
	end
end

bindKey("e", "down", tryJobE)

addEvent("crp_cocina_pollo:beginChop", true)
addEventHandler("crp_cocina_pollo:beginChop", resourceRoot, function()
	step = "chop"
	jobStep = "chop"
	chopProgress = 0
	chopLockUntil = 0
	loadTex()
	loadFonts()
	loadProgAssets()
	setChopControls(true)
	setElementInterior(localPlayer, 0)
	setElementDimension(localPlayer, 0)
	setElementPosition(localPlayer, CFG.chopStand.x, CFG.chopStand.y, CFG.chopStand.z)
	setElementRotation(localPlayer, 0, 0, CFG.chopStand.rot or 181.21949768066)
	setElementFrozen(localPlayer, true)
	playChopIdle()
	jobActive = true
	setUiHook(true)
	refreshWorkMarkers()
end)

addEvent("crp_cocina_pollo:hud", true)
addEventHandler("crp_cocina_pollo:hud", resourceRoot, function(data)
	jobHud = type(data) == "table" and data or nil
	if jobHud then
		jobActive = true
		loadTex()
		loadFonts()
		loadProgAssets()
		setUiHook(true)
	end
	refreshWorkMarkers()
end)

addEvent("crp_cocina_pollo:setStep", true)
addEventHandler("crp_cocina_pollo:setStep", resourceRoot, function(newStep)
	step = tostring(newStep or "idle")
	jobStep = step
	if step ~= "idle" then
		jobActive = true
		loadTex()
		loadFonts()
		loadProgAssets()
	end
	if step == "carry" or step == "deliver_hold" then
		setChopControls(false)
		setElementFrozen(localPlayer, false)
		playCarryAnim()
	else
		restoreMove()
	end
	if step ~= "idle" or jobHud then
		setUiHook(true)
	else
		setUiHook(false)
	end
	refreshWorkMarkers()
end)

addEvent("crp_cocina_pollo:playOven", true)
addEventHandler("crp_cocina_pollo:playOven", resourceRoot, function()
	playOvenAnim()
end)

addEvent("crp_cocina_pollo:playSauce", true)
addEventHandler("crp_cocina_pollo:playSauce", resourceRoot, function()
	playSauceAnim()
end)

addEvent("crp_cocina_pollo:playPour", true)
addEventHandler("crp_cocina_pollo:playPour", resourceRoot, function()
	playSauceAnim()
end)

addEvent("crp_cocina_pollo:ovenCook", true)
addEventHandler("crp_cocina_pollo:ovenCook", resourceRoot, function(ms)
	startOvenBar(ms)
	startOvenSteam()
end)

addEvent("crp_cocina_pollo:ovenSteam", true)
addEventHandler("crp_cocina_pollo:ovenSteam", resourceRoot, function(on)
	if on then
		startOvenSteam()
	else
		clearOvenSteam()
	end
end)

addEvent("crp_cocina_pollo:ovenReady", true)
addEventHandler("crp_cocina_pollo:ovenReady", resourceRoot, function()
	stopOvenBar(false)
	notify("success", "El pollo ya está listo")
end)

addEvent("crp_cocina_pollo:ovenStop", true)
addEventHandler("crp_cocina_pollo:ovenStop", resourceRoot, function()
	stopOvenBar(true)
	clearOvenSteam()
end)

addEvent("crp_cocina_pollo:prepared", true)
addEventHandler("crp_cocina_pollo:prepared", resourceRoot, function()
	step = "carry"
	jobStep = "carry"
	successUntil = getTickCount() + 2000
	setChopControls(false)
	setElementFrozen(localPlayer, false)
	playCarryAnim()
	setUiHook(true)
	refreshWorkMarkers()
	notify("success", "Pollo preparado")
end)

addEvent("crp_cocina_pollo:stop", true)
addEventHandler("crp_cocina_pollo:stop", resourceRoot, function()
	step = "idle"
	jobStep = "idle"
	chopProgress = 0
	jobHud = nil
	jobActive = false
	clearSmoke()
	clearOvenSteam()
	restoreMove()
	stopOvenBar(true)
	destroyWorkMarkers()
	setUiHook(true)
	setTimer(function()
		if step == "idle" and getTickCount() > successUntil then
			setUiHook(false)
		end
	end, 2100, 1)
end)

addEventHandler("onClientClick", root, function(btn, state)
	if btn ~= "left" or state ~= "down" or step ~= "chop" then
		return
	end
	local now = getTickCount()
	if now < chopLockUntil then
		if now >= chopWarnUntil then
			chopWarnUntil = now + 900
			notify("warning", "Espera 2 segundos entre cada corte")
		end
		return
	end
	local cx, cy = getCursorPosition()
	if not cx then
		return
	end
	cx, cy = cx * sx, cy * sy
	if not clickHitsChicken(cx, cy) then
		return
	end

	chopLockUntil = now + 2000
	chopProgress = math.min(1, chopProgress + (1 / CFG.chopClicks))
	playChopAnim()
	playSoundFrontEnd(1)
	if chopProgress >= 1 then
		setChopControls(false)
		triggerServerEvent("crp_cocina_pollo:chopDone", resourceRoot)
	end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	clearSmoke()
	clearOvenSteam()
	restoreMove()
	destroyWorkMarkers()
	setUiHook(false)
end)
