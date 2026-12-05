-- Inventario de armarios ahora usa crp_inventory (igual que mochila, maletero)
windows.mueble = {
	{
		type = "label",
		text = "Gestionar mueble",
		font = "bankgothic",
		alignX = "center",
	},
	{
		type = "pane",
		panes = { }
	},
}

-- Stubs para compatibilidad con meta.xml (ya no se usan, crp_inventory maneja todo)
function updateArmario() end
function updateInventarioArmario() end
