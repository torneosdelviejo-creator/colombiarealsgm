--[[
Copyright (c) 2010 MTA: Paradise
Copyright (c) 2020 DownTown RolePlay
Copyright (c) 2017 Downtown Roleplay
]]

local fuelRoot
local fuelStation
local screenX, screenY = guiGetScreenSize( )
local refilling = 0
local xfuel = false
local tick = false
local fuelRenderAdded = false
local fuelPrice = tonumber(FUEL_PRICE_PER_PERCENT) or 75000
local fontFuel =
    dxCreateFont(
        "Roboto-Bold.ttf",
        11,
        false,
        "cleartype"
    )
	function dxDrawRoundedRectangle(x, y, w, h, color, radius)

    radius = radius or 8

    dxDrawRectangle(
        x + radius,
        y,
        w - radius * 2,
        h,
        color
    )

    dxDrawRectangle(
        x,
        y + radius,
        radius,
        h - radius * 2,
        color
    )

    dxDrawRectangle(
        x + w - radius,
        y + radius,
        radius,
        h - radius * 2,
        color
    )

    dxDrawCircle(
        x + radius,
        y + radius,
        radius,
        180,
        270,
        color,
        color
    )

    dxDrawCircle(
        x + w - radius,
        y + radius,
        radius,
        270,
        360,
        color,
        color
    )

    dxDrawCircle(
        x + w - radius,
        y + h - radius,
        radius,
        0,
        90,
        color,
        color
    )

    dxDrawCircle(
        x + radius,
        y + h - radius,
        radius,
        90,
        180,
        color,
        color
    )

end
-------------------------------------------------
-- ICONO GASOLINERAS
-------------------------------------------------

local fuelIcons = {}
local fuelIconPositions = {}
local fuelIconRenderAdded = false
local fuelIconScanTimer = nil
local nearbyFuelIcons = {}
local FUEL_ICON_SCAN_MS = 500
local FUEL_ICON_RANGE = 30

local iconTexture =
    dxCreateTexture(
        "img.png",
        "argb",
        true,
        "clamp"
    )

local function isPlayerDrivingVehicle()
	local veh = getPedOccupiedVehicle( localPlayer )
	return veh and getVehicleOccupant( veh ) == localPlayer
end

local drawFuelIcons
local stopFuelIconDraw

stopFuelIconDraw = function()
	removeEventHandler( "onClientRender", root, drawFuelIcons )
	fuelIconRenderAdded = false
	nearbyFuelIcons = {}
end

drawFuelIcons = function()
	if not isPlayerDrivingVehicle() then
		stopFuelIconDraw()
		return
	end

	if not isElement( iconTexture ) or #nearbyFuelIcons == 0 then
		return
	end

	local cx, cy, cz = getCameraMatrix()

	for i = 1, #nearbyFuelIcons do
		local pos = nearbyFuelIcons[i]
		local distance = getDistanceBetweenPoints3D( pos.x, pos.y, pos.z, cx, cy, cz )

		if distance <= FUEL_ICON_RANGE then
			local sx, sy = getScreenFromWorldPosition( pos.x, pos.y, pos.z + 1.2 )

			if sx and sy then
				local scale = math.max( 0.5, 1 - ( distance / 35 ) )
				local width = 180 * scale
				local height = 90 * scale

				dxDrawImage(
					sx - width / 2,
					sy - height / 2,
					width,
					height,
					iconTexture,
					0, 0, 0,
					tocolor( 255, 255, 255, 255 )
				)
			end
		end
	end
end

local function startFuelIconDraw()
	if fuelIconRenderAdded then
		return
	end
	removeEventHandler( "onClientRender", root, drawFuelIcons )
	addEventHandler( "onClientRender", root, drawFuelIcons )
	fuelIconRenderAdded = true
end

