--[[ Loader perezoso. Descarga el DFF/TXD solo al activar. ]]

addEvent("vehmods:packLoad", true)
addEvent("vehmods:packUnload", true)

local loaded = {}
local pending = {}
local waitFile = {}

local function cfg()
	return VehModsPackCfg or {}
end

local function resName()
	return getResourceName(getThisResource())
end

local function notify(model, on, ok, reason)
	triggerEvent("vehmods:clientState", localPlayer, resName(), model, on == true, ok ~= false)
	local hub = getResourceFromName("crp_vehmods")
	if hub and getResourceState(hub) == "running" then
		triggerServerEvent("vehmods:done", localPlayer, resName(), model, on == true, ok ~= false)
	end
	if ok == false then
		outputChatBox("[Mods] No se pudo cargar el modelo " .. tostring(model) .. (reason and (" — " .. reason) or ""), 255, 80, 80)
		outputDebugString("[vehmods] " .. resName() .. " modelo " .. tostring(model) .. " falló: " .. tostring(reason), 2)
	end
end

local function filesFor(model)
	local c = cfg()
	if c.files and c.files[model] then
		return c.files[model].txd, c.files[model].dff
	end
	return "models/" .. model .. ".txd", "models/" .. model .. ".dff"
end

local function allowed(model)
	local c = cfg()
	if c.files and c.files[model] then
		return true
	end
	local list = c.models
	if type(list) ~= "table" then
		return false
	end
	for i = 1, #list do
		if list[i] == model then
			return true
		end
	end
	return false
end

local function validPath(path)
	return type(path) == "string"
		and #path >= 5
		and #path < 90
		and not path:find("%.%.", 1, true)
		and not path:find(":", 1, true)
		and (path:sub(-4) == ".txd" or path:sub(-4) == ".dff")
end

local function fileKey(name)
	name = tostring(name or "")
	name = name:gsub("^:[^/\\]+[/\\]", "")
	name = name:gsub("\\", "/")
	return name
end

local function patchDff(data)
	if type(data) ~= "string" or #data < 20 then
		return data
	end
	if data:byte(1) == 0x10 and data:byte(20) ~= 0 then
		data = data:sub(1, 16) .. string.char(12, 0, 0, 0) .. data:sub(21)
	end
	return data
end

local function readAll(path)
	local fh = fileOpen(path, true)
	if not fh then
		fh = fileOpen(":" .. resName() .. "/" .. path, true)
	end
	if not fh then
		return nil
	end
	local size = fileGetSize(fh) or 0
	local data = size > 0 and fileRead(fh, size) or nil
	fileClose(fh)
	if type(data) == "string" and #data > 32 then
		return data
	end
	return nil
end

local function hasLocalFile(path)
	local fh = fileOpen(path, true)
	if not fh then
		fh = fileOpen(":" .. resName() .. "/" .. path, true)
	end
	if not fh then
		return false
	end
	local size = fileGetSize(fh) or 0
	fileClose(fh)
	return size > 32
end

local function unloadModel(model)
	pending[model] = nil
	if cfg().downloadOnly then
		loaded[model] = nil
		return
	end
	local slot = loaded[model]
	loaded[model] = nil
	pcall(engineRestoreModel, model)
	if slot then
		if isElement(slot.dff) then
			destroyElement(slot.dff)
		end
		if isElement(slot.txd) then
			destroyElement(slot.txd)
		end
	end
	pcall(engineRestoreModel, model)
end

