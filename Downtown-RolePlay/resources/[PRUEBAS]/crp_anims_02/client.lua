local animTable = {
	ifp = {},
	anims = {

		"abseil",
		"ARRESTgun",
		"ATM",
		"BIKE_elbowL",
		"BIKE_elbowR",
		"BIKE_fallR",
		"BIKE_fall_off",
		"BIKE_pickupL",
		"BIKE_pickupR",
		"BIKE_pullupL",
		"BIKE_pullupR",
		"bomber",
		"CAR_alignHI_LHS",
		"CAR_alignHI_RHS",
		"CAR_align_LHS",
		"CAR_align_RHS",
		"CAR_closedoorL_LHS",
		"CAR_closedoorL_RHS",
		"CAR_closedoor_LHS",
		"CAR_closedoor_RHS",
		"CAR_close_LHS",
		"CAR_close_RHS",
		"CAR_crawloutRHS",
		"CAR_dead_LHS",
		"CAR_dead_RHS",
		"CAR_doorlocked_LHS",
		"CAR_doorlocked_RHS",
		"CAR_fallout_LHS",
		"CAR_fallout_RHS",
		"CAR_getinL_LHS",
		"CAR_getinL_RHS",
		"CAR_getin_LHS",
		"CAR_getin_RHS",
		"CAR_getoutL_LHS",
		"CAR_getoutL_RHS",
		"CAR_getout_LHS",
		"CAR_getout_RHS",
		"car_hookertalk",
		"CAR_jackedLHS",
		"CAR_jackedRHS",
		"CAR_jumpin_LHS",
		"CAR_LB",
		"CAR_LB_pro",
		"CAR_LB_weak",
		"CAR_LjackedLHS",
		"CAR_LjackedRHS",
		"CAR_Lshuffle_RHS",
		"CAR_Lsit",
		"CAR_open_LHS",
		"CAR_open_RHS",
		"CAR_pulloutL_LHS",
		"CAR_pulloutL_RHS",
		"CAR_pullout_LHS",
		"CAR_pullout_RHS",
		"CAR_Qjacked",
		"CAR_rolldoor",
		"CAR_rolldoorLO",
		"CAR_rollout_LHS",
		"CAR_rollout_RHS",
		"CAR_shuffle_RHS",
		"CAR_sit",
		"CAR_sitp",
		"CAR_sitpLO",
		"CAR_sit_pro",
		"CAR_sit_weak",
		"CAR_tune_radio",
		"CLIMB_idle",
		"CLIMB_jump",
		"CLIMB_jump2fall",
		"CLIMB_jump_B",
		"CLIMB_Pull",
		"CLIMB_Stand",
		"CLIMB_Stand_finish",
		"cower",
		"Crouch_Roll_L",
		"Crouch_Roll_R",
		"DAM_armL_frmBK",
		"DAM_armL_frmFT",
		"DAM_armL_frmLT",
		"DAM_armR_frmBK",
		"DAM_armR_frmFT",
		"DAM_armR_frmRT",
		"DAM_LegL_frmBK",
		"DAM_LegL_frmFT",
		"DAM_LegL_frmLT",
		"DAM_LegR_frmBK",
		"DAM_LegR_frmFT",
		"DAM_LegR_frmRT",
		"DAM_stomach_frmBK",
		"DAM_stomach_frmFT",
		"DAM_stomach_frmLT",
		"DAM_stomach_frmRT",
		"DOOR_LHinge_O",
		"DOOR_RHinge_O",
		"DrivebyL_L",
		"DrivebyL_R",
		"Driveby_L",
		"Driveby_R",
		"DRIVE_BOAT",
		"DRIVE_BOAT_back",
		"DRIVE_BOAT_L",
		"DRIVE_BOAT_R",
		"Drive_L",
		"Drive_LO_l",
		"Drive_LO_R",
		"Drive_L_pro",
		"Drive_L_pro_slow",
		"Drive_L_slow",
		"Drive_L_weak",
		"Drive_L_weak_slow",
		"Drive_R",
		"Drive_R_pro",
		"Drive_R_pro_slow",
		"Drive_R_slow",
		"Drive_R_weak",
		"Drive_R_weak_slow",
		"Drive_truck",
		"DRIVE_truck_back",
		"DRIVE_truck_L",
		"DRIVE_truck_R",
		"Drown",
		"DUCK_cower",
		"endchat_01",
		"endchat_02",
		"endchat_03",
		"EV_dive",
		"EV_step",
		"facanger",
		"facgum",
		"facsurp",
		"facsurpm",
		"factalk",
		"facurios",
		"FALL_back",
		"FALL_collapse",
		"FALL_fall",
		"FALL_front",
		"FALL_glide",
		"FALL_skyDive",
		"flee_lkaround_01",
		"FLOOR_hit",
		"FLOOR_hit_f",
		"fucku",
		"gang_gunstand",
		"gas_cwr",
		"getup",
		"getup_front",
		"gum_eat",
		"GunMove_BWD",
		"GunMove_FWD",
		"GunMove_L",
		"GunMove_R",
		"GunCrouchBwd",
		"GunCrouchFwd",
		"Gun_2_IDLE",
		"GUN_BUTT",
		"GUN_BUTT_crouch",
		"Gun_stand",
		"handscower",
		"handsup",
		"Idlestance_fat",
		"idlestance_old",
		"IDLE_armed",
		"IDLE_chat",
		"IDLE_csaw",
		"Idle_Gang1",
		"IDLE_HBHB",
		"IDLE_ROCKET",
		"IDLE_stance",
		"IDLE_taxi",
		"IDLE_tired",
		"Jetpack_Idle",
		"JOG_femaleA",
		"JOG_maleA",
		"JUMP_glide",
		"JUMP_land",
		"JUMP_launch",
		"JUMP_launch_R",
		"KART_drive",
		"KART_L",
		"KART_LB",
		"KART_R",
		"KD_left",
		"KD_right",
		"KO_shot_face",
		"KO_shot_front",
		"KO_shot_stom",
		"KO_skid_back",
		"KO_skid_front",
		"KO_spin_L",
		"KO_spin_R",
		"pass_Smoke_in_car",
		"phone_in",
		"phone_out",
		"phone_talk",
		"Player_Sneak",
		"Player_Sneak_walkstart",
		"roadcross",
		"roadcross_female",
		"roadcross_gang",
		"roadcross_old",
		"run_1armed",
		"run_armed",
		"run_civi",
		"run_csaw",
		"run_fat",
		"run_fatold",
		"run_gang1",
		"run_left",
		"run_old",
		"run_player",
		"run_right",
		"run_rocket",
		"Run_stop",
		"Run_stopR",
		"Run_Wuzi",
		"SEAT_down",
		"SEAT_idle",
		"SEAT_up",
		"SHOT_leftP",
		"SHOT_partial",
		"SHOT_partial_B",
		"SHOT_rightP",
		"Shove_Partial",
		"Smoke_in_car",
		"sprint_civi",
		"sprint_panic",
		"Sprint_Wuzi",
		"swat_run",
		"Swim_Tread",
		"Tap_hand",
		"Tap_handP",
		"turn_180",
		"Turn_L",
		"Turn_R",
		"WALK_armed",
		"WALK_civi",
		"WALK_csaw",
		"Walk_DoorPartial",
		"WALK_drunk",
		"WALK_fat",
		"WALK_fatold",
		"WALK_gang1",
		"WALK_gang2",
		"WALK_old",
		"WALK_player",
		"WALK_rocket",
		"WALK_shuffle",
		"WALK_start",
		"WALK_start_armed",
		"WALK_start_csaw",
		"WALK_start_rocket",
		"Walk_Wuzi",
		"WEAPON_crouch",
		"woman_idlestance",
		"woman_run",
		"WOMAN_runbusy",
		"WOMAN_runfatold",
		"woman_runpanic",
		"WOMAN_runsexy",
		"WOMAN_walkbusy",
		"WOMAN_walkfatold",
		"WOMAN_walknorm",
		"WOMAN_walkold",
		"WOMAN_walkpro",
		"WOMAN_walksexy",
		"WOMAN_walkshop",
		"Silence_fire",
		"Pistol_reload",			
		"XPRESSscratch"
		
		
	},
	anims2 = {
		"fightkick",
		"fightkick_b",
		"hit_fightkick",
		"hit_fightkick_b"
	},
	wayfarer = {
		"wf_back",
		"wf_drivebyft",
		"wf_drivebylhs",
		"wf_drivebyrhs",
		"wf_fwd",
		"wf_getoffback",
		"wf_getofflhs",
		"wf_getoffrhs",
		"wf_hit",
		"wf_jumponl",
		"wf_jumponr",
		"wf_kick",
		"wf_left",
		"wf_passenger",
		"wf_pushes",
		"wf_ride",
		"wf_right",
		"wf_still"
	},
	biked = {
		"biked_back",
		"biked_drivebyft",
		"biked_drivebylhs",
		"biked_drivebyrhs",
		"biked_fwd",
		"biked_getoffback",
		"biked_getofflhs",
		"biked_getoffrhs",
		"biked_hit",
		"biked_jumponl",
		"biked_jumponr",
		"biked_kick",
		"biked_left",
		"biked_passenger",
		"biked_pushes",
		"biked_ride",
		"biked_right",
		"biked_shuffle",
		"biked_still"
	},
	bikeh = {
		"bikeh_back",
		"bikeh_drivebyft",
		"bikeh_drivebylhs",
		"bikeh_drivebyrhs",
		"bikeh_fwd",
		"bikeh_getoffback",
		"bikeh_getofflhs",
		"bikeh_getoffrhs",
		"bikeh_hit",
		"bikeh_jumponl",
		"bikeh_jumponr",
		"bikeh_kick",
		"bikeh_left",
		"bikeh_passenger",
		"bikeh_pushes",
		"bikeh_ride",
		"bikeh_right",
		"bikeh_still"
	},
	bikes = {
		"bikes_back",
		"bikes_drivebyft",
		"bikes_drivebylhs",
		"bikes_drivebyrhs",
		"bikes_fwd",
		"bikes_getoffback",
		"bikes_getofflhs",
		"bikes_getoffrhs",
		"bikes_hit",
		"bikes_jumponl",
		"bikes_jumponr",
		"bikes_kick",
		"bikes_left",
		"bikes_passenger",
		"bikes_pushes",
		"bikes_ride",
		"bikes_right",
		"bikes_snatch_l",
		"bikes_snatch_r",
		"bikes_still"
	},

}

