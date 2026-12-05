--[[
	Configuración Traspaso VIP (documento ítem 170).
	- vip_models: modelos GTA (getElementModel) que cuentan como vehículo VIP transferible con este trámite.
	  Añade o quita IDs según tu pack de autos.
]]
cfg_traspaso_vip = {
	item_id = 170,
	-- Costo fijo del trámite (se reparte según quién pague el traspaso)
	transfer_fee = 1000000000,
	min_vehicle_price = 1000,
	max_vehicle_price = 999999999999,
	-- Tiempo que tiene el comprador para confirmar o rechazar (ms). Si expira, se devuelve el documento al vendedor.
	confirm_timeout_ms = 120000,

	-- Quién paga el arancel del trámite (además del precio del vehículo que siempre paga el comprador)
	payer_modes = {
		seller = "seller", -- Yo (vendedor / conductor)
		buyer = "buyer", -- Comprador (copiloto)
		split = "split", -- Mitad y mitad
	},

	-- Modelos VIP permitidos para usar el documento (getElementModel del vehículo)
	vip_models = {
		[496] = true,
		[424] = true,
		[415] = true,
		[411] = true,
		[458] = true,
		[561] = true,
		[550] = true,
		[451] = true,
		[494] = true,
		[496] = true,
		[492] = true,
		[517] = true,
		[429] = true,
	},

	-- Paleta alineada con crp_inventory (settings.lua)
	ui = {
		accent = { 255, 42, 42 },
		bg_main = 18,
		bg_panel = 30,
		slot_hover = 42,
		text_secondary = { 189, 189, 189 },
	},
}
