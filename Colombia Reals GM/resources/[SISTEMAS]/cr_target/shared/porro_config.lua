--[[ Armado de porros en mesa (customModelId 51004) ]]

Config = Config or {}

Config.PorroCraft = {
    tableModelId = 51004,
    maxDistance = 3.5,

    items = {
        base = 75,
        mono = 74,
        hammer = 155,
        paper = 86,
        result = 18,
    },

    -- Usos por defecto si el ítem viene con value=1 (compat tienda vieja)
    defaultToolUses = 16,
    treatValueOneAsMax = true,

    hammerHitsNeeded = 6,
    gramsDragsNeeded = 3,
    rollDurationMs = 4500,

    craftAnimBlock = "bd_fire",
    craftAnimName = "wash_up",

    sounds = {
        hammer = "assets/sounds/golpes_martillo.mp3",
        rolling = "assets/sounds/rolling_paper.mp3",
    },
    hammerSoundVolume = 0.85,
    rollingSoundVolume = 0.75,

    ui = {
        panelBackground = "assets/others/fondo_weed.png",
        chipActive = "assets/others/chip_active.png",
        chipIdle = "assets/others/chip_idle.png",
        chipDone = "assets/others/chip_done.png",
        slotTray = "assets/others/slot_tray.png",
        slotPaper = "assets/others/slot_paper.png",
        slotTargetTray = "assets/others/slot_target_tray.png",
        slotTargetPaper = "assets/others/slot_target_paper.png",
        slotInv = "assets/others/slot_inv.png",
        slotInvHover = "assets/others/slot_inv_hover.png",
        slotInvActive = "assets/others/slot_inv_active.png",
        btnClose = "assets/others/btn_close.png",
        btnCloseHover = "assets/others/btn_close_hover.png",
    },
}
