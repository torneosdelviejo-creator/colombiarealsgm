local messages = {
	"¿Quieres Adquirir Una Faccion? Entra a Discord y Abre Ticket!",
  	"Entra A Nuestro Discord, y Te Pondras Al Tanto De las Novedades!",
  	"¿Necesitas Ayuda?,Manda /duda o si la ayuda es externa,usa los tickets de discord!",
	"Necesitas Buscar Empleo? '/ct' ",
	"¿Quieres ser VIP? Compre via Discord en Ticket!",
    "Recuerda que tenemos comandos para optimizar: /fpsboost y /antilag. Te esperamos!",
}

local interval = 1
local prefix = "#FFFFFF[Colombia #05FFF2Reals#FFFFFF] "

function outputRandomMessage()
	local msg = messages[math.random(#messages)]
	outputChatBox(prefix..msg, root, 255, 255, 255, true)
end
setTimer ( outputRandomMessage, interval * 120 * 1000, 0 )

