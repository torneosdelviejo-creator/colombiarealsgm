--[[ Visibilidad del minimapa: selector, login y exports externos. ]]

CRPRadarVisibility = {
    exportHidden = false,
}

local function isSelectorActive()
    return getElementData(localPlayer, "selector:visible") == true
end

local function isLoginActive()
    return getElementData(localPlayer, "login:visible") == true
end

local function isGameplayHudBlocked()
    return getElementData(localPlayer, "crp:blockGameplayHud") == true
end

local function hasCharacter()
    return (tonumber(getElementData(localPlayer, "characterID")) or 0) > 0
end

function CRPRadarVisibility.canRender()
    if CRPRadarVisibility.exportHidden then
        return false
    end
    if isSelectorActive() or isLoginActive() or isGameplayHudBlocked() then
        return false
    end
    if not hasCharacter() then
        return false
    end
    return true
end

function CRPRadarVisibility.refresh()
    local show = CRPRadarVisibility.canRender()
    CRPRadar.setVisible(show)
    if CRPRadar.syncRenderLoop then
        CRPRadar.syncRenderLoop()
    end
    return show
end

function CRPRadarVisibility.setExportHidden(state)
    CRPRadarVisibility.exportHidden = not not state
    return CRPRadarVisibility.refresh()
end

function CRPRadarVisibility.init()
    CRPRadar.setVisible(false)

    addEventHandler("onClientElementDataChange", localPlayer, function(key)
        if key == "selector:visible"
            or key == "login:visible"
            or key == "crp:blockGameplayHud"
            or key == "characterID" then
            CRPRadarVisibility.refresh()
        end
    end)

    setTimer(CRPRadarVisibility.refresh, 800, 1)
end
