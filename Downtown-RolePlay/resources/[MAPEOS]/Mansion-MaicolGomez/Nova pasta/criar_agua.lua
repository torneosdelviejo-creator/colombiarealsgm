function thaResourceStarting( )
    water = createWater ( -150, -1753, 3, 
						  -134, -1753, 3,
						  
						  -150, -1741, 3,
						  -134, -1741, 3)
    setWaterLevel ( water, 2.50 )
end
addEventHandler("onClientResourceStart", getResourceRootElement(getThisResource()), thaResourceStarting)