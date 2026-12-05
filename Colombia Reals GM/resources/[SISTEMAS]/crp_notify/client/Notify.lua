Notify = {}
Notify.__index = Notify

local function clamp(v, a, b)
	if v < a then return a end
	if v > b then return b end
	return v
end

local function easeOutCubic(t)
	return 1 - (1 - t) ^ 3
end

local function stripColorCodes(text)
	return tostring(text or ""):gsub("#%x%x%x%x%x%x", "")
end

local function lastColorCode(text)
	local last = ""
	for code in tostring(text or ""):gmatch("#%x%x%x%x%x%x") do
		last = code
	end
	return last
end

local function px(v)
	return math.floor(v + 0.5)
end

local function showTitle(text)
	text = tostring(text or "")
	if not (utf8 and utf8.upper) then
		return text
	end
	local parts = {}
	local i = 1
	while i <= #text do
		local chunk = text:sub(i, i + 6)
		if chunk:match("^#%x%x%x%x%x%x$") then
			parts[#parts + 1] = chunk
			i = i + 7
		else
			local j = i
			while j <= #text do
				if text:sub(j, j + 6):match("^#%x%x%x%x%x%x$") then
					break
				end
				j = j + 1
			end
			parts[#parts + 1] = utf8.upper(text:sub(i, j - 1))
			i = j
		end
	end
	return table.concat(parts)
end

local function lineWidth(text, font)
	return dxGetTextWidth(stripColorCodes(text), 1, font or "default")
end

local function wrapTextLines(text, maxW, font)
	text = tostring(text or "")
	if stripColorCodes(text) == "" or maxW <= 4 then
		return {}
	end

	local lines = {}
	local inherit = ""

	local function pushLine(line)
		if not line or line == "" then
			return
		end
		if inherit ~= "" and not line:find("^#%x%x%x%x%x%x") then
			line = inherit .. line
		end
		lines[#lines + 1] = line
		inherit = lastColorCode(line)
	end

	local function breakLongWord(word)
		local part = ""
		for i = 1, #word do
			local ch = word:sub(i, i)
			local test = part .. ch
			if lineWidth(test, font) <= maxW or part == "" then
				part = test
			else
				pushLine(part)
				part = ch
			end
		end
		pushLine(part)
	end

	for rawLine in (text .. "\n"):gmatch("(.-)\n") do
		local line = ""
		for word in rawLine:gmatch("%S+") do
			local test = line == "" and word or (line .. " " .. word)
			if lineWidth(test, font) <= maxW then
				line = test
			elseif line == "" then
				breakLongWord(word)
			else
				pushLine(line)
				if lineWidth(word, font) <= maxW then
					line = word
				else
					breakLongWord(word)
					line = ""
				end
			end
		end
		pushLine(line)
	end

	if #lines == 0 then
		lines[1] = text
	end

	return lines
end

local function linesHeight(lines, font, lineGap)
	local lineH = dxGetFontHeight(1, font)
	if #lines == 0 then
		return 0
	end
	return #lines * lineH + math.max(0, #lines - 1) * (lineGap or 0)
end

local ANUNCIO_LINE = { "ANUNCIO" }

local function drawLines(lines, left, top, right, bottom, color, font, lineGap, postGui, lineH, colorCoded)
	lineGap = lineGap or 1
	lineH = lineH or dxGetFontHeight(1, font)
	local y = top
	for i = 1, #lines do
		dxDrawText(
			lines[i],
			left, y, right, y + lineH + 2,
			color,
			1, font,
			"left", "top",
			false, false, postGui == true, colorCoded ~= false
		)
		y = y + lineH + lineGap
	end
end

function Notify.create(data)
	local self = setmetatable({}, Notify)
	self.type = data.type or "default"
	self.title = tostring(data.title or "")
	self.message = tostring(data.message or "")
	self.extra = data.extra or {}
	self.count = tonumber(data.count) or 1
	self.key = data.key
	self.createdAt = getTickCount()
	self.removing = false
	self.removedAt = nil
	self.targetY = 0
	self.currentY = -200
	self.slideX = 0
	self.positioned = false
	self.alpha = 0
	self.height = 0
	self.width = 0
	self:measure()
	return self
end

function Notify:measure()
	local layout = Settings.Layout
	local scale = NotifyAssets.scale or 1
	local pad = layout.padding * scale
	local icon = layout.iconSize * scale
	local gap = 6 * scale
	local counterW = layout.counterWidth * scale
	local lineGap = 1 * scale

	self.kill = self.extra and self.extra.kill and true or false
	if self.kill then
		self:measureKill(scale)
		return
	end

	self.width = NotifyManager.getMaxWidth()
	local choices = self.extra and self.extra.choices
	if type(choices) == "table" and #choices > 0 then
		self.choices = choices
		self.width = math.max(self.width, math.floor(340 * scale))
	else
		self.choices = nil
	end
	self.announce = (self.extra and self.extra.announce == true) or self.title:match("^Staff Colombia Reals %-") ~= nil
	if self.announce then
		local sw = NotifyManager.screenW or 0
		if sw <= 0 then
			sw = guiGetScreenSize()
		end
		self.width = math.floor(math.min(sw * 0.42, 460 * scale))
		self.width = math.max(self.width, math.floor(300 * scale))
	end
	local w = self.width

	local textInset = math.max(8, math.floor(10 * scale))
	local showCount = (self.count or 1) > 1

	self.innerLeft = pad
	self.innerRight = w - pad
	self.innerW = self.innerRight - self.innerLeft
	self.msgLeft = pad + icon + gap
	self.titleW = math.max(40, self.innerRight - self.msgLeft - (showCount and (counterW + 4) or 0) - textInset)
	self.msgW = math.max(40, self.titleW)

	self.titleLines = wrapTextLines(showTitle(self.title), self.titleW, NotifyAssets.fontTitle)
	self.msgLines = self.message ~= "" and wrapTextLines(self.message, self.msgW, NotifyAssets.fontBody) or {}

	self.titleLineH = dxGetFontHeight(1, NotifyAssets.fontTitle)
	self.bodyLineH = dxGetFontHeight(1, NotifyAssets.fontBody)
	self.miniLineH = dxGetFontHeight(1, NotifyAssets.fontMini)
	self.counterLineH = dxGetFontHeight(1, NotifyAssets.fontCounter)
	self.titleCoded = self.title:find("#", 1, true) ~= nil
	self.msgCoded = self.message:find("#", 1, true) ~= nil

	local titleH = linesHeight(self.titleLines, NotifyAssets.fontTitle, lineGap)
	local msgH = linesHeight(self.msgLines, NotifyAssets.fontBody, lineGap)
	self.kickerH = 0
	if self.announce then
		self.kickerH = self.miniLineH or dxGetFontHeight(1, NotifyAssets.fontMini)
	end
	local headerH = math.max(icon, titleH + self.kickerH + (self.kickerH > 0 and (2 * scale) or 0))

	local contentH = headerH
	if msgH > 0 then
		contentH = contentH + 5 * scale + msgH
	end

	if self.type == "interact" and self.extra.key then
		self.interactLine = { "PULSA [" .. tostring(self.extra.key) .. "]" }
		contentH = contentH + 4 * scale + self.miniLineH
	elseif self.type == "objective" then
		contentH = contentH + 8 * scale
	elseif self.type == "timer" then
		self.timerLine = { "00:00" }
		self.timerSec = -1
		contentH = contentH + 4 * scale + self.miniLineH
	end

	if self.choices then
		self.choiceH = math.floor(34 * scale)
		contentH = contentH + 10 * scale + self.choiceH
	end

	self.titleH = titleH
	self.msgH = msgH
	self.headerH = headerH
	self.lineGap = lineGap
	self.height = contentH + pad * 2 + math.max(6, math.floor(8 * scale))
end

function Notify:measureKill(scale)
	local padX = math.floor(40 * scale)
	local padB = math.floor(16 * scale)
	local icon = math.floor(40 * scale)
	local hang = math.floor(icon * 0.52)
	local font = NotifyAssets.fontTitle
	local phrase = "Has asesinado a"
	local name = stripColorCodes(self.message)
	if name == "" then
		name = "Alguien"
	end

	local maxText = math.floor(280 * scale)
	local phraseW = lineWidth(phrase, font)
	local nameW = lineWidth(name, font)
	local textW = math.max(phraseW, math.min(math.max(nameW, 40), maxText))
	local nameLines = wrapTextLines(name, textW, font)
	local lineH = dxGetFontHeight(1, font)
	local textH = lineH + math.floor(4 * scale) + (#nameLines * lineH)
	local underIcon = math.floor(icon * 0.46) + math.floor(8 * scale)

	self.killPhrase = phrase
	self.killNameLines = nameLines
	self.killLineH = lineH
	self.killIcon = icon
	self.killHang = hang
	self.killUnder = underIcon
	self.width = math.max(textW + padX * 2, math.floor(300 * scale))
	self.height = hang + underIcon + textH + padB
	self.killPlate = NotifyAssets.killPlate(self.width, self.height - hang)
end

function Notify:setTargetY(y)
	if self.targetY ~= y then
		self.settled = false
	end
	self.targetY = y
	if not self.positioned then
		local scale = NotifyAssets.scale or 1
		self.currentY = y - 10 * scale
		self.slideX = (self.announce or self.kill) and 0 or (42 * scale)
		self.positioned = true
	end
end

function Notify:refreshTimer()
	self.createdAt = getTickCount()
	self.removing = false
	self.removedAt = nil
	self.settled = false
end

function Notify:update(now, dt)
	local layout = Settings.Layout
	local scale = NotifyAssets.scale or 1

	if self.removing then
		local t = clamp((now - self.removedAt) / layout.fadeMs, 0, 1)
		self.alpha = 255 * (1 - t)
		if not self.announce and not self.kill then
			self.slideX = self.slideX + 52 * dt
		end
		return t >= 1
	end

	local age = now - self.createdAt
	local duration = tonumber(self.extra and self.extra.duration) or (self.announce and 14000 or layout.duration)
	if self.settled then
		if age >= duration then
			self.removing = true
			self.removedAt = now
			self.settled = false
		end
		return false
	end

	if age >= duration then
		self.removing = true
		self.removedAt = now
		return false
	end

	local slideT = clamp(age / layout.slideMs, 0, 1)
	local eased = easeOutCubic(slideT)
	local startY = self.targetY - 10 * scale
	local startSlide = (self.announce or self.kill) and 0 or (42 * scale)

	if slideT < 1 then
		self.currentY = startY + (self.targetY - startY) * eased
		self.slideX = startSlide * (1 - eased)
	else
		self.currentY = self.currentY + (self.targetY - self.currentY) * math.min(1, dt * 14)
		self.slideX = self.slideX + (0 - self.slideX) * math.min(1, dt * 14)
		if math.abs(self.currentY - self.targetY) < 0.4 and math.abs(self.slideX) < 0.4 then
			self.currentY = self.targetY
			self.slideX = 0
			self.alpha = 255
			self.settled = true
		end
	end

	self.alpha = 255 * math.min(1, age / 140)
	return false
end

function Notify:lifeLeft()
	local layout = Settings.Layout
	local duration = tonumber(self.extra and self.extra.duration) or (self.announce and 14000 or layout.duration or 6500)
	if duration < 1 then
		duration = 1
	end
	local age = getTickCount() - (self.createdAt or getTickCount())
	local left = 1 - (age / duration)
	if left < 0 then
		return 0
	end
	if left > 1 then
		return 1
	end
	return left
end

function Notify:drawLifeBar(x, y, w, h, alpha, postGui, color)
	local scale = NotifyAssets.scale or 1
	local barH = math.max(2, math.floor(3 * scale))
	local inset = math.max(14, math.floor(w * 0.08))
	local barY = y + h - barH - math.max(7, math.floor(9 * scale))
	local barW = math.max(1, w - inset * 2)
	local remain = self:lifeLeft()
	dxDrawRectangle(x + inset, barY, barW, barH, tocolor(74, 23, 34, math.floor(alpha * 0.9)), postGui)
	if remain > 0 then
		dxDrawRectangle(x + inset, barY, math.max(1, barW * remain), barH, tocolor(color[1], color[2], color[3], alpha), postGui)
	end
end

function Notify:drawKill(x, w, h)
	local postGui = not (self.extra and self.extra.postGui == false)
	local alpha = math.floor(self.alpha)
	x = px(x)
	w = px(w or self.width)
	h = px(h or self.height)
	local y = px(self.currentY)
	local iconSize = self.killIcon or 40
	local hang = self.killHang or math.floor(iconSize * 0.52)
	local plateH = math.max(1, h - hang)
	local plateY = y + hang

	local plate = self.killPlate
	if isElement(plate) then
		dxDrawImage(x, plateY, w, plateH, plate, 0, 0, 0, tocolor(255, 255, 255, alpha), postGui)
	else
		dxDrawRectangle(x, plateY, w, plateH, tocolor(18, 18, 20, math.floor(alpha * 0.94)), postGui)
	end

	local icon = NotifyAssets.getIcon("alert")
	local framePad = math.max(4, math.floor(iconSize * 0.12))
	local frameSize = iconSize + framePad * 2
	local frameX = x + (w - frameSize) / 2
	local frameY = plateY - math.floor(frameSize * 0.55)
	local frame = NotifyAssets.killIconFrame and NotifyAssets.killIconFrame(frameSize)
	if isElement(frame) then
		dxDrawImage(frameX, frameY, frameSize, frameSize, frame, 0, 0, 0, tocolor(255, 255, 255, alpha), postGui)
	end
	local iconX = frameX + framePad
	local iconY = frameY + framePad
	if isElement(icon) then
		dxDrawImage(iconX, iconY, iconSize, iconSize, icon, 0, 0, 0, tocolor(255, 255, 255, alpha), postGui)
	end

	local lineH = self.killLineH or 14
	local textTop = plateY + (self.killUnder or math.floor(iconSize * 0.46))
	dxDrawText(
		self.killPhrase or "Has asesinado a",
		x, textTop, x + w, textTop + lineH,
		tocolor(255, 255, 255, alpha),
		1, NotifyAssets.fontTitle,
		"center", "top",
		false, false, postGui, false
	)

	local nameY = textTop + lineH + 4
	for i = 1, #(self.killNameLines or {}) do
		dxDrawText(
			self.killNameLines[i],
			x + 12, nameY, x + w - 12, nameY + lineH,
			tocolor(239, 28, 49, alpha),
			1, NotifyAssets.fontTitle,
			"center", "top",
			false, false, postGui, false
		)
		nameY = nameY + lineH
	end

	self:drawLifeBar(x, plateY, w, plateH, alpha, postGui, { 239, 28, 49 })
end

function Notify:draw(x, w, h)
	if self.alpha <= 0 then return end
	if self.kill then
		self:drawKill(x, w, h)
		return
	end

	local postGui = not (self.extra and self.extra.postGui == false)
	local layout = Settings.Layout
	local scale = NotifyAssets.scale or 1
	local pad = layout.padding * scale
	local iconSize = layout.iconSize * scale
	local gap = 6 * scale
	local counterW = layout.counterWidth * scale

	x = px(x + (self.slideX or 0))
	w = px(w or self.width)
	h = px(h or self.height)
	local y = self.currentY

	NotifyAssets.drawPlate(x, y, w, h, self.alpha, postGui)

	local innerLeft = px(x + self.innerLeft)
	local innerRight = px(x + self.innerRight)
	local showCount = (self.count or 1) > 1
	local titleRight = showCount and px(x + w - pad - counterW) or innerRight
	local textTop = px(y + pad)
	local textBottom = px(y + h - pad)

	local accent = NotifyAssets.getColor(self.type)
	local msgColor = NotifyAssets.getMessageColor(self.type)
	local bar = (self.type == "success" and not self.announce) and { 34, 219, 119 } or { 239, 28, 49 }
	local barH = math.max(8, h - pad * 2)
	dxDrawRectangle(x + pad * 0.45, y + (h - barH) * 0.5, math.max(2, 2 * scale), barH, tocolor(bar[1], bar[2], bar[3], self.alpha), postGui)

	local icon = NotifyAssets.getIcon(self.announce and "announce" or self.type)
	local iconX = innerLeft
	local iconY = textTop + math.max(0, ((self.headerH or iconSize) - iconSize) * 0.5)
	local iconColor = self.announce and bar or accent
	if isElement(icon) then
		dxDrawImage(iconX, iconY, iconSize, iconSize, icon, 0, 0, 0, tocolor(iconColor[1], iconColor[2], iconColor[3], self.alpha), postGui)
	end

	local titleX = px(innerLeft + iconSize + gap)
	local titleTop = textTop
	if self.announce then
		drawLines(
			ANUNCIO_LINE,
			titleX, textTop, titleRight, textBottom,
			tocolor(bar[1], bar[2], bar[3], self.alpha),
			NotifyAssets.fontMini,
			self.lineGap,
			postGui,
			self.miniLineH,
			false
		)
		titleTop = px(textTop + (self.kickerH or 0) + 2 * scale)
	end
	drawLines(
		self.titleLines,
		titleX, titleTop, titleRight, textBottom,
		tocolor(self.announce and 244 or accent[1], self.announce and 241 or accent[2], self.announce and 236 or accent[3], self.alpha),
		NotifyAssets.fontTitle,
		self.lineGap,
		postGui,
		self.titleLineH,
		self.titleCoded
	)

	local msgY = px(textTop + (self.headerH or iconSize) + 5 * scale)
	local msgLeft = px(x + (self.msgLeft or self.innerLeft))
	if self.message ~= "" then
		drawLines(
			self.msgLines,
			msgLeft, msgY, innerRight, textBottom,
			tocolor(msgColor[1], msgColor[2], msgColor[3], self.alpha),
			NotifyAssets.fontBody,
			self.lineGap,
			postGui,
			self.bodyLineH,
			self.msgCoded
		)
	end

	if showCount then
		local counterRight = px(x + w - pad)
		local counterLeft = px(counterRight - counterW)
		dxDrawText(
			"x" .. tostring(self.count),
			counterLeft, textTop, counterRight, textTop + (self.counterLineH or 12),
			tocolor(accent[1], accent[2], accent[3], math.floor(self.alpha * 0.85)),
			1, NotifyAssets.fontCounter,
			"right", "top",
			true, false, postGui, true
		)
	end

	if self.choices then
		local rowY = px(msgY + (self.msgH or 0) + 10 * scale)
		local gapB = math.max(6, math.floor(8 * scale))
		local count = #self.choices
		local totalW = math.max(1, innerRight - innerLeft)
		local boxW = math.floor((totalW - gapB * (count - 1)) / count)
		local boxH = self.choiceH or math.floor(34 * scale)
		for i = 1, count do
			local choice = self.choices[i]
			local bx = innerLeft + (i - 1) * (boxW + gapB)
			local ok = choice.tone == "ok"
			local kr, kg, kb = 239, 28, 49
			if ok then
				kr, kg, kb = 34, 219, 119
			end
			local a = self.alpha
			dxDrawRectangle(bx, rowY, boxW, boxH, tocolor(10, 12, 16, a), postGui)
			dxDrawRectangle(bx, rowY, boxW, 1, tocolor(74, 23, 34, a), postGui)
			dxDrawRectangle(bx, rowY + boxH - 1, boxW, 1, tocolor(74, 23, 34, a), postGui)
			dxDrawRectangle(bx, rowY, 1, boxH, tocolor(74, 23, 34, a), postGui)
			dxDrawRectangle(bx + boxW - 1, rowY, 1, boxH, tocolor(74, 23, 34, a), postGui)
			dxDrawRectangle(bx, rowY, boxW, math.max(2, math.floor(2 * scale)), tocolor(kr, kg, kb, a), postGui)
			local key = tostring(choice.key or "")
			local label = tostring(choice.label or "")
			local font = NotifyAssets.fontTitle
			local keyW = dxGetTextWidth(key, 1, font)
			local labelW = dxGetTextWidth(label, 1, NotifyAssets.fontBody)
			local gapK = math.floor(8 * scale)
			local block = keyW + gapK + labelW
			local startX = bx + math.max(6, (boxW - block) / 2)
			dxDrawText(key, startX, rowY, startX + keyW, rowY + boxH, tocolor(kr, kg, kb, a), 1, font, "left", "center", false, false, postGui, false)
			dxDrawText(label, startX + keyW + gapK, rowY, startX + block, rowY + boxH, tocolor(244, 241, 236, a), 1, NotifyAssets.fontBody, "left", "center", true, false, postGui, false)
		end
	end

	if self.type == "interact" and self.interactLine then
		local ky = px(msgY + (self.msgH or 0) + 4 * scale)
		drawLines(
			self.interactLine,
			innerLeft, ky, innerRight, textBottom,
			tocolor(msgColor[1], msgColor[2], msgColor[3], math.floor(self.alpha * 0.85)),
			NotifyAssets.fontMini,
			self.lineGap,
			postGui,
			self.miniLineH,
			false
		)
	elseif self.type == "objective" then
		local progress = clamp(tonumber(self.extra.progress) or 0, 0, 100)
		local barY = px(y + h - pad - 4 * scale)
		local barW = w - pad * 2
		dxDrawRectangle(x + pad, barY, barW, 3 * scale, tocolor(74, 23, 34, math.floor(self.alpha * 0.9)), postGui)
		dxDrawRectangle(x + pad, barY, barW * (progress / 100), 3 * scale, tocolor(34, 219, 119, self.alpha), postGui)
	elseif self.type == "timer" and self.timerLine then
		local seconds = math.max(0, tonumber(self.extra.seconds) or 0)
		local sec = math.floor(math.max(0, seconds - (getTickCount() - self.createdAt) / 1000))
		if self.timerSec ~= sec then
			self.timerSec = sec
			self.timerLine[1] = string.format("%02d:%02d", math.floor(sec / 60), sec % 60)
		end
		drawLines(
			self.timerLine,
			innerLeft, px(textTop + (self.titleH or 0) + 2 * scale), innerRight, textBottom,
			tocolor(msgColor[1], msgColor[2], msgColor[3], self.alpha),
			NotifyAssets.fontMini,
			self.lineGap,
			postGui,
			self.miniLineH,
			false
		)
	end

	if self.type ~= "objective" then
		self:drawLifeBar(x, y, w, h, self.alpha, postGui, bar)
	end
end
