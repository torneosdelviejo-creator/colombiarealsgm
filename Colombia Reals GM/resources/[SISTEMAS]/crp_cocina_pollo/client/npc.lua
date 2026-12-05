local CFG = CocinaPollo
local sx, sy = guiGetScreenSize()
local sc = math.min(sx / 1920, sy / 1080)
local panelOn = false
local fontTitle, fontBody
local nearNpc = false
local roundCache = {}

local function fs(n)
	return math.max(8, math.floor(n * sc + 0.5))
end

local function fonts()
	if not isElement(fontTitle) then
		fontTitle = dxCreateFont("assets/font/sfprodisplay-bold.ttf", fs(16)) or "default-bold"
	end
	if not isElement(fontBody) then
		fontBody = dxCreateFont("assets/font/sfprodisplay-bold.ttf", fs(12)) or "default-bold"
	end
end

local function roundedRect(x, y, w, h, radius, color)
	local wf = math.max(1, math.floor(w + 0.5))
	local hf = math.max(1, math.floor(h + 0.5))
	local rx = math.min(radius or 12, wf / 2, hf / 2)
	local key = wf .. ":" .. hf .. ":" .. string.format("%.2f", rx)
	local tex = roundCache[key]
	if (not tex or not isElement(tex)) and type(svgCreate) == "function" then
		local markup = string.format(
			'<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d"><rect width="%d" height="%d" rx="%s" fill="#FFFFFF"/></svg>',
			wf, hf, wf, hf, rx
		)
		tex = svgCreate(wf, hf, markup)
		roundCache[key] = tex
	end
	if tex and isElement(tex) then
		dxDrawImage(x, y, w, h, tex, 0, 0, 0, color, true)
	else
		dxDrawRectangle(x, y, w, h, color, true)
	end
end

local function panelBox()
	local w, h = 360 * sc, 176 * sc
	local x, y = (sx - w) / 2, (sy - h) / 2
	return x, y, w, h
end

local function drawPanel()
	if not panelOn then
		return
	end
	fonts()
	local x, y, w, h = panelBox()
	local r = 16 * sc
	roundedRect(x - 3, y - 3, w + 6, h + 6, r + 2, tocolor(0, 0, 0, 90))
	roundedRect(x, y, w, h, r, tocolor(12, 14, 18, 235))
	roundedRect(x + 16 * sc, y, w - 32 * sc, 3 * sc, 2 * sc, tocolor(245, 158, 11, 255))
	if jobActive then
		dxDrawText("Cocina de pollo", x + 20 * sc, y + 16 * sc, x + w - 16 * sc, y + 44 * sc, tocolor(255, 255, 255, 255), 1, fontTitle, "left", "center", false, false, true)
		dxDrawText("Ya estás en un turno.", x + 20 * sc, y + 44 * sc, x + w - 16 * sc, y + 70 * sc, tocolor(200, 200, 205, 240), 1, fontBody, "left", "center", false, false, true)
		local bh = 46 * sc
		local yb = y + h - bh - 18 * sc
		roundedRect(x + 18 * sc, yb, w - 36 * sc, bh, 12 * sc, tocolor(200, 50, 50, 235))
		dxDrawText("Renunciar", x + 18 * sc, yb, x + w - 18 * sc, yb + bh, tocolor(255, 255, 255, 255), 1, fontTitle, "center", "center", false, false, true)
		return
	end
	dxDrawText("Frisby Company", x + 20 * sc, y + 16 * sc, x + w - 16 * sc, y + 44 * sc, tocolor(255, 255, 255, 255), 1, fontTitle, "left", "center", false, false, true)
	dxDrawText("¿Cómo quieres trabajar?", x + 20 * sc, y + 44 * sc, x + w - 16 * sc, y + 70 * sc, tocolor(200, 200, 205, 240), 1, fontBody, "left", "center", false, false, true)
	local bw, bh = (w - 52 * sc) / 2, 46 * sc
	local yb = y + h - bh - 18 * sc
	roundedRect(x + 18 * sc, yb, bw, bh, 12 * sc, tocolor(245, 158, 11, 235))
	dxDrawText("Solo", x + 18 * sc, yb, x + 18 * sc + bw, yb + bh, tocolor(20, 20, 22, 255), 1, fontTitle, "center", "center", false, false, true)
	roundedRect(x + 34 * sc + bw, yb, bw, bh, 12 * sc, tocolor(40, 44, 52, 235))
	dxDrawText("En pareja", x + 34 * sc + bw, yb, x + 34 * sc + bw * 2, yb + bh, tocolor(255, 255, 255, 255), 1, fontTitle, "center", "center", false, false, true)
end

local npcUiOn = false
local areaCol = nil
local nearTimer = nil
local AREA_R = 40

local function drawNpcUi()
	if panelOn then
		drawPanel()
		return
	end
	if not nearNpc or editorOn then
		return
	end
	local wx, wy = getScreenFromWorldPosition(CFG.npc.x, CFG.npc.y, CFG.npc.z + 1.05, 0.12)
	if wx then
		local txt = jobActive and "Click · menú" or "Click · trabajo"
		dxDrawText(txt, wx - 80, wy - 12, wx + 80, wy + 12, tocolor(255, 255, 255, 230), 1, "default-bold", "center", "center")
	end
