--[[
  Descarga DFF/TXD de IDs custom (80026+). newmodels_red hace el replace.
  No uses fileOpen ni engineReplaceModel aquí.
]]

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

local function filesFor(model)
	local c = cfg()
	if c.files and c.files[model] then
		return c.files[model].txd, c.files[model].dff
	end
	return nil, nil
end

local function allowed(model)
	local c = cfg()
	return c.files and c.files[model] ~= nil
end

local function fileKey(name)
	name = tostring(name or "")
	name = name:gsub("^:[^/\\]+[/\\]", "")
	name = name:gsub("\\", "/")
	return name
end

local function notify(model, on, ok, reason)
	triggerEvent("vehmods:clientState", localPlayer, resName(), model, on == true, ok ~= false)
	local hub = getResourceFromName("crp_vehmods")
	if hub and getResourceState(hub) == "running" then
		triggerServerEvent("vehmods:done", localPlayer, resName(), model, on == true, ok ~= false)
	end
	if ok == false then
		outputChatBox("[Mods] No se pudo cargar " .. tostring(model) .. (reason and (" — " .. reason) or ""), 255, 80, 80)
	elseif on == true then
		outputChatBox("[Mods] " .. tostring(model) .. " listo. Ya puedes usarlo / spawnearlo.", 80, 220, 130)
	end
end

local function setAllowed(model, on)
	triggerEvent("newmodels_red:internal:setModelAllowed", localPlayer, model, on == true)
end

local function pingNewmodels(model)
	setAllowed(model, true)
	triggerEvent("newmodels_red:internal:onModelFilesReady", localPlayer, model)
	for _, veh in ipairs(getElementsByType("vehicle", root, true)) do
		if tonumber(getElementModel(veh)) == model then
			triggerEvent("newmodels_red:setElementCustomModel", veh, model)
		end
	end
end

local function clearPending(model)
	local job = pending[model]
	if job and isTimer(job.timeout) then
		killTimer(job.timeout)
	end
	pending[model] = nil
end

local function finishOk(model)
	clearPending(model)
	loaded[model] = true
	notify(model, true, true)
	pingNewmodels(model)
	setTimer(function()
		pingNewmodels(model)
	end, 400, 1)
	setTimer(function()
		pingNewmodels(model)
	end, 1200, 1)
end

local function markFlag(model, flag)
	local job = pending[model]
	if not job then
		return
	end
	job[flag] = true
	if job.txd and job.dff then
		finishOk(model)
	end
end

local function queueDownload(model, path, flag)
	if fileExists(path) then
		markFlag(model, flag)
		return
	end
	waitFile[fileKey(path)] = { model = model, flag = flag, path = path }
	downloadFile(path)
end

local function startLoad(model)
	model = tonumber(model)
	if not model or not allowed(model) then
		return
	end
	local txdPath, dffPath = filesFor(model)
	if not txdPath or not dffPath then
		notify(model, false, false, "sin archivos en config")
		return
	end
	if loaded[model] and fileExists(txdPath) and fileExists(dffPath) then
		notify(model, true, true)
		pingNewmodels(model)
		return
	end
	if pending[model] then
		return
	end

	pending[model] = {
		txd = false,
		dff = false,
		timeout = setTimer(function()
			if not pending[model] then
				return
			end
			if fileExists(txdPath) and fileExists(dffPath) then
				finishOk(model)
				return
			end
			clearPending(model)
			notify(model, false, false, "la descarga tardó demasiado. Reinicia crp_vehicle_models y vuelve a activar.")
		end, 25000, 1),
	}
	outputChatBox("[Mods] Descargando " .. tostring(model) .. "...", 240, 175, 40)
	queueDownload(model, txdPath, "txd")
	queueDownload(model, dffPath, "dff")
end

addEventHandler("onClientFileDownloadComplete", root, function(fileName, success)
	local key = fileKey(fileName)
	local wait = waitFile[key]
	if not wait then
		return
	end
	waitFile[key] = nil
	if not pending[wait.model] then
		return
	end
	if not success then
		clearPending(wait.model)
		notify(wait.model, false, false, "falló la descarga de " .. tostring(fileName))
		return
	end
	markFlag(wait.model, wait.flag)
end)

addEventHandler("vehmods:packLoad", root, function(model)
	model = tonumber(model)
	if not model or not allowed(model) then
		return
	end
	startLoad(model)
end)

addEventHandler("vehmods:packUnload", root, function(model)
	model = tonumber(model)
	if not model or not allowed(model) then
		return
	end
	loaded[model] = nil
	clearPending(model)
	setAllowed(model, false)
	notify(model, false, true)
end)

function vehmodsLoad(model)
	startLoad(tonumber(model))
	return true
end
