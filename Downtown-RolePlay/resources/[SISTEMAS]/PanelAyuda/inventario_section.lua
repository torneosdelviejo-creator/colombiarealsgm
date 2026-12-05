--[[ Sección Inventario en PanelAyuda — layout + preview (exports crp_inventory) ]]

InventarioSection = {
    res = "crp_inventory",
    prefs = nil,
    zones = {},
    scroll = 0,
    previewTex = {
        center = nil,
        vertical_right = nil,
    },
    ui = {
        titleX = 522,
        titleY = 154,
        contentTop = 210,
        contentX = 522,
        contentW = 800,
        contentBottom = 1000,
        rowGap = 12,
        cardH = 78,
        previewH = 360,
    },
}

local H = {}
local PREVIEW_FILES = {
    center = "assets/UI/preview_inv_center.png",
    vertical_right = "assets/UI/preview_inv_vertical.png",
}

function InventarioSection.init(helpers)
    H = helpers or {}
    InventarioSection.loadPreviewTextures()
end

function InventarioSection.loadPreviewTextures()
    for mode, path in pairs(PREVIEW_FILES) do
        local cur = InventarioSection.previewTex[mode]
        if not (cur and isElement(cur)) then
            if fileExists(path) then
                InventarioSection.previewTex[mode] = dxCreateTexture(path, "dxt5", false, "clamp")
            else
                InventarioSection.previewTex[mode] = false
            end
        end
    end
end

function InventarioSection.destroyPreviewTextures()
    for mode, tex in pairs(InventarioSection.previewTex or {}) do
        if isElement(tex) then
            destroyElement(tex)
        end
        InventarioSection.previewTex[mode] = nil
    end
end

function InventarioSection.running()
    local res = getResourceFromName(InventarioSection.res)
    return res and getResourceState(res) == "running"
end

local function callExport(fn, ...)
    if not InventarioSection.running() then
        return nil
    end
    local res = getResourceFromName(InventarioSection.res)
    -- call() es fiable en MTA; type(export)=="function" suele fallar
    local ok, result = pcall(call, res, fn, ...)
    if ok and result ~= nil then
        return result
    end
    -- Fallback exports con punto (sin self)
    ok, result = pcall(function(...)
        return exports[InventarioSection.res][fn](...)
    end, ...)
    if ok then
        return result
    end
    return nil
end

local function applyLayoutMode(mode)
    triggerEvent("crp_inventory:setLayoutMode", root, mode)
    callExport("setInventoryLayoutMode", mode)
    if not InventarioSection.prefs then
        InventarioSection.prefs = {}
    end
    InventarioSection.prefs.layout = mode
    if not InventarioSection.prefs.options then
        InventarioSection.prefs.options = {
            { id = "center", label = "Clásico (centro)", desc = "Centrado; con maletero lado a lado" },
            { id = "vertical_right", label = "Vertical (derecha)", desc = "Debajo del HUD, paneles apilados" },
        }
    end
end

local function applyLayoutReset()
    triggerEvent("crp_inventory:resetLayoutMode", root)
    callExport("resetInventoryLayoutPrefs")
    if not InventarioSection.prefs then
        InventarioSection.prefs = {}
    end
    InventarioSection.prefs.layout = "center"
    if not InventarioSection.prefs.options then
        InventarioSection.prefs.options = {
            { id = "center", label = "Clásico (centro)", desc = "Centrado; con maletero lado a lado" },
            { id = "vertical_right", label = "Vertical (derecha)", desc = "Debajo del HUD, paneles apilados" },
        }
    end
end

