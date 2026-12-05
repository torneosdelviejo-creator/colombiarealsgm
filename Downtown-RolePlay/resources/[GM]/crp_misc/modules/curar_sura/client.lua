-- Hospital SURA — UI escala 1920x1080 (layout tipo AntiLagt) + paleta clínica SURA.
local NPC_NAME = "Enfermero Angel"
local NPC_X, NPC_Y, NPC_Z = 1163.1103515625, -1325.1953125, 15.404012680054
local DRAW_DIST = 30
local PROXIMITY_ATTACH = DRAW_DIST + 12
local MAX_CLICK_DIST = 4

local ValorCurar = 12500000
local ValorReanimar = 12500000

local resW, resH = 1920, 1080

-- Paleta alineada al logo SURA (azul institucional + cyan)
local C = {
	overlay = tocolor(5, 18, 48, 210),
	shadow = tocolor(0, 25, 70, 90),
	panel = tocolor(246, 249, 252, 253),
	header = tocolor(0, 51, 160, 255),
	headerHi = tocolor(0, 65, 190, 255),
	cyan = tocolor(0, 169, 224, 255),
	cyanSoft = tocolor(180, 230, 248, 255),
	row = tocolor(220, 232, 245, 200),
	rowHi = tocolor(200, 220, 240, 240),
	rowBorder = tocolor(0, 51, 160, 35),
	text = tocolor(18, 32, 56, 255),
	sub = tocolor(55, 75, 102, 235),
	muted = tocolor(90, 110, 138, 210),
	onHeader = tocolor(255, 255, 255, 255),
	onHeaderSub = tocolor(200, 220, 255, 230),
	barBg = tocolor(200, 218, 235, 255),
	barFill = tocolor(0, 169, 224, 255),
	btnPrimary = tocolor(0, 51, 160, 255),
	btnPrimaryHi = tocolor(0, 80, 200, 255),
	danger = tocolor(229, 57, 53, 255),
}

local npcMedico
local nameRenderAttached = false
local proximityTimer

local modalOpen = false
local serviceSel = "tratamiento"
local paySel = "efectivo"
local HIT = {}

local procedureActive = false
local procStartTick = 0
local procDuration = 0
local procTitle = ""
local procSubtitle = ""

local fontMd11, fontMd12, fontMd13, fontMd15, fontMd17
local logoTex

-- Refuerzo local: otros scripts o predicción pueden reactivar salto/movimiento durante la cama.
local PROCEDURE_CONTROLS_OFF = {
	"forwards",
	"backwards",
	"left",
	"right",
	"jump",
	"sprint",
	"fire",
	"action",
	"aim_weapon",
	"next_weapon",
	"previous_weapon",
	"enter_exit",
	"enter_passenger",
	"crouch",
	"walk",
}

local PROCEDURE_KEYS_CANCEL = {
	space = true,
	enter = true,
	num_enter = true,
	w = true,
	a = true,
	s = true,
	d = true,
	arrow_l = true,
	arrow_r = true,
	arrow_u = true,
	arrow_d = true,
	c = true,
	x = true,
	r = true,
	tab = true,
	mouse1 = true,
	mouse2 = true,
	lshift = true,
	rshift = true,
	lctrl = true,
	rctrl = true,
	F1 = true,
	F2 = true,
	F3 = true,
	F4 = true,
	F5 = true,
	F6 = true,
	F7 = true,
	b = true,
	F9 = true,
	F10 = true,
	F11 = true,
}
for i = 0, 9 do
	PROCEDURE_KEYS_CANCEL[tostring(i)] = true
end

-- Solo con HUD de procedimiento activo (evita bloquear teclas si el sync de ST:Curando llega tarde al terminar).
local function isProcedureHudActive()
	return procedureActive
end

local function reinforceBedProcedureControls()
	if not isProcedureHudActive() then
		return
	end
	for _, c in ipairs(PROCEDURE_CONTROLS_OFF) do
		pcall(toggleControl, c, false)
	end
	pcall(function()
		toggleControl("chatbox", true)
	end)
	if isElement(localPlayer) and not isPedDead(localPlayer) then
		setElementVelocity(localPlayer, 0, 0, 0)
	end
