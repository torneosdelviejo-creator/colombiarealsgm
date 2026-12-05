--[[
	Editor visual de areas (crear/editar).
	Panel DX + wireframe 3D de la col cuboid y de las demas areas.
]]

local sw, sh = guiGetScreenSize()
local scale = math.max(0.65, sh / 1080)
local floor = math.floor
local ceil = math.ceil
local min, max = math.min, math.max

local fontTitle = dxCreateFont((ConqRoot or "").."files/fonts/Roboto-Bold.ttf", ceil(scale * 15), false, "cleartype_natural") or "default-bold"
local fontUI = dxCreateFont((ConqRoot or "").."files/fonts/Roboto-Medium.ttf", ceil(scale * 12), false, "cleartype_natural") or "default"
local fontSmall = dxCreateFont((ConqRoot or "").."files/fonts/Roboto-Regular.ttf", ceil(scale * 11), false, "cleartype_natural") or "default"

local open = false
local draft = nil -- { mode, id, x,y,z, width, depth, height, faction_id }
local otherAreas = {}
local hits = {}
local focus = "width" -- campo activo para rueda / teclado
local radarPreview = nil
local STEP_POS = 1
local STEP_SIZE = 1
local STEP_FINE = 0.25

local function clamp(n, a, b)
	return max(a, min(b, n))
end

local function drawRoundRect(x, y, w, h, color, radius)
	radius = radius or floor(scale * 10)
	if type(dxDrawRoundedRectangle) == "function" then
		local a = bitExtract(color, 24, 8)
		local r = bitExtract(color, 16, 8)
		local g = bitExtract(color, 8, 8)
		local b = bitExtract(color, 0, 8)
		dxDrawRoundedRectangle(x, y, w, h, { r, g, b, a }, { radius, radius, radius, radius }, false)
		return
	end
	dxDrawRectangle(x + radius, y, w - radius * 2, h, color)
	dxDrawRectangle(x, y + radius, w, h - radius * 2, color)
end

local function destroyRadar()
	if isElement(radarPreview) then
		destroyElement(radarPreview)
	end
	radarPreview = nil
end

local function refreshRadar()
	destroyRadar()
	if not draft then
		return
	end
	radarPreview = createRadarArea(draft.x, draft.y, draft.width, draft.depth, 80, 220, 120, 140)
end

local function closeEditor()
	open = false
	draft = nil
	otherAreas = {}
	hits = {}
	focus = "width"
	destroyRadar()
	showCursor(false)
	removeEventHandler("onClientRender", root, editorRender)
end

local function openEditor(payload)
	if type(payload) ~= "table" then
		return
	end
	draft = {
		mode = tostring(payload.mode or "create"),
		id = tonumber(payload.id),
		x = tonumber(payload.x) or 0,
		y = tonumber(payload.y) or 0,
		z = tonumber(payload.z) or 0,
		width = tonumber(payload.width) or 30,
		depth = tonumber(payload.depth) or 30,
		height = tonumber(payload.height) or 15,
		faction_id = tonumber(payload.faction_id) or 0,
	}
	otherAreas = type(payload.areas) == "table" and payload.areas or {}
	open = true
	showCursor(true)
	refreshRadar()
	removeEventHandler("onClientRender", root, editorRender)
	addEventHandler("onClientRender", root, editorRender)
end

local function panelGeom()
	local w = floor(scale * 340)
	local h = floor(scale * 520)
	local x = sw - w - floor(scale * 18)
	local y = (sh - h) / 2
	return x, y, w, h
end