-- El IFP custom rompe lanchas (Squalo, Jetmax): mantener anims vanilla de barco y de subir/bajar.
local function shouldSkipPedAnim(name)
	if name:sub(1, 9) == "DRIVE_BOAT" or name == "DRIVE_BOAT" then
		return true
	end
	if name:sub(1, 5) == "SEAT_" then
		return true
	end
	if name:sub(1, 4) ~= "CAR_" then
		return false
	end
	local skipParts = {
		"getin", "getout", "sit", "align", "open", "close", "door",
		"jumpin", "shuffle", "rollout", "pullout", "jacked", "Ljacked",
		"crawlout", "fallout", "dead", "doorlocked", "rolldoor", "Qjacked",
		"tune_radio", "hookertalk",
	}
	for _, part in ipairs(skipParts) do
		if name:find(part, 1, true) then
			return true
		end
	end
	return false
end

local BOAT_PED_ANIMS = {
	"DRIVE_BOAT", "DRIVE_BOAT_back", "DRIVE_BOAT_L", "DRIVE_BOAT_R",
	"CAR_getin_LHS", "CAR_getin_RHS", "CAR_getinL_LHS", "CAR_getinL_RHS",
	"CAR_getout_LHS", "CAR_getout_RHS", "CAR_getoutL_LHS", "CAR_getoutL_RHS",
	"CAR_jumpin_LHS",
	"CAR_align_LHS", "CAR_align_RHS", "CAR_alignHI_LHS", "CAR_alignHI_RHS",
	"CAR_sit", "CAR_sitp", "CAR_sitpLO", "CAR_sit_pro", "CAR_sit_weak", "CAR_Lsit",
	"CAR_open_LHS", "CAR_open_RHS", "CAR_close_LHS", "CAR_close_RHS",
	"CAR_closedoor_LHS", "CAR_closedoor_RHS", "CAR_closedoorL_LHS", "CAR_closedoorL_RHS",
	"SEAT_down", "SEAT_idle", "SEAT_up",
}