end

local function releaseBedProcedureControls()
	for _, c in ipairs(PROCEDURE_CONTROLS_OFF) do
		pcall(toggleControl, c, true)
	end
	pcall(function()
		toggleControl("chatbox", true)
	end)
end

local function swsh()
	local w, h = guiGetScreenSize()
	return w, h, w / resW, h / resH
end

local function aToR(X, Y, sX, sY)
	local w, h = guiGetScreenSize()
	return (X / resW) * w, (Y / resH) * h, (sX / resW) * w, (sY / resH) * h
end

local function redondo(x, y, rx, ry, color, radius)
	local w, h, sx, sy = swsh()
	x, y, rx, ry = x * sx, y * sy, rx * sx, ry * sy
	radius = (radius or 8) * math.min(sx, sy)
	rx = rx - radius * 2
	ry = ry - radius * 2
	x = x + radius
	y = y + radius
	if rx >= 0 and ry >= 0 then
		dxDrawRectangle(x, y, rx, ry, color)
		dxDrawRectangle(x, y - radius, rx, radius, color)
		dxDrawRectangle(x, y + ry, rx, radius, color)
		dxDrawRectangle(x - radius, y, radius, ry, color)
		dxDrawRectangle(x + rx, y, radius, ry, color)
		dxDrawCircle(x, y, radius, 180, 270, color, color, 16)
		dxDrawCircle(x + rx, y, radius, 270, 360, color, color, 16)
		dxDrawCircle(x + rx, y + ry, radius, 0, 90, color, color, 16)
		dxDrawCircle(x, y + ry, radius, 90, 180, color, color, 16)
	end
end

--- Rectángulo redondeado en **píxeles de pantalla** (interiores “app” modernos).
local function redondoPx(x, y, w, h, color, radius)
	radius = math.min(radius or 16, math.floor(w / 2) - 1, math.floor(h / 2) - 1)
	if radius < 2 then
		dxDrawRectangle(x, y, w, h, color)
		return
	end
	local r = radius
	dxDrawRectangle(x + r, y, w - 2 * r, h, color)
	dxDrawRectangle(x, y + r, r, h - 2 * r, color)
	dxDrawRectangle(x + w - r, y + r, r, h - 2 * r, color)
	dxDrawCircle(x + r, y + r, r, 180, 270, color, color, 28)
	dxDrawCircle(x + w - r, y + r, r, 270, 360, color, color, 28)
	dxDrawCircle(x + w - r, y + h - r, r, 0, 90, color, color, 28)
	dxDrawCircle(x + r, y + h - r, r, 90, 180, color, color, 28)
end

--- Logo SURA (azul sobre PNG): marco claro en cabecera oscura; marco + sombra en panel claro.
--- Debe ir **después** de `redondoPx` (ámbito léxico en Lua).
--- Devuelve posición X donde debe empezar el título al lado del marco.
local function drawSuraLogoFramed(logoX, logoY, logoW, logoH, onDarkBackground)
	if not (logoTex and isElement(logoTex)) then
		return logoX + logoW + 14
	end
	local padX = math.max(9, math.floor(logoH * 0.26))
	local padY = math.max(7, math.floor(logoH * 0.2))
	local radius = math.min(18, math.floor(logoH * 0.45 + 6))
	local bx, by = logoX - padX, logoY - padY
	local bw, bh = logoW + padX * 2, logoH + padY * 2
	if onDarkBackground then
		redondoPx(bx + 2, by + 3, bw, bh, tocolor(0, 20, 55, 85), math.min(radius + 2, 20))
		redondoPx(bx, by, bw, bh, tocolor(255, 255, 255, 254), radius)
	else
		redondoPx(bx + 1, by + 2, bw, bh, tocolor(0, 51, 160, 32), math.min(radius + 2, 18))
		redondoPx(bx, by, bw, bh, tocolor(255, 255, 255, 252), radius)
	end
	dxDrawImage(logoX, logoY, logoW, logoH, logoTex, 0, 0, 0, tocolor(255, 255, 255, 255))
	return bx + bw + 14
