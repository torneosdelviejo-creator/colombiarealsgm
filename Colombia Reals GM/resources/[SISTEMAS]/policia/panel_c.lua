local dxCreateFont = function(path, ...)
	return _G.dxCreateFont(PoliFile(path), ...)
end
local dxDrawImage = function(x, y, w, h, src, ...)
	if type(src) == "string" then src = PoliFile(src) end
	return _G.dxDrawImage(x, y, w, h, src, ...)
end

local desplazamiento = 0  -- Desplazamiento actual
local maxElementosVisibles = 4  -- Número máximo de elementos visibles


-- Índices de fila seleccionados en el grid de depósito (selección múltiple con Ctrl+clic)
local function getDepositosSelectedRowIndices()
	if not griddepositos or not isElement(griddepositos) then
		return {}
	end
	local rows = {}
	if guiGridListGetSelectedItems then
		local ok, items = pcall(guiGridListGetSelectedItems, griddepositos)
		if ok and type(items) == "table" then
			for _, it in ipairs(items) do
				local r = type(it) == "table" and it.row or it
				if type(r) == "number" and r >= 0 then
					table.insert(rows, r)
				end
			end
		end
	end
	if #rows == 0 then
		local r = guiGridListGetSelectedItem(griddepositos)
		if r >= 0 then
			table.insert(rows, r)
		end
	end
	return rows
end

-- Rango por defecto del histórico de depósito: últimos 30 días hasta hoy (AAAA-MM-DD)
local function getDefaultDepositoHistDateRange()
	local now = os.time()
	local hasta = os.date("%Y-%m-%d", now)
	local desde = os.date("%Y-%m-%d", now - 30 * 24 * 3600)
	return desde, hasta
end

-- Visibilidad: spawn + eliminar huérfano solo para Desarrollador / Administrador / EncargadoSupremo / EncargadodeStaff
-- Alto mando depósito: panel_mdt.lua

-- Refresh depósito huérfano: panel_mdt.lua

function ventanaPrincipal(sql1, sql2, sql3, sql4, sql5)
	local screenW, screenH = guiGetScreenSize()
	setElementData(getLocalPlayer(), "GUIPol", true)
	showCursor(true)
    GUIPolicial = guiCreateWindow((screenW - 1075) / 2, (screenH - 665) / 2, 1075, 665, "Panel Transito ", false)
    guiWindowSetSizable(GUIPolicial, false)

       tabpanel = guiCreateTabPanel(51, 59, 979, 569, false, GUIPolicial)
		tabordenes = guiCreateTab("Órdenes de búsqueda", tabpanel)

		gridordenes = guiCreateGridList(29, 16, 916, 427, false, tabordenes)
		guiGridListAddColumn(gridordenes, "Orden Nº", 0.05)
        guiGridListAddColumn(gridordenes, "Nombre/Matrícula buscados", 0.2)
        guiGridListAddColumn(gridordenes, "Estado", 0.1)
        guiGridListAddColumn(gridordenes, "Agente emisor", 0.15)
        guiGridListAddColumn(gridordenes, "Razon", 0.3)
		guiGridListAddColumn(gridordenes, "Fecha", 0.15)
		for k, v in ipairs(sql1) do
		    local r = guiGridListAddRow(gridordenes)
			guiGridListSetItemText(gridordenes, r, 1, tostring(v.ordenID), false, false)
			guiGridListSetItemText(gridordenes, r, 2, tostring(v.nombre), false, false)
			guiGridListSetItemText(gridordenes, r, 3, tostring(v.estado), false, false)
			if tostring(v.estado) == "Activa" then
				guiGridListSetItemColor(gridordenes, r, 3, 0, 255, 0)
			elseif tostring(v.estado) == "Urgente" then
				guiGridListSetItemColor(gridordenes, r, 3, 255, 255, 0)
			elseif tostring(v.estado) == "Suspendida" then
				guiGridListSetItemColor(gridordenes, r, 3, 255, 0, 0)
			elseif tostring(v.estado) == "Eliminada" then
				guiGridListSetItemColor(gridordenes, r, 3, 0, 0, 255)
			else
				guiGridListRemoveRow(gridordenes, r)
			end
			guiGridListSetItemText(gridordenes, r, 4, tostring(v.agente), false, false)
			guiGridListSetItemText(gridordenes, r, 5, tostring(v.razon), false, false)
			guiGridListSetItemText(gridordenes, r, 6, tostring(v.fecha), false, false)
		end
        bnuevaorden = guiCreateButton(188, 467, 179, 48, "Nueva orden", false, tabordenes)
        bmodiforden = guiCreateButton(402, 467, 179, 48, "Modificar orden", false, tabordenes)
        beliminorden = guiCreateButton(616, 467, 179, 48, "Eliminar orden", false, tabordenes)
		
		-- NUEVO TAB: VEHICULOS ROBADOS --
		tabvehrobados = guiCreateTab("Vehículos robados", tabpanel)
		
		gridrobados = guiCreateGridList(29, 16, 916, 467, false, tabvehrobados)
		bRecuperar = guiCreateButton(402, 475, 179, 48, "Recuperar vehículo", false, tabvehrobados)
		guiGridListAddColumn(gridrobados, "Denuncia Nº", 0.33) 
		guiGridListAddColumn(gridrobados, "Matrícula", 0.33)
        guiGridListAddColumn(gridrobados, "Modelo", 0.33)
        --guiGridListAddColumn(gridrobados, "Fecha", 0.2)

        -- FIN VEHICULOS ROBADOS --


        tabarrestos = guiCreateTab("Historiales de arresto", tabpanel)
		
		gridarrestos = guiCreateGridList(29, 16, 916, 427, false, tabarrestos)
		guiGridListAddColumn(gridarrestos, "Histor. Nº", 0.06)
        guiGridListAddColumn(gridarrestos, "Nombre", 0.12)
        guiGridListAddColumn(gridarrestos, "DNI", 0.09)
        guiGridListAddColumn(gridarrestos, "Residencia", 0.15)
        guiGridListAddColumn(gridarrestos, "Profesion", 0.1)
		guiGridListAddColumn(gridarrestos, "Delitos", 0.3)
		guiGridListAddColumn(gridarrestos, "Agente emisor", 0.12)

        -- bnuevohistorial = guiCreateButton(296, 467, 179, 48, "Añadir historial", false, tabarrestos)
        -- bmodifhistorial = guiCreateButton(511, 467, 179, 48, "Modificar historial", false, tabarrestos)
		
		tabdepositos = guiCreateTab("Archivo del depósito", tabpanel)

		guiCreateLabel(29, 18, 70, 18, "Matrícula:", false, tabdepositos)
		editDepMat = guiCreateEdit(100, 14, 130, 24, "", false, tabdepositos)
		guiCreateLabel(245, 18, 70, 18, "Propietario:", false, tabdepositos)
		editDepProp = guiCreateEdit(320, 14, 200, 24, "", false, tabdepositos)
		btnDepFiltrar = guiCreateButton(535, 12, 100, 28, "Filtrar", false, tabdepositos)
		guiCreateLabel(645, 18, 300, 18, "Varias filas: Ctrl + clic", false, tabdepositos)

		griddepositos = guiCreateGridList(29, 48, 916, 395, false, tabdepositos)
		-- MTA: 0=fila única, 1=varias filas (Ctrl+clic), 2=celda única (mal: solo marca una celda)
		guiGridListSetSelectionMode(griddepositos, 1)
		guiGridListAddColumn(griddepositos, "Depo. Nº", 0.04)
        guiGridListAddColumn(griddepositos, "ID vehiculo", 0.04)
        guiGridListAddColumn(griddepositos, "Matrícula", 0.08)
        guiGridListAddColumn(griddepositos, "Modelo", 0.07)
        guiGridListAddColumn(griddepositos, "Color", 0.07)
        guiGridListAddColumn(griddepositos, "Propietario", 0.1)
		guiGridListAddColumn(griddepositos, "Razon", 0.22)
		guiGridListAddColumn(griddepositos, "Estado", 0.1)
		guiGridListAddColumn(griddepositos, "Agente", 0.1)
		guiGridListAddColumn(griddepositos, "Fecha", 0.14)

		tabdepositoHist = guiCreateTab("Histórico depósito (cepo retirado)", tabpanel)
		do
			local depHistDesde0, depHistHasta0 = getDefaultDepositoHistDateRange()
			guiCreateLabel(29, 18, 42, 18, "Desde:", false, tabdepositoHist)
			editDepHistDesde = guiCreateEdit(74, 14, 108, 24, depHistDesde0, false, tabdepositoHist)
			guiCreateLabel(192, 18, 42, 18, "Hasta:", false, tabdepositoHist)
			editDepHistHasta = guiCreateEdit(234, 14, 108, 24, depHistHasta0, false, tabdepositoHist)
			btnDepHistFiltrar = guiCreateButton(352, 12, 88, 28, "Filtrar", false, tabdepositoHist)
			btnDepHistUltimoMes = guiCreateButton(448, 12, 118, 28, "Último mes", false, tabdepositoHist)
			guiCreateLabel(575, 18, 370, 18, "AAAA-MM-DD · defecto: 30 días hasta hoy", false, tabdepositoHist)
		end
		griddepositosHist = guiCreateGridList(29, 48, 916, 395, false, tabdepositoHist)
		guiGridListAddColumn(griddepositosHist, "Depo. Nº", 0.04)
		guiGridListAddColumn(griddepositosHist, "ID vehiculo", 0.04)
		guiGridListAddColumn(griddepositosHist, "Matrícula", 0.08)
		guiGridListAddColumn(griddepositosHist, "Modelo", 0.07)
		guiGridListAddColumn(griddepositosHist, "Color", 0.07)
		guiGridListAddColumn(griddepositosHist, "Propietario", 0.1)
		guiGridListAddColumn(griddepositosHist, "Razon", 0.22)
		guiGridListAddColumn(griddepositosHist, "Estado", 0.1)
		guiGridListAddColumn(griddepositosHist, "Agente", 0.1)
		guiGridListAddColumn(griddepositosHist, "Fecha", 0.14)
		
        --bnuevodep = guiCreateButton(296, 467, 179, 48, "Añadir informe (/cepo)", false, tabdepositos)
		--guiSetEnabled ( bnuevodep, false )
        bspawnDep = guiCreateButton(296, 467, 200, 48, "Spawn detrás (no en mundo)", false, tabdepositos)
        bretirdep = guiCreateButton(511, 467, 179, 48, "Retirar vehículo", false, tabdepositos)
        belimDepOrfano = guiCreateButton(700, 467, 200, 48, "Eliminar registro (sin vehículo en BD)", false, tabdepositos)
        guiSetVisible(bspawnDep, false)
        guiSetVisible(belimDepOrfano, false)
		 
		 
		tabmultas = guiCreateTab("Registro de Multas", tabpanel)
		
		gridmultas = guiCreateGridList(29, 16, 916, 427, false, tabmultas)
		guiGridListAddColumn(gridmultas, "Multa Nº", 0.1)
        guiGridListAddColumn(gridmultas, "Agente", 0.15)
        guiGridListAddColumn(gridmultas, "DNI Sancionado", 0.1)
        guiGridListAddColumn(gridmultas, "Cantidad", 0.1)
        guiGridListAddColumn(gridmultas, "Razon", 0.3)
		guiGridListAddColumn(gridmultas, "Fecha", 0.15)
		
		tablicenciasarmas = guiCreateTab("Licencias de Armas", tabpanel)
		
		gridarmas = guiCreateGridList(29, 16, 916, 427, false, tablicenciasarmas)
		guiGridListAddColumn(gridarmas, "Licencia Nº", 0.05)
        guiGridListAddColumn(gridarmas, "Agente Judicial", 0.15)
        guiGridListAddColumn(gridarmas, "Nombre Titular", 0.15)
        guiGridListAddColumn(gridarmas, "Tipo Arma", 0.1)
        guiGridListAddColumn(gridarmas, "Coste", 0.15)
		guiGridListAddColumn(gridarmas, "Fecha", 0.15)
		guiGridListAddColumn(gridarmas, "Estado", 0.15)

        info = guiCreateLabel(597, 24, 182, 25, "Usuario: "..getPlayerName(getLocalPlayer()):gsub("_", " "), false, GUIPolicial)
        bcerrar = guiCreateButton(955, 25, 110, 44, "Cerrar", false, GUIPolicial)
		addEventHandler("onClientGUIClick", getRootElement(), botonPulsado)
