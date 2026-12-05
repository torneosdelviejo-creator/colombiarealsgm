local sw, sh = guiGetScreenSize()
local lastJailtime = nil
local currentSecs = "Calculando..."
local timer = nil
local RobotoFont = dxCreateFont("Roboto.ttf", 10)
local jailRenderAttached = false
local syncJailRender

function showAdminJailCounter()
	local jailtime = getElementData(localPlayer, "tjail")
	if jailtime and (tonumber(jailtime) and tonumber(jailtime) > 0) then
		if lastJailtime ~= jailtime then
			currentSecs = tonumber(jailtime) and jailtime*60 or jailtime
			lastJailtime = jailtime
			if timer and isTimer(timer) then
				killTimer(timer)
				timer = nil
			end
			if tonumber(currentSecs) then
				timer = setTimer(function ()
					if tonumber(currentSecs) then
						currentSecs = currentSecs - 1
					end
				end, 1000, 59)
			end
		end

		local w, h = 412, 135
		local x, y = (sw-w)/2, 45
	    dxDrawRectangle(x, y, w, h, tocolor(30,30,30, 130), true)
		local w, h = 412, 126
		local x, y = (sw-w)/2, 50
		local xo, yo = (543-x), (28-y)
	    dxDrawText("Sistema de penalización OOC", 630-xo, 38-yo, 872-xo, 76-yo, tocolor(255, 255, 255, 255), 1.00, RobotoFont, "center", "center", false, false, true, false, false)
	    dxDrawText("Razón: "..(getElementData(localPlayer, "tjailRazon") or "Desconocida"), 553-xo, 100-yo, 945-xo, 127-yo, tocolor(255, 255, 255, 255), 1.00, RobotoFont, "center", "center", false, true, true, false, false)
	    dxDrawText(tonumber(currentSecs) or jailtime, 563-xo, 59-yo, 945-xo, 100-yo, tocolor(235, 146, 41, 255), 1.00, RobotoFont, "center", "center", false, false, true, false, false)
	    dxDrawText("Administrador responsable: "..(getElementData(localPlayer, "tjailAdminRes") or "Desconocido"), 553-xo, 117-yo, 945-xo, 144-yo, tocolor(255, 255, 255, 255), 1.00, RobotoFont, "center", "bottom", false, true, true, false, false)
	else
		currentSecs = "Calculando.."
		lastJailtime = nil
		syncJailRender()
	end
end

syncJailRender = function()
	local jailtime = tonumber(getElementData(localPlayer, "tjail")) or 0
	local need = jailtime > 0 and getElementData(localPlayer, "comunitaria") ~= 1
	if need and not jailRenderAttached then
		addEventHandler("onClientRender", root, showAdminJailCounter)
		jailRenderAttached = true
	elseif not need and jailRenderAttached then
		removeEventHandler("onClientRender", root, showAdminJailCounter)
		jailRenderAttached = false
		if timer and isTimer(timer) then
			killTimer(timer)
			timer = nil
		end
	end
end

addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
	if dataName == "tjail" or dataName == "comunitaria" then
		syncJailRender()
	end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	syncJailRender()
end)


local nUsuario = ""
local nUsuario2 = ""
local x, y = guiGetScreenSize()