end

local function cursorZone(x, y, w, h)
	if not isCursorShowing() then
		return false
	end
	local cx, cy = getCursorPosition()
	if not cx then
		return false
	end
	local sw, sh = guiGetScreenSize()
	cx, cy = cx * sw, cy * sh
	return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

local function loadFonts()
	local p = "modules/curar_sura/fonts/medium.ttf"
	local function f(sz)
		if fileExists(p) then
			return dxCreateFont(p, sz, false, "cleartype") or "default"
		end
		return "default"
	end
	fontMd11 = f(11)
	fontMd12 = f(12)
	fontMd13 = f(13)
	fontMd15 = f(15)
	fontMd17 = f(17)
end

local function destroyFonts()
	for _, v in ipairs({ fontMd11, fontMd12, fontMd13, fontMd15, fontMd17 }) do
		if v and v ~= "default" and isElement(v) then
			destroyElement(v)
		end
	end
	fontMd11, fontMd12, fontMd13, fontMd15, fontMd17 = nil, nil, nil, nil, nil
end

local function fontOrBold(f)
	return (f and f ~= "default" and isElement(f)) and f or "default-bold"
end

local function fontOrDef(f)
	return (f and f ~= "default" and isElement(f)) and f or "default"
end

local NOTIFY_TITLE = "Hospital SURA"

local function suraNotifyClient(kind, text)
	pcall(function()
		if kind == "success" then
			exports["crp_notify"]:AddSuccess(localPlayer, NOTIFY_TITLE, text)
		elseif kind == "error" then
			exports["crp_notify"]:AddError(localPlayer, NOTIFY_TITLE, text)
		elseif kind == "warning" then
			exports["crp_notify"]:AddWarning(localPlayer, NOTIFY_TITLE, text)
		else
			exports["crp_notify"]:AddInfo(localPlayer, NOTIFY_TITLE, text)
		end
	end)
end

local function findNpcMedico()
	for _, ped in ipairs(getElementsByType("ped", root, true)) do
		if getElementData(ped, "name") == NPC_NAME then
			return ped
		end
	end
	return nil
end

local function patientDisplayName()
	local n = getElementData(localPlayer, "characterName")
	if type(n) == "string" and n ~= "" then
		return n
	end
	return getPlayerName(localPlayer):gsub("#%x%x%x%x%x%x", "")
end

local function currentHealth()
	if isPedDead(localPlayer) or getElementData(localPlayer, "muerto") then
		return 0
	end
	return math.floor(tonumber(getElementHealth(localPlayer)) or 0)
end

local function triageInfo(hp, dead)
	if dead then
		return "Triage crítico (sin signos vitales)",
			"Paciente inconsciente. Requiere RCP y estabilización inmediata.",
			C.danger
	end
	if hp < 15 then
		return "Triage I (Rojo)", "Atención inmediata. Riesgo vital inminente.", C.danger
	elseif hp < 35 then
		return "Triage II (Naranja)", "Atención rápida (< 30 min) por alto riesgo de deterioro.", tocolor(255, 152, 0, 255)
	elseif hp < 60 then
		return "Triage III (Amarillo)", "Requiere medidas diagnósticas/terapéuticas; espera segura.", tocolor(255, 214, 102, 255)
	elseif hp < 85 then
		return "Triage IV (Verde)", "No compromete el estado general; atención puede demorarse.", tocolor(129, 199, 132, 255)
	else
		return "Triage V (Azul)", "Sin deterioro; urgencia menor.", tocolor(100, 181, 246, 255)
	end
end

local function costoTratamientoClient(vida)
	vida = tonumber(vida) or 100
	if vida >= 100 then
		return 0
	end
	return math.max(1, math.floor(((100 - vida) / 100) * ValorCurar))
end

