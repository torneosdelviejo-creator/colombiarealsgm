--[[
	Comandos /szsky y /sky
]]

local cmd = (CONFIG and CONFIG.command) or "szsky"
local PERIODS = {
	night = true, dawn = true, morning = true, day = true,
	golden = true, sunset = true, bluehour = true,
}

local function handleSkyCommand(arg1, arg2)
	arg1 = arg1 and string.lower(tostring(arg1)) or nil
	arg2 = arg2 and string.lower(tostring(arg2)) or nil

	if not arg1 or arg1 == "toggle" then
		local st = SzSky_GetState()
		SzSky_SetEnabled(not st.enabled)
		return
	end
	if arg1 == "on" then SzSky_SetEnabled(true) return end
	if arg1 == "off" then SzSky_SetEnabled(false) return end

	if arg1 == "low" or arg1 == "medium" or arg1 == "high" or arg1 == "hd" then
		SzSky_SetQuality(arg1)
		if not SzSky_GetState().enabled then SzSky_SetEnabled(true) end
		return
	end

	if PERIODS[arg1] then SzSky_Preview(arg1) return end
	if arg1 == "next" then SzSky_PreviewNext() return end
	if arg1 == "auto" then SzSky_PreviewAuto() return end

	if arg1 == "preview" then
		if not arg2 or arg2 == "next" then SzSky_PreviewNext()
		elseif PERIODS[arg2] then SzSky_Preview(arg2)
		elseif arg2 == "auto" or arg2 == "off" then SzSky_PreviewAuto()
		else outputChatBox("Franjas: night dawn morning day golden sunset bluehour", 180, 180, 180) end
		return
	end

	if arg1 == "status" then
		local st = SzSky_GetState()
		outputChatBox(("[sz_sky] on=%s q=%s period=%s stars=%s"):format(
			tostring(st.enabled), tostring(st.quality), tostring(st.period), tostring(st.stars)
		), 200, 220, 255)
		return
	end

	outputChatBox("/" .. cmd .. " night|day|next|auto | low|medium|high|hd", 180, 180, 180)
end

addCommandHandler(cmd, function(_, a, b) handleSkyCommand(a, b) end)
addCommandHandler("sky", function(_, a, b) handleSkyCommand(a, b) end)
