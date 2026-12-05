function getVersion( )
	return "1"
end

function message( text )
	outputServerLog( tostring( text ) )
	return true
end

function aviso( text )
	outputChatBox( tostring( text ), root, 255, 220, 0 )
	return true
end

addEventHandler( "onResourceStart", resourceRoot,
	function( )
		setGameType( "colombiarealsrp.gg" )
		setRuleValue( "version", getVersion( ) )
		setMapName( "Colombia Reals" )
		
		setTimer( 
			function( )
				outputServerLog( "[GMCore] Servidor iniciado — módulos GM unificados." )
			end, 50, 1
		)
	end
)

addEventHandler( "onResourceStop", resourceRoot,
	function( )
		removeRuleValue( "version" )
	end
)
