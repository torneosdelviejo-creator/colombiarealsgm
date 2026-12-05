--[[
	F9 — Panel de rankings.
	Placas PNG en assets/ui (scripts/gen-f9-plates.mjs) dibujadas con escala uniforme.
	Render solo mientras el panel está abierto o en animación de cierre (menor carga en IPB).
]]

local sw, sh = guiGetScreenSize()

local PLATE_SIZE = {
	panel = { 560, 520 },
	tab = { 150, 34 },
	tab_hover = { 150, 34 },
	tab_on = { 150, 34 },
	row = { 528, 44 },
	row_hover = { 528, 44 },
	row_top = { 528, 44 },
	rank = { 36, 26 },
	rank_top = { 36, 26 },
	close = { 28, 28 },
	close_hover = { 28, 28 },
}

local scale = math.max(0.6, math.min(1, (sh - 48) / 520, (sw - 48) / 560))
local function S(n)
	return math.floor(n * scale + 0.5)
end

local TABS = {
	{ id = "personas", label = "Millonarios", x = 16, request = "requestRankingMillonarios" },
	{ id = "org", label = "Organizaciones", x = 172, request = "requestRankingOrganizaciones" },
}

local panelActive = false
local panelAnim = 0
local animOpen = false
local animTime = 320
local animStartTick = 0
local renderAttached = false

local rankingData = {}
local orgData = {}
local loading = {}
local scrollIndex = 1
local maxVisible = 7
local currentTab = "personas"

local plates = {}
local fonts = {}

local function loadAssets()
	for name in pairs(PLATE_SIZE) do
		if not plates[name] then
			plates[name] = dxCreateTexture("assets/ui/" .. name .. ".png", "argb", true, "clamp")
		end
	end
	if not fonts.title then
		fonts.title = dxCreateFont("assets/fonts/bold.ttf", math.max(12, S(17)), false, "cleartype") or "default-bold"
		fonts.body = dxCreateFont("assets/fonts/medium.ttf", math.max(10, S(12)), false, "cleartype") or "default"
		fonts.small = dxCreateFont("assets/fonts/regular.ttf", math.max(9, S(10)), false, "cleartype") or "default"
	end
end

local function blit(name, px, py, alpha)
	local size = PLATE_SIZE[name]
	local tex = plates[name]
	if tex then
		dxDrawImage(px, py, S(size[1]), S(size[2]), tex, 0, 0, 0, tocolor(255, 255, 255, alpha))
	else
		dxDrawRectangle(px, py, S(size[1]), S(size[2]), tocolor(16, 16, 18, alpha))
	end
end

local function layout(panelY)
	local L = {}
	L.pw, L.ph = S(560), S(520)
	L.px = math.floor((sw - L.pw) / 2)
	L.py = panelY
	L.closeX, L.closeY, L.closeS = L.px + S(512), L.py + S(20), S(28)
	L.tabY, L.tabW, L.tabH = L.py + S(92), S(150), S(34)
	L.rowX, L.rowW, L.rowH, L.rowStep = L.px + S(16), S(528), S(44), S(48)
	L.listTop = L.py + S(140)
	L.listH = (maxVisible - 1) * L.rowStep + L.rowH
	L.footY = L.py + S(484)
	return L
end

local function openY()
	return math.floor((sh - S(520)) / 2)
end

local function cursorPos()
	if not isCursorShowing() then
		return nil
	end
	local cx, cy = getCursorPosition()
	if not cx then
		return nil
	end
	return cx * sw, cy * sh
end

local function inside(mx, my, x, y, w, h)
	return mx and mx >= x and mx <= x + w and my >= y and my <= y + h
end

local function formatMoney(num)
	num = tonumber(num) or 0
	if num >= 1e9 then
		return string.format("%.2fB", num / 1e9)
	elseif num >= 1e6 then
		return string.format("%.2fM", num / 1e6)
	elseif num >= 1e3 then
		return string.format("%.1fk", num / 1e3)
	end
	return tostring(math.floor(num))
