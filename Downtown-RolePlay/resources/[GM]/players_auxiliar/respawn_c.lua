

local localPlayer = getLocalPlayer()
local updateRestrictionState

addEventHandler( "onClientPlayerDamage", localPlayer,
	function(atacante, weapon, parte, loss)

				if getElementData(source, "account:gmduty") then 
			cancelEvent()
			return 
		end
		if getElementData(source, "jugando") then
			cancelEvent()
			return
		end
		if getElementData(source, "muerto") and atacante then 
			cancelEvent()
			return 
		end
		if getElementData(source, "tjail") and atacante then 
			cancelEvent()
			return 
		end
		if getElementData(source, "ajail") and atacante then 
			cancelEvent()
			return 
		end
		if getElementData(source, "cjail") and atacante then 
			cancelEvent()
			return 
		end

		if getElementData(source, "inPaintball") and atacante then 
			cancelEvent()
			return 
		end
		
		if weapon and tonumber(weapon) == 37 then 
			if tonumber(getElementHealth(source)) > 3 then
				return
			else
				cancelEvent()
				if not getElementData(getLocalPlayer(), "muertoQuemado") == true then
					setElementData(getLocalPlayer(), "muertoQuemado", true)
					triggerServerEvent("onSufrirAtaque", source, atacante, weapon, parte, true)
					setTimer(setElementData, 5000, 1, getLocalPlayer(), "muertoQuemado", false)
				end
			end                             
		else
			if weapon and tonumber(weapon) == 54 then
				if tostring(loss) == "100" and getElementDimension(getLocalPlayer()) > 0 then
					cancelEvent()
					triggerServerEvent("onDesbugAlCaerINT", source)
					return
				elseif tonumber(loss) > tonumber(getElementHealth(getLocalPlayer())) then
					cancelEvent()
					triggerServerEvent("onSufrirAtaque", source, atacante, weapon, parte, true)
				else
					triggerServerEvent("onSufrirAtaque", source, atacante, weapon, parte, false)
				end
			else
				cancelEvent()
				if weapon and tonumber(weapon) == 53 then 
					-- Muerto por agua.
					if getElementModel(source) ~= 279 and not getElementData(source, "muertoPorAhogamiento") == true then
						setElementData(source, "muertoPorAhogamiento", true)
						triggerServerEvent("onSufrirAtaque", source, atacante, weapon, parte, true)
						setTimer(setElementData, 3000, 1, source, "muertoPorAhogamiento", false)
					end
					return
				end
				triggerServerEvent("onSufrirAtaque", source, atacante, weapon, parte, false)
			end
		end
		updateRestrictionState()
	end
)





local respawnKeys = { 'F6' }
local respawnWait = true
local screenX, screenY = guiGetScreenSize( )

local RESTRICTED_CONTROLS = {
	"jump", "sprint", "forwards", "backwards", "left", "right", "fire", "aim_weapon", "crouch",
	"next_weapon", "previous_weapon", "vehicle_fire", "vehicle_secondary_fire",
	"enter_exit", "enter_passenger", "action", "walk",
}

local restrictionMode = nil
local restrictionTimer = nil
local RESTRICTION_CHECK_MS = 200

local function setRestrictedControls( locked )
	for _, control in ipairs( RESTRICTED_CONTROLS ) do
		toggleControl( control, not locked )
		if locked then
			setPedControlState( localPlayer, control, false )
		end
	end
	if locked then
		if not isElementFrozen( localPlayer ) then
			setElementFrozen( localPlayer, true )
		end
		if getElementData( localPlayer, "muerto" ) == true and not getElementData( localPlayer, "recogido" ) then
			local block, anim = getPedAnimation( localPlayer )
			if block ~= "crack" or anim ~= "crckidle4" then
				setPedAnimation( localPlayer, "crack", "crckidle4", -1, true, false, false, true )
			end
		end
	else
		if isElementFrozen( localPlayer ) then
			setElementFrozen( localPlayer, false )
		end
	end
end

local function getRestrictionMode()
	local facturaAbierta = getElementData( localPlayer, "facturaSuraAbierta" ) == true
	local recogido = getElementData( localPlayer, "recogido" )
	local desmayoHambre = getElementData( localPlayer, "desmayoPorHambre" ) == true
	local herido = getElementData( localPlayer, "muerto" ) == true
	local enPaintball = getElementData( localPlayer, "jugando" ) == true
	local caidoPaintball = getElementData( localPlayer, "paintballCaido" ) == true
	local vida = getElementHealth( localPlayer )

	if enPaintball then
		if caidoPaintball then
			return "paintball_down"
		end
		return nil
	end

	if ( vida <= 1 or desmayoHambre or herido ) and not recogido and not facturaAbierta then
		return "injured"
	end

	if facturaAbierta then
		return "factura"
	end

	return nil
end

local function stopRestrictionLoop()
	if restrictionTimer and isTimer( restrictionTimer ) then
		killTimer( restrictionTimer )
	end
	restrictionTimer = nil
end

