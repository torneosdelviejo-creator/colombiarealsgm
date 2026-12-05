addEvent("ArmasEspalda.saveOffsets", true)

local function upsertWeapon(root, id, x, y, z, rx, ry, rz)
	local found
	for _, node in ipairs(xmlNodeGetChildren(root) or {}) do
		if tonumber(xmlNodeGetAttribute(node, "id")) == id then
			found = node
			break
		end
	end
	if not found then
		found = xmlCreateChild(root, "weapon")
		xmlNodeSetAttribute(found, "id", tostring(id))
	end
	xmlNodeSetAttribute(found, "x", string.format("%.4f", x))
	xmlNodeSetAttribute(found, "y", string.format("%.4f", y))
	xmlNodeSetAttribute(found, "z", string.format("%.4f", z))
	xmlNodeSetAttribute(found, "rx", string.format("%.2f", rx))
	xmlNodeSetAttribute(found, "ry", string.format("%.2f", ry))
	xmlNodeSetAttribute(found, "rz", string.format("%.2f", rz))
end

addEventHandler("ArmasEspalda.saveOffsets", root, function(weaponId, x, y, z, rx, ry, rz)
	if source ~= client then return end
	weaponId = tonumber(weaponId)
	if weaponId ~= 30 and weaponId ~= 31 then return end
	local xml = xmlLoadFile((EspaldaRoot or "") .. "offsets.xml")
	if not xml then
		xml = xmlCreateFile((EspaldaRoot or "") .. "offsets.xml", "offsets")
	end
	if not xml then
		outputChatBox("[Espalda] No se pudo guardar offsets.xml", client, 255, 80, 80)
		return
	end
	upsertWeapon(xml, weaponId, tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0, tonumber(rx) or 0, tonumber(ry) or 0, tonumber(rz) or 0)
	xmlSaveFile(xml)
	xmlUnloadFile(xml)
	outputChatBox("[Espalda] Guardado en offsets.xml (queda para el próximo restart).", client, 80, 180, 255)
end)
