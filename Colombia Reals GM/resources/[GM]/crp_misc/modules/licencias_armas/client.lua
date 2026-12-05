addEvent("lic55:chunk", true)
addEvent("lic55:fin", true)

local screenW, screenH = guiGetScreenSize()
local window

addEvent("lic55:abrir", true)
addEventHandler("lic55:abrir", root, function()
    if isElement(window) then destroyElement(window) end

    window = guiCreateWindow(
        (screenW - 700) / 2,
        (screenH - 400) / 2,
        700, 400,
        "Licencias de Armas - INLA",
        false
    )

    local grid = guiCreateGridList(10, 30, 680, 320, false, window)
    guiGridListAddColumn(grid, "Licencia ID", 0.12)
    guiGridListAddColumn(grid, "Arma", 0.18)
    guiGridListAddColumn(grid, "Estado", 0.15)
    guiGridListAddColumn(grid, "Titular", 0.25)
    guiGridListAddColumn(grid, "Justicia", 0.25)


    local cerrar = guiCreateButton(580, 360, 100, 30, "Cerrar", false, window)

    addEventHandler("onClientGUIClick", cerrar, function()
        triggerServerEvent("lic55:cerrar", localPlayer)
        destroyElement(window)
        showCursor(false)
    end, false)

    guiGridListClear(grid)
    showCursor(true)

    triggerServerEvent("lic55:solicitar", localPlayer)

    -- Recibir chunks
    addEventHandler("lic55:chunk", root, function(chunk)
        for _, v in ipairs(chunk) do
            local row = guiGridListAddRow(grid)
            guiGridListSetItemText(grid, row, 1, tostring(v.licenciaID or "-"), false, false)
            guiGridListSetItemText(grid, row, 2, tostring(v.weapon or "N/A"), false, false)

-- Estado legible
            local estado = v.status == "1" and "Activa" or "Vigente"
            guiGridListSetItemText(grid, row, 3, estado, false, false)

            guiGridListSetItemText(grid, row, 4, v.nombreDueno or "Desconocido", false, false)
            guiGridListSetItemText(grid, row, 5, v.nombreJusticia or "N/A", false, false)

        end
    end)

    addEventHandler("lic55:fin", root, function()
        -- aquí puedes poner loading off si quieres
    end)
end)