local function drawNpcName()
	local px, py, pz
	if npcMedico and isElement(npcMedico) then
		px, py, pz = getElementPosition(npcMedico)
	else
		px, py, pz = NPC_X, NPC_Y, NPC_Z
	end
	local cx, cy, cz = getCameraMatrix()
	if getDistanceBetweenPoints3D(px, py, pz, cx, cy, cz) >= DRAW_DIST then
		return
	end
	local sx, sy = getScreenFromWorldPosition(px, py, pz + 1.0)
	if not sx then
		return
	end
	local fb = fontOrBold(fontMd13)
	dxDrawText("#001040" .. NPC_NAME, sx - 1, sy - 1, sx + 1, sy + 1, tocolor(0, 0, 0, 160), 1.05, 1.05, fb, "center", "bottom", false, false, false, true)
		dxDrawText("#0033A0" .. NPC_NAME, sx, sy, sx, sy, tocolor(255, 255, 255, 255), 1.05, 1.05, fb, "center", "bottom", false, false, false, true)
end

local function syncNameRender()
	local px, py, pz = getElementPosition(localPlayer)
	local d = getDistanceBetweenPoints3D(px, py, pz, NPC_X, NPC_Y, NPC_Z)
	if d <= PROXIMITY_ATTACH and not nameRenderAttached then
		addEventHandler("onClientRender", root, drawNpcName)
		nameRenderAttached = true
	elseif d > PROXIMITY_ATTACH and nameRenderAttached then
		removeEventHandler("onClientRender", root, drawNpcName)
		nameRenderAttached = false
	end
end

local function closeModal()
	if not modalOpen then
		return
	end
	modalOpen = false
	HIT = {}
	showCursor(false)
	removeEventHandler("onClientRender", root, renderSuraModal)
end

