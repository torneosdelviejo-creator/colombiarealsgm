local cfg = cfg_traspaso_vip



local BASE_W, BASE_H = 540, 620



local PADX, CONTW = 40, 460

local SVG_RAST = 2



local SY = {

	title = 22,

	sub = 50,

	subClip = 88,

	priceLbl = 102,

	input = 130,

	inH = 52,

	feeLbl = 208,

	feeRow0 = 236,

	rowH = 48,

	rowG = 16,

	sum = 424,

	btnPad = 58,

}



local BY = {

	title = 26,

	time = 58,

	timeClip = 100,

	bodyTop = 114,

	bodyBottomPad = 134,

	btnPad = 58,

}



local resName = getResourceName(getThisResource())



local svg = {

	frame = nil,

	input_bg = nil,

	btn_primary = nil,

	btn_secondary = nil,

	choice_off = nil,

	choice_on = nil,

}



local fonts = {

	reg = nil,

	med = nil,

}



local seller = {

	visible = false,

	slot = nil,

	payer = cfg.payer_modes.seller,

	priceText = "",

	focusPrice = false,

}



local buyer = {

	visible = false,

	sellerName = "",

	vehicleName = "",

	vehicleID = 0,

	vehiclePrice = 0,

	payerText = "",

	buyerNeed = 0,

	sellerFee = 0,

	transferFee = 0,

	expireTick = 0,

}



local uiHooks = false



local function fmtMoney(n)

	n = tonumber(n) or 0

	local s = tostring(math.floor(n))

	local out = ""

	while #s > 3 do

		out = "," .. s:sub(-3) .. out

		s = s:sub(1, -4)

	end

	return s .. out

end



local function loadSvgFile(rel, w, h)

	local path = ":" .. resName .. "/" .. rel

	local fh = fileOpen(path, true)

	if not fh then

		return nil

	end

	local sz = fileGetSize(fh)

	local raw = fileRead(fh, sz)

	fileClose(fh)

	if not raw or raw == "" then

		return nil

	end

	return svgCreate(w, h, raw)

end



local function destroySvgTable(t)

	for k, el in pairs(t) do

		if el and isElement(el) then

			destroyElement(el)

		end

		t[k] = nil

	end

end



local function loadAllSvg()

	destroySvgTable(svg)

	local m = SVG_RAST

	svg.frame = loadSvgFile("assets/svg/frame.svg", 540 * m, 620 * m)

	svg.input_bg = loadSvgFile("assets/svg/input_bg.svg", 460 * m, 52 * m)

	svg.btn_primary = loadSvgFile("assets/svg/btn_primary.svg", 228 * m, 50 * m)

	svg.btn_secondary = loadSvgFile("assets/svg/btn_secondary.svg", 228 * m, 50 * m)

	svg.choice_off = loadSvgFile("assets/svg/choice_off.svg", 460 * m, 46 * m)

	svg.choice_on = loadSvgFile("assets/svg/choice_on.svg", 460 * m, 46 * m)

end



local function loadFonts()

	if fonts.reg and isElement(fonts.reg) then

		destroyElement(fonts.reg)

	end

	if fonts.med and isElement(fonts.med) then

		destroyElement(fonts.med)

	end

	local r = ":" .. resName .. "/assets/fonts/Roboto-Regular.ttf"

	local m = ":" .. resName .. "/assets/fonts/Roboto-Medium.ttf"

	fonts.reg = dxCreateFont(r, 14, false, "antialiased") or "default"

	fonts.med = dxCreateFont(m, 15, false, "antialiased") or "default-bold"

end



local function closeSeller()

	seller.visible = false

	seller.slot = nil

	seller.priceText = ""

	seller.focusPrice = false

	seller.payer = cfg.payer_modes.seller

end



local function closeBuyer()

	buyer.visible = false

	buyer.expireTick = 0

end



local function updateCursor()

	if seller.visible or buyer.visible then

		showCursor(true)

	else

		showCursor(false)

	end

end



local hoverAnimTick = getTickCount()