end

local function currentData()
	return (currentTab == "personas") and rankingData or orgData
end

local function requestTab(tab)
	currentTab = tab.id
	scrollIndex = 1
	loading[tab.id] = true
	triggerServerEvent(tab.request, resourceRoot)
end

local function white(alpha, a)
	return tocolor(255, 255, 255, math.floor((a or 255) * alpha / 255))
end

local onPanelRender

local function detachRender()
	if not renderAttached then
		return
	end
	renderAttached = false
	removeEventHandler("onClientRender", root, onPanelRender)
end

local function ensureRender()
	if renderAttached then
		return
	end
	renderAttached = true
	addEventHandler("onClientRender", root, onPanelRender, false)
end

local function closePanel()
	if panelActive and animOpen then
		animOpen = false
		animStartTick = getTickCount()
		ensureRender()
	end
end

onPanelRender = function()
	local progress = math.min(1, (getTickCount() - animStartTick) / animTime)
	local closedY = sh + 20

	if animOpen then
		panelAnim = interpolateBetween(closedY, 0, 0, openY(), 0, 0, progress, "OutQuad")
	else
		panelAnim = interpolateBetween(openY(), 0, 0, closedY, 0, 0, progress, "InQuad")
	end

	if not animOpen and progress >= 1 then
		if isCursorShowing() then
			showCursor(false)
		end
		panelActive = false
		detachRender()
		return
	end

	local alpha = math.floor(255 * (animOpen and progress or (1 - progress)))
	local L = layout(panelAnim)
	local mx, my = cursorPos()

	blit("panel", L.px, L.py, alpha)

	dxDrawText("Ranking global", L.px + S(26), L.py + S(18), L.closeX - S(8), L.py + S(46), white(alpha), 1, fonts.title, "left", "center", true)
	local subtitle = (currentTab == "personas") and "Los más ricos de la ciudad por dinero en el banco" or "Organizaciones por zonas conquistadas"
	dxDrawText(subtitle, L.px + S(26), L.py + S(44), L.closeX - S(8), L.py + S(70), white(alpha, 150), 1, fonts.small, "left", "center", true)

	local closeHover = inside(mx, my, L.closeX, L.closeY, L.closeS, L.closeS)
	blit(closeHover and "close_hover" or "close", L.closeX, L.closeY, alpha)
	dxDrawText("X", L.closeX, L.closeY, L.closeX + L.closeS, L.closeY + L.closeS, white(alpha, closeHover and 255 or 190), 1, fonts.body, "center", "center")

	for _, tab in ipairs(TABS) do
		local tx = L.px + S(tab.x)
		local active = currentTab == tab.id
		local hover = not active and inside(mx, my, tx, L.tabY, L.tabW, L.tabH)
		blit(active and "tab_on" or (hover and "tab_hover" or "tab"), tx, L.tabY, alpha)
		dxDrawText(tab.label, tx, L.tabY, tx + L.tabW, L.tabY + L.tabH, white(alpha, (active or hover) and 255 or 150), 1, fonts.body, "center", "center")
	end

	local data = currentData()
	if #data == 0 then
		local msg = loading[currentTab] and "Cargando..." or "No hay datos para mostrar."
		dxDrawText(msg, L.rowX, L.listTop, L.rowX + L.rowW, L.listTop + L.listH, white(alpha, 150), 1, fonts.body, "center", "center")
	else
		for i = scrollIndex, math.min(scrollIndex + maxVisible - 1, #data) do
			local row = data[i]
			local ry = L.listTop + (i - scrollIndex) * L.rowStep
			local isTop = i <= 3
			local hover = inside(mx, my, L.rowX, ry, L.rowW, L.rowH)
			blit(hover and "row_hover" or (isTop and "row_top" or "row"), L.rowX, ry, alpha)

			local chipX, chipY = L.rowX + S(14), ry + S(9)
			blit(isTop and "rank_top" or "rank", chipX, chipY, alpha)
			dxDrawText(tostring(i), chipX, chipY, chipX + S(36), chipY + S(26), white(alpha, isTop and 255 or 200), 1, fonts.body, "center", "center")

			local name, value
			if currentTab == "personas" then
				name = row.charactername or "Desconocido"
				value = "$" .. formatMoney(row.banco or 0)
			else
				name = row.faction_name or "Facción"
				value = tostring(row.areas or 0) .. " zonas"
			end

			dxDrawText(tostring(name):gsub("_", " "), L.rowX + S(64), ry, L.rowX + L.rowW - S(170), ry + L.rowH, white(alpha), 1, fonts.body, "left", "center", true)
			dxDrawText(value, L.rowX + L.rowW - S(166), ry, L.rowX + L.rowW - S(16), ry + L.rowH, white(alpha, isTop and 255 or 210), 1, fonts.body, "right", "center", true)
		end

		if #data > maxVisible then
			local trackX = L.px + S(549)
			local trackW = math.max(2, S(3))
			dxDrawRectangle(trackX, L.listTop, trackW, L.listH, tocolor(74, 23, 34, math.floor(alpha * 0.8)))
			local thumbH = math.max(S(24), math.floor(L.listH * maxVisible / #data))
			local maxStart = #data - maxVisible + 1
			local thumbY = L.listTop + math.floor((L.listH - thumbH) * (scrollIndex - 1) / math.max(1, maxStart - 1))
			dxDrawRectangle(trackX, thumbY, trackW, thumbH, tocolor(239, 28, 49, alpha))
		end
	end

	dxDrawText("Rueda del ratón: desplazar  ·  F9 o Esc: cerrar", L.px, L.footY, L.px + L.pw, L.footY + S(24), white(alpha, 120), 1, fonts.small, "center", "center")
end

bindKey("F9", "down", function()
	if not panelActive then
		loadAssets()
		panelActive = true
		animOpen = true
		requestTab(TABS[1])
		if not isCursorShowing() then
			showCursor(true)
		end
		animStartTick = getTickCount()
		ensureRender()
	else
		closePanel()
	end
end)

bindKey("escape", "down", closePanel)

-- true = el servidor puede triggerClientEvent hacia el cliente (obligatorio en MTA).
addEvent("f9t:rankingPersonas", true)
addEventHandler("f9t:rankingPersonas", resourceRoot, function(data)
	rankingData = data or {}
	loading.personas = false
	scrollIndex = 1
end)

addEvent("f9t:rankingOrg", true)
addEventHandler("f9t:rankingOrg", resourceRoot, function(data)
	orgData = data or {}
	loading.org = false
	scrollIndex = 1
end)

bindKey("mouse_wheel_up", "down", function()
	if panelActive and animOpen then
		scrollIndex = math.max(scrollIndex - 1, 1)
	end
end)

bindKey("mouse_wheel_down", "down", function()
	if panelActive and animOpen then
		scrollIndex = math.min(scrollIndex + 1, math.max(1, #currentData() - maxVisible + 1))
	end
end)

addEventHandler("onClientClick", root, function(btn, state)
	if btn ~= "left" or state ~= "down" or not panelActive or not animOpen then
		return
	end
	local mx, my = cursorPos()
	if not mx then
		return
	end
	local L = layout(panelAnim)

	if inside(mx, my, L.closeX, L.closeY, L.closeS, L.closeS) then
		closePanel()
		return
	end

	for _, tab in ipairs(TABS) do
		if inside(mx, my, L.px + S(tab.x), L.tabY, L.tabW, L.tabH) then
			if currentTab ~= tab.id then
				requestTab(tab)
			end
		return
		end
	end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	detachRender()
	for name, tex in pairs(plates) do
		if isElement(tex) then
			destroyElement(tex)
		end
		plates[name] = nil
	end
	for kind, font in pairs(fonts) do
		if isElement(font) then
			destroyElement(font)
		end
		fonts[kind] = nil
	end
	if isCursorShowing() then
		showCursor(false)
	end
end)
