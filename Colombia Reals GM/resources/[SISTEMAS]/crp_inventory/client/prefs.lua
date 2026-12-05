-- Preferencias de layout del inventario (cliente, XML)

local XML_PATH = "layout_prefs.xml"

local function normalizeLayout(mode)
	if type(mode) ~= "string" then
		return "center"
	end
	mode = mode:gsub("^%s+", ""):gsub("%s+$", "")
	if mode == "center" or mode == "vertical_right" then
		return mode
	end
	return "center"
end

-- exports con ":" pasan la tabla exports como 1er arg
local function pickMode(a, b)
	if type(a) == "string" then
		return a
	end
	if type(b) == "string" then
		return b
	end
	return nil
end

local function saveLayoutPrefs()
	local xml = xmlLoadFile(XML_PATH)
	if not xml then
		xml = xmlCreateFile(XML_PATH, "inventory_layout")
	end
	if not xml then
		outputDebugString("[crp_inventory] No se pudo crear layout_prefs.xml", 2)
		return false
	end
	local node = xmlFindChild(xml, "layout", 0)
	if not node then
		node = xmlCreateChild(xml, "layout")
	end
	xmlNodeSetValue(node, tostring(settings.ui_layout or "center"))
	xmlSaveFile(xml)
	xmlUnloadFile(xml)
	return true
end

local function loadLayoutPrefs()
	local xml = xmlLoadFile(XML_PATH)
	if not xml then
		return
	end
	local node = xmlFindChild(xml, "layout", 0)
	if node then
		settings.ui_layout = normalizeLayout(xmlNodeGetValue(node))
	end
	xmlUnloadFile(xml)
end

local function refreshInventoryLayout()
	if type(UpdateInventoryLayout) == "function" then
		UpdateInventoryLayout()
	end
	triggerEvent("crp_inventory:onLayoutPrefChanged", localPlayer)
end

function getInventoryLayoutPrefs(...)
	-- ignore export self
	return {
		layout = normalizeLayout(settings and settings.ui_layout),
		options = {
			{ id = "center", label = "Clásico (centro)", desc = "Centrado; con maletero lado a lado" },
			{ id = "vertical_right", label = "Vertical (derecha)", desc = "Debajo del HUD, paneles apilados" },
		},
	}
end

function setInventoryLayoutMode(a, b)
	local mode = normalizeLayout(pickMode(a, b))
	if not settings then
		return false
	end
	settings.ui_layout = mode
	saveLayoutPrefs()
	refreshInventoryLayout()
	return true, mode
end

function resetInventoryLayoutPrefs(...)
	settings.ui_layout = "center"
	saveLayoutPrefs()
	refreshInventoryLayout()
	return true, "center"
end

-- Evento directo (PanelAyuda) — no depende de exports
addEvent("crp_inventory:setLayoutMode", false)
addEventHandler("crp_inventory:setLayoutMode", root, function(mode)
	setInventoryLayoutMode(mode)
end)

addEvent("crp_inventory:resetLayoutMode", false)
addEventHandler("crp_inventory:resetLayoutMode", root, function()
	resetInventoryLayoutPrefs()
end)

addEvent("crp_inventory:requestLayoutPrefs", false)
addEventHandler("crp_inventory:requestLayoutPrefs", root, function()
	triggerEvent("crp_inventory:layoutPrefs", source, getInventoryLayoutPrefs())
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	loadLayoutPrefs()
	setTimer(function()
		refreshInventoryLayout()
	end, 50, 1)
end)

loadLayoutPrefs()