local hoverS = { s_send = 1, s_cancel = 1, s_m1 = 1, s_m2 = 1, s_m3 = 1, b_conf = 1, b_rej = 1 }



local HOVER_BTN_MAX = 1.056

local HOVER_TAU_SEC = 0.68



local function smoothHoverStep(cur, hovered, dt)

	local target = hovered and HOVER_BTN_MAX or 1

	local k = 1 - math.exp(-dt / HOVER_TAU_SEC)

	if k > 1 then

		k = 1

	end

	return cur + (target - cur) * k

end



local function resetHoverScales()

	hoverS.s_send, hoverS.s_cancel = 1, 1

	hoverS.s_m1, hoverS.s_m2, hoverS.s_m3 = 1, 1, 1

	hoverS.b_conf, hoverS.b_rej = 1, 1

	hoverAnimTick = getTickCount()

end



local function detachHandlers()

	if not uiHooks then

		return

	end

	removeEventHandler("onClientRender", root, drawAll)

	removeEventHandler("onClientClick", root, onClientClick_all)

	removeEventHandler("onClientKey", root, onClientKey_all)

	uiHooks = false

end



local function closeAllPanels()

	closeSeller()

	closeBuyer()

	resetHoverScales()

	updateCursor()

	detachHandlers()

end



local function attachHandlers()

	if uiHooks then

		return

	end

	addEventHandler("onClientRender", root, drawAll)

	addEventHandler("onClientClick", root, onClientClick_all)

	addEventHandler("onClientKey", root, onClientKey_all)

	uiHooks = true

end



local function panelLayout()

	local sw, sh = guiGetScreenSize()

	local raw = math.min((sw * 0.91) / BASE_W, (sh * 0.91) / BASE_H, 1.12)

	local dw = math.floor(BASE_W * raw + 0.5)

	local dh = math.floor(BASE_H * raw + 0.5)

	local px = math.floor((sw - dw) / 2 + 0.5)

	local py = math.floor((sh - dh) / 2 + 0.5)

	local scale = dw / BASE_W

	return sw, sh, scale, px, py, dw, dh

end



local function snap(v)

	return math.floor(v + 0.5)

end



local function textScale(s)

	local u = s * 96

	return math.max(0.72, math.min(1.22, math.floor(u + 0.5) / 96))

end



local function drawSvgTex(tex, x, y, w, h, col)

	if not tex or not isElement(tex) then

		return

	end

	local sx, sy = snap(x), snap(y)

	local sw, sh = math.max(1, snap(w)), math.max(1, snap(h))

	dxDrawImage(sx, sy, sw, sh, tex, 0, 0, 0, col or tocolor(255, 255, 255, 255), false)

end



local function hit(mx, my, x, y, w, h)

	return mx >= x and mx <= x + w and my >= y and my <= y + h

end



local function sellerHitRegions(scale, px, py)

	local ax = px + PADX * scale

	local contentW = CONTW * scale

	local regions = {

		input = { ax, py + SY.input * scale, contentW, SY.inH * scale },

	}

	local fy = py + SY.feeRow0 * scale

	local modes = { cfg.payer_modes.seller, cfg.payer_modes.buyer, cfg.payer_modes.split }

	for i in ipairs(modes) do

		regions["mode" .. i] = { ax, fy + (i - 1) * (SY.rowH + SY.rowG) * scale, contentW, SY.rowH * scale }

	end

	local bw, bh = 228 * scale, 50 * scale

	local gap = 4 * scale

	local bx1 = px + (BASE_W * scale - (bw * 2 + gap)) / 2

	local bx2 = bx1 + bw + gap

	local byb = py + BASE_H * scale - SY.btnPad * scale

	regions.send = { bx1, byb, bw, bh }

	regions.cancel = { bx2, byb, bw, bh }

	return regions

end