local function isBoatVehicle(vehicle)
	return isElement(vehicle) and getVehicleType(vehicle) == "Boat"
end

local function restoreBoatPedAnims(player)
	if not isElement(player) then
		return
	end
	for _, anim in ipairs(BOAT_PED_ANIMS) do
		engineRestoreAnimation(player, "ped", anim)
	end
end

-- IMPORTANTE: el bloque NO debe llamarse "ped".
-- engineLoadIFP(..., "ped") pisa el IFP nativo global y rompe replaces de otros
-- recursos (p.ej. crp_tomarehen Terro_kidnaping_o_walk).
local CRP_ANIMS_PED_BLOCK = "crp_anims_ped"

addEventHandler("onClientResourceStart", resourceRoot,
	function()
		animTable.ifp["block"] = CRP_ANIMS_PED_BLOCK
		animTable.ifp["fight_e"] = "crp_anims_fight_e"
		animTable.ifp["wayfarer"] = "crp_anims_wayfarer"
		engineLoadIFP("assets/anims/ped.ifp", animTable.ifp["block"])
		engineLoadIFP("assets/anims/fight_e.ifp", animTable.ifp["fight_e"])
		engineLoadIFP("assets/anims/wayfarer.ifp", animTable.ifp["wayfarer"])
		engineLoadIFP("assets/anims/bikes.ifp", "crp_anims_bikes")
		engineLoadIFP("assets/anims/biked.ifp", "crp_anims_biked")
		engineLoadIFP("assets/anims/bikeh.ifp", "crp_anims_bikeh")
	end
)

