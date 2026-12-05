--[[
   __________ _  __    _______________  ____  ______
  / ____/ __ \ |/ /   / ___/_  __/ __ \/ __ \/ ____/
 / /   / /_/ /   /    \__ \ / / / / / / /_/ / __/   
/ /___/ ____/   |    ___/ // / / /_/ / _, _/ /___   
\____/_/   /_/|_|   /____//_/  \____/_/ |_/_____/   
                                                    
--]]

local modelId = 4600

   setCameraMatrix( 10000, 0, 0 ) 

   col = engineLoadCOL( "CPX.col" )
   txd = engineLoadTXD( "CPX.txd" )
   dff = engineLoadDFF( "CPX.dff", 0 )
    
   engineReplaceCOL( col, modelId )
   engineImportTXD( txd, modelId )
   engineReplaceModel( dff, modelId )

   engineSetModelLODDistance ( 4600 , 300 )

   
   setTimer( function()
       setCameraTarget( localPlayer ) 
   end, 50, 1 )