updateRestrictionState = function()
	local mode = getRestrictionMode()

	if mode ~= restrictionMode then
		restrictionMode = mode
		setRestrictedControls( mode ~= nil )
	elseif mode then
		-- Reaplicar: otros recursos (anims, etc.) pueden reactivar salto/disparo.
		setRestrictedControls( true )
	end

	if mode == "paintball_down" then
		if getElementData( localPlayer, "paintballEnSpect" ) == true then
			if getElementAlpha( localPlayer ) ~= 0 then
				setElementAlpha( localPlayer, 0 )
			end
		end
	elseif mode == nil and restrictionTimer then
		stopRestrictionLoop()
		return
	end

	if mode and not restrictionTimer then
		restrictionTimer = setTimer( updateRestrictionState, RESTRICTION_CHECK_MS, 0 )
	end
end

local function onRestrictionDataChange( dataName )
	if dataName == "muerto"
		or dataName == "desmayoPorHambre"
		or dataName == "recogido"
		or dataName == "facturaSuraAbierta"
		or dataName == "jugando"
		or dataName == "paintballCaido"
		or dataName == "paintballEnSpect" then
		updateRestrictionState()
	end
end

addEventHandler( "onClientElementDataChange", localPlayer, onRestrictionDataChange )

addEventHandler( "onClientResourceStart", resourceRoot, function()
	stopRestrictionLoop()
	restrictionMode = nil
	updateRestrictionState()
end )

addEventHandler( "onClientResourceStop", resourceRoot, function()
	stopRestrictionLoop()
	setRestrictedControls( false )
	restrictionMode = nil
end )

function drawRespawnText( )
	local text = "Pulsa '" .. respawnKeys[1] .. "' para reaparecer"
	if respawnWait then
		local diff = respawnWait - getTickCount( )
		if getElementData(getLocalPlayer(), "reduccNOMD") == 1 then
			setElementData(getLocalPlayer(), "reduccNOMD", 2)
			respawnWait = respawnWait - 300000
		end
		if diff >= 0 then
			text = ( "¡Estás muerto/a, esperá %.1f segundos para reaparecer!" ):format( diff / 1000 )
		else
			-- check if the player presses a control, wouldn't be caught by SA as the key is down
			for key, value in ipairs( respawnKeys ) do
				if getKeyState( value ) then
					requestRespawn( )
					break
				end
			end
		end
	
		-- draw the text
		dxDrawText(text, 5, 545, screenX, screenY, tocolor( 0, 0, 0, 255 ), 1.1, "pricedown", "center", "center")
		dxDrawText(text, 0, 550, screenX, screenY, tocolor( 255, 255, 255, 255 ), 1.1, "pricedown", "center", "center")
	end
end
        

function requestRespawn( )
	removeEventHandler( "onClientRender", root, drawRespawnText )
	triggerServerEvent( "onPlayerRespawn", localPlayer )
end

-- Animación de desmayo en jugadores cercanos (solo cuando hay heridos)
local downedAnimTimer = nil

local function stopDownedAnimLoop()
	if downedAnimTimer and isTimer( downedAnimTimer ) then
		killTimer( downedAnimTimer )
	end
	downedAnimTimer = nil
end

local function updateDownedAnimations()
	local hasDowned = false
	for _, player in ipairs( getElementsByType( "player" ) ) do
		if isElement( player )
			and player ~= localPlayer
			and not getElementData( player, "jugando" )
			and getElementHealth( player ) <= 1
			and not getElementData( player, "recogido" ) then
			hasDowned = true
			local block, anim = getPedAnimation( player )
			if not block and not anim then
				setPedAnimation( player, "crack", "crckidle2", -1, true, false, false )
			end
		end
	end
	if not hasDowned then
		stopDownedAnimLoop()
	end
end

local function ensureDownedAnimLoop()
	if downedAnimTimer and isTimer( downedAnimTimer ) then
		return
	end
	downedAnimTimer = setTimer( updateDownedAnimations, 1000, 0 )
end

addEventHandler( "onClientElementDataChange", root, function( dataName )
	if getElementType( source ) ~= "player" or source == localPlayer then
		return
	end
	if dataName == "muerto" or dataName == "recogido" or dataName == "jugando" then
		ensureDownedAnimLoop()
	end
end )

addEventHandler( "onClientResourceStop", resourceRoot, function()
	stopDownedAnimLoop()
end )

addCommandHandler( "checkpaintball", function()
    local estado = getElementData(localPlayer, "inPaintball")
    if estado then
        outputChatBox("✅ Tienes la data 'inPaintball' activa.", 0, 255, 0)
    else
        outputChatBox("❌ No tienes la data 'inPaintball' activa.", 255, 0, 0)
    end
end )




function getArmasDelJugador()
    local armas = {}
    for i = 1, 12 do
        local weapon = getPedWeapon(localPlayer, i)
        local ammo = getPedTotalAmmo(localPlayer, i)
        if weapon and weapon > 0 and ammo > 0 then
            table.insert(armas, {weapon = weapon, ammo = ammo})
        end
    end
    return armas
end