local function scanNearFuelIcons()
	if #fuelIconPositions == 0 or not isElement( localPlayer ) or not isPlayerDrivingVehicle() then
		stopFuelIconDraw()
		return
	end

	local px, py, pz = getElementPosition( localPlayer )
	local found = {}

	for i = 1, #fuelIconPositions do
		local pos = fuelIconPositions[i]
		if getDistanceBetweenPoints3D( pos.x, pos.y, pos.z, px, py, pz ) <= FUEL_ICON_RANGE + 8 then
			found[#found + 1] = pos
		end
	end

	if #found > 0 then
		nearbyFuelIcons = found
		startFuelIconDraw()
	else
		stopFuelIconDraw()
	end
end

local function onFuelIconVehicleChange()
	if isPlayerDrivingVehicle() then
		scanNearFuelIcons()
	else
		stopFuelIconDraw()
	end
end

addEventHandler( "onClientVehicleEnter", localPlayer, onFuelIconVehicleChange )
addEventHandler( "onClientVehicleExit", localPlayer, onFuelIconVehicleChange )

-- Reforma del DX realizada el 17/10/2017
local function renderFuelStation()

    local vehicle =
        getPedOccupiedVehicle(
            localPlayer
        )

    if vehicle
    and getVehicleOccupant(vehicle) == localPlayer
    and doesVehicleHaveFuel(vehicle) then

        local fuel =
            xfuel
            or
            getElementData(
                vehicle,
                "fuel"
            )

        -------------------------------------------------
        -- PANEL
        -------------------------------------------------

        local panelW =
            420

        local panelH =
            230

        local panelX =
            (screenX - panelW) / 2

        local panelY =
            (screenY - panelH) / 2

        -------------------------------------------------
        -- SOMBRA
        -------------------------------------------------

        dxDrawRoundedRectangle(

            panelX + 4,

            panelY + 4,

            panelW,

            panelH,

            tocolor(
                0,
                0,
                0,
                120
            ),

            8

        )

        -------------------------------------------------
        -- FONDO
        -------------------------------------------------

        dxDrawRoundedRectangle(

            panelX,

            panelY,

            panelW,

            panelH,

            tocolor(
                18,
                18,
                18,
                235
            ),

            8

        )

        -------------------------------------------------
        -- HEADER
        -------------------------------------------------

        dxDrawRoundedRectangle(

            panelX,

            panelY,

            panelW,

            40,

            tocolor(
                35,
                35,
                35,
                255
            ),

            8

        )

        dxDrawText(

            "ESTACION DE SERVICIO",

            panelX,

            panelY,

            panelX + panelW,

            panelY + 40,

            tocolor(
                255,
                255,
                255,
                255
            ),

            1,

            fontFuel,

            "center",

            "center"

        )

        -------------------------------------------------
        -- NOMBRE
        -------------------------------------------------

        local stationName =
            getElementData(
                fuelStation,
                "name"
            )
            or
            "Estacion"

        dxDrawText(

            stationName,

            panelX,

            panelY + 55,

            panelX + panelW,

            panelY + 80,

            tocolor(
                180,
                180,
                180,
                255
            ),

            1,

            fontFuel,

            "center",

            "top"

        )

        -------------------------------------------------
        -- COMBUSTIBLE
        -------------------------------------------------

        local totalFuel =
            fuel + refilling

        dxDrawText(

            "Combustible: "
            ..
            totalFuel
            ..
            "%",

            panelX,

            panelY + 90,

            panelX + panelW,

            panelY + 115,

            tocolor(
                255,
                255,
                255,
                255
            ),

            1,

            fontFuel,

            "center",

            "top"

        )

        -------------------------------------------------
        -- BARRA
        -------------------------------------------------

        dxDrawRoundedRectangle(

            panelX + 40,

            panelY + 125,

            340,

            24,

            tocolor(
                45,
                45,
                45,
                255
            ),

            6

        )

        dxDrawRoundedRectangle(

            panelX + 40,

            panelY + 125,

            math.max(
                10,
                340 * (totalFuel / 100)
            ),

            24,

            tocolor(
                40,
                180,
                90,
                255
            ),

            6

        )

        -------------------------------------------------
        -- MENSAJE
        -------------------------------------------------

        local message =
            "Mantén ESPACIO para repostar"

        local color =
            tocolor(
                120,
                255,
                120,
                255
            )

        if getVehicleEngineState(vehicle) then

            refilling = 0

            message =
                "Apaga el motor para repostar"

            color =
                tocolor(
                    255,
                    100,
                    100,
                    255
                )

        end

        dxDrawText(

            message,

            panelX,

            panelY + 165,

            panelX + panelW,

            panelY + 190,

            color,

            1,

            fontFuel,

            "center",

            "center"

        )

        -------------------------------------------------
        -- PRECIO
        -------------------------------------------------

        if refilling > 0 then

            dxDrawText(

                "Precio: $"
                ..
                math.ceil(
                    refilling * fuelPrice
                ),

                panelX,

                panelY + 195,

                panelX + panelW,

                panelY + 220,

                tocolor(
                    255,
                    255,
                    255,
                    255
                ),

                1,

                fontFuel,

                "center",

                "center"

            )

        end

        -------------------------------------------------
        -- LOGICA
        -------------------------------------------------

        if not getVehicleEngineState(vehicle) then

            if getTickCount() - tick > 160 then

                tick =
                    getTickCount()

                if getKeyState("space")
                and refilling + fuel < 100
                and math.ceil(refilling * fuelPrice) <= getPlayerMoney() then

                    refilling =
                        refilling + 1

                    if fuel + refilling >= 100 then

                        triggerServerEvent(
                            "vehicles:fill",
                            fuelStation,
                            refilling
                        )

                        xfuel =
                            fuel + refilling

                        refilling = 0

                    end

                elseif not getKeyState("space")
                and refilling > 0
                and fuel + refilling <= 100 then

                    triggerServerEvent(
                        "vehicles:fill",
                        fuelStation,
                        refilling
                    )

                    xfuel =
                        fuel + refilling

                    refilling = 0

                end

            end

        end

    end

end
local fuelDataHandlerVehicle = nil

local function onVehicleFuelChange( name )
	if name == "fuel" then
		xfuel = false
	end
end

local function bindFuelDataHandler( vehicle )
	if fuelDataHandlerVehicle and isElement( fuelDataHandlerVehicle ) then
		removeEventHandler( "onClientElementDataChange", fuelDataHandlerVehicle, onVehicleFuelChange )
	end
	fuelDataHandlerVehicle = vehicle
	if vehicle then
		addEventHandler( "onClientElementDataChange", vehicle, onVehicleFuelChange )
	end
end

addEventHandler( "onClientVehicleEnter", localPlayer,
	function( vehicle, seat )
		if seat == 0 then
			bindFuelDataHandler( vehicle )
		end
	end
)

addEventHandler( "onClientVehicleExit", localPlayer,
	function( vehicle, seat )
		if seat == 0 then
			bindFuelDataHandler( nil )
		end
	end
)

addEventHandler( "onClientResourceStart", resourceRoot,
	function( )
		fuelRoot = getElementsByType( "fuelpoint" )[ 1 ]
		if fuelRoot then

    fuelIcons =
        getElementChildren(
            fuelRoot
        )

    fuelIconPositions = {}
    for i = 1, #fuelIcons do
        local col = fuelIcons[i]
        if isElement( col ) then
            local x, y, z = getElementPosition( col )
            fuelIconPositions[#fuelIconPositions + 1] = { x = x, y = y, z = z }
        end
    end

end
		if fuelRoot then
			addEventHandler( "onClientColShapeHit", fuelRoot,
				function( element )
					if element == getLocalPlayer( ) then
						fuelStation = source
						tick = getTickCount( )
						if not fuelRenderAdded then
							addEventHandler( "onClientRender", root, renderFuelStation )
							fuelRenderAdded = true
						end
					end
				end
			)
			
			addEventHandler( "onClientColShapeLeave", fuelRoot,
				function( element )
					if element == getLocalPlayer( ) then
						if fuelRenderAdded then
							removeEventHandler( "onClientRender", root, renderFuelStation )
							fuelRenderAdded = false
						end
						xfuel = nil
						fuelStation = nil
					end
				end
			)
		else
			outputDebugString( "No fuelRoot", 1 )
		end

		local veh = getPedOccupiedVehicle( localPlayer )
		if veh and getVehicleOccupant( veh ) == localPlayer then
			bindFuelDataHandler( veh )
		end

		stopFuelIconDraw()
		if fuelIconScanTimer and isTimer( fuelIconScanTimer ) then
			killTimer( fuelIconScanTimer )
		end
		fuelIconScanTimer = setTimer( scanNearFuelIcons, FUEL_ICON_SCAN_MS, 0 )
	end
)

addEventHandler( "onClientResourceStop", resourceRoot,
	function()
		stopFuelIconDraw()
		if fuelIconScanTimer and isTimer( fuelIconScanTimer ) then
			killTimer( fuelIconScanTimer )
		end
		fuelIconScanTimer = nil
		bindFuelDataHandler( nil )
	end
)