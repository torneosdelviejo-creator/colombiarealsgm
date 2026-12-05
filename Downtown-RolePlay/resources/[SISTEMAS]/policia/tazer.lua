local efectoBaleado = {}

function gomaGolda ( attacker, weapon, bodypart, loss )
	if not attacker or getElementType(attacker) ~= "player" then return end
	if weapon == 25 and getElementData(attacker, "gomaOn") then
		setElementHealth( source, getElementHealth( source ) + loss )
		if not efectoBaleado[source] then
			setElementHealth( source, getElementHealth( source ) - 3 )
			setPedAnimation( source, "WUZI", "CS_Dead_Guy", 1, false, false, false )
			efectoBaleado[source] = setTimer( function( p )
				efectoBaleado[p] = nil
			end, 15000, 1, source)
		end
	end
end
addEventHandler ( "onPlayerDamage", getRootElement (), gomaGolda )