AptosShared = AptosShared or {}

local floorOrder = {
    "pb", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10",
    "11", "12", "13", "14", "15", "16", "17", "18", "19", "oficinas",
}

function AptosShared.getFloorOrder()
    return floorOrder
end

function AptosShared.parseFloor(raw)
    local label = tostring(raw or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if label == "" then
        return nil
    end
    if label == "pb" or label == "planta" or label == "baja" or label == "0" then
        return "pb"
    end
    if label == "oficinas" or label == "oficina" or label == "offices" or label == "21" then
        return "oficinas"
    end
    local n = tonumber(label)
    if n and n >= 1 and n <= 19 then
        return tostring(n)
    end
    return nil
end

function AptosShared.displayFloor(label)
    label = tostring(label or "")
    if label == "pb" then
        return "Planta Baja"
    end
    if label == "oficinas" then
        return "Oficinas"
    end
    return "Piso " .. label
end

function AptosShared.isApartmentFloor(label)
    label = tostring(label or "")
    local list = (AptosCfg and AptosCfg.apartmentFloors) or {}
    for _, f in ipairs(list) do
        if f == label then
            return true
        end
    end
    return false
end

function AptosShared.isPublicFloor(label)
    label = tostring(label or "")
    local map = (AptosCfg and AptosCfg.publicFloors) or {}
    return map[label] == true
end

function AptosShared.hashPassword(plain)
    plain = tostring(plain or "")
    local salt = (AptosCfg and AptosCfg.passwordSalt) or "isla_cossi"
    return hash("sha256", salt .. ":" .. plain)
end
