-- Solo animación de huesos al hablar por Z. El modelo 3D lo gestiona crp_accesorios (slot "radio").
RadioBoneConfig = {
	previewActive = false,

	boneOrder = { 5, 31, 32, 33, 34, 35, 36 },
	-- Copiado desde /radiotune (posición del modelo → crp_accesorios config.lua)
-- Copiado desde /radiotune (posición del modelo → crp_accesorios config.lua)

	bones = {
		[5] = {39, 23, 0},
		[31] = {134, 58, 269},
		[32] = {299, 321, 21},
		[33] = {62.5, 210, 17.5},
		[34] = {136.8, 0, 360},
		[35] = {7.2, 0, 0},
		[36] = {14.4, 349.2, 360},
	},
}

function getRadioBoneAnimTable()
	return RadioBoneConfig.bones
end

function isRadioEquipped(player)
	if not isElement(player) then return false end
	return getElementData(player, "radio:Estado") == true
end

function isRadioTunePreviewActive()
	return RadioBoneConfig.previewActive == true
end
