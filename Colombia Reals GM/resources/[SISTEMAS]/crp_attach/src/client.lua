local function normalizeAttachArgs(...)
    local t = { ... }
    if #t >= 2 and isElement(t[1]) and getElementType(t[1]) == "player"
        and isElement(t[2]) and getElementType(t[2]) ~= "player" then
        t[1], t[2] = t[2], t[1]
    end
    return unpack(t)
end

addEvent("pAttach:receiveCache", true)
addEventHandler("pAttach:receiveCache", resourceRoot, function(_cache, _options)
    for _, data in pairs(_cache) do
        pAttach:attach(unpack(data))
    end

    if type(_options) == "table" then
        for key, value in pairs(_options) do
            if OPTIONS[key] ~= nil then
                OPTIONS[key] = value
            end
        end
    end
end)

function attach(...)
    return pAttach:attach(normalizeAttachArgs(...))
end
addEvent("pAttach:attach", true)
addEventHandler("pAttach:attach", resourceRoot, attach)

function detach(...)
    return pAttach:detach(...)
end
addEvent("pAttach:detach", true)
addEventHandler("pAttach:detach", resourceRoot, detach)

function detachAll(...)
    return pAttach:detachAll(...)
end
addEvent("pAttach:detachAll", true)
addEventHandler("pAttach:detachAll", resourceRoot, detachAll)

function setPositionOffset(...)
    return pAttach:setPositionOffset(...)
end
addEvent("pAttach:setPositionOffset", true)
addEventHandler("pAttach:setPositionOffset", resourceRoot, setPositionOffset)

function setRotationOffset(...)
    return pAttach:setRotationOffset(...)
end
addEvent("pAttach:setRotationOffset", true)
addEventHandler("pAttach:setRotationOffset", resourceRoot, setRotationOffset)

function setPed(...)
    return pAttach:setPed(...)
end
addEvent("pAttach:setPed", true)
addEventHandler("pAttach:setPed", resourceRoot, setPed)

function setBone(...)
    return pAttach:setBone(...)
end
addEvent("pAttach:setBone", true)
addEventHandler("pAttach:setBone", resourceRoot, setBone)

function setVisible(...)
    return pAttach:setVisible(...)
end

function setVisibleAll(...)
    return pAttach:setVisibleAll(...)
end

function invisibleAll(ped, bool)
    return pAttach:setVisibleAll(ped, bool)
end
addEvent("pAttach:invisibleAll", true)
addEventHandler("pAttach:invisibleAll", resourceRoot, invisibleAll)

function isAttached(...)
    return pAttach:isAttached(...)
end

function setDetails(...)
    return pAttach:setDetails(...)
end
addEvent("pAttach:setDetails", true)
addEventHandler("pAttach:setDetails", resourceRoot, setDetails)

function getDetails(...)
    return pAttach:getDetails(...)
end

function getAttacheds(...)
    return pAttach:getAttacheds(...)
end

function setConfigOption(...)
    return pAttach:setConfigOption(...)
end
addEvent("pAttach:setConfigOption", true)
addEventHandler("pAttach:setConfigOption", resourceRoot, setConfigOption)

addEventHandler("onClientResourceStart", resourceRoot, function()
    triggerServerEvent("pAttach:requestCache", resourceRoot)
end)
