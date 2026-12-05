--[[
	Panel /areas fiable: diseño redondeado + fuentes + color + recompensas.
]]

local sw, sh = guiGetScreenSize()
local scale = math.max(0.65, sh / 1080)
local floor = math.floor
local ceil = math.ceil
local min, max = math.min, math.max

local fontTitle = dxCreateFont((ConqRoot or "").."files/fonts/Roboto-Bold.ttf", ceil(scale * 16), false, "cleartype_natural") or "default-bold"
local fontBody = dxCreateFont((ConqRoot or "").."files/fonts/Roboto-Regular.ttf", ceil(scale * 13), false, "cleartype_natural") or "default"
local fontSmall = dxCreateFont((ConqRoot or "").."files/fonts/Roboto-Medium.ttf", ceil(scale * 12), false, "cleartype_natural") or "default"

local open = false
local areas = {}
local rewards = false
local hits = {}
local selected = false
local rgb = { r = 255, g = 255, b = 255 }
local dragging = false -- "r"|"g"|"b"

local function msg(t)
	outputChatBox("#FFD700[Areas] #FFFFFF" .. tostring(t), 255, 255, 255, true)
end

local function rr(x, y, w, h, color, radius, outline)
	radius = radius or floor(scale * 12)
	if type(dxDrawRoundedRectangle) == "function" then
		local c = { bitExtract(color, 16, 8), bitExtract(color, 8, 8), bitExtract(color, 0, 8), bitExtract(color, 24, 8) }
		-- tocolor unpack is awkward; draw with table form if possible
		dxDrawRoundedRectangle(x, y, w, h, {
			bitExtract(color, 16, 8),
			bitExtract(color, 8, 8),
			bitExtract(color, 0, 8),
			bitExtract(color, 24, 8),
		}, { radius, radius, radius, radius }, outline == true)
		return
	end
	dxDrawRectangle(x, y, w, h, color)
end

-- Simpler rounded helper using rectangles + circles if available
local function drawRoundRect(x, y, w, h, color, radius)
	radius = radius or floor(scale * 12)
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
	if dxDrawCircle then
		dxDrawCircle(x + radius, y + radius, radius, 180, 270, color, color, 16)
		dxDrawCircle(x + w - radius, y + radius, radius, 270, 360, color, color, 16)
		dxDrawCircle(x + w - radius, y + h - radius, radius, 0, 90, color, color, 16)
		dxDrawCircle(x + radius, y + h - radius, radius, 90, 180, color, color, 16)
	else
		dxDrawRectangle(x, y, radius, radius, color)
		dxDrawRectangle(x + w - radius, y, radius, radius, color)
		dxDrawRectangle(x, y + h - radius, radius, radius, color)
		dxDrawRectangle(x + w - radius, y + h - radius, radius, radius, color)
	end
end

local function drawRoundOutline(x, y, w, h, color, radius)
	radius = radius or floor(scale * 12)
	if type(dxDrawRoundedRectangle) == "function" then
		local a = bitExtract(color, 24, 8)
		local r = bitExtract(color, 16, 8)
		local g = bitExtract(color, 8, 8)
		local b = bitExtract(color, 0, 8)
		dxDrawRoundedRectangle(x, y, w, h, { r, g, b, a }, { radius, radius, radius, radius }, true)
		return
	end
	dxDrawRectangle(x, y, w, 1, color)
	dxDrawRectangle(x, y + h - 1, w, 1, color)
	dxDrawRectangle(x, y, 1, h, color)
	dxDrawRectangle(x + w - 1, y, 1, h, color)
end

local function closeAll()
	open = false
	selected = false
	dragging = false
	showCursor(false)
	removeEventHandler("onClientRender", root, drawUI)
	if type(ToggleUI) == "function" then
		pcall(ToggleUI, false)
	end
end

