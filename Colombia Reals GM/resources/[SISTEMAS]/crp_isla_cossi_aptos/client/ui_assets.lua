--[[
  Carga texturas PNG pregeneradas en assets/ui/ (ver tools/gen_ui.py).
]]

CossiAscUi = {}

local UI_DIR = tostring((CossiAscUiCfg and CossiAscUiCfg.uiDir) or "assets/ui/")

local ASSET_FILES = {
    panel = "panel_frame.png",
    modal = "modal_frame.png",
    buyModal = "buy_modal.png",
    header = "header_bar.png",
    input = "input_bg.png",
    inputFocus = "input_focus.png",
    btnPrimary = "btn_primary.png",
    btnPrimaryHot = "btn_primary_hot.png",
    btnSecondary = "btn_secondary.png",
    btnSecondaryHot = "btn_secondary_hot.png",
    btnFloor = "btn_floor.png",
    btnFloorHot = "btn_floor_hot.png",
    row = "row_card.png",
    hintBar = "hint_bar.png",
    hintKey = "hint_key.png",
}

local TEX = {}
local ready = false

local function assetPath(filename)
    return UI_DIR .. filename
end

local function loadTexture(key, filename)
    local path = assetPath(filename)
    if not fileExists(path) then
        return false
    end
    if isElement(TEX[key]) then
        destroyElement(TEX[key])
    end
    TEX[key] = dxCreateTexture(path, "argb", true, "clamp")
    return isElement(TEX[key])
end

function CossiAscUi.isReady()
    return ready
end

function CossiAscUi.getTexture(key)
    return TEX[key]
end

function CossiAscUi.ensureLoaded(cb)
    if ready then
        if cb then
            cb(true)
        end
        return
    end

    local loaded = 0
    local total = 0
    for _ in pairs(ASSET_FILES) do
        total = total + 1
    end

    for key, filename in pairs(ASSET_FILES) do
        if loadTexture(key, filename) then
            loaded = loaded + 1
        else
            outputDebugString("[crp_isla_cossi_aptos/ui] Falta asset: " .. assetPath(filename), 2)
        end
    end

    ready = loaded > 0
    if not ready then
        outputDebugString("[crp_isla_cossi_aptos/ui] Sin PNG — ejecuta tools/gen_ui.py", 1)
    elseif loaded < total then
        outputDebugString("[crp_isla_cossi_aptos/ui] Assets parciales " .. loaded .. "/" .. total, 2)
    else
        outputDebugString("[crp_isla_cossi_aptos/ui] Texturas PNG listas (" .. loaded .. ")", 3)
    end

    if cb then
        cb(ready)
    end
end

function CossiAscUi.destroy()
    for key, tex in pairs(TEX) do
        if isElement(tex) then
            destroyElement(tex)
        end
        TEX[key] = nil
    end
    ready = false
end

addEventHandler("onClientResourceStart", resourceRoot, function()
    CossiAscUi.ensureLoaded()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    CossiAscUi.destroy()
end)
