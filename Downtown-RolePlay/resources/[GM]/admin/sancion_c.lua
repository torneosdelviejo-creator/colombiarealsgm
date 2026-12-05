local nUsuario = ""
local nUsuario2 = ""
local x, y = guiGetScreenSize()
local comboBoxIDtoSancionID = {}
local vSancion, lUsuarioSancionado, cboxSanciones, bCerrarSancionar, bAplicarSancion
local vVerSanciones, gridVerSanciones, bCerrarvVerSanciones, bAnularSancion

local sanciones = {
    [-1] = { motivo = "Liberación de Jail", tiempo = 0 },
    [1] = { motivo = "DM", tiempo = 10 },
    [2] = { motivo = "PG / PG2 / Forzar rol", tiempo = 10 },
    [3] = { motivo = "MG / MG2", tiempo = 10 },
    [4] = { motivo = "RK", tiempo = 10 },
    [5] = { motivo = "Flamming / IOOC / Mentir o ignorar Staff", tiempo = 20 },
    [6] = { motivo = "Abuso Canal OOC / Cortar Rol", tiempo = 10 },
    [7] = { motivo = "Troll / BD / CJ", tiempo = 15 },
    [8] = { motivo = "SPAM (Publicidad)", tiempo = 10 },
    [9] = { motivo = "BA", tiempo = 10 },
    [10] = { motivo = "Multicuentas", tiempo = 10 },
    [11] = { motivo = "NRE / NRH / NRC", tiempo = 10 },
    [12] = { motivo = "Evasión De Rol", tiempo = 10 },
    [13] = { motivo = "Reporte Innecesario (Reportante)", tiempo = 10 },
    [14] = { motivo = "NA", tiempo = 10 },
    [15] = { motivo = "Mal Uso /AD", tiempo = 10 },
    [16] = { motivo = "Tener 2 PJ en una facción", tiempo = 10 },
    [17] = { motivo = "Fuera de Zona de Rol", tiempo = 10 },
    [18] = { motivo = "Buen rol / buena actuación", tiempo = 0 },
    [19] = { motivo = "MUD / MUR / MUB / MUPM / MUA", tiempo = 10 },
    [20] = { motivo = "TK / FK", tiempo = 10 },
    [21] = { motivo = "FA", tiempo = 10 },
    [22] = { motivo = "LA / LA2", tiempo = 10 },
    [23] = { motivo = "DB / VDM", tiempo = 10 },
    [24] = { motivo = "TA / TTO", tiempo = 10 },
    [25] = { motivo = "ZZ", tiempo = 10 },
    [26] = { motivo = "AHQ", tiempo = 10 },
    [27] = { motivo = "AZS", tiempo = 10 },
    [28] = { motivo = "IHQ", tiempo = 20 },
    [29] = { motivo = "CK", tiempo = 10 },
    [30] = { motivo = "AA2", tiempo = 10 },
    [31] = { motivo = "FLOOD", tiempo = 10 },
    [32] = { motivo = "NVVPJ", tiempo = 10 },
    [33] = { motivo = "CA", tiempo = 10 },
    [34] = { motivo = "RSL", tiempo = 10 },
    [35] = { motivo = "IDS", tiempo = 10 },
    [36] = { motivo = "NIP", tiempo = 10 },
    [37] = { motivo = "ICN", tiempo = 10 },
    [38] = { motivo = "MR / MK", tiempo = 10 },
    [39] = { motivo = "PI", tiempo = 10 },
    [40] = { motivo = "PIOOC", tiempo = 10 },
    [41] = { motivo = "IOOC", tiempo = 15 },
    [42] = { motivo = "AIOOC", tiempo = 20 },
    [43] = { motivo = "MENTIR AL STAFF", tiempo = 20 },
    [44] = { motivo = "AA", tiempo = 150, advertencia = true },
    [45] = { motivo = "ER (Evasión de Rol) reincidente", tiempo = 60, reincorporable = true },
    [46] = { motivo = "PEDIR LA SANCIÓN", tiempo = 70, reincorporable = true },
    [47] = { motivo = "RECORDAR ROL", tiempo = 30 },
    [48] = { motivo = "INSULTAR STAFF EN TICKET", tiempo = 700},
}

function GUISancionar(nombrep)
	if nombrep then
		triggerEvent("onCursor", getLocalPlayer())
		nUsuario = nombrep
		comboBoxIDtoSancionID = {}
		vSancion = guiCreateWindow(x*535/1366, y*252/768, x*274/1366, y*256/768, "Sancionar Usuario", false)
		guiWindowSetSizable(vSancion, false)

		lUsuarioSancionado = guiCreateLabel(24*x/1366, 30*y/768, 222*x/1366, 18*y/768, "Usuario: "..tostring(nombrep), false, vSancion)
		guiLabelSetHorizontalAlign(lUsuarioSancionado, "center", true)

		cboxSanciones = guiCreateComboBox(34*x/1366, 64*y/768, 204*x/1366, 114*y/768, "", false, vSancion)
		local index = 0
		for id = 1, 48 do
			local info = sanciones[id]
			if info then
				guiComboBoxAddItem(cboxSanciones, info.motivo)
				comboBoxIDtoSancionID[index] = id
				index = index + 1
			end
		end

		bCerrarSancionar = guiCreateButton(23*x/1366, 204*y/768, 99*x/1366, 42*y/768, "Cerrar", false, vSancion)
		bAplicarSancion = guiCreateButton(149*x/1366, 204*y/768, 99*x/1366, 42*y/768, "Sancionar", false, vSancion)

		addEventHandler("onClientGUIClick", bCerrarSancionar, regularSancionarGUI)
		addEventHandler("onClientGUIClick", bAplicarSancion, regularSancionarGUI)
	end
