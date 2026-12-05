local weather
local nextWeather
local laterWeather
local delay = 1
local delay2 = 1

local COLOMBIA_UTC_OFFSET = -5
local STATE_XML = "weather_state.xml"
local weatherLocked = false
local savedWeatherId = 0
local savedClearId = 0

local CLEAR_IDS = {
	[0] = true, [1] = true, [2] = true,
	[10] = true, [11] = true, [17] = true, [18] = true,
}

local function getColombiaTime()
	local now = getRealTime()
	local utc = getRealTime(now.timestamp, false)
	local hour = (tonumber(utc.hour) or 0) + COLOMBIA_UTC_OFFSET
	local minute = tonumber(utc.minute) or 0
	while hour < 0 do
		hour = hour + 24
	end
	hour = hour % 24
	return hour, minute
end

local function syncColombiaClock()
	local hour, minute = getColombiaTime()
	setTime(hour, minute)
	setMinuteDuration(1000)
end

local function saveWeatherState()
	local xml = xmlLoadFile(STATE_XML)
	if not xml then
		xml = xmlCreateFile(STATE_XML, "weather")
	end
	if not xml then
		return false
	end
	xmlNodeSetAttribute(xml, "type", tostring(weather or "clear"))
	xmlNodeSetAttribute(xml, "id", tostring(savedWeatherId or 0))
	xmlNodeSetAttribute(xml, "clearId", tostring(savedClearId or 0))
	xmlNodeSetAttribute(xml, "locked", weatherLocked and "1" or "0")
	xmlSaveFile(xml)
	xmlUnloadFile(xml)
	return true
end

local function loadWeatherState()
	local xml = xmlLoadFile(STATE_XML)
	if not xml then
		return false
	end
	weather = xmlNodeGetAttribute(xml, "type") or "clear"
	savedWeatherId = tonumber(xmlNodeGetAttribute(xml, "id")) or 0
	savedClearId = tonumber(xmlNodeGetAttribute(xml, "clearId")) or savedWeatherId or 0
	weatherLocked = xmlNodeGetAttribute(xml, "locked") == "1"
	xmlUnloadFile(xml)
	return true
end

local function broadcastWeather(id)
	id = tonumber(id) or 0
	savedWeatherId = id
	if weather == "clear" then
		savedClearId = id
	end
	setWeather(id)
	setTimer(function()
		triggerClientEvent(root, "onServerChangesWeather", root, id)
	end, 400, 1)
end

local function applyLockedWeather()
	local id = tonumber(savedWeatherId) or 0
	if weather == "clear" and CLEAR_IDS[savedClearId] then
		id = savedClearId
	end
	broadcastWeather(id)
end

-- Function run on resource start to set the weather to a particular type
function startWeather(resource)
	syncColombiaClock()
	if loadWeatherState() and weather then
		nextWeather = weather
		laterWeather = weather
		if weatherLocked then
			applyLockedWeather()
			return
		end
		triggerEvent("onChangeLaterWeatherType", getRootElement())
		triggerEvent("onChangeNextWeatherType", getRootElement())
		setTimer(triggerEvent, 200, 1, "onChangeWeather", getRootElement())
		return
	end

	setWeather(10)
	local choice = math.random(1, 3)
	if choice == 1 then
		weather = "clear"
	elseif choice == 2 then
		weather = "hot"
	else
		weather = "cloudy"
	end
	triggerEvent("onChangeLaterWeatherType", getRootElement())
	triggerEvent("onChangeNextWeatherType", getRootElement())
	triggerEvent("onChangeWeatherType", getRootElement())
	setTimer(triggerEvent, 200, 1, "onChangeWeather", getRootElement())
end
addEventHandler ( "onResourceStart", getResourceRootElement(getThisResource()), startWeather)




