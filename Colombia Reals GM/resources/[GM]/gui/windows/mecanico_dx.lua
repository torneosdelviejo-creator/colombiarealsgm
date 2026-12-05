--[[ Panel mecánico DX — estilo conquista: cristal oscuro, cards, barra 20s. ]]

addEvent("onPlayerOpenMecanico", true)

MecaDX = MecaDX or {}

local sw, sh = guiGetScreenSize()
local S = function(n)
	return (GuiTheme and GuiTheme.S and GuiTheme.S(n)) or (n * math.max(0.7, math.min(sw / 1600, sh / 900)))
end
local COL = (GuiTheme and GuiTheme.COL) or {
	glass = { 18, 18, 24 },
	text = { 240, 242, 248 },
	textDim = { 150, 154, 168 },
	accent = { 46, 180, 90 },
	card = { 30, 30, 40 },
	red = { 225, 38, 48 },
	gold = { 240, 175, 40 },
}
local function c(t, a)
	if GuiTheme and GuiTheme.c then
		return GuiTheme.c(t, a)
	end
	return tocolor(t[1], t[2], t[3], a or 255)
end
local function txt(text, x1, y1, x2, y2, color, font, ax, ay, clip, wrap)
	dxDrawText(
		tostring(text or ""),
		x1, y1, x2 or x1, y2 or y1,
		color or tocolor(255, 255, 255, 255),
		1,
		font or "default-bold",
		ax or "left",
		ay or "top",
		clip == true,
		wrap == true,
		true
	)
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
	r = math.max(0, math.min(r or 0, math.floor(w / 2), math.floor(h / 2)))
	if edge then
		roundFill(x, y, w, h, r, edge)
		local b = 1.5
		roundFill(x + b, y + b, w - b * 2, h - b * 2, math.max(0, r - b), col)
		return
	end
	roundFill(x, y, w, h, r, col)
end

local function makeFont(size, fallback)
	local f = dxCreateFont("dxGUI/fonts/main.ttf", size)
	if f and isElement(f) then
		return f
	end
	return fallback
end
local fontTitle = makeFont(math.max(12, math.floor(S(16))), "default-bold")
local fontBody = makeFont(math.max(11, math.floor(S(13))), "default-bold")
local fontMini = makeFont(math.max(10, math.floor(S(11))), "default")
local fontBig = makeFont(math.max(14, math.floor(S(20))), "default-bold")

local TEX = {}
local function tex(path)
	if TEX[path] ~= nil then
		return TEX[path] or nil
	end
	local t = dxCreateTexture(path, "argb", false, "clamp")
	TEX[path] = isElement(t) and t or false
	return TEX[path] or nil
end

local STROKE = tocolor(58, 62, 74, 255)
local STROKE_HOT = tocolor(46, 180, 90, 220)
local STROKE_DANGER = tocolor(200, 60, 70, 200)

local F = {}
local G = {
	visible = false,
	renderOn = false,
	page = "repair",
	scroll = 0,
	hoverId = nil,
	clickLock = 0,
	armorVeh = nil,
	piezasNow = 0,
	work = { active = false, label = "", start = 0, ms = 20000, ok = false },
	tunningParts = { installed = {}, removed = {}, cost = 0 },
	previewMode = true,
	previewName = nil,
	previewId = nil,
	previewCam = false,
	previewed = {},
	origSlot = {},
	camAng = 45,
	camDist = 6.4,
	camH = 1.15,
	camDrag = false,
	camLastX = 0,
	repairLoop = nil,
	uiBox = { x = 0, y = 0, w = 0, h = 0 },
	stickerDraft = { id = 0, ox = 0, oy = 0, name = nil },
	stickerLayers = {},
	stickerEdit = 1,
	titleEdit = nil,
	vinylDraft = { id = nil },
	STICKER_STEP = 0.022,
	STICKER_MAX = 0.55,
	MECA_STICKERS = {
		{ id = 5, title = "Garras Monster", desc = "Garras verdes.", file = ":veh_stickers/img/05_monster.png" },
		{ id = 1, title = "Garras negras", desc = "Arañazos negros.", file = ":veh_stickers/img/01_garras.png" },
		{ id = 11, title = "Garras rojas", desc = "Arañazos rojos.", file = ":veh_stickers/img/11_garras_rojas.png" },
		{ id = 7, title = "Líneas rojas", desc = "Franjas racing.", file = ":veh_stickers/img/07_rojas.png" },
		{ id = 12, title = "Líneas negras", desc = "Franjas negras.", file = ":veh_stickers/img/07_rojas.png" },
		{ id = 13, title = "Camo verde", desc = "Cubre todo el coche.", file = ":veh_stickers/img/13_camo_verde.png", kind = "camo" },
		{ id = 14, title = "Camo rojo", desc = "Cubre todo el coche.", file = ":veh_stickers/img/14_camo_rojo.png", kind = "camo" },
		{ id = 15, title = "Camo azul", desc = "Cubre todo el coche.", file = ":veh_stickers/img/15_camo_azul.png", kind = "camo" },
		{ id = 100, title = "Título", desc = "Escribe el texto abajo.", kind = "title" },
	},
	VINYL_ROWS = {
		{ id = 0, title = "Vinilo 1", desc = "Paintjob 1. Vista previa gratis." },
		{ id = 1, title = "Vinilo 2", desc = "Paintjob 2. Vista previa gratis." },
		{ id = 2, title = "Vinilo 3", desc = "Paintjob 3. Vista previa gratis." },
	},
	TABS = {
		{ id = "repair", title = "Reparar", desc = "Chasis, motor y ruedas", icon = "images/mecanico/1.png" },
		{ id = "wheels", title = "Ruedas", desc = "Llantas de tunning", icon = "images/mecanico/4.png" },
		{ id = "tunning", title = "Tunning", desc = "Piezas exteriores", icon = "images/mecanico/5.png" },
		{ id = "vinyl", title = "Vinilos", desc = "Paintjobs del coche", icon = "images/mecanico/vini.png" },
		{ id = "stickers", title = "Stickers", desc = "Garras y franjas", icon = "images/mecanico/vini.png" },
		{ id = "color", title = "Color", desc = "Pintura y faros", icon = "images/mecanico/6.png" },
		{ id = "fases", title = "Fases", desc = "Motor y frenos", icon = "images/mecanico/7.png" },
		{ id = "armor", title = "Blindaje", desc = "Niveles 1 a 4", icon = "images/blindajeVeh.png" },
		{ id = "extra", title = "Extras", desc = "Cerradura, alarma, marchas", icon = "images/mecanico/9.png" },
	},
	ARMOR = {
		{ lv = 1, title = "Blindaje nv. 1", desc = "Soporta un 20% más de daño.", price = 500000 },
		{ lv = 2, title = "Blindaje nv. 2", desc = "Soporta un 35% más de daño.", price = 1000000 },
		{ lv = 3, title = "Blindaje nv. 3", desc = "Soporta un 50% más de daño.", price = 1500000 },
		{ lv = 4, title = "Blindaje nv. 4", desc = "Soporta un 70% más de daño.", price = 2000000 },
	},
	hits = {},
}

function F.money(n)
	n = math.floor(tonumber(n) or 0)
	local s = tostring(n)
	local k
	while true do
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1.%2")
		if k == 0 then
			break
		end
	end
	return "$" .. s
end

function F.currentVeh()
	local v = getPedOccupiedVehicle(localPlayer)
	if isElement(v) then
		return v
	end
	if isElement(G.armorVeh) then
		return G.armorVeh
	end
	return nil
end

function F.countPiezas()
	if not exports.items or not exports.items.get then
		return 0
	end
	local items = exports.items:get(localPlayer) or {}
	local total = 0
	for _, v in ipairs(items) do
		if tonumber(v.item) == 34 then
			total = total + (tonumber(v.value) or 0)
		end
	end
	return total
end

function F.engineNeedsRepair(veh)
	if not isElement(veh) then
		return false
	end
	if getElementData(veh, "motor_danado") then
		return true
	end
	return getElementHealth(veh) < 850
end

function F.chassisNeedsRepair(veh)
	if not isElement(veh) then
		return false
	end
	for i = 0, 5 do
		local st = getVehicleDoorState(veh, i)
		if st == 2 or st == 3 or st == 4 then
			if not (getElementModel(veh) == 568 and st == 4) then
				return true
			end
		end
	end
	return false
end