end
-- /panel ahora abre la tablet MDT (panel_mdt.lua)
addEvent("onVentanaPolicial", true)

function botonPulsado ()
	if source == bcerrar then
		if isElement(GUIElimDepOrfano) then
			destroyElement(GUIElimDepOrfano)
		end
		guiGridListClear(gridordenes)
		guiGridListClear(gridarrestos)
		guiGridListClear(griddepositos)
		guiGridListClear(griddepositosHist)
		guiGridListClear(gridrobados)
		guiGridListClear(gridmultas)
		guiGridListClear(gridarmas)
		showCursor(false)
		destroyElement(GUIPolicial)
		setElementData(getLocalPlayer(), "GUIPol", false)
		setElementData(getLocalPlayer(), "nogui", false)
		toggleAllControls(true)
		removeEventHandler("onClientGUIClick", getRootElement(), botonPulsado)
	elseif source == bcancelar then
		destroyElement(GUINuevaOrden)
	elseif source == bnuevodep then
		nuevoDeposito()
	elseif source == beliminorden then
		eliminarOrden()
	elseif source == bnuevaorden then
		nuevaOrden()
	elseif source == bRecuperar then
		local row = guiGridListGetSelectedItem ( gridrobados )
		local denunciaID = guiGridListGetItemText ( gridrobados, row, 1 )
		triggerServerEvent("onRecuperarVehiculo", getLocalPlayer(), tostring(denunciaID))
	elseif source == bnuevohistorial then
		nuevoArresto()
	elseif source == bmodifhistorial then
		modArresto()
	elseif source == bcancelim then
		destroyElement(GUIElimOrden)
	elseif source == bcancelar3a then
		destroyElement(GUIModHistorialA)
	elseif source == bemitir then
		local nm = guiGetText(enm)
		local razon = guiGetText(erazon)
		triggerServerEvent("onOrdenBusqueda", getLocalPlayer(), tostring(nm), tostring(razon))
		destroyElement(GUINuevaOrden)
	elseif source == bcancmod then
		destroyElement(GUICambiarEstado)
	elseif source == bmodiforden then
		modOrden()
	elseif source == bsomod then
		local nm1 = tostring ( guiComboBoxGetItemText ( enm2 , guiComboBoxGetSelected ( enm2 ) ) )
		local razon1 = guiGetText(erazon2)
		local row = guiGridListGetSelectedItem ( gridordenes )
		local ordenID = guiGridListGetItemText ( gridordenes, row, 1 )
		triggerServerEvent("onModificarOrdenBusqueda", getLocalPlayer(), tostring(nm1), tostring(razon1), tostring(ordenID))
		destroyElement(GUICambiarEstado)
	elseif source == bcancelar3 then
		destroyElement(GUIHistorialArresto)
	elseif source == benviarhistoriala then
		local nm = guiGetText(enom)
		local dni = guiGetText(edni)
		local resi = guiGetText(eresid)
		local prof = guiGetText(eprof)
		local delitos = guiGetText(edelit)
		triggerServerEvent("onHistorialArrestos", getLocalPlayer(), tostring(nm), tostring(dni), tostring(resi), tostring(prof), tostring(delitos))
		destroyElement(GUIHistorialArresto)
	elseif source == benviarhistorialmod then
		local resi = guiGetText(eresid2)
		local prof = guiGetText(eprof2)
		local delitos = guiGetText(edelit2)
		local row = guiGridListGetSelectedItem ( gridarrestos )
		local historialID = guiGridListGetItemText ( gridarrestos, row, 1 )
		triggerServerEvent("onModificarHA", getLocalPlayer(), tostring(historialID), tostring(resi), tostring(prof), tostring(delitos))
		destroyElement(GUIModHistorialA)
	elseif source == bcancelar4a then
		destroyElement(GUIHistorialDeposito)
	elseif source == benviarhistorial then
		local idv = guiGetText(eidveh)
		local modelo = guiGetText(emodelo)
		local color = guiGetText(ecolor)
		local prop = guiGetText(eprop)
		local razon = guiGetText(erazonA)
		triggerServerEvent("onHistorialDeposito", getLocalPlayer(), tostring(idv), tostring(modelo), tostring(color), tostring(prop), tostring(razon))
		destroyElement(GUIHistorialDeposito)
	elseif source == bconfelim then
		local row = guiGridListGetSelectedItem ( gridordenes )
		local ordenID = guiGridListGetItemText ( gridordenes, row, 1 )
		triggerServerEvent("onEliminarOrden", getLocalPlayer(), tostring(ordenID))
		destroyElement(GUIElimOrden)
	elseif source == bcancret then
		destroyElement(GUIRetVeh)
	elseif source == bconfret then
		local row = guiGridListGetSelectedItem ( griddepositos )
		local depositoID = guiGridListGetItemText ( griddepositos, row, 1 )
		local vehicleID = guiGridListGetItemText ( griddepositos, row, 2 )
		local estado = guiGridListGetItemText ( griddepositos, row, 8 )
		if not string.find(estado, "etir") then -- Vehículo no retirado
			triggerServerEvent("onRetirarVehiculo", getLocalPlayer(), tostring(depositoID), tostring(vehicleID))
			guiGridListSetItemText(griddepositos, row, 8, "Retirado", false, false)
		end
		destroyElement(GUIRetVeh)
	elseif source == bspawnDep then
		local rows = getDepositosSelectedRowIndices()
		if #rows == 0 then
			outputChatBox("Selecciona una o varias filas del depósito (Ctrl + clic).", 255, 0, 0)
			return
		end
		local ids = {}
		local seen = {}
		for _, row in ipairs(rows) do
			local vid = guiGridListGetItemText(griddepositos, row, 2)
			if vid and vid ~= "" and not seen[vid] then
				seen[vid] = true
				table.insert(ids, vid)
			end
		end
		if #ids == 0 then
			return
		end
		if #ids == 1 then
			triggerServerEvent("onForzarSpawnVehiculoDeposito", getLocalPlayer(), ids[1])
		else
			triggerServerEvent("onForzarSpawnVehiculoDeposito", getLocalPlayer(), ids)
		end
	elseif source == bretirdep then

		retirarVehiculo()
	elseif source == belimDepOrfano then
		confirmElimDepOrfano()
	elseif source == bconfelimdep then
		local rows = getDepositosSelectedRowIndices()
		if #rows > 0 then
			local payload = {}
			local seen = {}
			for _, row in ipairs(rows) do
				local depositoID = guiGridListGetItemText(griddepositos, row, 1)
				local vehicleID = guiGridListGetItemText(griddepositos, row, 2)
				local key = tostring(depositoID) .. ":" .. tostring(vehicleID)
				if depositoID ~= "" and vehicleID ~= "" and not seen[key] then
					seen[key] = true
					table.insert(payload, { depositoID, vehicleID })
				end
			end
			if #payload == 1 then
				triggerServerEvent("onEliminarRegistroDepositoOrfano", getLocalPlayer(), payload[1][1], payload[1][2])
			elseif #payload > 1 then
				triggerServerEvent("onEliminarRegistroDepositoOrfano", getLocalPlayer(), payload)
			end
		end
		if isElement(GUIElimDepOrfano) then
			destroyElement(GUIElimDepOrfano)
		end
	elseif source == bcancelelimdep then
		if isElement(GUIElimDepOrfano) then
			destroyElement(GUIElimDepOrfano)
		end
	elseif source == btnDepFiltrar then
		triggerServerEvent("onSolicitarDatosPanel", getLocalPlayer(), 3, guiGetText(editDepMat), guiGetText(editDepProp))
	elseif source == btnDepHistFiltrar then
		triggerServerEvent(
			"onSolicitarDatosPanel",
			getLocalPlayer(),
			7,
			nil,
			nil,
			guiGetText(editDepHistDesde),
			guiGetText(editDepHistHasta)
		)
	elseif source == btnDepHistUltimoMes then
		local d, h = getDefaultDepositoHistDateRange()
		if editDepHistDesde and isElement(editDepHistDesde) then
			guiSetText(editDepHistDesde, d)
		end
		if editDepHistHasta and isElement(editDepHistHasta) then
			guiSetText(editDepHistHasta, h)
		end
		triggerServerEvent("onSolicitarDatosPanel", getLocalPlayer(), 7, nil, nil, d, h)
	elseif source == tabpanel then
		local tab = guiGetSelectedTab(tabpanel)
		if tab == tabordenes then -- 1
			code = 1
		elseif tab == tabarrestos then -- 2
			code = 2
		elseif tab == tabdepositos then -- 3
			code = 3
		elseif tab == tabdepositoHist then -- 7
			code = 7
		elseif tab == tabvehrobados then -- 4
			code = 4
		elseif tab == tabmultas then -- 5
			code = 5
		elseif tab == tablicenciasarmas then -- 6
			code = 6
		end
		if code == 3 then
			triggerServerEvent("onSolicitarDatosPanel", getLocalPlayer(), 3, guiGetText(editDepMat), guiGetText(editDepProp))
		elseif code == 7 then
			triggerServerEvent(
				"onSolicitarDatosPanel",
				getLocalPlayer(),
				7,
				nil,
				nil,
				guiGetText(editDepHistDesde),
				guiGetText(editDepHistHasta)
			)
		else
			triggerServerEvent("onSolicitarDatosPanel", getLocalPlayer(), code)
		end
		outputChatBox("Espere por favor, cargando datos...", 0, 255, 0)
	end
end
         
