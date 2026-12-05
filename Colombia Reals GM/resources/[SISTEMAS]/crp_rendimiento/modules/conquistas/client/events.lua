--[[
	Registrar eventos de cliente al inicio.
]]

local CLIENT_EVENTS = {
	"crp_conquistas->showZoneUI",
	"crp_conquistas->hideZoneUI",
	"crp_conquistas->startTimer",
	"crp_conquistas->stopTimer",
	"crp_conquistas->onReceiveConquestedAreas",
	"crp_conquistas->onAreaColorUpdated",
	"crp_conquistas->onAreaColorUpdateFailed",
	"crp_conquistas->receiveRewards",
	"crp_conquistas->rewardResult",
	"crp_conquistas->syncGraffitis",
	"crp_conquistas->upsertGraffiti",
	"crp_conquistas->removeGraffiti",
	"crp_conquistas->setPendingSpray",
	"crp_conquistas->clearPendingSpray",
	"crp_conquistas->spraySettings",
	"crp_conquistas->sprayProgress",
	"crp_conquistas->threatHUD",
	"crp_conquistas->setZoneWeaponRestrict",
	"crp_conquistas->cleanWaitStart",
	"crp_conquistas->onAreaColorUpdated",
	"crp_conquistas:syncMapZones",
	"crp_conquistas->areaEditorOpen",
	"crp_conquistas->areaEditorClose",
	"crp_conquistas->areaEditorAreas",
	"openIlegalesRanking",
}

for _, name in ipairs(CLIENT_EVENTS) do
	addEvent(name, true)
end