end

local function setNpcUi(on)
	on = on == true
	if on == npcUiOn then
		return
	end
	npcUiOn = on
	if on then
		addEventHandler("onClientRender", root, drawNpcUi, false, "low")
	else
		removeEventHandler("onClientRender", root, drawNpcUi)
	end
end

local function refreshNpcUi()
	setNpcUi(panelOn or (nearNpc and not editorOn))
end

local function setPanel(on)
	panelOn = on == true
	showCursor(panelOn)
	refreshNpcUi()
end

local function tickNear()
	if not CFG.npc then
		nearNpc = false
		refreshNpcUi()
		return
	end
	local x, y, z = getElementPosition(localPlayer)
	nearNpc = getDistanceBetweenPoints3D(x, y, z, CFG.npc.x, CFG.npc.y, CFG.npc.z) <= (CFG.rangeNpc or 3)
	if panelOn and not nearNpc then
		setPanel(false)
	else
		refreshNpcUi()
	end
end

local function stopNearWatch()
	if isTimer(nearTimer) then
		killTimer(nearTimer)
	end
	nearTimer = nil
	nearNpc = false
	if panelOn then
		setPanel(false)
	else
		refreshNpcUi()
	end
end

local function startNearWatch()
	if not isTimer(nearTimer) then
		nearTimer = setTimer(tickNear, 400, 0)
	end
	tickNear()
end

local function onAreaHit(el)
	if el ~= localPlayer then
		return
	end
	startNearWatch()
end

local function onAreaLeave(el)
	if el ~= localPlayer then
		return
	end
	stopNearWatch()
end

function CocinaPollo_refreshNpcArea()
	if isElement(areaCol) then
		destroyElement(areaCol)
	end
	areaCol = nil
	if not CFG.npc then
		stopNearWatch()
		return
	end
	areaCol = createColSphere(CFG.npc.x, CFG.npc.y, CFG.npc.z, AREA_R)
	if not areaCol then
		stopNearWatch()
		return
	end
	addEventHandler("onClientColShapeHit", areaCol, onAreaHit, false)
	addEventHandler("onClientColShapeLeave", areaCol, onAreaLeave, false)
	if isElementWithinColShape(localPlayer, areaCol) then
		startNearWatch()
	else
		stopNearWatch()
	end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
	CocinaPollo_refreshNpcArea()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	stopNearWatch()
	setNpcUi(false)
	if isElement(areaCol) then
		destroyElement(areaCol)
	end
	areaCol = nil
end)

addEventHandler("onClientClick", root, function(btn, state, cx, cy, _, _, _, el)
	if btn ~= "left" or state ~= "down" then
		return
	end
	if panelOn then
		local x, y, w, h = panelBox()
		local bh = 46 * sc
		local yb = y + h - bh - 18 * sc
		if jobActive then
			if cy >= yb and cy <= yb + bh and cx >= x + 18 * sc and cx <= x + w - 18 * sc then
				setPanel(false)
				triggerServerEvent("crp_cocina_pollo:cancel", resourceRoot)
				return
			end
			if cx < x or cy < y or cx > x + w or cy > y + h then
				setPanel(false)
			end
			return
		end
		local bw = (w - 52 * sc) / 2
		if cy >= yb and cy <= yb + bh then
			if cx >= x + 18 * sc and cx <= x + 18 * sc + bw then
				setPanel(false)
				triggerServerEvent("crp_cocina_pollo:chooseMode", resourceRoot, "solo")
				return
			end
			if cx >= x + 34 * sc + bw and cx <= x + 34 * sc + bw * 2 then
				setPanel(false)
				triggerServerEvent("crp_cocina_pollo:chooseMode", resourceRoot, "duo")
				return
			end
		end
		if cx < x or cy < y or cx > x + w or cy > y + h then
			setPanel(false)
		end
		return
	end
	if editorOn then
		return
	end
	if jobStep == "chop" then
		return
	end
	if not nearNpc then
		return
	end
	local hitNpc = isElement(el) and getElementData(el, "crp_cocina_pollo:kind") == "npc"
	if not hitNpc then
		local wx, wy, wz = getWorldFromScreenPosition(cx, cy, 14)
		if wx then
			local camX, camY, camZ = getCameraMatrix()
			local _, _, _, _, hitEl = processLineOfSight(camX, camY, camZ, wx, wy, wz, true, false, true, true, false, false, false, false, localPlayer)
			hitNpc = isElement(hitEl) and getElementData(hitEl, "crp_cocina_pollo:kind") == "npc"
		end
	end
	if hitNpc then
		if jobActive then
			setPanel(true)
			return
		end
		triggerServerEvent("crp_cocina_pollo:requestPanel", resourceRoot)
	end
end)

addEvent("crp_cocina_pollo:openPanel", true)
addEventHandler("crp_cocina_pollo:openPanel", resourceRoot, function(ok)
	if ok then
		setPanel(true)
	end
end)
