-- -- Evento abrir panel fabricacion
-- function abrirPanelServicio()
--     if not isElement(panelPolicia.ventana) then
--         crearPanelPolicia()
--         showCursor(true)
--         centrarVentana(panelPolicia.ventana)
--     end
-- end
-- addEvent("policia:abrirPanelServicio", true)
-- addEventHandler("policia:abrirPanelServicio", localPlayer, abrirPanelServicio)

-- loadstring(exports.dgs:dgsImportFunction())()

-- --Panel cambiador policial
-- panelPolicia = {}
-- function crearPanelPolicia()
--     panelPolicia.ventana = dgsCreateWindow(353, 180, 325, 375, "Cambiador", false)
-- 	dgsWindowSetSizable(panelPolicia.ventana, false) 


--     panelPolicia.ventanaDescripcion = dgsCreateLabel(0, 0.05, 1, 0.25, "Este es el menú del Cambiador de PFA.\nEn él puedes guardar tu ropa actual y colocarte la\n ropa de servicio.", true, panelPolicia.ventana)
--     dgsLabelSetHorizontalAlign(panelPolicia.ventanaDescripcion, "center")

		
--     panelPolicia.listaRopaPolicia = dgsCreateGridList(7, 80, 150, 260, false, panelPolicia.ventana)
--     dgsGridListAddColumn(panelPolicia.listaRopaPolicia, "ID", 0.15)
--     dgsGridListAddColumn(panelPolicia.listaRopaPolicia, "Descripción", 0.85)

--     panelPolicia.quitarRopaPolicia = dgsCreateButton(172, 80, 140, 27, "Guardar ropa", false, panelPolicia.ventana)
--     addEventHandler("onDgsMouseClickDown", panelPolicia.quitarRopaPolicia, quitarRopaPolicia, false)

--     panelPolicia.colocarRopa = dgsCreateButton(172, 200, 140, 27, "Cambiar a...", false, panelPolicia.ventana)
--     addEventHandler("onDgsMouseClickDown", panelPolicia.colocarRopa, cambiarRopaPolicia, false)

--     if getElementData(localPlayer, "duty") then
--         panelPolicia.salirServicio = dgsCreateButton(172, 240, 140, 27, "Dejar placa", false, panelPolicia.ventana)
--         addEventHandler("onDgsMouseClickDown", panelPolicia.salirServicio, toggleServicioPolicia, false)
--     else
--         panelPolicia.entrarServicio = dgsCreateButton(172, 240, 140, 27, "Tomar placa", false, panelPolicia.ventana)
--         addEventHandler("onDgsMouseClickDown", panelPolicia.entrarServicio, toggleServicioPolicia, false)
--     end

--     addEventHandler("onDgsWindowClose", panelPolicia.ventana, alCerrarVentana)
--     cargarRopaPanelPolicia()
-- end

-- function alCerrarVentana()
-- 	showCursor(false)
-- 	panelPolicia = {}
-- end

-- function centrarVentana(ventana)
-- 	local screenW, screenH = dgsGetScreenSize()
-- 	local windowW, windowH = dgsGetSize(ventana, false)
-- 	local x, y = (screenW - windowW) /2, (screenH - windowH) /2
-- 	dgsSetPosition(ventana, x, y, false)
-- end

-- function cerrarPanelPolicia()
--     destroyElement(panelPolicia.ventana)
-- 	showCursor(false)
-- 	panelPolicia = {}
-- end


-- function quitarRopaPolicia()
--     triggerServerEvent("policia:QuitarRopaPolicia", localPlayer, localPlayer)
-- end

-- local antiSpamToggleServicio = {}
-- function toggleServicioPolicia()
--     if isTimer(antiSpamToggleServicio[localPlayer]) then
--         cancelEvent()
--     else
--         antiSpamToggleServicio[localPlayer] = setTimer(function() antiSpamToggleServicio[localPlayer] = nil end, 1000, 1, localPlayer)
--         triggerServerEvent("policia:ToggleServicio", localPlayer, localPlayer)
--         cerrarPanelPolicia()
--     end
-- end

-- function cambiarRopaPolicia()
--     local row = dgsGridListGetSelectedItem(panelPolicia.listaRopaPolicia)
--     if (not row or row == -1) then return end
--     local idskin = dgsGridListGetItemText(panelPolicia.listaRopaPolicia, row, 1)

--     triggerServerEvent("policia:PanelCambiarRopa", localPlayer, localPlayer, idskin)
-- end


-- function cargarRopaPanelPolicia()
--     dgsGridListClear(panelPolicia.listaRopaPolicia)

--     if getElementData(source, "policia:FaccionGenero") == 1 then

--         -- Rango 2 a 4
--         if getElementData(source, "policia:FaccionRango") >= 1 and getElementData(source, "policia:FaccionRango") <= 4 then
--             local conjunto1 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto1, 1, "01", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto1, 2, "Cabo", false, false)

