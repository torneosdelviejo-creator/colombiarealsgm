--[[
  Offsets crp_attach (mano derecha).
  Uso: ítem inventario 198 (doble clic = mano / colocar).
]]

PIPETA_CFG = {
    ModelKey = "pipeta",
    ModelId = 51119,
    Scale = 1.0,
    ItemId = 198,
    Attach = {
        bone = "right-hand",
        x = -0.02,
        y = -0.0,
        z = 0.42,
        rx = -90,
        ry = 0,
        rz = -140,
    },
    Place = {
        forward = 1.15,
        zOffset = 0.50,
        pickupDistance = 2.2,
        rx = 0,
        ry = 0,
        rz = nil,
    },
    Bomb = {
        fuseMs = 10 * 60 * 1000,
        defuseMs = 30 * 1000,
        killRadius = 12.0,
        vehicleRadius = 14.0,
        clickDistance = 3.0,
        wires = { "Rojo", "Azul", "Verde", "Amarillo" },
    },
}
