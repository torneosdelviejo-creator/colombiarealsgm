--[[
  addEvent debe ejecutarse antes que cualquier otro script del recurso que pueda fallar
  o antes de que el servidor dispare triggerClientEvent (p. ej. al iniciar trabajo).
]]
local names = {
    "milkjob:startPatrol",
    "milkjob:stopPedTasks",
    "milkjob:showAllCowBlips",
    "milkjob:addCowBlip",
    "milkjob:removeCowBlip",
    "milkjob:startMilking",
    "milkjob:milkDone",
    "milkjob:markBuyer",
    "milkjob:cancelled",
    "milkjob:clearBlips",
}
for i = 1, #names do
    addEvent(names[i], true)
end
