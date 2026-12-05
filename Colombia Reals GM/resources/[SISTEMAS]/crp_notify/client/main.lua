local EVENT = "crp_notify:push"

local KILL_BLUR_MS = 1000
local killBlur = nil
local killBlurShader = nil
local killBlurScreen = nil

local function killBlurAmount()
	if not killBlur then
		return 0
	end
	local elapsed = getTickCount() - killBlur.start
	if elapsed >= KILL_BLUR_MS then
		return 0
	end
	local fadeIn = 70
	local fadeOut = 180
	local amount = 1
	if elapsed < fadeIn then
		amount = elapsed / fadeIn
	elseif elapsed > KILL_BLUR_MS - fadeOut then
		amount = (KILL_BLUR_MS - elapsed) / fadeOut
	end
	if amount < 0 then
		return 0
	end
	return amount
end

local function ensureKillBlurFx()
	if not killBlurShader or not isElement(killBlurShader) then
		killBlurShader = dxCreateShader("assets/fx/kill_blur.fx")
	end
	local sw, sh = guiGetScreenSize()
	if killBlurScreen and isElement(killBlurScreen) then
		local rw, rh = dxGetMaterialSize(killBlurScreen)
		if rw ~= sw or rh ~= sh then
			destroyElement(killBlurScreen)
			killBlurScreen = nil
		end
	end
	if not killBlurScreen or not isElement(killBlurScreen) then
		killBlurScreen = dxCreateScreenSource(sw, sh)
	end
	return killBlurShader and isElement(killBlurShader) and killBlurScreen and isElement(killBlurScreen)
end

local function drawKillBlur()
	local amount = killBlurAmount()
	if amount <= 0 then
		removeEventHandler("onClientRender", root, drawKillBlur)
		killBlur = nil
		return
	end
	local sw, sh = guiGetScreenSize()
	if ensureKillBlurFx() then
		dxUpdateScreenSource(killBlurScreen, true)
		dxSetShaderValue(killBlurShader, "ScreenSource", killBlurScreen)
		dxDrawImage(0, 0, sw, sh, killBlurShader, 0, 0, 0, tocolor(255, 42, 36, math.floor(255 * amount)))
		dxDrawRectangle(0, 0, sw, sh, tocolor(160, 8, 16, math.floor(70 * amount)))
	end
end

local function startKillBlur()
	if killBlur then
		killBlur.start = getTickCount()
		return
	end
	killBlur = { start = getTickCount() }
	addEventHandler("onClientRender", root, drawKillBlur)
end

local function stopKillBlur()
	if killBlur then
		removeEventHandler("onClientRender", root, drawKillBlur)
		killBlur = nil
	end
	if killBlurScreen and isElement(killBlurScreen) then
		destroyElement(killBlurScreen)
	end
	if killBlurShader and isElement(killBlurShader) then
		destroyElement(killBlurShader)
	end
	killBlurScreen = nil
	killBlurShader = nil
end

local function pushNotify(notifyType, title, message, extra)
	extra = extra or {}
	if extra.kill then
		startKillBlur()
	end
	NotifyManager.add(notifyType, title, message, extra)
end

local function fromClient(notifyType, a, b, c, d)
	if type(a) == "string" and type(b) == "string" and c == nil then
		return notifyType, a, b
	end
	if isElement(a) and type(b) == "string" and type(c) == "string" then
		return notifyType, b, c
	end
	if type(a) == "string" and type(b) == "string" and type(c) == "string" and d == nil then
		return a:lower(), b, c
	end
	return notifyType, tostring(a or ""), tostring(b or "")
end

function AddSuccess(a, b, c, d)
	local t, title, message = fromClient("success", a, b, c)
	pushNotify(t, title, message, d)
end

function AddError(a, b, c, d)
	local t, title, message = fromClient("error", a, b, c)
	pushNotify(t, title, message, d)
end

function AddWarning(a, b, c, d)
	local t, title, message = fromClient("warning", a, b, c)
	pushNotify(t, title, message, d)
end

function AddInfo(a, b, c, d)
	local t, title, message = fromClient("info", a, b, c)
	pushNotify(t, title, message, d)
end

function AddDefault(a, b, c, d, e)
	if isElement(a) then
		pushNotify(tostring(b or "default"):lower(), c, d, e)
	elseif type(a) == "string" and type(b) == "string" and type(c) == "string" then
		pushNotify(a:lower(), b, c, d)
	end
end

function AddInteract(a, b, c, key)
	if isElement(a) then
		pushNotify("interact", b, c, { key = key or "E" })
	else
		pushNotify("interact", a, b, { key = c or "E" })
	end
end

function AddObjective(a, b, c, progress)
	if isElement(a) then
		pushNotify("objective", b, c, { progress = progress })
	else
		pushNotify("objective", a, b, { progress = c })
	end