-- Function changes the weather type currently being used, and updates the weather
function changeWeatherType()
	
    if client and client ~= source then
        return
    end

	if weatherLocked then
		return
	end
	
	local rand = math.random(1, 10) -- Pick a random number
				
	-- if prediced weather is clear, change next weather
	if(nextWeather == "clear") then
		
		if(rand < 9) then -- 80% chance of it staying clear
			weather = "clear"
		else
			weather = "cloudy"
		end
	
	elseif(nextWeather == "hot") then
	
		if(rand < 8) then -- 70% chance of hot
			weather = "hot"
		elseif(rand == 8 or rand == 9)  then-- 20% chance of clear
			weather = "clear" 
		else					-- 10% chance of cloud
			weather = "cloudy"
		end	
	
	elseif(nextWeather == "cloudy") then
		
		if(rand < 8) then -- 70% chance of cloud
			weather = "cloudy"
		elseif(rand == 8 or rand == 9) then-- 20% chance of clear
			weather = "clear" 
		else					-- 10% chance of rain
			weather = "rain"
		end
		
	elseif(nextWeather == "rain") then
		
		if(rand < 9) then -- 80% chance of rain
			weather = "rain"
		elseif(rand == 8 ) then-- 10% chance of cloud
			weather = "cloudy" 
		else					-- 10% chance of cloud
			weather = "fog"
		end
	
	elseif(nextWeather == "fog" )then
	
		if(rand < 9) then -- 80% chance of fog
			weather = "fog"
		elseif(rand == 8 ) then-- 10% chance of cloud
			weather = "cloudy" 
		else					-- 10% chance of rain
			weather = "rain"
		end
	
	end
	
	local realtime = getRealTime() -- Get the current time since the weather will depend on the time of day
	
	local latertime = realtime.hour
	
	-- Now we have what we want the next weather type to be, but we need to check that this fits in with the time of day.
	if(latertime > 17 or latertime < 9) then  -- if it is night time, and the weater is hot, set it to clear
		if(weather == "hot") then
			weather= "clear"
		end
	end
	
	
	-- We don't want it to be foggy during the day
	if(latertime > 7 and latertime < 20) then
		if(weather == "fog") then
			weather = "cloudy"
		end
	end
	
	delay2 = math.random(-30, 30)
end
addEvent("onChangeWeatherType", false)
addEventHandler("onChangeWeatherType", getRootElement(), changeWeatherType)



-- function changes the next weather, based on the current weather
function changeNextWeatherType()

	local rand = math.random(1, 10)
	
	-- if prediced weather is clear, change next weather
	if(laterWeather == "clear") then
		
		if(rand < 9) then -- 80% chance of it staying clear
			nextWeather = "clear"
		else	
			nextWeather = "cloudy"
		end
	
	elseif(laterWeather == "hot") then
	
		if(rand < 8) then -- 70% chance of hot
			nextWeather = "hot"
		elseif(rand == 8 or rand == 9) then -- 20% chance of clear
			nextWeather = "clear" 
		else					-- 10% chance of cloud
			nextWeather = "cloudy"
		end
	
	elseif(laterWeather == "cloudy") then
		
		if(rand < 8) then -- 70% chance of cloud
			nextWeather = "cloudy"
		elseif(rand == 8 or rand == 9) then -- 20% chance of clear
			nextWeather = "clear" 
		else					-- 10% chance of rain
			nextWeather = "rain"
		end
		
	elseif(laterWeather == "rain") then
		
		if(rand < 9) then -- 80% chance of rain
			nextWeather = "rain"
		elseif(rand == 8 ) then-- 10% chance of cloud
			nextWeather = "cloudy" 
		else					-- 10% chance of cloud
			nextWeather = "fog"
		end
	
	elseif(laterWeather == "fog" )then
	
		if(rand < 9) then -- 80% chance of fog
			nextWeather = "fog"
		elseif(rand == 8 ) then -- 10% chance of cloud
			nextWeather = "cloudy" 
		else					-- 10% chance of rain
			nextWeather = "rain"
		end
	
	end
	
	local realtime = getRealTime() -- Get the current time since the weather will depend on the time of day
				
	local latertime = realtime.hour + 2
	
	-- Now we have what we want the next weather type to be, but we need to check that this fits in with the time of day.
	if(latertime > 17 or latertime < 9) then  -- if it is night time, and the weater is hot, set it to clear
		if(nextWeather == "hot") then
			nextWeather= "clear"
		end
	end
	
		
	-- We don't want it to be foggy during the day
	if(latertime > 7 and latertime < 20) then
		if(nextWeather == "fog") then
			nextWeather = "cloudy"
		end
	end
end
addEvent("onChangeNextWeatherType", false)
addEventHandler ( "onChangeNextWeatherType", getRootElement(), changeNextWeatherType )


