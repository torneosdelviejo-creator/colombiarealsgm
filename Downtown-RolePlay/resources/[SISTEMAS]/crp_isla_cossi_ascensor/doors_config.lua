--[[
  Puertas del ascensor Isla Cossi.
  Posición = eje del piso (config.lua floors) + offset fijo por panel.
  PB usa su propio eje (-3431.6628, -2408.2869); pisos 1+ el otro.
]]

AscensorDoorsCfg = {
    -- Rotación de cada panel
    templates = {
        asc_puerta1 = { rx = 0, ry = 0, rz = 289.80054 },
        asc_puerta2 = { rx = 0, ry = 0, rz = 290.34045 },
    },

    -- Distancia puerta → eje del piso (calculada desde piso 1 y coords finales)
    doorOffsetFromShaft = {
        asc_puerta1 = { x = -0.4141, y = -1.0039, z = 0.215069 },
        asc_puerta2 = { x = 1.0156, y = -0.4836, z = 0.055061 },
    },
}
