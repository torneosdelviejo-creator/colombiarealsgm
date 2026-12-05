-- -- Evento abrir panel fabricacion
-- function abrirPanelArmeria()
--     if not isElement(panelPoliciaArmeria.ventana) then
--         crearPanelPoliciaArmeria()
--         showCursor(true)
--         centrarVentana(panelPoliciaArmeria.ventana)
--     end
-- end
-- addEvent("policia:abrirPanelArmeria", true)
-- addEventHandler("policia:abrirPanelArmeria", localPlayer, abrirPanelArmeria)

-- loadstring(exports.dgs:dgsImportFunction())()

-- --Panel armeria policial
-- panelPoliciaArmeria = {}
-- function crearPanelPoliciaArmeria()
--     panelPoliciaArmeria.ventana = dgsCreateWindow(353, 180, 325, 375, "Armería", false)
-- 	dgsWindowSetSizable(panelPoliciaArmeria.ventana, false) 


--     panelPoliciaArmeria.ventanaDescripcion = dgsCreateLabel(0, 0.05, 1, 0.25, "Este es el menú de la Armería de PFA.\nAquí puedes guardar todas tus armas y recoger nuevas\n armas del departamento.", true, panelPoliciaArmeria.ventana)
--     dgsLabelSetHorizontalAlign(panelPoliciaArmeria.ventanaDescripcion, "center")

		
--     panelPoliciaArmeria.listaArmasPolicia = dgsCreateGridList(7, 80, 220, 260, false, panelPoliciaArmeria.ventana)
--     dgsGridListAddColumn(panelPoliciaArmeria.listaArmasPolicia, "ID", 0.15)
--     dgsGridListAddColumn(panelPoliciaArmeria.listaArmasPolicia, "Arma", 0.90)

--     panelPoliciaArmeria.guardarArmas = dgsCreateButton(231, 80, 90, 27, "Guardar armas", false, panelPoliciaArmeria.ventana)
--     addEventHandler("onDgsMouseClickDown", panelPoliciaArmeria.guardarArmas, guardarArmasPolicial, false)

--     panelPoliciaArmeria.sacarArma = dgsCreateButton(231, 125, 90, 27, "Sacar arma", false, panelPoliciaArmeria.ventana)
--     addEventHandler("onDgsMouseClickDown", panelPoliciaArmeria.sacarArma, sacarArmaPolicial, false)

--     addEventHandler("onDgsWindowClose", panelPoliciaArmeria.ventana, alCerrarVentana)
--     cargarListaArmasPolicia()
-- end

-- function alCerrarVentana()
-- 	showCursor(false)
-- 	panelPoliciaArmeria = {}
-- end

-- function centrarVentana(ventana)
-- 	local screenW, screenH = dgsGetScreenSize()
-- 	local windowW, windowH = dgsGetSize(ventana, false)
-- 	local x, y = (screenW - windowW) /2, (screenH - windowH) /2
-- 	dgsSetPosition(ventana, x, y, false)
-- end

-- function cerrarPanelPoliciaArmeria()
--     destroyElement(panelPoliciaArmeria.ventana)
-- 	showCursor(false)
-- 	panelPoliciaArmeria = {}
-- end


-- function guardarArmasPolicial()
--     triggerServerEvent("policia:GuardarTodasLasArmas", localPlayer, localPlayer)
-- end

-- function sacarArmaPolicial()
--     local row = dgsGridListGetSelectedItem(panelPoliciaArmeria.listaArmasPolicia)
--     if (not row or row == -1) then return end
--     local idarma = dgsGridListGetItemText(panelPoliciaArmeria.listaArmasPolicia, row, 1)
--     local nombreArma = dgsGridListGetItemText(panelPoliciaArmeria.listaArmasPolicia, row, 2)

--     triggerServerEvent("policia:ArmeriaSacarArma", localPlayer, localPlayer, idarma, nombreArma)
-- end


-- function cargarListaArmasPolicia()
--     dgsGridListClear(panelPoliciaArmeria.listaArmasPolicia)

--     -- Rango 2 
--     if getElementData(source, "policia:FaccionRango") == 2 then
--         local conjunto1 = dgsGridListAddRow(panelPoliciaArmeria.listaArmasPolicia)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto1, 1, "3", false, false)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto1, 2, "Porra", false, false)

