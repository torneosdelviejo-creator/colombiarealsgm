--[[
	Recompensas dentro del panel original /areas.
	Misma estetica (bordes redondeados, tipografia, alphas).
	Se muestra a la derecha cuando NO hay area seleccionada.
]]

local floor = math.floor
local ceil = math.ceil

local rewardState = false
local rewardHits = {}
local panelOpen = false

local fontTitle, fontBody, fontSmall

local function ensureFonts()
	if fontTitle then
		return
	end
	local sc = tonumber(screen_scale) or math.max(0.6, (select(2, guiGetScreenSize()) or 1080) / 1080)
	fontTitle = dxCreateFont((ConqRoot or "").."files/fonts/Roboto-Bold.ttf", ceil(sc * 14), false, "cleartype_natural") or "default-bold"
	fontBody = dxCreateFont((ConqRoot or "").."files/fonts/Roboto-Regular.ttf", ceil(sc * 12), false, "cleartype_natural") or "default"
	fontSmall = dxCreateFont((ConqRoot or "").."files/fonts/Roboto-Medium.ttf", ceil(sc * 11), false, "cleartype_natural") or "default"
end

function ConquistasRewards_setPanelOpen(open)
	panelOpen = open == true
	if not open then
		rewardHits = {}
	end
end

local function claim(milestone)
	triggerServerEvent("crp_conquistas->claimReward", resourceRoot, milestone)
end

--- Llamado desde RenderUI del panel original
function ConquistasDrawRewardsInPanel(x, y, w, h, progress, colorEditorOpen)
	rewardHits = {}
	if not panelOpen or not rewardState or colorEditorOpen then
		return
	end
	progress = tonumber(progress) or 0
	if progress <= 0.05 then
		return
	end
	ensureFonts()

	local pad = floor(screen_scale * 10)
	local corner = floor(screen_scale * 10)
	local corners = { corner, corner, corner, corner }
	local alpha = 255 * progress

	-- Marco igual al info_content original
	dxDrawRoundedRectangle(
		x, y, w, h,
		{ 255, 255, 255, 50 * progress },
		corners,
		true
	)

	dxDrawText(
		"RECOMPENSAS",
		x, y + pad,
		x + w, y + pad + floor(screen_scale * 24),
		tocolor(255, 200, 70, alpha),
		1, fontTitle, "center", "center", true
	)

	dxDrawRectangle(
		x + pad * 2,
		y + pad + floor(screen_scale * 28),
		w - pad * 4,
		1,
		tocolor(255, 255, 255, 40 * progress)
	)

	local subY = y + pad + floor(screen_scale * 34)
	dxDrawText(
		(rewardState.factionName or "Faccion") .. "  ·  " .. tostring(rewardState.zones or 0) .. " zonas",
		x + pad * 2, subY,
		x + w - pad * 2, subY + floor(screen_scale * 20),
		tocolor(200, 200, 210, alpha),
		1, fontSmall, "left", "center", true
	)

	local rowY = subY + floor(screen_scale * 28)
	if not rewardState.isLeader then
		dxDrawText(
			"Solo lideres / directivos pueden reclamar.",
			x + pad * 2, rowY,
			x + w - pad * 2, rowY + floor(screen_scale * 18),
			tocolor(255, 120, 100, alpha),
			1, fontSmall, "left", "center", true
		)
		rowY = rowY + floor(screen_scale * 22)
	end

	local rowH = floor(screen_scale * 72)
	for _, m in ipairs(rewardState.milestones or {}) do
		local fillA = 40 * progress
		if m.canClaim then
			fillA = 70 * progress
		elseif m.claimed then
			fillA = 55 * progress
		end

		dxDrawRoundedRectangle(
			x + pad, rowY, w - pad * 2, rowH - 8,
			{ 255, 255, 255, fillA },
			corners,
			true
		)

		local status
		if m.claimed then
			status = "RECLAMADO"
		elseif m.canClaim then
			status = "RECLAMAR"
		elseif m.unlocked then
			status = "BLOQUEADO"
		else
			status = "FALTAN " .. tostring(m.milestone - (rewardState.zones or 0))
		end

		dxDrawText(
			m.milestone .. " zonas",
			x + pad + 12, rowY + 6,
			x + w - pad - 12, rowY + 26,
			tocolor(255, 255, 255, alpha),
			1, fontBody, "left", "center", true
		)
		dxDrawText(
			m.reward or "",
			x + pad + 12, rowY + 26,
			x + w - pad - 130, rowY + 48,
			tocolor(190, 195, 205, alpha),
			1, fontSmall, "left", "center", true
		)

		local btnW = floor(screen_scale * 110)
		local btnH = floor(screen_scale * 28)
		local btnX = x + w - pad - btnW - 10
		local btnY = rowY + ((rowH - 8) - btnH) / 2
		local btnCol = m.canClaim and { 220, 150, 40, 220 * progress } or { 255, 255, 255, 40 * progress }

		dxDrawRoundedRectangle(btnX, btnY, btnW, btnH, btnCol, {
			floor(screen_scale * 6), floor(screen_scale * 6), floor(screen_scale * 6), floor(screen_scale * 6)
		})
		dxDrawText(
			status,
			btnX, btnY, btnX + btnW, btnY + btnH,
			tocolor(255, 255, 255, alpha),
			1, fontSmall, "center", "center", true
		)

		if m.canClaim then
			rewardHits[#rewardHits + 1] = {
				x = btnX, y = btnY, w = btnW, h = btnH,
				milestone = m.milestone,
			}
		end

		rowY = rowY + rowH
	end

	dxDrawText(
		"Click un area a la izquierda para editar color",
		x + pad, y + h - floor(screen_scale * 28),
		x + w - pad, y + h - floor(screen_scale * 8),
		tocolor(160, 165, 175, 180 * progress),
		1, fontSmall, "center", "center", true
	)
end

addEventHandler("onClientClick", root, function(btn, state, absX, absY)
	if btn ~= "left" or state ~= "down" or not panelOpen then
		return
	end
	if type(isConquistasColorEditorOpen) == "function" and isConquistasColorEditorOpen() then
		return
	end
	if not isCursorShowing() then
		return
	end
	local cx, cy = absX, absY
	if not cx then
		local rx, ry = getCursorPosition()
		if not rx then
			return
		end
		cx, cy = rx * screen_width, ry * screen_height
	end
	for i = #rewardHits, 1, -1 do
		local hit = rewardHits[i]
		if cx >= hit.x and cx <= hit.x + hit.w and cy >= hit.y and cy <= hit.y + hit.h then
			claim(hit.milestone)
			return
		end
	end
end, true)

addEvent("crp_conquistas->receiveRewards", true)
addEventHandler("crp_conquistas->receiveRewards", resourceRoot, function(state)
	rewardState = state
end)

addEvent("crp_conquistas->rewardResult", true)
addEventHandler("crp_conquistas->rewardResult", resourceRoot, function(ok, msg)
	if ok then
		outputChatBox("#00FF88[Conquistas] #FFFFFF" .. tostring(msg or "Recompensa entregada."), 255, 255, 255, true)
	else
		outputChatBox("#FF6B6B[Conquistas] #FFFFFF" .. tostring(msg or "No se pudo reclamar."), 255, 255, 255, true)
	end
end)
