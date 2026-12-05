-- Weather system for Concrete Jungle Roleplay, written by Peter Gibbons (aka. Jason) on 16/08/08 --

local CLEAR_MODES = {
	{ id = 0, name = "Extra soleado" },
	{ id = 1, name = "Soleado" },
	{ id = 2, name = "Soleado con smog" },
	{ id = 10, name = "Extra soleado (campo)" },
	{ id = 11, name = "Soleado (campo)" },
	{ id = 17, name = "Extra soleado (desierto)" },
	{ id = 18, name = "Soleado (desierto)" },
}

local function weatherLabel(wt)
	if wt == "cloudy" then return "Nuboso" end
	if wt == "clear" then return "Despejado" end
	if wt == "hot" then return "Caluroso" end
	if wt == "rain" then return "Lluvia" end
	if wt == "fog" then return "Niebla" end
	return tostring(wt or "")
end

local function weatherImage(wt)
	if wt == "cloudy" then return "cloudy.png" end
	if wt == "clear" then return "clear.png" end
	if wt == "hot" then return "hot.png" end
	if wt == "rain" then return "rain.png" end
	if wt == "fog" then return "foggy.png" end
	return "clear.png"
end

local function clearModeIndex(id)
	id = tonumber(id)
	for i = 1, #CLEAR_MODES do
		if CLEAR_MODES[i].id == id then
			return i - 1
		end
	end
	return 0
end

local function selectedClearId()
	if not guiClearCombo or not isElement(guiClearCombo) then
		return 0
	end
	local idx = guiComboBoxGetSelected(guiClearCombo)
	if not idx or idx < 0 then
		return CLEAR_MODES[1].id
	end
	local mode = CLEAR_MODES[idx + 1]
	return mode and mode.id or 0
end

local function sendWeather(wt, extraId)
	triggerServerEvent("onManualChangeWeatherType", localPlayer, localPlayer, wt, extraId, true)
end

function createWeatherGUI(weather, weatherId, locked, clearId)
	if guiWeather and isElement(guiWeather) then
		destroyElement(guiWeather)
	end

	guiWeather = guiCreateWindow(0.32, 0.28, 0.36, 0.46, "Control del tiempo", true)
	guiWindowSetSizable(guiWeather, false)

	guiWeatherImage = guiCreateStaticImage(0.32, 0.08, 0.36, 0.28, weatherImage(weather), true, guiWeather)
	local status = "Tiempo actual: " .. weatherLabel(weather)
	if weather == "clear" then
		local idx = clearModeIndex(clearId or weatherId)
		status = status .. " — " .. CLEAR_MODES[idx + 1].name
	end
	if locked then
		status = status .. "  (guardado)"
	end
	guiWeatherNowLabel = guiCreateLabel(0.08, 0.37, 0.84, 0.08, status, true, guiWeather)
	guiLabelSetHorizontalAlign(guiWeatherNowLabel, "center")
	guiLabelSetVerticalAlign(guiWeatherNowLabel, "center")

	guiCreateLabel(0.08, 0.45, 0.84, 0.06, "Elige el clima. En despejado puedes cuadrar el modo:", true, guiWeather)

	HotButton = guiCreateButton(0.05, 0.52, 0.18, 0.09, "Caluroso", true, guiWeather)
	ClearButton = guiCreateButton(0.24, 0.52, 0.18, 0.09, "Despejado", true, guiWeather)
	CloudyButton = guiCreateButton(0.43, 0.52, 0.18, 0.09, "Nuboso", true, guiWeather)
	FogButton = guiCreateButton(0.62, 0.52, 0.16, 0.09, "Niebla", true, guiWeather)
	RainButton = guiCreateButton(0.79, 0.52, 0.16, 0.09, "Lluvia", true, guiWeather)

	guiClearLabel = guiCreateLabel(0.08, 0.63, 0.84, 0.05, "Modo despejado:", true, guiWeather)
	guiClearCombo = guiCreateComboBox(0.08, 0.68, 0.84, 0.22, "Modo despejado", true, guiWeather)
	for i = 1, #CLEAR_MODES do
		guiComboBoxAddItem(guiClearCombo, CLEAR_MODES[i].name .. "  (ID " .. CLEAR_MODES[i].id .. ")")
	end
	guiComboBoxSetSelected(guiClearCombo, clearModeIndex(clearId or weatherId))

	SaveClearButton = guiCreateButton(0.08, 0.82, 0.40, 0.07, "Guardar despejado", true, guiWeather)
	AutoButton = guiCreateButton(0.52, 0.82, 0.20, 0.07, "Automático", true, guiWeather)
	ExitButton = guiCreateButton(0.74, 0.82, 0.18, 0.07, "Cerrar", true, guiWeather)

	addEventHandler("onClientGUIClick", HotButton, function() sendWeather("hot") guiSetInputEnabled(false) guiSetVisible(guiWeather, false) end, false)
	addEventHandler("onClientGUIClick", CloudyButton, function() sendWeather("cloudy") guiSetInputEnabled(false) guiSetVisible(guiWeather, false) end, false)
	addEventHandler("onClientGUIClick", FogButton, function() sendWeather("fog") guiSetInputEnabled(false) guiSetVisible(guiWeather, false) end, false)
	addEventHandler("onClientGUIClick", RainButton, function() sendWeather("rain") guiSetInputEnabled(false) guiSetVisible(guiWeather, false) end, false)
	addEventHandler("onClientGUIClick", ClearButton, function()
		sendWeather("clear", selectedClearId())
		guiSetInputEnabled(false)
		guiSetVisible(guiWeather, false)
	end, false)
	addEventHandler("onClientGUIClick", SaveClearButton, function()
		sendWeather("clear", selectedClearId())
		guiSetInputEnabled(false)
		guiSetVisible(guiWeather, false)
	end, false)
	addEventHandler("onClientGUIClick", AutoButton, function()
		triggerServerEvent("onManualChangeWeatherType", localPlayer, localPlayer, "auto")
		guiSetInputEnabled(false)
		guiSetVisible(guiWeather, false)
	end, false)
	addEventHandler("onClientGUIClick", ExitButton, function()
		guiSetInputEnabled(false)
		guiSetVisible(guiWeather, false)
	end, false)

	guiSetVisible(guiWeather, false)
