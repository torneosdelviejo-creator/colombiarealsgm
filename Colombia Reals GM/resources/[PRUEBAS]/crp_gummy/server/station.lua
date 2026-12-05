GummyStation = {}

local C = GummyConfig

local function playerKey(player)
    if not isElement(player) then
        return nil
    end
    return tostring(getPlayerSerial(player))
end

local function defaultMoldState()
    return {
        moldOnTable = true,
        moldFill = 0,
        moldsStored = C.MAX_MOLDS - 1,
    }
end

function GummyStation.defaultState()
    local mold = defaultMoldState()
    return {
        grinderPlaced = true,
        mixerPlaced = true,
        fridgePlaced = true,
        sealerPlaced = true,
        trayPlaced = true,
        grinderState = "empty",
        trayState = "empty",
        mixerHasMaterial = false,
        mixerHasFlavor = false,
        mixerHasGelatin = false,
        mixReady = false,
        moldOnTable = mold.moldOnTable,
        moldFill = mold.moldFill,
        moldsStored = mold.moldsStored,
        fridgeMolds = {},
        coolingUnits = 0,
        moldsFromCurrentPaca = 0,
        bagPlaced = false,
        bagUnits = 0,
        sealerState = "empty",
        sealerBagUnits = 0,
        progress = nil,
        spoons = {},
        workers = {},
    }
end

local function countFridgeMolds(s)
    return #(s.fridgeMolds or {})
end

local function coolingHasBatchRoom(s)
    return (s.coolingUnits or 0) + C.COOLING_BATCH_SIZE <= C.COOLING_MAX_UNITS
end

local function findReadyFridgeMold(s)
    local nowTick = getTickCount()
    for i, mold in ipairs(s.fridgeMolds or {}) do
        if nowTick >= (mold.readyAt or 0) then
            return i
        end
    end
    return nil
end

local function tableMoldCanFill(s)
    return s.moldOnTable == true and (s.moldFill or 0) < 12
end

local function tryPlaceTableMold(s)
    if s.moldOnTable then
        return
    end
    if (s.moldsStored or 0) <= 0 then
        return
    end
    s.moldOnTable = true
    s.moldFill = 0
    s.moldsStored = s.moldsStored - 1
end

local function mixerBatchActive(s)
    return (s.moldsFromCurrentPaca or 0) > 0 or s.mixerHasMaterial or s.mixReady
end

local function canLoadPaca(s)
    return s.grinderPlaced and s.grinderState == "empty"
end

local function resetMixerBatch(s)
    s.mixerHasMaterial = false
    s.mixerHasFlavor = false
    s.mixerHasGelatin = false
    s.mixReady = false
    for _, spoon in pairs(s.spoons) do
        spoon.equipped = false
        spoon.full = false
    end
end

local function getSpoon(s, player)
    local key = playerKey(player)
    if not key then
        return nil
    end
    if not s.spoons[key] then
        s.spoons[key] = { equipped = false, full = false }
    end
    return s.spoons[key]
end

local function canTakeEmptySpoon(s, player)
    local spoon = getSpoon(s, player)
    if not spoon or spoon.equipped then
        return false
    end
    return s.mixReady and s.mixerHasMaterial and s.mixerPlaced and tableMoldCanFill(s)
end

local function giveEmptySpoon(s, player)
    if not canTakeEmptySpoon(s, player) then
        return false
    end
    local spoon = getSpoon(s, player)
    spoon.equipped = true
    spoon.full = false
    return true
end

local function setProgress(s, player, pType, label, duration, extra)
    local startTick = getTickCount()
    s.progress = {
        type = pType,
        label = label or "",
        startTick = startTick,
        duration = duration,
        endTick = startTick + duration,
        by = playerKey(player),
        extra = extra,
    }
end

local function findPlayerBySerial(serial)
    if not serial then
        return nil
    end
    for _, player in ipairs(getElementsByType("player")) do
        if tostring(getPlayerSerial(player)) == tostring(serial) then
            return player
        end
    end
    return nil
end

local function buildMaterials(player)
    return {
        paca = GummyInventory.countItem(player, C.ITEM_PACA),
        saborizante = GummyInventory.countItem(player, C.ITEM_SABORIZANTE),
        gelatina = GummyInventory.countItem(player, C.ITEM_GELATINA),
        bolsa_vacia = GummyInventory.countItem(player, C.ITEM_BOLSA_VACIA),
    }
