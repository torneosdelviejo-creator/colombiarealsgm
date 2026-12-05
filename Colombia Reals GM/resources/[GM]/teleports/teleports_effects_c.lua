--[[ Efectos visuales al usar teleports (fade + radar) ]]

addEvent( "teleports:transition", true )

local FADE_MS = 0.35
local transitionBusy = false

addEventHandler( "teleports:transition", root, function( phase, showRadar )
	if phase == "out" then
		transitionBusy = true
		fadeCamera( false, FADE_MS )
		playSoundFrontEnd( 41 )
	elseif phase == "in" then
		fadeCamera( true, FADE_MS )
		playSoundFrontEnd( 42 )
		setTimer( function()
			transitionBusy = false
		end, FADE_MS * 1000 + 50, 1 )
	end
end )

addEventHandler( "onClientResourceStop", resourceRoot, function()
	if transitionBusy then
		fadeCamera( true, 0 )
		transitionBusy = false
	end
end )
