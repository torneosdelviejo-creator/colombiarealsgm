local CFG = ParkourConfig
local sw, sh = guiGetScreenSize()
local sc = math.max(0.9, math.min(sw / 1920, sh / 1080)) * 1.16

local RED = { 239, 28, 49 }
local GREEN = { 34, 219, 119 }
local INK = { 244, 244, 245 }
local MUTED = { 155, 152, 148 }

local PIECE = { head = 78, foot = 20, band = 96, timeband = 80, row = 44, btn = 48 }
local PANEL_W = 460

local panel
local panelKind
local panelData = {}
local hubTab = "run"
local running = false
local startedAt = 0
local checkpoint = { x = 0, y = 0, z = 0, n = 0 }
local lastFall = 0
local renderOn = false
local fonts = {}
local plates = {}
local hits = {}

local function fs(n)
	return math.max(9, math.floor(n * sc + 0.5))
end

local function col(rgb, a)
	return tocolor(rgb[1], rgb[2], rgb[3], a or 255)
end

local function ensureFonts()
	if fonts.title then
		return
	end
	local bold = "files/fonts/bold.ttf"
	local regular = "files/fonts/regular.ttf"
	local function mk(path, size, fallback)
		local f
		pcall(function()
			f = dxCreateFont(path, size, false, "cleartype")
		end)
		return (f and isElement(f)) and f or fallback
	end
	fonts.title = mk(bold, fs(18), "default-bold")
	fonts.body = mk(regular, fs(13), "default")
	fonts.small = mk(regular, fs(12), "default")
	fonts.hud = mk(bold, fs(22), "default-bold")
end

local function plate(name)
	if plates[name] == nil then
		local path = "files/ui/" .. name .. ".png"
		local tex
		if fileExists(path) then
			tex = dxCreateTexture(path, "argb", true, "clamp")
		end
		plates[name] = (tex and isElement(tex)) and tex or false
	end
	return plates[name]
end

local function paint(name, x, y, w, h)
	local tex = plate(name)
	if tex then
		dxDrawImage(math.floor(x), math.floor(y), math.floor(w), math.floor(h), tex, 0, 0, 0, tocolor(255, 255, 255, 255), true)
	end
end

local function cursorOn(x, y, w, h)
	if not isCursorShowing() then
		return false
	end
	local cx, cy = getCursorPosition()
	if not cx then
		return false
	end
	cx, cy = cx * sw, cy * sh
	return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

