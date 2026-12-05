addCommandHandler( "setskin",
	function( player, commandName, otherPlayer, skin )
		skin = tonumber( skin )
		if otherPlayer and skin then
			local other, name = exports.players:getFromName( player, otherPlayer )
			if other then
				local oldSkin = getElementModel( other )
				local characterID = exports.players:getCharacterID( other )
				if oldSkin == skin then
					outputChatBox( name .. " ya usas esta skin.", player, 255, 255, 0 )
				elseif characterID and setElementModel( other, skin ) then
					if exports.sql:query_free( "UPDATE characters SET skin = " .. skin .. " WHERE characterID = " .. characterID ) then
						outputChatBox( "Cambiada la skin de " .. name .. " a " .. skin, player, 0, 255, 153 )
						exports.players:updateCharacters( other )
					else
						outputChatBox( "Fallo con guardar la skin en la base de datos.", player, 255, 0, 0 )
						setElementModel( other, oldSkin )
					end
				else
					outputChatBox( "La skin " .. skin .. " es invalida.", player, 255, 0, 0 )
				end
			end
		else
			outputChatBox( "Syntax: /" .. commandName .. " [player] [skin]", player, 255, 255, 255 )
		end
	end,
	true
)

local INVIS_ACL_GROUPS = { "Helper", "Moderador", "GameOperator", "Administrador", "Desarrollador" }

local function canUseInvis(player)
	local account = getPlayerAccount(player)
	if not account or isGuestAccount(account) then
		return false
	end
	local accName = getAccountName(account)
	for _, groupName in ipairs(INVIS_ACL_GROUPS) do
		local group = aclGetGroup(groupName)
		if group and isObjectInACLGroup("user." .. accName, group) then
			return true
		end
	end
	return false
end

function toggleInvis(source)
	if not canUseInvis(source) then
		return
	end

	local invisible = getElementData(source, "staff.invisible") == true

	if not invisible then
		setElementData(source, "staff.invisible", true, true)
		setElementAlpha(source, 0)
		triggerClientEvent(root, "nmtgs:removePlayer", root, source)
		outputChatBox("#00ff00Has entrado en el modo invisible.", source, 0, 0, 0, true)
	else
		removeElementData(source, "staff.invisible")
		setElementAlpha(source, 255)
		triggerClientEvent(root, "nmtgs:addPlayer", root, source)
		outputChatBox("#ff0000Has salido del modo invisible.", source, 0, 0, 0, true)
	end
end

addCommandHandler("invisible", toggleInvis)

addEventHandler("onPlayerQuit", root, function()
	if getElementData(source, "staff.invisible") then
		removeElementData(source, "staff.invisible")
	end
end)

function rellenarTienda(thePlayer, command, int, productos)

	if hasObjectPermissionTo(thePlayer, "command.modchat", false) then

		if tonumber(int) and tonumber(productos) then

			local rellenar = exports.interiors:giveProductos(tonumber(int), tonumber(productos))

			if rellenar then

				outputChatBox('Tienda rellenada.', thePlayer, 0, 255, 100)
				outputChatBox("[ANUNCIO] La tienda ID "..tonumber(int).." ha sido rellenada con "..productos.." productos.", root, 0, 255, 200)

			else

				outputChatBox('Error en rellenar la tienda, intente con otro id de interior.', thePlayer, 255, 0, 100)

			end

		else

			outputChatBox('SYNTAX: /'..command..' [Id Interior] [Cantidad de suministros] ', thePlayer, 255, 100, 0)

		end
		
	end
end
addCommandHandler('rellenar', rellenarTienda)
addCommandHandler('rellenartienda', rellenarTienda)
addCommandHandler('rellenarint', rellenarTienda)

-- Tabla de estilos de pelea válidos
local fightStyles = {
    ["normal"] = 0,
    ["boxing"] = 5,
    ["kungfu"] = 6,
    ["kneehead"] = 7,
    ["grabkick"] = 15,
    ["elbow"] = 16,
}

-- Comando: /estilo nombre  o  /estilo ID
addCommandHandler("estilo", function(player, cmd, style)
    if not style then
        outputChatBox("#ff8800Uso: /estilo [normal/boxing/kungfu/kneehead/grabkick/elbow]", player, 255, 255, 255, true)
        return
    end

    -- Si el usuario escribe un número, intentar usarlo directo
    local styleID = tonumber(style)

    if styleID then
        if styleID >= 0 and styleID <= 255 then
            setPedFightingStyle(player, styleID)
            outputChatBox("#00ff00Estilo de pelea cambiado a ID: #ffffff" .. styleID, player, 255, 255, 255, true)
        else
            outputChatBox("#ff0000ID inválido. (0-255)", player, 255, 255, 255, true)
        end
        return
    end

    -- Si escribe texto, buscar en la tabla
    style = string.lower(style)
    local found = fightStyles[style]

    if found then
        setPedFightingStyle(player, found)
        outputChatBox("#00ff00Estilo de pelea cambiado a: #ffffff" .. style, player, 255, 255, 255, true)
    else
        outputChatBox("#ff0000Estilo no válido.", player, 255, 255, 255, true)
        outputChatBox("#ffaa00Estilos disponibles: #ffffffnormal, boxing, kungfu, kneehead, grabkick, elbow", player, 255, 255, 255, true)
    end
end)

addCommandHandler("boxear", function(p)
    setPedFightingStyle(p, 6) -- BOXING
    outputChatBox("Ahora tienes estilo de BOXEO (6)", p, 0, 255, 0)
end)

addCommandHandler("kungfu", function(p)
    setPedFightingStyle(p, 7) -- KUNGFU
    outputChatBox("Ahora tienes estilo KUNGFU (7)", p, 0, 255, 0)
end)

-- SERVER SIDE
addCommandHandler("miestilo", function(p)
    local estilo = getPedFightingStyle(p)
    if estilo then
        outputChatBox("Tu estilo de pelea actual es: "..estilo, p, 0, 255, 255)
    else
        outputChatBox("No se pudo obtener tu estilo de pelea.", p, 255, 0, 0)
    end
end)
