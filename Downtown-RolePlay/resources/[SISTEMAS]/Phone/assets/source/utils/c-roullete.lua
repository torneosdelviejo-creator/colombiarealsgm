roulette = {}
local private = {}

local function respc(scale)
    return responsive("w/h", scale);
end

local _dxDrawText = dxDrawText;
local function dxDrawText(text, x, y, width, height, ...)
    return _dxDrawText(text, x, y, (x + width), (y + height), ...);
end

function roulette:create(list, x, y, w, h, time, scrolls)
    
    if (#list <= 0) then
        return error('A lista precisa ser maior que 0')
    end

    local instance = {}

    instance.scrolls = scrolls or 20 -- em scrolls apenas valores decimais, 10, 20, 30, 40, 50, etc
    instance.frame = {x = x, y = y}
    instance.move = nil
    instance.time = time or 1000
    instance.w = w or 50
    instance.h = h or 50
    instance.list = list

    private[instance] = instance
    private[instance].visual = {}
    
    for i = 1, instance.scrolls do
        private[instance].visual[i] = getRandomItem(list);
    end

    setmetatable(instance, {__index = self})
    
    return instance
end

function roulette:render(alpha, x)
    local frame, w, h  = self.frame, self.w, self.h
    local moviment = (self.move and self.move:get()[1] or frame.y + (2 * respc(h)))

    for position, item in ipairs(private[self].visual) do
        local position = (position - 1);
        if ((frame.y + respc(moviment)) - (position * respc(h)) < frame.y + (3 * respc(h)) and (frame.y + respc(moviment)) - (position * respc(h)) > frame.y - (3 * respc(h))) then
            dxDrawImage(x + frame.x, (frame.y + respc(moviment)) - (position * respc(h)), respc(w), respc(h), "assets/archives/imgs/apps/fortune_tiger/cards/"..(item.name)..".png", 0, 0, 0, tocolor(255, 255, 255, alpha), true)
        end
    end
end

function roulette:start()
    if (not self.move) then
        self.move = Animation({0, 0, 0}, {((self.scrolls/2) * self.h), 0, 0}, self.time or 1000, 'InOutQuad')
        return;
    end

    self:restart();
    return;
end

function roulette:restart()
    private[self].visual = {}
    
    for i = 1, self.scrolls do
        private[self].visual[i] = getRandomItem(self.list)
    end

    if (self.move) then
        self.move:destroy()
        self.move = Animation({0, 0, 0}, {((self.scrolls/2) * self.h), 0, 0}, self.time or 1000, 'InOutQuad')
    end
end

function roulette:isStarted()
    local properties = (self.move and self.move:getValues() or {tick = 0, time = 0})
    return (getTickCount() - properties.tick) < properties.time
end

function roulette:getResult()
    local scroll = (self.scrolls/2) + 1
    return {private[self].visual[scroll + 1], private[self].visual[scroll], private[self].visual[scroll - 1]}
end

function Roulette(...)
    return roulette:create(...)
end

function getWeight(table)
    local weight = 0
    for _, item in pairs(table) do
        weight = weight + item.percent
    end
    return weight
end

function getItem(table, weight)
    local counter = 0;
    local random = math.random(1, weight)
    for pos, item in pairs(table) do
        counter = counter + item.percent;
        if (random <= counter) then
            return {name = item.name, percent = item.percent};
        end
    end
end

function getRandomItem(table)
    return getItem(table, getWeight(table));
end