--         local conjunto2 = dgsGridListAddRow(panelPoliciaArmeria.listaArmasPolicia)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto2, 1, "24", false, false)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto2, 2, "Desert Eagle", false, false)

--         local conjunto3 = dgsGridListAddRow(panelPoliciaArmeria.listaArmasPolicia)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto3, 1, "65", false, false)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto3, 2, "Chaleco Antibalas", false, false)
--     end

--     -- Rango 3 y 4  
--     if getElementData(source, "policia:FaccionRango") == 4  or getElementData(source, "policia:FaccionRango") == 3 then
--         local conjunto1 = dgsGridListAddRow(panelPoliciaArmeria.listaArmasPolicia)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto1, 1, "3", false, false)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto1, 2, "Porra", false, false)

--         local conjunto2 = dgsGridListAddRow(panelPoliciaArmeria.listaArmasPolicia)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto2, 1, "24", false, false)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto2, 2, "Desert Eagle", false, false)

--         local conjunto3 = dgsGridListAddRow(panelPoliciaArmeria.listaArmasPolicia)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto3, 1, "29", false, false)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto3, 2, "Subfusil MP5", false, false)

--         local conjunto4 = dgsGridListAddRow(panelPoliciaArmeria.listaArmasPolicia)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto4, 1, "65", false, false)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto4, 2, "Chaleco Antibalas", false, false)
--     end

--     -- Rango 5 a 17
--     if getElementData(source, "policia:FaccionRango") >= 5 and getElementData(source, "policia:FaccionRango") <= 18 then
--         local conjunto1 = dgsGridListAddRow(panelPoliciaArmeria.listaArmasPolicia)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto1, 1, "3", false, false)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto1, 2, "Porra", false, false)

--         local conjunto2 = dgsGridListAddRow(panelPoliciaArmeria.listaArmasPolicia)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto2, 1, "24", false, false)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto2, 2, "Desert Eagle", false, false)

--         local conjunto4 = dgsGridListAddRow(panelPoliciaArmeria.listaArmasPolicia)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto4, 1, "29", false, false)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto4, 2, "Subfusil MP5", false, false)

--         local conjunto5 = dgsGridListAddRow(panelPoliciaArmeria.listaArmasPolicia)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto5, 1, "31", false, false)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto5, 2, "Fusil M4A1", false, false)

--         local conjunto6 = dgsGridListAddRow(panelPoliciaArmeria.listaArmasPolicia)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto6, 1, "65", false, false)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto6, 2, "Chaleco Antibalas", false, false)
--     end

--     -- Rango 12 en adelante
--     if getElementData(source, "policia:FaccionRango") >= 18 then
--         local conjunto1 = dgsGridListAddRow(panelPoliciaArmeria.listaArmasPolicia)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto1, 1, "3", false, false)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto1, 2, "Porra", false, false)

--         local conjunto2 = dgsGridListAddRow(panelPoliciaArmeria.listaArmasPolicia)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto2, 1, "24", false, false)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto2, 2, "Desert Eagle", false, false)

--         local conjunto3 = dgsGridListAddRow(panelPoliciaArmeria.listaArmasPolicia)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto3, 1, "25", false, false)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto3, 2, "Escopeta Remington", false, false)

--         local conjunto4 = dgsGridListAddRow(panelPoliciaArmeria.listaArmasPolicia)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto4, 1, "29", false, false)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto4, 2, "Subfusil MP5", false, false)

--         local conjunto5 = dgsGridListAddRow(panelPoliciaArmeria.listaArmasPolicia)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto5, 1, "31", false, false)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto5, 2, "Fusil M4A1", false, false)

--         local conjunto6 = dgsGridListAddRow(panelPoliciaArmeria.listaArmasPolicia)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto6, 1, "34", false, false)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto6, 2, "Francotirador", false, false)

--         local conjunto7 = dgsGridListAddRow(panelPoliciaArmeria.listaArmasPolicia)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto7, 1, "17", false, false)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto7, 2, "Granada Lacrimógena", false, false)

--         local conjunto8 = dgsGridListAddRow(panelPoliciaArmeria.listaArmasPolicia)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto8, 1, "65", false, false)
--         dgsGridListSetItemText(panelPoliciaArmeria.listaArmasPolicia, conjunto8, 2, "Chaleco Antibalas", false, false)
--     end
-- end

