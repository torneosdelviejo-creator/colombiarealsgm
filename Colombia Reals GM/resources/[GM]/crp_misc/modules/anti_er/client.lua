-- Anti disconnect marker — sin getElementsByType cada frame
local customFont = dxCreateFont("modules/anti_er/custom_font.ttf", 12)
local VIEW_DIST = 15
local VIEW_DIST_SQ = VIEW_DIST * VIEW_DIST
local CHECK_MS = 450

local nearby = {}
local renderActive = false

local function drawAntiErTexts()
	local list = nearby
	local n = #list
	if n == 0 then return end

	for i = 1, n do
		local entry = list[i]
		local sx, sy = getScreenFromWorldPosition(entry.x, entry.y, entry.z - 0.5)
		if sx and sy then
			dxDrawText(
				entry.text,
				sx - 100, sy - 50, sx + 100, sy + 50,
				tocolor(255, 255, 255, entry.alpha),
				entry.scale,
				customFont,
				"center", "center"
			)
		end
	end
end

local function setAntiErRender(active)
	if active and not renderActive then
		renderActive = true
		addEventHandler("onClientRender", root, drawAntiErTexts, false, "low")
	elseif not active and renderActive then
		renderActive = false
		removeEventHandler("onClientRender", root, drawAntiErTexts)
	end
end

local function scanAntiErTexts()
	local camX, camY, camZ = getCameraMatrix()
	local streamed = getElementsByType("text", root, true)
	local out = {}
	local n = 0

	for i = 1, #streamed do
		local el = streamed[i]
		local text = getElementData(el, "text")
		if text then
			local x, y, z = getElementPosition(el)
			local dx, dy, dz = camX - x, camY - y, camZ - z
			local distSq = dx * dx + dy * dy + dz * dz
			if distSq < VIEW_DIST_SQ then
				local dist = math.sqrt(distSq)
				n = n + 1
				out[n] = {
					x = x, y = y, z = z,
					text = text,
					scale = 1 - (dist / VIEW_DIST),
					alpha = math.max(0, 255 - (dist * 17)),
				}
			end
		end
	end

	nearby = out
	setAntiErRender(n > 0)
end

setTimer(scanAntiErTexts, CHECK_MS, 0)