function renderSuraModal()
	HIT = {}
	local sw, sh = guiGetScreenSize()
	dxDrawRectangle(0, 0, sw, sh, C.overlay)

	local dead = isPedDead(localPlayer) or getElementData(localPlayer, "muerto")
	local hp = currentHealth()
	local tTitle, tDesc, tCol = triageInfo(hp, dead)

	-- Tarjeta flotante (más redondeada, sombra suave)
	local px, py, pw, ph = aToR(500, 80, 920, 700)
	redondoPx(px + 8, py + 10, pw, ph, C.shadow, 32)
	redondoPx(px, py, pw, ph, C.panel, 28)

	local pad = 22
	local hdrH = 82
	local hx, hy, hw, hh = px + 18, py + 18, pw - 36, hdrH
	redondoPx(hx, hy, hw, hh, C.header, 22)

	-- Logo oficial SURA (marco claro para contraste sobre cabecera azul)
	local logoX = hx + 20
	local logoY = hy + (hh - 46) / 2
	local logoH = 46
	local logoW = 132
	local titleX = logoX + 18
	if logoTex and isElement(logoTex) then
		local lw, lh = dxGetMaterialSize(logoTex)
		if type(lw) == "number" and type(lh) == "number" and lh > 0 then
			logoW = math.min(200, math.floor(logoH * (lw / lh)))
		end
		titleX = drawSuraLogoFramed(logoX, logoY, logoW, logoH, true)
	end
	dxDrawText("Gestión de salud", titleX, hy + 14, hx + hw - 52, hy + 44, C.onHeader, 1.15, 1.15, fontOrBold(fontMd17), "left", "top")
	dxDrawText("Admisión y triaje digital · Hospital SURA", titleX, hy + 44, hx + hw - 52, hy + 74, C.onHeaderSub, 0.88, 0.88, fontOrDef(fontMd12), "left", "top")

	-- Cerrar (píldora)
	local bx, by, bw, bh = hx + hw - 44, hy + 21, 34, 34
	local hClose = cursorZone(bx, by, bw, bh)
	redondoPx(bx, by, bw, bh, hClose and tocolor(255, 255, 255, 35) or tocolor(255, 255, 255, 14), 17)
	dxDrawText("✕", bx, by, bx + bw, by + bh, C.onHeader, 1.05, 1.05, fontOrBold(fontMd15), "center", "center")
	HIT.close = { bx, by, bw, bh }

	local cx = px + pad
	local cw = pw - pad * 2
	local cy = hy + hh + 22

	-- Paciente + HP (tarjeta suave)
	local rh = 72
	local rx, ry, rw = cx, cy, cw
	local hPat = cursorZone(rx, ry, rw, rh)
	redondoPx(rx, ry, rw, rh, hPat and C.rowHi or C.row, 18)
	dxDrawRectangle(rx + 6, ry + 18, 4, rh - 36, C.cyan)
	dxDrawText("Paciente", rx + 22, ry + 12, rx + rw, ry + 30, C.muted, 0.82, 0.82, fontOrDef(fontMd11), "left", "top")
	dxDrawText(patientDisplayName(), rx + 22, ry + 28, rx + rw - 140, ry + 52, C.text, 1.02, 1.02, fontOrBold(fontMd15), "left", "top")
	local barX, barY, barW, barH = rx + 22, ry + 50, rw - 44 - 120, 12
	redondoPx(barX, barY, barW, barH, C.barBg, 6)
	local pct = math.max(0, math.min(1, hp / 100))
	if pct > 0 then
		redondoPx(barX, barY, math.max(8, barW * pct), barH, dead and C.danger or C.barFill, 6)
	end
	dxDrawText(tostring(hp) .. " / 100", rx + rw - 118, ry + 16, rx + rw - 14, ry + rh - 16, C.header, 1, 1, fontOrBold(fontMd13), "right", "center")
	HIT.patientRow = { rx, ry, rw, rh }
	cy = cy + rh + 14

	-- Triaje
	local th = 96
	redondoPx(cx, cy, cw, th, C.row, 18)
	dxDrawRectangle(cx + 6, cy + 14, 4, th - 28, tCol)
	dxDrawText(tTitle, cx + 22, cy + 12, cx + cw - 16, cy + 36, tCol, 1, 1, fontOrBold(fontMd13), "left", "top")
	dxDrawText(tDesc, cx + 22, cy + 36, cx + cw - 16, cy + th - 10, C.muted, 0.85, 0.85, fontOrDef(fontMd11), "left", "top", false, true)
	cy = cy + th + 14

	local wh = 58
	redondoPx(cx, cy, cw, wh, C.row, 16)
	dxDrawText(
		"Bienvenido al sistema médico SURA. Elija el servicio y el método de pago para continuar.",
		cx + 18,
		cy + 8,
		cx + cw - 18,
		cy + wh - 6,
		C.sub,
		0.84,
		0.84,
		fontOrDef(fontMd11),
		"left",
		"center",
		false,
		true
	)
	cy = cy + wh + 16

	local optH = 50
	local gap = 12
	local half = (cw - gap) / 2
	local ox = cx
	local disTrat = dead
	local disRea = not dead
	local r1x, r1y, r1w, r1h = ox, cy, half, optH
	local r2x = ox + half + gap
	local pillR = math.floor(optH / 2)

	local selT = serviceSel == "tratamiento" and not disTrat
	local selR = serviceSel == "reanimacion" and not disRea
	local h1 = cursorZone(r1x, r1y, r1w, r1h) and not disTrat
	local h2 = cursorZone(r2x, r1y, r1w, r1h) and not disRea

	local c1 = disTrat and tocolor(210, 218, 228, 120) or (selT and C.header or (h1 and C.rowHi or C.row))
	local c2 = disRea and tocolor(210, 218, 228, 120) or (selR and C.header or (h2 and C.rowHi or C.row))
	redondoPx(r1x, r1y, r1w, r1h, c1, pillR)
	redondoPx(r2x, r1y, r1w, r1h, c2, pillR)
	local t1 = disTrat and tocolor(150, 160, 175) or (selT and C.onHeader or C.text)
	local t2 = disRea and tocolor(150, 160, 175) or (selR and C.onHeader or C.text)
	dxDrawText("Tratamiento (vivo)", r1x, r1y, r1x + r1w, r1y + r1h, t1, 0.96, 0.96, fontOrBold(fontMd13), "center", "center")
	dxDrawText("Reanimación (muerto)", r2x, r1y, r2x + r1w, r1y + r1h, t2, 0.96, 0.96, fontOrBold(fontMd13), "center", "center")
	HIT.svcTrat = { r1x, r1y, r1w, r1h }
	HIT.svcRea = { r2x, r1y, r1w, r1h }

	cy = cy + optH + gap
	local p1x, p1y, p1w, p1h = ox, cy, half, optH
	local p2x = ox + half + gap
	local hc = cursorZone(p1x, p1y, p1w, p1h)
	local hd = cursorZone(p2x, p1y, p1w, p1h)
	local selCash = paySel == "efectivo"
	local selDeb = paySel == "debito"
	local pc1 = selCash and C.cyan or (hc and C.rowHi or C.row)
	local pc2 = selDeb and C.cyan or (hd and C.rowHi or C.row)
	redondoPx(p1x, p1y, p1w, p1h, pc1, pillR)
	redondoPx(p2x, p1y, p1w, p1h, pc2, pillR)
	local tc1 = selCash and C.header or C.text
	local tc2 = selDeb and C.header or C.text
	dxDrawText("Pago en efectivo", p1x, p1y, p1x + p1w, p1y + p1h, tc1, 0.94, 0.94, fontOrBold(fontMd12), "center", "center")
	dxDrawText("Débito / cuenta", p2x, p1y, p2x + p1w, p1y + p1h, tc2, 0.94, 0.94, fontOrBold(fontMd12), "center", "center")
	HIT.payCash = { p1x, p1y, p1w, p1h }
	HIT.payDeb = { p2x, p1y, p1w, p1h }

	cy = cy + optH + 14
	local costTxt
	if serviceSel == "reanimacion" then
		costTxt = "Valor estimado: $" .. tostring(ValorReanimar)
	else
		local c = costoTratamientoClient(hp)
		costTxt = hp >= 100 and "Sin costo (salud óptima)" or ("Valor estimado: $" .. tostring(c))
	end
	dxDrawText(costTxt, cx, cy, cx + cw, cy + 22, C.muted, 0.9, 0.9, fontOrDef(fontMd12), "left", "top")
	cy = cy + 28

	local fx, fy, fw, fh = cx, cy, cw, 52
	local hConf = cursorZone(fx, fy, fw, fh)
	redondoPx(fx, fy, fw, fh, hConf and C.btnPrimaryHi or C.btnPrimary, 26)
	dxDrawText("Confirmar atención", fx, fy, fx + fw, fy + fh, C.onHeader, 1.02, 1.02, fontOrBold(fontMd15), "center", "center")
	HIT.confirm = { fx, fy, fw, fh }

	dxDrawText(
		"Ministerio de Salud y Protección Social",
		px + 24,
		py + ph - 36,
		px + pw - 24,
		py + ph - 12,
		C.muted,
		0.78,
		0.78,
		fontOrDef(fontMd11),
		"center",
		"bottom"
	)