-- function changes the later weather, based on the current weather
function changeLaterWeatherType()

	local rand = math.random(1, 10)

	-- if it is currently clear or hot
	if(weather == "clear" or weather == "hot") then-- If the weather is sunny or very hot
			
		if(rand < 4) then -- 30% chance of clear
			laterWeather = "clear"
		elseif(rand == 5 or rand == 6 or rand ==7) then
			laterWeather= "hot" -- 30% chance of hot
		else
			laterWeather = "cloudy" -- 40% chance of clouds
		end
	-- If weather is currently cloudy
	elseif(weather == "cloudy") then 
			
		if(rand < 6) then -- 50% chance of it turning clear
			laterWeather = "clear"
		elseif(rand == 6 or rand == 7) then -- 20% chance of rain
			laterWeather= "rain"
		elseif(rand == 8) then		-- 10% chance of fog
			laterWeather = "fog"
		else
			laterWeather = "cloudy"	-- 20% chance of more clouds
		end
			
	-- if the wather ic currently raining
	elseif(weather == "rain") then -- if it is raining
			
		if(rand < 3) then -- 20% chance of rain again
			laterWeather = "rain"
		elseif(rand == 3 or rand == 4 or rand == 5 or rand == 6 or rand == 7 or  rand == 8) then
			laterWeather = "cloudy" -- 60% chance of clouds
		else
			laterWeather = "fog" -- 20% chance of fog
		end
			
	-- if it is currently foggy
	elseif(weather == "fog") then -- if its foggy
			
		if(rand < 3) then -- 20% chance of rain
			laterWeather = "rain"
		elseif(rand > 3 ) then -- 70% chance of clouds
			laterWeather = "cloudy"
		else		-- 10% chance of more fog
			laterWeather = "fog"
		end
		
	end
	
	local realtime = getRealTime() -- Get the current time since the weather will depend on the time of day
				
	local latertime = realtime.hour + 4
	
		-- Now we have what we want the next weather type to be, but we need to check that this fits in with the time of day.
		if(latertime > 17 or latertime < 9) then  -- if it is night time, and the weater is hot, set it to clear
			if(laterWeather == "hot") then
				laterWeather= "clear"
			end
		end

		
		-- We don't want it to be foggy during the day
		if(latertime > 7 and latertime < 20) then
			if(laterWeather == "fog") then
				laterWeather = "cloudy"
			end
		end
end
addEvent("onChangeLaterWeatherType", false)
addEventHandler ( "onChangeLaterWeatherType", getRootElement(), changeLaterWeatherType )


-- Function looks to see what the current weather type is, and then chooses a weather from that category
local lastAutoWeatherChange = {}

local function pickWeatherId()
	local ID
	if weather == "clear" then
		if CLEAR_IDS[savedClearId] then
			ID = savedClearId
		else
			local rand = math.random(0, 8)
			if rand < 8 then ID = rand else ID = 10 end
		end
	elseif weather == "hot" then
		local rand = math.random(16, 18)
		if rand > 16 then ID = rand else ID = 11 end
	elseif weather == "rain" then
		local rand = math.random(8, 9)
		if rand == 8 then ID = rand else ID = 16 end
	elseif weather == "cloudy" then
		ID = math.random(12, 15)
	elseif weather == "fog" then
		ID = 9
	else
		ID = 0
	end
	return ID
end

function changeWeather()

    -- 🔒 validar que evento venga del mismo player
    if client and client ~= source then
        return
    end

	if weatherLocked then
		applyLockedWeather()
		return
	end

    -- 🔒 si viene de un player, validar permisos
    if client then
        if not hasObjectPermissionTo(source, "command.kick", false) then
            outputChatBox("No tienes permisos para cambiar el clima.", source, 255, 0, 0)
            return
        end

        -- 🔒 anti spam (5s)
        local tick = getTickCount()
        if lastAutoWeatherChange[source] and tick - lastAutoWeatherChange[source] < 5000 then
            outputChatBox("Espera antes de volver a cambiar el clima.", source, 255, 150, 0)
            return
        end
        lastAutoWeatherChange[source] = tick
    end

    broadcastWeather(pickWeatherId())
    delay = math.random(-15, 15)
end

-- ❗ SOLO SERVER debe llamar esto (timer o admins)
addEvent("onChangeWeather", false)
addEventHandler("onChangeWeather", root, changeWeather)


-- function returns the current weather type
function getWeatherType(thePlayer)
	outputChatBox("Tiempo actual: "..weather, thePlayer)
end
--addCommandHandler("getweather", getWeatherType)
addEvent("getWeatherType", true)
addEventHandler ( "getWeatherType", getRootElement(), getWeatherType )