--             local conjunto2 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto2, 1, "02", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto2, 2, "Cabo", false, false)

--             local conjunto3 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto3, 1, "03", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto3, 2, "Cabo", false, false)

--             local conjunto4 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto4, 1, "04", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto4, 2, "Cabo", false, false)

--             local conjunto5 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto5, 1, "05", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto5, 2, "Cabo", false, false)

--             local conjunto6 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto6, 1, "06", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto6, 2, "Cabo", false, false)

--             local conjunto7 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto7, 1, "07", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto7, 2, "Cabo", false, false)

--             local conjunto8 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto8, 1, "08", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto8, 2, "Cabo", false, false)

--             local conjunto9 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto9, 1, "09", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto9, 2, "Cabo", false, false)

--             local conjunto10 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto10, 1, "10", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto10, 2, "Cabo", false, false)

--             local conjunto11 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto11, 1, "11", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto11, 2, "Motorizada", false, false)
--         end

--         -- Rango 5 en adelante
--         if getElementData(source, "policia:FaccionRango") >= 5 then
--             local conjunto1 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto1, 1, "01", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto1, 2, "Cabo", false, false)

--             local conjunto2 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto2, 1, "02", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto2, 2, "Cabo", false, false)

--             local conjunto3 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto3, 1, "03", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto3, 2, "Cabo", false, false)

--             local conjunto4 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto4, 1, "04", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto4, 2, "Cabo", false, false)

--             local conjunto5 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto5, 1, "05", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto5, 2, "Cabo", false, false)

--             local conjunto6 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto6, 1, "06", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto6, 2, "Cabo", false, false)

--             local conjunto7 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto7, 1, "07", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto7, 2, "Cabo", false, false)

--             local conjunto8 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto8, 1, "08", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto8, 2, "Cabo", false, false)

--             local conjunto9 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto9, 1, "09", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto9, 2, "Cabo", false, false)

--             local conjunto10 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto10, 1, "10", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto10, 2, "Cabo", false, false)

--             local conjunto11 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto11, 1, "11", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto11, 2, "Motorizada", false, false)

--             local conjunto12 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto12, 1, "12", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto12, 2, "Gendarmeria", false, false)

--             local conjunto13 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto13, 1, "13", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto13, 2, "Gendarmeria", false, false)

--             local conjunto14 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto14, 1, "14", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto14, 2, "Instructor", false, false)

--             local conjunto15 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto15, 1, "15", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto15, 2, "GEOF", false, false)

--             local conjunto16 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto16, 1, "16", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto16, 2, "GEOF", false, false)
            
--             local conjunto17 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto17, 1, "17", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto17, 2, "DDI", false, false)

--             local conjunto18 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto18, 1, "18", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto18, 2, "FOE", false, false)

--             local conjunto19 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto19, 1, "19", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto19, 2, "FOE", false, false)
--         end
--     else
--         if getElementData(source, "policia:FaccionRango") >= 1 then
--             local conjunto1 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto1, 1, "01", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto1, 2, "Cabo", false, false)

--             local conjunto2 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto2, 1, "02", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto2, 2, "Cabo", false, false)

--             local conjunto3 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto3, 1, "03", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto3, 2, "Cabo", false, false)

--             local conjunto4 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto4, 1, "04", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto4, 2, "Cabo", false, false)

--             local conjunto5 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto5, 1, "05", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto5, 2, "Cabo", false, false)

--             local conjunto6 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto6, 1, "06", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto6, 2, "Cabo", false, false)

--             local conjunto7 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto7, 1, "07", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto7, 2, "Cabo", false, false)

--             local conjunto8 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto8, 1, "08", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto8, 2, "Cabo", false, false)

--             local conjunto9 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto9, 1, "09", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto9, 2, "Cabo", false, false)

--             local conjunto10 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto10, 1, "10", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto10, 2, "Cabo", false, false)

--             local conjunto11 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto11, 1, "11", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto11, 2, "Motorizada", false, false)

--             local conjunto12 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto12, 1, "12", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto12, 2, "Gendarmeria", false, false)

--             local conjunto13 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto13, 1, "13", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto13, 2, "GEOF", false, false)

--             local conjunto14 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto14, 1, "14", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto14, 2, "GEOF", false, false)

--             local conjunto15 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto15, 1, "15", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto15, 2, "DDI", false, false)

--             local conjunto16 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto16, 1, "16", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto16, 2, "FOE", false, false)

--             local conjunto17 = dgsGridListAddRow(panelPolicia.listaRopaPolicia)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto17, 1, "17", false, false)
--             dgsGridListSetItemText(panelPolicia.listaRopaPolicia, conjunto17, 2, "FOE", false, false)
--         end
--     end
-- end