function F.wheelsNeedRepair(veh)
	if not isElement(veh) then
		return false, { false, false, false, false }
	end
	local w1, w2, w3, w4 = getVehicleWheelStates(veh)
	return (w1 or 0) > 0 or (w2 or 0) > 0 or (w3 or 0) > 0 or (w4 or 0) > 0, { (w1 or 0) > 0, (w2 or 0) > 0, (w3 or 0) > 0, (w4 or 0) > 0 }
end

function F.ensureDutyStart()
	if not getElementData(localPlayer, "dutym") then
		return
	end
	if not getElementData(localPlayer, "meca:dutyStart") then
		setElementData(localPlayer, "meca:dutyStart", getRealTime().timestamp, false)
	end
end

function F.dutyTimeText()
	if not getElementData(localPlayer, "dutym") then
		return "Fuera de servicio"
	end
	F.ensureDutyStart()
	local start = tonumber(getElementData(localPlayer, "meca:dutyStart")) or getRealTime().timestamp
	local sec = math.max(0, getRealTime().timestamp - start)
	return string.format("%02d:%02d:%02d", math.floor(sec / 3600), math.floor((sec % 3600) / 60), sec % 60)
end

function F.drawIcon(path, x, y, size, color)
	local t = path and tex(path)
	if not t then
		return false
	end
	dxDrawImage(x, y, size, size, t, 0, 0, 0, color or tocolor(255, 255, 255, 255), true)
	return true
end

function F.inBox(px, py, x, y, w, h)
	return px >= x and py >= y and px <= x + w and py <= y + h
end

