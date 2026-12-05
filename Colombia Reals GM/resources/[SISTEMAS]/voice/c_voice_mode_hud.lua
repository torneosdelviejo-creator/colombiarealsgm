--[[ HUD modo de voz: imagen compacta por estado.
     Idle blanco / activo al pulsar Z. Canal de radio dinamico. ]]

local BAR_W, BAR_H = 300, 45
local BOTTOM_MARGIN = 22

local BARS = {
	Hablando = {
		off = "images/voice_modes/hud_hablando_off.png",
		on = "images/voice_modes/hud_hablando_on.png",
		rgb = { 57, 255, 20 },
	},
	Susurrando = {
		off = "images/voice_modes/hud_susurrando_off.png",
		on = "images/voice_modes/hud_susurrando_on.png",
		rgb = { 0, 183, 255 },
	},
	Gritando = {
		off = "images/voice_modes/hud_gritando_off.png",
		on = "images/voice_modes/hud_gritando_on.png",
		rgb = { 255, 45, 85 },
	},
	Radio = {
		off = "images/voice_modes/hud_radio_off.png",
		on = "images/voice_modes/hud_radio_on.png",
		rgb = { 178, 75, 255 },
		channel = true,
	},
}

local textures = {}
local fontCh
local sx, sy = guiGetScreenSize()
local drawW, drawH, drawX, drawY = BAR_W, BAR_H, 0, 0

local function loadTex(path)
	if textures[path] and isElement(textures[path]) then
		return textures[path]
	end
	textures[path] = dxCreateTexture(path, "argb", true, "clamp")
	return textures[path]
end

local function refreshLayout()
	sx, sy = guiGetScreenSize()
	local scale = math.max(0.85, math.min(1.1, sy / 1080))
	drawW = BAR_W * scale
	drawH = BAR_H * scale
	drawX = (sx - drawW) * 0.5
	drawY = sy - drawH - (BOTTOM_MARGIN * scale)
end

local function ensureAssets()
	if type(fontCh) ~= "string" and not (fontCh and isElement(fontCh)) then
		fontCh = dxCreateFont("RobotoL.ttf", 10, false, "antialiased") or "default-bold"
	end
	for _, bar in pairs(BARS) do
		loadTex(bar.off)
		loadTex(bar.on)
	end
end

local function getBar()
	local est = getElementData(localPlayer, "voice:Estado")
	if type(est) ~= "table" or type(est.nombre) ~= "string" then
		return BARS.Hablando
	end
	return BARS[est.nombre]
end

local function isActive()
	if type(isTalking) == "function" and isTalking(localPlayer) then
		return true
	end
	return getKeyState("z") or getKeyState("Z")
end

local function renderVoiceModeHud()
	local ok, logged = pcall(function()
		return exports.players:isLoggedIn()
	end)
	if not (ok and logged) then
		return
	end
	local bar = getBar()
	if not bar then
		return
	end

	local active = isActive()
	local path = active and bar.on or bar.off
	local tex = loadTex(path)
	local src = (tex and isElement(tex)) and tex or path
	dxDrawImage(drawX, drawY, drawW, drawH, src, 0, 0, 0, tocolor(255, 255, 255, 255), true)

	if bar.channel then
		local freq = tonumber(getElementData(localPlayer, "radio:FrecuenciaActiva"))
		if freq and freq >= 1 then
			local r, g, b = 235, 235, 235
			if active then
				r, g, b = bar.rgb[1], bar.rgb[2], bar.rgb[3]
			end
			dxDrawText(
				string.format("CH. %d", freq),
				drawX + drawW * 0.56, drawY + drawH * 0.52,
				drawX + drawW * 0.94, drawY + drawH * 0.88,
				tocolor(r, g, b, 245),
				1, fontCh,
				"center", "center",
				false, false, true
			)
		end
	end
end

addEventHandler("onClientResourceStart", resourceRoot, function()
	refreshLayout()
	ensureAssets()
	addEventHandler("onClientRender", root, renderVoiceModeHud, true, "low-5")
end)

addEventHandler("onClientRestore", root, function()
	refreshLayout()
	ensureAssets()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	removeEventHandler("onClientRender", root, renderVoiceModeHud)
	for _, t in pairs(textures) do
		if isElement(t) then destroyElement(t) end
	end
	textures = {}
	if type(fontCh) ~= "string" and fontCh and isElement(fontCh) then
		destroyElement(fontCh)
	end
end)
