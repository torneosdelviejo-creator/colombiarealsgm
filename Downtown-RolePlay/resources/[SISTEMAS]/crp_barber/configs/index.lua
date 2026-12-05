Config = {
	Account = {
	-- "ElementData" + ID = pelo por personaje (crp_characters). Carga antigua por cuenta: fallback en servidor.
	["Type"] = "ElementData",
	["ElementID"] = "ID",
	["AccountFunction"] = function(player)
		if (player) then
				-- Coloque seu código aqui (US. Put your code here)
			end
		end,
	},
	
	-- Opcional / legado: la compra en servidor usa `characters.money` + `characters.banco` (ver server tryChargeBarber).
	PlayerMoney = {
		["getMoney"] = function(player)
			local ok, v = pcall(function()
				local inv = exports.crp_inventory
				if inv and inv.getPlayerMoney then
					return tonumber(inv:getPlayerMoney(player)) or 0
				end
			end)
			if ok and type(v) == "number" then
				return v
			end
			return tonumber(getPlayerMoney(player)) or 0
		end,
		["takeMoney"] = function(player, price)
			price = tonumber(price) or 0
			if price <= 0 then
				return true
			end
			local ok, took = pcall(function()
				local inv = exports.crp_inventory
				if inv and inv.takePlayerMoney then
					return not not inv:takePlayerMoney(player, price)
				end
			end)
			if ok and took == true then
				return true
			end
			return not not takePlayerMoney(player, price)
		end,
	},

	Integration = {
		["Enable_Command"] = true, -- true / false. Habilita a funcionalidade do comando para remover os cabelos, quando ambas opções abaixo estiverem definidas como "false" irá funcionar a qualquer momento. ( U$. true / false. Enable the functionality of the command to remove hair, when options "Character_Integration" and "Accessory_Integration" are set to "false" it will work at any time.)

		["Character_Integration"] = false, -- "Nome do resource" / false. Use apenas caso seu sistema de customização tenha uma tabela "hat", como o sqh_Custom da Squash Codes. ( U$. "Resource name" / false. Use only if your character system has a "hat" table, like the sqh_Custom system  (Squash Codes).)
		["Accessory_Integration"] = false, -- "Nome do resource" / false. Use apenas caso possua nosso sistema de acessórios. ( U$. Use only if you have our Accessory System.)

		["Hide_Command"] = "remover", -- Comando para remover o cabelo. ( U$. Command to remove the hair)
	},
	
	InteractionKey = "E",  -- Tecla usada para a abertura do painel. ( US. Key to open the BarberShop panel. )
	
	--- Misma línea visual que crp_clotheshop (BarberBUI.colors en cliente).
	Menu_Color = {
		["Background"] = {11, 11, 13, 230},
		["Primary"] = {255, 26, 26, 255},
		["Secondary"] = {184, 189, 199, 255},
		["Value_Box"] = {30, 33, 40, 255},
		["Icon_Border"] = {43, 47, 56, 230},
		["Hair_Text"] = {255, 255, 255, 255},
		["Buy_Icon"] = {255, 255, 255, 255},
	},

	--- IDs femeninos para listas de pelo / UI. Debe coincidir con `crp_custom` (cfg.lua models):
	--- 14 = ped médico HOMBRE (no usar como mujer); 16 = médica; 23 = policía mujer; 9 = base mujer.
	FemaleIDs = {
		2, 9, 11, 12, 13, 15, 23, 56, 91, 133, 135, 137, 145, 169, 172, 190, 245, 246, 278, 281, 298,
	},
	
	Locations = {
		["ShowBlip"] = false,
		["BlipID"] = 7,
		["ShowIcon"] = false,
		-- Idlewood; cilindro invisible (alpha 0), sigue detectando hit.

		{x = 421.75, y = -77.9677734375, z = 1001.8046875, dimension = 1912, interior = 3, radius = 2.5, color = {0, 0, 0, 0}},
	},

	--- Marcador visual en mundo (`dx_world_markers`, cliente): texto sin PNG + aura en el suelo.
	WorldMarkers = {
		Enabled = true,
		Label = "Peluquería",
		labelColor = {255, 255, 255, 245},
		labelScale = 1.05,
		auraRGB = {255, 26, 26},
		maxDrawDist = 38,
		floorAuraDist = 26,
		zOffset = 1.35,
		bounce = 0.18,
		showFloorAura = true,
	},
	
	Models = {
		["male"] = {
		--[[1]]  {name = "Remove", price = 0, attachment = {"head", 0, 0, 0, 0, 0, 0}},
		--[[2]]  {name = "Leo", price = 1000, shader = "sailor_male_1", attachment = {"head", 0.00, 0.01, 0.005, 0, 0, 0}},
		--[[3]]  {name = "Jack", price = 1000, shader = "sailor_male_2", attachment = {"head", 0.00, 0.01, 0.005, 0, 0, 0}},
		--[[4]]  {name = "Spencer", price = 1000, shader = "sailor_male_3", attachment = {"head", 0.00, 0.02, 0.005, 0, 0, 0}},
		--[[5]]  {name = "Kingston", price = 1000, shader = "sailor_male_4", attachment = {"head", 0.00, 0.012, 0.005, 0, 0, 0}},
		--[[6]]  {name = "Hudson", price = 1000, shader = "sailor_male_5", attachment = {"head", 0.00, 0.012, 0.005, 0, 0, 0}},
		--[[7]]  {name = "Felix", price = 1000, shader = "sailor_male_6", attachment = {"head", 0.00, 0.0, 0.005, 0, 0, 0}},
		--[[8]]  {name = "Jake", price = 1000, shader = "sailor_male_7", attachment = {"head", 0.00, 0.01, 0.005, 0, 0, 0}},
		--[[9]]  {name = "Adrian", price = 1000, shader = "sailor_male_8", attachment = {"head", 0.00, 0.01, 0.005, 0, 0, 0}},
		--[[10]] {name = "Wesley", price = 1000, shader = "sailor_male_9", attachment = {"head", 0.00, 0.02, 0.005, 0, 0, 0}},
		--[[11]] {name = "Oliver", price = 1000, shader = "sailor_male_10", attachment = {"head", 0.00, 0.0, 0.005, 0, 0, 0}},
		--[[12]] {name = "Samuel", price = 1000, shader = "sailor_male_11", attachment = {"head", 0.00, 0.0, 0.005, 0, 0, 0}},
		--[[13]] {name = "Austin", price = 1000, shader = "sailor_male_12", attachment = {"head", 0.00, 0.015, 0.005, 0, 0, 0}},
		--[[14]] {name = "Leon", price = 1000, shader = "sailor_male_13", attachment = {"head", 0.00, 0.015, 0, 0.005, 0, 0}},
		--[[15]] {name = "Justin", price = 1000, shader = "sailor_male_14", attachment = {"head", 0.00, 0.02, 0.005, 0, 0, 0}},
		--[[16]] {name = "Jason", price = 1000, shader = "sailor_male_15", attachment = {"head", 0.00, 0.02, 0.005, 0, 0, 0}},
		--[[17]] {name = "George", price = 1000, shader = "sailor_male_16", attachment = {"head", 0.00, 0.02, 0.005, 0, 0, 0}},
		--[[18]] {name = "Anthony", price = 1000, shader = "sailor_male_17", attachment = {"head", 0.00, 0.02, 0.005, 0, 0, 0}},
		--[[19]] {name = "Thomas", price = 1000, shader = "sailor_male_18", attachment = {"head", 0.00, 0.02, 0.005, 0, 0, 0}},
		--[[20]] {name = "Joseph", price = 1000, shader = "sailor_male_19", attachment = {"head", 0.00, 0.015, 0.005, 0, 0, 0}},
		--[[21]] {name = "Michael", price = 1000, shader = "sailor_male_20", attachment = {"head", 0.00, 0.012, 0.005, 0, 0, 0}},
		--[[22]] {name = "Robert", price = 1000, shader = "sailor_male_21", attachment = {"head", 0.00, 0.015, 0.005, 0, 0, 0}},
		--[[23]] {name = "James", price = 1000, shader = "sailor_male_22", attachment = {"head", 0.00, 0.015, 0.005, 0, 0, 0}},
		--[[24]] {name = "John", price = 1000, shader = "sailor_male_23", attachment = {"head", 0.00, 0.015, 0.005, 0, 0, 0}},
		--[[25]] {name = "Edward", price = 1000, shader = "sailor_male_24", attachment = {"head", 0.00, 0.0, 0.005, 0, 0, 0}},
		--[[26]] {name = "Isaac", price = 1000, shader = "sailor_male_25", attachment = {"head", 0.00, 0.0, 0.005, 0, 0, 0}},
		--[[27]] {name = "Mateo", price = 1000, shader = "sailor_male_26", attachment = {"head", 0.00, 0.0, 0.005, 0, 0, 0}},
		--[[28]] {name = "Roman", price = 1000, shader = "sailor_male_27", attachment = {"head", 0.00, 0.0, 0.005, 0, 0, 0}},
		--[[29]] {name = "Jesse", price = 1000, shader = "sailor_male_28", attachment = {"head", 0.00, 0.015, 0.005, 0, 0, 0}},
		--[[30]] {name = "Giovanni", price = 1000, shader = "sailor_male_29", attachment = {"head", 0.00, 0.0, 0.005, 0, 0, 0}},
		--[[31]] {name = "Dominic", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_male_30", attachment = {"head", 0.00, 0.015, 0.005, 0, 0, 0}},
		--[[32]] {name = "Max", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_male_31", attachment = {"head", 0.00, 0.0, 0.005, 0, 0, 0}},
		--[[33]] {name = "Charles", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_male_32", attachment = {"head", 0.00, 0.015, 0.005, 0, 0, 0}},
		--[[34]] {name = "Henry", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_male_33", attachment = {"head", 0.00, 0.015, 0.005, 0, 0, 0}},
		--[[35]] {name = "Nathan", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_male_34", attachment = {"head", 0.00, 0.015, 0.005, 0, 0, 0}},
		--[[36]] {name = "Adam", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_male_35", attachment = {"head", 0.00, 0.015, 0.005, 0, 0, 0}},
		--[[37]] {name = "Sebastian", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_male_36", attachment = {"head", 0.00, 0.015, 0.005, 0, 0, 0}},
		--[[38]] {name = "Blake", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_male_37", attachment = {"head", 0.00, 0.0, 0.005, 0, 0, 0}},
		--[[39]] {name = "Ryder", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_male_38", attachment = {"head", 0.00, 0.015, 0.005, 0, 0, 0}},
		--[[40]] {name = "Jordan", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_male_39", attachment = {"head", 0.00, 0.0, 0.005, 0, 0, 0}},
		--[[41]] {name = "Kaden", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_male_40", attachment = {"head", 0.00, 0.015, 0.005, 0, 0, 0}},
		--[[42]] {name = "Luke", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_male_41", attachment = {"head", 0.00, 0.015, 0.005, 0, 0, 0}},
		--[[43]] {name = "Dylan", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_male_42", attachment = {"head", 0.00, 0.0, 0.005, 0, 0, 0}},
		--[[44]] {name = "Miles", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_male_43", attachment = {"head", 0.00, 0.013, 0.005, 0, 0, 0}},
		--[[45]] {name = "Tonny", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_male_44", attachment = {"head", 0.00, 0.013, 0.005, 0, 0, 0}},
		--[[46]] {name = "locs", price = 1000, acl_vip = {"Everyone"}, shader = "cossi_male_46", attachment = {"head", 0.129, 0.026, 0.00, 180, 90, 0}},

		},
		["female"] = {
		--[[1]]  {name = "Remove", price = 0, attachment = {"head", 0, 0, 0, 0, 0, 0}},
		--[[2]]  {name = "Valéria", price = 1000, shader = "sailor_female_1", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[3]]  {name = "Madison", price = 1000, shader = "sailor_female_2", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, -5}},
		--[[4]]  {name = "Harper", price = 1000, shader = "sailor_female_3", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[5]]  {name = "Avery", price = 1000, shader = "sailor_female_57", attachment = {"head", 0.0, -0.02, 0.005, 0, 0, 0}},
		--[[6]]  {name = "Channel", price = 1000, shader = "sailor_female_4", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[8]]  {name = "Savannah", price = 1000, shader = "sailor_female_6", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[9]]  {name = "Brooklyn", price = 1000, shader = "sailor_female_7", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[10]] {name = "Piper", price = 1000, shader = "sailor_female_8", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[11]] {name = "Riley", price = 1000, shader = "sailor_female_9", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[12]] {name = "Sadie", price = 1000, shader = "sailor_female_10", attachment = {"head",0.0, 0.0, 0.005, 0, 0, 0}},
		--[[13]] {name = "Quinn", price = 1000, shader = "sailor_female_11", attachment = {"head",0.0, 0.0, 0.005, 0, 0, 0}},
		--[[14]] {name = "Tessa", price = 1000, shader = "sailor_female_12", attachment = {"head",0.0, 0.0, 0.005, 0, 0, 0}},
		--[[15]] {name = "Dakota", price = 1000, shader = "sailor_female_13", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[16]] {name = "Sydney", price = 1000, shader = "sailor_female_14", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[17]] {name = "Payton", price = 1000, shader = "sailor_female_15", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[18]] {name = "Taylor", price = 1000, shader = "sailor_female_16", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[19]] {name = "Willow", price = 1000, shader = "sailor_female_17", attachment = {"head", 0.0, 0.0, 0.006, 0, 0, 0}},
		--[[20]] {name = "Zoe", price = 1000, shader = "sailor_female_18", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[21]] {name = "Lila", price = 1000, shader = "sailor_female_19", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[22]] {name = "Emerson", price = 1000, shader = "sailor_female_20", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[23]] {name = "Sienna", price = 1000, shader = "sailor_female_21", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[24]] {name = "Addie", price = 1000, shader = "sailor_female_22", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[25]] {name = "Kinsley", price = 1000, shader = "sailor_female_23", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 00}},
		--[[26]] {name = "Mia", price = 1000, shader = "sailor_female_24", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[27]] {name = "Charley", price = 1000, shader = "sailor_female_25", attachment = {"head",0.0, 0.0, 0.005, 0, 0, 0}},
		--[[28]] {name = "Adeline", price = 1000, shader = "sailor_female_26", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[29]] {name = "Gracie", price = 1000, shader = "sailor_female_27", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[30]] {name = "Bailey", price = 1000, shader = "sailor_female_28", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[31]] {name = "Alaina", price = 1000, shader = "sailor_female_29", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[32]] {name = "Ember", price = 1000, shader = "sailor_female_30", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[33]] {name = "Everly", price = 1000, shader = "sailor_female_31", attachment = {"head", 0.0, 0.0, 0.004, 0, 0, 0}},
		--[[34]] {name = "Pixie", price = 1000, shader = "sailor_female_32", attachment = {"head",0.0, 0.0, 0.007, 0, 0, 0}},
		--[[35]] {name = "Lyric", price = 1000, shader = "sailor_female_33", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[36]] {name = "Cora", price = 1000, shader = "sailor_female_34", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[37]] {name = "Kiera", price = 1000, shader = "sailor_female_35", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[38]] {name = "Noelle", price = 1000, shader = "sailor_female_36", attachment = {"head", 0.022, 0.015, 0.005, 0, 0, 0}},
		--[[39]] {name = "Jill", price = 1000, shader = "sailor_female_37", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[40]] {name = "Ashley", price = 1000, shader = "sailor_female_38", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[41]] {name = "Rylie", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_female_39", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[42]] {name = "Marilyn", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_female_40", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[43]] {name = "Londyn", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_female_41", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[44]] {name = "Poppy", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_female_42", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[45]] {name = "Winter", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_female_43", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[46]] {name = "Josie", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_female_44", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[47]] {name = "Aria", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_female_45", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[48]] {name = "Blair", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_female_46", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[49]] {name = "Freya", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_female_47", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[50]] {name = "Brielle", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_female_48", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[51]] {name = "Maeve", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_female_49", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[52]] {name = "Malia", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_female_50", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[53]] {name = "Talia", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_female_51", attachment = {"head",0.0, 0.0, 0.005, 0, 0, 0}},
		--[[54]] {name = "Anya", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_female_52", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[55]] {name = "Celine", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_female_53", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[56]] {name = "Seraphina", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_female_54", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[57]] {name = "Emberly", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_female_55", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[58]] {name = "Kim", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_female_56", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[59]] {name = "Brenda", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_female_58", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}},
		--[[60]] {name = "Miranda", price = 1000, acl_vip = {"Everyone"}, shader = "sailor_female_59", attachment = {"head", 0.0, 0.0, 0.005, 0, 0, 0}}
		}
	}
}

Text_Barber = {
	["notify"] = {
		["notify_remove"] = "Te has quedado sin el peinado personalizado.",
		["notify_buy"] = "Has cambiado el peinado correctamente.",
		["notify_value"] = "No tienes suficiente dinero (efectivo + banco).",
		["notify_nonexist"] = "Este peinado no existe.",
		["notify_hidden"] = "Has ocultado el cabello.",
		["notify_unhidden"] = "Has vuelto a mostrar el cabello.",
		["notify_already_hidden"] = "Tu cabello ya está oculto.",
		["notify_no_accessory"] = "No tienes un accesorio equipado.",
	},
	["text"] = {
		-- Misma convención que crp_clotheshop → c_core (botón E + texto a la derecha).
		["hint_marker_c_core"] = "E     Abrir peluquería",
		--- Barra inferior estilo crp_clotheshop (`class.bindE`); %s = tecla (p. ej. E).
		["hint_bind_bar"] = "[%s] Peluquería",
		--- Texto sobre el cilindro con `dx_world_markers` (si `Config.WorldMarkers.Label` está vacío se usa esto).
		["world_marker_label"] = "Peluquería",
		["text_open"] = "Pulsa la tecla para abrir la peluquería:",
		["text_close"] = "Pulsa la tecla para cerrar el menú:",
		["text_rotate"] = "Para girar el personaje usa",
	},
	["cash"] = {
		["value_symbol"] = "$",
	},
}

--- crp_notify exporta AddInfo / AddError / AddSuccess (PascalCase), no `addBox`.
InfoboxMessage = function(elem, text, typ)
	typ = typ or "info"
	text = tostring(text or "")
	local notifyRes = getResourceFromName("crp_notify")
	local ex = notifyRes and getResourceState(notifyRes) == "running" and exports.crp_notify
	local title = "Barbería"
	local function fallback()
		if localPlayer then
			outputChatBox("[Barber] " .. text, 200, 200, 255)
		elseif isElement(elem) and getElementType(elem) == "player" then
			outputChatBox("[Barber] " .. text, elem, 255, 200, 100)
		end
	end
	if not ex then
		fallback()
		return false
	end
	local ok = pcall(function()
		if localPlayer then
			local p = localPlayer
			if typ == "error" and ex.AddError then
				ex:AddError(p, title, text)
			elseif typ == "success" and ex.AddSuccess then
				ex:AddSuccess(p, title, text)
			elseif typ == "warning" and ex.AddWarning then
				ex:AddWarning(p, title, text)
			elseif ex.AddInfo then
				ex:AddInfo(p, title, text)
			else
				fallback()
			end
		else
			if not isElement(elem) or getElementType(elem) ~= "player" then
				return
			end
			if typ == "error" and ex.AddError then
				ex:AddError(elem, title, text)
			elseif typ == "success" and ex.AddSuccess then
				ex:AddSuccess(elem, title, text)
			elseif typ == "warning" and ex.AddWarning then
				ex:AddWarning(elem, title, text)
			elseif ex.AddInfo then
				ex:AddInfo(elem, title, text)
			else
				fallback()
			end
		end
	end)
	if not ok then
		fallback()
	end
	return ok
end