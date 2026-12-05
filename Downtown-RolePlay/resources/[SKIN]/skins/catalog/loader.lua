--[[
  CRP-SKINS - Catálogos pcrypt en cadena
  Consolidado desde [VIP] y [FACCIONES]
]]

local decrypt27 = pDecrypt

local catalog27 = {
	{ "xRANDY.txd.pcrypt", 27 },
	{ "xRANDY.dff.pcrypt", 27 },
}

local catalog91 = {
	{ "SuperRANDY.txd.pcrypt", 91 },
	{ "SuperRANDY.dff.pcrypt", 91 },
}

-- GangA: model 52 (51 lo usa SkinHalowweb en modelosPack); la key sigue en catalog/51
local catalog51 = {
	{ "GangA.txd.pcrypt", 52 },
	{ "GangA.dff.pcrypt", 52 },
}

-- [FACCIONES] 203-clan-villa-aurea
local catalog_203 = {
	{ "byzample.txd.pcrypt", 203 },
	{ "byzample.dff.pcrypt", 203 },
}

-- [FACCIONES] 248-extraditable
local catalog_248 = {
	{ "HHH.txd.pcrypt", 248 },
	{ "Encapuchhh.dff.pcrypt", 248 },
}

-- [VIP] 252-simon-marin
local catalog_252 = {
	{ "SkinNegro.txd.pcrypt", 252 },
	{ "SkinNegraaa.dff.pcrypt", 252 },
}

-- [VIP] 30-sebastian-miller
local catalog_30 = {
	{ "FloWn.txd.pcrypt", 30 },
	{ "GorroN.dff.pcrypt", 30 },
}

-- [VIP] 48-UNSEFULL-CHOCOCONO
local catalog_48 = {
	{ "48-UNSEFULL-CHOCOCONO_xRANDY.txd.pcrypt", 48 },
	{ "48-UNSEFULL-CHOCOCONO_xRANDY.dff.pcrypt", 48 },
}



-- [VIP] 72-lil
local catalog_72 = {
	{ "BlackAll.txd.pcrypt", 72 },
	{ "BlackAll.dff.pcrypt", 72 },
}

-- [SKIN] 105-uniforme-preso -> model 45
local catalog_45 = {
	{ "preso45.txd.pcrypt", 45 },
	{ "preso45.dff.pcrypt", 45 },
}

local function applyModel(file, data, model)
	if type(data) ~= "string" or #data == 0 then
		outputDebugString("[SKINS] Descifrado vacío: " .. tostring(file), 1)
		return false
	end
	local ext = file:match("^.+(%..+)%..+$")
	if ext == ".dff" then
		-- Parche rápido: Struct size con high-bits (0x01xxxxxx) -> 12
		if #data >= 20 and data:byte(1) == 0x10 and data:byte(20) ~= 0 then
			data = data:sub(1, 16) .. string.char(12, 0, 0, 0) .. data:sub(21)
		end
		local dff = engineLoadDFF(data)
		if not dff then
			outputDebugString("[SKINS] DFF corrupto tras descifrar: " .. tostring(file) .. " model=" .. tostring(model), 1)
			return false
		end
		if not engineReplaceModel(dff, model) then
			dff = engineLoadDFF(data)
			if not (dff and engineReplaceModel(dff, model, true)) then
				outputDebugString("[SKINS] Replace pcrypt fallo: " .. tostring(file) .. " model=" .. tostring(model), 1)
				return false
			end
		end
	elseif ext == ".txd" then
		local txd = engineLoadTXD(data)
		if not txd then
			outputDebugString("[SKINS] TXD corrupto tras descifrar: " .. tostring(file) .. " model=" .. tostring(model), 1)
			return false
		end
		engineImportTXD(txd, model)
	elseif ext == ".col" then
		local col = engineLoadCOL(data)
		if col then engineReplaceCOL(col, model) end
	end
	return true
end

local function loadPcryptFiles(decryptFn, files, label, onDone)
	local index = 1
	local function step()
		local entry = files[index]
		if not entry then
			outputDebugString("[SKINS] Catálogo " .. label .. " listo.", 3)
			if onDone then onDone() end
			return
		end
		local file, model = entry[1], entry[2]
		decryptFn(file, function(data)
			applyModel(file, data, model)
			index = index + 1
			step()
		end)
	end
	step()
end

local function activateKeyFromCatalog(catalogId)
	local path = "catalog/" .. catalogId .. "/key.pcrypt"
	local fh = fileOpen(path)
	if not fh then return false, "no se pudo abrir " .. path end
	local data = fileRead(fh, fileGetSize(fh))
	fileClose(fh)
	if type(data) ~= "string" or #data == 0 then return false, "key vacía" end
	local chunk, err = loadstring(data, "@" .. path)
	if not chunk then return false, err end
	chunk()
	return true
end

local function startCatalog(catalogId, files, onDone)
	local ok, err = activateKeyFromCatalog(catalogId)
	if not ok then
		outputDebugString("[SKINS] Catálogo " .. tostring(catalogId) .. " omitido: " .. tostring(err), 1)
		if onDone then onDone() end
		return
	end
	loadPcryptFiles(pDecrypt, files, tostring(catalogId), onDone)
end

local function startChain_248()
	-- Encapuchhh.dff.pcrypt descifra a DFF inválido (engineLoadDFF corrupt).
	-- Reactivar cuando tengas un DFF/pcrypt bueno para model 248.
	outputDebugString("[SKINS] Catálogo 248 omitido: Encapuchhh.dff.pcrypt inválido tras descifrar.", 2)
end
local function startChain_203()
	startCatalog(203, catalog_203, startChain_248)
end
local function startChain_45()
	startCatalog(45, catalog_45, startChain_203)
end
local function startChain_72()
	startCatalog(72, catalog_72, startChain_45)
end

local function startChain_48()
	startCatalog(48, catalog_48, startChain_72)
end
local function startChain_30()
	startCatalog(30, catalog_30, startChain_48)
end
local function startChain_252()
	startCatalog(252, catalog_252, startChain_30)
end
local function startChain_51()
	startCatalog(51, catalog51, startChain_252)
end
local function startChain_91()
	startCatalog(91, catalog91, startChain_51)
end
local function startChain_27()
	startChain_91()
end
loadPcryptFiles(decrypt27, catalog27, "27", startChain_27)
