--[[ LISTADO REVISIONES

CÓDIGO 1 CAMBIO DE ACEITE 10.000 KM 4 PIEZAS = 200 dólares
CÓDIGO 2 CAMBIO DE NEUMÁTICOS 60.000 KM 8 PIEZAS = 400 dólares
CÓDIGO 3 CAMBIO DE FILTRO DE ACEITE 10.000 KM 4 PIEZAS = 200 dólares
CÓDIGO 4 CAMBIO DE FILTRO DE AIRE 20.000 KM 4 PIEZAS = 200 dólares
CÓDIGO 5 CAMBIO DE FILTRO DE COMBUSTIBLE 20.000 KM 4 PIEZAS = 200 dólares
CÓDIGO 6 CAMBIO DE PASTILLAS DE FRENO 50.000 KM 6 PIEZAS = 300 dólares
CÓDIGO 7 CAMBIO DE DISCOS DE FRENO 100.000 KM 6 PIEZAS = 300 dólares
CÓDIGO 8 CAMBIO DE AMORTIGUADORES 70.000 KM 8 PIEZAS = 400 dólares
CÓDIGO 9 CAMBIO DE DISTRIBUCIÓN 90.000 KM 12 PIEZAS = 600 dólares

]]

local vehiculosExcluidos = {
	[478] = true,
	[574] = true,
	[436] = true,
	[453] = true,
	[448] = true,
}

local revisionesKM = {
	[1] = 100000,
	[2] = 600000,
	[3] = 100000,
	[4] = 200000,
	[5] = 200000,
	[6] = 500000,
	[7] = 1000000,
	[8] = 700000,
	[9] = 900000,
}

local revisionesNombre = {
	[1] = "Cambio de aceite",
	[2] = "Cambio de neumáticos",
	[3] = "Cambio de filtro de aceite",
	[4] = "Cambio de filtro de aire",
	[5] = "Cambio de filtro de combustible",
	[6] = "Cambio de pastillas de freno",
	[7] = "Cambio de discos de freno",
	[8] = "Cambio de amortiguadores",
	[9] = "Cambio de distribución",
}

function isRevisionPendiente(vehicleID, averiaID)
	if vehicleID and averiaID then
		local vehicle = exports.vehicles:getVehicle(tonumber(vehicleID))
		if vehicle then
			local sql = exports.sql:query_assoc_single("SELECT COUNT(*) AS revisiones FROM vehicles_averias WHERE vehicleID = "..vehicleID.." AND operacionID = "..averiaID)
			local kmRev = revisionesKM[averiaID]
			local kmCar = tonumber(getElementData(vehicle, "km"))
			local revisionesEnTeoria = math.floor(kmCar/kmRev)
			if revisionesEnTeoria > tonumber(sql.revisiones) then
				local desfase = 2000 -- Margen de KM antes de que el vehículo no ande
				local kmCarConDesfase = kmCar-desfase
				local revisionesEnTeoriaConDesfase = math.floor(kmCarConDesfase/kmRev)
				if revisionesEnTeoria == revisionesEnTeoriaConDesfase then 
					-- SI se ha pasado del margen de 2000
					return 2
				else
					-- SI está en periodo de ir al taller.
					return 1
				end
			else
				return false
			end
		else
			return false
		end
	end
end

local function tipoRevision(kmCar, kmRev, hechas)
	local revisionesEnTeoria = math.floor(kmCar/kmRev)
	if revisionesEnTeoria > hechas then
		local desfase = 2000 -- Margen de KM antes de que el vehículo no ande
		if revisionesEnTeoria == math.floor((kmCar-desfase)/kmRev) then
			return 2
		end
		return 1
	end
	return false
end

function getRevisionesPendientes(vehicleID)
	local estado = {}
	vehicleID = tonumber(vehicleID)
	if not vehicleID then return estado end
	local vehicle = exports.vehicles:getVehicle(vehicleID)
	if not vehicle then return estado end
	local kmCar = tonumber(getElementData(vehicle, "km"))
	if not kmCar then return estado end
	local rows = exports.sql:query_assoc("SELECT operacionID, COUNT(*) AS revisiones FROM vehicles_averias WHERE vehicleID = "..vehicleID.." GROUP BY operacionID")
	if not rows then return estado end
	local hechas = {}
	for _, row in ipairs(rows) do
		hechas[tonumber(row.operacionID)] = tonumber(row.revisiones)
	end
	for i = 1, 9 do
		estado[i] = tipoRevision(kmCar, revisionesKM[i], hechas[i] or 0)
	end
	return estado
end

function comprobarRevisionesAlSubir ( thePlayer, seat, jacked )
   if thePlayer and source and seat == 0 then
		local vehicleID = getElementData(source, "idveh")
		local model = getElementModel(source)
		if vehiculosExcluidos[model] then
			removeElementData(source, "averiado")
			removeElementData(source, "chivato")
			return
		end
		local estado = getRevisionesPendientes(vehicleID)
		for i=1, 9 do
			local tipo = estado[i]
			if tipo == 1 or tipo == 2 then
				if tipo == 1 then 
					outputChatBox("Este vehículo tiene pendiente: "..revisionesNombre[i]..". Acude a un taller.", thePlayer, 255, 0, 0)
					setElementData(source, "chivato", true)
				elseif tipo == 2 then
					outputChatBox("ATENCIÓN: este vehículo está inmovilizado porque no se le hizo: "..revisionesNombre[i]..".", thePlayer, 255, 255, 0)
					setElementData(source, "averiado", true)
					setElementData(source, "chivato", true)
					setVehicleEngineState(source, false)
				end
			end
		end
   end
end
addEventHandler ( "onVehicleEnter", getRootElement(), comprobarRevisionesAlSubir )

