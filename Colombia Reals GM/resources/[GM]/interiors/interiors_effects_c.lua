--[[ Efectos visuales al entrar/salir de interiores (fade + radar) ]]

addEvent( "interiors:transition", true )

local FADE_MS = 0.35
local transitionBusy = false

local function playTransitionSound( isEntering )
	if isEntering then
		playSoundFrontEnd( 41 )
	else
		playSoundFrontEnd( 42 )
	end
end

addEventHandler( "interiors:transition", root, function( phase, isEntering )
	if phase == "out" then
		transitionBusy = true
		fadeCamera( false, FADE_MS )
		playTransitionSound( isEntering == true )
	elseif phase == "in" then
		fadeCamera( true, FADE_MS )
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