function abrirPanelSancionesJugador(datos, nombreu)
	if isElement(vVerSanciones) then
		if type(destroyElement) == "function" then destroyElement(vVerSanciones) end
		vVerSanciones = nil
		pcall(triggerEvent, "offCursor", getLocalPlayer())
		showCursor(false)
	end

	if type(datos) ~= "table" then
		datos = {}
	end

	nUsuario2 = nombreu
	-- Use DGS if available, otherwise fallback to native GUI
	if type(dgsCreateWindow) == "function" then
		vVerSanciones = dgsCreateWindow(325*x/1366, 181*y/768, 692*x/1366, 413*y/768, "Sanciones de "..tostring(nombreu), false)
		pcall(triggerEvent, "onCursor", getLocalPlayer())

		gridVerSanciones = dgsCreateGridList(0*x/1366, 0*y/768, 692*x/1366, 387*y/768, false, vVerSanciones)
		dgsSetProperty(gridVerSanciones, "rowHeight", 25)
		dgsGridListAddColumn(gridVerSanciones, "ID", 0.04)
		dgsGridListSetColumnFont(gridVerSanciones, 1, "default-bold")
		dgsGridListSetColumnAlignment(gridVerSanciones, 1, "left")

		dgsGridListAddColumn(gridVerSanciones, "Motivo", 0.34)
		dgsGridListSetColumnFont(gridVerSanciones, 2, "default-bold")
		dgsGridListSetColumnAlignment(gridVerSanciones, 2, "left")

		dgsGridListAddColumn(gridVerSanciones, "Tiempo", 0.07)
		dgsGridListSetColumnFont(gridVerSanciones, 3, "default-bold")
		dgsGridListSetColumnAlignment(gridVerSanciones, 3, "center")

		dgsGridListAddColumn(gridVerSanciones, "Estado", 0.18)
		dgsGridListSetColumnFont(gridVerSanciones, 4, "default-bold")
		dgsGridListSetColumnAlignment(gridVerSanciones, 4, "center")

		dgsGridListAddColumn(gridVerSanciones, "Staff", 0.18)
		dgsGridListSetColumnFont(gridVerSanciones, 5, "default-bold")
		dgsGridListSetColumnAlignment(gridVerSanciones, 5, "center")

		dgsGridListAddColumn(gridVerSanciones, "Fecha", 0.16)
		dgsGridListSetColumnFont(gridVerSanciones, 6, "default-bold")
		dgsGridListSetColumnAlignment(gridVerSanciones, 6, "center")

		local function resolveEstado(v)
			local validez = tonumber(v.validez) or 0
			local estado = tostring(v.estado or "")
			if validez ~= 1 or estado == "anulada" then
				return "anulada"
			end
			if estado == "" then
				return "realizada"
			end
			return estado
		end

		local function colorEstado(estado)
			if estado == "pendiente" then
				return 235, 180, 40
			elseif estado == "en_proceso" then
				return 80, 160, 255
			elseif estado == "evidencias_pendientes" then
				return 255, 140, 40
			elseif estado == "realizada" then
				return 0, 200, 0
			end
			return 200, 0, 0
		end

		if #datos == 0 then
			local r = dgsGridListAddRow(gridVerSanciones)
			dgsGridListSetItemText(gridVerSanciones, r, 2, "Sin sanciones registradas", false, false)
		else
			for _, v in ipairs(datos) do
				local r = dgsGridListAddRow(gridVerSanciones)
				local estado = resolveEstado(v)
				local regla = tostring(v.regla or "Desconocido")
				local cr, cg, cb = colorEstado(estado)

				dgsGridListSetItemText(gridVerSanciones, r, 1, tostring(v.sancionID or "-"), false, false)
				dgsGridListSetItemText(gridVerSanciones, r, 2, estado == "anulada" and (regla .. " (Anulada)") or regla, false, false)
				dgsGridListSetItemText(gridVerSanciones, r, 3, v.tiempo ~= nil and tostring(v.tiempo) or "-", false, false)
				dgsGridListSetItemText(gridVerSanciones, r, 4, estado, false, false)
				dgsGridListSetItemText(gridVerSanciones, r, 5, tostring(v.staffResponsable or v.staffID or "Desconocido"), false, false)
				dgsGridListSetItemText(gridVerSanciones, r, 6, tostring(v.fecha or "-"), false, false)
				for col = 1, 6 do
					dgsGridListSetItemFont(gridVerSanciones, r, col, "default")
					dgsGridListSetItemTextSize(gridVerSanciones, r, col, 0.9)
					dgsGridListSetItemColor(gridVerSanciones, r, col, cr, cg, cb)
				end
			end
		end

		addEventHandler("onDgsWindowClose", vVerSanciones, cerrarVentanaSanciones)
		dgsWindowSetSizable(vVerSanciones, false)
	else
		-- Fallback native GUI
		vVerSanciones = guiCreateWindow(325*x/1366, 181*y/768, 692*x/1366, 413*y/768, "Sanciones de "..tostring(nombreu), false)
		showCursor(true)
		pcall(triggerEvent, "onCursor", getLocalPlayer())
		gridVerSanciones = guiCreateGridList(0, 20, 692*x/1366, 350, false, vVerSanciones)
		guiGridListAddColumn(gridVerSanciones, "ID", 0.06)
		guiGridListAddColumn(gridVerSanciones, "Motivo", 0.34)
		guiGridListAddColumn(gridVerSanciones, "Tiempo", 0.1)
		guiGridListAddColumn(gridVerSanciones, "Estado", 0.18)
		guiGridListAddColumn(gridVerSanciones, "Staff", 0.16)
		guiGridListAddColumn(gridVerSanciones, "Fecha", 0.14)

		if #datos == 0 then
			local row = guiGridListAddRow(gridVerSanciones)
			guiGridListSetItemText(gridVerSanciones, row, 2, "Sin sanciones registradas", false, false)
		else
			for _, v in ipairs(datos) do
				local row = guiGridListAddRow(gridVerSanciones)
				local validez = tonumber(v.validez) or 0
				local estado = tostring(v.estado or "")
				if validez ~= 1 or estado == "anulada" then
					estado = "anulada"
				elseif estado == "" then
					estado = "realizada"
				end
				local regla = tostring(v.regla or "Desconocido")
				guiGridListSetItemText(gridVerSanciones, row, 1, tostring(v.sancionID or "-"), false, false)
				guiGridListSetItemText(gridVerSanciones, row, 2, estado == "anulada" and (regla .. " (Anulada)") or regla, false, false)
				guiGridListSetItemText(gridVerSanciones, row, 3, v.tiempo ~= nil and tostring(v.tiempo) or "-", false, false)
				guiGridListSetItemText(gridVerSanciones, row, 4, estado, false, false)
				guiGridListSetItemText(gridVerSanciones, row, 5, tostring(v.staffResponsable or v.staffID or "Desconocido"), false, false)
				guiGridListSetItemText(gridVerSanciones, row, 6, tostring(v.fecha or "-"), false, false)
			end
		end
		local btnClose = guiCreateButton(10, 375, 100, 25, "Cerrar", false, vVerSanciones)
		addEventHandler("onClientGUIClick", btnClose, function(btn)
			if btn == "left" then
				if isElement(vVerSanciones) then destroyElement(vVerSanciones) end
				vVerSanciones = nil
				showCursor(false)
				pcall(triggerEvent, "offCursor", getLocalPlayer())
			end
		end, false)
	end
