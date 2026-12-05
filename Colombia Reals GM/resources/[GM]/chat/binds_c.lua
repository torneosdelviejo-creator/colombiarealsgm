--[[
Copyright (c) 2010 MTA: Paradise
Copyright (c) 2020 DownTown RolePlay
]]

local function releaseCursorHard()
	showCursor(false)
	setElementData(localPlayer, "nocursor", nil, false)
	guiSetInputMode("allow_binds")
end

-- M: si el cursor está visible, SIEMPRE se puede quitar (evita mouse bugeado)
addCommandHandler("togglecursor",
	function()
		if not exports.players:isLoggedIn() then
			return
		end
		if isCursorShowing() then
			releaseCursorHard()
			return
		end
		-- Solo bloquear mostrar cursor en paneles que lo piden
		if getElementData(localPlayer, "nocursor") == true then
			return
		end
		showCursor(true)
	end
)
bindKey("m", "down", "togglecursor")

-- Escape de emergencia sin reiniciar nada
addCommandHandler("fixcursor",
	function()
		releaseCursorHard()
		outputChatBox("Cursor liberado. Si sigue raro, pulsa M otra vez.", 0, 255, 120)
	end
)

function offCursor()
	-- Con picker abierto: no apagar (hide() del gui), pero TAMPOCO forzar showCursor(true)
	local gm = getResourceFromName("GMCore")
	if gm and getResourceState(gm) == "running" and exports.GMCore.isAnyPickerOpened and exports.GMCore:isAnyPickerOpened() then
		return
	end
	releaseCursorHard()
end
addEvent("offCursor", true)
addEventHandler("offCursor", getRootElement(), offCursor)

function onCursor()
	showCursor(true)
end
addEvent("onCursor", true)
addEventHandler("onCursor", getRootElement(), onCursor)

-- Local OOC bind
bindKey("b", "down", "chatbox", "LocalOOC")

-- Global OOC bind
bindKey("o", "down", "chatbox", "GlobalOOC")

bindKey("u", "down", "chatbox", "WalkieTalkie")

bindKey("F6", "down", "misf")
unbindKey("z", "down", "voiceptt")
bindKey("z", "down", "voiceptt")
bindKey("x", "down", "whisper")
bindKey("x", "up", "whisper")
bindKey("r", "down", "rec")
bindKey("F12", "down", "ss")

local chatVisible = true

addCommandHandler("chat", function()
	chatVisible = not chatVisible
	showChat(chatVisible)
	if chatVisible then
		outputChatBox("Chat activado.", 0, 255, 0)
	else
		outputChatBox("Chat ocultado.", 255, 100, 0)
	end
end)