local function hit(id, x, y, w, h, extra)
	hits[#hits + 1] = { id = id, x = x, y = y, w = w, h = h, extra = extra }
	return cursorOn(x, y, w, h)
end

local function formatMs(ms)
	ms = math.max(0, math.floor(tonumber(ms) or 0))
	local m = math.floor(ms / 60000)
	local s = math.floor((ms % 60000) / 1000)
	local c = math.floor((ms % 1000) / 10)
	return string.format("%02d:%02d.%02d", m, s, c)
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
	else
		removeEventHandler("onClientRender", root, onRender)
		removeEventHandler("onClientClick", root, onClick)
	end
end

local function closePanel()
	if not panel then
		return
	end
	local kind = panelKind
	panel = false
	panelKind = nil
	showCursor(false)
	if kind == "hub" or kind == "rank" then
		kind = "start"
	end
	if kind then
		triggerServerEvent("parkour:close", localPlayer, kind)
	end
	if not running then
		setRender(false)
	end
end

local function openPanel(kind, data)
	panel = true
	panelKind = kind
	panelData = data or {}
	if kind == "hub" or kind == "start" then
		hubTab = "run"
	end
	showCursor(true)
	setRender(true)
end

local function rankCount()
	local n = #(panelData.top or {})
	if n < 1 then
		return 1
	end
	if n > 10 then
		return 10
	end
	return n
end

local function showingTop()
	return panelKind == "rank" or (panelKind == "hub" and hubTab == "top")
end

local function panelDesignH()
	if panelKind == "finish" then
		return PIECE.head + PIECE.timeband + PIECE.btn + PIECE.foot
	end
	if showingTop() then
		return PIECE.head + rankCount() * PIECE.row + PIECE.foot
	end
	return PIECE.head + PIECE.band + PIECE.btn + PIECE.foot
end

local function box()
	local w, h = PANEL_W * sc, panelDesignH() * sc
	return math.floor((sw - w) / 2), math.floor((sh - h) / 2), w, h
end

local function pieceH(design)
	return math.floor(design * sc + 0.5)
end

local function drawPanel()
	if not panel then
		return
	end
	ensureFonts()
	hits = {}
	local x, y, w = box()
	local cursor = y

	local function push(name, design, draw)
		local h = pieceH(design)
		paint(name, x, cursor, w, h)
		if draw then
			draw(x, cursor, w, h)
		end
		cursor = cursor + h
	end

	local title = "PARKOUR"
	if panelKind == "finish" then
		title = "CIRCUITO"
	end

	push("head", PIECE.head, function(px, py, pw, ph)
		dxDrawText(title, px + 52 * sc, py + 8 * sc, px + 168 * sc, py + 36 * sc, col(INK), 1, fonts.title, "left", "center", true, false, true)
		if panelKind == "hub" or panelKind == "start" or panelKind == "rank" then
			local tabs = { { "run", "INICIAR", 78 }, { "top", "TOP", 48 } }
			local tx = px + 176 * sc
			for _, tab in ipairs(tabs) do
				local tw = tab[3] * sc
				local on = (panelKind == "rank" and tab[1] == "top") or (panelKind ~= "rank" and hubTab == tab[1])
				local hot = hit("tab", tx, py + 10 * sc, tw, 26 * sc, tab[1])
				local color = on and RED or (hot and INK or MUTED)
				dxDrawText(tab[2], tx, py + 10 * sc, tx + tw, py + 32 * sc, col(color), 1, fonts.small, "left", "center", false, false, true)
				if on then
					dxDrawRectangle(tx, py + 32 * sc, tw - 10 * sc, 2, col(RED), true)
				end
				tx = tx + tw
			end
		end
		if showingTop() then
			dxDrawText("POS", px + 28 * sc, py + 44 * sc, px + 78 * sc, py + ph - 6 * sc, col(MUTED), 1, fonts.small, "left", "center", false, false, true)
			dxDrawText("CORREDOR", px + 86 * sc, py + 44 * sc, px + pw - 150 * sc, py + ph - 6 * sc, col(MUTED), 1, fonts.small, "left", "center", false, false, true)
			dxDrawText("TIEMPO", px + pw - 140 * sc, py + 44 * sc, px + pw - 22 * sc, py + ph - 6 * sc, col(MUTED), 1, fonts.small, "right", "center", false, false, true)
		elseif panelKind ~= "hub" and panelKind ~= "start" and panelKind ~= "rank" then
			local kicker = panelKind == "finish" and "RECORRIDO COMPLETO" or "CIRCUITO CLR"
			dxDrawText(kicker, px + 28 * sc, py + 40 * sc, px + pw - 52 * sc, py + ph - 8 * sc, col(RED), 1, fonts.small, "left", "center", false, false, true)
		elseif not showingTop() then
			dxDrawText("CIRCUITO CLR", px + 28 * sc, py + 44 * sc, px + pw - 28 * sc, py + ph - 6 * sc, col(RED), 1, fonts.small, "left", "center", false, false, true)
		end
		local cx = px + pw - 36 * sc
		local closeHot = hit("close", cx, py + 12 * sc, 22 * sc, 22 * sc)
		dxDrawText("X", cx, py + 12 * sc, cx + 22 * sc, py + 34 * sc, closeHot and col(RED) or col(MUTED), 1, fonts.small, "center", "center", false, false, true)
		local mark = 16 * sc
		local len = 20 * sc
		local thick = math.max(2, math.floor(2 * sc))
		dxDrawRectangle(px + mark, py + mark, len, thick, col(RED), true)
		dxDrawRectangle(px + mark, py + mark, thick, len, col(RED), true)
	end)

	if panelKind == "finish" then
		push("timeband", PIECE.timeband, function(px, py, pw, ph)
			dxDrawText(formatMs(panelData.timeMs or 0), px + 24 * sc, py, px + pw - 16 * sc, py + ph, col(GREEN), 1, fonts.hud, "center", "center", false, false, true)
		end)
		push("btn_ok", PIECE.btn, function(px, py, pw, ph)
			hit("finish", px, py, pw, ph)
			dxDrawText("GUARDAR TIEMPO", px, py, px + pw, py + ph, col(GREEN), 1, fonts.title, "center", "center", false, false, true)
		end)
	elseif showingTop() then
		local list = panelData.top or {}
		if #list == 0 then
			push("row", PIECE.row, function(px, py, pw, ph)
				dxDrawText("AUN NO HAY TIEMPOS.", px + 24 * sc, py, px + pw - 24 * sc, py + ph, col(MUTED), 1, fonts.body, "center", "center", true, false, true)
			end)
		else
			for i, row in ipairs(list) do
				if i > 10 then
					break
				end
				push(i == 1 and "row_top" or "row", PIECE.row, function(px, py, pw, ph)
					dxDrawText(string.format("%02d", i), px + 22 * sc, py, px + 72 * sc, py + ph, i == 1 and col(RED) or col(MUTED), 1, fonts.small, "left", "center", false, false, true)
					dxDrawText(tostring(row.name or "JUGADOR"):upper(), px + 86 * sc, py, px + pw - 150 * sc, py + ph, col(INK), 1, fonts.body, "left", "center", true, false, true)
					dxDrawText(formatMs(row.time_ms), px + pw - 140 * sc, py, px + pw - 22 * sc, py + ph, col(GREEN), 1, fonts.small, "right", "center", false, false, true)
				end)
			end
		end
	else
		push("band", PIECE.band, function(px, py, pw, ph)
			dxDrawText("SI CAES POR DEBAJO DEL CHECKPOINT, VUELVES A ÉL. LOS FARDOS DE HENO GUARDAN EL PROGRESO.", px + 24 * sc, py + 14 * sc, px + pw - 24 * sc, py + 52 * sc, col(MUTED), 1, fonts.body, "left", "top", true, true, true)
			dxDrawText("INICIO EN LA PLATAFORMA.  F10 PARA SALIR.", px + 24 * sc, py + 56 * sc, px + pw - 24 * sc, py + ph - 10 * sc, col(INK), 1, fonts.small, "left", "center", true, false, true)
		end)
		push("btn", PIECE.btn, function(px, py, pw, ph)
			local hot = hit("start", px, py, pw, ph)
			if hot then
				paint("btn_on", px, py, pw, ph)
			end
			dxDrawText("INICIAR", px, py, px + pw, py + ph, col(INK), 1, fonts.title, "center", "center", false, false, true)
		end)
	end

	push("foot", PIECE.foot)
end

local function hudAnchorY()
	local res = getResourceFromName("crp_hud_pro")
	if res and getResourceState(res) == "running" and exports.crp_hud_pro and exports.crp_hud_pro.getLogoBottom then
		local ok, bottom = pcall(function()
			return exports.crp_hud_pro:getLogoBottom()
		end)
		if ok and type(bottom) == "number" and bottom > 8 then
			return bottom + 12 * sc
		end
	end
	return 86 * sc
end

local function drawHud()
	if not running then
		return
	end
	ensureFonts()
	local w, h = 220 * sc, 52 * sc
	local x, y = (sw - w) / 2, hudAnchorY()
	paint("hud", x, y, w, h)
	dxDrawText(formatMs(getTickCount() - startedAt), x, y + 4 * sc, x + w, y + 32 * sc, col(INK), 1, fonts.hud, "center", "center", false, false, true)
	dxDrawText("CP " .. tostring(checkpoint.n or 0) .. "  ·  F10 SALIR", x, y + 30 * sc, x + w, y + h - 4 * sc, col(MUTED), 1, fonts.small, "center", "center", false, false, true)
end

local function drawLabels()
	local px, py, pz = getElementPosition(localPlayer)
	local pts
	if running then
		pts = {
			{ CFG.finish.x, CFG.finish.y, CFG.finish.z + 1.15, "META", GREEN },
		}
	else
		pts = {
			{ CFG.lobby.x, CFG.lobby.y, CFG.lobby.z + 1.15, "PARKOUR", RED },
		}
	end
	for _, p in ipairs(pts) do
		if getDistanceBetweenPoints3D(px, py, pz, p[1], p[2], p[3]) <= CFG.labelRange then
			local sx, sy = getScreenFromWorldPosition(p[1], p[2], p[3], 0.12, false)
			if sx then
				dxDrawText(p[4], sx - 80, sy - 12, sx + 80, sy + 12, col(p[5]), 1, fonts.small or "default-bold", "center", "center", false, false, false, true)
			end
		end
	end
end

function onRender()
	ensureFonts()
	if running then
		local _, _, z = getElementPosition(localPlayer)
		local minZ = (checkpoint.z or CFG.spawn.z) - CFG.fallMargin
		if z < minZ then
			local now = getTickCount()
			if now - lastFall > 700 then
				lastFall = now
				triggerServerEvent("parkour:respawn", localPlayer)
			end
		end
	end
	drawLabels()
	drawHud()
	drawPanel()
end

function onClick(btn, state)
	if btn ~= "left" or state ~= "up" or not panel then
		return
	end
	local cx, cy = getCursorPosition()
	if not cx then
		return
	end
	cx, cy = cx * sw, cy * sh
	for i = #hits, 1, -1 do
		local hrec = hits[i]
		if cx >= hrec.x and cx <= hrec.x + hrec.w and cy >= hrec.y and cy <= hrec.y + hrec.h then
			if hrec.id == "close" then
				closePanel()
			elseif hrec.id == "tab" then
				hubTab = hrec.extra == "top" and "top" or "run"
			elseif hrec.id == "start" then
				closePanel()
				triggerServerEvent("parkour:start", localPlayer)
			elseif hrec.id == "finish" then
				closePanel()
				triggerServerEvent("parkour:finish", localPlayer)
			end
			return
		end
	end
end

addEvent("parkour:panel", true)
addEventHandler("parkour:panel", root, function(kind, data)
	openPanel(kind, data)
end)

addEvent("parkour:begin", true)
addEventHandler("parkour:begin", root, function(spawn)
	running = true
	startedAt = getTickCount()
	checkpoint = { x = spawn.x, y = spawn.y, z = spawn.z, n = 0 }
	lastFall = getTickCount()
	setRender(true)
end)

addEvent("parkour:checkpoint", true)
addEventHandler("parkour:checkpoint", root, function(cp)
	if type(cp) == "table" then
		checkpoint = cp
	end
end)

addEvent("parkour:stopRun", true)
addEventHandler("parkour:stopRun", root, function()
	running = false
	if not panel then
		setRender(false)
	end
end)

addEventHandler("onClientPlayerWasted", localPlayer, function()
	if panel then
		closePanel()
	end
end)

local abandonAt = 0

local function requestAbandon()
	if not running and getElementData(localPlayer, "parkour:run") ~= true then
		return false
	end
	local now = getTickCount()
	if now - abandonAt < 500 then
		return true
	end
	abandonAt = now
	triggerServerEvent("parkour:abandon", localPlayer)
	return true
end

addEventHandler("onClientResourceStop", resourceRoot, function()
	unbindKey("F10", "down", requestAbandon)
	if panel then
		showCursor(false)
	end
	for _, tex in pairs(plates) do
		if isElement(tex) then
			destroyElement(tex)
		end
	end
	plates = {}
	for _, f in pairs(fonts) do
		if isElement(f) then
			destroyElement(f)
		end
	end
	fonts = {}
end)

addEventHandler("onClientKey", root, function(key, down)
	if down and type(key) == "string" and key:lower() == "f10" and requestAbandon() then
		cancelEvent()
		return
	end
	if down and key == "escape" and panel then
		closePanel()
		cancelEvent()
	end
end)

bindKey("F10", "down", requestAbandon)

setTimer(function()
	if panel or running then
		setRender(true)
		return
	end
	local px, py, pz = getElementPosition(localPlayer)
	local near = false
	local pts = { CFG.lobby, CFG.finish }
	for _, p in ipairs(pts) do
		if getDistanceBetweenPoints3D(px, py, pz, p.x, p.y, p.z) <= CFG.labelRange then
			near = true
			break
		end
	end
	setRender(near)
end, 450, 0)