function aplicarDatos(code, consulta, consulta2)
	if not consulta then consulta = {} end
	guiGridListClear(gridordenes)
	guiGridListClear(gridarrestos)
	guiGridListClear(griddepositos)
	guiGridListClear(griddepositosHist)
	guiGridListClear(gridrobados)
	guiGridListClear(gridmultas)
	guiGridListClear(gridarmas)
	if code == 1 then -- Órdenes
		for k, v in ipairs(consulta) do
		    local r = guiGridListAddRow(gridordenes)
			guiGridListSetItemText(gridordenes, r, 1, tostring(v.ordenID), false, true)
			guiGridListSetItemText(gridordenes, r, 2, tostring(v.nombre), false, false)
			guiGridListSetItemText(gridordenes, r, 3, tostring(v.estado), false, false)
			if tostring(v.estado) == "Activa" then
				guiGridListSetItemColor(gridordenes, r, 3, 0, 255, 0)
			elseif tostring(v.estado) == "Urgente" then
				guiGridListSetItemColor(gridordenes, r, 3, 255, 255, 0)
			elseif tostring(v.estado) == "Suspendida" then
				guiGridListSetItemColor(gridordenes, r, 3, 255, 0, 0)
			elseif tostring(v.estado) == "Eliminada" then
				guiGridListSetItemColor(gridordenes, r, 3, 0, 0, 255)
			else
				guiGridListRemoveRow(gridordenes, r)
			end
			guiGridListSetItemText(gridordenes, r, 4, tostring(v.agente), false, false)
			guiGridListSetItemText(gridordenes, r, 5, tostring(v.razon), false, false)
			guiGridListSetItemText(gridordenes, r, 6, tostring(v.fecha), false, false)
		end
	elseif code == 2 then -- Arrestos
		for k, v in ipairs(consulta) do
		    local r = guiGridListAddRow(gridarrestos)
			guiGridListSetItemText(gridarrestos, r, 1, tostring(v.historialID), false, true)
			guiGridListSetItemText(gridarrestos, r, 2, tostring(v.nombre), false, false)
			guiGridListSetItemText(gridarrestos, r, 3, tostring(v.dni), false, true)
			guiGridListSetItemText(gridarrestos, r, 4, tostring(v.residencia), false, false)
			guiGridListSetItemText(gridarrestos, r, 5, tostring(v.profesion), false, false)
			guiGridListSetItemText(gridarrestos, r, 6, tostring(v.delitos), false, false)
			guiGridListSetItemText(gridarrestos, r, 7, tostring(v.agente), false, false)
		end
	elseif code == 3 then -- Deposito (solo en depósito; filtros opcionales)
		for k, v in ipairs(consulta) do
		    local r = guiGridListAddRow(griddepositos)
			guiGridListSetItemText(griddepositos, r, 1, tostring(v.depositoID), false, true)
			guiGridListSetItemText(griddepositos, r, 2, tostring(v.vehicleID), false, true)
			guiGridListSetItemText(griddepositos, r, 3, tostring(v.matricula or ""), false, false)
			guiGridListSetItemText(griddepositos, r, 4, tostring(v.modelo), false, false)
			guiGridListSetItemText(griddepositos, r, 5, tostring(v.color), false, false)
			guiGridListSetItemText(griddepositos, r, 6, tostring(v.propietario), false, false)
			guiGridListSetItemText(griddepositos, r, 7, tostring(v.razon), false, false)
			guiGridListSetItemText(griddepositos, r, 8, tostring(v.estado), false, false)
			if tostring(v.estado) == "En deposito" then
				guiGridListSetItemColor(griddepositos, r, 8, 255, 0, 0)
			else
				guiGridListSetItemColor(griddepositos, r, 8, 0, 255, 0)
			end
			guiGridListSetItemText(griddepositos, r, 9, tostring(v.agente), false, false)
			guiGridListSetItemText(griddepositos, r, 10, tostring(v.fecha), false, false)
		end
	elseif code == 7 then -- Histórico depósito (cepo retirado / subastado, etc.)
		for k, v in ipairs(consulta) do
			local r = guiGridListAddRow(griddepositosHist)
			guiGridListSetItemText(griddepositosHist, r, 1, tostring(v.depositoID), false, true)
			guiGridListSetItemText(griddepositosHist, r, 2, tostring(v.vehicleID), false, true)
			guiGridListSetItemText(griddepositosHist, r, 3, tostring(v.matricula or ""), false, false)
			guiGridListSetItemText(griddepositosHist, r, 4, tostring(v.modelo), false, false)
			guiGridListSetItemText(griddepositosHist, r, 5, tostring(v.color), false, false)
			guiGridListSetItemText(griddepositosHist, r, 6, tostring(v.propietario), false, false)
			guiGridListSetItemText(griddepositosHist, r, 7, tostring(v.razon), false, false)
			guiGridListSetItemText(griddepositosHist, r, 8, tostring(v.estado), false, false)
			guiGridListSetItemColor(griddepositosHist, r, 8, 0, 200, 0)
			guiGridListSetItemText(griddepositosHist, r, 9, tostring(v.agente), false, false)
			guiGridListSetItemText(griddepositosHist, r, 10, tostring(v.fecha), false, false)
		end
	elseif code == 4 then -- Vehiculos robados
		for k, v in ipairs(consulta) do
			if v then
				local r = guiGridListAddRow(gridrobados)
				guiGridListSetItemText(gridrobados, r, 1, tostring(v.roboID), false, true)
				guiGridListSetItemText(gridrobados, r, 2, tostring(v.objetoID), false, true)
				guiGridListSetItemText(gridrobados, r, 3, tostring(getVehicleNameFromModel(v.model)) , false, false)
				--guiGridListSetItemText(gridrobados, r, 4, tostring(v.fecha), false, false)
			end
		end
	elseif code == 5 then -- Multas
		for k, v in ipairs(consulta) do
		    local r = guiGridListAddRow(gridmultas)
			guiGridListSetItemText(gridmultas, r, 1, tostring(v.ind), false, true)
			guiGridListSetItemText(gridmultas, r, 2, tostring(v.agente or ""), false, false)
			guiGridListSetItemText(gridmultas, r, 3, tostring(v.characterID), false, true)
			guiGridListSetItemText(gridmultas, r, 4, tostring(v.cantidad or ""), false, false)
			guiGridListSetItemText(gridmultas, r, 5, tostring(v.razon or ""), false, false)
			guiGridListSetItemText(gridmultas, r, 6, tostring(v.fecha or ""), false, false)
		end
	elseif code == 6 then -- Licencias                   
		for k, v in ipairs(consulta) do
		    local r = guiGridListAddRow(gridarmas)
			guiGridListSetItemText(gridarmas, r, 1, tostring(v.licenciaID), false, true)
			guiGridListSetItemText(gridarmas, r, 2, tostring(consulta2 and consulta2[tonumber(v.cIDJusticia)] or ""), false, false)
			guiGridListSetItemText(gridarmas, r, 3, tostring(consulta2 and consulta2[tonumber(v.cID)] or ""), false, false)
			guiGridListSetItemText(gridarmas, r, 4, tostring(getWeaponNameFromID(tonumber(v.weapon)).." - "..tostring(v.weapon)), false, false)
			guiGridListSetItemText(gridarmas, r, 5, tostring(v.cost), false, false)
			guiGridListSetItemText(gridarmas, r, 6, tostring(v.time), false, false)
			if tonumber(v.status) == 0 then
				guiGridListSetItemText(gridarmas, r, 7, "Válida", false, false)
				guiGridListSetItemColor(gridarmas, r, 7, 0, 255, 0)
			else
				guiGridListSetItemText(gridarmas, r, 7, "Anulada ("..tostring(consulta2 and consulta2[tonumber(v.cIDJusticiaNull)] or "?")..")", false, false)
				guiGridListSetItemColor(gridarmas, r, 7, 255, 0, 0)
			end
		end
	end	
end
-- Datos del /panel: panel_mdt.lua

function nuevaOrden()
	local screenW, screenH = guiGetScreenSize()
    GUINuevaOrden = guiCreateWindow((screenW - 256) / 2, (screenH - 268) / 2, 256, 268, "Nueva orden de búsqueda", false)
    guiWindowSetSizable(GUINuevaOrden, false)

    lnm = guiCreateLabel(10, 49, 236, 16, "Nombre o Matrícula", false, GUINuevaOrden)
    guiLabelSetHorizontalAlign(lnm, "center", false)
    enm = guiCreateEdit(22, 76, 214, 23, "", false, GUINuevaOrden)
    lrazon = guiCreateLabel(10, 109, 236, 16, "Razón", false, GUINuevaOrden)
    guiLabelSetHorizontalAlign(lrazon, "center", false)
    erazon = guiCreateEdit(22, 135, 214, 23, "", false, GUINuevaOrden)
    bemitir = guiCreateButton(34, 219, 192, 35, "Emitir orden", false, GUINuevaOrden)
    bcancelar = guiCreateButton(34, 174, 192, 35, "Cancelar", false, GUINuevaOrden)    
end

function eliminarOrden()
	local screenW, screenH = guiGetScreenSize()
    GUIElimOrden = guiCreateWindow((screenW - 397) / 2, (screenH - 120) / 2, 397, 120, "Eliminar orden de búsqueda", false)
    guiWindowSetSizable(GUIElimOrden, false)
		lal2 = guiCreateLabel(16, 40, 377, 15, "ATENCIÓN: ¿Estás seguro de eliminar la orden seleccionada?\n Esta acción no se podrá deshacer.", false, GUIElimOrden)
		guiLabelSetHorizontalAlign(lal2, "center", false)
		guiLabelSetColor(lal2, 255, 0, 0)
    bconfelim = guiCreateButton(218, 75, 162, 39, "Eliminar orden", false, GUIElimOrden)
    bcancelim = guiCreateButton(26, 75, 162, 39, "Cancelar", false, GUIElimOrden)    
end

function guiComboBoxAdjustHeight ( combobox, itemcount )
    if getElementType ( combobox ) ~= "gui-combobox" or type ( itemcount ) ~= "number" then error ( "Invalid arguments @ 'guiComboBoxAdjustHeight'", 2 ) end
    local width = guiGetSize ( combobox, false )
    return guiSetSize ( combobox, width, ( itemcount * 20 ) + 20, false )
end


function modOrden()
		local screenW, screenH = guiGetScreenSize()
        GUICambiarEstado = guiCreateWindow((screenW - 256) / 2, (screenH - 268) / 2, 256, 268, "Modificar orden de búsqueda", false)
        guiWindowSetSizable(GUICambiarEstado, false)

        lnm2 = guiCreateLabel(10, 49, 236, 16, "Seleccionar estado", false, GUICambiarEstado)
        guiLabelSetHorizontalAlign(lnm2, "center", false)
        enm2 = guiCreateComboBox(22, 76, 214, 23, "", false, GUICambiarEstado)
		guiComboBoxAdjustHeight(enm2, 3)
		guiComboBoxAddItem(enm2, "Urgente")
		guiComboBoxAddItem(enm2, "Activa")
		guiComboBoxAddItem(enm2, "Suspendida")
		guiComboBoxSetSelected(enm2, 1)
        lrazon2 = guiCreateLabel(10, 109, 236, 16, "Razón", false, GUICambiarEstado)
        guiLabelSetHorizontalAlign(lrazon2, "center", false)
		local row1 = guiGridListGetSelectedItem ( gridordenes )
		local razonA = tostring(guiGridListGetItemText ( gridordenes, row1, 5 ))
        erazon2 = guiCreateEdit(22, 135, 214, 23, tostring(razonA), false, GUICambiarEstado)
        bsomod = guiCreateButton(34, 219, 192, 35, "Solicitar modificación", false, GUICambiarEstado)
        bcancmod = guiCreateButton(34, 174, 192, 35, "Cancelar", false, GUICambiarEstado)    
