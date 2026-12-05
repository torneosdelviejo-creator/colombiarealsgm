--[[ Invitación a bailar: Y acepta, N rechaza (sin comando). ]]

local keysBound = false

local function unbindProposalKeys()
    if not keysBound then
        return
    end
    unbindKey("y", "down", onDanceProposalKeyY)
    unbindKey("n", "down", onDanceProposalKeyN)
    keysBound = false
end

function onDanceProposalKeyY()
    unbindProposalKeys()
    triggerServerEvent("crp_anim:danceProposalResponse", resourceRoot, true)
end

function onDanceProposalKeyN()
    unbindProposalKeys()
    triggerServerEvent("crp_anim:danceProposalResponse", resourceRoot, false)
end

local function bindProposalKeys()
    if keysBound then
        return
    end
    bindKey("y", "down", onDanceProposalKeyY)
    bindKey("n", "down", onDanceProposalKeyN)
    keysBound = true
end

addEvent("crp_anim:danceProposalOffer", true)
addEventHandler("crp_anim:danceProposalOffer", root, function(inviter)
    if not isElement(inviter) or getElementType(inviter) ~= "player" then
        return
    end
    local name = getPlayerName(inviter) or "Jugador"
    outputChatBox("Invitación a bailar de " .. name .. ". Pulsa [Y] para aceptar o [N] para rechazar.", 200, 220, 100)
    bindProposalKeys()
end)

addEvent("crp_anim:danceProposalEnd", true)
addEventHandler("crp_anim:danceProposalEnd", root, function()
    unbindProposalKeys()
end)

-- Compatibilidad si el servidor aún dispara el evento antiguo al expirar el temporizador
addEvent("onClientRemoveAnimationProposal", true)
addEventHandler("onClientRemoveAnimationProposal", root, function()
    unbindProposalKeys()
end)

addEventHandler("onClientResourceStop", resourceRoot, function(stoppedRes)
    if stoppedRes == resourceRoot then
        unbindProposalKeys()
    end
end)
