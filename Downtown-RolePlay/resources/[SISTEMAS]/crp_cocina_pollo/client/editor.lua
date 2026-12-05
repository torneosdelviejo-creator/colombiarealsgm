local sx, sy = guiGetScreenSize()
local sc = math.min(sx / 1920, sy / 1080)
local state = { on = false, sel = "", label = "", step = 0.02, pack = nil, items = {} }
local renderOn = false
local fontHud

local function font()
	if not isElement(fontHud) then
		fontHud = dxCreateFont("assets/font/sfprodisplay-bold.ttf", math.max(10, math.floor(12 * sc))) or "default-bold"
	end
	return fontHud
end

local function fmt(n, d)
	return string.format("%." .. (d or 3) .. "f", tonumber(n) or 0)
end

local drawEditor
local function setHook(on)
	if on and not renderOn then
		addEventHandler("onClientRender", root, drawEditor, false, "low")
		renderOn = true
	elseif not on and renderOn then
		removeEventHandler("onClientRender", root, drawEditor)
		renderOn = false
	end
end

drawEditor = function()
	if not state.on then
		setHook(false)
		return
	end
	local pack = state.pack or {}
	local t = pack[state.sel] or {}
	local lines = {
		"EDITOR COCINA  ·  " .. (state.label or state.sel),
		"Objeto: " .. tostring(state.sel),
		string.format("XYZ  %s  %s  %s", fmt(t.x), fmt(t.y), fmt(t.z)),
		string.format("ROT  %s  %s  %s", fmt(t.rx or t.rot, 1), fmt(t.ry, 1), fmt(t.rz or t.rot, 1)),
		"Escala " .. fmt(t.scale or 1, 2) .. "   Modelo " .. tostring(t.model or "-") .. "   Paso " .. tostring(state.step),
		"/polloeditor sel | aqui | mover | girar | modelo | escala | guardar",
		"Y = subir  ·  Z = bajar  ·  Flechas = piso  ·  INS/DEL rot  ·  TAB siguiente",
	}
	local w, h = 620 * sc, 18 * sc * (#lines + 1) + 16 * sc
	local x, y = 18 * sc, 18 * sc
	dxDrawRectangle(x, y, w, h, tocolor(10, 12, 16, 170))
	dxDrawRectangle(x, y, 4 * sc, h, tocolor(245, 158, 11, 240))
	for i, line in ipairs(lines) do
		local col = (i == 1) and tocolor(245, 158, 11, 255) or tocolor(255, 255, 255, 235)
		dxDrawText(line, x + 16 * sc, y + 8 * sc + (i - 1) * 18 * sc, x + w, y + 26 * sc + (i - 1) * 18 * sc, col, 1, font(), "left", "center")
	end
end

addEvent("crp_cocina_pollo:editorState", true)
addEventHandler("crp_cocina_pollo:editorState", resourceRoot, function(data)
	data = type(data) == "table" and data or {}
	state.on = data.on == true
	editorOn = state.on
	state.sel = data.sel or ""
	state.label = data.label or ""
	state.step = data.step or 0.02
	state.pack = data.pack
	state.items = data.items or {}
	if data.pack then
		CocinaPollo.apply(data.pack)
	end
	setHook(state.on)
end)

addCommandHandler("polloeditor", function(_, cmd, a, b, c)
	triggerServerEvent("crp_cocina_pollo:editorCmd", resourceRoot, cmd, a, b, c)
end, false)

addCommandHandler("editorpollo", function(_, cmd, a, b, c)
	triggerServerEvent("crp_cocina_pollo:editorCmd", resourceRoot, cmd, a, b, c)
end, false)

local function nudge(axis, dir)
	if not state.on or isChatBoxInputActive() then
		return
	end
	triggerServerEvent("crp_cocina_pollo:editorNudge", resourceRoot, axis, dir)
end

bindKey("arrow_l", "down", function()
	nudge("x", -1)
end)
bindKey("arrow_r", "down", function()
	nudge("x", 1)
end)
bindKey("arrow_u", "down", function()
	nudge("y", 1)
end)
bindKey("arrow_d", "down", function()
	nudge("y", -1)
end)
bindKey("y", "down", function()
	nudge("z", 1)
end)
bindKey("z", "down", function()
	nudge("z", -1)
end)
bindKey("insert", "down", function()
	nudge("rz", 1)
end)
bindKey("delete", "down", function()
	nudge("rz", -1)
end)
bindKey("[", "down", function()
	nudge("scale", -1)
end)
bindKey("]", "down", function()
	nudge("scale", 1)
end)
bindKey("tab", "down", function()
	if not state.on or isChatBoxInputActive() then
		return
	end
	triggerServerEvent("crp_cocina_pollo:editorNext", resourceRoot)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	editorOn = false
	setHook(false)
end)