end

function nuevoArresto()
		local screenW, screenH = guiGetScreenSize()
        GUIHistorialArresto = guiCreateWindow((screenW - 397) / 2, (screenH - 383) / 2, 397, 383, "Nuevo historial de arrestos", false)
        guiWindowSetSizable(GUIHistorialArresto, false)

        lnom = guiCreateLabel(16, 28, 377, 15, "Nombre", false, GUIHistorialArresto)
        guiLabelSetHorizontalAlign(lnom, "center", false)
        
        ldni = guiCreateLabel(16, 83, 377, 15, "DNI", false, GUIHistorialArresto)
        guiLabelSetHorizontalAlign(ldni, "center", false)
		
        lresidencia = guiCreateLabel(16, 138, 377, 15, "Residencia", false, GUIHistorialArresto)
        guiLabelSetHorizontalAlign(lresidencia, "center", false)
		
        lprof = guiCreateLabel(16, 193, 377, 15, "Profesion", false, GUIHistorialArresto)
        guiLabelSetHorizontalAlign(lprof, "center", false)
		
        ldelit = guiCreateLabel(16, 248, 377, 15, "Delitos", false, GUIHistorialArresto)
        guiLabelSetHorizontalAlign(ldelit, "center", false)
		
		lal = guiCreateLabel(16, 350, 377, 15, "ATENCIÓN: El nombre y el DNI NO se podrá modificar.", false, GUIHistorialArresto)
		guiLabelSetHorizontalAlign(lal, "center", false)
		guiLabelSetColor(lal, 255, 0, 0)
		
		enom = guiCreateEdit(26, 53, 354, 20, "", false, GUIHistorialArresto)
        edni = guiCreateEdit(26, 108, 354, 20, "", false, GUIHistorialArresto)
        eresid = guiCreateEdit(26, 163, 354, 20, "", false, GUIHistorialArresto)
        eprof = guiCreateEdit(26, 218, 354, 20, "", false, GUIHistorialArresto)
        edelit = guiCreateEdit(26, 273, 354, 20, "", false, GUIHistorialArresto)
        benviarhistoriala = guiCreateButton(218, 308, 162, 39, "Enviar", false, GUIHistorialArresto)
        bcancelar3 = guiCreateButton(26, 308, 162, 39, "Cancelar", false, GUIHistorialArresto)    
end


function modArresto()
		local screenW, screenH = guiGetScreenSize()
        GUIModHistorialA = guiCreateWindow((screenW - 397) / 2, (screenH - 363) / 2, 397, 383, "Modificar historial de arrestos", false)
        guiWindowSetSizable(GUIModHistorialA, false)
		local row = guiGridListGetSelectedItem ( gridarrestos )

        lnom = guiCreateLabel(16, 28, 377, 15, "Nombre", false, GUIModHistorialA)
        guiLabelSetHorizontalAlign(lnom, "center", false)
        
        ldni = guiCreateLabel(16, 83, 377, 15, "DNI", false, GUIModHistorialA)
        guiLabelSetHorizontalAlign(ldni, "center", false)
		
        lresidencia = guiCreateLabel(16, 138, 377, 15, "Residencia", false, GUIModHistorialA)
        guiLabelSetHorizontalAlign(lresidencia, "center", false)
		
        lprof = guiCreateLabel(16, 193, 377, 15, "Profesion", false, GUIModHistorialA)
        guiLabelSetHorizontalAlign(lprof, "center", false)
		
        ldelit = guiCreateLabel(16, 248, 377, 15, "Delitos", false, GUIModHistorialA)
        guiLabelSetHorizontalAlign(ldelit, "center", false)
		
		lal = guiCreateLabel(16, 350, 377, 15, "ATENCIÓN: El nombre y el DNI NO se puede modificar.", false, GUIModHistorialA)
		guiLabelSetHorizontalAlign(lal, "center", false)
		guiLabelSetColor(lal, 255, 0, 0)
		
		enom = guiCreateEdit(26, 53, 354, 20, tostring(guiGridListGetItemText ( gridarrestos, row, 2 )), false, GUIModHistorialA)
		guiSetProperty( enom, "Disabled", "True" )
        edni = guiCreateEdit(26, 108, 354, 20, tostring(guiGridListGetItemText ( gridarrestos, row, 3 )), false, GUIModHistorialA)
		guiSetProperty( edni, "Disabled", "True" )
        eresid2 = guiCreateEdit(26, 163, 354, 20, tostring(guiGridListGetItemText ( gridarrestos, row, 4 )), false, GUIModHistorialA)
        eprof2 = guiCreateEdit(26, 218, 354, 20, tostring(guiGridListGetItemText ( gridarrestos, row, 5 )), false, GUIModHistorialA)
        edelit2 = guiCreateEdit(26, 273, 354, 20, tostring(guiGridListGetItemText ( gridarrestos, row, 6 )), false, GUIModHistorialA)
        benviarhistorialmod = guiCreateButton(218, 308, 162, 39, "Enviar", false, GUIModHistorialA)
        bcancelar3a = guiCreateButton(26, 308, 162, 39, "Cancelar", false, GUIModHistorialA)    
end
-- NUEVO DEPOSITO


function nuevoDeposito()
	local screenW, screenH = guiGetScreenSize()
        GUIHistorialDeposito = guiCreateWindow((screenW - 397) / 2, (screenH - 363) / 2, 397, 383, "Nuevo historial del depósito", false)
        guiWindowSetSizable(GUIHistorialDeposito, false)

		lid = guiCreateLabel(16, 28, 377, 15, "ID del vehículo", false, GUIHistorialDeposito)
        guiLabelSetHorizontalAlign(lid, "center", false)
		
		lmodelo = guiCreateLabel(16, 83, 377, 15, "Modelo", false, GUIHistorialDeposito)
        guiLabelSetHorizontalAlign(lmodelo, "center", false)
		
		lcolor = guiCreateLabel(16, 138, 377, 15, "Color", false, GUIHistorialDeposito)
        guiLabelSetHorizontalAlign(lcolor, "center", false)
		
		lpropietario = guiCreateLabel(16, 193, 377, 15, "Propietario", false, GUIHistorialDeposito)
        guiLabelSetHorizontalAlign(lpropietario, "center", false)
		
        lrazon = guiCreateLabel(16, 248, 377, 15, "Razón", false, GUIHistorialDeposito)
        guiLabelSetHorizontalAlign(lrazon, "center", false)  
		
        	
		eidveh = guiCreateEdit(26, 53, 354, 20, "", false, GUIHistorialDeposito)
		emodelo = guiCreateEdit(26, 108, 354, 20, "", false, GUIHistorialDeposito)
		ecolor = guiCreateEdit(26, 163, 354, 20, "", false, GUIHistorialDeposito)
		eprop = guiCreateEdit(26, 218, 354, 20, "", false, GUIHistorialDeposito)
		erazonA = guiCreateEdit(26, 273, 354, 20, "", false, GUIHistorialDeposito)
		
        benviarhistorial = guiCreateButton(218, 308, 162, 39, "Enviar", false, GUIHistorialDeposito)
        bcancelar4a = guiCreateButton(26, 308, 162, 39, "Cancelar", false, GUIHistorialDeposito)  

		infol = guiCreateLabel(16, 350, 377, 15, "ATENCIÓN: Los historiales de depósito NO se pueden modificar.", false, GUIHistorialDeposito)
		guiLabelSetHorizontalAlign(infol, "center", false)
		guiLabelSetColor(infol, 255, 0, 0)
end

function confirmElimDepOrfano()
	local rows = getDepositosSelectedRowIndices()
	if #rows == 0 then
		outputChatBox("Selecciona una o varias filas del depósito (Ctrl + clic).", 255, 0, 0)
		return
	end
	local screenW, screenH = guiGetScreenSize()
	GUIElimDepOrfano = guiCreateWindow((screenW - 440) / 2, (screenH - 150) / 2, 440, 150, "Eliminar registro (vehículo inexistente)", false)
	guiWindowSetSizable(GUIElimDepOrfano, false)
	local n = #rows
	local lal = guiCreateLabel(16, 24, 408, 48, "Seleccionadas: " .. tostring(n) .. " fila(s). Solo si el ID ya no existe en la BD.\nSe borrarán filas del depósito y multas vinculadas a esos depósito/ID.", false, GUIElimDepOrfano)
	guiLabelSetHorizontalAlign(lal, "center", false)
	guiLabelSetColor(lal, 255, 128, 0)
	bconfelimdep = guiCreateButton(240, 100, 180, 36, "Confirmar", false, GUIElimDepOrfano)
	bcancelelimdep = guiCreateButton(20, 100, 180, 36, "Cancelar", false, GUIElimDepOrfano)
end

function retirarVehiculo()
	local screenW, screenH = guiGetScreenSize()
    GUIRetVeh = guiCreateWindow((screenW - 397) / 2, (screenH - 120) / 2, 397, 120, "Retirar vehículo del depósito", false)
    guiWindowSetSizable(GUIRetVeh, false)
	lal2 = guiCreateLabel(16, 40, 377, 15, "ATENCIÓN: ¿Estás seguro de retirar el vehículo seleccionado?\n Esta acción no se podrá deshacer.", false, GUIRetVeh)
	guiLabelSetHorizontalAlign(lal2, "center", false)
	guiLabelSetColor(lal2, 255, 0, 0)
    bconfret = guiCreateButton(218, 75, 162, 39, "Retirar vehículo", false, GUIRetVeh)
    bcancret = guiCreateButton(26, 75, 162, 39, "Cancelar", false, GUIRetVeh)    
end


function hacerFuego(x, y, z) 
    createFire(x, y, z, 25)
end
addEvent("onCreateFireDCRP", true)
addEventHandler("onCreateFireDCRP", getRootElement(), hacerFuego)




----------edaw
local sx, sy = guiGetScreenSize()
local font = dxCreateFont("medium.ttf", 10, false, "proof")