local function openPanel(list)
	-- Preferir diseño original si funciona
	if type(ToggleUI) == "function" then
		local ok = pcall(function()
			ToggleUI(true)
			if type(ConquistasLoadAreas) == "function" then
				ConquistasLoadAreas(list)
			end
		end)
		if ok and type(isConquistasAreasPanelOpen) == "function" and isConquistasAreasPanelOpen() then
			open = false -- original activo
			msg("Panel original abierto. Areas: " .. tostring(#list))
			return
		end
	end
	areas = list
	selected = false
	open = true
	showCursor(true)
	removeEventHandler("onClientRender", root, drawUI)
	addEventHandler("onClientRender", root, drawUI, true, "low-10")
	msg("Panel abierto. Areas: " .. tostring(#list))
end

local function panelGeom()
	local w = floor(scale * 780)
	local h = floor(scale * 500)
	local x = (sw - w) / 2
	local y = (sh - h) / 2
	return x, y, w, h
end

local function drawSlider(label, value, x, y, w, key)
	local h = floor(scale * 36)
	dxDrawText(label .. ": " .. tostring(value), x, y, x + w, y + floor(scale * 18), tocolor(220, 220, 230, 230), 1, fontSmall, "left", "center")
	local barY = y + floor(scale * 20)
	local barH = floor(scale * 10)
	drawRoundRect(x, barY, w, barH, tocolor(50, 52, 58, 220), 4)
	local pct = value / 255
	drawRoundRect(x, barY, w * pct, barH, tocolor(rgb.r, rgb.g, rgb.b, 230), 4)
	local knobX = x + w * pct - 6
	drawRoundRect(knobX, barY - 3, 12, barH + 6, tocolor(255, 255, 255, 240), 3)
	hits[#hits + 1] = { x = x, y = barY - 6, w = w, h = barH + 12, action = "slider", key = key }
end

local function drawUI()
	if not open then
		return
	end
	hits = {}
	local x, y, w, h = panelGeom()
	local pad = floor(scale * 16)
	local radius = floor(scale * 18)

	dxDrawRectangle(0, 0, sw, sh, tocolor(0, 0, 0, 140))
	drawRoundRect(x, y, w, h, tocolor(25, 25, 25, 230), radius)
	drawRoundOutline(x, y, w, h, tocolor(255, 255, 255, 40), radius)

	dxDrawText("Panel de Areas", x, y + pad, x + w, y + pad + floor(scale * 28), tocolor(255, 255, 255, 220), 1, fontTitle, "center", "center")
	dxDrawRectangle(x + pad * 2, y + pad + floor(scale * 34), w - pad * 4, 1, tocolor(255, 255, 255, 40))

	-- close
	local cx, cy, cw = x + w - pad - floor(scale * 28), y + pad, floor(scale * 28)
	drawRoundRect(cx, cy, cw, cw, tocolor(255, 255, 255, 30), 6)
	dxDrawText("X", cx, cy, cx + cw, cy + cw, tocolor(255, 120, 120, 240), 1, fontTitle, "center", "center")
	hits[#hits + 1] = { x = cx, y = cy, w = cw, h = cw, action = "close" }

	local midY = y + pad + floor(scale * 48)
	local midH = h - pad * 2 - floor(scale * 60)
	local leftW = floor((w - pad * 3) / 2)
	local rightX = x + pad * 2 + leftW
	local rightW = leftW

	-- left list
	drawRoundOutline(x + pad, midY, leftW, midH, tocolor(255, 255, 255, 35), 10)
	dxDrawText("Zonas conquistadas", x + pad + 10, midY + 8, x + pad + leftW - 10, midY + 30, tocolor(180, 185, 195, 230), 1, fontSmall, "left", "center")
	local yy = midY + 36
	if #areas == 0 then
		dxDrawText("Sin areas todavia.", x + pad + 12, yy, x + pad + leftW - 12, yy + 24, tocolor(160, 160, 170, 220), 1, fontBody, "left", "center")
	else
		for _, a in ipairs(areas) do
			local c = a.color or { 200, 200, 200 }
			local selectedRow = selected and selected.id == a.id
			drawRoundRect(x + pad + 8, yy, leftW - 16, floor(scale * 44), tocolor(255, 255, 255, selectedRow and 55 or 28), 8)
			dxDrawRectangle(x + pad + 8, yy, 5, floor(scale * 44), tocolor(c[1] or 255, c[2] or 255, c[3] or 255, 255))
			dxDrawText("#" .. tostring(a.id), x + pad + 20, yy + 4, x + pad + leftW - 16, yy + 22, tocolor(255, 255, 255, 230), 1, fontBody, "left", "center")
			dxDrawText(tostring(a.faction_name or ""), x + pad + 20, yy + 22, x + pad + leftW - 16, yy + 40, tocolor(180, 180, 190, 220), 1, fontSmall, "left", "center")
			hits[#hits + 1] = { x = x + pad + 8, y = yy, w = leftW - 16, h = floor(scale * 44), action = "select", area = a }
			yy = yy + floor(scale * 50)
			if yy > midY + midH - 50 then break end
		end
	end

	-- right side
	drawRoundOutline(rightX, midY, rightW, midH, tocolor(255, 255, 255, 35), 10)
	if selected then
		dxDrawText("Color del Area (RGB)", rightX + 12, midY + 10, rightX + rightW - 12, midY + 34, tocolor(255, 200, 70, 240), 1, fontTitle, "left", "center")
		dxDrawText("ID #" .. tostring(selected.id), rightX + 12, midY + 34, rightX + rightW - 12, midY + 54, tocolor(200, 200, 210, 220), 1, fontSmall, "left", "center")
		local sx = rightX + 16
		local swid = rightW - 32
		drawSlider("R", rgb.r, sx, midY + 70, swid, "r")
		drawSlider("G", rgb.g, sx, midY + 120, swid, "g")
		drawSlider("B", rgb.b, sx, midY + 170, swid, "b")
		drawRoundRect(sx, midY + 230, swid, floor(scale * 40), tocolor(rgb.r, rgb.g, rgb.b, 230), 8)
		local btnY = midY + midH - floor(scale * 50)
		drawRoundRect(sx, btnY, swid, floor(scale * 36), tocolor(255, 255, 255, 40), 8)
		dxDrawText("Confirmar color", sx, btnY, sx + swid, btnY + floor(scale * 36), tocolor(255, 255, 255, 230), 1, fontBody, "center", "center")
		hits[#hits + 1] = { x = sx, y = btnY, w = swid, h = floor(scale * 36), action = "confirm_color" }
	else
		-- rewards
		dxDrawText("RECOMPENSAS", rightX + 12, midY + 10, rightX + rightW - 12, midY + 34, tocolor(255, 200, 70, 240), 1, fontTitle, "left", "center")
		local ry = midY + 40
		if type(rewards) == "table" and rewards.milestones then
			dxDrawText((rewards.factionName or "Fac") .. " · " .. tostring(rewards.zones or 0) .. " zonas", rightX + 12, ry, rightX + rightW - 12, ry + 20, tocolor(200, 200, 210, 220), 1, fontSmall, "left", "center")
			ry = ry + 28
			for _, m in ipairs(rewards.milestones) do
				local label = m.claimed and "RECLAMADO" or (m.canClaim and "RECLAMAR" or ("FALTAN " .. tostring(m.milestone - (rewards.zones or 0))))
				drawRoundRect(rightX + 10, ry, rightW - 20, floor(scale * 56), tocolor(255, 255, 255, 28), 8)
				dxDrawText(m.milestone .. " zonas", rightX + 18, ry + 6, rightX + rightW - 30, ry + 24, tocolor(255, 255, 255, 230), 1, fontBody, "left", "center")
				dxDrawText(tostring(m.reward or ""), rightX + 18, ry + 26, rightX + rightW - 130, ry + 46, tocolor(180, 185, 195, 220), 1, fontSmall, "left", "center")
				local bx = rightX + rightW - 120
				local by = ry + 14
				drawRoundRect(bx, by, 100, 28, m.canClaim and tocolor(220, 150, 40, 230) or tocolor(70, 72, 80, 200), 6)
				dxDrawText(label, bx, by, bx + 100, by + 28, tocolor(255, 255, 255, 240), 1, fontSmall, "center", "center")
				if m.canClaim then
					hits[#hits + 1] = { x = bx, y = by, w = 100, h = 28, action = "claim", milestone = m.milestone }
				end
				ry = ry + floor(scale * 64)
			end
		else
			dxDrawText("Selecciona un area para editar color,\no espera recompensas...", rightX + 12, ry, rightX + rightW - 12, ry + 50, tocolor(170, 170, 180, 220), 1, fontBody, "left", "top")
		end
		dxDrawText("Click un area a la izquierda para editar color", rightX + 12, midY + midH - 28, rightX + rightW - 12, midY + midH - 8, tocolor(150, 155, 165, 200), 1, fontSmall, "center", "center")
	end
end

local function setSliderFromCursor(key, cx, hit)
	local pct = (cx - hit.x) / hit.w
	pct = max(0, min(1, pct))
	rgb[key] = floor(pct * 255 + 0.5)
end

addEventHandler("onClientClick", root, function(btn, state, cx, cy)
	if not open then
		return
	end
	if btn ~= "left" then
		return
	end
	if state == "up" then
		dragging = false
		return
	end
	for i = #hits, 1, -1 do
		local h = hits[i]
		if cx >= h.x and cx <= h.x + h.w and cy >= h.y and cy <= h.y + h.h then
			if h.action == "close" then
				closeAll()
				msg("Panel cerrado.")
			elseif h.action == "select" then
				selected = h.area
				local c = selected.color or { 255, 255, 255 }
				rgb.r = tonumber(c[1]) or 255
				rgb.g = tonumber(c[2]) or 255
				rgb.b = tonumber(c[3]) or 255
			elseif h.action == "slider" then
				dragging = h.key
				setSliderFromCursor(h.key, cx, h)
			elseif h.action == "confirm_color" and selected then
				triggerServerEvent("crp_conquistas->onUpdateAreaColor", resourceRoot, selected.id, { rgb.r, rgb.g, rgb.b })
				selected.color = { rgb.r, rgb.g, rgb.b }
				msg("Color enviado para area #" .. tostring(selected.id))
			elseif h.action == "claim" then
				triggerServerEvent("crp_conquistas->claimReward", resourceRoot, h.milestone)
				msg("Reclamando " .. tostring(h.milestone) .. " zonas...")
			end
			return
		end
	end
end)

addEventHandler("onClientCursorMove", root, function(_, _, cx, cy)
	if not open or not dragging then
		return
	end
	for _, h in ipairs(hits) do
		if h.action == "slider" and h.key == dragging then
			setSliderFromCursor(dragging, cx, h)
			return
		end
	end
end)

addEventHandler("crp_conquistas->onReceiveConquestedAreas", root, function(list)
	msg("Respuesta del server recibida.")
	openPanel(type(list) == "table" and list or {})
end)

addEventHandler("crp_conquistas->receiveRewards", root, function(state)
	rewards = state
end)

addEventHandler("crp_conquistas->onAreaColorUpdated", root, function(id, r, g, b)
	id = tonumber(id)
	for _, a in ipairs(areas) do
		if tonumber(a.id) == id then
			a.color = { r, g, b }
			break
		end
	end
	if selected and tonumber(selected.id) == id then
		rgb.r, rgb.g, rgb.b = r, g, b
	end
	msg("Area #" .. tostring(id) .. " color actualizado.")
end)

addCommandHandler("areas", function()
	if open or (type(isConquistasAreasPanelOpen) == "function" and isConquistasAreasPanelOpen()) then
		closeAll()
		msg("Panel cerrado.")
		return
	end
	msg("Pidiendo panel al server...")
	triggerServerEvent("crp_conquistas->requestAreasPanel", resourceRoot)
	setTimer(function()
		if not open and not (type(isConquistasAreasPanelOpen) == "function" and isConquistasAreasPanelOpen()) then
			msg("No hubo respuesta del server. Revisa restart crp_conquistas.")
		end
	end, 2000, 1)
end)
