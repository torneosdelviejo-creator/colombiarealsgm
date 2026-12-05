--[[
  Panel ascensor / apartamentos — estilo mansion_guette (PNG en tools/gen_ui.py).
]]

CossiAscUiCfg = {
    uiDir = "assets/ui/",

    accent = "#c41e24",
    accentMid = "#a3161c",
    accentDark = "#8b1218",

    panelW = 580,
    panelH = 760,
    modalW = 520,
    modalH = 460,
    buyW = 500,
    buyH = 340,
    pad = 28,
    headerH = 76,
    inputH = 56,
    btnH = 44,
    btnGap = 12,
    rowH = 48,
    listMaxRows = 8,
}

function CossiAscUiCfg.getInnerW(panelW)
    local w = panelW or CossiAscUiCfg.panelW or 580
    return w - (CossiAscUiCfg.pad or 28) * 2
end

function CossiAscUiCfg.getBtnW(panelW)
    local inner = CossiAscUiCfg.getInnerW(panelW)
    return math.floor((inner - (CossiAscUiCfg.btnGap or 12)) / 2)
end
