-- Debe cargarse antes que main.lua: permite triggerClientEvent del servidor en cuanto baja el recurso.
addEvent("crp_barber_open:clientHairHardReset", true)
addEvent("crp_barber_open:clientApplyHair", true)
-- Aplicación de cabello para un jugador específico (otros que no son localPlayer)
addEvent("crp_barber_open:clientApplyHairFor", true)