local function applyModel(model)
	local txdPath, dffPath = filesFor(model)
	if not validPath(txdPath) or not validPath(dffPath) then
		notify(model, false, false, "ruta inválida")
		return
	end
	unloadModel(model)
	if cfg().downloadOnly then
		if hasLocalFile(txdPath) and hasLocalFile(dffPath) then
			loaded[model] = { downloaded = true }
			notify(model, true, true)
			return
		end
		notify(model, false, false, "archivos no listos")
		return
	end

	local txd = engineLoadTXD(txdPath)
	if not txd then
		local rawTxd = readAll(txdPath)
		if rawTxd then
			txd = engineLoadTXD(rawTxd)
		end
	end
	if txd then
		engineImportTXD(txd, model)
	end

	local dff
	local rawDff = readAll(dffPath)
	if rawDff then
		if cfg().patch then
			rawDff = patchDff(rawDff)
		end
		dff = engineLoadDFF(rawDff, model)
		if not dff then
			dff = engineLoadDFF(patchDff(rawDff), model)
		end
		if not dff then
			dff = engineLoadDFF(rawDff)
		end
	end
	if not dff then
		dff = engineLoadDFF(dffPath, model)
	end
	if not dff then
		dff = engineLoadDFF(dffPath)
	end

	if dff then
		if not engineReplaceModel(dff, model) then
			engineReplaceModel(dff, model, true)
		end
		loaded[model] = { txd = txd, dff = dff }
		notify(model, true, true)
		return
	end
	if isElement(txd) then
		destroyElement(txd)
	end
	local why = "DFF no cargó"
	if not hasLocalFile(txdPath) then
		why = "falta TXD (no se descargó)"
	elseif not hasLocalFile(dffPath) then
		why = "falta DFF (no se descargó)"
	end
	notify(model, false, false, why)
end

local function tryFinish(model)
	local job = pending[model]
	if not job or not job.txd or not job.dff then
		return
	end
	pending[model] = nil
	setTimer(function()
		applyModel(model)
	end, 50, 1)
end

local function queueFile(model, path, flag)
	if hasLocalFile(path) then
		local job = pending[model]
		if job then
			job[flag] = true
		end
		tryFinish(model)
		return
	end
	waitFile[fileKey(path)] = { model = model, flag = flag, path = path }
	local ok = downloadFile(path)
	if not ok then
		setTimer(function()
			if hasLocalFile(path) then
				local job = pending[model]
				if job then
					job[flag] = true
					tryFinish(model)
				end
				return
			end
			pending[model] = nil
			notify(model, false, false, "downloadFile falló: " .. path)
		end, 250, 1)
	end
end

local function startLoad(model)
	if loaded[model] then
		notify(model, true, true)
		return
	end
	if pending[model] then
		notify(model, true, true)
		return
	end
	local txdPath, dffPath = filesFor(model)
	if not validPath(txdPath) or not validPath(dffPath) then
		notify(model, false, false, "ruta inválida")
		return
	end
	pending[model] = { txd = false, dff = false }
	queueFile(model, txdPath, "txd")
	queueFile(model, dffPath, "dff")
end

addEventHandler("onClientFileDownloadComplete", root, function(fileName, success)
	local wait = waitFile[fileKey(fileName)] or waitFile[tostring(fileName)]
	if not wait then
		return
	end
	waitFile[fileKey(fileName)] = nil
	waitFile[tostring(fileName)] = nil
	local job = pending[wait.model]
	if not job then
		return
	end
	if not success then
		pending[wait.model] = nil
		notify(wait.model, false, false, "descarga fallida: " .. tostring(fileName))
		return
	end
	job[wait.flag] = true
	tryFinish(wait.model)
end)

local function onPackLoad(model)
	model = tonumber(model)
	if not model then
		return
	end
	if not allowed(model) then
		notify(model, false, false, "modelo no está en este pack")
		return
	end
	startLoad(model)
end

addEventHandler("vehmods:packLoad", root, function(model)
	if source ~= resourceRoot then
		return
	end
	onPackLoad(model)
end)

addEventHandler("vehmods:packUnload", root, function(model)
	model = tonumber(model)
	if not model or not allowed(model) then
		return
	end
	unloadModel(model)
	notify(model, false, true)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	for model in pairs(loaded) do
		unloadModel(model)
	end
end)

function vehmodsLoad(model)
	onPackLoad(model)
	return true
end