function replaceAnimationsForPlayer(player)
	if not isElement(player) then
		return
	end

	-- Rehén / secuestrador: no pisar replaces de crp_tomarehen
	if getElementData(player, "crp_tomarehen:inKidnap") == true then
		return
	end

	local vehicle = getPedOccupiedVehicle(player)
	if vehicle and isBoatVehicle(vehicle) then
		restoreBoatPedAnims(player)
	end

	local pedBlock = animTable.ifp["block"] or CRP_ANIMS_PED_BLOCK
	for _, v in ipairs(animTable.anims) do
		if not shouldSkipPedAnim(v) then
			engineReplaceAnimation(player, "ped", v, pedBlock, v)
		end
	end
	for _, v in ipairs(animTable.anims2) do
		engineReplaceAnimation(player, "fight_e", v, animTable.ifp["fight_e"], v)
	end
	for _, v in ipairs(animTable.wayfarer) do
		engineReplaceAnimation(player, "wayfarer", v, animTable.ifp["wayfarer"], v)
	end
	for _, v in ipairs(animTable.bikes) do
		engineReplaceAnimation(player, "bikes", v, "crp_anims_bikes", v)
	end
	for _, v in ipairs(animTable.biked) do
		engineReplaceAnimation(player, "biked", v, "crp_anims_biked", v)
	end
	for _, v in ipairs(animTable.bikeh) do
		engineReplaceAnimation(player, "bikeh", v, "crp_anims_bikeh", v)
	end
end

addEventHandler("onClientPlayerLogin", root, function()
	for _, player in ipairs(getElementsByType("player")) do
		replaceAnimationsForPlayer(player)
	end
end)

addEventHandler("onClientPlayerJoin", root, function()
	for _, player in ipairs(getElementsByType("player")) do
		replaceAnimationsForPlayer(player)
	end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
	for _, player in ipairs(getElementsByType("player")) do
		replaceAnimationsForPlayer(player)
	end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player, seat, door)
	if player == localPlayer and isBoatVehicle(source) then
		restoreBoatPedAnims(player)
	end
end)

addEventHandler("onClientPlayerVehicleEnter", localPlayer, function(vehicle, seat)
	if isBoatVehicle(vehicle) then
		restoreBoatPedAnims(localPlayer)
	end
end)