end

local function openModal()
	if procedureActive or modalOpen then
		return
	end
	modalOpen = true
	HIT = {}
	serviceSel = (isPedDead(localPlayer) or getElementData(localPlayer, "muerto")) and "reanimacion" or "tratamiento"
	paySel = "efectivo"
	showCursor(true)
	addEventHandler("onClientRender", root, renderSuraModal, false, "low-5")
end

local function renderProcedureHud()
	local sw, sh = guiGetScreenSize()
	local now = getTickCount()
	local elapsed = math.max(0, now - procStartTick)
	local pct = procDuration > 0 and math.min(1, elapsed / procDuration) or 0
	local remain = math.max(0, math.ceil((procDuration - elapsed) / 1000))

	dxDrawRectangle(0, 0, sw, sh, C.overlay)

	local cardW, cardH = sw * 0.54, 132
	local cardX = (sw - cardW) / 2
	local cardY = sh * 0.66
	redondoPx(cardX + 4, cardY + 6, cardW, cardH, C.shadow, 28)
	redondoPx(cardX, cardY, cardW, cardH, C.panel, 26)
	dxDrawRectangle(cardX + 16, cardY + 10, 4, 52, C.cyan)

	local logoSz = 40
	local lx = cardX + 28
	local ly = cardY + 16
	local lw2 = 100
	if logoTex and isElement(logoTex) then
		local lw, lh = dxGetMaterialSize(logoTex)
		if type(lw) == "number" and type(lh) == "number" and lh > 0 then
			lw2 = math.min(120, math.floor(logoSz * (lw / lh)))
		end
		lx = drawSuraLogoFramed(lx, ly, lw2, logoSz, false)
	else
		lx = lx + lw2 + 12
	end

	dxDrawText(procTitle, lx, cardY + 14, cardX + cardW - 20, cardY + 42, C.header, 1.08, 1.08, fontOrBold(fontMd15), "left", "top")
	dxDrawText(procSubtitle, lx, cardY + 40, cardX + cardW - 20, cardY + 66, C.sub, 0.88, 0.88, fontOrDef(fontMd12), "left", "top")

	local bx, by, bw, bh = cardX + 24, cardY + 78, cardW - 48, 16
	redondoPx(bx, by, bw, bh, C.barBg, 8)
	if pct > 0 then
		redondoPx(bx, by, math.max(12, bw * pct), bh, C.barFill, 8)
	end
	local glow = math.sin(now / 200) * 50 + 90
	dxDrawRectangle(bx + bw * pct - 2, by - 1, 5, bh + 2, tocolor(255, 255, 255, glow))

	dxDrawText("Quedan " .. tostring(remain) .. " s", bx, by - 28, bx + bw * 0.55, by - 2, C.cyan, 0.95, 0.95, fontOrBold(fontMd12), "left", "bottom")
	dxDrawText(string.format("%d %%", math.floor(pct * 100)), bx + bw * 0.45, by - 28, bx + bw, by - 2, C.muted, 0.88, 0.88, fontOrDef(fontMd11), "right", "bottom")