end

function AddTimer(a, b, c, seconds)
	if isElement(a) then
		pushNotify("timer", b, c, { seconds = seconds })
	else
		pushNotify("timer", a, b, { seconds = c })
	end
end

function DismissTag(tag)
	if NotifyManager and NotifyManager.dismissTag then
		NotifyManager.dismissTag(tag)
	end
end

addEvent(EVENT, true)
addEventHandler(EVENT, root, function(notifyType, title, message, extra)
	if source ~= localPlayer then return end
	pushNotify(notifyType, title, message, extra)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	NotifyAssets.init()
	NotifyManager.refreshScreen()
end)

addEventHandler("onClientRestore", root, function()
	NotifyAssets.init()
	NotifyManager.onScreenChange()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	stopKillBlur()
	NotifyManager.stopRender()
	NotifyAssets.destroy()
end)

local function notifyTestHelp()
	outputChatBox("#EF1C31/notifytest casa#FFFFFF  — De vuelta a casa (teléfono)", 255, 255, 255, true)
	outputChatBox("#EF1C31/notifytest zona#FFFFFF  — Torre Pillbox", 255, 255, 255, true)
	outputChatBox("#EF1C31/notifytest tipos#FFFFFF — success / error / warning", 255, 255, 255, true)
	outputChatBox("#EF1C31/notifytest stack#FFFFFF — 3 cortas apiladas", 255, 255, 255, true)
	outputChatBox("#EF1C31/notifytest largo#FFFFFF — 2 largas (tope por altura)", 255, 255, 255, true)
	outputChatBox("#EF1C31/notifyclear#FFFFFF      — borrar todas", 255, 255, 255, true)
end

addCommandHandler("notifytest", function(_, kind)
	kind = (kind or "casa"):lower()
	local extra = { duration = 9000 }

	if kind == "help" or kind == "ayuda" then
		notifyTestHelp()
		return
	end

	if kind == "anuncio" then
		pushNotify("default", "Staff Colombia Reals - Admin", "La ciudad entra en mantenimiento en 10 minutos. Guarden sus cosas.", { duration = 14000 })
		return
	end

	if kind == "zona" or kind == "pillbox" then
		pushNotify(
			"default",
			"Torre Pillbox",
			"Ey, tú, ven a ver los apartamentos de #EF1C31Pillbox#9B9894, los más modernos de la ciudad.",
			extra
		)
		return
	end

	if kind == "tipos" then
		pushNotify("success", "Compra exitosa", "Has comprado un #22DB77Deportivo#9B9894 por $45.000.", extra)
		setTimer(function()
			pushNotify("error", "Acción denegada", "No tienes permiso para hacer eso ahora.", extra)
		end, 180, 1)
		setTimer(function()
			pushNotify("warning", "Cuidado", "La policía está cerca de tu zona.", extra)
		end, 360, 1)
		return
	end

	if kind == "stack" then
		pushNotify("info", "De vuelta a casa!", "Saca tu teléfono con la tecla #FFFFFFF.", extra)
		setTimer(function()
			pushNotify("default", "Torre Pillbox", "Ven a ver los apartamentos de #EF1C31Pillbox#9B9894.", extra)
		end, 160, 1)
		setTimer(function()
			pushNotify("success", "Pago recibido", "Te ingresaron #22DB77$12.500#9B9894 a la cuenta.", extra)
		end, 320, 1)
		return
	end

	if kind == "largo" then
		pushNotify(
			"info",
			"De vuelta a casa!",
			"Saca tu teléfono con la tecla #FFFFFFF.\nBusca en la ranura #22DB77Llamadas#9B9894, la categoría #EF1C31Servicios#9B9894 y llama a una Empresa de Transporte, ellos te devolverán a casa.",
			extra
		)
		setTimer(function()
			pushNotify(
				"default",
				"Torre Pillbox",
				"Ey, tú, ven a ver los apartamentos de #EF1C31Pillbox#9B9894, los más modernos de la ciudad. Hay unidades disponibles con vista y parking incluido.",
				extra
			)
		end, 200, 1)
		setTimer(function()
			pushNotify(
				"warning",
				"Aviso del servidor",
				"Esta tercera no debería quedar visible si las dos de arriba ya ocupan el tope de altura.",
				extra
			)
		end, 400, 1)
		return
	end

	pushNotify(
		"info",
		"De vuelta a casa!",
		"Saca tu teléfono con la tecla #FFFFFFF.\nBusca en la ranura\n#22DB77Llamadas#9B9894, la categoría\n#EF1C31Servicios#9B9894 y llama a una Empresa de Transporte, ellos te devolverán a casa.",
		extra
	)
end)

addCommandHandler("notifyclear", function()
	NotifyManager.clear()
end)