-- function sets the weather to a certain type
function setWeatherType(thePlayer, command)
	if ( hasObjectPermissionTo ( thePlayer, "command.kick", false ) ) then
		triggerClientEvent(thePlayer, "onCreateWeatherControlGUI", thePlayer, weather, savedWeatherId or getWeather(), weatherLocked, savedClearId)
	end
end
addCommandHandler("clima", setWeatherType)


local allowedWeather = {
    clear = true,
    hot = true,
    rain = true,
    cloudy = true,
    fog = true
}

local lastWeatherChange = {}

function manualChangeWeatherType(playerOrWeather, weathertype, weatherId, lockFlag)
    local wt = weathertype or playerOrWeather
    if type(playerOrWeather) == "string" and not weathertype then
        wt = playerOrWeather
    end

    if client and client ~= source then
        return
    end

    if not hasObjectPermissionTo(source, "command.kick", false) then
        outputChatBox("No tienes permisos para cambiar el clima.", source, 255, 0, 0)
        return
    end

    local tick = getTickCount()
    if lastWeatherChange[source] and tick - lastWeatherChange[source] < 2000 then
        outputChatBox("Espera unos segundos antes de volver a cambiar el clima.", source, 255, 150, 0)
        return
    end
    lastWeatherChange[source] = tick

    if wt == "auto" then
        weatherLocked = false
        saveWeatherState()
        outputChatBox("Clima en ciclo automático. El modo despejado guardado se sigue usando cuando toque.", source, 0, 255, 0, true)
        return
    end

    if type(wt) ~= "string" then
        outputChatBox("Tipo de clima inválido.", source, 255, 0, 0)
        return
    end

    if not allowedWeather[wt] then
        outputChatBox("Tipo de clima no permitido: "..tostring(wt), source, 255, 0, 0)
        return
    end

    weather = wt
    nextWeather = wt
    laterWeather = wt
    local id = tonumber(weatherId)
    if wt == "clear" then
        if id and CLEAR_IDS[id] then
            savedClearId = id
            savedWeatherId = id
        elseif CLEAR_IDS[savedClearId] then
            savedWeatherId = savedClearId
        else
            savedClearId = 0
            savedWeatherId = 0
        end
    elseif id then
        savedWeatherId = id
    else
        savedWeatherId = pickWeatherId()
    end
    weatherLocked = lockFlag ~= false
    broadcastWeather(savedWeatherId)

    saveWeatherState()
    local extra = ""
    if wt == "clear" then
        extra = " (modo ID " .. tostring(savedClearId) .. ")"
    end
    outputChatBox("Clima guardado: "..tostring(wt)..extra..". Se mantiene hasta que lo edites.", source, 0, 255, 0, true)
end

addEvent("onManualChangeWeatherType", true)
addEventHandler("onManualChangeWeatherType", root, manualChangeWeatherType)


-- function sets the weather to a certain type
function showForecast(thePlayer, command)
	if exports.players:isLoggedIn(thePlayer) then
		if ( hasObjectPermissionTo ( thePlayer, "command.kick", false ) ) or exports.factions:isPlayerInFaction(thePlayer, 4) then
			triggerClientEvent ( thePlayer, "onCreateWeatherForecastGUI", thePlayer, weather , nextWeather , laterWeather )
		else
			outputChatBox("No puedes usar ese comando!", thePlayer, 255, 0, 0, true)
		end
	end
end
addCommandHandler("prevision", showForecast)


setTimer(changeWeather, 600*60*1000 + (delay*1000*60), 0)
setTimer(function()
	if weatherLocked then
		return
	end
	changeWeatherType()
	changeNextWeatherType()
	changeLaterWeatherType()
end, 1200*60*1000 + (delay2*1000*60), 0)

setTimer(syncColombiaClock, 60 * 1000, 0)

setTimer(function()
	if not weatherLocked then
		return
	end
	local current = getWeather()
	if tonumber(current) ~= tonumber(savedWeatherId) then
		applyLockedWeather()
	end
end, 8000, 0)

addEvent("requestCurrentWeather", true)
addEventHandler("requestCurrentWeather", getRootElement(),
	function()
		local id = weatherLocked and (savedWeatherId or getWeather()) or getWeather()
		if weatherLocked then
			setWeather(id)
		end
		triggerClientEvent(source, "onServerChangesWeather", source, id)
	end
)