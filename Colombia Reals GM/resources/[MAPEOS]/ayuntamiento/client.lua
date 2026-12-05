-- Discord: https://discord.gg/7wXk4EXJpw
-- Author: Hyper Mods


addEventHandler('onClientResourceStart', resourceRoot,
function()

local txd = engineLoadTXD('city_hall_parking.txd',true)
engineImportTXD(txd, 3985)
local dff = engineLoadDFF('city_hall_parking.dff', 0)
engineReplaceModel(dff, 3985)
local col = engineLoadCOL('city_hall_parking.col')
engineReplaceCOL(col, 3985)
engineSetModelLODDistance(3985, 200)
local txd = engineLoadTXD('city_hall_parking_2.txd',true)
engineImportTXD(txd, 4186)
local dff = engineLoadDFF('city_hall_parking_2.dff', 0)
engineReplaceModel(dff, 4186)
local col = engineLoadCOL('city_hall_parking_2.col')
engineReplaceCOL(col, 4186)
engineSetModelLODDistance(4186, 200)
end)