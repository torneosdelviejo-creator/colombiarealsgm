NotifyManager = {
	list = {},
	lastTick = getTickCount(),
	screenW = 0,
	screenH = 0,
	maxWidthCache = nil,
}

local renderAttached = false

local function onNotifyRender()
	NotifyManager.update()
	NotifyManager.draw()
end

function NotifyManager.refreshScreen()
	NotifyManager.screenW, NotifyManager.screenH = guiGetScreenSize()
	NotifyManager.maxWidthCache = nil
end

function NotifyManager.ensureRender()
	if renderAttached then
		return
	end
	NotifyManager.lastTick = getTickCount()
	addEventHandler("onClientRender", root, onNotifyRender)
	renderAttached = true
end

function NotifyManager.stopRender()
	if renderAttached then
		removeEventHandler("onClientRender", root, onNotifyRender)
		renderAttached = false
	end
end

function NotifyManager.onScreenChange()
	NotifyManager.refreshScreen()
	for i = 1, #NotifyManager.list do
		NotifyManager.list[i]:measure()
	end
	NotifyManager.trimStack()
	NotifyManager.relayout()
end

function NotifyManager.makeKey(notifyType, title, message)
	return tostring(notifyType or "") .. "\31" .. tostring(title or "") .. "\31" .. tostring(message or "")
end

function NotifyManager.getAnchor(item)
	if item.announce then
		return "below-logo"
	end
	if item.extra and type(item.extra.anchor) == "string" and item.extra.anchor ~= "" then
		return item.extra.anchor
	end
	return (Settings.Layout and Settings.Layout.anchor) or "top-right"
end

function NotifyManager.getMaxWidth()
	if NotifyManager.maxWidthCache then
		return NotifyManager.maxWidthCache
	end

	local sw = NotifyManager.screenW
	if sw <= 0 then
		NotifyManager.refreshScreen()
		sw = NotifyManager.screenW
	end

	local layout = Settings.Layout
	local scale = NotifyAssets.scale or 1
	local w = (layout.width or 268) * scale
	if layout.maxWidthRatio then
		w = math.min(w, sw * layout.maxWidthRatio)
	end
	if layout.minWidth then
		w = math.max(w, layout.minWidth * scale)
	end
	NotifyManager.maxWidthCache = math.floor(w + 0.5)
	return NotifyManager.maxWidthCache
end

function NotifyManager.trimStack()
	local layout = Settings.Layout
	local scale = NotifyAssets.scale or 1
	local gap = (layout.gap or 8) * scale
	local budget = (layout.maxStackHeight or 250) * scale
	local maxN = layout.maxVisible or 3
	local keep = 0
	local total = 0

	for i = 1, #NotifyManager.list do
		local item = NotifyManager.list[i]
		if not item.removing and not item.announce and not (item.extra and item.extra.kill) then
			local h = item.height or 0
			local nextTotal = total + h + (keep > 0 and gap or 0)
			if keep >= maxN then
				break
			end
			if keep >= 2 and nextTotal > budget then
				break
			end
			keep = keep + 1
			total = nextTotal
		end
	end

	keep = math.max(keep, 1)
	local active = 0
	local announces = 0
	for i = 1, #NotifyManager.list do
		local item = NotifyManager.list[i]
		if not item.removing then
			if item.announce then
				announces = announces + 1
				if announces > 2 then
					item.removing = true
					item.removedAt = getTickCount()
				end
			else
				active = active + 1
			end
		end
	end

	for i = #NotifyManager.list, 1, -1 do
		local item = NotifyManager.list[i]
		if item.announce or (item.extra and item.extra.kill) or item.removing then
		elseif active <= keep then
			break
		else
			table.remove(NotifyManager.list, i)
			active = active - 1
		end
	end
end

function NotifyManager.add(notifyType, title, message, extra)
	local key = NotifyManager.makeKey(notifyType, title, message)

	for i = 1, #NotifyManager.list do
		local existing = NotifyManager.list[i]
		if existing.key == key and not existing.removing then
			existing.count = (existing.count or 1) + 1
			existing:refreshTimer()
			existing:measure()
			NotifyAssets.playSound()
			NotifyManager.ensureRender()
			NotifyManager.trimStack()
			NotifyManager.relayout()
			return
		end
	end

	local item = Notify.create({
		type = notifyType,
		title = title,
		message = message,
		extra = extra,
		key = key,
		count = 1,
	})
	table.insert(NotifyManager.list, 1, item)

	NotifyAssets.playSound()
	NotifyManager.ensureRender()
	NotifyManager.trimStack()
	NotifyManager.relayout()
end

