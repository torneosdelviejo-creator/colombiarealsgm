Barber = Barber or {}

local function isFemaleModel(model)
    for _, id in ipairs(Config.FemaleIDs or {}) do
        if id == model then
            return true
        end
    end
    return false
end

function Barber.getGenderByPlayer(player)
    if not isElement(player) then
        return "male"
    end
    return isFemaleModel(getElementModel(player)) and "female" or "male"
end

function Barber.getModelsByGender(gender)
    local list = Config.Models and Config.Models[gender]
    if type(list) ~= "table" then
        return {}
    end
    return list
end

function Barber.getModelTypeDetails(player)
    return Barber.getModelsByGender(Barber.getGenderByPlayer(player))
end

function getModelTypeDetails(player)
    return Barber.getModelTypeDetails(player)
end