end
addEvent("sanciones:VerSancionesJugador", true)
addEventHandler("sanciones:VerSancionesJugador", getRootElement(), abrirPanelSancionesJugador)

function cerrarVentanaSanciones()
	triggerEvent("offCursor", getLocalPlayer())
end

-- Evitar que el jugador abra el menú de pausa o cambie de personaje mientras está en jail
addEventHandler("onClientKey", root, function(button, press)
	if button == "pause" and press == "down" then
		local tj = tonumber(getElementData(localPlayer, "tjail")) or 0
		local aj = tonumber(getElementData(localPlayer, "ajail")) or 0
		if (tj and tj > 0) or (aj and aj > 0) then
			cancelEvent()
			outputChatBox("No puedes usar el menú de pausa mientras estás en jail.", 255, 0, 0)
		end
	end
end)



local screenSource
local shader

local enabled = false
local shaderSX, shaderSY = guiGetScreenSize()

local function renderShader()
    dxUpdateScreenSource(screenSource)

    dxSetShaderValue(shader, "ScreenSource", screenSource)

    dxDrawImage(
        0,
        0,
        shaderSX,
        shaderSY,
        shader
    )
end

function startShader()
    if enabled then return end

    screenSource = dxCreateScreenSource(
        guiGetScreenSize()
    )

    shader = dxCreateShader("shader.fx")

    if not shader then
        if isElement(screenSource) then destroyElement(screenSource) end
        outputChatBox("Error ")
        return
    end

    enabled = true
    addEventHandler("onClientRender", root, renderShader)
end

function stopShader()
    if not enabled then return end

    enabled = false

    destroyElement(shader)
    destroyElement(screenSource)

    removeEventHandler("onClientRender", root, renderShader)
end

addCommandHandler("shader",
    function()
        if enabled then
            stopShader()
            outputChatBox("Shader desactivado")
        else
            startShader()
            outputChatBox("Shader activado")
        end
    end
)