end
addEvent("onAbrirGUISancionar", true)
addEventHandler("onAbrirGUISancionar", getRootElement(), GUISancionar)

function regularSancionarGUI()
	if source == bCerrarSancionar then
		destroyElement(vSancion)
		triggerEvent("offCursor", getLocalPlayer())
	elseif source == bAplicarSancion then
		local selectedIndex = guiComboBoxGetSelected(cboxSanciones)
		if selectedIndex == -1 then
			outputChatBox("¡Selecciona una norma primero!", 255, 0, 0)
		else
			local sancionID = comboBoxIDtoSancionID[selectedIndex]
			local motivoTexto = guiComboBoxGetItemText(cboxSanciones, selectedIndex)
			triggerServerEvent("onAplicarSancionAUsuario", getLocalPlayer(), nUsuario, sancionID, motivoTexto)
			destroyElement(vSancion)
			triggerEvent("offCursor", getLocalPlayer())
		end
	end
end

function GUIVerSanciones(datos, nombreu, staff)
	nUsuario2 = nombreu
	vVerSanciones = guiCreateWindow(325*x/1366, 181*y/768, 692*x/1366, 413*y/768, "Sanciones de "..tostring(nombreu), false)
	guiWindowSetSizable(vVerSanciones, false)
	triggerEvent("onCursor", getLocalPlayer())

	gridVerSanciones = guiCreateGridList(46*x/1366, 49*y/768, 599*x/1366, 306*y/768, false, vVerSanciones)
	guiGridListAddColumn(gridVerSanciones, "ID Sanción", 0.3)
	guiGridListAddColumn(gridVerSanciones, "Regla incumplida", 0.2)
	guiGridListAddColumn(gridVerSanciones, "Fecha y Hora", 0.23)
	guiGridListAddColumn(gridVerSanciones, "ID Staff", 0.2)

	for _, v in ipairs(datos) do
		local r = guiGridListAddRow(gridVerSanciones)
		local reglaInfo = sanciones[v.regla]
		local motivoTexto = reglaInfo and reglaInfo.motivo or "Desconocido"
		guiGridListSetItemText(gridVerSanciones, r, 2, motivoTexto, false, false)
		guiGridListSetItemText(gridVerSanciones, r, 3, tostring(v.fecha), false, false)
		guiGridListSetItemText(gridVerSanciones, r, 4, tostring(v.staffID), false, false)

		if v.validez == 1 then
			local color = {0, 255, 0}
			if motivoTexto:find("Buen rol") then color = {66, 137, 244} end
			guiGridListSetItemColor(gridVerSanciones, r, 1, unpack(color))
			guiGridListSetItemColor(gridVerSanciones, r, 2, unpack(color))
			guiGridListSetItemColor(gridVerSanciones, r, 3, unpack(color))
			guiGridListSetItemColor(gridVerSanciones, r, 4, unpack(color))
			guiGridListSetItemText(gridVerSanciones, r, 1, tostring(v.sancionID), false, false)
		else
			guiGridListSetItemText(gridVerSanciones, r, 1, tostring(v.sancionID).." (Anulada)", false, false)
			for i = 1, 4 do
				guiGridListSetItemColor(gridVerSanciones, r, i, 255, 0, 0)
			end
		end
	end

	bCerrarvVerSanciones = guiCreateButton(48*x/1366, 367*y/768, 111*x/1366, 36*y/768, "Cerrar ventana", false, vVerSanciones)
	addEventHandler("onClientGUIClick", bCerrarvVerSanciones, regularVerSancionesGUI)

	if staff == true then
		bAnularSancion = guiCreateButton(169*x/1366, 367*y/768, 111*x/1366, 36*y/768, "Anular sanción", false, vVerSanciones)
		addEventHandler("onClientGUIClick", bAnularSancion, regularVerSancionesGUI)
	end
end
addEvent("onAbrirGUIVerSanciones", true)
addEventHandler("onAbrirGUIVerSanciones", getRootElement(), GUIVerSanciones)

function regularVerSancionesGUI()
	if source == bCerrarvVerSanciones then
		destroyElement(vVerSanciones)
		triggerEvent("offCursor", getLocalPlayer())
	elseif source == bAnularSancion then
		local row = guiGridListGetSelectedItem(gridVerSanciones)
		if row > -1 then
			local sancionID = guiGridListGetItemText(gridVerSanciones, row, 1)
			triggerServerEvent("onRemoverSancionAUsuario", getLocalPlayer(), nUsuario2, sancionID)
			destroyElement(vVerSanciones)
			triggerEvent("offCursor", getLocalPlayer())
		else
			outputChatBox("¡Selecciona primero la sanción a anular!", 255, 0, 0)
		end
	end
end
