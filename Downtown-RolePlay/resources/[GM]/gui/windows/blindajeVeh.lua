if isElement(localPlayer) then

	addEventHandler( "onClientResourceStart", resourceRoot,
		function()

			local precios = {
				[1] = 500000,
				[2] = 1000000,
				[3] = 1500000,
				[4] = 2000000,
			}
			windows.vehBlindaje = {
				{
					type = "label",
					text = "Blindajes Vehicular",
					font = "default-bold",
					alignX = "center",
				},
				{
					type = "pane",
					panes = {
						{
							image = "images/blindajeVeh.png",
							title = "Blindaje lv1",
							text = "Soporta hasta un 20% más de daños.\nPrecio: $ 500.000 Pesos.",
							wordBreak = true,
							onHover = function( cursor, pos )
								dxDrawRectangle( pos[1], pos[2], pos[3] - pos[1], pos[4] - pos[2], tocolor( unpack( { 75, 75, 75, 140 } ) ) )
							end,
							onClick = function( key )
								if key == 1 then
									if isElement(vehSelected) then
										if getPlayerMoney() >= precios[1] then
											triggerServerEvent('buy:blindajeVeh', vehSelected, 1, precios[1])
										else
											outputChatBox('Dinero insuficiente.', 255, 0, 0)
										end
									end
								end
							end,
						},
						{
							image = "images/blindajeVeh.png",
							title = "Blindaje lv2",
							text = "Soporta hasta un 35% más de daños.\nPrecio: $ 1M De Pesos.",
							wordBreak = true,
							onHover = function( cursor, pos )
								dxDrawRectangle( pos[1], pos[2], pos[3] - pos[1], pos[4] - pos[2], tocolor( unpack( { 75, 75, 75, 140 } ) ) )
							end,
							onClick = function( key )
								if key == 1 then
									if isElement(vehSelected) then
										if getPlayerMoney() >= precios[2] then
											triggerServerEvent('buy:blindajeVeh', vehSelected, 2, precios[2])
										else
											outputChatBox('Dinero insuficiente.', 255, 0, 0)
										end
									end
								end
							end,
						},

						{
							image = "images/blindajeVeh.png",
							title = "Blindaje lv3",
							text = "Soporta hasta un 50% más de daños.\nPrecio: $ 1.5M De Pesos.",
							wordBreak = true,
							onHover = function( cursor, pos )
								dxDrawRectangle( pos[1], pos[2], pos[3] - pos[1], pos[4] - pos[2], tocolor( unpack( { 75, 75, 75, 140 } ) ) )
							end,
							onClick = function( key )
								if key == 1 then
									if isElement(vehSelected) then
										if getPlayerMoney() >= precios[3] then
											triggerServerEvent('buy:blindajeVeh', vehSelected, 3, precios[3])
											iprint('click')
										else
											outputChatBox('Dinero insuficiente.', 255, 0, 0)
										end
									end
								end
							end,
						},

						{
							image = "images/blindajeVeh.png",
							title = "Blindaje lv4",
							text = "Soporta hasta un 70% más de daños.\nPrecio: $ 2M De Pesos.",
							wordBreak = true,
							onHover = function( cursor, pos )
								dxDrawRectangle( pos[1], pos[2], pos[3] - pos[1], pos[4] - pos[2], tocolor( unpack( { 75, 75, 75, 140 } ) ) )
							end,
							onClick = function( key )
								if key == 1 then
									if isElement(vehSelected) then
										if getPlayerMoney() >= precios[4] then
											triggerServerEvent('buy:blindajeVeh', vehSelected, 4, precios[4])
										else
											outputChatBox('Dinero insuficiente.', 255, 0, 0)
										end
									end
								end
							end,
						},

						{
							image = "images/blindajeVeh2.png",
							title = "Remove Blindaje",
							text = "",
							wordBreak = true,
							onHover = function( cursor, pos )
								dxDrawRectangle( pos[1], pos[2], pos[3] - pos[1], pos[4] - pos[2], tocolor( unpack( { 75, 75, 75, 140 } ) ) )
							end,
							onClick = function( key )
								if key == 1 then
									if isElement(vehSelected) then
										triggerServerEvent('remove:blindajeVeh', vehSelected)
									end
								end
							end,
						},
							
						{
							image = "images/mecanico/-2.png",
							title = "Cerrar",
							text = "Haz click aquí para cerrar el panel.",
							wordBreak = true,
							onHover = function( cursor, pos )
								dxDrawRectangle( pos[1], pos[2], pos[3] - pos[1], pos[4] - pos[2], tocolor( unpack( { 255, 75, 75, 50 } ) ) )
							end,
							onClick = function( key )
								if key == 1 then
									hide()
									--toggleAllControls(true)
									setElementData(localPlayer, "nocursor", nil)
								end
							end,
						}
					}
				}
			}

		end
	)

	
	local sx, sy = guiGetScreenSize(  )
	local blindajeRenderAttached = false

	local function renderBlindajeHud()
		local veh = getPedOccupiedVehicle( localPlayer )
		if not isElement( veh ) then
			if blindajeRenderAttached then
				removeEventHandler( "onClientRender", getRootElement(), renderBlindajeHud )
				blindajeRenderAttached = false
			end
			return
		end

		local tab = getElementData(veh, 'BlindajeVehicular')
		if getVehicleOccupant(veh) == localPlayer and tab then
			dxDrawText('Blindaje '..tostring(math.ceil(100*(tab[2]/tab[3])))..'%', sx*0.8, sy*0.95, 0, 0, tocolor( 255,255,255 ), 1, 'default-bold')
		elseif blindajeRenderAttached and not tab then
			removeEventHandler( "onClientRender", getRootElement(), renderBlindajeHud )
			blindajeRenderAttached = false
		end
	end

	local function syncBlindajeHud()
		local veh = getPedOccupiedVehicle( localPlayer )
		local need = isElement( veh )
			and getVehicleOccupant( veh ) == localPlayer
			and getElementData( veh, 'BlindajeVehicular' )
		if need and not blindajeRenderAttached then
			addEventHandler( "onClientRender", getRootElement(), renderBlindajeHud )
			blindajeRenderAttached = true
		elseif not need and blindajeRenderAttached then
			removeEventHandler( "onClientRender", getRootElement(), renderBlindajeHud )
			blindajeRenderAttached = false
		end
	end

	addEventHandler( "onClientVehicleEnter", root, function( player, seat )
		if player == localPlayer and seat == 0 then
			syncBlindajeHud()
		end
	end )
	addEventHandler( "onClientVehicleExit", root, function( player )
		if player == localPlayer then
			syncBlindajeHud()
		end
	end)
	addEventHandler( "onClientElementDataChange", root, function( dataName )
		if dataName == "BlindajeVehicular" and getElementType( source ) == "vehicle" then
			local veh = getPedOccupiedVehicle( localPlayer )
			if veh == source then
				syncBlindajeHud()
			end
		end
	end)
	addEventHandler( "onClientResourceStart", resourceRoot, syncBlindajeHud )

	addEvent('showBlindajeVeh', true)
	addEventHandler('showBlindajeVeh', root,
		function(element)
			if not isElement(element) or getElementType(element) ~= "vehicle" then return end
			vehSelected = element

			if exports.gui:getShowing() then
				hide()
			end

			if MecaDX and MecaDX.open then
				MecaDX.open("armor", element)
				return
			end
			show('vehBlindaje')
		end
	)