local function buyerHitRegions(scale, px, py)

	local bw, bh = 228 * scale, 50 * scale

	local gap = 4 * scale

	local bx1 = px + (BASE_W * scale - (bw * 2 + gap)) / 2

	local bx2 = bx1 + bw + gap

	local byb = py + BASE_H * scale - BY.btnPad * scale

	return {

		confirm = { bx1, byb, bw, bh },

		reject = { bx2, byb, bw, bh },

	}

end



local function drawSeller(scale, px, py)

	local fz = textScale(scale)

	local ax = px + PADX * scale

	local rx2 = px + BASE_W * scale - PADX * scale

	local contentW = CONTW * scale

	local ph = BASE_H * scale



	if svg.frame and isElement(svg.frame) then

		drawSvgTex(svg.frame, px, py, BASE_W * scale, ph, tocolor(255, 255, 255, 255))

	else

		dxDrawRectangle(snap(px), snap(py), snap(BASE_W * scale), snap(ph), tocolor(24, 24, 24, 240))

	end



	dxDrawText(

		"Traspaso VIP",

		ax,

		py + SY.title * scale,

		rx2,

		py + (SY.title + 26) * scale,

		tocolor(255, 255, 255, 255),

		1.04 * fz,

		fonts.med,

		"left",

		"top",

		false,

		false,

		false

	)

	dxDrawText(

		"El copiloto confirma en el tiempo límite; si no, recuperas el documento.",

		ax,

		py + SY.sub * scale,

		rx2,

		py + SY.subClip * scale,

		tocolor(175, 175, 175, 255),

		0.88 * fz,

		fonts.reg,

		"left",

		"top",

		false,

		true,

		false

	)



	dxDrawText(

		"Precio del vehículo (se cobra al comprador en banco):",

		ax,

		py + SY.priceLbl * scale,

		rx2,

		py + (SY.priceLbl + 22) * scale,

		tocolor(210, 210, 210, 255),

		0.93 * fz,

		fonts.med,

		"left",

		"top",

		false,

		false,

		false

	)



	local ix, iy, iw, ih = ax, py + SY.input * scale, contentW, SY.inH * scale

	if svg.input_bg and isElement(svg.input_bg) then

		drawSvgTex(svg.input_bg, ix, iy, iw, ih, tocolor(255, 255, 255, 255))

	else

		dxDrawRectangle(snap(ix), snap(iy), snap(iw), snap(ih), tocolor(14, 14, 14, 240))

	end

	local border = seller.focusPrice and cfg.ui.accent or { 55, 55, 55 }

	if seller.focusPrice then

		dxDrawRectangle(snap(ix - 2 * scale), snap(iy - 2 * scale), snap(iw + 4 * scale), snap(ih + 4 * scale), tocolor(border[1], border[2], border[3], 180))

		if svg.input_bg and isElement(svg.input_bg) then

			drawSvgTex(svg.input_bg, ix, iy, iw, ih, tocolor(255, 255, 255, 255))

		else

			dxDrawRectangle(snap(ix), snap(iy), snap(iw), snap(ih), tocolor(14, 14, 14, 240))

		end

	end

	dxDrawText(

		#seller.priceText > 0 and seller.priceText or "Monto…",

		ix + 14 * scale,

		iy,

		ix + iw - 10 * scale,

		iy + ih,

		tocolor(255, 255, 255, #seller.priceText > 0 and 255 or 130),

		1.0 * fz,

		fonts.med,

		"left",

		"center",

		false,

		false,

		false

	)



	dxDrawText(

		"Arancel $" .. fmtMoney(cfg.transfer_fee) .. " — ¿quién lo paga?",

		ax,

		py + SY.feeLbl * scale,

		rx2,

		py + SY.feeRow0 * scale,

		tocolor(210, 210, 210, 255),

		0.92 * fz,

		fonts.med,

		"left",

		"top",

		false,

		true,

		false

	)



	local modes = {

		{ id = cfg.payer_modes.seller, label = "Yo (vendedor / conductor)" },

		{ id = cfg.payer_modes.buyer, label = "El comprador (copiloto)" },

		{ id = cfg.payer_modes.split, label = "Mitad y mitad" },

	}

	local rowStep = (SY.rowH + SY.rowG) * scale

	local rowH = SY.rowH * scale

	for i, m in ipairs(modes) do

		local by = py + SY.feeRow0 * scale + (i - 1) * rowStep

		local sel = seller.payer == m.id

		local img = sel and svg.choice_on or svg.choice_off

		local hs = hoverS["s_m" .. i] or 1

		local rw = contentW * hs

		local rh = rowH * hs

		local rx = ax + (contentW - rw) * 0.5

		local ry = by + (rowH - rh) * 0.5

		if img and isElement(img) then

			drawSvgTex(img, rx, ry, rw, rh, tocolor(255, 255, 255, 255))

		else

			dxDrawRectangle(snap(rx), snap(ry), snap(rw), snap(rh), tocolor(28, 28, 28, sel and 255 or 210))

		end

		dxDrawText(

			m.label,

			ax + 16 * scale,

			by,

			ax + contentW,

			by + rowH,

			tocolor(255, 255, 255, 255),

			0.94 * fz,

			fonts.med,

			"left",

			"center",

			false,

			false,

			false

		)

	end



	local sumY = py + SY.sum * scale

	local sf, bf = payerSplitLocal()

	local price = tonumber(seller.priceText) or 0

	local sumClipY = py + ph - (SY.btnPad + 10) * scale

	dxDrawText(

		"Banco: comprador $" .. fmtMoney(price + bf) .. " · Tu arancel $" .. fmtMoney(sf) .. " · Recibes $" .. fmtMoney(price),

		ax,

		sumY,

		rx2,

		sumClipY,

		tocolor(cfg.ui.text_secondary[1], cfg.ui.text_secondary[2], cfg.ui.text_secondary[3], 255),

		0.86 * fz,

		fonts.reg,

		"left",

		"top",

		false,

		true,

		false

	)



	local bw, bh = 228 * scale, 50 * scale

	local gap = 4 * scale

	local bx1 = px + (BASE_W * scale - (bw * 2 + gap)) / 2

	local bx2 = bx1 + bw + gap

	local byb = py + ph - SY.btnPad * scale

	local sSend, sCan = hoverS.s_send, hoverS.s_cancel

	local w1, h1 = bw * sSend, bh * sSend

	local x1 = bx1 + (bw - w1) * 0.5

	local y1 = byb + (bh - h1) * 0.5

	if svg.btn_primary and isElement(svg.btn_primary) then

		drawSvgTex(svg.btn_primary, x1, y1, w1, h1, tocolor(255, 255, 255, 255))

	else

		dxDrawRectangle(snap(x1), snap(y1), snap(w1), snap(h1), tocolor(cfg.ui.accent[1], cfg.ui.accent[2], cfg.ui.accent[3], 230))

	end

	dxDrawText("Enviar solicitud", bx1, byb, bx1 + bw, byb + bh, tocolor(255, 255, 255, 255), 0.94 * fz, fonts.med, "center", "center")



	local w2, h2 = bw * sCan, bh * sCan

	local x2 = bx2 + (bw - w2) * 0.5

	local y2 = byb + (bh - h2) * 0.5

	if svg.btn_secondary and isElement(svg.btn_secondary) then

		drawSvgTex(svg.btn_secondary, x2, y2, w2, h2, tocolor(255, 255, 255, 255))

	else

		dxDrawRectangle(snap(x2), snap(y2), snap(w2), snap(h2), tocolor(48, 48, 48, 230))

	end

	dxDrawText("Cancelar", bx2, byb, bx2 + bw, byb + bh, tocolor(255, 255, 255, 255), 0.94 * fz, fonts.med, "center", "center")

end



function payerSplitLocal()

	if seller.payer == cfg.payer_modes.seller then

		return cfg.transfer_fee, 0

	elseif seller.payer == cfg.payer_modes.buyer then

		return 0, cfg.transfer_fee

	else

		local h = math.floor(cfg.transfer_fee / 2)

		return h, cfg.transfer_fee - h

	end

end



local function drawBuyer(scale, px, py)

	local fz = textScale(scale)

	local ax = px + PADX * scale

	local rx2 = px + BASE_W * scale - PADX * scale

	local ph = BASE_H * scale

	local remainMs = math.max(0, (buyer.expireTick or 0) - getTickCount())

	local sec = math.ceil(remainMs / 1000)



	if svg.frame and isElement(svg.frame) then

		drawSvgTex(svg.frame, px, py, BASE_W * scale, ph, tocolor(255, 255, 255, 255))

	else

		dxDrawRectangle(snap(px), snap(py), snap(BASE_W * scale), snap(ph), tocolor(24, 24, 24, 245))

	end



	dxDrawText(

		"Confirmar compra VIP",

		ax,

		py + BY.title * scale,

		rx2,

		py + (BY.title + 26) * scale,

		tocolor(255, 255, 255, 255),

		1.04 * fz,

		fonts.med,

		"left",

		"top",

		false,

		false,

		false

	)

	dxDrawText(

		"Quedan " .. tostring(sec) .. " s · sin confirmar o al rechazar, el documento vuelve al vendedor.",

		ax,

		py + BY.time * scale,

		rx2,

		py + BY.timeClip * scale,

		tocolor(255, 200, 120, 255),

		0.88 * fz,

		fonts.reg,

		"left",

		"top",

		false,

		true,

		false

	)



	local block =

		(buyer.sellerName or "—")

		.. " · "

		.. (buyer.vehicleName or "")

		.. " #"

		.. tostring(buyer.vehicleID or 0)

		.. "\nPrecio vehículo $"

		.. fmtMoney(buyer.vehiclePrice)

		.. " · Cargo a tu banco $"

		.. fmtMoney(buyer.buyerNeed)

		.. "\n"

		.. (buyer.payerText or "")

		.. "\nArancel trámite $"

		.. fmtMoney(buyer.transferFee)

		.. " (vendedor $"

		.. fmtMoney(buyer.sellerFee)

		.. ")"

		.. "\nConfirmar = titular y movimientos bancarios según lo anterior."



	local bodyBottom = py + ph - BY.bodyBottomPad * scale

	dxDrawText(

		block,

		ax,

		py + BY.bodyTop * scale,

		rx2,

		bodyBottom,

		tocolor(198, 198, 198, 255),

		0.87 * fz,

		fonts.reg,

		"left",

		"top",

		false,

		true,

		false

	)



	local bw, bh = 228 * scale, 50 * scale

	local gap = 4 * scale

	local bx1 = px + (BASE_W * scale - (bw * 2 + gap)) / 2

	local bx2 = bx1 + bw + gap

	local byb = py + ph - BY.btnPad * scale

	local sc1, sc2 = hoverS.b_conf, hoverS.b_rej

	local wc1, hc1 = bw * sc1, bh * sc1

	local xc1 = bx1 + (bw - wc1) * 0.5

	local yc1 = byb + (bh - hc1) * 0.5

	if svg.btn_primary and isElement(svg.btn_primary) then

		drawSvgTex(svg.btn_primary, xc1, yc1, wc1, hc1, tocolor(255, 255, 255, 255))

	else

		dxDrawRectangle(snap(xc1), snap(yc1), snap(wc1), snap(hc1), tocolor(40, 160, 90, 230))

	end

	dxDrawText("Confirmar compra", bx1, byb, bx1 + bw, byb + bh, tocolor(255, 255, 255, 255), 0.94 * fz, fonts.med, "center", "center")



	local wc2, hc2 = bw * sc2, bh * sc2

	local xc2 = bx2 + (bw - wc2) * 0.5

	local yc2 = byb + (bh - hc2) * 0.5

	if svg.btn_secondary and isElement(svg.btn_secondary) then

		drawSvgTex(svg.btn_secondary, xc2, yc2, wc2, hc2, tocolor(255, 255, 255, 255))

	else

		dxDrawRectangle(snap(xc2), snap(yc2), snap(wc2), snap(hc2), tocolor(48, 48, 48, 230))

	end

	dxDrawText("Rechazar", bx2, byb, bx2 + bw, byb + bh, tocolor(255, 255, 255, 255), 0.94 * fz, fonts.med, "center", "center")

end



function drawAll()

	if not seller.visible and not buyer.visible then

		return

	end

	local now = getTickCount()

	local dt = (now - hoverAnimTick) / 1000

	hoverAnimTick = now

	if dt <= 0 or dt > 0.22 then

		dt = 1 / 60

	end

	local sw, sh, scale, px, py, dw, dh = panelLayout()

	local mx, my = getCursorPosition()

	local mxw, myw = -1, -1

	if mx then

		mxw, myw = mx * sw, my * sh

	end

	if seller.visible then

		local r = sellerHitRegions(scale, px, py)

		hoverS.s_send = smoothHoverStep(hoverS.s_send, hit(mxw, myw, r.send[1], r.send[2], r.send[3], r.send[4]), dt)

		hoverS.s_cancel = smoothHoverStep(hoverS.s_cancel, hit(mxw, myw, r.cancel[1], r.cancel[2], r.cancel[3], r.cancel[4]), dt)

		for i = 1, 3 do

			local m = r["mode" .. i]

			local key = "s_m" .. i

			hoverS[key] = smoothHoverStep(hoverS[key], hit(mxw, myw, m[1], m[2], m[3], m[4]), dt)

		end

	elseif buyer.visible then

		local br = buyerHitRegions(scale, px, py)

		hoverS.b_conf = smoothHoverStep(hoverS.b_conf, hit(mxw, myw, br.confirm[1], br.confirm[2], br.confirm[3], br.confirm[4]), dt)

		hoverS.b_rej = smoothHoverStep(hoverS.b_rej, hit(mxw, myw, br.reject[1], br.reject[2], br.reject[3], br.reject[4]), dt)

	end

	dxDrawRectangle(0, 0, sw, sh, tocolor(0, 0, 0, 165))



	if seller.visible then

		drawSeller(scale, px, py)

	end

	if buyer.visible then

		drawBuyer(scale, px, py)

	end

end



function onClientClick_all(btn, state)

	if state ~= "down" or btn ~= "left" then

		return

	end

	local sw, sh, scale, px, py = panelLayout()

	local mx, my = getCursorPosition()

	if not mx then

		return

	end

	mx, my = mx * sw, my * sh



	if buyer.visible then

		local br = buyerHitRegions(scale, px, py)

		if hit(mx, my, br.confirm[1], br.confirm[2], br.confirm[3], br.confirm[4]) then

			triggerServerEvent("crp_traspaso_vip:buyerConfirm", resourceRoot)

			return

		end

		if hit(mx, my, br.reject[1], br.reject[2], br.reject[3], br.reject[4]) then

			triggerServerEvent("crp_traspaso_vip:buyerReject", resourceRoot)

			return

		end

		return

	end



	if not seller.visible then

		return

	end



	local r = sellerHitRegions(scale, px, py)

	if hit(mx, my, r.input[1], r.input[2], r.input[3], r.input[4]) then

		seller.focusPrice = true

		return

	end

	seller.focusPrice = false



	for i = 1, 3 do

		local m = r["mode" .. i]

		if hit(mx, my, m[1], m[2], m[3], m[4]) then

			local modes = { cfg.payer_modes.seller, cfg.payer_modes.buyer, cfg.payer_modes.split }

			seller.payer = modes[i]

			return

		end

	end



	if hit(mx, my, r.send[1], r.send[2], r.send[3], r.send[4]) then

		local price = tonumber(seller.priceText)

		if not price or price < (cfg.min_vehicle_price or 1) then

			outputChatBox("[Traspaso VIP] Indica un precio válido.", 255, 80, 80)

			return

		end

		triggerServerEvent("crp_traspaso_vip:requestTransfer", resourceRoot, seller.slot, price, seller.payer)

		return

	end



	if hit(mx, my, r.cancel[1], r.cancel[2], r.cancel[3], r.cancel[4]) then

		closeAllPanels()

	end

end



function onClientKey_all(key, down)

	if not down then

		return

	end

	if key == "escape" then

		if buyer.visible then

			triggerServerEvent("crp_traspaso_vip:buyerReject", resourceRoot)

		else

			closeAllPanels()

		end

		return

	end

	if not seller.visible or not seller.focusPrice then

		return

	end

	if key == "backspace" then

		seller.priceText = seller.priceText:sub(1, -2)

		return

	end

	local digit = tonumber(key)

	if digit and digit >= 0 and digit <= 9 then

		if #seller.priceText >= 14 then

			return

		end

		if digit == 0 and seller.priceText == "" then

			return

		end

		seller.priceText = seller.priceText .. tostring(digit)

	end

end



addEvent("crp_traspaso_vip:openPanel", true)

addEventHandler("crp_traspaso_vip:openPanel", root, function(slot)

	slot = tonumber(slot)

	if not slot then

		return

	end

	if buyer.visible then

		return

	end

	if seller.visible then

		seller.slot = slot

		return

	end

	seller.slot = slot

	seller.visible = true

	seller.priceText = ""

	seller.payer = cfg.payer_modes.seller

	seller.focusPrice = false

	resetHoverScales()

	updateCursor()

	attachHandlers()

end)



addEvent("crp_traspaso_vip:sellerRequestSent", true)

addEventHandler("crp_traspaso_vip:sellerRequestSent", root, function()

	outputChatBox("[Traspaso VIP] Solicitud enviada. Espera la confirmación del comprador.", 0, 200, 255)

	closeSeller()

	resetHoverScales()

	if not buyer.visible then

		updateCursor()

		if not seller.visible then

			detachHandlers()

		end

	end

end)



addEvent("crp_traspaso_vip:buyerPrompt", true)

addEventHandler(

	"crp_traspaso_vip:buyerPrompt",

	root,

	function(sellerName, vehicleName, vehicleID, vehiclePrice, payerText, buyerNeed, sellerFee, _dupPrice, transferFee, expireTick)

		buyer.visible = true

		resetHoverScales()

		buyer.sellerName = sellerName or ""

		buyer.vehicleName = vehicleName or ""

		buyer.vehicleID = tonumber(vehicleID) or 0

		buyer.vehiclePrice = tonumber(vehiclePrice) or 0

		buyer.payerText = payerText or ""

		buyer.buyerNeed = tonumber(buyerNeed) or 0

		buyer.sellerFee = tonumber(sellerFee) or 0

		buyer.transferFee = tonumber(transferFee) or 0

		buyer.expireTick = tonumber(expireTick) or (getTickCount() + 120000)

		updateCursor()

		attachHandlers()

		outputChatBox("[Traspaso VIP] Tienes una solicitud de compra VIP. Revisa el panel y confirma o rechaza.", 255, 220, 120)

	end

)



addEvent("crp_traspaso_vip:result", true)

addEventHandler("crp_traspaso_vip:result", root, function(ok, msg)

	if ok then

		outputChatBox(msg or "Traspaso VIP completado.", 0, 200, 120)

	else

		outputChatBox(msg or "Traspaso VIP cancelado o fallido.", 255, 80, 80)

	end

	closeAllPanels()

end)



addEventHandler("onClientResourceStart", resourceRoot, function()

	loadAllSvg()

	loadFonts()

end)



addEventHandler("onClientRestore", root, function()
	loadAllSvg()
	loadFonts()
end)



addEventHandler("onClientResourceStop", resourceRoot, function()

	closeAllPanels()

	destroySvgTable(svg)

	if fonts.reg and isElement(fonts.reg) then

		destroyElement(fonts.reg)

	end

	if fonts.med and isElement(fonts.med) then

		destroyElement(fonts.med)

	end

	fonts.reg, fonts.med = nil, nil

end)


