local CFG = CocinaPollo
local SAVE = "layout.xml"
local editor = {}
local preview = {}

local ITEMS = {
	{ id = "inicio", label = "Inicio (marker)" },
	{ id = "picar", label = "Puesto de picar" },
	{ id = "pollo", label = "Pollo crudo" },
	{ id = "horno", label = "Horno" },
	{ id = "hornoStand", label = "Puesto del horno" },
	{ id = "salsa1", label = "Salsa 1" },
	{ id = "salsa2", label = "Salsa 2" },
	{ id = "entrega", label = "Bandeja / entrega" },
	{ id = "humo", label = "Humo" },
	{ id = "manos", label = "Bandeja en manos" },
	{ id = "pedidoMesa", label = "Pedido en mesa" },
}

local function isStaff(player)
	if not isElement(player) then
		return false
	end
	if getElementData(player, "staffduty") or getElementData(player, "isAdmin") or getElementData(player, "admin") or getElementData(player, "staff") then
		return true
	end
	if hasObjectPermissionTo(player, "command.kick", false)
		or hasObjectPermissionTo(player, "command.ban", false)
		or hasObjectPermissionTo(player, "command.modchat", false)
		or hasObjectPermissionTo(player, "general.adminpanel", false)
	then
		return true
	end
	local acc = getPlayerAccount(player)
	if acc and not isGuestAccount(acc) then
		local name = "user." .. tostring(getAccountName(acc))
		for _, gName in ipairs({ "Admin", "Console", "SuperModerator", "Moderator", "Staff", "Developer" }) do
			local grp = aclGetGroup(gName)
			if grp and isObjectInACLGroup(name, grp) then
				return true
			end
		end
	end
	return false
end

local function chat(player, msg)
	outputChatBox("#F59E0B[Cocina] #FFFFFF" .. tostring(msg), player, 255, 255, 255, true)
end

local function destroyEl(el)
	if isElement(el) then
		destroyElement(el)
	end
end

local function nodeNum(node, attr, d)
	return tonumber(xmlNodeGetAttribute(node, attr)) or d
end

local function readXYZ(node)
	if not node then
		return nil
	end
	return {
		x = nodeNum(node, "x", 0),
		y = nodeNum(node, "y", 0),
		z = nodeNum(node, "z", 0),
		rx = nodeNum(node, "rx", 0),
		ry = nodeNum(node, "ry", 0),
		rz = nodeNum(node, "rz", nodeNum(node, "rot", 0)),
		rot = nodeNum(node, "rot", nodeNum(node, "rz", 0)),
		scale = nodeNum(node, "scale", 1),
		model = nodeNum(node, "model", nil),
	}
end

local function writeXYZ(parent, name, t)
	if type(t) ~= "table" then
		return
	end
	local n = xmlCreateChild(parent, name)
	xmlNodeSetAttribute(n, "x", string.format("%.6f", t.x or 0))
	xmlNodeSetAttribute(n, "y", string.format("%.6f", t.y or 0))
	xmlNodeSetAttribute(n, "z", string.format("%.6f", t.z or 0))
	if t.rx then xmlNodeSetAttribute(n, "rx", string.format("%.4f", t.rx)) end
	if t.ry then xmlNodeSetAttribute(n, "ry", string.format("%.4f", t.ry)) end
	if t.rz or t.rot then xmlNodeSetAttribute(n, "rz", string.format("%.4f", t.rz or t.rot or 0)) end
	if t.rot then xmlNodeSetAttribute(n, "rot", string.format("%.4f", t.rot)) end
	if t.scale then xmlNodeSetAttribute(n, "scale", string.format("%.3f", t.scale)) end
	if t.model then xmlNodeSetAttribute(n, "model", tostring(t.model)) end
end

