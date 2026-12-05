--[[ Panel Halloween fullscreen estilo AK. Calabazas: marker + icono solo a 10m. ]]

local PICO_MODEL = 333
local SKIN_F = HalloweenHW.SKIN_FANTASMA
local SKIN_G = HalloweenHW.SKIN_GHOSTFACE
local SKIN_7 = HalloweenHW.SKIN_CIVIL
local VIEW_DIST = 10
local VIEW_DIST2 = VIEW_DIST * VIEW_DIST

local sw, sh = guiGetScreenSize()
local scale = math.max(0.75, math.min(1.45, math.min(sw / 1366, sh / 768)))
local function S(v)
	return v * scale
end

local open = false
local drawing = false
local st = {
	n = 0,
	seen = false,
	skin = 0,
	collected = {},
	total = 0,
	left = 0,
}
local collectedMap = {}
local hits = {}
local previewKind = "pico"
local preview = { pico = nil, fantasma = nil, ghostface = nil }
local fondo, pumpkinTex, fontTitle, fontBlood, fontBold, fontReg, fontSmall
local hole = { x = 0, y = 0, w = 0, h = 0 }
local spin = {
	yaw = 112,
	pitch = -6,
	depthPico = 3.35,
	depthPed = 5.15,
	dragging = false,
	lastMx = nil,
	lastMy = nil,
	hold = 0,
}

local HUD_HIDE = {
	"ammo", "armour", "breath", "clock", "health", "money", "radar",
	"weapon", "area_name", "vehicle_name", "radio", "wanted",
}

local function destroyFont(f)
	if isElement(f) then
		destroyElement(f)
	end
end

local function loadFonts()
	destroyFont(fontTitle)
	destroyFont(fontBlood)
	destroyFont(fontBold)
	destroyFont(fontReg)
	destroyFont(fontSmall)
	local function fs(n)
		return math.max(8, math.floor(n * scale + 0.5))
	end
	fontTitle = dxCreateFont("halloween/fonts/title-italic.ttf", fs(22), false, "cleartype") or "default-bold"
	fontBlood = dxCreateFont("halloween/fonts/pricedown.ttf", fs(30), false, "cleartype") or "pricedown"
	fontBold = dxCreateFont("halloween/fonts/bold.ttf", fs(13), false, "cleartype") or "default-bold"
	fontReg = dxCreateFont("halloween/fonts/regular.ttf", fs(12), false, "cleartype") or "default"
	fontSmall = dxCreateFont("halloween/fonts/regular.ttf", fs(10), false, "cleartype") or "default"
end

local function loadSkins()
	local txdF = engineLoadTXD("halloween/skins/fantasma.txd")
	if txdF then
		engineImportTXD(txdF, SKIN_F)
	end
	local dffF = engineLoadDFF("halloween/skins/fantasma.dff", SKIN_F) or engineLoadDFF("halloween/skins/fantasma.dff")
	if dffF then
		engineReplaceModel(dffF, SKIN_F)
	end
	local txdG = engineLoadTXD("halloween/skins/ghostface.txd")
	if txdG then
		engineImportTXD(txdG, SKIN_G)
	end
	local dffG = engineLoadDFF("halloween/skins/ghostface.dff", SKIN_G) or engineLoadDFF("halloween/skins/ghostface.dff")
	if dffG then
		engineReplaceModel(dffG, SKIN_G)
	end
end

local function inBox(px, py, x, y, w, h)
	px, py = tonumber(px), tonumber(py)
	x, y, w, h = tonumber(x), tonumber(y), tonumber(w), tonumber(h)
	if not px or not py or not x or not y or not w or not h then
		return false
	end
	return px >= x and py >= y and px <= x + w and py <= y + h
end

local function cursorXY()
	if not isCursorShowing() then
		return -1, -1
	end
	local cx, cy = getCursorPosition()
	if not cx then
		return -1, -1
	end
	return cx * sw, cy * sh
end