end

function GummyStation.makeStationId(tableElement)
    if not isElement(tableElement) then
        return nil
    end
    return "gummy:" .. tostring(getElementID(tableElement))
end

function GummyStation.isGummyTable(element)
    return GummyTable.isStationObject(element)
end

function GummyStation.countWorkers(station)
    local n = 0
    for _ in pairs(station.workers) do
        n = n + 1
    end
    return n
end

function GummyStation.completeProgress(station)
    local p = station.progress
    if not p or getTickCount() < p.endTick then
        return false
    end

    if p.type == "grind" then
        station.grinderState = "done"
    elseif p.type == "mix" then
        station.mixReady = true
    elseif p.type == "pour" then
        station.moldFill = (p.extra and p.extra.slot) or station.moldFill
    end

    station.progress = nil
    return true, p
end

function GummyStation.afterProgress(station, finishedByKey)
    local p = finishedByKey
    if not p then
        return
    end

    if p.type == "mix" then
        for key, spoon in pairs(station.spoons) do
            if key == p.by then
                spoon.equipped = true
                spoon.full = false
                return
            end
        end
    elseif p.type == "pour" then
        for key, spoon in pairs(station.spoons) do
            if key == p.by then
                spoon.equipped = true
                spoon.full = false
                return
            end
        end
    elseif p.type == "seal" then
        local units = math.max(1, math.min(C.BAG_MAX_UNITS, station.sealerBagUnits or 1))
        local player = findPlayerBySerial(p.by)
        local gaveOk, giveErr = false, nil
        if player then
            gaveOk, giveErr = GummyInventory.givePack(player, units)
        end

        if gaveOk then
            station.sealerState = "empty"
            station.sealerBagUnits = 0
            station.pendingBagEject = units
        else
            station.sealerState = "bag"
            if player then
                if giveErr == "inventory_full" then
                    local used = select(1, GummyInventory.countNormalSlots(player))
                    outputChatBox("Inventario lleno (" .. used .. "/100 slots). Libera espacio y vuelve a sellar.", player, 255, 80, 80)
                else
                    outputChatBox("No se pudo entregar el pack al inventario. Intenta sellar de nuevo.", player, 255, 80, 80)
                end
            end
        end
    end
end

function GummyStation.tryFinishProgress(station)
    if not station.progress or getTickCount() < station.progress.endTick then
        return nil
    end
    local finished = station.progress
    GummyStation.completeProgress(station)
    GummyStation.afterProgress(station, finished)
    return finished
end

function GummyStation.consumePendingBagEject(station)
    local units = station.pendingBagEject
    station.pendingBagEject = nil
    return units
end