local function loadLayoutFile()
	if not fileExists(SAVE) then
		return false
	end
	local xml = xmlLoadFile(SAVE)
	if not xml then
		return false
	end
	local pack = {
		inicio = readXYZ(xmlFindChild(xml, "inicio", 0)),
		picar = readXYZ(xmlFindChild(xml, "picar", 0)),
		pollo = readXYZ(xmlFindChild(xml, "pollo", 0)),
		salsa1 = readXYZ(xmlFindChild(xml, "salsa1", 0)),
		salsa2 = readXYZ(xmlFindChild(xml, "salsa2", 0)),
		entrega = readXYZ(xmlFindChild(xml, "entrega", 0)),
		humo = readXYZ(xmlFindChild(xml, "humo", 0)),
		horno = readXYZ(xmlFindChild(xml, "horno", 0)),
		hornoStand = readXYZ(xmlFindChild(xml, "hornoStand", 0)),
		manos = readXYZ(xmlFindChild(xml, "manos", 0)),
		pedidoMesa = readXYZ(xmlFindChild(xml, "pedidoMesa", 0)),
	}
	xmlUnloadFile(xml)
	CocinaPollo.apply(pack)
	return true
end

local function saveLayoutFile()
	if fileExists(SAVE) then
		fileDelete(SAVE)
	end
	local xml = xmlCreateFile(SAVE, "layout")
	if not xml then
		return false
	end
	local pack = CocinaPollo.pack()
	for _, key in ipairs({ "inicio", "picar", "pollo", "salsa1", "salsa2", "entrega", "humo", "horno", "hornoStand", "manos", "pedidoMesa" }) do
		writeXYZ(xml, key, pack[key])
	end
	xmlSaveFile(xml)
	xmlUnloadFile(xml)
	return true
end

local function broadcastLayout()
	triggerClientEvent(root, "crp_cocina_pollo:applyLayout", resourceRoot, CocinaPollo.pack())
	if CocinaPollo_refreshStartMarker then
		CocinaPollo_refreshStartMarker()
	end
	if CocinaPollo_refreshOvenMarker then
		CocinaPollo_refreshOvenMarker()
	end
	if CocinaPollo_spawnBottles then
		CocinaPollo_spawnBottles()
	end
end

local function destroyPreview()
	for k, el in pairs(preview) do
		if k ~= "salsa1" and k ~= "salsa2" then
			destroyEl(el)
		end
		preview[k] = nil
	end
end

local function spawnPreview(player)
	destroyPreview()
	local pack = CocinaPollo.pack()
	local bottles = CocinaPollo_getBottles and CocinaPollo_getBottles() or {}
	preview.salsa1 = bottles[1]
	preview.salsa2 = bottles[2]

	local p = pack.pollo
	preview.pollo = createObject(p.model or CFG.objects.chicken, p.x, p.y, p.z, p.rx or 0, p.ry or 0, p.rz or 0)
	if preview.pollo then
		setElementCollisionsEnabled(preview.pollo, false)
		setObjectScale(preview.pollo, p.scale or 1.05)
	end

	local e = pack.entrega
	preview.entrega = createObject(e.model or CFG.objects.cooked, e.x, e.y, e.z, e.rx or 0, e.ry or 0, e.rz or 0)
	if preview.entrega then
		setElementCollisionsEnabled(preview.entrega, false)
		setObjectScale(preview.entrega, e.scale or 1.0)
	end

	local st = pack.picar
	preview.picar = createObject(1238, st.x, st.y, st.z - 0.2, 0, 0, st.rot or 0)
	if preview.picar then
		setElementCollisionsEnabled(preview.picar, false)
		setObjectScale(preview.picar, 0.55)
	end

	local hs = pack.hornoStand
	preview.hornoStand = createObject(1238, hs.x, hs.y, hs.z - 0.2, 0, 0, hs.rot or 0)
	if preview.hornoStand then
		setElementCollisionsEnabled(preview.hornoStand, false)
		setObjectScale(preview.hornoStand, 0.45)
	end

	local ov = pack.horno
	preview.horno = createMarker(ov.x, ov.y, ov.z + 0.15, "corona", 0.45, 255, 140, 40, 180)

	local sm = pack.humo
	preview.humo = createMarker(sm.x, sm.y, sm.z, "corona", 0.35, 255, 120, 40, 140)

	local h = pack.manos
	preview.manos = createObject(e.model or CFG.objects.cooked, 0, 0, 0)
	if preview.manos and isElement(player) then
		setElementCollisionsEnabled(preview.manos, false)
		setObjectScale(preview.manos, e.scale or 1.0)
		attachElements(preview.manos, player, h.x, h.y, h.z, h.rx or 0, h.ry or 0, h.rz or 0)
	end

	local tm = pack.pedidoMesa
	if tm then
		preview.pedidoMesa = createObject(tm.model or CFG.objects.cooked, tm.x, tm.y, tm.z, tm.rx or 0, tm.ry or 0, tm.rz or 0)
		if preview.pedidoMesa then
			setElementCollisionsEnabled(preview.pedidoMesa, false)
			setObjectScale(preview.pedidoMesa, tm.scale or 0.9)
		end
	end