end

function showWeatherControlGUI(weather, weatherId, locked, clearId)
	if source ~= getLocalPlayer() then
		return
	end
	createWeatherGUI(weather, weatherId, locked, clearId)
	guiSetInputEnabled(true)
	guiSetVisible(guiWeather, true)
end
addEvent("onCreateWeatherControlGUI", true)
addEventHandler("onCreateWeatherControlGUI", getLocalPlayer(), showWeatherControlGUI)




function createWeatherForecaseGUI(weather, nextWeather, laterWeather)
	local X = 0.35
	local Y = 0.35
	local Width = 0.3
	local Height = 0.3
	
	guiWeatherForecast = guiCreateWindow(X, Y, Width, Height, "Previsión meteorológica", true)
	
	guiWeatherForcecastTab = guiCreateTabPanel ( 0, 0.09, 1, 0.91 ,true,guiWeatherForecast )
	
	guiWeatherCurrentTab =  guiCreateTab ( "Current", guiWeatherForcecastTab )
	
	guiWeatherForcastNowLable = guiCreateLabel  ( 0.07 , 0.07, 0.5, 0.1, "Tiempo:", true, guiWeatherCurrentTab )
		
		if(weather == "cloudy") then
			guiWeatherForecastNowImage =   guiCreateStaticImage( 0.3 , 0.2, 0.4 , 0.4, "cloudy.png", true, guiWeatherCurrentTab )
			guiWeatherForecastNowLabel =  guiCreateLabel  ( 0.35 , 0.7, 0.3, 0.1, "Nuboso", true, guiWeatherCurrentTab )
		elseif(weather == "clear") then
			guiWeatherForecastNowImage =   guiCreateStaticImage( 0.3 , 0.2, 0.4 , 0.4, "clear.png", true, guiWeatherCurrentTab)
			guiWeatherForecastNowLabel  =  guiCreateLabel  ( 0.2 , 0.7, 0.6, 0.1, "Soleado", true, guiWeatherCurrentTab)
		elseif(weather == "hot") then
			guiWeatherForecastNowImage =   guiCreateStaticImage( 0.3 , 0.2, 0.4 , 0.4, "hot.png", true, guiWeatherCurrentTab )
			guiWeatherForecastNowLabel =  guiCreateLabel  ( 0.35 , 0.7, 0.3, 0.1, "Caluroso", true, guiWeatherCurrentTab )
		elseif(weather == "rain") then
			guiWeatherForecastNowImage =   guiCreateStaticImage( 0.3 , 0.2, 0.4 , 0.4, "rain.png", true, guiWeatherCurrentTab )
			guiWeatherForecastNowLabel  =  guiCreateLabel  ( 0.2 , 0.7, 0.6, 0.1, "Tormenta", true, guiWeatherCurrentTab )

		elseif(weather == "fog") then
			guiWeatherForecastNowImage =   guiCreateStaticImage( 0.3 , 0.2, 0.4 , 0.4, "foggy.png", true, guiWeatherCurrentTab)
			guiWeatherForecastNowLabel =  guiCreateLabel  ( 0.35 , 0.7, 0.3, 0.1, "Niebla espesa", true, guiWeatherCurrentTab)
			
		end

		if guiWeatherForecastNowLabel and isElement(guiWeatherForecastNowLabel) then
			guiLabelSetHorizontalAlign(guiWeatherForecastNowLabel, "center")
		end
		
		guiWeatherForecastNowBack = guiCreateButton( 0.4, 0.85, 0.2, 0.1, "Cerrar", true, guiWeatherCurrentTab )
		addEventHandler ( "onClientGUIClick", guiWeatherForecastNowBack,  function()  guiSetInputEnabled ( false )  guiSetVisible( guiWeatherForecast, false ) end ,false)
		
	guiWeatherNextTab = guiCreateTab ( "Next" , guiWeatherForcecastTab)
		
		guiWeatherForcastNextLable = guiCreateLabel  ( 0.07 , 0.07, 0.8, 0.1, "En las próximas dos horas:", true, guiWeatherNextTab )
		
		if(nextWeather == "cloudy") then
			guiWeatherForecastNextImage =   guiCreateStaticImage( 0.3 , 0.2, 0.4 , 0.4, "cloudy.png", true, guiWeatherNextTab )
			guiWeatherForecastNextLabel =  guiCreateLabel  ( 0.35 , 0.7, 0.3, 0.1, "Nuboso", true, guiWeatherNextTab )
		elseif(nextWeather == "clear") then
			guiWeatherForecastNextImage =   guiCreateStaticImage( 0.3 , 0.2, 0.4 , 0.4, "clear.png", true, guiWeatherNextTab)
			guiWeatherForecastNextLabel   =  guiCreateLabel  ( 0.2 , 0.7, 0.6, 0.1, "Soleado", true, guiWeatherNextTab)
		elseif(nextWeather == "hot") then
			guiWeatherForecastNextImage =   guiCreateStaticImage( 0.3 , 0.2, 0.4 , 0.4, "hot.png", true, guiWeatherNextTab)
			guiWeatherForecastNextLabel  =  guiCreateLabel  ( 0.35 , 0.7, 0.3, 0.1, "Caluroso", true, guiWeatherNextTab)
		elseif(nextWeather == "rain") then
			guiWeatherForecastNextImage =   guiCreateStaticImage( 0.3 , 0.2, 0.4 , 0.4, "rain.png", true, guiWeatherNextTab)
			guiWeatherForecastNextLabel   =  guiCreateLabel  ( 0.25 , 0.7, 0.5, 0.1, "Tormenta", true, guiWeatherNextTab )
		elseif(nextWeather == "fog") then
			guiWeatherForecastNextImage =   guiCreateStaticImage( 0.3 , 0.2, 0.4 , 0.4, "foggy.png", true,guiWeatherNextTab)
			guiWeatherForecastNextLabel =  guiCreateLabel  ( 0.35 , 0.7, 0.3, 0.1, "Niebla espesa", true, guiWeatherNextTab)
			
		end

		if guiWeatherForecastNextLabel and isElement(guiWeatherForecastNextLabel) then
			guiLabelSetHorizontalAlign(guiWeatherForecastNextLabel, "center")
		end
		
		guiWeatherForecastNextBack = guiCreateButton( 0.4, 0.85, 0.2, 0.1, "Cerrar", true, guiWeatherNextTab)
		addEventHandler ( "onClientGUIClick", guiWeatherForecastNextBack,  function()  guiSetInputEnabled ( false )  guiSetVisible( guiWeatherForecast, false ) end ,false)
	
	
	guiWeatherLaterTab = guiCreateTab ( "Later", guiWeatherForcecastTab)
	
		guiWeatherForcastLaterLable = guiCreateLabel  ( 0.07 , 0.07, 0.8, 0.1, "En 4 horas o más:", true, guiWeatherLaterTab )
		
		if(laterWeather == "cloudy") then
			guiWeatherForecasLastImage =   guiCreateStaticImage( 0.3 , 0.2, 0.4 , 0.4, "cloudy.png", true, guiWeatherLaterTab )
			guiWeatherForecastLastLabel =  guiCreateLabel  ( 0.35 , 0.7, 0.3, 0.1, "Nuboso", true, guiWeatherLaterTab)
		elseif(laterWeather  == "clear") then
			guiWeatherForecasLastImage =   guiCreateStaticImage( 0.3 , 0.2, 0.4 , 0.4, "clear.png", true, guiWeatherLaterTab)
			guiWeatherForecastLastLabel  =  guiCreateLabel  ( 0.2 , 0.7, 0.6, 0.1, "Soleado", true, guiWeatherLaterTab)
		elseif(laterWeather == "hot") then
			guiWeatherForecasLastImage =   guiCreateStaticImage( 0.3 , 0.2, 0.4 , 0.4, "hot.png", true, guiWeatherLaterTab)
			guiWeatherForecastLastLabel =  guiCreateLabel  ( 0.35 , 0.7, 0.3, 0.1, "Caluroso", true, guiWeatherLaterTab)
		elseif(laterWeather  == "rain") then
			guiWeatherForecasLastImage =   guiCreateStaticImage( 0.3 , 0.2, 0.4 , 0.4, "rain.png", true, guiWeatherLaterTab)
			guiWeatherForecastLastLabel   =  guiCreateLabel  ( 0.25 , 0.7, 0.5, 0.1, "Tormenta", true, guiWeatherLaterTab )
		elseif(laterWeather  == "fog") then
			guiWeatherForecasLastImage =   guiCreateStaticImage( 0.3 , 0.2, 0.4 , 0.4, "foggy.png", true,guiWeatherLaterTab)
			guiWeatherForecastLastLabel =  guiCreateLabel  ( 0.35 , 0.7, 0.3, 0.1, "Niebla espesa", true, guiWeatherLaterTab)
			
		end

		if guiWeatherForecastLastLabel and isElement(guiWeatherForecastLastLabel) then
			guiLabelSetHorizontalAlign(guiWeatherForecastLastLabel, "center")
		end
		
		guiWeatherForecastLaterBack = guiCreateButton( 0.4, 0.85, 0.2, 0.1, "Cerrar", true, guiWeatherLaterTab)
		addEventHandler ( "onClientGUIClick", guiWeatherForecastLaterBack,  function()  guiSetInputEnabled ( false )  guiSetVisible( guiWeatherForecast, false ) end ,false)
	
	
	guiSetVisible(guiWeatherForecast, false)