local function hit(id, x, y, w, h)
	hits[#hits + 1] = { id = id, x = x, y = y, w = w, h = h }
end

local function roundRect(x, y, w, h, color, r)
	r = r or 8
	dxDrawRectangle(x + r, y, w - r * 2, h, color, false)
	dxDrawRectangle(x, y + r, r, h - r * 2, color, false)
	dxDrawRectangle(x + w - r, y + r, r, h - r * 2, color, false)
	dxDrawCircle(x + r, y + r, r, 180, 270, color, color, 12)
	dxDrawCircle(x + w - r, y + r, r, 270, 360, color, color, 12)
	dxDrawCircle(x + r, y + h - r, r, 90, 180, color, color, 12)
	dxDrawCircle(x + w - r, y + h - r, r, 0, 90, color, color, 12)
end

local function destroyPreview()
	for k, el in pairs(preview) do
		if isElement(el) then
			destroyElement(el)
		end
		preview[k] = nil
	end
	spin.dragging = false
end

local function ensurePreview()
	if not isElement(preview.pico) then
		preview.pico = createObject(PICO_MODEL, 0, 0, 0)
		if preview.pico then
			setElementCollisionsEnabled(preview.pico, false)
			setElementDoubleSided(preview.pico, true)
			setObjectScale(preview.pico, 0.62)
			setElementFrozen(preview.pico, true)
		end
	end
	if not isElement(preview.fantasma) then
		preview.fantasma = createPed(SKIN_F, 0, 0, 0, 180)
		if preview.fantasma then
			setElementFrozen(preview.fantasma, true)
			setElementCollisionsEnabled(preview.fantasma, false)
		end
	end
	if not isElement(preview.ghostface) then
		preview.ghostface = createPed(SKIN_G, 0, 0, 0, 180)
		if preview.ghostface then
			setElementFrozen(preview.ghostface, true)
			setElementCollisionsEnabled(preview.ghostface, false)
		end
	end
	for _, el in pairs(preview) do
		if isElement(el) then
			setElementInterior(el, 0)
			setElementDimension(el, getElementDimension(localPlayer))
			setElementAlpha(el, 0)
		end
	end
end

local function placePreview(kind, sx, sy, depth)
	local el = preview[kind]
	if not isElement(el) then
		return
	end
	local wx, wy, wz = getWorldFromScreenPosition(sx, sy, depth)
	if not wx then
		setElementAlpha(el, 0)
		return
	end
	if (not spin.dragging) and (getTickCount() - (spin.hold or 0) > 900) then
		spin.yaw = (spin.yaw or 0) + 0.22
	end
	setElementPosition(el, wx, wy, wz)
	setElementInterior(el, 0)
	setElementDimension(el, getElementDimension(localPlayer))
	if getElementType(el) == "ped" then
		setElementRotation(el, spin.pitch or -6, 0, spin.yaw or 0)
		setElementAlpha(el, 255)
	else
		setElementRotation(el, spin.pitch or -6, 0, spin.yaw or 0)
		setElementAlpha(el, 255)
	end
end

local function coverWorldExceptHole()
	local hx, hy, hw, hh = hole.x, hole.y, hole.w, hole.h
	local dark = tocolor(10, 8, 12, 255)
	dxDrawRectangle(0, 0, hx, sh, dark, false)
	dxDrawRectangle(hx, 0, hw, hy, dark, false)
	dxDrawRectangle(hx, hy + hh, hw, sh - (hy + hh), dark, false)
	dxDrawRectangle(hx + hw, 0, sw - (hx + hw), sh, dark, false)
	if isElement(fondo) then
		dxDrawImage(0, 0, hx, sh, fondo, 0, 0, 0, tocolor(78, 82, 88, 255), false)
		dxDrawRectangle(0, 0, hx, sh, tocolor(6, 4, 8, 168), false)
	end
	dxDrawRectangle(hx, hy + hh, hw, sh - (hy + hh), tocolor(8, 10, 18, 255), false)
end

local function setPanelHud(hidden)
	for i = 1, #HUD_HIDE do
		setPlayerHudComponentVisible(HUD_HIDE[i], not hidden)
	end
	if setCloudsEnabled then
		setCloudsEnabled(not hidden)
	end
end

local function lockPreviewCamera()
	local x, y, z = getElementPosition(localPlayer)
	setCameraMatrix(x - 0.15, y - 0.05, z + 1400.22, x + 0.55, y + 2.85, z + 1400)
	if setCameraInterior then
		setCameraInterior(0)
	end
end

local function restoreCamera()
	if setCameraInterior then
		setCameraInterior(getElementInterior(localPlayer))
	end
	setCameraTarget(localPlayer)
	if resetSkyGradient then
		resetSkyGradient()
	end
end

local drawPanel
local nearby = {}
local markers = {}
local iconDrawing = false
local debugBlips = {}
local debugOn = false
local drawPumpkinIcons

local function setDrawing(on)
	if on then
		if drawing then
			return
		end
		addEventHandler("onClientRender", root, drawPanel, true, "low-5")
		drawing = true
		return
	end
	if not drawing then
		return
	end
	removeEventHandler("onClientRender", root, drawPanel)
	drawing = false
end

local function setIconDrawing(on)
	if on then
		if iconDrawing then
			return
		end
		addEventHandler("onClientRender", root, drawPumpkinIcons, true, "low-6")
		iconDrawing = true
		return
	end
	if not iconDrawing then
		return
	end
	removeEventHandler("onClientRender", root, drawPumpkinIcons)
	iconDrawing = false
end

local inputOn = false
local onPanelClick, onPanelKey, onPanelMove

local function stopInput()
	if not inputOn then
		return
	end
	removeEventHandler("onClientClick", root, onPanelClick)
	removeEventHandler("onClientKey", root, onPanelKey)
	removeEventHandler("onClientCursorMove", root, onPanelMove)
	inputOn = false
end

local function startInput()
	if inputOn then
		return
	end
	addEventHandler("onClientClick", root, onPanelClick)
	addEventHandler("onClientKey", root, onPanelKey)
	addEventHandler("onClientCursorMove", root, onPanelMove)
	inputOn = true
end

local function destroyMarker(i)
	if isElement(markers[i]) then
		destroyElement(markers[i])
	end
	markers[i] = nil
end

local function clearNearbyMarkers()
	for i in pairs(markers) do
		destroyMarker(i)
	end
	nearby = {}
	setIconDrawing(false)
end

local function closePanel(silent)
	if not open and silent then
		setDrawing(false)
		stopInput()
		destroyPreview()
		return
	end
	open = false
	showCursor(false)
	setDrawing(false)
	stopInput()
	destroyPreview()
	setElementFrozen(localPlayer, false)
	toggleAllControls(true)
	setPanelHud(false)
	restoreCamera()
	if not silent then
		triggerServerEvent("hw:visto", localPlayer)
	end
end

local function openPanel()
	if open then
		return
	end
	open = true
	showCursor(true)
	setElementFrozen(localPlayer, true)
	toggleAllControls(false)
	setPanelHud(true)
	if setSkyGradient then
		setSkyGradient(18, 8, 6, 42, 14, 8)
	end
	clearNearbyMarkers()
	spin.yaw = 112
	spin.pitch = -6
	spin.hold = 0
	ensurePreview()
	startInput()
	setDrawing(true)
end

drawPanel = function()
	if not open then
		setDrawing(false)
		return
	end
	sw, sh = guiGetScreenSize()
	hits = {}
	st.left = HalloweenHW.secondsLeft()
	lockPreviewCamera()

	local leftW = math.floor(sw * 0.50)
	local bottomH = math.floor(S(228))
	hole.x = leftW
	hole.y = math.floor(S(18))
	hole.w = sw - leftW
	hole.h = sh - hole.y - bottomH
	if hole.h < 180 then
		hole.h = math.max(120, sh - hole.y - math.floor(S(160)))
		bottomH = sh - hole.y - hole.h
	end

	ensurePreview()
	for k, el in pairs(preview) do
		if isElement(el) then
			setElementAlpha(el, 0)
		end
	end
	local depth = previewKind == "pico" and spin.depthPico or spin.depthPed
	local sy = previewKind == "pico" and (hole.y + hole.h * 0.50) or (hole.y + hole.h * 0.78)
	placePreview(previewKind, hole.x + hole.w * 0.5, sy, depth)

	coverWorldExceptHole()

	local mx, my = cursorXY()
	local pad = S(36)
	local needPico = HalloweenHW.NEED_PICO
	local needGhost = HalloweenHW.NEED_GHOSTFACE
	local needFant = HalloweenHW.NEED_FANTASMA

	dxDrawText("EVENTO HALLOWEEN", pad, S(22), pad + S(280), S(50), tocolor(255, 255, 255, 255), 1, fontBold, "left", "center", false, false, false)
	dxDrawText("TEMPORADA 1", pad + S(292), S(22), pad + S(460), S(50), tocolor(255, 150, 80, 220), 1, fontBold, "left", "center", false, false, false)
	dxDrawRectangle(pad, S(50), S(118), 2, tocolor(255, 255, 255, 255), false)

	local closeS = S(32)
	local cx, cy = leftW - closeS - S(18), S(18)
	local closeHot = inBox(mx, my, cx, cy, closeS, closeS)
	roundRect(cx, cy, closeS, closeS, closeHot and tocolor(180, 32, 32, 255) or tocolor(28, 12, 14, 255), 6)
	dxDrawText("X", cx, cy, cx + closeS, cy + closeS, tocolor(255, 255, 255, 255), 1, fontBold, "center", "center", false, false, false)
	hit("close", cx, cy, closeS, closeS)

	local cd = HalloweenHW.formatCountdown(st.left)
	dxDrawText(cd, pad, S(58), leftW - pad, S(108), tocolor(40, 0, 0, 220), 1, fontBlood, "left", "center", false, false, false)
	dxDrawText(cd, pad, S(54), leftW - pad, S(104), tocolor(196, 18, 28, 255), 1, fontBlood, "left", "center", false, false, false)

	dxDrawText("¡NUEVO EVENTO DE HALLOWEEN!", pad, S(108), leftW - pad, S(142), tocolor(255, 236, 230, 255), 1, fontTitle, "left", "center", true, false, false)
	local text = "Recorre Los Santos y recoge las calabazas. El pico ceremonial pide las " .. needPico .. ". Ghostface a las " .. needGhost .. ". Fantasma a las " .. needFant .. ". Arrastra el 3D con el mouse."
	dxDrawText(text, pad, S(146), leftW - pad, S(202), tocolor(210, 205, 200, 230), 1, fontReg, "left", "top", true, true, false)

	local have = tonumber(st.n) or 0
	local lack = math.max(0, needPico - have)
	local barX, barY, barW, barH = pad, S(206), leftW - pad * 2, S(22)
	roundRect(barX, barY, barW, barH, tocolor(20, 12, 10, 255), 8)
	local fill = math.min(1, have / math.max(1, needPico))
	if fill > 0 then
		roundRect(barX + 2, barY + 2, (barW - 4) * fill, barH - 4, tocolor(232, 108, 28, 255), 6)
	end
	dxDrawText(have .. " / " .. needPico .. "   ·   faltan " .. lack, barX, barY, barX + barW, barY + barH, tocolor(255, 245, 230, 255), 1, fontBold, "center", "center", false, false, false)

	local function rewardCard(rx, ry, rw, rh, title, needN, kind)
		local unlocked = have >= needN
		local hotCard = inBox(mx, my, rx, ry, rw, rh)
		roundRect(rx, ry, rw, rh, hotCard and tocolor(22, 16, 18, 255) or tocolor(14, 10, 12, 255), 10)
		dxDrawRectangle(rx, ry, 4, rh, unlocked and tocolor(40, 180, 90, 255) or tocolor(180, 40, 40, 255), false)
		dxDrawText(title, rx + S(16), ry + S(8), rx + rw - S(12), ry + S(30), tocolor(255, 230, 210, 255), 1, fontBold, "left", "center", false, false, false)
		dxDrawText(unlocked and "DESBLOQUEADA" or ("A las " .. needN .. " calabazas"), rx + S(16), ry + S(28), rx + rw - S(12), ry + S(48), unlocked and tocolor(90, 210, 120, 255) or tocolor(180, 150, 140, 230), 1, fontSmall, "left", "center", false, false, false)
		local bx, by, bw, bh = rx + S(14), ry + rh - S(36), rw * 0.42, S(26)
		local b2x = bx + bw + S(8)
		local hot1 = unlocked and inBox(mx, my, bx, by, bw, bh)
		local hot2 = inBox(mx, my, b2x, by, bw, bh)
		roundRect(bx, by, bw, bh, hot1 and tocolor(210, 90, 30, 255) or tocolor(90, 40, 20, 255), 6)
		dxDrawText(unlocked and "EQUIPAR" or "BLOQUEADA", bx, by, bx + bw, by + bh, tocolor(255, 255, 255, unlocked and 255 or 140), 1, fontSmall, "center", "center", false, false, false)
		if unlocked then
			hit("eq_" .. kind, bx, by, bw, bh)
		end
		roundRect(b2x, by, bw, bh, hot2 and tocolor(70, 70, 80, 255) or tocolor(35, 35, 42, 255), 6)
		dxDrawText("VER 3D", b2x, by, b2x + bw, by + bh, tocolor(230, 230, 230, 255), 1, fontSmall, "center", "center", false, false, false)
		hit("prev_" .. kind, b2x, by, bw, bh)
	end

	local cardW, cardH = leftW - pad * 2, S(86)
	rewardCard(pad, S(242), cardW, cardH, "PICO CEREMONIAL", needPico, "pico")
	rewardCard(pad, S(336), cardW, cardH, "GHOSTFACE", needGhost, "ghostface")
	rewardCard(pad, S(430), cardW, cardH, "FANTASMA", needFant, "fantasma")

	local sevenW, sevenH = cardW, S(34)
	local sevenX, sevenY = pad, S(526)
	local sevenHot = inBox(mx, my, sevenX, sevenY, sevenW, sevenH)
	roundRect(sevenX, sevenY, sevenW, sevenH, sevenHot and tocolor(80, 80, 90, 255) or tocolor(28, 28, 34, 255), 8)
	dxDrawText("PONER SKIN 7", sevenX, sevenY, sevenX + sevenW, sevenY + sevenH, tocolor(235, 235, 240, 255), 1, fontBold, "center", "center", false, false, false)
	hit("eq_civil", sevenX, sevenY, sevenW, sevenH)

	local px, py, pw = hole.x, hole.y + hole.h, hole.w
	dxDrawRectangle(px, py, pw, S(6), tocolor(232, 108, 28, 255), false)
	dxDrawRectangle(px, py + S(6), pw, S(46), tocolor(180, 40, 28, 255), false)
	local label = previewKind == "pico" and "PICO  ·  TEMPORADA 1" or (previewKind == "fantasma" and "SKIN FANTASMA" or "SKIN GHOSTFACE")
	dxDrawText(label, px + S(18), py + S(6), px + pw - S(18), py + S(52), tocolor(255, 255, 255, 255), 1, fontTitle, "left", "center", true, false, false)
	local sub = previewKind == "pico" and ("Completa las " .. needPico .. " calabazas del mapa.")
		or (previewKind == "ghostface" and ("Desbloquea a las " .. needGhost .. " calabazas.") or ("Desbloquea a las " .. needFant .. " calabazas."))
	dxDrawText(sub, px + S(18), py + S(60), px + pw - S(18), py + S(92), tocolor(230, 235, 245, 255), 1, fontSmall, "left", "top", true, true, false)
	dxDrawText("Arrastra con el mouse  ·  rueda para zoom", px + S(18), py + S(96), px + pw - S(18), py + S(118), tocolor(200, 170, 150, 255), 1, fontSmall, "left", "center", false, false, false)

	local btnW, btnH = S(220), S(48)
	local bx, by = px + S(18), sh - S(70)
	local cbHot = inBox(mx, my, bx, by, btnW, btnH)
	roundRect(bx, by, btnW, btnH, cbHot and tocolor(180, 35, 35, 255) or tocolor(110, 22, 22, 255), 8)
	dxDrawText("CERRAR", bx, by, bx + btnW, by + btnH, tocolor(255, 255, 255, 255), 1, fontBold, "center", "center", false, false, false)
	hit("close", bx, by, btnW, btnH)
end

local function onHit(id)
	if id == "close" then
		closePanel()
	elseif id == "prev_pico" or id == "prev_fantasma" or id == "prev_ghostface" then
		previewKind = id:sub(6)
		spin.hold = 0
	elseif id == "eq_civil" then
		triggerServerEvent("hw:equipar", localPlayer, SKIN_7)
	elseif id == "eq_pico" then
		triggerServerEvent("hw:equipar", localPlayer, "pico")
	elseif id == "eq_fantasma" then
		triggerServerEvent("hw:equipar", localPlayer, SKIN_F)
	elseif id == "eq_ghostface" then
		triggerServerEvent("hw:equipar", localPlayer, SKIN_G)
	end
end

onPanelClick = function(btn, state, ax, ay)
	if not open then
		return
	end
	if btn ~= "left" then
		if state ~= "down" then
			spin.dragging = false
		end
		return
	end
	if state == "up" then
		if spin.dragging then
			spin.hold = getTickCount()
		end
		spin.dragging = false
		return
	end
	if state ~= "down" then
		return
	end
	local mx, my = cursorXY()
	if tonumber(ax) and tonumber(ay) then
		mx, my = tonumber(ax), tonumber(ay)
	end
	for i = #hits, 1, -1 do
		local h = hits[i]
		if inBox(mx, my, h.x, h.y, h.w, h.h) then
			onHit(h.id)
			cancelEvent()
			return
		end
	end
	if inBox(mx, my, hole.x, hole.y, hole.w, hole.h) then
		spin.dragging = true
		spin.hold = getTickCount()
		spin.lastMx, spin.lastMy = mx, my
		cancelEvent()
	end
end

onPanelMove = function(_, _, ax, ay)
	if not open or not spin.dragging then
		return
	end
	if spin.lastMx then
		spin.yaw = (spin.yaw or 0) - (ax - spin.lastMx) * 0.45
		spin.pitch = math.max(-35, math.min(35, (spin.pitch or -6) + (ay - spin.lastMy) * 0.28))
		spin.hold = getTickCount()
	end
	spin.lastMx, spin.lastMy = ax, ay
end

onPanelKey = function(key, down)
	if not open or not down then
		return
	end
	if key == "escape" then
		closePanel()
		cancelEvent()
		return
	end
	if key == "mouse_wheel_up" or key == "mouse_wheel_down" then
		local mx, my = cursorXY()
		if inBox(mx, my, hole.x, hole.y, hole.w, hole.h) then
			local dir = (key == "mouse_wheel_up") and -0.18 or 0.18
			if previewKind == "pico" then
				spin.depthPico = math.max(2.2, math.min(5.2, spin.depthPico + dir))
			else
				spin.depthPed = math.max(3.4, math.min(7.2, spin.depthPed + dir))
			end
			cancelEvent()
		end
	end
end

local function makeMarker(i)
	if isElement(markers[i]) or collectedMap[i] then
		return
	end
	local p = HalloweenHW.POS[i]
	if not p then
		return
	end
	local mk = createMarker(p.x, p.y, p.z - 0.95, "cylinder", 1.25, 255, 120, 20, 90)
	if not mk then
		return
	end
	setElementInterior(mk, 0)
	setElementDimension(mk, 0)
	markers[i] = mk
	addEventHandler("onClientMarkerHit", mk, function(hitEl, dimMatch)
		if hitEl ~= localPlayer or dimMatch == false then
			return
		end
		if collectedMap[i] or isPedInVehicle(localPlayer) or open then
			return
		end
		triggerServerEvent("hw:recoger", localPlayer, i)
	end)
end

drawPumpkinIcons = function()
	if open then
		setIconDrawing(false)
		return
	end
	if #nearby == 0 or not isElement(pumpkinTex) then
		setIconDrawing(false)
		return
	end
	local px, py, pz = getElementPosition(localPlayer)
	local bob = math.sin(getTickCount() * 0.0042) * 0.14
	local size = 0.92
	for n = 1, #nearby do
		local i = nearby[n]
		if not collectedMap[i] then
			local p = HalloweenHW.POS[i]
			if p then
				local z = p.z + 1.18 + bob
				dxDrawMaterialLine3D(p.x, p.y, z + size * 0.55, p.x, p.y, z - size * 0.55, pumpkinTex, size, tocolor(255, 255, 255, 255), px, py, pz)
			end
		end
	end
end

local function scanNearby()
	if open then
		if #nearby > 0 then
			clearNearbyMarkers()
		end
		return
	end
	if getElementInterior(localPlayer) ~= 0 or getElementDimension(localPlayer) ~= 0 then
		if #nearby > 0 then
			clearNearbyMarkers()
		end
		return
	end
	local px, py, pz = getElementPosition(localPlayer)
	local nextList = {}
	local want = {}
	local pos = HalloweenHW.POS
	local range2 = debugOn and (80 * 80) or VIEW_DIST2
	for i = 1, #pos do
		if not collectedMap[i] then
			local p = pos[i]
			local dx, dy = px - p.x, py - p.y
			local d2 = dx * dx + dy * dy
			if d2 <= range2 then
				local dz = pz - p.z
				if d2 + dz * dz <= range2 then
					nextList[#nextList + 1] = i
					want[i] = true
					if d2 <= VIEW_DIST2 then
						makeMarker(i)
					end
				end
			end
		end
	end
	for i in pairs(markers) do
		if not want[i] then
			destroyMarker(i)
		end
	end
	nearby = nextList
	setIconDrawing(#nearby > 0)
end

local function clearDebugBlips()
	for i = 1, #debugBlips do
		if isElement(debugBlips[i]) then
			destroyElement(debugBlips[i])
		end
	end
	debugBlips = {}
end

local function toggleDebugAll()
	debugOn = not debugOn
	clearDebugBlips()
	if not debugOn then
		outputChatBox("#FF7A22[Halloween] #FFFFFFOculté las calabazas del mapa.", 255, 255, 255, true)
		return
	end
	local pos = HalloweenHW.POS
	for i = 1, #pos do
		local p = pos[i]
		local blip = createBlip(p.x, p.y, p.z, 0, 2, 255, 140, 30, 255, 0, 99999)
		if blip then
			debugBlips[#debugBlips + 1] = blip
		end
	end
	outputChatBox("#FF7A22[Halloween] #FFFFFFMostrando " .. #pos .. " posiciones de calabaza.", 255, 255, 255, true)
end

addEvent("hw:verTodas", true)
addEventHandler("hw:verTodas", localPlayer, toggleDebugAll)

addEvent("hw:ocultar", true)
addEventHandler("hw:ocultar", localPlayer, function(index)
	index = tonumber(index)
	if not index then
		return
	end
	collectedMap[index] = true
	destroyMarker(index)
end)

addEvent("hw:sync", true)
addEventHandler("hw:sync", localPlayer, function(payload, openIt)
	if type(payload) ~= "table" then
		return
	end
	st.n = tonumber(payload.n) or 0
	st.seen = payload.seen and true or false
	st.skin = tonumber(payload.skin) or 0
	st.total = tonumber(payload.total) or #HalloweenHW.POS
	st.left = tonumber(payload.left) or HalloweenHW.secondsLeft()
	collectedMap = {}
	if type(payload.collected) == "table" then
		for i = 1, #payload.collected do
			local id = tonumber(payload.collected[i])
			if id then
				collectedMap[id] = true
			end
		end
	end
	clearNearbyMarkers()
	if openIt then
		openPanel()
	end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	fondo = dxCreateTexture("halloween/img/fondo.png", "argb", true, "clamp")
	pumpkinTex = dxCreateTexture("halloween/img/calabaza.png", "argb", true, "clamp")
	loadFonts()
	loadSkins()
	setTimer(scanNearby, 280, 0)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	closePanel(true)
	clearNearbyMarkers()
	clearDebugBlips()
	destroyPreview()
end)
