--[[
  Mismo criterio que ColombiaReals (G_Config.lua): color arcoíris por tiempo (HSV aproximado con senos).
  Usado por el panel de neón exc-507 en modo "RGB".
]]
function obtenerColorCicloRGB()
	local tick = getTickCount() / 10
	local r = math.sin(tick * 0.05) * 127 + 128
	local g = math.sin(tick * 0.05 + 2) * 127 + 128
	local b = math.sin(tick * 0.05 + 4) * 127 + 128
	return r, g, b
end