end

local function openProcedureHud(mode, durationMs)
	closeModal()
	procedureActive = true
	procStartTick = getTickCount()
	procDuration = math.max(1, tonumber(durationMs) or 20000)
	if mode == "reanimacion" then
		procTitle = "Reanimación en curso"
		procSubtitle = "Mantén la calma. El personal SURA está estabilizándote."
	else
		procTitle = "Tratamiento en curso"
		procSubtitle = "No te levantes; estás recibiendo atención en sala."
	end
	addEventHandler("onClientRender", root, renderProcedureHud, false, "low-4")
	addEventHandler("onClientPreRender", root, reinforceBedProcedureControls, false, "low-5")
	reinforceBedProcedureControls()
	setPedAnimation(localPlayer, "crack", "crckdeth2", procDuration, true, false, false, false)
end

local function stopProcedureHud()
	if not procedureActive then
		return
	end
	procedureActive = false
	removeEventHandler("onClientRender", root, renderProcedureHud)
	removeEventHandler("onClientPreRender", root, reinforceBedProcedureControls)
	setPedAnimation(localPlayer, false)
	releaseBedProcedureControls()
end

addEvent("suraMed:procedureStart", true)
addEventHandler("suraMed:procedureStart", resourceRoot, function(data)
	if type(data) ~= "table" then
		return
	end
	local d = tonumber(data.duration) or 20000
	local mode = data.mode == "reanimacion" and "reanimacion" or "tratamiento"
	openProcedureHud(mode, d)
end)

addEvent("suraMed:procedureEnd", true)
addEventHandler("suraMed:procedureEnd", resourceRoot, function()
	stopProcedureHud()
end)

addEvent("suraMed:npcLocalAnim", true)
addEventHandler("suraMed:npcLocalAnim", resourceRoot, function(block)
	local ped = findNpcMedico()
	if not ped or not isElement(ped) then
		return
	end
	if type(block) == "table" and block.dur then
		setPedAnimation(ped, "medic", "cpr", block.dur, true, false, false, false)
	else
		setPedAnimation(ped, false)
	end
end)

local function hitBox(z)
	return z and cursorZone(z[1], z[2], z[3], z[4])
end