else

	addEventHandler( "onElementDataChange", getRootElement(),
		function(key, old, new)
			if key == 'BlindajeVehicular' then
				if new and new[2] <= 0 then
					setElementData( source, 'BlindajeVehicular', false)
					removeElementData( source, 'BlindajeVehicular')
				end
			end
		end
	)

	local HP = {}
	local blindados = {}

	local function actualizarBlindado(vehicle, tab)
		if type(tab) == "table" and tonumber(tab[2]) and tab[2] > 0 then
			blindados[vehicle] = true
		else
			blindados[vehicle] = nil
			HP[vehicle] = nil
		end
	end

	for _, v in ipairs(getElementsByType('vehicle')) do
		actualizarBlindado(v, getElementData(v, 'BlindajeVehicular'))
	end

	addEventHandler( "onElementDataChange", root,
		function(key, old, new)
			if key == 'BlindajeVehicular' and getElementType(source) == "vehicle" then
				actualizarBlindado(source, getElementData(source, 'BlindajeVehicular'))
			end
		end
	)

	addEventHandler( "onElementDestroy", root,
		function()
			if blindados[source] or HP[source] then
				blindados[source] = nil
				HP[source] = nil
			end
		end
	)

	setTimer(
		function()
			for v in pairs(blindados) do
				local tab = isElement(v) and getElementData(v, 'BlindajeVehicular')
				if not isElement(v) then
					blindados[v] = nil
					HP[v] = nil
				elseif tab then	
					if tab[2] > 0 then

						if not HP[v] then
							HP[v] = getElementHealth( v )
						end

						if HP[v] ~= getElementHealth( v ) then

							if HP[v] > getElementHealth( v ) then

								local loss = HP[v] - getElementHealth( v )
								tab[2] = tab[2] - loss

								if tab[2] <= 0 then
									setElementHealth(v, getElementHealth( v ) - math.abs(tab[2]))
								else
									setElementHealth(v, getElementHealth( v ) + loss)
								end

								setElementData(v, 'BlindajeVehicular', tab)
							end

							HP[v] = getElementHealth( v )
						end

					end
				end
			end
		end
	,50,0)

	addEvent('buy:blindajeVeh', true)
	addEvent('remove:blindajeVeh', true)
	addEvent('blindajeVeh:openFromMaletero', true)
	
	local lvl = {
		[1] = 200*2,
		[2] = 350*2,
		[3] = 500*2,
		[4] = 700*2,
	}

	addEventHandler('buy:blindajeVeh', root,
		function(num, price)
			if not client or getElementType(source) ~= "vehicle" then
				return
			end
			if not exports.factions:isPlayerInFaction(client, 3) then
				outputChatBox("No eres mecánico.", client, 255, 0, 0)
				return
			end
			num = tonumber(num)
			price = tonumber(price)
			if not num or not lvl[num] or not price or price <= 0 then
				return
			end
			if getPlayerMoney(client) < price then
				outputChatBox('Dinero insuficiente.', client, 255, 0, 0)
				return
			end
			if exports.players:takeMoney(client, price) then
				setElementData(source, 'BlindajeVehicular', {num, lvl[num], lvl[num]})
				outputChatBox('> Blindaje aplicado con exito!', client, 0, 255, 0)
			end
		end
	)

	addEventHandler('remove:blindajeVeh', root,
		function()
			if not client or getElementType(source) ~= "vehicle" then
				return
			end
			if not exports.factions:isPlayerInFaction(client, 3) then
				return
			end
			if getElementData(source, 'BlindajeVehicular') then
				removeElementData(source, 'BlindajeVehicular')
				outputChatBox('> Blindaje removido con exito!', client, 0, 255, 0)
			end
		end
	)

	addEventHandler('blindajeVeh:openFromMaletero', root,
		function()
			local player = client or source
			if not isElement(player) or getElementType(player) ~= "player" then return end
			if getPedOccupiedVehicle(player) then
				outputChatBox("Debes estar a pie para usar el panel de blindaje.", player, 255, 0, 0)
				return
			end
			if not exports.factions:isPlayerInFaction(player, 3) then
				outputChatBox("No perteneces a la faccion mecanica.", player, 255, 0, 0)
				return
			end

			local vehicleID = tonumber(getElementData(player, "mid"))
			if not vehicleID then
				outputChatBox("No se detecto un vehiculo seleccionado.", player, 255, 0, 0)
				return
			end

			local veh = exports.vehicles:getVehicle(vehicleID)
			if not isElement(veh) then
				outputChatBox("No se encontro el vehiculo para blindar.", player, 255, 0, 0)
				return
			end

			local ex, ey, ez = getElementPosition(veh)
			local px, py, pz = getElementPosition(player)
			if getDistanceBetweenPoints3D(ex, ey, ez, px, py, pz) > 4 then
				outputChatBox("Debes estar cerca del vehiculo para blindarlo.", player, 255, 0, 0)
				return
			end

			setElementData(player, "meca:armorVeh", veh, false)
			triggerClientEvent(player, 'showBlindajeVeh', player, veh)
		end
	)

	local dbC = dbConnect( "sqlite", "blindaje.db" )
	addEventHandler('onVehicleLogin', root,
		function(id)
			if id then
				
				local qh = dbQuery( dbC, "SELECT * FROM info WHERE id=?", tostring(id))
				if qh then
					local resultado = dbPoll( qh, -1 )
					if #resultado == 1 then

						setElementData(source, 'BlindajeVehicular', fromJSON(resultado[1].value))
						dbFree(dbExec(dbC, 'delete FROM info WHERE id=?', tostring(id)))

					end
				end
			end
		end
	)

	addEventHandler('onVehicleLogout', root,
		function(id)
			if id then
				local tab = getElementData(source, 'BlindajeVehicular')
				if tab then
					dbFree(dbExec( dbC, "INSERT INTO info VALUES (?,?)", tostring(id), toJSON(tab)))
				end
			end
		end
	)
end