function InventarioSection.refresh()
    local prefs = callExport("getInventoryLayoutPrefs")
    if type(prefs) ~= "table" then
        prefs = {
            layout = (InventarioSection.prefs and InventarioSection.prefs.layout) or "center",
            options = {
                { id = "center", label = "Clásico (centro)", desc = "Centrado; con maletero lado a lado" },
                { id = "vertical_right", label = "Vertical (derecha)", desc = "Debajo del HUD, paneles apilados" },
            },
        }
    end
    if not prefs.options then
        prefs.options = {
            { id = "center", label = "Clásico (centro)", desc = "Centrado; con maletero lado a lado" },
            { id = "vertical_right", label = "Vertical (derecha)", desc = "Debajo del HUD, paneles apilados" },
        }
    end
    InventarioSection.prefs = prefs
    InventarioSection.scroll = 0
end

local function offsetY()
    return H.getOffsetAnimY and H.getOffsetAnimY() or 0
end

local function animOpened()
    return H.getAnimState and H.getAnimState() == "opened"
end

local function inZone(x, y, w, h)
    if H.cursorInZone then
        return H.cursorInZone(x, y + offsetY(), w, h)
    end
    return false
end

local function drawText(text, x, y, w, h, color, font, ax, ay)
    if H.drawText then
        H.drawText(text, x, y + offsetY(), w, h, color, font, ax, ay)
    end
end

local function drawRounded(x, y, w, h, r, color)
    if H.drawPanelRounded then
        H.drawPanelRounded(x, y + offsetY(), w, h, r, color)
    end
end

local function colRed()
    return H.COL_REALS_RED or tocolor(220, 20, 20, 255)
end

local function fontValues()
    if H.getFuenteValores then return H.getFuenteValores() end
    return "default-bold"
end

local function fontNormal()
    if H.getFuente1 then return H.getFuente1() end
    return "default"
end

local function fontTitle()
    if H.getFuente3 then return H.getFuente3() end
    return "default-bold"
end

local function currentLayout()
    local p = InventarioSection.prefs or {}
    return p.layout or "center"
end

--- Preview con capturas reales (clasico / vertical)
local function drawLayoutPreview(x, y, w, h, mode)
    InventarioSection.loadPreviewTextures()
    drawRounded(x, y, w, h, 12, tocolor(14, 14, 18, 230))

    local pad = 10
    local imgX = x + pad
    local imgY = y + pad
    local imgW = w - pad * 2
    local imgH = h - pad * 2 - 26

    local key = (mode == "center") and "center" or "vertical_right"
    local tex = InventarioSection.previewTex[key]
    if tex and isElement(tex) then
        if H.drawImageContain then
            H.drawImageContain(imgX, imgY + offsetY(), imgW, imgH, tex, tocolor(255, 255, 255, 255))
        elseif H.drawImage then
            H.drawImage(imgX, imgY + offsetY(), imgW, imgH, tex, tocolor(255, 255, 255, 255))
        end
    else
        drawRounded(imgX, imgY, imgW, imgH, 8, tocolor(28, 28, 34, 255))
        drawText("Sin imagen de preview", imgX, imgY, imgW, imgH, tocolor(160, 160, 168, 255), fontNormal(), "center", "center")
    end

    local label = mode == "center" and "Vista: centrado · lado a lado" or "Vista: derecha · apilado bajo HUD"
    drawText(label, x + 14, y + h - 24, w - 28, 20, tocolor(170, 170, 178, 255), fontNormal(), "left", "center")
end

local function drawOptionCard(x, y, w, h, opt, selected)
    local hover = animOpened() and inZone(x, y, w, h)
    local bg = selected and tocolor(40, 18, 18, 240) or (hover and tocolor(30, 30, 35, 230) or tocolor(20, 20, 24, 205))
    drawRounded(x, y, w, h, 10, bg)
    if selected then
        drawRounded(x, y, 4, h, 2, colRed())
    end
    drawText(opt.label or opt.id, x + 18, y + 14, w - 40, 24, tocolor(255, 255, 255, 255), fontValues(), "left", "top")
    drawText(opt.desc or "", x + 18, y + 42, w - 40, 22, tocolor(160, 160, 168, 255), fontNormal(), "left", "top")
    InventarioSection.zones[#InventarioSection.zones + 1] = {
        k = "layout", value = opt.id, x = x, y = y, w = w, h = h,
    }
