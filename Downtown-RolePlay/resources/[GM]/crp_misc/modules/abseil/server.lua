function abseilStart()
	if client and client ~= source then
		return
	end
	if getElementData(source,"abseiling") == "" then
		local veh = getPedOccupiedVehicle(source)
		if veh then
			if getVehicleType(veh) == "Helicopter" then
				local seat = getPedOccupiedVehicleSeat(source)
				setElementData(source,"abseiling",tostring(seat))
				setElementData(source,"abseilspeed",-0.25)
				
				removePedFromVehicle(source)
				
				--setVehicleDoorState(veh,seat+2,4)
				setVehicleDoorOpenRatio(veh,seat+2,1,500)
				
				local ped = createPed(0,0,0,0)
				warpPedIntoVehicle(ped,veh,seat)
				
				setElementData(source,"abseilped",ped)
				setElementData(ped,"isabseilped",true)
				
				triggerClientEvent("doStartAbseil",source,veh,seat,ped)
				
				setTimer(abseil,3400,1,source,veh,seat,ped)
			end
		end
	end
end
addEvent("doStartPlayerAbseil",true)
addEventHandler("doStartPlayerAbseil",getRootElement(),abseilStart)

function abseilCancel()
	if getElementData(source,"abseiling") == "true" then
		local ped = getElementData(source,"abseilped")
		triggerClientEvent("doCancelAbseil",source)
		if isElement(ped) and getPedOccupiedVehicleSeat(ped) == 0 then
			triggerClientEvent("doAddVehicleToWatch",getPedOccupiedVehicle(ped))
		elseif isElement(ped) and getElementData(ped,"isabseilped") == true then
			destroyElement(ped)
		end
	end
end
addEvent("doCancelPlayerAbseil",true)
addEventHandler("doCancelPlayerAbseil",getRootElement(),abseilCancel)

function abseil(player,veh,seat,ped)
	setElementData(player,"abseiling","true")
	detachElements(player,ped)
end

function possetting(x,y,z)
	if not client or client ~= source then
		return
	end
	local abseilState = getElementData(source, "abseiling")
	if not abseilState or abseilState == false then
		return
	end
	x, y, z = tonumber(x), tonumber(y), tonumber(z)
	if not x or not y or not z then
		return
	end
	local px, py, pz = getElementPosition(source)
	if getDistanceBetweenPoints3D(px, py, pz, x, y, z) > 30 then
		return
	end
	setElementPosition(source, x, y, z)
	setPedAnimation(source, "ped", "abseil", -1, false, false, false)
	local vx, vy, vz = getElementVelocity(source)
	setElementVelocity(source, vx, vy, -0.35)
end
addEvent("doSetPos",true)
addEventHandler("doSetPos",getRootElement(),possetting)

function stopAbseilAnimation(ped)
	setPedAnimation(source)
	if isElement(ped) and getPedOccupiedVehicleSeat(ped) == 0 then
		if getElementData(ped,"isabseilped") == true then
			triggerClientEvent("doAddVehicleToWatch",getPedOccupiedVehicle(ped))
		end
	elseif isElement(ped) and getElementData(ped,"isabseilped") == true then
		destroyElement(ped)
	end
end
addEvent("doForceStopAbseiling",true)
addEventHandler("doForceStopAbseiling",getRootElement(),stopAbseilAnimation)

function deletePiltoDummy()
	local ped = getVehicleOccupant(source,0)
	if ped then
		if getElementData(ped,"isabseilped") == true then
			destroyElement(getVehicleOccupant(source,0))
			triggerClientEvent("doRemoveVehicleToWatch",source)
		end
	end
end
addEvent("doRemovePilotDummy",true)
addEventHandler("doRemovePilotDummy",getRootElement(),deletePiltoDummy)

function checkForDummiesToDelete()
	local ped = getVehicleOccupant(source,0)
	if ped then
		if getElementType(ped) == "ped" then
			if getElementData(ped,"isabseilped") == true then
				destroyElement(ped)
			end
		end
	end
end
addEventHandler("onVehicleExplode",getRootElement(),checkForDummiesToDelete)