end

local function applyToWorld(id)
	local pack = CocinaPollo.pack()
	local t = pack[id]
	if not t then
		return
	end
	local el = preview[id]
	if id == "inicio" then
		if CocinaPollo_refreshStartMarker then
			CocinaPollo_refreshStartMarker()
		end
		return
	end
	if id == "horno" then
		if isElement(el) then
			setElementPosition(el, t.x, t.y, t.z + 0.15)
		end
		if CocinaPollo_refreshOvenMarker then
			CocinaPollo_refreshOvenMarker()
		end
		return
	end
	if id == "manos" then
		if isElement(el) then
			local owner
			for p, st in pairs(editor) do
				if st.on then
					owner = p
					break
				end
			end
			if isElement(owner) then
				detachElements(el)
				attachElements(el, owner, t.x, t.y, t.z, t.rx or 0, t.ry or 0, t.rz or 0)
			end
		end
		return
	end
	if id == "humo" then
		if isElement(el) then
			setElementPosition(el, t.x, t.y, t.z)
		end
		return
	end
	if not isElement(el) then
		return
	end
	if id == "picar" or id == "hornoStand" then
		setElementPosition(el, t.x, t.y, t.z - 0.2)
		setElementRotation(el, 0, 0, t.rot or 0)
		return
	end
	setElementPosition(el, t.x, t.y, t.z)
	setElementRotation(el, t.rx or 0, t.ry or 0, t.rz or t.rot or 0)
	if t.scale then
		setObjectScale(el, t.scale)
	end
	if t.model and getElementType(el) == "object" and getElementModel(el) ~= t.model then
		setElementModel(el, t.model)
	end
end

local function syncEditor(player)
	local st = editor[player]
	if not st or not isElement(player) then
		return
	end
	local item = ITEMS[st.sel] or ITEMS[1]
	triggerClientEvent(player, "crp_cocina_pollo:editorState", resourceRoot, {
		on = true,
		sel = item.id,
		label = item.label,
		step = st.step,
		pack = CocinaPollo.pack(),
		items = ITEMS,
	})
end

local function closeEditor(player, revert)
	local st = editor[player]
	if not st then
		return
	end
	destroyPreview()
	if revert and st.backup then
		CocinaPollo.apply(st.backup)
		broadcastLayout()
	elseif not revert then
		if CocinaPollo_spawnBottles then
			CocinaPollo_spawnBottles()
		end
		if CocinaPollo_refreshOvenMarker then
			CocinaPollo_refreshOvenMarker()
		end
	end
	editor[player] = nil
	if isElement(player) then
		triggerClientEvent(player, "crp_cocina_pollo:editorState", resourceRoot, { on = false })
	end
end

local function openEditor(player)
	for p, st in pairs(editor) do
		if st.on and p ~= player then
			closeEditor(p, false)
		end
	end
	editor[player] = {
		on = true,
		sel = 3,
		step = 0.02,
		rstep = 2,
		backup = CocinaPollo.pack(),
	}
	if CocinaPollo_spawnBottles then
		CocinaPollo_spawnBottles()
	end
	spawnPreview(player)
	syncEditor(player)
	chat(player, "Editor abierto. Objetos creados. /polloeditor help")
	return true