addEventHandler("onClientClick", root, function(button, state, _, _, _, _, _, clickedElement)
	if button ~= "left" or state ~= "down" then
		return
	end
	if procedureActive then
		return
	end

	if modalOpen then
		if hitBox(HIT.close) then
			closeModal()
			return
		end
		if hitBox(HIT.svcTrat) then
			local dead = isPedDead(localPlayer) or getElementData(localPlayer, "muerto")
			if not dead then
				serviceSel = "tratamiento"
			end
		end
		if hitBox(HIT.svcRea) then
			local dead = isPedDead(localPlayer) or getElementData(localPlayer, "muerto")
			if dead then
				serviceSel = "reanimacion"
			end
		end
		if hitBox(HIT.payCash) then
			paySel = "efectivo"
		end
		if hitBox(HIT.payDeb) then
			paySel = "debito"
		end
		if hitBox(HIT.confirm) then
			local dead = isPedDead(localPlayer) or getElementData(localPlayer, "muerto")
			local hp = currentHealth()
			if serviceSel == "tratamiento" and dead then
				suraNotifyClient("error", "Debes elegir reanimación si estás inconsciente.")
				return
			end
			if serviceSel == "reanimacion" and not dead then
				suraNotifyClient("error", "La reanimación solo aplica si estás inconsciente.")
				return
			end
			if serviceSel == "tratamiento" and hp >= 100 then
				suraNotifyClient("warning", "No necesitas tratamiento.")
				return
			end
			triggerServerEvent("suraMed:confirm", resourceRoot, serviceSel, paySel)
			closeModal()
			return
		end
		local px, py, pw, ph = aToR(500, 80, 920, 700)
		if not cursorZone(px, py, pw, ph) then
			closeModal()
		end
		return
	end

	if not clickedElement or getElementType(clickedElement) ~= "ped" then
		return
	end
	if getElementData(clickedElement, "name") ~= NPC_NAME then
		return
	end
	local px, py, pz = getElementPosition(localPlayer)
	local ex, ey, ez = getElementPosition(clickedElement)
	if getDistanceBetweenPoints3D(px, py, pz, ex, ey, ez) > MAX_CLICK_DIST then
		return
	end
	openModal()
end, false, "low-4")

addEventHandler("onClientKey", root, function(button, press)
	if press and isProcedureHudActive() and PROCEDURE_KEYS_CANCEL[button] then
		cancelEvent()
	end
	if press and button == "escape" and modalOpen and not procedureActive then
		closeModal()
	end
end)

addCommandHandler("tratamiento", function()
	local px, py, pz = getElementPosition(localPlayer)
	if getDistanceBetweenPoints3D(px, py, pz, NPC_X, NPC_Y, NPC_Z) <= MAX_CLICK_DIST then
		openModal()
	else
		suraNotifyClient("warning", "Debes estar frente al enfermero del hospital.")
	end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	npcMedico = findNpcMedico()
	if isTimer(proximityTimer) then
		killTimer(proximityTimer)
	end
	if fileExists("modules/curar_sura/Seguros_SURA.png") then
		if logoTex and isElement(logoTex) then
			destroyElement(logoTex)
		end
		logoTex = dxCreateTexture("modules/curar_sura/Seguros_SURA.png", "argb", true, "clamp")
	end
	loadFonts()
	syncNameRender()
	proximityTimer = setTimer(syncNameRender, 350, 0)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	closeModal()
	stopProcedureHud()
	releaseBedProcedureControls()
	if nameRenderAttached then
		removeEventHandler("onClientRender", root, drawNpcName)
		nameRenderAttached = false
	end
	if isTimer(proximityTimer) then
		killTimer(proximityTimer)
		proximityTimer = nil
	end
	destroyFonts()
	if logoTex and isElement(logoTex) then
		destroyElement(logoTex)
		logoTex = nil
	end
end)

addEventHandler("onClientElementStreamIn", root, function()
	if getElementType(source) == "ped" and getElementData(source, "name") == NPC_NAME then
		npcMedico = source
	end
end)

addEventHandler("onClientElementStreamOut", root, function()
	if source == npcMedico then
		npcMedico = nil
	end
end)
