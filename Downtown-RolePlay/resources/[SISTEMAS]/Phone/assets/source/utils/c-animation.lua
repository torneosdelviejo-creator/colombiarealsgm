animation = {}
local private = {}

function animation:create(inicial, final, time, easing)
    assert(type(inicial) == 'table', 'INICIAL value must be a table, got '..type(inicial))
    assert(type(final) == 'table', 'FINAL value must be a table, got '..type(final))
    assert(type(time) == 'number', 'TIME value must be a number, got '..type(time))

    local instance = {
        inicial = inicial,
        final = final,
        time = time,
        easing = easing or 'Linear',
        tick = getTickCount(),
        value = {0, 0, 0}
    }
    private[instance] = instance

    setmetatable(instance, {__index = self})

    return instance;
end

function animation:updateTick()
    private[self].tick = getTickCount()
end

function animation:updateValues(inicial, final, time, easing)
    assert(type(inicial) == 'table', 'INICIAL value must be a table, got '..type(inicial))
    assert(type(final) == 'table', 'FINAL value must be a table, got '..type(final))

    if (#inicial ~= 3 or #final ~= 3) then
        return error('... #2')
    end

    private[self] = {
        inicial = inicial or {0, 0, 0},
        final = final or {0, 0, 0},
        easing = easing or private[self].easing,
        time = time or private[self].time,
        tick = getTickCount(),
        value = private[self].value or 0
    }
end

function animation:get()
    private[self].value = {interpolateBetween(private[self].inicial[1], private[self].inicial[2], private[self].inicial[3], private[self].final[1], private[self].final[2], private[self].final[3], (getTickCount() - private[self].tick) / private[self].time, private[self].easing)}
    return private[self].value
end    

function animation:getValues()
    return {
        tick = private[self].tick,
        time = private[self].time,
        currentValue = private[self].value
    }
end

function animation:destroy()
    private[self] = nil
end

function destroyAllAnimations()
    private = {}
end 

function Animation(...)
    return animation:create(...)
end