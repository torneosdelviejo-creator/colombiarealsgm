--[[
	Carga un vehículo a la vez, por bloques.
	Si el TXD o el DFF no entran, se anota en debug y se sigue con el siguiente.
]]

local loaded = {}
local queue = {}
local waiting = nil
local busy = false
local stats = { ok = 0, skip = 0 }
local seen = {}

local function cfg()
	return VehBloques or {}
end

local function skip(block, model, why)
	stats.skip = stats.skip + 1
	outputDebugString("[crp_bloques] " .. tostring(block) .. " id " .. tostring(model) .. " omitido: " .. tostring(why), 2)
end

local function paths(block, model)
	local base = "bloques/" .. block .. "/" .. tostring(model)
	return base .. ".txd", base .. ".dff"
end

local function fileReady(path)
	if type(fileExists) ~= "function" or not fileExists(path) then
		return false
	end
	local fh = fileOpen(path, true)
	if not fh then
		return false
	end
	local size = fileGetSize(fh) or 0
	fileClose(fh)
	return size > 256
end

local function dropWaiting()
	if waiting and isTimer(waiting.timer) then
		killTimer(waiting.timer)
	end
	waiting = nil
end

local function release(model)
	local slot = loaded[model]
	loaded[model] = nil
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

local function patchHeader(data)
	if type(data) ~= "string" or #data < 24 then
		return nil
	end
	if data:byte(1) == 0x10 and data:byte(20) ~= 0 then
		return data:sub(1, 16) .. string.char(12, 0, 0, 0) .. data:sub(21)
	end
	return nil
end

local function readBytes(path)
	local fh = fileOpen(path, true)
	if not fh then
		return nil
	end
	local size = fileGetSize(fh) or 0
	if size < 32 or size > 48 * 1024 * 1024 then
		fileClose(fh)
		return nil
	end
	local data = fileRead(fh, size)
	fileClose(fh)
	if type(data) ~= "string" or #data < 32 then
		return nil
	end
	return data
end

local function apply(job)
	local model = job.model
	local txdOk, txd = pcall(engineLoadTXD, job.txd)
	if not txdOk or not isElement(txd) then
		skip(job.block, model, "TXD no cargó")
		return
	end
	local imported = false
	local impOk, impRes = pcall(engineImportTXD, txd, model)
	imported = impOk and impRes and true or false
	if not imported then
		destroyElement(txd)
		pcall(engineRestoreModel, model)
		skip(job.block, model, "import TXD falló")
		return
	end

	local dffOk, dff = pcall(engineLoadDFF, job.dff, model)
	if (not dffOk or not isElement(dff)) and job.patch then
		local raw = readBytes(job.dff)
		local fixed = raw and patchHeader(raw)
		if fixed then
			dffOk, dff = pcall(engineLoadDFF, fixed, model)
		end
	end
	if not dffOk or not isElement(dff) then
		destroyElement(txd)
		pcall(engineRestoreModel, model)
		skip(job.block, model, "DFF no cargó")
		return
	end

	local repOk, repRes = pcall(engineReplaceModel, dff, model)
	if not repOk or not repRes then
		destroyElement(dff)
		destroyElement(txd)
		pcall(engineRestoreModel, model)
		skip(job.block, model, "el motor rechazó el modelo")
		return
	end

	pcall(engineSetModelLODDistance, model, tonumber(cfg().lod) or 280)
	loaded[model] = { txd = txd, dff = dff }
	stats.ok = stats.ok + 1
end

local function kick()
	if busy or waiting then
		return
	end
	local job = table.remove(queue, 1)
	if not job then
		outputDebugString("[crp_bloques] listo: " .. stats.ok .. " cargados, " .. stats.skip .. " omitidos", 3)
		return
	end

	local function after()
		busy = false
		setTimer(kick, job.gap or 220, 1)
	end

	local txdReady = fileReady(job.txd)
	local dffReady = fileReady(job.dff)
	if not txdReady or not dffReady then
		waiting = { job = job, txd = txdReady, dff = dffReady }
		if not waiting.txd then
			downloadFile(job.txd)
		end
		if not waiting.dff then
			downloadFile(job.dff)
		end
		waiting.timer = setTimer(function()
			if not waiting or waiting.job ~= job then
				return
			end
			dropWaiting()
			skip(job.block, job.model, "la descarga no llegó")
			setTimer(kick, job.gap or 220, 1)
		end, 20000, 1)
		return
	end

	busy = true
	setTimer(function()
		apply(job)
		after()
	end, 30, 1)
end

local function samePath(fileName, path)
	local name = tostring(fileName or ""):gsub("\\", "/")
	return name == path or name:sub(-#path) == path
end

addEventHandler("onClientFileDownloadComplete", root, function(fileName, success)
	if not waiting then
		return
	end
	local job = waiting.job
	local hit = false
	if samePath(fileName, job.txd) then
		waiting.txd = success == true
		hit = true
	elseif samePath(fileName, job.dff) then
		waiting.dff = success == true
		hit = true
	end
	if not hit then
		return
	end
	if success == false then
		dropWaiting()
		skip(job.block, job.model, "descarga fallida")
		setTimer(kick, job.gap or 220, 1)
		return
	end
	if waiting.txd and waiting.dff and fileReady(job.txd) and fileReady(job.dff) then
		dropWaiting()
		busy = true
		setTimer(function()
			apply(job)
			busy = false
			setTimer(kick, job.gap or 220, 1)
		end, 30, 1)
	end
end)

local function buildQueue()
	queue = {}
	seen = {}
	stats.ok = 0
	stats.skip = 0
	local blocks = cfg().blocks or {}
	local last = nil
	local modelGap = tonumber(cfg().modelGapMs) or 220
	local blockGap = tonumber(cfg().blockGapMs) or 800
	for i = 1, #blocks do
		local block = blocks[i]
		if type(block) == "table" and block.enabled ~= false and type(block.id) == "string" and type(block.models) == "table" then
			for j = 1, #block.models do
				local model = tonumber(block.models[j])
				if not model or model < 400 or model > 611 then
					skip(block.id, block.models[j], "id fuera de vehículos")
				elseif seen[model] then
					skip(block.id, model, "id repetido")
				else
					seen[model] = true
					local txd, dff = paths(block.id, model)
					local gap = modelGap
					if last and last ~= block.id then
						gap = blockGap
					end
					last = block.id
					queue[#queue + 1] = {
						block = block.id,
						model = model,
						txd = txd,
						dff = dff,
						patch = block.patch == true,
						gap = gap,
					}
				end
			end
		end
	end
end

local function startLoad()
	if busy or waiting or #queue > 0 then
		return
	end
	buildQueue()
	if #queue == 0 then
		outputDebugString("[crp_bloques] no hay bloques activos", 2)
		return
	end
	outputDebugString("[crp_bloques] cargando " .. #queue .. " vehículos por bloques", 3)
	kick()
end

addEventHandler("onClientResourceStart", resourceRoot, function()
	if cfg().async ~= false and type(engineSetAsynchronousLoading) == "function" then
		pcall(engineSetAsynchronousLoading, true, false)
	end
	if cfg().autoload == false then
		outputDebugString("[crp_bloques] autoload apagado en settings", 3)
		return
	end
	setTimer(startLoad, tonumber(cfg().startDelayMs) or 1500, 1)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
	dropWaiting()
	queue = {}
	busy = false
	for model in pairs(loaded) do
		release(model)
	end
end)
