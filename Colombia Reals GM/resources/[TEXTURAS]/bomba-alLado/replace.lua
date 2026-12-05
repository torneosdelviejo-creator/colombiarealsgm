function Loja ()
Lojatxd = engineLoadTXD ( "idlewood6_lae.txd" )
engineImportTXD ( Lojatxd, 5628 )

end
addEventHandler( "onClientResourceStart", getResourceRootElement(getThisResource()), Loja )