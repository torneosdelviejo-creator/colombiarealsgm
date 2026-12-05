	config = {
	---------------------------------------- MENSAJES -----------------------------------------------------
	
	EsperarReparar = "Debes esperar un momento antes de reparar otro vehículo", -- Cuando usa 1 vez el checkpoint mensaje si entra de una otra vez
	MensajeReparando = "Empezamos tu reparación espera un momento por favor", -- Mensaje de cuando el jugador este reparando
	VidaCompleta = "El vehículo ya está completamente reparado. No es necesario repararlo", -- Vehiculo totalmente reparado
	VehExento = "Vehículo reparado. No se te ha cobrado nada. Este vehículo está exento por ser de servicio público", -- Vehiculo Extento Reparado
	MecaActivo = "Hay más de tres mecánicos en servicio. Utiliza /avisarmeca", -- Mecanico Conectados
	
	---------------------------------------- GLOBAL -----------------------------------------------------

	FaccionGlobal = 3, -- Faccion Global (se le dara el presupuesto, la que usara el comando duty)
	ValorReparo = 12500000, -- Valor de la reparacion (vehiculos normales)
	PresupuestoMeca = 12500000, -- Presupuesto que dara cada reparacion
	-- Precio reducido para:
	-- 1) Vehiculos de faccion (idowner negativo) de estas facciones
	-- 2) Miembros de estas facciones reparando su propio carro (sin importar mecas en duty)
	FaccionesReparoEspecial = {
		[65] = 4000000,
		[68] = 4000000,
	},
	TiempoReparando = 10000, -- Tiempo que demora reparando (Milisegundos)
	TiempoEsperarReparar = 10000, -- Tiempo para volver a reparar el vehiculo
	MecanicosOn = 3, -- Cuantos mecas debe haber para tirar error y no reparar
	ComandoDuty = "dutym", -- Comando Duty
	partesAbiertas = true, -- Abrir partes del vehiculo al reparar {true o false}
	SonidoReparacion = true, -- Reproducir Sonido al entrar al checkpoint {true o false}
	VehiculosExentos = {416, 433, 427, 490, 528, 407, 544, 523, 470, 596, 598, 599, 597, 432, 601, 428, 479, 593, 519, 420, 580}, --Agrega todos los carros que quieres que NO se le cobre a la hora de reparar
};


checkpointsConfig = { -- Configurar checkpoints para saber donde repara
	--{ pos = {x, y, z -1}, rgb = {r, g, b, x}, size = tamaño, tipo = "cylinder"};
	
		{ pos = {2064.251953125, -1831.9033203125, 13.546875 - 1}, rgb = {255, 0, 0, 250}, size = 3, tipo = "cylinder"};
		{ pos = {-2.6435546875, 1362.623046875, 8.9705924987793 - 1}, rgb = {255, 0, 0, 250}, size = 3, tipo = "cylinder"};
        { pos = {-653.3564453125, 954.134765625, 12.219535827637 - 1}, rgb = {255, 0, 0, 250}, size = 3, tipo = "cylinder"};
        { pos = {1144.654296875, -929.5361328125, 42.802936553955 -0.5}, rgb = {255, 0, 0, 250}, size = 3, tipo = "cylinder"}; ---Autoreparacion (Vinewood)
        { pos = {409.7626953125, -1319.546875, 14.524423599243 -0.5}, rgb = {255, 0, 0, 250}, size = 3, tipo = "cylinder"}; ---Autoreparacion (Cerca De La Salida De La ciudad)
        { pos = {1144.3701171875, -1362.5, 13.400362014771 -0.5}, rgb = {255, 0, 0, 250}, size = 3, tipo = "cylinder"}; ---Autoreparacion (Atras De Hospital)
        { pos = {1031.0693359375, -1936.9111328125, 12.700257301331 -0.5}, rgb = {255, 0, 0, 250}, size = 3, tipo = "cylinder"}; ---Autoreparacion (Cerca De Fabrica)
        { pos = {2430.3603515625, -1774.5498046875, 13.20036315918 -0.5}, rgb = {255, 0, 0, 250}, size = 3, tipo = "cylinder"}; ---Autoreparacion (Atras de CJ)
		{ pos = {2910.5673828125, -804.701171875, 10.640363693237 -0.5}, rgb = {255, 0, 0, 250}, size = 3, tipo = "cylinder"}; ---Autoreparacion (Atras de base militar)
        { pos = {1954.1669921875, -2238.41015625, 13.546875 -0.8}, rgb = {255, 0, 0, 250}, size = 12, tipo = "cylinder"}; 
        { pos = {2529.486328125, -2121.9365234375, 13.619536399841 -0.8}, rgb = {255, 0, 0, 250}, size = 3, tipo = "cylinder"}; ---TAXIS REALS
        { pos = {-1093.4677734375, -1213.9375, 129.26875305176 -0.8}, rgb = {255, 0, 0, 250}, size = 3, tipo = "cylinder"}; ---CATRINA
		{ pos = {1564.6943359375, -1009.1806640625, 24.227188110352 -0.8}, rgb = {255, 0, 0, 250}, size = 3, tipo = "cylinder"}; ---PROSEGUR
        { pos = {1511.828125, -2235.44921875, 13.546875 -0.8}, rgb = {255, 0, 0, 250}, size = 3, tipo = "cylinder"}; ---BOLIVARIANO 
		
		

		

		
	
	
		
};

