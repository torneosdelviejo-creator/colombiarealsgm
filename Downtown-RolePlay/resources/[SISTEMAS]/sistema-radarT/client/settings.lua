--[[ Carga y guardado de ajustes del panel por personaje. ]]

CRPRadarSettings = {
    loaded = false,
    loading = false,
    saveTimer = nil,
    retryTimer = nil,
    SAVE_DELAY_MS = 1200,
    LOAD_RETRY_MS = 2500,
    MAX_LOAD_RETRIES = 12,
    loadAttempts = 0,
}

local function cancelTimer(timerRef)
    if timerRef and isTimer(timerRef) then
        killTimer(timerRef)
    end
    return nil
end

function CRPRadarSettings.serialize()
    return CRPUserSettings.fromConfig()
end

function CRPRadarSettings.apply(data)
    CRPUserSettings.applyToConfig(data)
    if CRPRadarPanel and CRPRadarPanel.applyAll then
        CRPRadarPanel.applyAll()
    end
    CRPRadarSettings.loaded = true
    CRPRadarSettings.loading = false
    if CRPRadarVisibility and CRPRadarVisibility.refresh then
        CRPRadarVisibility.refresh()
    end
end

function CRPRadarSettings.scheduleSave()
    if not CRPRadarSettings.loaded then
        return
    end
    CRPRadarSettings.saveTimer = cancelTimer(CRPRadarSettings.saveTimer)
    CRPRadarSettings.saveTimer = setTimer(function()
        CRPRadarSettings.saveTimer = nil
        triggerServerEvent("sistema-radarT:saveSettings", localPlayer, CRPRadarSettings.serialize())
    end, CRPRadarSettings.SAVE_DELAY_MS, 1)
end

function CRPRadarSettings.saveNow()
    if not CRPRadarSettings.loaded then
        return
    end
    CRPRadarSettings.saveTimer = cancelTimer(CRPRadarSettings.saveTimer)
    triggerServerEvent("sistema-radarT:saveSettings", localPlayer, CRPRadarSettings.serialize())
end

function CRPRadarSettings.onChanged()
    CRPRadarSettings.scheduleSave()
end

function CRPRadarSettings.requestLoad()
    if CRPRadarSettings.loading then
        return
    end
    -- Sin personaje aún: no pedir (evita ráfaga request/receive false en login).
    if not tonumber(getElementData(localPlayer, "characterID")) then
        return
    end
    CRPRadarSettings.loading = true
    triggerServerEvent("sistema-radarT:requestSettings", localPlayer)
end

local function scheduleRetry()
    if CRPRadarSettings.loaded then
        return
    end
    if CRPRadarSettings.loadAttempts >= CRPRadarSettings.MAX_LOAD_RETRIES then
        CRPRadarSettings.loading = false
        return
    end
    if not tonumber(getElementData(localPlayer, "characterID")) then
        CRPRadarSettings.loading = false
        return
    end
    CRPRadarSettings.retryTimer = cancelTimer(CRPRadarSettings.retryTimer)
    CRPRadarSettings.retryTimer = setTimer(function()
        CRPRadarSettings.retryTimer = nil
        CRPRadarSettings.loadAttempts = CRPRadarSettings.loadAttempts + 1
        CRPRadarSettings.loading = false
        CRPRadarSettings.requestLoad()
    end, CRPRadarSettings.LOAD_RETRY_MS, 1)
end

function CRPRadarSettings.init()
    addEvent("sistema-radarT:receiveSettings", true)
    addEvent("crp_radar:receiveSettings", true)
    local function onReceiveSettings(data)
        CRPRadarSettings.retryTimer = cancelTimer(CRPRadarSettings.retryTimer)
        CRPRadarSettings.loading = false
        if type(data) == "table" then
            CRPRadarSettings.apply(data)
            CRPRadarSettings.loadAttempts = 0
            return
        end
        scheduleRetry()
    end
    addEventHandler("sistema-radarT:receiveSettings", localPlayer, onReceiveSettings)
    addEventHandler("crp_radar:receiveSettings", localPlayer, onReceiveSettings)

    addEventHandler("onClientElementDataChange", localPlayer, function(key)
        if key == "characterID" and tonumber(getElementData(localPlayer, "characterID")) then
            CRPRadarSettings.loadAttempts = 0
            CRPRadarSettings.loaded = false
            CRPRadarSettings.requestLoad()
        end
    end)

    -- Carga inicial (solo si ya hay personaje; si no, el dataChange lo dispara).
    setTimer(function()
        if tonumber(getElementData(localPlayer, "characterID")) then
            CRPRadarSettings.requestLoad()
            scheduleRetry()
        end
    end, 600, 1)
end

function CRPRadarSettings.destroy()
    CRPRadarSettings.saveNow()
    CRPRadarSettings.saveTimer = cancelTimer(CRPRadarSettings.saveTimer)
    CRPRadarSettings.retryTimer = cancelTimer(CRPRadarSettings.retryTimer)
    CRPRadarSettings.loaded = false
    CRPRadarSettings.loading = false
end