function dxDrawEditBox(text, x, y, w, h, password, maxCharacter, element)
	local getText = getElementData(element, "text") or setElementData(element, "text", "")
	local state = getElementData(element, "state") or setElementData(element, "state", false)
	local character = getElementData(element, "maximum") or setElementData(element, "maximum", 29)

	if (#getElementData(element, "text") == 0) then
		dxDrawText(text, x - 15, y, x + w - 10, y + h, tocolor(255, 255, 255, 255), 1, 'default-bold', "center", "center", true, false, false)
	end
	
	if (dxGetTextWidth(password and string.gsub(getElementData(element, "text"), ".", "•") or getElementData(element, "text"), 1, 'default-bold') <= w - 10) then
		dxDrawText(password and string.gsub(getElementData(element, "text"), ".", "•") or getElementData(element, "text"), x + 5, y, x + w - 10, y + h, tocolor(255, 255, 255, 255), 1, 'default-bold', "left", "center", true, false, false)
	else
		dxDrawText(password and string.gsub(getElementData(element, "text"), ".", "•") or getElementData(element, "text"), x + 5, y, x + w - 10, y + h, tocolor(255, 255, 255, 255), 1, 'default-bold', "right", "center", true, false, false)
	end
	
	if (getElementData(element, "state") == true) then
		if (dxGetTextWidth(password and string.gsub(getElementData(element, "text"), ".", "•") or getElementData(element, "text"), 1, 'default-bold') <= w - 10) then
			dxDrawLine(x + 5 + dxGetTextWidth(password and string.gsub(getElementData(element, "text"), ".", "•") or getElementData(element, "text"), 1, 'default-bold'), y + 5, x + 5 + dxGetTextWidth(password and string.gsub(getElementData(element, "text"), ".", "•") or getElementData(element, "text"), 1, 'default-bold'), y + h - 5, tocolor(255, 255, 255, math.abs(math.sin(getTickCount() / 255) * 255)), 1, false)
		else
			dxDrawLine(x + w - 10, y + 5, x + w - 10, y + h - 5, tocolor(255, 255, 255, math.abs(math.sin(getTickCount() / 255) * 255)), 1, false)
		end
	end
	
	if (cursorPosition(x, y, w, h)) then
		setElementData(element, "mouseState", "hovered")
	else
		setElementData(element, "mouseState", "normal")
	end
end

function dxClickElement(button, state, cx, cy)
	if (button == "left") and (state == "down") then
		local buttonId = false
		for id, element in ipairs(getElementsByType("dxButton")) do
			if (getElementData(element, "mouseState") == "hovered") then
				buttonId = id
			end
		end
		if (buttonId) then
			if (isElement(getElementsByType("dxButton")[buttonId])) then
				setElementData(getElementsByType("dxButton")[buttonId], "mouseState", "clicked")
				triggerEvent("onClickButton", getElementsByType("dxButton")[buttonId])
			end
		end
	end
	if (button == "left") and (state == "down") then
		local editBoxId = false
		for id, element in ipairs(getElementsByType("holamundo")) do
			if (getElementData(element, "mouseState") == "hovered") then
				editBoxId = id
			elseif (getElementData(element, "mouseState") == "normal") then
				if (getElementData(element, "state") == true) then
					guiSetInputMode("allow_binds")
					setElementData(element, "state", false)
				end
			end
		end
		if (editBoxId) then
			if (isElement(getElementsByType("holamundo")[editBoxId])) then
				if (getElementData(getElementsByType("holamundo")[editBoxId], "state") == false) then
					guiSetInputMode("no_binds")
					setElementData(getElementsByType("holamundo")[editBoxId], "state", true)
				end
			end
		end
	end
	if (button == "left") and (state == "down") then
		local checkBoxId = false
		for id, element in ipairs(getElementsByType("dxCheckBox")) do
			if (getElementData(element, "mouseState") == "hovered") then
				checkBoxId = id
			end
		end
		if (checkBoxId) then
			if (isElement(getElementsByType("dxCheckBox")[checkBoxId])) then
				if (getElementData(getElementsByType("dxCheckBox")[checkBoxId], "state") == true) then
					setElementData(getElementsByType("dxCheckBox")[checkBoxId], "state", false)
				else
					setElementData(getElementsByType("dxCheckBox")[checkBoxId], "state", true)
				end
			end
		end
	end
	if (button == "left") then
		for _, element in ipairs(getElementsByType("dxGridList")) do
			if (getElementData(element, "mouseState") == "hovered") then
				local barCount = getElementData(element, "barCount")
				local barList = getElementData(element, "barList")
				if (#barList > barCount) then
					local x = getElementData(element, "x")
					local y = getElementData(element, "y")
					local w = getElementData(element, "w")
					local h = getElementData(element, "h")
					local scrollOffset = getElementData(element, "scrollOffset")
					local scrollY = getElementData(element, "scrollY")
					local scrollSpace = #barList > barCount and 11 or 0
					local size = barCount / #barList
					local scrollList = scrollOffset / #barList
					if (state == "down") then
						if (cx >= x + w - scrollSpace) and (cx <= x + w - scrollSpace + 3) and (cy >= y + scrollList * h) and (cy <= y + scrollList * h + size * h) then
							setElementData(element, "scrollAlpha", 255)
							setElementData(element, "scrollAttached", true)
							local mouseOffset = y + scrollY * (1 - size) * h
							setElementData(element, "scrollAttachedOffset", cy - mouseOffset)
						end
					end
				end
				if (state == "up") and not (getElementData(element, "scrollAttached")) then
					setElementData(element, "selected", {getElementData(element, "barAttached")[1], getElementData(element, "barAttached")[2] or ""})
					triggerEvent("loginClick", element)
				end
			end
			if (state == "up") then
				setElementData(element, "scrollAttached", false)
				setElementData(element, "scrollAlpha", 150)
			end
		end
	end
end
addEventHandler("onClientClick", getRootElement(), dxClickElement)

function dxCharacterElement(button)
	if (isChatBoxInputActive()) or (isConsoleActive()) or (isMainMenuActive()) then
		return
	end
	for _, element in ipairs(getElementsByType("holamundo")) do
		if (getElementData(element, "state") == true) then
			if (#getElementData(element, "text") < getElementData(element, "maximum")) then
				setElementData(element, "text", getElementData(element, "text")..button)
			end
		end
	end
end
addEventHandler("onClientCharacter", getRootElement(), dxCharacterElement)

function dxKeyElement(button, press)
	if (isChatBoxInputActive()) or (isConsoleActive()) or (isMainMenuActive()) then
		return
	end
	if (press) and (button == "backspace") then
		for _, element in ipairs(getElementsByType("holamundo")) do
			if (getElementData(element, "state") == true) then
				if (#getElementData(element, "text") > 0) then
					setElementData(element, "text", string.sub(getElementData(element, "text"), 1, #getElementData(element, "text") - 1))
				end
			end
		end
	end
end
addEventHandler("onClientKey", getRootElement(), dxKeyElement)

function cursorPosition(x, y, width, height)
    if(not isCursorShowing()) then
        return false
    end
    local sx, sy = guiGetScreenSize()
    local cx, cy = getCursorPosition()
    local cx, cy =(cx*sx),(cy*sy)
    if(cx >= x and cx <= x + width) and(cy >= y and cy <= y + height) then
        return true
    else
        return false
    end
end

local screenX, screenY = guiGetScreenSize()
local x, y = screenX / 1600, screenY / 900

local panelW, panelH = x * 895, y * 636

local testeo = createElement("holamundo")
local testeo2 = createElement("holamundo")
local testeo3 = createElement("holamundo")

local baseDeDatos = createElement("holamundo")

local jailear = createElement("holamundo")
local jailear2 = createElement("holamundo")
local jailear3 = createElement("holamundo")
local awoawsas = dxCreateFont("font/Roboto_R.ttf", x*7)
local cPage = "select"



function isCursorOverText(posX, posY, sizeX, sizeY)
	if ( not isCursorShowing( ) ) then
		return false
	end
	local cX, cY = getCursorPosition()
	local screenWidth, screenHeight = guiGetScreenSize()
	local cX, cY = (cX*screenWidth), (cY*screenHeight)

	return ( (cX >= posX and cX <= posX+(sizeX - posX)) and (cY >= posY and cY <= posY+(sizeY - posY)) )
end

function isMouseInPosition ( x, y, width, height )
	if ( not isCursorShowing( ) ) then
		return false
	end
	local sx, sy = guiGetScreenSize ( )
	local cx, cy = getCursorPosition ( )
	local cx, cy = ( cx * sx ), ( cy * sy )
	
	return ( ( cx >= x and cx <= x + width ) and ( cy >= y and cy <= y + height ) )
end



-- utiles
function dxDrawBorderedText (outline, text, left, top, right, bottom, color, color1, scale, font, alignX, alignY, clip, wordBreak, postGUI, colorCoded, subPixelPositioning, fRotation, fRotationCenterX, fRotationCenterY)
    for oX = (outline * -1), outline do
        for oY = (outline * -1), outline do
            dxDrawText (text, left + oX, top + oY, right + oX, bottom + oY, color1, scale, font, alignX, alignY, clip, wordBreak, postGUI, colorCoded, subPixelPositioning, fRotation, fRotationCenterX, fRotationCenterY)
        end
    end
    dxDrawText (text, left, top, right, bottom, color, scale, font, alignX, alignY, clip, wordBreak, postGUI, colorCoded, subPixelPositioning, fRotation, fRotationCenterX, fRotationCenterY)
end

function dxDrawRoundedRectangle(x, y, rx, ry, color, radius)
    rx = rx - radius * 2
    ry = ry - radius * 2
    x = x + radius
    y = y + radius

    if (rx >= 0) and (ry >= 0) then
        dxDrawRectangle(x, y, rx, ry, color)
        dxDrawRectangle(x, y - radius, rx, radius, color)
        dxDrawRectangle(x, y + ry, rx, radius, color)
        dxDrawRectangle(x - radius, y, radius, ry, color)
        dxDrawRectangle(x + rx, y, radius, ry, color)

        dxDrawCircle(x, y, radius, 180, 270, color, color, 7)
        dxDrawCircle(x + rx, y, radius, 270, 360, color, color, 7)
        dxDrawCircle(x + rx, y + ry, radius, 0, 90, color, color, 7)
        dxDrawCircle(x, y + ry, radius, 90, 180, color, color, 7)
    end
end

local fps = 0
local nextTick = 0
function getCurrentFPS() -- Setup the useful function
    return math.floor(fps)
end

local function updateFPS(msSinceLastFrame)
    -- FPS are the frames per second, so count the frames rendered per milisecond using frame delta time and then convert that to frames per second.
    local now = getTickCount()
    if (now >= nextTick) then
        fps = (1 / msSinceLastFrame) * 1000
        nextTick = now + 1000
    end
end
-- Se attach/detach con la tableta (no gastar PreRender idle).
local panelRenderAttached = false
local function ensurePanelRender(want)
	want = want and true or false
	if want == panelRenderAttached then
		return
	end
	if want then
		addEventHandler("onClientPreRender", root, updateFPS)
		addEventHandler("onClientRender", root, onPanelHubRender)
		panelRenderAttached = true
	else
		removeEventHandler("onClientPreRender", root, updateFPS)
		removeEventHandler("onClientRender", root, onPanelHubRender)
		panelRenderAttached = false
	end
end

function DxDrawBorderedRectangle( x, y, width, height, color1, color2, _width, postGUI )
    local _width = _width or 1
    dxDrawRectangle ( x+1, y+1, width-1, height-1, color1, postGUI )
    dxDrawLine ( x, y, x+width, y, color2, _width, postGUI ) -- Top
    dxDrawLine ( x, y, x, y+height, color2, _width, postGUI ) -- Left
    dxDrawLine ( x, y+height, x+width, y+height, color2, _width, postGUI ) -- Bottom
    dxDrawLine ( x+width, y, x+width, y+height, color2, _width, postGUI ) -- Right
end

local multas = {}  -- Tabla para almacenar las multas
local historiales = {}  -- Tabla para almacenar los historiales

-- Manejar el evento del servidor que envía las multas y los historiales
addEvent("recibirMultasYHistoriales", true)
addEventHandler("recibirMultasYHistoriales", root, function(multasRecibidas, historialesRecibidos)
    multas = multasRecibidas  -- Almacenar las multas recibidas en la tabla
    historiales = historialesRecibidos  -- Almacenar los historiales recibidos en la tabla
end)

local amount = 0
local maxVeh = 8
local statics = false


----lista multas

local listaParaTrabajar = {
	{'Artículo 20: maltrato de perros', 1900},
	{'Artículo 21: robo a mano armada', 2500},
	{'Artículo 22: asesinato en primer grado', 5000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Artículo 23: tráfico de drogas', 3000},
	{'Juan Agogo es la monda', 5000},
	{'Artículo 22: asesinato en primer grado', 5000},
	{'Artículo 22: asesinato en primer grado', 5000},
	{'Artículo 22: asesinato en primer grado', 5000},
	{'Artículo 22: asesinato en primer grado', 5000},
	{'Juan Agogo es la monda', 5000},
	{'Artículo 22: asesinato en primer grado', 5000},
	{'Artículo 22: asesinato en primer grado', 5000},
	{'Artículo 22: asesinato en primer grado', 5000},
	{'Artículo 22: asesinato en primer grado', 5000},
	{'Artículo 22: asesinato en primer grado', 5000},
	{'Artículo 22: asesinato en primer grado', 5000},
	{'Artículo 22: asesinato en primer grado', 5000},
	{'Juan Agogo es la monda', 5000},
	{'Artículo 22: asesinato en primer grado', 5000},
	{'Artículo 22: asesinato en primer grado', 5000},
	{'Artículo 22: asesinato en primer grado', 5000},
	{'Juan Agogo es la monda', 5000},
	{'Artículo 22: asesinato en primer grado', 5000},
	{'Artículo 22: asesinato en primer grado', 5000},
	{'Artículo 22: asesinato en primer grado', 5000},
	{'Artículo 22: asesinato en primer grado', 5000},
	{'Artículo 22: asesinato en primer grado', 5000}
	-- Añadir más artículos aquí
}


local listaParaTrabajar22 = {
	{'- Art 2.1: maltrato de perrosXD', 1},
	{'- Art 2.2: robo a mano armadaXD', 2},
	{'- Art 2.3: asesinato en primer gradoXD', 3},
	{'- Art 2.3: asesinato en primer gradoXD', 3},
	{'- Art 2.3: asesinato en primer gradoXD', 3},
	{'- Art 2.3: asesinato en primer gradoXD', 3},
	{'- Art 2.2: robo a mano armadaXD', 2},
	{'- Art 2.2: robo a mano armadaXD', 2},
	{'- Art 2.3: asesinato en primer gradoXD', 3},
	{'- Art 2.2: robo a mano armadaXD', 2},
   {'- Art 2.2: robo a mano armadaXD', 2},
	{'- Art 2.2: robo a mano armadaXD', 2},
	{'- Art 2.3: asesinato en primer gradoXD', 3},
	{'- Art 2.4: tráfico de drogasXD', 7}
	-- Añadir más artículos aquí
}


local panelHub = false

local cPage = "selectras"


local amount = 0
local maxVeh = 10


function onPanelHubRender()
		if not panelHub then
			ensurePanelRender(false)
        	return
        end


		if cPage == "selectras" then	
			-- Tamaño del panel principal
			local panelX = (screenX - panelW) / 2
			local panelY = (screenY - panelH) / 2
			-- Paneles principales
			dxDrawRoundedRectangle(panelX, panelY, panelW, panelH, tocolor(20, 20, 20, 200), 12) -- Fondo principal
			dxDrawRoundedRectangle(panelX + panelW + x*10, panelY, x*130, panelH, tocolor(20, 20, 20, 200), 12) -- Columna lateral

			-- Título y línea verde
			dxDrawText("TABLETA POLICIAL - Colombia Reals", panelX + x*49, panelY + y*68, panelX + x*367, panelY + y*189, tocolor(255, 255, 255, 255), 2.00, "default-bold", "left", "top", false, false, false, false, false)
			dxDrawRectangle(panelX + x*49, panelY + y*107, x*117, y*11, tocolor(0, 255, 0, 200), false)

			-- Texto de sección
			dxDrawText("Acceso rápido:", panelX + x*49, panelY + y*194, panelX + x*210, panelY + y*236, tocolor(255, 255, 255, 200), 1.30, "default-bold", "left", "top", false, false, false, false, false)

			-- Botones
			dxDrawRectangle(panelX + x*49, panelY + y*246, x*359, y*57, tocolor(20, 20, 20, 255), false)
			dxDrawText("BASE DE DATOS", panelX + x*83, panelY + y*264, panelX + x*336, panelY + y*303, tocolor(255, 255, 255, 255), 1.30, "default-bold", "left", "top", false, false, false, false, false)

			dxDrawRectangle(panelX + x*49, panelY + y*317, x*359, y*57, tocolor(20, 20, 20, 255), false)
			dxDrawText("EFECTUAR MULTA", panelX + x*83, panelY + y*335, panelX + x*336, panelY + y*374, tocolor(255, 255, 255, 255), 1.30, "default-bold", "left", "top", false, false, false, false, false)

			dxDrawRectangle(panelX + x*49, panelY + y*391, x*359, y*57, tocolor(20, 20, 20, 255), false)
			dxDrawText("ARRESTAR JUGADOR", panelX + x*85, panelY + y*409, panelX + x*338, panelY + y*448, tocolor(255, 255, 255, 255), 1.30, "default-bold", "left", "top", false, false, false, false, false)

			dxDrawRectangle(panelX + x*49, panelY + y*473, x*359, y*57, tocolor(20, 20, 20, 255), false)
			dxDrawText("CERRAR PANEL", panelX + x*83, panelY + y*491, panelX + x*336, panelY + y*530, tocolor(255, 255, 255, 255), 1.30, "default-bold", "left", "top", false, false, false, false, false)

			-- Iconos (columna derecha)
			dxDrawImage(panelX + panelW + x*29, panelY + y*43, x*85, y*75, "iconpd.png", 0, 0, 0, tocolor(255, 255, 255, 255), false)
			dxDrawImage(panelX + panelW + x*29, panelY + y*172, x*82, y*69, "overview.png", 0, 0, 0, tocolor(17, 158, 17, 255), false)
			dxDrawImage(panelX + panelW + x*29, panelY + y*292, x*82, y*69, "police.png", 0, 0, 0, tocolor(17, 158, 17, 255), false)
			dxDrawImage(panelX + panelW + x*29, panelY + y*407, x*82, y*69, "multas.png", 0, 0, 0, tocolor(17, 158, 17, 255), false)
			dxDrawImage(panelX + panelW + x*29, panelY + y*512, x*82, y*69, "jailear.png", 0, 0, 0, tocolor(17, 158, 17, 255), false)

			

			if isMouseInPosition(panelX + x*49, panelY + y*246, x*359, y*57) and not holabebac and getKeyState("mouse1") then
				cPage = "basedeDatos"
			end
			
			if isMouseInPosition(panelX + panelW + x*29, panelY + y*292, x*82, y*69) and not holabebac and getKeyState "mouse1" then
				cPage = "basedeDatos"
			
			end


			if isMouseInPosition(panelX + x*49, panelY + y*317, x*359, y*57) and not holabebac and getKeyState "mouse1" then
				cPage = "efectuarMultarxxxx"
			
			end

			if isMouseInPosition(panelX + panelW + x*29, panelY + y*407, x*82, y*69) and not holabebac and getKeyState "mouse1" then
				cPage = "efectuarMultarxxxx"
			
			end

			if isMouseInPosition(panelX + x*49, panelY + y*391, x*359, y*57) and not holabebac and getKeyState "mouse1" then
				cPage = "arrestarPlayer"
			
			end

            ---            dxDrawRectangle(x*442, y*680, x*359, y*57, tocolor(0, 0, 0, 200), false)
			if isMouseInPosition(panelX + panelW + x*29, panelY + y*512, x*82, y*69) and not holabebac and getKeyState "mouse1" then
				cPage = "arrestarPlayer"
			
			end

			if isMouseInPosition(panelX + x*49, panelY + y*473, x*359, y*57) and not holabebac and getKeyState "mouse1" then
				panelHub = false
				ensurePanelRender(false)
			end

		elseif cPage == "basedeDatos" then


		-- Calcular la posición centrada del panel
		local panelX = (screenX - panelW) / 2
		local panelY = (screenY - panelH) / 2

		-- Fondo principal
		dxDrawRoundedRectangle(panelX, panelY, x*895, y*636, tocolor(20, 20, 20, 200), 12)
		dxDrawRoundedRectangle(panelX + x*895, panelY, x*130, y*636, tocolor(24, 24, 24, 230), 12)

		-- Título
		dxDrawText("CONTROL DE DATOS", x*300, y*175, panelX + x*760, panelY + y*396, tocolor(255, 255, 255, 255), 2.50, "default-bold", "left", "top", false, false, false, false, false)
		dxDrawRectangle(x*300, y*220, x*117, y*6, tocolor(0, 255, 0, 200), false)

		-- Campo de búsqueda
		dxDrawRoundedRectangle(x*300, y*350, x*150, y*40, tocolor(45, 46, 43, 200), 6)
		dxDrawText("Buscar Datos:", x*300, panelY + y*170, panelX + x*603, panelY + y*406, tocolor(200, 200, 200, 255), 1.30, "default-bold", "left", "top")
		dxDrawEditBox("Digite Un ID", panelX + x*10, panelY + y*220, x*182, y*33, false, 15, baseDeDatos)

		-- Botón de lupa
		dxDrawRoundedRectangle(x*460, y*350, x*50, y*40, tocolor(40, 40, 40, 200), 12)
		dxDrawImage(x*463, y*350, x*34, y*34, "lupaIcon.png", 0, 0, 0, tocolor(0, 255, 0, 255), false)

		-- Resultados de búsqueda
		dxDrawText("Datos Encontrados:",x*300, y*480, panelX + x*597, panelY + y*638, tocolor(255, 255, 255, 230), 1.30, "default-bold", "left", "top")
		dxDrawRoundedRectangle(x*300, y*530, x*282, y*166, tocolor(45, 46, 43, 220), 6)
		dxDrawRectangle(x*300, y*510, x*61, y*6, tocolor(0, 255, 0, 200), false)

		-- Info básica
		dxDrawText("Nombre:", x*320, y*570, panelX + x*601, panelY + y*704, tocolor(255, 255, 255, 255), 1.30, "default-bold", "left", "top")
		dxDrawText("Empleo:", x*320,y*610, panelX + x*601, panelY + y*763, tocolor(255, 255, 255, 255), 1.30, "default-bold", "left", "top")

		-- Registro de multas
		dxDrawRoundedRectangle(x*770, y*171, x*282, y*259, tocolor(45, 46, 43, 255), 6)
		dxDrawText("Ficha Criminal", x*830, y*180, panelX + x*1089, panelY + y*333, tocolor(255, 255, 255, 230), 1.30, "default-bold", "left", "top")

		dxDrawRoundedRectangle(x*770, y*480, x*282, y*259, tocolor(45, 46, 43, 255), 6)
		-- Historial de arrestos
		--dxDrawRectangle(panelX + x*864, panelY + y*562, x*282, y*178, tocolor(25, 25, 25, 200), false)
		dxDrawText("Arrestos", x*845, y*500, panelX + x*1089, panelY + y*614, tocolor(255, 255, 255, 230), 1.30, "default-bold", "left", "top")


		dxDrawImage(panelX + panelW + x*29, panelY + y*43, x*85, y*75, "iconpd.png", 0, 0, 0, tocolor(255, 255, 255, 255), false)
		dxDrawImage(panelX + panelW + x*29, panelY + y*172, x*82, y*69, "overview.png", 0, 0, 0, tocolor(17, 158, 17, 255), false)
		dxDrawImage(panelX + panelW + x*29, panelY + y*292, x*82, y*69, "police.png", 0, 0, 0, tocolor(17, 158, 17, 255), false)
		dxDrawImage(panelX + panelW + x*29, panelY + y*407, x*82, y*69, "multas.png", 0, 0, 0, tocolor(17, 158, 17, 255), false)
		dxDrawImage(panelX + panelW + x*29, panelY + y*512, x*82, y*69, "jailear.png", 0, 0, 0, tocolor(17, 158, 17, 255), false)






		if isMouseInPosition(panelX + panelW + x*29, panelY + y*407, x*82, y*69) and not holabebac and getKeyState "mouse1" then
			cPage = "efectuarMultarxxxx"
		
		end

		---            dxDrawRectangle(x*442, y*680, x*359, y*57, tocolor(0, 0, 0, 200), false)
		if isMouseInPosition(panelX + panelW + x*29, panelY + y*512, x*82, y*69) and not holabebac and getKeyState "mouse1" then
			cPage = "arrestarPlayer"
		
		end

		if isMouseInPosition(panelX + x*49, panelY + y*473, x*359, y*57) and not holabebac and getKeyState "mouse1" then
			panelHub = false
			ensurePanelRender(false)
		end

			if isMouseInPosition(x*300, y*350, x*150, y*40) then
				if not baretaBB and getKeyState("mouse1") then
					-- Obtén el texto ingresado en la EditBox (esto debería ser el ID del jugador)
					local sapita = getElementData(baseDeDatos, "text")


					--outputChatBox('enepss')
	
					-- Verifica si sapita tiene un valor válido
					if sapita and sapita ~= "" then
						-- Envía el ID al servidor para obtener las multas y historiales del jugador
						triggerServerEvent("consultarHistorialesJugador", localPlayer, sapita)
					else
						outputChatBox("El ID del jugador no es válido o está vacío.", localPlayer, 255, 0, 0)
					end
				end
			end
----------------------------------------------------- multas

    local xs, ys = 840, 180  -- Posición inicial de la lista
    local ancho, alto = 600, 300  -- Tamaño del área de visualización
    local tablaVacia = {}
    local rowHeight = 30
    local offsetY = 50
    local maxMultas = math.min(desplazamiento + maxElementosVisibles, #multas)

    for i = desplazamiento + 1, maxMultas do
        local multa = multas[i]
        local key = i - desplazamiento - 1

        if multa ~= nil then
            local currentOffsetY = offsetY + (key * rowHeight * 2)

            dxDrawText("N° Multa: " .. multa.ind, x * xs + 10, y * ys + currentOffsetY, x * xs + ancho - 10, y * ys + currentOffsetY + rowHeight, tocolor(255, 255, 255, 255), 1, "default-bold", "left", "top", false, false, false, false, false)
            dxDrawText("ARTICULO: " .. multa.razon, x * xs + 10, y * ys + currentOffsetY + rowHeight / 2, x * xs + ancho - 10, y * ys + currentOffsetY + rowHeight, tocolor(255, 255, 255, 255), 1, "default-bold", "left", "top", false, false, false, false, false)
        end
    end


            local totalMultas = 0
            for _, multa in ipairs(multas) do
                totalMultas = totalMultas + (multa.cantidad - multa.pagado)
            end


			local totalLabelHeight = rowHeight
			local totalValueHeight = rowHeight
			local totalLabelY = y + offsetY
			local totalValueY = totalLabelY + totalLabelHeight

			--dxDrawImage(x*961, y*463, x*20, y*20, "Money.png", 0, 0, 0, tocolor(0, 255, 0, 255), false)
			dxDrawText(totalMultas, x*888, y*388, x*1042, y*516, tocolor(255, 255, 255, 255), 1.20, "default-bold", "left", "top", false, false, false, false, false)
			offsetY = totalValueY + totalValueHeight  -- Espacio para el siguiente elemento
			local historialRowHeight = 30  -- Altura de cada fila
			local historialX = 900
			local historialY = 550
			local historialAncho = 602
			local historialOffsetY = 50
			

			local maxHistorial = math.min(desplazamiento + maxElementosVisibles, #historiales)
			
			for i = desplazamiento + 1, maxHistorial do
				local historial = historiales[i]
				local key = i - desplazamiento - 1
			
				if historial ~= nil then
					local posY = historialY + historialOffsetY + (key * historialRowHeight)
			
						-- Truncar el texto si es necesario
					local textoMostrado = truncateText(historial.delitos, 31)
			
						-- Dibuja los textos
					dxDrawText(historial.nombre,  x*440, y*700, x * 611, y * 787, tocolor(255, 255, 255, 255), 1, "default", "left", "top", false, false, false, false, false)
					dxDrawText(textoMostrado, x * historialX + 10,y* posY, x * historialX + historialAncho - 10,y* posY + historialRowHeight / 2, tocolor(255, 255, 255, 255), 1, "default-bold", "left", "top", false, false, false, false, false)
					dxDrawText("FECHA : " .. historial.fecha, x * historialX + 10,y* posY + historialRowHeight / 2, x * historialX + historialAncho - 10,y* posY + historialRowHeight, tocolor(255, 255, 255, 255), 1, "default-bold", "left", "top", false, false, false, false, false)
					dxDrawText(historial.profesion, x * 450, y * 745, x * 611, y * 787, tocolor(255, 255, 255, 255), 1.0, "default", "left", "top", false, false, false, false, false)
				end
			end

			function truncateText(text, maxLength)
				if #text > maxLength then
					return text:sub(1, maxLength + 5) .. "..."
				end
				return text
			end

			





		elseif cPage == "efectuarMultarxxxx" then

            dxDrawRoundedRectangle(x*393, y*207, x*895, y*636, tocolor(20, 20, 20, 200), 12)
            dxDrawRoundedRectangle(x*1160, y*207, x*130, y*636, tocolor(20, 20, 20, 200), 12)
			dxDrawText("EFECTUAR MULTA", x*442, y*275, x*760, y*396, tocolor(255, 255, 255, 255), 2.00, "default-bold", "left", "top", false, false, false, false, false)
			dxDrawRectangle(x*442, y*314, x*117, y*11, tocolor(0, 255, 0, 200), false)
			dxDrawEditBox("Digite Un ID",x*436, y*409, x*182, y*33, false, 15, testeo)--568, 541, 42, 22
			dxDrawText("Encontar un civil:", x*442, y*364, x*603, y*406, tocolor(255, 255, 255, 200), 1.30, "default-bold", "left", "top", false, false, false, false, false)

			dxDrawRoundedRectangle(x*637, y*404, x*50, y*40, tocolor(20, 20, 20, 200), 12)
			dxDrawImage(x*644, y*406, x*34, y*34, "lupaIcon.png", 0, 0, 0, tocolor(0, 255, 0, 255), false)


			local razonDibujadoTest = razon44

			local tiempoDibujado = priceTysona




			dxDrawText("Detalles De La Multa:", x*436, y*573, x*597, y*615, tocolor(255, 255, 255, 200), 1.30, "default-bold", "left", "top", false, false, false, false, false)
			dxDrawRectangle(x*436, y*615, x*311, y*181, tocolor(20, 20, 20, 200), false)
			dxDrawText("Articulo:", x*450, y*645, x*603, y*676, tocolor(255, 255, 255, 200), 1.30, "default-bold", "left", "top", false, false, false, false, false)
			--dxDrawText("Tiempo:", x*442, y*686, x*603, y*728, tocolor(255, 255, 255, 200), 1.30, "default-bold", "left", "top", false, false, false, false, false)
			dxDrawText("Valor total a pagar:", x*450, y*715, x*603, y*780, tocolor(255, 255, 255, 200), 1.30, "default-bold", "left", "top", false, false, false, false, false)
			dxDrawText(razonDibujadoTest or 'No has seleccionado ningun articulo.', x*470, y*680, x*613, y*676, tocolor(255, 255, 255, 255), 1.00, "default", "left", "top", false, false, false, false, false)
			--dxDrawText(tiempoDibujado or 'No has seleccionado ningun articulo.', x*512, y*706, x*613, y*728, tocolor(255, 255, 255, 255), 1.00, "default", "left", "top", false, false, false, false, false)
			dxDrawText( tiempoDibujado or 'No has seleccionado ningun articulo.', x*470, y*750, x*613, y*780, tocolor(255, 255, 255, 255), 1.00, "default", "left", "top", false, false, false, false, false)
			dxDrawRoundedRectangle(x*868, y*275, x*276, y*59, tocolor(20, 20, 20, 200), 12)
			dxDrawText("Listado De Multas", x*940, y*295, x*1098, y*334, tocolor(255, 255, 255, 255), 1.30, "default-bold", "left", "top", false, false, false, false, false)
			dxDrawRoundedRectangle(x*868, y*373, x*276, y*423, tocolor(20, 20, 20, 200), 12)


			dxDrawImage(panelX + panelW + x*29, panelY + y*43, x*85, y*75, "iconpd.png", 0, 0, 0, tocolor(255, 255, 255, 255), false)
			dxDrawImage(panelX + panelW + x*29, panelY + y*172, x*82, y*69, "overview.png", 0, 0, 0, tocolor(17, 158, 17, 255), false)
			dxDrawImage(panelX + panelW + x*29, panelY + y*292, x*82, y*69, "police.png", 0, 0, 0, tocolor(17, 158, 17, 255), false)
			dxDrawImage(panelX + panelW + x*29, panelY + y*407, x*82, y*69, "multas.png", 0, 0, 0, tocolor(17, 158, 17, 255), false)
			dxDrawImage(panelX + panelW + x*29, panelY + y*512, x*82, y*69, "jailear.png", 0, 0, 0, tocolor(17, 158, 17, 255), false)
	
	
	
	
	
			dxDrawRoundedRectangle(x*500, y*800, x*150, y*30, tocolor(20, 20, 20, 200), 12)
			dxDrawText("Aplicar Multa", x*530, y*808, x*82, y*69, tocolor(255, 255, 255, 255), 1.2, "default-bold", "left", "top", false, false, false, false, false)


			if isMouseInPosition(x*1179, y*719, x*82, y*69) and not holabebac and getKeyState "mouse1" then
				cPage = "arrestarPlayer"
			
			end


			if isMouseInPosition(x*1179, y*614, x*82, y*69) and not holabebac and getKeyState "mouse1" then
				cPage = "efectuarMultarxxxx"
			
			end

			if isMouseInPosition(x*1179, y*499, x*82, y*69) and not holabebac and getKeyState "mouse1" then
				cPage = "basedeDatos"
			
			end

			if isMouseInPosition(x*1179, y*379, x*82, y*69) and not holabebac and getKeyState "mouse1" then
				cPage = "selectras"
			
			end
			
			--LISTADO DE MULTAS 
			for i = amount + 1, maxVeh + amount do
				local value = listaParaTrabajar [ i ]
				local key = i - amount - 1
				if value ~= nil then 
						
					if isMouseInPosition( x*867, y*368 + ( ( key ) * y*38 ),x*276, y*38 ) then
						dxDrawRectangle( x*867, y*368 + ( ( key ) * y*38 ),x*276, y*38, tocolor(45, 45, 45, 255), false)
					end

					if isMouseInPosition(x*867, y*368 + ( ( key ) * y*38 ),x*276, y*38) and not baretaBB and getKeyState "mouse1" then

						local valuesaw = listaParaTrabajar
						razon44 = valuesaw[i][1]
						priceTysona = valuesaw[i][2]
						
					end

				    dxDrawText( value[1], x*1734, y*736 + ( ( key ) * y*76 ), x*276, y*38, tocolor(255, 255, 255, 255), 1.00, "default-bold", "center", "center", false, false, false, false, false )
				end						
			end

			if isMouseInPosition(x*490, y*802, x*194, y*35) then --Click Para Multar
				if not baretaBB and getKeyState("mouse1") then
					local nobreTyson = getElementData(testeo, "text")
					if nobreTyson and nobreTyson ~= "" then
						triggerServerEvent("onPlayerMultaraw", resourceRoot, nobreTyson, priceTysona, razon44)
					else
						outputChatBox("El ID del jugador no es válido o está vacío.", localPlayer, 255, 0, 0)
					end
				end
			end


			--			dxDrawRoundedRectangle(x*637, y*404, x*50, y*40, tocolor(20, 20, 20, 200), 12)



		elseif cPage == "arrestarPlayer" then

			-- Título y línea verde
			dxDrawText("TABLETA POLICIAL - Colombia Reals", panelX + x*49, panelY + y*68, panelX + x*367, panelY + y*189, tocolor(255, 255, 255, 255), 2.00, "default-bold", "left", "top", false, false, false, false, false)
			dxDrawRectangle(panelX + x*49, panelY + y*107, x*117, y*11, tocolor(0, 255, 0, 200), false)


			--testeo2

			dxDrawRoundedRectangle(x*300, y*350, x*150, y*40, tocolor(45, 46, 43, 200), 6)
			dxDrawText("Buscar Datos:", x*300, panelY + y*170, panelX + x*603, panelY + y*406, tocolor(200, 200, 200, 255), 1.30, "default-bold", "left", "top")
			dxDrawEditBox("Digite Un ID", panelX + x*10, panelY + y*220, x*182, y*33, false, 15, baseDeDatos)
	
			dxDrawImage(x*647, y*409, x*30, y*30, "esposas.png", 0, 0, 0, tocolor(255, 255, 255, 255), false)

			dxDrawRoundedRectangle(x*436, y*615, x*311, y*181, tocolor(20, 20, 20, 200), 12)
			dxDrawText("Detalles De Arresto:", x*436, y*573, x*597, y*615, tocolor(255, 255, 255, 200), 1.30, "default-bold", "left", "top", false, false, false, false, false)
			dxDrawText("Articulo:", x*442, y*634, x*603, y*676, tocolor(255, 255, 255, 200), 1.30, "default-bold", "left", "top", false, false, false, false, false)
			dxDrawText("Tiempo:", x*442, y*686, x*603, y*728, tocolor(255, 255, 255, 200), 1.30, "default-bold", "left", "top", false, false, false, false, false)
			--dxDrawText("Razon:", x*442, y*738, x*603, y*780, tocolor(255, 255, 255, 200), 1.30, "default-bold", "left", "top", false, false, false, false, false)
			dxDrawText(razon and tostring(razon) or 'Seleccione el cargo.', x*512, y*654, x*613, y*676, tocolor(255, 255, 255, 255), 1.00, "default", "left", "top", false, false, false, false, false)
			dxDrawText(tiempo and tostring(tiempo)..' Minutos.' or 'Seleccione el cargo', x*512, y*706, x*613, y*728, tocolor(255, 255, 255, 255), 1.00, "default", "left", "top", false, false, false, false, false)
			
			--dxDrawText(tostring(razon), x*512, y*758, x*613, y*780, tocolor(255, 255, 255, 255), 1.00, "default", "left", "top", false, false, false, false, false)
			dxDrawRoundedRectangle(x*868, y*275, x*276, y*59, tocolor(20, 20, 20, 200), 12)
			dxDrawText("Código Penal:", x*937, y*292, x*1098, y*334, tocolor(255, 255, 255, 255), 1.30, "default-bold", "left", "top", false, false, false, false, false)
			dxDrawRoundedRectangle(x*868, y*373, x*276, y*423, tocolor(20, 20, 20, 200), 12)

			dxDrawImage(x*1179, y*250, x*85, y*75, "iconpd.png", 0, 0, 0, tocolor(255, 255, 255, 255), false)
			dxDrawImage(x*1179, y*379, x*82, y*69, "overview.png", 0, 0, 0, tocolor(17, 158, 17, 255), false)
			dxDrawImage(x*1179, y*499, x*82, y*69, "police.png", 0, 0, 0, tocolor(17, 158, 17, 255), false)
			dxDrawImage(x*1179, y*614, x*82, y*69, "multas.png", 0, 0, 0, tocolor(17, 158, 17, 255), false)
			dxDrawImage(x*1179, y*719, x*82, y*69, "jailear.png", 0, 0, 0, tocolor(17, 158, 17, 255), false)


			if isMouseInPosition(x*1179, y*719, x*82, y*69) and not holabebac and getKeyState "mouse1" then
				cPage = "arrestarPlayer"
			
			end


			if isMouseInPosition(x*1179, y*614, x*82, y*69) and not holabebac and getKeyState "mouse1" then
				cPage = "efectuarMultarxxxx"
			
			end

			if isMouseInPosition(x*1179, y*499, x*82, y*69) and not holabebac and getKeyState "mouse1" then
				cPage = "basedeDatos"
			
			end

			if isMouseInPosition(x*1179, y*379, x*82, y*69) and not holabebac and getKeyState "mouse1" then
				cPage = "selectras"
			
			end

				--LISTADO DE ARTICULOS CARCEL		
			for i = amount + 1, maxVeh + amount do
				local value = listaParaTrabajar22 [ i ]
				local key = i - amount - 1
				if value ~= nil then ---       
						
					if isMouseInPosition( x*867, y*368 + ( ( key ) * y*38 ),x*276, y*38 ) then
						dxDrawRectangle( x*867, y*368 + ( ( key ) * y*38 ),x*276, y*38, tocolor(45, 45, 45, 255), false)
					end

					if isMouseInPosition(x*867, y*368 + ( ( key ) * y*38 ),x*276, y*38) and not baretaBB and getKeyState "mouse1" then
						local valuesawsad = listaParaTrabajar22
						razon = valuesawsad[i][1]
						tiempo = valuesawsad[i][2]
					end
				    dxDrawText( value[1], x*1734, y*736 + ( ( key ) * x*76 ), x*276, y*38, tocolor(255, 255, 255, 255), 1.00, "default-bold", "center", "center", false, false, false, false, false )
				end						
			end

			if isMouseInPosition(x*637, y*404, x*50, y*40) then -- Click de arresto
				if not baretaBB and getKeyState("mouse1") then
					local targetPlayer = getElementData(testeo2, "text")
					if targetPlayer and targetPlayer ~= "" then
						iprint(targetPlayer)
						triggerServerEvent("arrestarJugador", resourceRoot, targetPlayer, tiempo, razon)
					else
						outputChatBox("El ID del jugador no es válido o está vacío.", localPlayer, 255, 0, 0)
					end
				end
			end
		end

		baretaBB = getKeyState("mouse1")

	end

------

addEvent('abrirPanelPd:Truklu',true)
addEventHandler('abrirPanelPd:Truklu',getRootElement(),function()
	panelHub = true
	ensurePanelRender(true)
end)






function onScroll( key, s )
    if key and s and panelHub then
        if key == "mouse_wheel_up" and s then
            if amount > 0 then
                amount = amount - 1
            end
        elseif key == "mouse_wheel_down" and s then
            if maxVeh + amount < #listaParaTrabajar then
                amount = amount + 1
            end
        elseif key == "enter" and s then
            if finalProyect then
                listaParaTrabajar = {}
                finalProyect = nil
                ---class.selDraw = nil
                --class.vehSel = nil
                ---class.vehId = nil
            end
        end
    end
end
addEventHandler( "onClientKey", root, onScroll )







--[[
bindKey('f7','down'
	function ( )
		if not panelHub then
			panelHub = true

		else
			panelHub = false

		end

	end
)




				

function onClick(b, s)
    if b == "left" and s == "down" then
        if finalProyect then
            for i = amount + 1, maxVeh + amount do
                local value = listaParaTrabajar
                local key = i - amount - 1
                if value ~= nil then
                    if isMouseInPosition(867, 368 + ( ( key ) * 38 ),276, 38) then

                        ty = value[i][2]
                        tz = value[i][1]


						--outputChatBox(tz)
                    end
                end
            end
		end
	end
end

addEventHandler("onClientClick", root, onClick)


--]]


function onScrollsasd(key, s)
    if key and s and panelHub then
        if key == "mouse_wheel_up" and s then
            if desplazamiento > 0 then
                desplazamiento = desplazamiento - 1
            end
        elseif key == "mouse_wheel_down" and s then
            if desplazamiento < #historiales - maxElementosVisibles then
                desplazamiento = desplazamiento + 1
            end
        end
    end
end

addEventHandler("onClientKey", root, onScrollsasd)


function onScrollawwads(key, s)
    if key and s and panelHub then
        if key == "mouse_wheel_up" and s then
            if desplazamiento > 0 then
                desplazamiento = desplazamiento - 1
            end
        elseif key == "mouse_wheel_down" and s then
            if desplazamiento < #multas - maxElementosVisibles then
                desplazamiento = desplazamiento + 1
            end
        end
    end
end

addEventHandler("onClientKey", root, onScrollawwads)