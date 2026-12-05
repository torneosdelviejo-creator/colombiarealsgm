--[[
            █▅▃▃▃▃▃▃▃▅█ https://discord.gg/SQUDj3DVU7 █▅▃▃▃▃▃▃▃▅█ 

    ██████╗  ██████╗ ███╗   ███╗ █████╗ ███╗   ██╗██████╗ ███████╗██╗   ██╗
    ██╔══██╗██╔═══██╗████╗ ████║██╔══██╗████╗  ██║██╔══██╗██╔════╝██║   ██║
    ██████╔╝██║   ██║██╔████╔██║███████║██╔██╗ ██║██║  ██║█████╗  ██║   ██║
    ██╔══██╗██║   ██║██║╚██╔╝██║██╔══██║██║╚██╗██║██║  ██║██╔══╝  ╚██╗ ██╔╝
    ██║  ██║╚██████╔╝██║ ╚═╝ ██║██║  ██║██║ ╚████║██████╔╝███████╗ ╚████╔╝ 
    ╚═╝  ╚═╝ ╚═════╝ ╚═╝     ╚═╝╚═╝  ╚═╝╚═╝  ╚═══╝╚═════╝ ╚══════╝  ╚═══╝  

            █▅▃▃▃▃▃▃▃▅█ https://discord.gg/SQUDj3DVU7 █▅▃▃▃▃▃▃▃▅█ 
]]--

configLicense = {
    ["User"] = "User ID (Discord)",
    ["Key"] = "User Key (Site)"
};

--[[
    Caso possua dúvidas de como utilizar o sistema, você poderá utilizar a nossa documentação!
    Porém, caso veja e ainda não sane as suas dúvidas, abra um ticket em nosso Discord.
    https://docs.romanscripter.com.br/

    --[==]-- --[==]-- --[==]-- --[==]-- --[==]-- --[==]-- --[==]-- --[==]-- --[==]-- --[==]-- --[==]--

    Si tienes dudas sobre cómo utilizar el sistema, ¡puedes utilizar nuestra documentación!
    Sin embargo, si lo ves y aún no se resuelven tus dudas, abre un ticket en nuestro Discord.
    https://docs.romanscripter.com.br/

    --[==]-- --[==]-- --[==]-- --[==]-- --[==]-- --[==]-- --[==]-- --[==]-- --[==]-- --[==]-- --[==]--

    If you have questions about how to use the system, you can use our documentation!
    However, if you see and your doubts are still not resolved, open a ticket on our Discord.
    https://docs.romanscripter.com.br/
]]--

--[[
    Configuração do Voice:
        local sPhone = getElementData(source, "call:ligacao");
        local lPhone = getElementData(localPlayer, "call:ligacao");

        if (sPhone == localPlayer and lPhone == source) then 
            if (not getElementData(source, "call:mute")) then
                setSoundEffectEnabled(source, "compressor", false);
                setSoundVolume(source, 4);
                setSoundPan(source, 0);
            end
        end   
    
    Funções exportadas:
        -- Setar algum número em outro jogador:
        exports['[RS]Phone']:setPlayerPhoneNumber(element, "000-000");

        -- Verificar se o número existe:
        exports['[RS]Phone']:isPlayerNumberExists("000-000");

        -- Pegar o jogador pelo número:
        exports['[RS]Phone']:getPlayerFromNumber("000-000");

        -- Abrir o celular por export:
        exports['[RS]Phone']:openPhone(element);
--]]

-- Adaptado para Colombia Reals / [GM]bank: usa bankmoney y bank (elementData), give/take vía exports bank
local function _getPlayerBankMoney(element)
    if not element or not isElement(element) then return 0 end
    local bank = getElementData(element, "bankmoney") or getElementData(element, "bank") or getElementData(element, "Banco")
    return bank and (tonumber(bank) or 0) or 0
end

local function _isBankAvailable()
    local res = getResourceFromName("bank")
    return res and getResourceState(res) == "running"
