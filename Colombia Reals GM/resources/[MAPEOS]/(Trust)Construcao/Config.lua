--============================================================

--Desenvolvido por Trust Store: https://discord.gg/ah7Dgt7B4b

--============================================================

ConfigLicense = {

    license = "DU8-L2F-5Y8-HGY-TRUST" -- Sua licença
    
}

--Obs: Não sabe como ativar o mapa? dê uma olhada em nossos tutoriais: https://youtube.com/playlist?list=PLyk7YT4YZ3CoE5J9W9Q_QvRSDpAo1lZgn

--============================================================

configurar = {

sistemaelev = true, -- Sistema do elevador (true = sim | false = não)

idioma = "espanol", -- Idioma do sistema (portugues, english, espanol)

teclaacao = "k", -- Tecla para usar o sistema de elevador
teclasubir = "1", -- Tecla para subir o elevador
tecladescer = "2", -- Tecla para descer o elevador

lod = true, -- Renderizar o guindaste de longas distancias

idelev = 16218, -- Id do objeto do elevador


--------------------------------------------------------------------------------------------------------
-- Sistema de Infobox.
-- true = Ativado | false = Desativado
-- Se desativado, as mensagens serão exibidas no chat.
infobox = false, 

-- Função para integração com o sistema de notificações personalizado.
TrustnotifyS = function (player, message, type)
    exports['[HS]Notify_System']:notify(player, message, type) -- Coloque o seu sistema de notificação (Lado do Servidor)
end,

-- Configuração de tipos de mensagens no sistema de notificações.
info = "info",   -- Tipo de mensagem informativa
erro = "error",  -- Tipo de mensagem de erro
--------------------------------------------------------------------------------------------------------

    
}
