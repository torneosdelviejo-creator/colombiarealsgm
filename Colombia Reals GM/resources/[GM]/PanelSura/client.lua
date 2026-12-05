--[[ PanelSura client — sin dxLibrary (native DX) ]]

local sx, sy = guiGetScreenSize()
local sw, sh = sx / 1366, sy / 768

local sourceMedico
local panelVisible = false
local renderBound = false
local clickBound = false
local logoTex = nil

local winX, winY = 483 * sw, 156 * sh
local winW, winH = 409 * sw, 424 * sh

local btn = {
    efectivo = { x = 605 * sw, y = 424 * sh, w = 166 * sw, h = 42 * sh },
    banco    = { x = 505 * sw, y = 507 * sh, w = 166 * sw, h = 42 * sh },
    rechazar = { x = 712 * sw, y = 507 * sh, w = 166 * sw, h = 42 * sh },
}

local logoX = winX + (winW - 120 * sw) / 2 + 5 * sw
local logoY = winY + 30 * sh
local logoW, logoH = 120 * sw, 120 * sh

local function mouseIn(x, y, w, h)
    if not isCursorShowing() then return false end
    local cx, cy = getCursorPosition()
    if not cx then return false end
    cx, cy = cx * sx, cy * sy
    return cx >= x and cx <= x + w and cy >= y and cy <= y + h
end

local function notify(kind, title, msg)
    local res = getResourceFromName("crp_notify")
    if not res or getResourceState(res) ~= "running" then
        outputChatBox("[" .. title .. "] " .. msg, 180, 220, 255)
        return
    end
    if kind == "success" then
        exports.crp_notify:AddSuccess(title, msg)
    elseif kind == "error" then
        exports.crp_notify:AddError(title, msg)
    else
        exports.crp_notify:AddInfo(title, msg)
    end
end

local function closePanel()
    panelVisible = false
    showCursor(false)
    if renderBound then
        removeEventHandler("onClientRender", root, renderPanel)
        renderBound = false
    end
    if clickBound then
        removeEventHandler("onClientClick", root, onPanelClick)
        clickBound = false
    end
end

function renderPanel()
    if not panelVisible then return end

    dxDrawRectangle(winX, winY, winW, winH, tocolor(20, 24, 32, 235), true)
    dxDrawRectangle(winX, winY, winW, 36 * sh, tocolor(12, 90, 160, 255), true)
    dxDrawText("Panel Sura", winX, winY, winX + winW, winY + 36 * sh, tocolor(255, 255, 255, 255), 1, "default-bold", "center", "center", false, false, true)

    if logoTex then
        dxDrawImage(logoX, logoY, logoW, logoH, logoTex, 0, 0, 0, tocolor(255, 255, 255, 255), true)
    end

    dxDrawText(
        "Elige un método de pago para pagar el tratamiento del EMS",
        winX + 40 * sw, winY + 170 * sh, winX + winW - 40 * sw, winY + 230 * sh,
        tocolor(230, 235, 245, 255), 1, "default", "center", "top", true, true, true
    )

    local function drawBtn(b, label, r, g, blue)
        local hover = mouseIn(b.x, b.y, b.w, b.h)
        local a = hover and 255 or 220
        dxDrawRectangle(b.x, b.y, b.w, b.h, tocolor(r, g, blue, a), true)
        dxDrawText(label, b.x, b.y, b.x + b.w, b.y + b.h, tocolor(255, 255, 255, 255), 1, "default-bold", "center", "center", false, false, true)
    end

    drawBtn(btn.efectivo, "Efectivo", 30, 140, 70)
    drawBtn(btn.banco, "Banco", 30, 90, 170)
    drawBtn(btn.rechazar, "Rechazar Servicio", 170, 50, 50)
end

function onPanelClick(button, state)
    if button ~= "left" or state ~= "down" or not panelVisible then return end

    if mouseIn(btn.efectivo.x, btn.efectivo.y, btn.efectivo.w, btn.efectivo.h) then
        triggerServerEvent("reanimarEfectivo", localPlayer, sourceMedico, localPlayer)
        notify("success", "Éxito", "Te has reanimado pagando en efectivo.")
        closePanel()
        return
    end
    if mouseIn(btn.banco.x, btn.banco.y, btn.banco.w, btn.banco.h) then
        triggerServerEvent("reanimarBank", localPlayer, sourceMedico, localPlayer)
        notify("success", "Éxito", "Te has reanimado pagando desde el banco.")
        closePanel()
        return
    end
    if mouseIn(btn.rechazar.x, btn.rechazar.y, btn.rechazar.w, btn.rechazar.h) then
        triggerServerEvent("sura_rechazado", localPlayer, sourceMedico)
        notify("info", "Información", "Has rechazado el tratamiento.")
        closePanel()
    end
end

function PanelSura()
    if not logoTex then
        logoTex = dxCreateTexture("img/logo.png")
    end
    panelVisible = true
    showCursor(true)
    if not renderBound then
        addEventHandler("onClientRender", root, renderPanel, true, "low-5")
        renderBound = true
    end
    if not clickBound then
        addEventHandler("onClientClick", root, onPanelClick)
        clickBound = true
    end
end

-- Legacy: casi nadie lo dispara (factura va por crp_billing), se mantiene por compat.
addEvent("DNI>abrir>oxd", true)
addEventHandler("DNI>abrir>oxd", root, function(medico)
    sourceMedico = medico
    PanelSura()
end)

-- Forzar tercera persona durante RCP
local camViewSaved = nil
addEvent("sura_iniciarRCP", true)
addEventHandler("sura_iniciarRCP", root, function()
    if getCameraViewMode and setCameraViewMode then
        camViewSaved = { getCameraViewMode() }
        setCameraViewMode(1, 1)
    end
end)

addEvent("sura_terminarRCP", true)
addEventHandler("sura_terminarRCP", root, function()
    if camViewSaved and setCameraViewMode then
        local v, p = camViewSaved[1], camViewSaved[2]
        setCameraViewMode(v or 1, p or 1)
        camViewSaved = nil
    end
end)

addEvent("onClientNoMuerto", true)
addEventHandler("onClientNoMuerto", root, function()
    if source ~= localPlayer then return end
    setPedAnimation(localPlayer, false)
    setElementFrozen(localPlayer, false)
    toggleAllControls(true)
    showCursor(false)
    if panelVisible then closePanel() end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if panelVisible then closePanel() end
end)