end

local function _givePlayerBankMoney(element, amount)
    if not element or not isElement(element) or not amount or amount <= 0 then return false end
    if _isBankAvailable() and exports.bank and exports.bank.darDinero then
        return exports.bank:darDinero(element, amount)
    end
    return false
end

local others = {
    ['getPlayerID'] = function(element)
        return getElementData(element, "playerid") or "N/A";
    end,

    ['getPlayerBankMoney'] = _getPlayerBankMoney,

    ['givePlayerBankMoney'] = _givePlayerBankMoney,

    ['takePlayerBankMoney'] = function(element, amount)
        if not element or not isElement(element) or not amount or amount <= 0 then return false end
        if _isBankAvailable() and exports.bank and exports.bank.quitarDinero then
            local ok, msg = exports.bank:quitarDinero(element, amount, "Transferencia celular")
            return ok == true
        end
        return false
    end,
};

local system = {
    ['language'] = "es", -- Idioma: es = español, pt-BR = portugués
    
    ['attributes'] = {
        hud = { -- Configurações da interface do seu servidor.
            use = true, -- Opção para aparecer / sumir a interface (hud, velocimetro e minimapa) do seu servidor (true para sim e false para não).
            showHud = function(element, state) -- função para aparecer / sumir a interface (hud, velocimetro e minimapa).
                local comps = {
                    "ammo", "weapon", "health", "armour", "clock",
                    "money", "breath", "area_name", "vehicle_name",
                    "radio", "wanted"
                }
                for _, c in ipairs(comps) do
                    setPlayerHudComponentVisible(c, state)
                end
                -- No tocar "radar": el minimapa lo gestiona sistema-radar/maximap; el celular solo oculta HUD vanilla.
                return;
            end 
        },

        webhook = {
            link = "", -- Link da WebHook do Discord.
            color = 16711680, -- Cor da webhook (https://gist.github.com/thomasbnt/b6f455e2c7d743b796917fa3c205f812).

            footer = { -- Informações do rodapé.
                text = "Colombia Reals",
                icon = ""
            },
        },

        min_transfer = 5000, -- Valor mínimo para transferencias.
        max_transfer = 1000000000, -- Monto máximo por transacción (1.000.000.000 COP).
        max_daily_transfers = 10, -- Máximo de transferencias diarias.

        open = {
            key = ",", -- Tecla coma (igual que phone_html)
            getItem = function(element)
                return getElementData(element, "numeroTelefono") and true or false;
            end
        },

        wallpapers = { -- Caminhos dos wallpapers.
            [1] = "assets/archives/imgs/wallpapers/01.png",
            [2] = "assets/archives/imgs/wallpapers/02.png",
            [3] = "assets/archives/imgs/wallpapers/03.png",
            [4] = "assets/archives/imgs/wallpapers/04.png",
            [5] = "assets/archives/imgs/wallpapers/05.png",
            [6] = "assets/archives/imgs/wallpapers/06.png",
            [7] = "assets/archives/imgs/wallpapers/07.png",
            [8] = "assets/archives/imgs/wallpapers/08.png",
            [9] = "assets/archives/imgs/wallpapers/09.png",
            [10] = "assets/archives/imgs/wallpapers/10.png"
        },

        fortune_tiger = { -- Configurações do Fortune Tiger.
            max_multiply = 15, -- Máximo de multiplicação que o sistema pode chegar.

            bets = { -- Valores disponíveis para apostar.
                100, 200, 300, 400, 500, 600, 700, 800, 900, 1000
            },

            percentages = { -- Porcentagem de sair as cartas (de 0 até 100).
                gem = 20,
                coin = 25,
                card = 25,
                gold = 20,
                wild = 15,
                blue = 30,
                orange = 80
            },

            multiplier = { -- Valores que serão multiplicados ao cair 3 iguais.
                gem = 3,
                coin = 3,
                card = 2,
                gold = 5,
                wild = 15,
                blue = 1.5,
                orange = 1.25
            }
        },

        calls = { -- Configurações dos chamados.
            ['0'] = { -- Staff
                permissions = {"Console", "Admin"}, -- permissões para ver o chamado.
                createPlayerBlip = function(element, staff)
                    return createBlipAttachedTo(element, 41, 2, 255, 255, 255, 255, 0, 999, staff);
                end,

                createCall = function(element, staff, reason)
                    return outputChatBox("\n* O(A) #FFFF00"..(getPlayerName(element)).." #FFFFFF(#FFFF00"..(others.getPlayerID(element)).."#FFFFFF) realizou um chamado staff!\nMotivo: #FFFF00"..(reason).."\n", staff, 255, 255, 255, true);
                end
            },

            ['153'] = { -- Mecânico
                permissions = {"Console", "Admin"}, -- permissões para ver o chamado.
                createPlayerBlip = function(element, mechanic)
                    return createBlipAttachedTo(element, 41, 2, 255, 255, 255, 255, 0, 999, mechanic);
                end,

                createCall = function(element, mechanic, reason)
                    return outputChatBox("\n* O(A) #FFFF00"..(getPlayerName(element)).." #FFFFFF(#FFFF00"..(others.getPlayerID(element)).."#FFFFFF) realizou um chamado mecânico!\nMotivo: #FFFF00"..(reason).."\n", mechanic, 255, 255, 255, true);
                end
            },

            ['190'] = { -- Policial
                permissions = {"Console", "Admin"}, -- permissões para ver o chamado.
                createPlayerBlip = function(element, police)
                    return createBlipAttachedTo(element, 41, 2, 255, 255, 255, 255, 0, 999, police);
                end,

                createCall = function(element, police, reason)
                    return outputChatBox("\n* O(A) #FFFF00"..(getPlayerName(element)).." #FFFFFF(#FFFF00"..(others.getPlayerID(element)).."#FFFFFF) realizou um chamado policial!\nMotivo: #FFFF00"..(reason).."\n", police, 255, 255, 255, true);
                end
            },

            ['192'] = { -- Samu
                permissions = {"Console", "Admin"}, -- permissões para ver o chamado.
                createPlayerBlip = function(element, medic)
                    return createBlipAttachedTo(element, 41, 2, 255, 255, 255, 255, 0, 999, medic);
                end,

                createCall = function(element, medic, reason)
                    return outputChatBox("\n* O(A) #FFFF00"..(getPlayerName(element)).." #FFFFFF(#FFFF00"..(others.getPlayerID(element)).."#FFFFFF) realizou um chamado médico!\nMotivo: #FFFF00"..(reason).."\n", medic, 255, 255, 255, true);
                end
            }
        }
    },
};

local language = {
    ['pt-BR'] = {
        ['panel'] = {
            ['days'] = {
                ['sunday'] = "Dom", 
                ['monday'] = "Seg", 
                ['tuesday'] = "Ter", 
                ['wednesday'] = "Qua", 
                ['thursday'] = "Qui", 
                ['friday'] = "Sex", 
                ['saturday'] = "Sáb",
            },

            ['months'] = {
                ['january'] = "janeiro",
                ['february'] = "fevereiro",
                ['march'] = "março",
                ['april'] = "abril",
                ['may'] = "maio",
                ['june'] = "junho",
                ['july'] = "julho",
                ['august'] = "agosto",
                ['september'] = "setembro",
                ['october'] = "outubro",
                ['november'] = "novembro",
                ['december'] = "dezembro"
            },

            ['apps'] = {
                ['bank'] = "NuBank",
                ['camera'] = "Câmera",
                ['galery'] = "Fotos",
                ['instagram'] = "Instagram",
                ['settings'] = "Config",
                ['whatsapp'] = "ZapZap",
                ['contacts'] = "Contatos",
                ['telephone'] = "Telefone",
                ['calculator'] = "Calculadora",
                ['garage'] = "Garagem",
                ['fortune tiger'] = "Fortune\nTiger",
                ['darkweb'] = "Dark Web"
            },

            ['lockscreen'] = {
                ['slide to unlock'] = "Deslize para desbloquear",
                ['new notification'] = "Nova notificação",
                ['sent you'] = "O(A) ${contact} enviou mensagem",
            },

            ['settings'] = {
                ['on'] = "Ativado",
                ['off'] = "Desativado",
                ['back'] = "Voltar",
                ['next'] = "Próximo",
                ['home'] = "Inicial",
                ['block'] = "Bloqueio",
                ['title'] = "Configurações",
                ['infos'] = "Informações",
                ['reset'] = "Formatar Celular",
                ['apply'] = "Aplicar",
                ['number'] = "Número",
                ['proceed'] = "Prosseguir",
                ['previous'] = "Anterior",
                ['call sound'] = "Som de chamadas",
                ['wallpaper title'] = "Wallpaper",
                ['choose the screen'] = "Escolha a tela que deseja:",
                ['call from strangers'] = "Lig. de estranhos",
                ['wallpaper description'] = "Altere o papel de parede."
            },

            ['bank'] = {
                ['next'] = "Prosseguir",
                ['back'] = "Voltar",
                ['cancel'] = "Cancelar",
                ['welcome'] = "Olá, ${user}",
                ['extract'] = "Extratos",
                ['balance'] = "Saldo",
                ['to user'] = "para ${nick}",
                ['transfer'] = "PIX",
                ['player id'] = "Informe-nos o passaporte do(a)\njogador(a)",
                ['back to menu'] = "Pronto",
                ['who is this for'] = "Para quem você deseja\ntransferir?",
                ['transfer success'] = "Pronto!",
                ['extract transfer'] = "Transferência",
                ['last transaction'] = "Última transação",
                ['what is the value'] = "Qual é o valor da sua\ntransferência?",
                ['balance disponible'] = "Saldo disponível em conta",
            },

            ['telephone'] = {
                ['save'] = "Salvar",
                ['name'] = "Nome",
                ['edit'] = "Editar",
                ['send'] = "Enviar",
                ['medic'] = "Ambulância",
                ['staff'] = "Deus",
                ['recuse'] = "Recusar",
                ['accept'] = "Atender",
                ['cancel'] = "Cancelar",
                ['number'] = "Número",
                ['police'] = "Policial",
                ['delete'] = "Excluir",
                ['search'] = "Buscar contato...",
                ['calling'] = "Ligando...",
                ['contact'] = "Contatos",
                ['stranger'] = "Desconhecido(a)",
                ['keyboard'] = "Teclado",
                ['mechanic'] = "Mecânico",
                ['telephone'] = "Celular",
                ['emergency'] = "Emergência",
                ['send call'] = "Enviar chamado",
                ['new contact'] = "Novo contato",
                ['edit contact'] = "Editar contato",
                ['delete contact'] = "Deletar contato",
                ['you want to delete the contact'] = "Você deseja excluir o contato do(a) ${name}?",
            },
            ['garage'] = {
                ['title'] = "Minha Garagem",
                ['search'] = "Buscar por nome ou ID...",
                ['no vehicles'] = "Você não tem veículos",
                ['in garage'] = "Na garagem",
                ['in use'] = "Em uso",
                ['request'] = "Solicitar",
                ['request cost'] = "$10M · 15s",
                ['spawn'] = "Retirar",
            },
            ['darkweb'] = {
                ['shop'] = "Loja",
                ['cart'] = "Carrinho",
                ['order'] = "Pedido",
                ['empty shop'] = "Nenhum produto",
                ['empty cart'] = "Carrinho vazio",
                ['total'] = "Total",
                ['pay cash'] = "Efectivo",
                ['pay transfer'] = "Transferência",
                ['active order'] = "Você já tem um pedido ativo",
                ['no order'] = "Nenhum pedido ativo",
                ['delivery'] = "Ponto de entrega",
                ['pay on delivery'] = "Pagar na entrega:",
                ['paid'] = "Pago:",
                ['awaiting pickup'] = "Aguardando retirada",
                ['collect'] = "Retirar pedido",
                ['collect hint'] = "Vá ao marcador no mapa. Use este botão ou /recogerdark perto do contato.",
                ['processing'] = "Processando pedido...",
                ['order created'] = "Pedido confirmado. Vá à aba Pedido.",
            },
            ['whatsapp'] = {
                ['chats'] = "Conversas",
                ['no chats'] = "Nenhuma conversa",
                ['type message'] = "Digite uma mensagem...",
                ['new chat'] = "Nova conversa",
                ['select contact'] = "Selecione um contato",
                ['no contacts'] = "Você não tem contatos",
            },
            ['fortune'] = {
                ['cancel'] = "Cancelar",
                ['balance'] = "Saldo: ",
                ['max bet'] = "Aposta máxima",
                ['mega gain'] = "MEGA GANHO",
                ['start game'] = "Começar jogo",
                ['footer text'] = "APOSTE AGORA E GANHE ATÉ 2500X",
                ['information'] = "Pressione \"#E5B72EENTER#FFFFFF\" para voltar.",
                ['loading game'] = "Carregando jogo...",
            }
        },

        ['messages'] = {
            ['main'] = {
                ["you don't have a phone"] = "Você não possui um celular!",
            },

            ['settings'] = {
                ['copy number'] = "O seu número foi copiado!",
                ['reset cell phone'] = "O seu celular foi resetado.",
                ['applied wallpaper'] = "O wallpaper foi aplicado!",
                ['wallpaper not selected'] = "Você não selecionou o wallpaper!"
            },

            ['bank'] = {
                ['id not entered'] = "O ID não foi inserido!",
                ['player not found'] = "O(A) jogador(a) não foi encontrado.",
                ['price not entered'] = "O preço não foi inserido!",
                ['you do not have money'] = "Você não possui dinheiro o suficiente!",
                ['you received a transfer'] = "Você recebeu uma transferência bancária.",
                ['the value entered is too high'] = "O valor inserido é muito alto!",
                ['max daily transfers reached'] = "Você atingiu o limite de transferências diárias!",
                ['this transfer has been completed'] = "A sua transferência foi realizada!",
            },

            ['telephone'] = {
                ['number coppied'] = "O número foi copiado!",
                ['name not entered'] = "O nome do contato não foi inserido!",
                ['number not entered'] = "O número do contato não foi inserido!",
                ['wait to call again'] = "Aguarde alguns minutos para realizar um chamado novamente!",
                ['you saved this contact'] = "Você salvou o contato em seu celular!",
                ["you can't call yourself"] = "Você não pode ligar para sí mesmo.",
                ['the reason not inserted'] = "Você não inseriu o motivo do chamado.",
                ['you are receiving a call'] = "Você está recebendo uma ligação...",
                ['this player is not online'] = "O(A) jogador(a) não está disponível!",
                ['you are calling the player'] = "Você está ligando para o(a) jogador(a).",
                ['the player refused the call'] = "O(A) jogador(a) desligou a chamada.",
                ['this contact already exists'] = "O contato inserido já existe! (número ou nome)",
                ['this phone number not inserted'] = "O número de telefone não foi inserido!",
                ['this contact cannot be modified'] = "Esse contato não pode ser modificado.",
                ['this contact name already exists'] = "O nome do contato inserido já existe!",
                ['this phone number does not exist'] = "O número de telefone não existe!",
                ['this player is already on a call'] = "O(A) jogador(a) já está em uma chamada.",
                ['the player does not accept calls from strangers'] = "O(A) jogador(a) não aceita ligação de estranhos.",
            },

            ['fortune'] = {
                ['bet not selected'] = "A sua aposta não foi selecionada.",
                ['you dont have money'] = "Você não possui dinheiro o suficiente!",
                ['wait for the spin to finish before you start another one'] = "Aguarde o giro finalizar para você iniciar outro.",
            }
        },

        ['discord'] = {
            ['bank'] = {
                ['title'] = "[Phone System] Banco",
                ['description'] = "Uma transferência foi realizada.",

                ['price'] = "💵 Preço",
                ['sent by'] = "👤 Enviado por",
                ['received by'] = "👤 Recebido por",
            }
        }
    },

    ['es'] = {
        ['panel'] = {
            ['days'] = {
                ['sunday'] = "Dom", ['monday'] = "Lun", ['tuesday'] = "Mar",
                ['wednesday'] = "Mié", ['thursday'] = "Jue", ['friday'] = "Vie",
                ['saturday'] = "Sáb",
            },
            ['months'] = {
                ['january'] = "enero", ['february'] = "febrero", ['march'] = "marzo",
                ['april'] = "abril", ['may'] = "mayo", ['june'] = "junio",
                ['july'] = "julio", ['august'] = "agosto", ['september'] = "septiembre",
                ['october'] = "octubre", ['november'] = "noviembre", ['december'] = "diciembre"
            },
            ['apps'] = {
                ['bank'] = "Banco", ['camera'] = "Cámara", ['galery'] = "Fotos", ['instagram'] = "Instagram",
                ['settings'] = "Ajustes", ['whatsapp'] = "WhatsApp", ['contacts'] = "Contactos",
                ['telephone'] = "Teléfono", ['calculator'] = "Calculadora", ['garage'] = "Garaje", ['fortune tiger'] = "Fortune Tiger", ['darkweb'] = "Dark Web"
            },
            ['lockscreen'] = {
                ['slide to unlock'] = "Desliza para desbloquear",
                ['new notification'] = "Nueva notificación",
                ['sent you'] = "${contact} te envió un mensaje",
            },
            ['settings'] = {
                ['on'] = "Activado", ['off'] = "Desactivado", ['back'] = "Volver",
                ['next'] = "Siguiente", ['home'] = "Inicio", ['block'] = "Bloqueo",
                ['title'] = "Configuración", ['infos'] = "Información",
                ['reset'] = "Formatear celular", ['apply'] = "Aplicar", ['number'] = "Número",
                ['proceed'] = "Continuar", ['previous'] = "Anterior",
                ['call sound'] = "Sonido de llamadas",
                ['wallpaper title'] = "Fondo de pantalla",
                ['choose the screen'] = "Elige la pantalla que deseas:",
                ['call from strangers'] = "Llamadas de desconocidos",
                ['wallpaper description'] = "Cambiar el fondo de pantalla."
            },
            ['bank'] = {
                ['next'] = "Continuar", ['back'] = "Volver", ['cancel'] = "Cancelar",
                ['welcome'] = "Hola, ${user}", ['extract'] = "Extractos",
                ['balance'] = "Saldo", ['to user'] = "para ${nick}",
                ['transfer'] = "Transferir", ['player id'] = "Ingresa el ID del jugador",
                ['back to menu'] = "Listo",
                ['who is this for'] = "¿A quién deseas transferir?",
                ['transfer success'] = "¡Listo!",
                ['extract transfer'] = "Transferencia",
                ['last transaction'] = "Última transacción",
                ['what is the value'] = "¿Cuál es el monto a transferir?",
                ['balance disponible'] = "Saldo disponible",
            },
            ['telephone'] = {
                ['save'] = "Guardar", ['name'] = "Nombre", ['edit'] = "Editar",
                ['send'] = "Enviar", ['medic'] = "Ambulancia", ['staff'] = "Staff",
                ['recuse'] = "Rechazar", ['accept'] = "Contestar", ['cancel'] = "Cancelar",
                ['number'] = "Número", ['police'] = "Policía", ['delete'] = "Eliminar",
                ['search'] = "Buscar contacto...", ['calling'] = "Llamando...",
                ['contact'] = "Contactos", ['stranger'] = "Desconocido",
                ['keyboard'] = "Teclado", ['mechanic'] = "Mecánico",
                ['telephone'] = "Teléfono", ['emergency'] = "Emergencia",
                ['send call'] = "Enviar llamado", ['new contact'] = "Nuevo contacto",
                ['edit contact'] = "Editar contacto", ['delete contact'] = "Eliminar contacto",
                ['you want to delete the contact'] = "¿Eliminar el contacto ${name}?",
            },
            ['whatsapp'] = {
                ['chats'] = "Chats",
                ['no chats'] = "No hay conversaciones",
                ['type message'] = "Escribe un mensaje...",
                ['new chat'] = "Nueva conversación",
                ['select contact'] = "Selecciona un contacto",
                ['no contacts'] = "No tienes contactos",
            },
            ['garage'] = {
                ['title'] = "Mi Garaje",
                ['search'] = "Buscar por nombre o ID...",
                ['no vehicles'] = "No tienes vehículos",
                ['in garage'] = "En garaje",
                ['in use'] = "En uso",
                ['request'] = "Solicitar",
                ['request cost'] = "$10M · 15s",
                ['spawn'] = "Sacar",
            },
            ['darkweb'] = {
                ['shop'] = "Tienda",
                ['cart'] = "Carrito",
                ['order'] = "Pedido",
                ['empty shop'] = "Sin productos",
                ['empty cart'] = "Carrito vacío",
                ['total'] = "Total",
                ['pay cash'] = "Efectivo",
                ['pay transfer'] = "Transferencia",
                ['active order'] = "Ya tienes un pedido activo",
                ['no order'] = "No hay pedidos activos",
                ['delivery'] = "Punto de entrega",
                ['pay on delivery'] = "Pagar al recoger:",
                ['paid'] = "Pagado:",
                ['awaiting pickup'] = "Esperando recogida",
                ['collect'] = "Recoger pedido",
                ['collect hint'] = "Ve al marcador en el mapa. Usa este botón o /recogerdark cerca del contacto.",
                ['processing'] = "Procesando pedido...",
                ['order created'] = "Pedido confirmado. Ve a la pestaña Pedido.",
            },
            ['fortune'] = {
                ['cancel'] = "Cancelar", ['balance'] = "Saldo: ",
                ['max bet'] = "Apuesta máxima", ['mega gain'] = "MEGA GANANCIA",
                ['start game'] = "Comenzar juego",
                ['footer text'] = "APUESTA AHORA Y GANA HASTA 2500X",
                ['information'] = "Pulsa #E5B72EENTER#FFFFFF para volver.",
                ['loading game'] = "Cargando juego...",
            }
        },
        ['messages'] = {
            ['main'] = { ["you don't have a phone"] = "¡No tienes un celular!" },
            ['settings'] = {
                ['copy number'] = "¡Número copiado!",
                ['reset cell phone'] = "Celular restaurado.",
                ['applied wallpaper'] = "¡Fondo aplicado!",
                ['wallpaper not selected'] = "¡No seleccionaste un fondo!"
            },
            ['bank'] = {
                ['id not entered'] = "¡No ingresaste el ID!",
                ['player not found'] = "Jugador no encontrado.",
                ['price not entered'] = "¡No ingresaste el monto!",
                ['you do not have money'] = "¡No tienes suficiente dinero!",
                ['you received a transfer'] = "Recibiste una transferencia.",
                ['the value entered is too high'] = "¡El monto es muy alto!",
                ['max daily transfers reached'] = "¡Has alcanzado el límite de transferencias diarias!",
                ['this transfer has been completed'] = "¡Transferencia realizada!",
            },
            ['telephone'] = {
                ['number coppied'] = "¡Número copiado!",
                ['name not entered'] = "¡Ingresa el nombre del contacto!",
                ['number not entered'] = "¡Ingresa el número del contacto!",
                ['wait to call again'] = "Espera unos minutos para llamar de nuevo.",
                ['you saved this contact'] = "¡Contacto guardado!",
                ["you can't call yourself"] = "No puedes llamarte a ti mismo.",
                ['the reason not inserted'] = "Ingresa el motivo del llamado.",
                ['you are receiving a call'] = "Te están llamando...",
                ['this player is not online'] = "¡El jugador no está conectado!",
                ['you are calling the player'] = "Llamando al jugador...",
                ['the player refused the call'] = "El jugador rechazó la llamada.",
                ['this contact already exists'] = "¡Ese contacto ya existe!",
                ['this phone number not inserted'] = "¡Ingresa el número!",
                ['this contact cannot be modified'] = "Este contacto no se puede modificar.",
                ['this contact name already exists'] = "¡Ese nombre ya existe!",
                ['this phone number does not exist'] = "¡Ese número no existe!",
                ['this player is already on a call'] = "El jugador ya está en una llamada.",
                ['the player does not accept calls from strangers'] = "No acepta llamadas de desconocidos.",
            },
            ['fortune'] = {
                ['bet not selected'] = "Selecciona una apuesta.",
                ['you dont have money'] = "¡No tienes suficiente dinero!",
                ['wait for the spin to finish before you start another one'] = "Espera a que termine el giro.",
            }
        },
        ['discord'] = {
            ['bank'] = {
                ['title'] = "[Phone System] Banco",
                ['description'] = "Se realizó una transferencia.",
                ['price'] = "💵 Monto", ['sent by'] = "👤 Enviado por", ['received by'] = "👤 Recibido por",
            }
        }
    }
};

local notify = {
    ['success'] = "success",
    ['warning'] = "warning",
    ['error'] = "error",
    ['info'] = "info"
};

local NOTIFY_TITLE = "Celular"

local function crpNotifyPush(target, message, ntype)
    local t = notify[ntype] or "info"
    local msg = tostring(message or "")

    local res = getResourceFromName("crp_notify")
    if not res or getResourceState(res) ~= "running" then
        if localPlayer then
            outputChatBox(msg, 255, 255, 255, true)
        elseif isElement(target) and getElementType(target) == "player" then
            outputChatBox(msg, target, 255, 255, 255, true)
        end
        return false
    end

    local ex = exports["crp_notify"]
    if not ex then
        return false
    end

    if localPlayer then
        if t == "success" and ex.AddSuccess then
            return ex:AddSuccess(NOTIFY_TITLE, msg)
        elseif t == "error" and ex.AddError then
            return ex:AddError(NOTIFY_TITLE, msg)
        elseif t == "warning" and ex.AddWarning then
            return ex:AddWarning(NOTIFY_TITLE, msg)
        elseif t == "info" and ex.AddInfo then
            return ex:AddInfo(NOTIFY_TITLE, msg)
        elseif ex.AddDefault then
            return ex:AddDefault(t, NOTIFY_TITLE, msg)
        end
        return false
    end

    if not isElement(target) or getElementType(target) ~= "player" then
        return false
    end
    if t == "success" and ex.AddSuccess then
        return ex:AddSuccess(target, NOTIFY_TITLE, msg)
    elseif t == "error" and ex.AddError then
        return ex:AddError(target, NOTIFY_TITLE, msg)
    elseif t == "warning" and ex.AddWarning then
        return ex:AddWarning(target, NOTIFY_TITLE, msg)
    elseif t == "info" and ex.AddInfo then
        return ex:AddInfo(target, NOTIFY_TITLE, msg)
    elseif ex.AddDefault then
        return ex:AddDefault(target, t, NOTIFY_TITLE, msg)
    end
    return false
end

local geral = {
    ['sNotify'] = function(element, message, type)
        return crpNotifyPush(element, message, type)
    end,

    ['cNotify'] = function(element, message, type)
        return crpNotifyPush(element, message, type)
    end
};

function getSystemLanguage(type, window, index)
    return language[system.language][type][window][index];
end

function getSettings()
    return system, others, geral;
end