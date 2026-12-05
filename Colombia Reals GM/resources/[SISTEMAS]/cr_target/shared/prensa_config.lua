--[[ Prensa de weed — solo objeto 51014 (prenssa1) ]]

Config = Config or {}

Config.PrensaWeed = {
    modelId = 51014,
    modelToken = "prenssa1",
    maxDistance = 3.5,
    maxWeedUnits = 16,
    pressDurationMs = 5500,
    pressDropZ = 0.20,
    items = {
        weed = 74,
        paca = 185,
    },
    ui = {
        panelBackground = "assets/others/fondo_weed.png",
        slotTarget = "assets/others/slot_target_tray.png",
        slotInv = "assets/others/slot_inv.png",
        slotInvHover = "assets/others/slot_inv_hover.png",
        slotInvActive = "assets/others/slot_inv_active.png",
        btnClose = "assets/others/btn_close.png",
        btnCloseHover = "assets/others/btn_close_hover.png",
    },
}

local prensaEvents = {
    "cr_target:prensa:requestLoad",
    "cr_target:prensa:addWeed",
    "cr_target:prensa:cancelLoad",
    "cr_target:prensa:requestPress",
    "cr_target:prensa:takePaca",
    "cr_target:prensa:openLoad",
    "cr_target:prensa:updateLoad",
    "cr_target:prensa:forceClose",
    "cr_target:prensa:syncState",
}
for _, eventName in ipairs(prensaEvents) do
    addEvent(eventName, true)
end
