--[[
  Config del panel de clave — PNG generados vía API local de render.
  Todas las medidas son diseño base 480×400; el cliente escala proporcional.
]]

GuetteDoorUiCfg = {
    apiBase = "http://127.0.0.1:3000",
    renderPath = "/api/render",
    cacheDir = "assets/ui/cache/",

    accent = "#c41e24",
    accentDark = "#8b1218",

    panelW = 480,
    panelH = 400,
    pad = 28,
    headerH = 76,
    inputH = 56,
    btnH = 44,
    btnGap = 12,
}

function GuetteDoorUiCfg.getInnerW()
    return (GuetteDoorUiCfg.panelW or 480) - (GuetteDoorUiCfg.pad or 28) * 2
end

function GuetteDoorUiCfg.getBtnW()
    return math.floor(((GuetteDoorUiCfg.getInnerW()) - (GuetteDoorUiCfg.btnGap or 12)) / 2)
end
