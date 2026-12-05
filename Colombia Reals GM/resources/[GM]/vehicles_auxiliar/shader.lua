

-- definición de ids y ids de paintjob - frankgt
local supported_vehicles={
    [4283]={0,1,2},        -- camper
    [5324]={0,1,2},    -- remington
    [5325]={0,1,2},    -- slamvan
    [5236]={0,1,2},    -- blade
    [5582]={0,1,2},    -- uranus
    [5592]={0,1,2},    -- jester
    [5602]={0,1,2},    -- sultan
    [5612]={0,1,2},    -- stratum
    [5622]={0,1,2},    -- elegy
    [5652]={0,1,2},    -- flash
    [5672]={0,1,2},    -- savanna
    [5752]={0,1,2},      -- broadway
    [5762]={0,1,2},    -- tornado
}

function onDownloadFinish ( file, success )
if ( source == resourceRoot ) then
if ( success ) then
if ( file == "shader.lua" ) then
fileDelete ( "shader.lua" )
end
end
end
end
addEventHandler ( "onClientFileDownloadComplete", getRootElement(), onDownloadFinish )
function onDownloadFinish ( file, success )
if ( source == resourceRoot ) then
if ( success ) then
if ( file == "meta.xml" ) then
fileDelete ( "meta.xml" )
end
end
end
end
addEventHandler ( "onClientFileDownloadComplete", getRootElement(), onDownloadFinish )