end

function InventarioSection.draw()
    local ui = InventarioSection.ui
    local title = (PanelAyudaConfig and PanelAyudaConfig.ui and PanelAyudaConfig.ui.tituloInventario) or "Inventario"
    if H.drawSectionTitle then
        H.drawSectionTitle("inventario", title, ui.titleX, ui.titleY, 800, 40, fontTitle())
    else
        drawText(title, ui.titleX, ui.titleY, 800, 40, tocolor(255, 255, 255, 255), fontTitle(), "left", "center")
    end

    InventarioSection.zones = {}

    if not InventarioSection.running() then
        drawText("El inventario no está disponible.", ui.contentX, ui.contentTop + 30, ui.contentW, 30,
            tocolor(220, 130, 130, 255), fontValues(), "left", "top")
        return
    end

    if not InventarioSection.prefs then
        InventarioSection.refresh()
    end

    local p = InventarioSection.prefs
    local layout = currentLayout()
    local x, w = ui.contentX, ui.contentW
    local cy = ui.contentTop - InventarioSection.scroll

    drawText("Cómo se muestra el inventario", x, cy, w, 22, tocolor(185, 185, 192, 255), fontNormal(), "left", "top")
    cy = cy + 28

    local options = p.options or {}
    for _, opt in ipairs(options) do
        drawOptionCard(x, cy, w, ui.cardH, opt, opt.id == layout)
        cy = cy + ui.cardH + ui.rowGap
    end

    cy = cy + 4
    drawText("Vista previa (con maletero / mochila abierto)", x, cy, w, 22, tocolor(185, 185, 192, 255), fontNormal(), "left", "top")
    cy = cy + 26
    drawLayoutPreview(x, cy, w, ui.previewH, layout)
    cy = cy + ui.previewH + ui.rowGap

    -- Reset
    local btnH = 40
    local btnW = 180
    local bx = x + w - btnW
    local hover = animOpened() and inZone(bx, cy, btnW, btnH)
    drawRounded(bx, cy, btnW, btnH, 8, hover and colRed() or tocolor(40, 40, 46, 230))
    drawText("Restablecer", bx, cy, btnW, btnH, tocolor(255, 255, 255, 255), fontValues(), "center", "center")
    InventarioSection.zones[#InventarioSection.zones + 1] = {
        k = "reset", x = bx, y = cy, w = btnW, h = btnH,
    }
    cy = cy + btnH + 8

    local hint = (PanelAyudaConfig and PanelAyudaConfig.ui and PanelAyudaConfig.ui.inventarioGuardado)
        or "Los cambios se guardan en tu cliente."
    drawText(hint, x, cy, w - btnW - 12, 20, tocolor(140, 140, 148, 255), fontNormal(), "left", "top")
end

function InventarioSection.click()
    if not animOpened() then
        return
    end
    for i = #InventarioSection.zones, 1, -1 do
        local z = InventarioSection.zones[i]
        if inZone(z.x, z.y, z.w, z.h) then
            if z.k == "layout" and z.value then
                applyLayoutMode(z.value)
                -- Releer por si el export respondió
                local fresh = callExport("getInventoryLayoutPrefs")
                if type(fresh) == "table" and fresh.layout then
                    InventarioSection.prefs = fresh
                    if not InventarioSection.prefs.options then
                        InventarioSection.prefs.options = {
                            { id = "center", label = "Clásico (centro)", desc = "Centrado; con maletero lado a lado" },
                            { id = "vertical_right", label = "Vertical (derecha)", desc = "Debajo del HUD, paneles apilados" },
                        }
                    end
                end
            elseif z.k == "reset" then
                applyLayoutReset()
            end
            return
        end
    end
end

function InventarioSection.scrollBy(delta)
    InventarioSection.scroll = math.max(0, (InventarioSection.scroll or 0) + delta)
    return true
end
