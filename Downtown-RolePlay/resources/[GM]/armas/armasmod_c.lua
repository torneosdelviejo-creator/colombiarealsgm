--[[
  Paquete de armas (mismo recurso que sonidos_c.lua → onClientPlayerWeaponFire).
  Los modelos/TXD (Deagle, MP5 táctico, Sniper) deben cargarse al iniciar el cliente;
  no van “al disparar”: si se mueven a otro recurso o se duplica el mismo modelId, el arma sale en blanco.
  MP5 arma ID 29 → modelId 353 (Armas/29.*). No volver a reemplazar 353 en Skinsrmas/mp5 u otro script.
]]
local function applyWeapon(txdPath, dffPath, modelId)
	local txd = engineLoadTXD(txdPath)
	if not txd then
		outputDebugString("[armas] TXD no cargó: " .. tostring(txdPath), 1)
		return
	end
	local dff = engineLoadDFF(dffPath, modelId)
	if not dff then
		destroyElement(txd)
		outputDebugString("[armas] DFF no cargó: " .. tostring(dffPath) .. " (modelo " .. modelId .. ")", 1)
		return
	end
	engineImportTXD(txd, modelId)
	engineReplaceModel(dff, modelId)
end

function CambiarTexturaArmas()
	-- Desert Eagle → USP Tactical (348)
	applyWeapon("Armas/24.txd", "Armas/24.dff", 348)

	-- MP5 táctico (353) — mismo mod que arma ID 29; no duplicar en otro recurso (p. ej. Skinsrmas/mp5)
	applyWeapon("Armas/29.txd", "Armas/29.dff", 353)

	-- Sniper con mirilla (358)
	applyWeapon("Armas/34.txd", "Armas/34.dff", 358)
end

addEventHandler("onClientResourceStart", resourceRoot, CambiarTexturaArmas)