function NotifyManager.getMarginTop(anchor)
	local layout = Settings.Layout
	local scale = NotifyAssets.scale or 1
	local defaultTop = (layout.marginTop or 228) * scale
	local hudGap = (layout.hudGap or 16) * scale

	local function tryExport(resName, fnName)
		local res = getResourceFromName(resName)
		if not res or getResourceState(res) ~= "running" then
			return nil
		end
		local exp = exports[resName]
		if not exp or not exp[fnName] then
			return nil
		end
		local ok, value = pcall(function()
			return exp[fnName]()
		end)
		if ok and type(value) == "number" then
			return value
		end
		return nil
	end

	if anchor == "top-right" then
		local hudBottom = tryExport("crp_hud_pro", "getHudAvanzadoBottomY")
		if type(hudBottom) == "number" then
			return hudBottom + hudGap
		end
		return defaultTop
	end

	if anchor == "top-left" then
		return defaultTop
	end

	if anchor == "below-logo" then
		local gap = ((layout.logoGap or 10) + 12) * scale
		local bottom = tryExport("crp_hud_pro", "getLogoBottom") or tryExport("crp_logo_pt", "getLogoBottom")
		if type(bottom) == "number" and bottom > 8 then
			return bottom + gap
		end
		local sw, sh = guiGetScreenSize()
		local logoScale = math.min(sw, sh) / 1080
		return (16 * logoScale) + (128 * logoScale * (407 / 512)) + gap
	end

	local gap = layout.logoGap or 10
	local bottom = tryExport("crp_hud_pro", "getLogoBottom") or tryExport("crp_logo_pt", "getLogoBottom")
	if bottom then
		return bottom + gap
	end

	return defaultTop
end

function NotifyManager.relayout()
	local layout = Settings.Layout
	local gap = layout.gap * (NotifyAssets.scale or 1)
	local sh = NotifyManager.screenH
	if sh <= 0 then
		NotifyManager.refreshScreen()
		sh = NotifyManager.screenH
	end
	local buckets = {}
	local anchorSequence = {}

	for i = 1, #NotifyManager.list do
		local item = NotifyManager.list[i]
		local anchor = NotifyManager.getAnchor(item)
		if not buckets[anchor] then
			buckets[anchor] = { items = {}, totalH = 0 }
			anchorSequence[#anchorSequence + 1] = anchor
		end
		local bucket = buckets[anchor]
		bucket.items[#bucket.items + 1] = item
		bucket.totalH = bucket.totalH + item.height
	end

	for a = 1, #anchorSequence do
		local anchor = anchorSequence[a]
		local bucket = buckets[anchor]
		local count = #bucket.items
		bucket.totalH = bucket.totalH + gap * math.max(0, count - 1)

		local y
		if anchor == "center" then
			y = NotifyManager.getMarginTop("below-logo")
		elseif anchor == "left-center" then
			y = (sh - bucket.totalH) / 2
		else
			y = NotifyManager.getMarginTop(anchor)
		end

		for i = 1, count do
			local item = bucket.items[i]
			local targetY = y
			if item.extra and item.extra.kill then
				targetY = math.max(12, y - math.floor(64 * (NotifyAssets.scale or 1)))
			end
			item:setTargetY(targetY)
			y = y + item.height + gap
		end
	end
end

function NotifyManager.update()
	local now = getTickCount()
	local dt = math.max(0.001, (now - NotifyManager.lastTick) / 1000)
	NotifyManager.lastTick = now

	local removed = false
	for i = #NotifyManager.list, 1, -1 do
		local item = NotifyManager.list[i]
		if item:update(now, dt) then
			table.remove(NotifyManager.list, i)
			removed = true
		end
	end

	if removed then
		if #NotifyManager.list > 0 then
			NotifyManager.relayout()
		else
			NotifyManager.stopRender()
		end
	end
end

function NotifyManager.draw()
	local sw = NotifyManager.screenW
	if sw <= 0 then
		NotifyManager.refreshScreen()
		sw = NotifyManager.screenW
	end
	local layout = Settings.Layout
	local scale = NotifyAssets.scale or 1
	local marginLeft = (layout.marginLeft or 16) * scale
	local marginRight = (layout.marginRight or 16) * scale

	for i = 1, #NotifyManager.list do
		local item = NotifyManager.list[i]
		local w = item.width or NotifyManager.getMaxWidth()
		local anchor = NotifyManager.getAnchor(item)
		local x
		if anchor == "left-center" or anchor == "top-left" then
			x = marginLeft
		elseif anchor == "top-right" then
			x = sw - w - marginRight
		else
			x = (sw - w) / 2
		end
		item:draw(x, w, item.height)
	end
end

function NotifyManager.clear()
	NotifyManager.list = {}
	NotifyManager.stopRender()
end

function NotifyManager.dismissTag(tag)
	tag = tostring(tag or "")
	if tag == "" then
		return
	end
	local removed = false
	for i = #NotifyManager.list, 1, -1 do
		local item = NotifyManager.list[i]
		if item.extra and item.extra.tag == tag then
			table.remove(NotifyManager.list, i)
			removed = true
		end
	end
	if not removed then
		return
	end
	if #NotifyManager.list > 0 then
		NotifyManager.relayout()
	else
		NotifyManager.stopRender()
	end
end