local function addHit(x, y, w, h, action, key, delta)
	hits[#hits + 1] = { x = x, y = y, w = w, h = h, action = action, key = key, delta = delta }
end

local function drawField(label, key, value, px, py, pw, fmt)
	local rowH = floor(scale * 36)
	local isFocus = focus == key
	drawRoundRect(px, py, pw, rowH, tocolor(isFocus and 40 or 32, isFocus and 48 or 34, isFocus and 55 or 38, 230), 8)
	dxDrawText(label, px + 10, py, px + pw * 0.42, py + rowH, tocolor(170, 175, 185, 230), 1, fontSmall, "left", "center", true)
	local txt = fmt and string.format(fmt, value) or tostring(value)
	dxDrawText(txt, px + pw * 0.38, py, px + pw - floor(scale * 78), py + rowH, tocolor(240, 245, 250, 245), 1, fontUI, "center", "center", true)
	local bw = floor(scale * 28)
	local by = py + (rowH - bw) / 2
	local bx1 = px + pw - bw * 2 - 12
	local bx2 = px + pw - bw - 8
	drawRoundRect(bx1, by, bw, bw, tocolor(55, 60, 70, 240), 6)
	dxDrawText("-", bx1, by, bx1 + bw, by + bw, tocolor(255, 140, 140, 250), 1, fontUI, "center", "center")
	drawRoundRect(bx2, by, bw, bw, tocolor(55, 70, 60, 240), 6)
	dxDrawText("+", bx2, by, bx2 + bw, by + bw, tocolor(140, 255, 160, 250), 1, fontUI, "center", "center")
	addHit(px, py, pw - bw * 2 - 16, rowH, "focus", key)
	addHit(bx1, by, bw, bw, "nudge", key, -1)
	addHit(bx2, by, bw, bw, "nudge", key, 1)
	return py + rowH + floor(scale * 8)
end

local function drawBtn(label, px, py, pw, ph, color, action)
	drawRoundRect(px, py, pw, ph, color, 8)
	dxDrawText(label, px, py, px + pw, py + ph, tocolor(255, 255, 255, 245), 1, fontUI, "center", "center", true)
	addHit(px, py, pw, ph, action)
end

local function nudge(key, dir, fine)
	if not draft or not key then
		return
	end
	local step = fine and STEP_FINE or STEP_POS
	if key == "width" or key == "depth" or key == "height" then
		step = fine and STEP_FINE or STEP_SIZE
	end
	if key == "faction_id" then
		step = 1
	end
	local v = tonumber(draft[key]) or 0
	v = v + dir * step
	if key == "width" or key == "depth" then
		v = clamp(v, 1, 500)
	elseif key == "height" then
		v = clamp(v, 1, 200)
	elseif key == "faction_id" then
		v = clamp(floor(v + 0.5), 0, 9999)
	end
	draft[key] = v
	if key == "x" or key == "y" or key == "width" or key == "depth" then
		refreshRadar()
	end
end

local function centerOnMe()
	if not draft then
		return
	end
	local px, py, pz = getElementPosition(localPlayer)
	draft.x = px - draft.width / 2
	draft.y = py - draft.depth / 2
	draft.z = pz - 0.5
	refreshRadar()
end

local function snapCornerToMe()
	if not draft then
		return
	end
	local px, py, pz = getElementPosition(localPlayer)
	draft.x, draft.y, draft.z = px, py, pz - 0.5
	refreshRadar()
end

local function confirm()
	if not draft then
		return
	end
	triggerServerEvent("crp_conquistas->areaEditorConfirm", resourceRoot, {
		mode = draft.mode,
		id = draft.id,
		x = draft.x,
		y = draft.y,
		z = draft.z,
		width = draft.width,
		depth = draft.depth,
		height = draft.height,
		faction_id = draft.faction_id,
	})
end

local function drawCuboidWire(x, y, z, w, d, h, color, thickness)
	thickness = thickness or 1.5
	local x2, y2, z2 = x + w, y + d, z + h
	local c = {
		{ x, y, z },
		{ x2, y, z },
		{ x2, y2, z },
		{ x, y2, z },
		{ x, y, z2 },
		{ x2, y, z2 },
		{ x2, y2, z2 },
		{ x, y2, z2 },
	}
	local edges = {
		{ 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 1 },
		{ 5, 6 }, { 6, 7 }, { 7, 8 }, { 8, 5 },
		{ 1, 5 }, { 2, 6 }, { 3, 7 }, { 4, 8 },
	}
	for _, e in ipairs(edges) do
		local a, b = c[e[1]], c[e[2]]
		dxDrawLine3D(a[1], a[2], a[3], b[1], b[2], b[3], color, thickness)
	end
	-- suelo semi (diagonales) para leer mejor el area
	dxDrawLine3D(x, y, z + 0.05, x2, y2, z + 0.05, color, 1)
	dxDrawLine3D(x2, y, z + 0.05, x, y2, z + 0.05, color, 1)
end

local function drawWorld()
	if not open or not draft then
		return
	end
	-- otras areas (azul/cian)
	for _, a in ipairs(otherAreas) do
		if draft.mode ~= "edit" or tonumber(a.id) ~= tonumber(draft.id) then
			drawCuboidWire(a.x, a.y, a.z, a.width, a.depth, a.height, tocolor(80, 180, 255, 160), 1.2)
		end
	end
	-- draft (verde limon)
	drawCuboidWire(draft.x, draft.y, draft.z, draft.width, draft.depth, draft.height, tocolor(120, 255, 140, 230), 2.2)
	-- esquina origen
	local ox, oy, oz = draft.x, draft.y, draft.z
	dxDrawLine3D(ox, oy, oz, ox, oy, oz + 1.5, tocolor(255, 220, 80, 255), 3)
end

local function drawPanel()
	if not open or not draft then
		return
	end
	hits = {}
	local x, y, w, h = panelGeom()
	local pad = floor(scale * 14)

	drawRoundRect(x, y, w, h, tocolor(18, 20, 24, 235), floor(scale * 14))
	dxDrawRectangle(x + 2, y + 2, 4, h - 4, tocolor(90, 220, 140, 220))

	local title = draft.mode == "edit" and ("Editar area #" .. tostring(draft.id or "?")) or "Crear area"
	dxDrawText(title, x + pad, y + pad, x + w - pad, y + pad + floor(scale * 24), tocolor(245, 248, 252, 245), 1, fontTitle, "left", "center")
	dxDrawText("Cols en mundo + radar", x + pad, y + pad + floor(scale * 22), x + w - pad, y + pad + floor(scale * 40), tocolor(140, 150, 160, 210), 1, fontSmall, "left", "center")

	local cy = y + pad + floor(scale * 48)
	cy = drawField("Ancho (X)", "width", draft.width, x + pad, cy, w - pad * 2, "%.2f")
	cy = drawField("Prof. (Y)", "depth", draft.depth, x + pad, cy, w - pad * 2, "%.2f")
	cy = drawField("Altura (Z)", "height", draft.height, x + pad, cy, w - pad * 2, "%.2f")
	cy = drawField("Pos X", "x", draft.x, x + pad, cy, w - pad * 2, "%.2f")
	cy = drawField("Pos Y", "y", draft.y, x + pad, cy, w - pad * 2, "%.2f")
	cy = drawField("Pos Z", "z", draft.z, x + pad, cy, w - pad * 2, "%.2f")
	cy = drawField("Faction ID", "faction_id", draft.faction_id, x + pad, cy, w - pad * 2, "%.0f")

	local bh = floor(scale * 34)
	local gap = floor(scale * 8)
	local half = (w - pad * 2 - gap) / 2
	drawBtn("Centrar en mi", x + pad, cy, half, bh, tocolor(50, 90, 140, 240), "center")
	drawBtn("Esquina aqui", x + pad + half + gap, cy, half, bh, tocolor(70, 70, 100, 240), "corner")
	cy = cy + bh + gap

	drawBtn(draft.mode == "edit" and "Guardar" or "Crear", x + pad, cy, half, bh, tocolor(40, 140, 90, 245), "confirm")
	drawBtn("Cancelar", x + pad + half + gap, cy, half, bh, tocolor(140, 55, 55, 245), "cancel")
	cy = cy + bh + gap

	dxDrawText(
		"Rueda: ajustar campo · Shift fino\nFlechas: mover X/Y · PgUp/Dn: Z\nVerde = editando · Azul = otras cols",
		x + pad,
		cy,
		x + w - pad,
		y + h - pad,
		tocolor(130, 140, 150, 210),
		1,
		fontSmall,
		"left",
		"top",
		true,
		true
	)
end

function editorRender()
	if not open then
		return
	end
	drawWorld()
	drawPanel()
end

addEventHandler("onClientClick", root, function(btn, state, cx, cy)
	if not open or btn ~= "left" or state ~= "down" then
		return
	end
	for _, hit in ipairs(hits) do
		if cx >= hit.x and cx <= hit.x + hit.w and cy >= hit.y and cy <= hit.y + hit.h then
			if hit.action == "focus" then
				focus = hit.key
			elseif hit.action == "nudge" then
				focus = hit.key
				nudge(hit.key, hit.delta or 1, getKeyState("lshift") or getKeyState("rshift"))
			elseif hit.action == "center" then
				centerOnMe()
			elseif hit.action == "corner" then
				snapCornerToMe()
			elseif hit.action == "confirm" then
				confirm()
			elseif hit.action == "cancel" then
				closeEditor()
			end
			return
		end
	end
end)

addEventHandler("onClientKey", root, function(key, pressed)
	if not open or not pressed or not draft then
		return
	end
	local fine = getKeyState("lshift") or getKeyState("rshift")
	if key == "mouse_wheel_up" then
		nudge(focus, 1, fine)
		cancelEvent()
	elseif key == "mouse_wheel_down" then
		nudge(focus, -1, fine)
		cancelEvent()
	elseif key == "arrow_l" then
		nudge("x", -1, fine)
		cancelEvent()
	elseif key == "arrow_r" then
		nudge("x", 1, fine)
		cancelEvent()
	elseif key == "arrow_u" then
		nudge("y", 1, fine)
		cancelEvent()
	elseif key == "arrow_d" then
		nudge("y", -1, fine)
		cancelEvent()
	elseif key == "pgup" then
		nudge("z", 1, fine)
		cancelEvent()
	elseif key == "pgdn" then
		nudge("z", -1, fine)
		cancelEvent()
	elseif key == "enter" then
		confirm()
		cancelEvent()
	elseif key == "backspace" or key == "escape" then
		closeEditor()
		cancelEvent()
	end
end)

addEvent("crp_conquistas->areaEditorOpen", true)
addEventHandler("crp_conquistas->areaEditorOpen", resourceRoot, openEditor)

addEvent("crp_conquistas->areaEditorClose", true)
addEventHandler("crp_conquistas->areaEditorClose", resourceRoot, closeEditor)

addEvent("crp_conquistas->areaEditorAreas", true)
addEventHandler("crp_conquistas->areaEditorAreas", resourceRoot, function(list)
	if type(list) == "table" then
		otherAreas = list
	end
end)

addEventHandler("onClientResourceStop", resourceRoot, closeEditor)