function GummyStation.buildClientPayload(station, player)
    GummyStation.tryFinishProgress(station)

    if station.sealerState == "sealing" and not station.progress and (station.sealerBagUnits or 0) > 0 then
        station.sealerState = "bag"
    end
    if station.grinderState == "processing" and not station.progress then
        station.grinderState = "done"
    end

    local key = playerKey(player)
    local spoon = key and station.spoons[key] or { equipped = false, full = false }
    local workers = {}
    for _, name in pairs(station.workers) do
        workers[#workers + 1] = name
    end

    local fridgeMolds = {}
    local nowTick = getTickCount()
    for i, mold in ipairs(station.fridgeMolds or {}) do
        fridgeMolds[i] = {
            readyAt = mold.readyAt,
            ready = nowTick >= (mold.readyAt or 0),
        }
    end

    return {
        grinderPlaced = station.grinderPlaced,
        mixerPlaced = station.mixerPlaced,
        fridgePlaced = station.fridgePlaced,
        sealerPlaced = station.sealerPlaced,
        trayPlaced = station.trayPlaced,
        grinderState = station.grinderState,
        trayState = station.trayState,
        mixerHasMaterial = station.mixerHasMaterial,
        mixerHasFlavor = station.mixerHasFlavor,
        mixerHasGelatin = station.mixerHasGelatin,
        mixReady = station.mixReady,
        moldOnTable = station.moldOnTable == true,
        moldFill = station.moldFill or 0,
        moldsStored = station.moldsStored or 0,
        fridgeMolds = fridgeMolds,
        fridgeTrays = countFridgeMolds(station),
        coolingUnits = station.coolingUnits,
        moldsFromCurrentPaca = station.moldsFromCurrentPaca,
        bagPlaced = station.bagPlaced,
        bagUnits = station.bagUnits,
        sealerState = station.sealerState,
        sealerBagUnits = station.sealerBagUnits,
        progress = station.progress,
        serverTick = nowTick,
        spoonEquipped = spoon.equipped == true,
        spoonFull = spoon.full == true,
        workers = workers,
        materials = buildMaterials(player),
    }
end

function GummyStation.stationNeedsFridgeTick(station)
    local nowTick = getTickCount()
    for _, mold in ipairs(station.fridgeMolds or {}) do
        if nowTick < (mold.readyAt or 0) then
            return true
        end
    end
    return false
end

function GummyStation.join(station, player)
    local key = playerKey(player)
    if not key then
        return false, "invalid_player"
    end
    if station.workers[key] then
        return true
    end
    if GummyStation.countWorkers(station) >= C.MAX_WORKERS then
        return false, "full"
    end
    station.workers[key] = getPlayerName(player):gsub("_", " ")
    return true
end

function GummyStation.leave(station, player)
    local key = playerKey(player)
    if key then
        station.workers[key] = nil
        if station.spoons[key] then
            station.spoons[key] = nil
        end
    end
end

local function actionBlockedByProgress(action, progress)
    if not progress then
        return false
    end
    local t = progress.type
    if t == "grind" then
        return action == "start_grind" or action == "load_paca" or action == "attach_tray_grinder"
    elseif t == "mix" then
        return action == "start_mix"
    elseif t == "pour" then
        return action == "pour_mold"
    elseif t == "seal" then
        return action == "start_seal"
    end
    return false
end

function GummyStation.applyAction(station, player, action, arg)
    if actionBlockedByProgress(action, station.progress) then
        return false, "busy"
    end

    local spoon = getSpoon(station, player)

    if action == "place_grinder" then
        station.grinderPlaced = true
        return true
    elseif action == "place_mixer" then
        station.mixerPlaced = true
        return true
    elseif action == "place_fridge" then
        station.fridgePlaced = true
        return true
    elseif action == "place_sealer" then
        station.sealerPlaced = true
        return true
    elseif action == "place_tray" then
        station.trayPlaced = true
        return true
    elseif action == "place_mold" then
        tryPlaceTableMold(station)
        return true
    elseif action == "load_paca" then
        if not canLoadPaca(station) then
            return false
        end
        if not GummyInventory.consumeItem(player, C.ITEM_PACA) then
            outputChatBox("No tienes una paca de weed en el inventario.", player, 255, 80, 80)
            return false
        end
        station.grinderState = "loaded"
        return true
    elseif action == "attach_tray_grinder" then
        if station.grinderState ~= "loaded" then
            return false
        end
        if not station.trayPlaced or station.trayState ~= "empty" then
            return false
        end
        station.grinderState = "with_tray"
        station.trayPlaced = false
        return true
    elseif action == "start_grind" then
        if station.grinderState ~= "with_tray" then
            return false
        end
        station.grinderState = "processing"
        setProgress(station, player, "grind", "Triturando weed...", C.GRIND_MS)
        return true
    elseif action == "grind_to_tray" then
        if station.grinderState ~= "done" then
            return false
        end
        if station.trayPlaced and station.trayState ~= "empty" then
            return false
        end
        station.grinderState = "empty"
        station.trayPlaced = true
        station.trayState = "ground"
        return true
    elseif action == "grind_to_mixer" then
        if station.grinderState ~= "done" then
            return false
        end
        if not station.mixerPlaced or mixerBatchActive(station) then
            return false
        end
        station.grinderState = "empty"
        station.mixerHasMaterial = true
        station.moldsFromCurrentPaca = C.MOLDS_PER_PACA
        if not station.trayPlaced then
            station.trayPlaced = true
            station.trayState = "empty"
        end
        return true
    elseif action == "mixer_add_ground" then
        if not station.mixerPlaced or station.trayState ~= "ground" or mixerBatchActive(station) then
            return false
        end
        station.mixerHasMaterial = true
        station.trayPlaced = true
        station.trayState = "empty"
        station.moldsFromCurrentPaca = C.MOLDS_PER_PACA
        return true
    elseif action == "add_flavor" then
        if not station.mixerHasMaterial or station.mixerHasFlavor then
            return false
        end
        if not GummyInventory.consumeItem(player, C.ITEM_SABORIZANTE) then
            outputChatBox("No tienes saborizante en el inventario.", player, 255, 80, 80)
            return false
        end
        station.mixerHasFlavor = true
        return true
    elseif action == "add_gelatin" then
        if not station.mixerHasMaterial or station.mixerHasGelatin then
            return false
        end
        if not GummyInventory.consumeItem(player, C.ITEM_GELATINA) then
            outputChatBox("No tienes gelatina en el inventario.", player, 255, 80, 80)
            return false
        end
        station.mixerHasGelatin = true
        return true
    elseif action == "start_mix" then
        if not (station.mixerHasMaterial and station.mixerHasFlavor and station.mixerHasGelatin and not station.mixReady) then
            return false
        end
        setProgress(station, player, "mix", "Mezclando ingredientes...", C.MIX_MS)
        return true
    elseif action == "take_spoon" then
        return giveEmptySpoon(station, player)
    elseif action == "fill_spoon" then
        if not spoon.equipped or spoon.full or not station.mixReady or not station.mixerHasMaterial or not tableMoldCanFill(station) then
            return false
        end
        spoon.full = true
        return true
    elseif action == "pour_mold" then
        if not station.moldOnTable or not spoon.equipped or not spoon.full or (station.moldFill or 0) >= 12 then
            return false
        end
        local nextSlot = (station.moldFill or 0) + 1
        spoon.equipped = false
        spoon.full = false
        setProgress(station, player, "pour", "Llenando puesto " .. nextSlot .. "/12...", C.FILL_MS, { slot = nextSlot })
        return true
    elseif action == "mold_to_fridge" then
        if not station.moldOnTable or (station.moldFill or 0) < 12 or countFridgeMolds(station) >= C.MAX_MOLDS then
            return false
        end
        station.moldOnTable = false
        station.moldFill = 0
        table.insert(station.fridgeMolds, { readyAt = getTickCount() + C.FRIDGE_MOLD_MS })
        tryPlaceTableMold(station)
        station.moldsFromCurrentPaca = math.max(0, (station.moldsFromCurrentPaca or 0) - 1)
        if station.moldsFromCurrentPaca <= 0 then
            resetMixerBatch(station)
        else
            giveEmptySpoon(station, player)
        end
        return true
    elseif action == "fridge_to_cooling" then
        local readyIdx = findReadyFridgeMold(station)
        if not readyIdx or not coolingHasBatchRoom(station) then
            if readyIdx and not coolingHasBatchRoom(station) then
                outputChatBox(
                    "En enfriamiento no cabe un molde completo (" .. C.COOLING_BATCH_SIZE .. " gomitas). Libera espacio primero.",
                    player,
                    255,
                    80,
                    80
                )
                return false, "cooling_no_room"
            end
            return false
        end
        table.remove(station.fridgeMolds, readyIdx)
        station.coolingUnits = station.coolingUnits + C.COOLING_BATCH_SIZE
        station.moldsStored = (station.moldsStored or 0) + 1
        tryPlaceTableMold(station)
        return true
    elseif action == "place_bag" then
        if station.bagPlaced then
            return false
        end
        if not GummyInventory.consumeItem(player, C.ITEM_BOLSA_VACIA) then
            outputChatBox("No tienes una bolsa vacía Don Gummy en el inventario.", player, 255, 80, 80)
            return false
        end
        station.bagPlaced = true
        station.bagUnits = 0
        return true
    elseif action == "gummy_to_bag" then
        if not station.bagPlaced or (station.bagUnits or 0) >= C.BAG_MAX_UNITS or station.coolingUnits <= 0 then
            return false
        end
        station.coolingUnits = station.coolingUnits - 1
        station.bagUnits = (station.bagUnits or 0) + 1
        return true
    elseif action == "bag_to_sealer" then
        if (station.bagUnits or 0) < 1 or not station.sealerPlaced or station.sealerState ~= "empty" then
            return false
        end
        station.sealerBagUnits = station.bagUnits
        station.bagPlaced = false
        station.bagUnits = 0
        station.sealerState = "bag"
        return true
    elseif action == "start_seal" then
        if not station.sealerPlaced or station.sealerState ~= "bag" then
            return false
        end
        if not GummyInventory.canReceivePack(player) then
            return false, "inventory_full"
        end
        station.sealerState = "sealing"
        setProgress(station, player, "seal", "Sellando bolsa...", C.SEAL_MS)
        return true
    end

    return false, "unknown"
end