function F.addHit(id, x, y, w, h, fn)
	G.hits[#G.hits + 1] = { id = id, x = x, y = y, w = w, h = h, fn = fn }
end

function F.cursor()
	if not isCursorShowing() then
		return -1, -1
	end
	local cx, cy = getCursorPosition()
	if not cx then
		return -1, -1
	end
	return cx * sw, cy * sh
end

function F.requestWork(kind, a, b, c, d)
	if G.work.active then
		outputChatBox("Ya hay un trabajo en curso.", 255, 180, 80)
		F.playSfx("error")
		return
	end
	if getTickCount() - G.clickLock < 400 then
		return
	end
	G.clickLock = getTickCount()
	F.playSfx("click")
	triggerServerEvent("mecanicoDX:work", localPlayer, kind, a, b, c, d)
end

F.playSfx = function(kind)
	local function sfx(fn, ...)
		local ok, snd = pcall(fn, ...)
		if ok then
			return snd
		end
		return nil
	end
	if kind == "click" then
		playSoundFrontEnd(7)
	elseif kind == "preview" then
		playSoundFrontEnd(1)
		local veh = F.currentVeh()
		if isElement(veh) then
			local x, y, z = getElementPosition(veh)
			sfx(playSFX3D, "genrl", 52, 17, x, y, z + 0.4, false)
		else
			sfx(playSFX, "genrl", 52, 17, false)
		end
	elseif kind == "repair_start" then
		if isElement(G.repairLoop) then
			stopSound(G.repairLoop)
		end
		G.repairLoop = sfx(playSFX, "genrl", 75, 1, true)
		if not isElement(G.repairLoop) then
			G.repairLoop = sfx(playSFX, "genrl", 52, 8, true)
		end
		local veh = F.currentVeh()
		if isElement(veh) then
			local x, y, z = getElementPosition(veh)
			sfx(playSFX3D, "genrl", 52, 3, x, y, z + 0.3, false)
		end
	elseif kind == "repair_stop" then
		if isElement(G.repairLoop) then
			stopSound(G.repairLoop)
		end
		G.repairLoop = nil
		playSoundFrontEnd(46)
	elseif kind == "repair_fail" then
		if isElement(G.repairLoop) then
			stopSound(G.repairLoop)
		end
		G.repairLoop = nil
		playSoundFrontEnd(4)
	elseif kind == "ok" then
		playSoundFrontEnd(46)
	elseif kind == "error" then
		playSoundFrontEnd(4)
	end
end

function F.updatePreviewCam()
	if not G.previewCam then
		return
	end
	local veh = F.currentVeh()
	if not isElement(veh) then
		return
	end
	if not G.camDrag and G.page ~= "stickers" then
		G.camAng = (G.camAng + 0.16) % 360
	end
	local x, y, z = getElementPosition(veh)
	local _, _, rz = getElementRotation(veh)
	local rad = math.rad(rz + G.camAng)
	local cx = x - math.sin(rad) * G.camDist
	local cy = y - math.cos(rad) * G.camDist
	setCameraMatrix(cx, cy, z + G.camH + 0.55, x, y, z + 0.35)
end

function F.startPreviewCam()
	if G.previewCam then
		return
	end
	G.previewCam = true
	if G.page == "stickers" then
		G.camAng = 95
		G.camDist = 6.0
	elseif G.page == "vinyl" then
		G.camAng = 35
		G.camDist = 7.0
	else
		G.camAng = 50
	end
	setElementAlpha(localPlayer, 0)
	local veh = F.currentVeh()
	if isElement(veh) then
		setCameraInterior(getElementInterior(veh) or 0)
	end
end

function F.stopPreviewCam()
	if not G.previewCam then
		return
	end
	G.previewCam = false
	G.camDrag = false
	if isElement(localPlayer) then
		setElementAlpha(localPlayer, 255)
		setCameraTarget(localPlayer)
	end
end

function F.isStudio()
	return G.page == "wheels" or G.page == "tunning" or G.page == "stickers" or G.page == "vinyl"
end

function F.stickerExport(name, veh, a, b, c)
	local res = getResourceFromName("veh_stickers")
	if not res or getResourceState(res) ~= "running" then
		return nil
	end
	local ok, result = pcall(function()
		if name == "previewSticker" then
			return exports.veh_stickers:previewSticker(veh, a, b, c)
		end
		if name == "previewLayers" then
			return exports.veh_stickers:previewLayers(veh, a)
		end
		if name == "restoreSticker" then
			return exports.veh_stickers:restoreSticker(veh)
		end
		return nil
	end)
	if not ok then
		return nil
	end
	return result
end

function F.hideTitleEdit()
	if G.titleEdit and isElement(G.titleEdit) then
		guiSetVisible(G.titleEdit, false)
	end
end

function F.showTitleEdit(x, y, w, h)
	if not G.titleEdit or not isElement(G.titleEdit) then
		G.titleEdit = guiCreateEdit(x, y, w, h, "", false)
		guiEditSetMaxLength(G.titleEdit, 12)
	else
		guiSetPosition(G.titleEdit, x, y, false)
		guiSetSize(G.titleEdit, w, h, false)
	end
	guiSetVisible(G.titleEdit, true)
end

function F.stickerTitleText()
	if G.titleEdit and isElement(G.titleEdit) then
		return guiGetText(G.titleEdit) or ""
	end
	return ""
end

function F.stickerSel()
	if #G.stickerLayers == 0 then
		G.stickerLayers[1] = { id = 0, ox = 0, oy = 0, sc = 1, pos = "door", text = "", name = "" }
		G.stickerEdit = 1
	end
	G.stickerEdit = math.max(1, math.min(#G.stickerLayers, tonumber(G.stickerEdit) or 1))
	return G.stickerLayers[G.stickerEdit]
end

function F.previewStickerNow()
	local veh = F.currentVeh()
	if not isElement(veh) then
		return
	end
	local layers = {}
	for i = 1, #G.stickerLayers do
		local L = G.stickerLayers[i]
		if L and tonumber(L.id) and L.id > 0 then
			layers[#layers + 1] = L
		end
	end
	if not F.stickerExport("previewLayers", veh, layers) then
		outputChatBox("El recurso veh_stickers no está iniciado.", 255, 80, 80)
	end
end

function F.restoreStickerNow()
	local veh = F.currentVeh()
	if isElement(veh) then
		F.stickerExport("restoreSticker", veh)
	end
	G.stickerDraft.id = 0
	G.stickerDraft.ox = 0
	G.stickerDraft.oy = 0
	G.stickerDraft.name = nil
	G.stickerLayers = {}
	G.stickerEdit = 1
	F.hideTitleEdit()
end

function F.nudgeSticker(dx, dy)
	local layer = F.stickerSel()
	if not layer or not layer.id or layer.id <= 0 then
		return
	end
	layer.ox = math.max(-G.STICKER_MAX, math.min(G.STICKER_MAX, (layer.ox or 0) + dx))
	layer.oy = math.max(-G.STICKER_MAX, math.min(G.STICKER_MAX, (layer.oy or 0) + dy))
	G.stickerDraft.ox = layer.ox
	G.stickerDraft.oy = layer.oy
	F.previewStickerNow()
	F.playSfx("click")
end

function F.restoreVinylNow()
	local veh = F.currentVeh()
	if isElement(veh) and getElementData(veh, "inVinilos") then
		triggerServerEvent("mecanicoDX:vinylCancel", localPlayer)
	end
	G.vinylDraft.id = nil
end

function F.captureOrig()
	G.origSlot = {}
	local veh = F.currentVeh()
	if not isElement(veh) then
		return
	end
	for slot = 0, 16 do
		G.origSlot[slot] = getVehicleUpgradeOnSlot(veh, slot) or 0
	end
end

function F.slotOfUpgrade(id)
	if getVehicleUpgradeSlot then
		local slot = getVehicleUpgradeSlot(id)
		if slot then
			return slot
		end
	end
	local veh = F.currentVeh()
	if not isElement(veh) then
		return nil
	end
	for slot = 0, 16 do
		local list = getVehicleCompatibleUpgrades(veh, slot) or {}
		for _, up in ipairs(list) do
			if up == id then
				return slot
			end
		end
	end
	return nil
end

function F.wantedUpgradeOnSlot(slot)
	local orig = G.origSlot[slot] or 0
	local want = orig
	for uid, on in pairs(G.tunningParts.installed) do
		if on and F.slotOfUpgrade(uid) == slot then
			want = uid
		end
	end
	if orig ~= 0 and G.tunningParts.removed[orig] and want == orig then
		want = 0
	end
	if want ~= 0 and G.tunningParts.removed[want] and not G.tunningParts.installed[want] then
		want = 0
	end
	return want
end

function F.restoreSlotVisual(slot)
	local veh = F.currentVeh()
	if not isElement(veh) or not slot then
		return
	end
	local want = F.wantedUpgradeOnSlot(slot)
	local cur = getVehicleUpgradeOnSlot(veh, slot) or 0
	if want == 0 then
		if cur ~= 0 then
			triggerServerEvent("onRemoveUpgrade", localPlayer, cur)
		end
	elseif cur ~= want then
		triggerServerEvent("onChangeUpgrade", localPlayer, want)
	end
end

function F.restorePreviewVisuals()
	local slots = {}
	if G.previewId then
		slots[F.slotOfUpgrade(G.previewId) or -1] = true
	end
	for id in pairs(G.previewed) do
		slots[F.slotOfUpgrade(id) or -1] = true
	end
	for slot in pairs(slots) do
		if slot >= 0 then
			F.restoreSlotVisual(slot)
		end
	end
	G.previewed = {}
	G.previewId = nil
	G.previewName = nil
end

function F.resetTunningDraft()
	G.tunningParts.installed = {}
	G.tunningParts.removed = {}
	G.tunningParts.cost = 0
	nPiezas = 0
	pInstalada = {}
	pQuitada = {}
	G.previewed = {}
	G.previewId = nil
	G.previewName = nil
end

function F.listUpgrades(onlyWheels)
	local veh = F.currentVeh()
	local rows = {}
	if not isElement(veh) then
		return rows
	end
	local names = upgradeNames or {}
	local from, to = 0, 16
	if onlyWheels then
		from, to = 12, 12
	end
	for slot = from, to do
		if onlyWheels or slot ~= 12 then
			local t = getVehicleCompatibleUpgrades(veh, slot) or {}
			local onSlot = getVehicleUpgradeOnSlot(veh, slot)
			for _, up in ipairs(t) do
				rows[#rows + 1] = {
					id = up,
					name = names[up] or ("Pieza " .. tostring(up)),
					slot = getVehicleUpgradeSlotName(slot) or "Pieza",
					on = onSlot == up,
					queued = G.tunningParts.installed[up] == true,
					removed = G.tunningParts.removed[up] == true,
				}
			end
		end
	end
	return rows
end

function F.closePanel(keepWork)
	G.visible = false
	G.camDrag = false
	if not keepWork then
		if G.work.active then
			triggerServerEvent("mecanicoDX:cancel", localPlayer)
			G.work.active = false
		end
		local veh = getPedOccupiedVehicle(localPlayer)
		if isElement(veh) and getElementData(veh, "inTunningGUI") then
			setElementData(veh, "inTunningGUI", nil)
			triggerServerEvent("mecanico:canceltunning", localPlayer, veh)
			G.previewed = {}
			G.previewId = nil
			G.previewName = nil
		else
			F.restorePreviewVisuals()
		end
		F.restoreStickerNow()
		F.restoreVinylNow()
	end
	if isElement(G.repairLoop) then
		stopSound(G.repairLoop)
		G.repairLoop = nil
	end
	F.stopPreviewCam()
	setElementData(localPlayer, "nocursor", nil)
	toggleAllControls(true)
	showCursor(false)
	guiSetInputMode("allow_binds")
	triggerEvent("offCursor", localPlayer)
end

function F.attachRender()
	if G.renderOn then
		return
	end
	G.renderOn = true
	addEventHandler("onClientRender", root, MecaDX.render, true, "high+10")
	addEventHandler("onClientClick", root, MecaDX.click)
	addEventHandler("onClientKey", root, MecaDX.key)
	addEventHandler("onClientMouseWheel", root, MecaDX.wheel)
	addEventHandler("onClientCursorMove", root, MecaDX.cursorMove)
end

function F.detachRender()
	if not G.renderOn then
		return
	end
	if G.visible or G.work.active then
		return
	end
	G.renderOn = false
	removeEventHandler("onClientRender", root, MecaDX.render)
	removeEventHandler("onClientClick", root, MecaDX.click)
	removeEventHandler("onClientKey", root, MecaDX.key)
	removeEventHandler("onClientMouseWheel", root, MecaDX.wheel)
	removeEventHandler("onClientCursorMove", root, MecaDX.cursorMove)
end

function MecaDX.open(openPage, veh)
	if exports.gui and exports.gui.getShowing and exports.gui.getShowing() then
		hide()
	end
	G.armorVeh = isElement(veh) and veh or nil
	G.page = openPage or "repair"
	G.scroll = 0
	G.piezasNow = F.countPiezas()
	F.ensureDutyStart()
	G.visible = true
	toggleAllControls(false)
	setElementData(localPlayer, "nocursor", true)
	showCursor(true)
	guiSetInputMode("no_binds_when_editing")
	triggerEvent("onCursor", localPlayer)
	F.attachRender()
end

function MecaDX.toggle()
	if G.visible then
		F.closePanel(false)
		F.detachRender()
		return
	end
	MecaDX.open("repair")
end

function MecaDX.isOpen()
	return G.visible
end

function F.drawWorkBar(x, y, w)
	if not G.work.active and not G.work.flash then
		return 0
	end
	local elapsed = getTickCount() - (G.work.start or 0)
	local pct = math.max(0, math.min(1, elapsed / math.max(1, G.work.ms)))
	local remain = math.max(0, math.ceil((G.work.ms - elapsed) / 1000))
	local h = S(58)
	round(x, y, w, h, S(10), tocolor(16, 18, 24, 255), STROKE_HOT)
	txt(G.work.label or "Trabajando...", x + S(16), y + S(8), x + w - S(16), y + S(28), c(COL.gold, 255), fontBody, "left", "center", true)
	txt(string.format("%d:%02d", math.floor(remain / 60), remain % 60), x + S(16), y + S(8), x + w - S(16), y + S(28), c(COL.text, 220), fontMini, "right", "center", true)
	local bx, by, bw, bh = x + S(16), y + S(34), w - S(32), S(12)
	round(bx, by, bw, bh, bh / 2, tocolor(28, 32, 44, 255))
	local fw = math.floor((bw - 4) * pct)
	if fw > 4 then
		round(bx + 2, by + 2, fw, bh - 4, (bh - 4) / 2, tocolor(46, 180, 90, 240))
	end
	return h + S(10)
end

function F.drawCard(x, y, w, h, id, title, desc, tag, danger, icon, muted)
	local cx, cy = F.cursor()
	local hot = F.inBox(cx, cy, x, y, w, h)
	if hot then
		G.hoverId = id
	end
	local fill = hot and tocolor(44, 50, 62, 255) or tocolor(32, 34, 44, 255)
	local edge = hot and STROKE_HOT or STROKE
	if danger then
		fill = hot and tocolor(64, 34, 38, 255) or tocolor(44, 30, 34, 255)
		edge = STROKE_DANGER
	elseif muted then
		fill = tocolor(28, 30, 38, 255)
		edge = STROKE
	end
	round(x, y, w, h, S(12), fill, edge)
	local textX = x + S(14)
	if icon then
		F.drawIcon(icon, x + S(12), y + (h - S(40)) / 2, S(40), muted and tocolor(180, 180, 190, 180) or tocolor(255, 255, 255, 255))
		textX = x + S(60)
	end
	txt(title, textX, y + S(10), x + w - S(14), y + S(30), muted and tocolor(170, 174, 186, 255) or c(COL.text, 255), fontBody, "left", "center", true)
	if tag then
		txt(tag, textX, y + S(10), x + w - S(14), y + S(30), danger and c(COL.red, 230) or (muted and tocolor(120, 200, 140, 255) or c(COL.gold, 230)), fontMini, "right", "center", true)
	end
	txt(desc, textX, y + S(32), x + w - S(14), y + h - S(10), muted and tocolor(120, 190, 140, 255) or c(COL.textDim, 255), fontMini, "left", "top", true, true)
	return hot
end

function F.vehInfo()
	local veh = F.currentVeh()
	if not isElement(veh) then
		return "Sin vehículo", "Sube como conductor o selecciona uno."
	end
	local name = getVehicleName(veh) or "Vehículo"
	local hp = math.floor(getElementHealth(veh) / 10)
	local tab = getElementData(veh, "BlindajeVehicular")
	local arm = "Sin blindaje"
	if type(tab) == "table" and tonumber(tab[3]) and tab[3] > 0 then
		arm = ("Blindaje %d%%"):format(math.ceil(100 * ((tab[2] or 0) / tab[3])))
	end
	local faseM = tonumber(getElementData(veh, "fasemotor")) or 0
	local faseF = tonumber(getElementData(veh, "fasefrenos")) or 0
	return name, ("HP %d%%  ·  %s  ·  Motor F%d  ·  Frenos F%d"):format(hp, arm, faseM, faseF)
end

function MecaDX.render()
	if not G.visible and not G.work.active then
		F.detachRender()
		return
	end
	if GuiTheme and GuiTheme.load then
		GuiTheme.load()
	end

	if G.work.active then
		local elapsed = getTickCount() - G.work.start
		if elapsed >= G.work.ms then
			G.work.active = false
		end
	end

	if not G.visible then
		local barW = S(420)
		F.drawWorkBar((sw - barW) / 2, sh - S(110), barW)
		return
	end

	G.hits = {}
	G.hoverId = nil
	G.piezasNow = F.countPiezas()
	F.ensureDutyStart()

	local studio = F.isStudio()
	if G.page ~= "stickers" then
		F.hideTitleEdit()
	end
	if studio then
		F.startPreviewCam()
		F.updatePreviewCam()
	else
		F.stopPreviewCam()
	end

	local w, h = S(940), S(620)
	local x, y = (sw - w) / 2, (sh - h) / 2
	if studio then
		w, h = S(520), S(640)
		x, y = S(16), (sh - h) / 2
	end
	G.uiBox.x, G.uiBox.y, G.uiBox.w, G.uiBox.h = x, y, w, h
	local pad = S(16)
	local navW = studio and S(168) or S(220)
	local headerH = S(70)

	dxDrawRectangle(0, 0, sw, sh, tocolor(0, 0, 0, studio and 45 or 170), true)
	round(x, y, w, h, S(18), tocolor(16, 17, 22, 255), STROKE)

	local veh = F.currentVeh()
	local title, sub = F.vehInfo()
	F.drawIcon("images/mecanico/1.png", x + pad, y + S(14), S(42))
	txt("Taller mecánico", x + pad + S(50), y + S(10), x + w - S(70), y + S(34), c(COL.text, 255), fontTitle, "left", "center", true)
	txt(title .. "  ·  " .. sub, x + pad + S(50), y + S(34), x + w - S(70), y + S(56), c(COL.textDim, 255), fontMini, "left", "center", true, true)
	dxDrawRectangle(x + pad, y + headerH - 2, w - pad * 2, 1, tocolor(46, 180, 90, 80), true)

	local closeX, closeY, closeS = x + w - S(46), y + S(18), S(30)
	local cx, cy = F.cursor()
	local closeHot = F.inBox(cx, cy, closeX, closeY, closeS, closeS)
	round(closeX, closeY, closeS, closeS, closeS / 2, closeHot and tocolor(225, 38, 48, 255) or tocolor(32, 34, 42, 255), STROKE)
	txt("×", closeX, closeY, closeX + closeS, closeY + closeS, c(COL.text, 255), fontTitle, "center", "center")
	F.addHit("close", closeX, closeY, closeS, closeS, function()
		F.closePanel(false)
		F.detachRender()
	end)

	local navX, navY = x + pad, y + headerH + S(8)
	local statsH = S(118)
	local navH = h - headerH - pad * 2 - statsH - S(8) - (G.work.active and S(8) or 0)
	round(navX, navY, navW, navH, S(12), tocolor(22, 24, 32, 255), STROKE)
	local ty = navY + S(8)
	local tabN = #G.TABS
	local tabGap = S(3)
	local th = math.floor((navH - S(14) - (tabN - 1) * tabGap) / tabN)
	th = math.max(S(26), math.min(S(44), th))
	for i, tab in ipairs(G.TABS) do
		local selected = G.page == tab.id
		local hot = F.inBox(cx, cy, navX + S(8), ty, navW - S(16), th)
		local fill = selected and tocolor(46, 180, 90, 255) or (hot and tocolor(36, 40, 52, 255) or tocolor(28, 30, 38, 255))
		round(navX + S(8), ty, navW - S(16), th, S(8), fill, selected and STROKE_HOT or STROKE)
		local icol = selected and tocolor(255, 255, 255, 255) or tocolor(210, 214, 224, 255)
		local iconS = math.min(S(28), th - S(6))
		F.drawIcon(tab.icon, navX + S(14), ty + (th - iconS) / 2, iconS, icol)
		local titleCol = selected and tocolor(255, 255, 255, 255) or c(COL.text, 255)
		local descCol = selected and tocolor(230, 255, 236, 230) or c(COL.textDim, 255)
		if studio or th < S(38) then
			txt(tab.title, navX + S(48), ty, navX + navW - S(16), ty + th, titleCol, fontMini, "left", "center", true)
		else
			txt(tab.title, navX + S(54), ty + S(4), navX + navW - S(16), ty + S(24), titleCol, fontBody, "left", "center", true)
			txt(tab.desc, navX + S(54), ty + S(24), navX + navW - S(16), ty + S(42), descCol, fontMini, "left", "center", true)
		end
		F.addHit("tab_" .. tab.id, navX + S(8), ty, navW - S(16), th, function()
			if tab.id == "wheels" or tab.id == "tunning" then
				local v = F.currentVeh()
				if isElement(v) and isVehiculoDanado and isVehiculoDanado(v) then
					outputChatBox("Debes reparar el vehículo primero.", 255, 80, 80)
					F.playSfx("error")
					return
				end
				if isElement(v) then
					if G.page ~= "wheels" and G.page ~= "tunning" then
						F.resetTunningDraft()
						F.captureOrig()
						setElementData(v, "inTunning", true)
						setElementData(v, "inTunningGUI", true)
					end
				end
			elseif G.page == "wheels" or G.page == "tunning" then
				F.restorePreviewVisuals()
			end
			if G.page == "stickers" and tab.id ~= "stickers" then
				F.restoreStickerNow()
			end
			if G.page == "vinyl" and tab.id ~= "vinyl" then
				F.restoreVinylNow()
			end
			if tab.id == "stickers" then
				G.camAng = 95
				G.camDist = 6.0
			elseif tab.id == "vinyl" then
				G.camAng = 35
				G.camDist = 7.0
			end
			G.page = tab.id
			G.scroll = 0
			F.playSfx("click")
		end)
		ty = ty + th + tabGap
	end

	local statsY = navY + navH + S(8)
	round(navX, statsY, navW, statsH, S(12), tocolor(22, 24, 32, 255), STROKE)
	F.drawIcon("images/mecanico/11.png", navX + S(12), statsY + S(10), S(22))
	txt("PIEZAS", navX + S(38), statsY + S(10), navX + navW - S(12), statsY + S(28), c(COL.textDim, 255), fontMini, "left", "center", true)
	txt(tostring(G.piezasNow), navX + S(12), statsY + S(10), navX + navW - S(14), statsY + S(32), c(COL.gold, 255), fontTitle, "right", "center", true)
	txt("TIEMPO EN DUTY", navX + S(12), statsY + S(38), navX + navW - S(12), statsY + S(54), c(COL.textDim, 255), fontMini, "left", "center", true)
	txt(F.dutyTimeText(), navX + S(12), statsY + S(38), navX + navW - S(14), statsY + S(58), getElementData(localPlayer, "dutym") and tocolor(80, 220, 130, 255) or c(COL.red, 230), fontBody, "right", "center", true)

	local motorOk = isElement(veh) and not F.engineNeedsRepair(veh)
	local motorLine = not isElement(veh) and "Sin vehículo" or (motorOk and "Motor en buen estado" or "Motor necesita reparación")
	local motorCol = not isElement(veh) and c(COL.textDim, 255) or (motorOk and tocolor(80, 220, 130, 255) or c(COL.gold, 255))
	round(navX + S(10), statsY + S(68), navW - S(20), S(40), S(8), motorOk and tocolor(28, 48, 36, 255) or tocolor(48, 36, 28, 255), motorOk and STROKE_HOT or tocolor(200, 140, 50, 180))
	txt(motorLine, navX + S(18), statsY + S(68), navX + navW - S(18), statsY + S(108), motorCol, fontMini, "center", "center", true, true)

	local contentX = navX + navW + S(12)
	local contentW = x + w - pad - contentX
	local contentY = navY
	local contentH = navH + S(8) + statsH
	round(contentX, contentY, contentW, contentH, S(12), tocolor(22, 24, 32, 255), STROKE)

	local innerX, innerY = contentX + S(12), contentY + S(12)
	local innerW = contentW - S(24)
	local listY = innerY
	if G.work.active then
		listY = listY + F.drawWorkBar(innerX, innerY, innerW)
	end
	local innerH = contentY + contentH - S(12) - listY

	local cards = {}
	local _, wheelBroken = F.wheelsNeedRepair(veh)
	if G.page == "repair" then
		local chOk = isElement(veh) and not F.chassisNeedsRepair(veh)
		local motOk = isElement(veh) and not F.engineNeedsRepair(veh)
		cards = {
			{ id = "chasis", title = "Reparar chasis", desc = chOk and "La chapa está en buen estado." or "Chapa y puertas. Consume 2 piezas.", tag = chOk and "OK" or "2 piezas", kind = "repair", a = 1, icon = "images/mecanico/3.png", muted = chOk },
			{ id = "motor", title = "Reparar motor", desc = motOk and "El motor no necesita reparación." or "Salud del motor al 100%. Consume 3 piezas.", tag = motOk and "OK" or "3 piezas", kind = "repair", a = 2, icon = "images/mecanico/2.png", muted = motOk },
			{ id = "rw1", title = "Rueda delantera derecha", desc = "Cambio de neumático pinchado.", tag = "4 piezas", kind = "wheel", a = 1, icon = "images/mecanico/4.png", muted = not wheelBroken[3] },
			{ id = "rw2", title = "Rueda delantera izquierda", desc = "Cambio de neumático pinchado.", tag = "4 piezas", kind = "wheel", a = 2, icon = "images/mecanico/4.png", muted = not wheelBroken[1] },
			{ id = "rw3", title = "Rueda trasera derecha", desc = "Cambio de neumático pinchado.", tag = "4 piezas", kind = "wheel", a = 3, icon = "images/mecanico/4.png", muted = not wheelBroken[4] },
			{ id = "rw4", title = "Rueda trasera izquierda", desc = "Cambio de neumático pinchado.", tag = "4 piezas", kind = "wheel", a = 4, icon = "images/mecanico/4.png", muted = not wheelBroken[2] },
			{ id = "oil", title = "Cambio de aceite", desc = "Restaura el aceite del motor.", tag = "4 piezas", kind = "oil", icon = "images/mecanico/aceite.png" },
		}
	elseif G.page == "color" then
		cards = {
			{ id = "c1", title = "Color primario", desc = "Abre el selector y pinta la carrocería.", tag = "4 piezas", kind = "picker", a = 1, icon = "images/mecanico/6.png" },
			{ id = "c2", title = "Color secundario", desc = "Color de detalle / secundario.", tag = "3 piezas", kind = "picker", a = 2, icon = "images/mecanico/6.png" },
			{ id = "c3", title = "Color terciario", desc = "Tercera capa de la carrocería.", tag = "3 piezas", kind = "picker", a = 3, icon = "images/mecanico/6.png" },
			{ id = "c4", title = "Color cuaternario", desc = "Cuarta capa de la carrocería.", tag = "3 piezas", kind = "picker", a = 4, icon = "images/mecanico/6.png" },
			{ id = "c5", title = "Color de faros", desc = "Tinte de las luces delanteras.", tag = "2 piezas", kind = "picker", a = 5, icon = "images/mecanico/6.png" },
		}
	elseif G.page == "fases" then
		cards = {
			{ id = "fm", title = "Mejora de motor", desc = "Sube una fase de motor (máx. 3). Luego /aceptarfase.", tag = "Dinero", kind = "fase", a = 1, icon = "images/mecanico/2.png" },
			{ id = "ff", title = "Mejora de frenos", desc = "Sube una fase de frenos (máx. 3). Luego /aceptarfase.", tag = "Dinero", kind = "fase", a = 2, icon = "images/mecanico/5.png" },
		}
	elseif G.page == "armor" then
		for _, a in ipairs(G.ARMOR) do
			cards[#cards + 1] = {
				id = "arm" .. a.lv,
				title = a.title,
				desc = a.desc,
				tag = F.money(a.price),
				kind = "armor",
				a = a.lv,
				icon = "images/blindajeVeh.png",
			}
		end
		cards[#cards + 1] = {
			id = "arm0",
			title = "Quitar blindaje",
			desc = "Retira el blindaje instalado en este vehículo.",
			tag = "Gratis",
			kind = "armor",
			a = 0,
			danger = true,
			icon = "images/blindajeVeh2.png",
		}
	elseif G.page == "extra" then
		cards = {
			{ id = "rev", title = "Revisar vehículo", desc = "Calcula el mantenimiento pendiente. Confirma con /crevision.", tag = "Variable", kind = "revision", icon = "images/mecanico/1.png" },
			{ id = "lock", title = "Cambiar cerradura", desc = "Anula llaves viejas y entrega una nueva al dueño.", tag = "4 piezas", kind = "lock", icon = "images/mecanico/9.png" },
			{ id = "alarm", title = "Instalar alarma", desc = "Alarma sonora si alguien toca el vehículo.", tag = "5 piezas", kind = "alarm", icon = "images/mecanico/10.png" },
			{ id = "ga", title = "Marchas automáticas", desc = "Caja automática (modo normal del servidor).", tag = "100 piezas", kind = "gears", a = 1, icon = "images/mecanico/8.png" },
			{ id = "gm", title = "Marchas manuales", desc = "Caja manual. + y - del numpad.", tag = "100 piezas", kind = "gears", a = 0, icon = "images/mecanico/8.png" },
		}
	end

	if G.page == "wheels" or G.page == "tunning" then
		local rows = F.listUpgrades(G.page == "wheels")
		local rowH = S(42)
		local topBar = S(86)
		local botBar = S(50)
		local maxRows = math.max(1, math.floor((innerH - topBar - botBar) / (rowH + S(6))))
		G.scroll = math.max(0, math.min(G.scroll, math.max(0, #rows - maxRows)))

		local tw = (innerW - S(8)) * 0.5
		local prevOn = G.previewMode
		round(innerX, listY, tw, S(32), S(8), prevOn and tocolor(46, 180, 90, 255) or tocolor(36, 38, 48, 255), prevOn and STROKE_HOT or STROKE)
		txt("Previsualizar", innerX, listY, innerX + tw, listY + S(32), c(COL.text, 255), fontMini, "center", "center", true)
		F.addHit("modePrev", innerX, listY, tw, S(32), function()
			if not G.previewMode then
				G.previewMode = true
				F.playSfx("click")
			end
		end)
		round(innerX + tw + S(8), listY, tw, S(32), S(8), (not prevOn) and tocolor(46, 180, 90, 255) or tocolor(36, 38, 48, 255), (not prevOn) and STROKE_HOT or STROKE)
		txt("Aplicar", innerX + tw + S(8), listY, innerX + innerW, listY + S(32), c(COL.text, 255), fontMini, "center", "center", true)
		F.addHit("modeApply", innerX + tw + S(8), listY, tw, S(32), function()
			if G.previewMode then
				F.restorePreviewVisuals()
				G.previewMode = false
				F.playSfx("click")
			end
		end)

		local hint = G.previewMode
			and (G.previewName and ("Vista: " .. G.previewName .. "  ·  arrastra fuera para girar") or "Vista previa gratis. Arrastra fuera del panel para girar.")
			or "Click instala (+4) · derecho quita · Guardar confirma"
		txt(hint, innerX, listY + S(36), innerX + innerW, listY + S(56), c(COL.textDim, 255), fontMini, "left", "center", true, true)

		local ry = listY + S(60)
		for i = G.scroll + 1, math.min(#rows, G.scroll + maxRows) do
			local row = rows[i]
			local hot = F.inBox(cx, cy, innerX, ry, innerW, rowH)
			local isPrev = G.previewId == row.id
			local fill = row.on and tocolor(32, 78, 48, 255) or (row.removed and tocolor(78, 32, 36, 255) or (isPrev and tocolor(56, 48, 28, 255) or (hot and tocolor(48, 56, 68, 255) or tocolor(36, 38, 48, 255))))
			local edge = isPrev and tocolor(240, 175, 40, 220) or (hot and STROKE_HOT or STROKE)
			round(innerX, ry, innerW, rowH, S(10), fill, edge)
			txt(row.name, innerX + S(12), ry, innerX + innerW * 0.52, ry + rowH, c(COL.text, 255), fontBody, "left", "center", true)
			local rightTag = isPrev and "Vista" or row.slot
			txt(rightTag, innerX + innerW * 0.52, ry, innerX + innerW - S(12), ry + rowH, isPrev and c(COL.gold, 255) or c(COL.textDim, 255), fontMini, "right", "center", true)
			F.addHit("up_" .. tostring(row.id), innerX, ry, innerW, rowH, function(btn)
				if G.work.active then
					return
				end
				local veh = F.currentVeh()
				if not isElement(veh) then
					return
				end
				if G.previewMode then
					if btn == "left" then
						if row.on and G.previewId ~= row.id then
							G.previewId = row.id
							G.previewName = row.name
							F.playSfx("preview")
							return
						end
						local prevSlot = G.previewId and F.slotOfUpgrade(G.previewId)
						local newSlot = F.slotOfUpgrade(row.id)
						if G.previewId and prevSlot and newSlot and prevSlot ~= newSlot then
							F.restoreSlotVisual(prevSlot)
						elseif G.previewId and G.previewId ~= row.id and prevSlot == newSlot then
							G.previewed[G.previewId] = nil
						end
						G.previewed[row.id] = true
						G.previewId = row.id
						G.previewName = row.name
						triggerServerEvent("onChangeUpgrade", localPlayer, row.id)
						F.playSfx("preview")
					elseif btn == "right" then
						local slot = F.slotOfUpgrade(row.id)
						G.previewed[row.id] = nil
						if G.previewId == row.id then
							G.previewId = nil
							G.previewName = nil
						end
						if slot then
							F.restoreSlotVisual(slot)
						end
						F.playSfx("click")
					end
					return
				end
				if btn == "left" then
					if row.on then
						outputChatBox("Esa pieza ya está instalada.", 255, 80, 80)
						F.playSfx("error")
						return
					end
					if not G.tunningParts.installed[row.id] then
						if G.tunningParts.removed[row.id] then
							G.tunningParts.removed[row.id] = nil
						else
							G.tunningParts.installed[row.id] = true
							G.tunningParts.cost = G.tunningParts.cost + 4
						end
						pInstalada[row.id] = true
					end
					G.previewed[row.id] = nil
					triggerServerEvent("onChangeUpgrade", localPlayer, row.id)
					F.playSfx("preview")
				elseif btn == "right" then
					if not row.on then
						outputChatBox("No puedes quitar una pieza que no está instalada.", 255, 80, 80)
						F.playSfx("error")
						return
					end
					if G.tunningParts.installed[row.id] then
						G.tunningParts.installed[row.id] = nil
						G.tunningParts.cost = math.max(0, G.tunningParts.cost - 4)
						pInstalada[row.id] = nil
					else
						G.tunningParts.removed[row.id] = true
						pQuitada[row.id] = true
					end
					triggerServerEvent("onRemoveUpgrade", localPlayer, row.id)
					F.playSfx("click")
				end
			end)
			ry = ry + rowH + S(6)
		end
		local btnY = contentY + contentH - S(50)
		F.drawCard(innerX, btnY, innerW * 0.48, S(38), "saveTun", "Guardar (" .. G.tunningParts.cost .. " piezas)", "Aplica el tunning al vehículo.", nil, false)
		F.addHit("saveTun", innerX, btnY, innerW * 0.48, S(38), function()
			local veh = F.currentVeh()
			if not isElement(veh) then
				return
			end
			F.restorePreviewVisuals()
			nPiezas = G.tunningParts.cost
			F.requestWork("tunning_save", G.tunningParts.installed, G.tunningParts.removed, G.tunningParts.cost)
		end)
		F.drawCard(innerX + innerW * 0.52, btnY, innerW * 0.48, S(38), "cancelTun", "Cancelar cambios", "Vuelve al tunning original.", nil, true)
		F.addHit("cancelTun", innerX + innerW * 0.52, btnY, innerW * 0.48, S(38), function()
			local veh = F.currentVeh()
			if isElement(veh) then
				setElementData(veh, "inTunningGUI", nil)
				triggerServerEvent("mecanico:canceltunning", localPlayer, veh)
				setTimer(function()
					if isElement(veh) then
						setElementData(veh, "inTunning", true)
						setElementData(veh, "inTunningGUI", true)
						F.captureOrig()
					end
				end, 180, 1)
			end
			F.resetTunningDraft()
			F.playSfx("click")
		end)
	elseif G.page == "stickers" then
		local rows = G.MECA_STICKERS
		local rowH = S(32)
		local padBot = S(168)
		local maxRows = math.max(1, math.floor((innerH - padBot) / (rowH + S(4))))
		G.scroll = math.max(0, math.min(G.scroll, math.max(0, #rows - maxRows)))
		local nLay = #G.stickerLayers
		txt("Capas " .. tostring(nLay) .. "/6  ·  elige zona  ·  Añadir capa para techo/otro", innerX, listY, innerX + innerW, listY + S(28), c(COL.textDim, 255), fontMini, "left", "top", true, true)
		local ry = listY + S(28)
		for i = G.scroll + 1, math.min(#rows, G.scroll + maxRows) do
			local row = rows[i]
			local hot = F.inBox(cx, cy, innerX, ry, innerW, rowH)
			local layer = G.stickerLayers[G.stickerEdit]
			local on = layer and layer.id == row.id
			round(innerX, ry, innerW, rowH, S(8), on and tocolor(56, 48, 28, 255) or (hot and tocolor(48, 56, 68, 255) or tocolor(36, 38, 48, 255)), on and tocolor(240, 175, 40, 220) or (hot and STROKE_HOT or STROKE))
			if row.file then
				F.drawIcon(row.file, innerX + S(6), ry + S(2), S(28))
			end
			txt(row.title, innerX + S(40), ry, innerX + innerW - S(8), ry + rowH, c(COL.text, 255), fontMini, "left", "center", true)
			F.addHit("stk_" .. row.id, innerX, ry, innerW, rowH, function()
				local L = F.stickerSel()
				L.id = row.id
				L.name = row.title
				L.kind = row.kind or "decal"
				if row.kind == "camo" then
					L.pos = "full"
				elseif row.kind == "title" then
					L.text = F.stickerTitleText()
					if L.text == "" then
						L.text = "TITULO"
					end
					if L.pos == "full" then
						L.pos = "hood"
					end
				elseif L.pos == "full" then
					L.pos = "door"
				end
				G.stickerDraft.id = L.id
				G.stickerDraft.ox = L.ox
				G.stickerDraft.oy = L.oy
				F.previewStickerNow()
				F.playSfx("preview")
			end)
			ry = ry + rowH + S(4)
		end

		local barY = contentY + contentH - S(160)
		local pw = (innerW - S(12)) / 4
		local poses = { { "door", "Puerta" }, { "door2", "Lado 2" }, { "roof", "Techo" }, { "hood", "Capó" } }
		for i = 1, #poses do
			local px = innerX + (i - 1) * (pw + S(4))
			local sel = (F.stickerSel().pos == poses[i][1])
			round(px, barY, pw, S(24), S(6), sel and tocolor(46, 180, 90, 255) or tocolor(36, 38, 48, 255), sel and STROKE_HOT or STROKE)
			txt(poses[i][2], px, barY, px + pw, barY + S(24), c(COL.text, 255), fontMini, "center", "center", true)
			F.addHit("pos_" .. poses[i][1], px, barY, pw, S(24), function()
				local L = F.stickerSel()
				if L.kind ~= "camo" then
					L.pos = poses[i][1]
					F.previewStickerNow()
					F.playSfx("click")
				end
			end)
		end

		local addY = barY + S(28)
		round(innerX, addY, innerW * 0.48, S(24), S(6), tocolor(36, 38, 48, 255), STROKE_HOT)
		txt("Añadir capa", innerX, addY, innerX + innerW * 0.48, addY + S(24), c(COL.gold, 255), fontMini, "center", "center", true)
		F.addHit("addLay", innerX, addY, innerW * 0.48, S(24), function()
			if #G.stickerLayers >= 6 then
				outputChatBox("Máximo 6 capas en el mismo vehículo.", 255, 180, 80)
				return
			end
			G.stickerLayers[#G.stickerLayers + 1] = { id = 0, ox = 0, oy = 0, sc = 1, pos = "roof", text = "", name = "" }
			G.stickerEdit = #G.stickerLayers
			F.playSfx("click")
		end)
		round(innerX + innerW * 0.52, addY, innerW * 0.48, S(24), S(6), tocolor(36, 38, 48, 255), STROKE)
		txt("Capa " .. tostring(G.stickerEdit) .. "/" .. tostring(math.max(1, nLay)), innerX + innerW * 0.52, addY, innerX + innerW, addY + S(24), c(COL.text, 255), fontMini, "center", "center", true)
		F.addHit("nextLay", innerX + innerW * 0.52, addY, innerW * 0.48, S(24), function()
			if #G.stickerLayers > 1 then
				G.stickerEdit = (G.stickerEdit % #G.stickerLayers) + 1
				F.playSfx("click")
			end
		end)

		F.showTitleEdit(innerX, addY + S(28), innerW, S(22))

		local padY = contentY + contentH - S(80)
		local cur = F.stickerSel()
		local maxStep = math.max(1, math.floor(G.STICKER_MAX / G.STICKER_STEP + 0.5))
		local hx = math.floor(((cur.ox or 0) / G.STICKER_STEP) + 0.5)
		local vy = math.floor((-(cur.oy or 0) / G.STICKER_STEP) + 0.5)
		txt("Mover", innerX, padY, innerX + S(46), padY + S(28), c(COL.textDim, 255), fontMini, "left", "center", true)
		local bs = S(26)
		local ax = innerX + S(48)
		local function arrowBtn(id, x, label, dx, dy)
			round(x, padY, bs, bs, S(6), tocolor(36, 38, 48, 255), STROKE_HOT)
			txt(label, x, padY, x + bs, padY + bs, c(COL.text, 255), fontTitle, "center", "center")
			F.addHit(id, x, padY, bs, bs, function()
				F.nudgeSticker(dx, dy)
			end)
		end
		arrowBtn("stkUp", ax, "↑", 0, -G.STICKER_STEP)
		arrowBtn("stkDown", ax + bs + S(4), "↓", 0, G.STICKER_STEP)
		arrowBtn("stkLeft", ax + (bs + S(4)) * 2, "←", -G.STICKER_STEP, 0)
		arrowBtn("stkRight", ax + (bs + S(4)) * 3, "→", G.STICKER_STEP, 0)
		local infoX = ax + (bs + S(4)) * 4 + S(6)
		txt("H " .. tostring(hx) .. "/" .. tostring(maxStep) .. "  V " .. tostring(vy) .. "/" .. tostring(maxStep), infoX, padY, innerX + innerW, padY + S(14), c(COL.gold, 255), fontMini, "left", "top", true)
		txt("Máximo " .. tostring(maxStep) .. "  ·  flechas o teclado", infoX, padY + S(14), innerX + innerW, padY + S(28), c(COL.textDim, 255), fontMini, "left", "top", true)

		local btnY = contentY + contentH - S(46)
		local costN = 0
		for i = 1, #G.stickerLayers do
			if G.stickerLayers[i].id and G.stickerLayers[i].id > 0 then
				costN = costN + 1
			end
		end
		local cost = math.max(20, costN * 20)
		F.drawCard(innerX, btnY, innerW * 0.48, S(36), "saveStk", "Guardar (" .. cost .. " pz)", "Pega todas las capas.", nil, false)
		F.addHit("saveStk", innerX, btnY, innerW * 0.48, S(36), function()
			local layers = {}
			for i = 1, #G.stickerLayers do
				local L = G.stickerLayers[i]
				if L and L.id and L.id > 0 then
					if L.id == 100 then
						L.text = F.stickerTitleText()
					end
					layers[#layers + 1] = L
				end
			end
			if #layers == 0 then
				outputChatBox("Elige al menos un sticker o título.", 255, 180, 80)
				F.playSfx("error")
				return
			end
			F.requestWork("sticker", layers)
		end)
		F.drawCard(innerX + innerW * 0.52, btnY, innerW * 0.48, S(36), "delStk", "Quitar todo", "Retira todas las capas (10 pz).", nil, true)
		F.addHit("delStk", innerX + innerW * 0.52, btnY, innerW * 0.48, S(36), function()
			F.restoreStickerNow()
			F.requestWork("sticker", 0)
		end)
	elseif G.page == "vinyl" then
		local rows = G.VINYL_ROWS
		local rowH = S(48)
		local maxRows = math.max(1, math.floor((innerH - S(70)) / (rowH + S(6))))
		G.scroll = math.max(0, math.min(G.scroll, math.max(0, #rows - maxRows)))
		txt("Click para ver el vinilo en el coche. Guardar cobra 200 piezas.", innerX, listY, innerX + innerW, listY + S(32), c(COL.textDim, 255), fontMini, "left", "top", true, true)
		local ry = listY + S(34)
		for i = G.scroll + 1, math.min(#rows, G.scroll + maxRows) do
			local row = rows[i]
			local hot = F.inBox(cx, cy, innerX, ry, innerW, rowH)
			local on = G.vinylDraft.id == row.id
			round(innerX, ry, innerW, rowH, S(10), on and tocolor(56, 48, 28, 255) or (hot and tocolor(48, 56, 68, 255) or tocolor(36, 38, 48, 255)), on and tocolor(240, 175, 40, 220) or (hot and STROKE_HOT or STROKE))
			F.drawIcon("images/mecanico/vini.png", innerX + S(10), ry + S(4), S(40))
			txt(row.title, innerX + S(56), ry + S(4), innerX + innerW - S(12), ry + S(24), c(COL.text, 255), fontBody, "left", "center", true)
			txt(on and "Vista previa en el coche" or row.desc, innerX + S(56), ry + S(24), innerX + innerW - S(12), ry + rowH - S(4), on and c(COL.gold, 255) or c(COL.textDim, 255), fontMini, "left", "center", true)
			F.addHit("viny_" .. tostring(row.id), innerX, ry, innerW, rowH, function()
				G.vinylDraft.id = row.id
				triggerServerEvent("mecanicoDX:vinylPreview", localPlayer, row.id)
				F.playSfx("preview")
			end)
			ry = ry + rowH + S(6)
		end
		local btnY = contentY + contentH - S(50)
		F.drawCard(innerX, btnY, innerW * 0.48, S(38), "saveVin", "Guardar (200 piezas)", "Confirma el vinilo que estás viendo.", nil, false)
		F.addHit("saveVin", innerX, btnY, innerW * 0.48, S(38), function()
			if G.vinylDraft.id == nil then
				outputChatBox("Elige un vinilo para previsualizar.", 255, 180, 80)
				F.playSfx("error")
				return
			end
			F.requestWork("vinyl_save", G.vinylDraft.id)
		end)
		F.drawCard(innerX + innerW * 0.52, btnY, innerW * 0.48, S(38), "delVin", "Quitar vinilo (50)", "Deja el coche sin paintjob.", nil, true)
		F.addHit("delVin", innerX + innerW * 0.52, btnY, innerW * 0.48, S(38), function()
			G.vinylDraft.id = nil
			F.requestWork("vinyl", -1)
		end)
	else
		local cardH = S(74)
		local gap = S(8)
		local maxCards = math.max(1, math.floor(innerH / (cardH + gap)))
		G.scroll = math.max(0, math.min(G.scroll, math.max(0, #cards - maxCards)))
		local cy2 = listY
		for i = G.scroll + 1, math.min(#cards, G.scroll + maxCards) do
			local card = cards[i]
			F.drawCard(innerX, cy2, innerW, cardH, card.id, card.title, card.desc, card.tag, card.danger, card.icon, card.muted)
			F.addHit(card.id, innerX, cy2, innerW, cardH, function()
				if G.work.active then
					outputChatBox("Espera a que termine el trabajo actual.", 255, 180, 80)
					F.playSfx("error")
					return
				end
				local v = F.currentVeh()
				if card.kind == "repair" and card.a == 2 and isElement(v) and not F.engineNeedsRepair(v) then
					outputChatBox("El motor está en buen estado. No necesita reparación.", 80, 220, 120)
					F.playSfx("error")
					return
				end
				if card.kind == "repair" and card.a == 1 and isElement(v) and not F.chassisNeedsRepair(v) then
					outputChatBox("El chasis está en buen estado. No necesita reparación.", 80, 220, 120)
					F.playSfx("error")
					return
				end
				if card.kind == "wheel" and card.muted then
					outputChatBox("Esa rueda no está pinchada.", 80, 220, 120)
					F.playSfx("error")
					return
				end
				if card.kind == "picker" then
					F.closePanel(true)
					F.detachRender()
					local gm = getResourceFromName("GMCore")
					if not gm or getResourceState(gm) ~= "running" or not exports.GMCore.openPicker then
						outputChatBox("Colorblender no disponible (GMCore).", 255, 80, 80)
						MecaDX.open("color")
						return
					end
					local veh = F.currentVeh()
					if card.a == 2 and isElement(veh) then
						local _, _, _, r, g, b = getVehicleColor(veh, true)
						setElementData(veh, "pr2", r)
						setElementData(veh, "pg2", g)
						setElementData(veh, "pb2", b)
					elseif card.a == 3 and isElement(veh) then
						local r, g, b = getVehicleHeadLightColor(veh, true)
						setElementData(veh, "pr3", r)
						setElementData(veh, "pg3", g)
						setElementData(veh, "pb3", b)
					end
					local titles = {
						"Color primario, selecciona para previsualizar.",
						"Color secundario, selecciona para previsualizar.",
						"Color terciario, selecciona para previsualizar.",
						"Color cuaternario, selecciona para previsualizar.",
						"Color de faros, selecciona para previsualizar.",
					}
					local okOpen, opened = pcall(function()
						return exports.GMCore:openPicker(card.a, nil, titles[card.a])
					end)
					if okOpen and opened then
						showCursor(true)
						guiSetInputMode("no_binds_when_editing")
					else
						outputChatBox("Error abriendo el selector de color.", 255, 80, 80)
						MecaDX.open("color")
					end
					return
				end
				F.requestWork(card.kind, card.a)
			end)
			cy2 = cy2 + cardH + gap
		end
	end

	if studio then
		txt("Arrastra fuera del panel para girar  ·  Rueda para acercar o alejar", x + w + S(18), sh - S(70), sw - S(20), sh - S(30), tocolor(230, 232, 240, 230), fontBody, "left", "center", true)
	end
end

function MecaDX.click(button, state)
	if button == "left" and state == "up" then
		G.camDrag = false
	end
	if not G.visible or state ~= "down" then
		return
	end
	if button ~= "left" and button ~= "right" then
		return
	end
	local cx, cy = F.cursor()
	for i = #G.hits, 1, -1 do
		local h = G.hits[i]
		if F.inBox(cx, cy, h.x, h.y, h.w, h.h) then
			cancelEvent()
			if h.fn then
				h.fn(button)
			end
			return
		end
	end
	if G.previewCam and button == "left" then
		G.camDrag = true
		G.camLastX = cx
		cancelEvent()
	end
end

function MecaDX.cursorMove(_, _, absX)
	if not G.camDrag or not G.previewCam then
		return
	end
	G.camAng = (G.camAng + (absX - G.camLastX) * 0.42) % 360
	G.camLastX = absX
end

function MecaDX.wheel(delta)
	if not G.visible then
		return
	end
	local cx, cy = F.cursor()
	if G.previewCam and not F.inBox(cx, cy, G.uiBox.x, G.uiBox.y, G.uiBox.w, G.uiBox.h) then
		G.camDist = math.max(3.2, math.min(12, G.camDist - delta * 0.7))
		return
	end
	if delta > 0 then
		G.scroll = math.max(0, G.scroll - 1)
	else
		G.scroll = G.scroll + 1
	end
end

function MecaDX.key(key, press)
	if not press then
		return
	end
	if key == "escape" and G.visible then
		cancelEvent()
		F.closePanel(false)
		F.detachRender()
		return
	end
	if not G.visible then
		return
	end
	if key == "arrow_l" or key == "arrow_r" or key == "arrow_u" or key == "arrow_d" then
		if G.visible and G.page == "stickers" then
			cancelEvent()
			if key == "arrow_l" then
				F.nudgeSticker(-G.STICKER_STEP, 0)
			elseif key == "arrow_r" then
				F.nudgeSticker(G.STICKER_STEP, 0)
			elseif key == "arrow_u" then
				F.nudgeSticker(0, -G.STICKER_STEP)
			else
				F.nudgeSticker(0, G.STICKER_STEP)
			end
			return
		end
	end
	if key == "mouse_wheel_down" then
		if G.previewCam then
			local cx, cy = F.cursor()
			if not F.inBox(cx, cy, G.uiBox.x, G.uiBox.y, G.uiBox.w, G.uiBox.h) then
				G.camDist = math.min(12, G.camDist + 0.7)
				return
			end
		end
		G.scroll = G.scroll + 1
	elseif key == "mouse_wheel_up" then
		if G.previewCam then
			local cx, cy = F.cursor()
			if not F.inBox(cx, cy, G.uiBox.x, G.uiBox.y, G.uiBox.w, G.uiBox.h) then
				G.camDist = math.max(3.2, G.camDist - 0.7)
				return
			end
		end
		G.scroll = math.max(0, G.scroll - 1)
	end
end

addEvent("mecanicoDX:workStart", true)
addEventHandler("mecanicoDX:workStart", resourceRoot, function(label, ms)
	G.work.active = true
	G.work.label = tostring(label or "Trabajando...")
	G.work.start = getTickCount()
	G.work.ms = tonumber(ms) or 20000
	F.playSfx("repair_start")
	F.attachRender()
end)

addEvent("mecanicoDX:workEnd", true)
addEventHandler("mecanicoDX:workEnd", resourceRoot, function(ok, reason)
	G.work.active = false
	if ok then
		F.playSfx("repair_stop")
		local veh = F.currentVeh()
		if isElement(veh) then
			F.stickerExport("restoreSticker", veh)
			if G.page == "wheels" or G.page == "tunning" then
				F.resetTunningDraft()
				F.captureOrig()
				setElementData(veh, "inTunning", true)
				setElementData(veh, "inTunningGUI", true)
			end
		end
	else
		F.playSfx("repair_fail")
	end
	if reason and reason ~= "" then
		outputChatBox(reason, ok and 80 or 255, ok and 220 or 80, ok and 120 or 80)
	end
	if G.visible then
		G.piezasNow = F.countPiezas()
	elseif not G.visible then
		F.detachRender()
	end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	if G.visible then
		F.closePanel(false)
	end
	if isElement(G.repairLoop) then
		stopSound(G.repairLoop)
		G.repairLoop = nil
	end
	F.stopPreviewCam()
	F.detachRender()
end)

addEventHandler("onClientElementDataChange", localPlayer, function(key)
	if key == "dutym" then
		if getElementData(localPlayer, "dutym") then
			if not getElementData(localPlayer, "meca:dutyStart") then
				setElementData(localPlayer, "meca:dutyStart", getRealTime().timestamp, false)
			end
		else
			setElementData(localPlayer, "meca:dutyStart", nil, false)
		end
	end
end)

addEventHandler("onPlayerOpenMecanico", root, function()
	local vehCheck = getPedOccupiedVehicle(localPlayer)
	if vehCheck and getElementModel(vehCheck) == 559 then
		local res = getResourceFromName("Supra")
		if not res or getResourceState(res) ~= "running" then
			outputChatBox("Activa el recurso 'Supra' (Jester 559) para ver el modelo y tuning correctamente.", 255, 200, 100)
		end
	end
	if exports.gui and exports.gui.getShowing and exports.gui.getShowing() then
		hide()
	end
	MecaDX.toggle()
end)