end

function showWeatherForecastGUI(weather, nextWeather, laterWeather)

	if(source == getLocalPlayer()) then
		createWeatherForecaseGUI(weather, nextWeather, laterWeather)
		guiSetInputEnabled ( true )
		guiSetVisible(guiWeatherForecast, true)
	end
		
end
addEvent ( "onCreateWeatherForecastGUI", true )
addEventHandler("onCreateWeatherForecastGUI", getLocalPlayer(), showWeatherForecastGUI )
         
local currentWeather = 10
local interior = false
function ChangePlayerWeather(weather)
	currentWeather = weather
	interior = false
	if getElementInterior( getLocalPlayer( ) ) == 0 then
		setWeather( currentWeather )
		resetSkyGradient( )
	end
end
addEvent( "onServerChangesWeather", true )
addEventHandler( "onServerChangesWeather", getRootElement(), ChangePlayerWeather )

-- Idle-zero: sin onClientRender; solo al cambiar interior
local function syncInteriorWeather()
	local int = getElementInterior( getLocalPlayer( ) )
	if int > 0 and not interior then
		interior = true
		setWeather( 3 )
		setSkyGradient( 0, 0, 0, 0, 0, 0 )
	elseif int == 0 and interior then
		interior = false
		setWeather( currentWeather )
		resetSkyGradient( )
	end
end
addEventHandler( "onClientElementInteriorChange", localPlayer, syncInteriorWeather )

addEventHandler( "onClientResourceStart", getResourceRootElement( ),
	function( )
		triggerServerEvent( "requestCurrentWeather", getLocalPlayer( ) )
		syncInteriorWeather()
	end
)