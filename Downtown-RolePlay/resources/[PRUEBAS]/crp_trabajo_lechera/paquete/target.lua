-- Pegar dentro del armado de interacciones de crp_target
-- (archives/src/server/interaction.lua), junto al resto de trabajos.
-- El recurso de lechera dispara estos eventos: no hace falta copiar crp_target entero.

--[[
if getElementData(element, 'milkjob_recruiter') then
    if not getElementData(player, 'milkjob >> working') then
        table.insert(resource.interactions, {
            icon = '38',
            nome = 'Iniciar trabajo de lechero',
            execute = 'milkjob >> startJob',
            close = true
        })
    else
        table.insert(resource.interactions, {
            icon = '14',
            nome = 'Cancelar Trabajo',
            execute = 'milkjob >> cancelJob',
            close = true
        })
    end
end

if getElementData(element, 'milkjob_buyer') then
    table.insert(resource.interactions, {
        icon = '41',
        nome = 'Vender Leche',
        execute = 'milkjob >> sellMilk',
        close = true
    })
end

if getElementData(element, 'milkjob_cow') then
    if getElementData(player, 'milkjob >> working')
    and not getElementData(player, 'milkjob_collecting') then
        table.insert(resource.interactions, {
            icon = '11',
            nome = 'Ordeñar vaca',
            execute = 'milkjob >> milkCow',
            close = true
        })
    end
end
]]