end

local function ensureOpen(player)
	if editor[player] and editor[player].on then
		return true
	end
	return openEditor(player)
end

local function mutateSelected(player, fn)
	if not ensureOpen(player) then
		return
	end
	local st = editor[player]
	local id = ITEMS[st.sel].id
	local pack = CocinaPollo.pack()
	pack[id] = pack[id] or {}
	fn(pack[id], st, id)
	CocinaPollo.apply(pack)
	if id == "salsa1" or id == "salsa2" then
		if CocinaPollo_spawnBottles then
			CocinaPollo_spawnBottles()
		end
		local bottles = CocinaPollo_getBottles and CocinaPollo_getBottles() or {}
		preview.salsa1 = bottles[1]
		preview.salsa2 = bottles[2]
	else
		applyToWorld(id)
	end
	syncEditor(player)
end

local ROT_IDS = { inicio = true, picar = true, hornoStand = true, humo = true }

local function handleEditor(player, cmd, a, b, c)
	if not isElement(player) then
		return
	end
	if not isStaff(player) then
		chat(player, "No tienes permiso de staff para el editor.")
		return
	end
	cmd = string.lower(tostring(cmd or ""))
	if cmd == "" or cmd == "toggle" or cmd == "abrir" then
		if editor[player] and editor[player].on then
			closeEditor(player, false)
			chat(player, "Editor cerrado. /polloeditor guardar si aún no salvaste.")
		else
			openEditor(player)
		end
		return
	end
	if cmd == "help" then
		ensureOpen(player)
		chat(player, "/polloeditor sel pollo|horno|salsa1|salsa2|entrega|picar|inicio|humo|manos|pedidoMesa")
		chat(player, "/polloeditor mover x altura norte  ·  girar rz  ·  modelo id")
		chat(player, "/polloeditor escala n  ·  paso n  ·  guardar  ·  cancelar")
		chat(player, "Teclas: Y subir · Z bajar · flechas piso · INS/DEL rot · TAB siguiente")
		return
	end
	if cmd == "lista" then
		ensureOpen(player)
		for i, it in ipairs(ITEMS) do
			chat(player, i .. ". " .. it.id .. " — " .. it.label)
		end
		return
	end

	ensureOpen(player)

	if cmd == "sel" or cmd == "select" then
		local name = string.lower(tostring(a or ""))
		for i, it in ipairs(ITEMS) do
			if it.id == name or tostring(i) == name then
				editor[player].sel = i
				syncEditor(player)
				chat(player, "Seleccionado: " .. it.label)
				return
			end
		end
		chat(player, "Objeto inválido. /polloeditor lista")
		return
	end
	if cmd == "next" or cmd == "sig" then
		editor[player].sel = (editor[player].sel % #ITEMS) + 1
		syncEditor(player)
		chat(player, "Seleccionado: " .. ITEMS[editor[player].sel].label)
		return
	end
	if cmd == "paso" then
		local n = tonumber(a)
		if not n then
			chat(player, "Uso: /polloeditor paso 0.02")
			return
		end
		editor[player].step = math.max(0.001, n)
		editor[player].rstep = math.max(0.5, n * 100)
		chat(player, "Paso: " .. editor[player].step)
		syncEditor(player)
		return
	end
	if cmd == "aqui" then
		local x, y, z = getElementPosition(player)
		local _, _, rz = getElementRotation(player)
		mutateSelected(player, function(t, st, id)
			if id == "manos" then
				return
			end
			t.x, t.y, t.z = x, y, z
			if ROT_IDS[id] then
				t.rot = rz
			else
				t.rz = rz
			end
		end)
		chat(player, "Objeto colocado en tu posición.")
		return
	end
	if cmd == "mover" then
		mutateSelected(player, function(t)
			t.x = (t.x or 0) + (tonumber(a) or 0)
			t.z = (t.z or 0) + (tonumber(b) or 0) + (tonumber(c) or 0)
		end)
		return
	end
	if cmd == "girar" then
		local rz = tonumber(a)
		if not rz then
			chat(player, "Uso: /polloeditor girar 90")
			return
		end
		mutateSelected(player, function(t, st, id)
			if ROT_IDS[id] then
				t.rot = (t.rot or 0) + rz
			else
				t.rz = (t.rz or 0) + rz
			end
		end)
		return
	end
	if cmd == "rot" then
		mutateSelected(player, function(t)
			if a then t.rx = tonumber(a) or t.rx end
			if b then t.ry = tonumber(b) or t.ry end
			if c then t.rz = tonumber(c) or t.rz end
		end)
		return
	end
	if cmd == "modelo" then
		local model = tonumber(a)
		if not model then
			chat(player, "Uso: /polloeditor modelo 2355")
			return
		end
		mutateSelected(player, function(t, st, id)
			if id == "pollo" or id == "salsa1" or id == "salsa2" or id == "entrega" or id == "pedidoMesa" then
				t.model = model
			end
		end)
		chat(player, "Modelo " .. model)
		return
	end
	if cmd == "escala" then
		local scv = tonumber(a)
		if not scv then
			chat(player, "Uso: /polloeditor escala 1.1")
			return
		end
		mutateSelected(player, function(t)
			t.scale = scv
		end)
		return
	end
	if cmd == "guardar" or cmd == "save" then
		if saveLayoutFile() then
			editor[player].backup = CocinaPollo.pack()
			broadcastLayout()
			spawnPreview(player)
			syncEditor(player)
			chat(player, "Layout guardado.")
		else
			chat(player, "No se pudo guardar layout.xml")
		end
		return
	end
	if cmd == "cancelar" or cmd == "cerrar" then
		closeEditor(player, cmd == "cancelar")
		chat(player, cmd == "cancelar" and "Cambios revertidos." or "Editor cerrado.")
		return
	end
	chat(player, "Comando desconocido. /polloeditor help")
end

addEventHandler("onResourceStart", resourceRoot, function()
	if loadLayoutFile() then
		broadcastLayout()
	end
end)

addEventHandler("onPlayerQuit", root, function()
	if editor[source] then
		closeEditor(source, true)
	end
end)

addEvent("crp_cocina_pollo:editorCmd", true)
addEventHandler("crp_cocina_pollo:editorCmd", resourceRoot, function(cmd, a, b, c)
	handleEditor(client, cmd, a, b, c)
end)

addEvent("crp_cocina_pollo:editorNudge", true)
addEventHandler("crp_cocina_pollo:editorNudge", resourceRoot, function(axis, dir)
	local player = client
	if not isStaff(player) or not editor[player] or not editor[player].on then
		return
	end
	axis = tostring(axis or "")
	dir = tonumber(dir) or 0
	mutateSelected(player, function(t, st, id)
		if axis == "scale" then
			t.scale = math.max(0.15, (tonumber(t.scale) or 1) + st.step * dir)
			return
		end
		if axis == "scale" then
			t.scale = math.max(0.15, (tonumber(t.scale) or 1) + st.step * dir)
			return
		end
		local step = (axis == "rx" or axis == "ry" or axis == "rz" or axis == "rot") and st.rstep or st.step
		if ROT_IDS[id] and axis == "rz" then
			axis = "rot"
		end
		t[axis] = (tonumber(t[axis]) or 0) + step * dir
	end)
end)

addEvent("crp_cocina_pollo:editorNext", true)
addEventHandler("crp_cocina_pollo:editorNext", resourceRoot, function()
	local player = client
	if not isStaff(player) or not editor[player] or not editor[player].on then
		return
	end
	editor[player].sel = (editor[player].sel % #ITEMS) + 1
	syncEditor(player)
end)
