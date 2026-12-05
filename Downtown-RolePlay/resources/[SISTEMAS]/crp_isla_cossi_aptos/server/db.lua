local apartments = {} -- floor_label -> row
local building = {
    ownerCharacterID = 0,
    claimedAt = 0,
}
local buildingManagers = {} -- [characterID] = true

local function ensureTables()
    if not exports.sql or not exports.sql.create_table then
        outputDebugString("[crp_isla_cossi_aptos] exports.sql.create_table no disponible.", 1)
        return false
    end

    exports.sql:create_table("isla_cossi_building", {
        { name = "id", type = "int(11)", primary_key = true, auto_increment = 1 },
        { name = "owner_characterID", type = "int(11)", default = "0" },
        { name = "claimed_at", type = "int(11)", default = "0" },
    })

    exports.sql:create_table("isla_cossi_apartments", {
        { name = "floor_label", type = "varchar(16)", primary_key = true },
        { name = "owner_characterID", type = "int(11)", default = "0" },
        { name = "password_hash", type = "varchar(64)", default = "" },
        { name = "price", type = "int(11)", default = "0" },
        { name = "for_sale", type = "tinyint(1)", default = "0" },
        { name = "updated_at", type = "int(11)", default = "0" },
    })

    exports.sql:create_table("isla_cossi_building_managers", {
        { name = "character_id", type = "int(11)", primary_key = true },
        { name = "added_at", type = "int(11)", default = "0" },
    })
    return true
end

local function seedApartments()
    local defaultPrice = tonumber(AptosCfg.defaultSalePrice) or 250000
    for _, floor in ipairs(AptosCfg.apartmentFloors or {}) do
        if not apartments[floor] then
            exports.sql:query_free(
                "INSERT INTO isla_cossi_apartments (floor_label, owner_characterID, password_hash, price, for_sale, updated_at) VALUES ('%s', 0, '', " ..
                    defaultPrice .. ", 1, " .. getRealTime().timestamp .. ")",
                floor
            )
            apartments[floor] = {
                floor_label = floor,
                owner_characterID = 0,
                password_hash = "",
                price = defaultPrice,
                for_sale = 1,
                updated_at = getRealTime().timestamp,
            }
        end
    end
end

function AptosDB_load()
    ensureTables()

    local brow = exports.sql:query_assoc_single("SELECT * FROM isla_cossi_building ORDER BY id ASC LIMIT 1")
    if not brow then
        exports.sql:query_insertid(
            "INSERT INTO isla_cossi_building (owner_characterID, claimed_at) VALUES (0, 0)"
        )
        brow = exports.sql:query_assoc_single("SELECT * FROM isla_cossi_building ORDER BY id ASC LIMIT 1")
    end
    if brow then
        building.ownerCharacterID = tonumber(brow.owner_characterID) or 0
        building.claimedAt = tonumber(brow.claimed_at) or 0
    end

    apartments = {}
    local rows = exports.sql:query_assoc("SELECT * FROM isla_cossi_apartments") or {}
    for _, row in ipairs(rows) do
        apartments[tostring(row.floor_label)] = {
            floor_label = tostring(row.floor_label),
            owner_characterID = tonumber(row.owner_characterID) or 0,
            password_hash = tostring(row.password_hash or ""),
            price = tonumber(row.price) or 0,
            for_sale = tonumber(row.for_sale) or 0,
            updated_at = tonumber(row.updated_at) or 0,
        }
    end
    seedApartments()

    buildingManagers = {}
    local mrows = exports.sql:query_assoc("SELECT character_id FROM isla_cossi_building_managers") or {}
    for _, row in ipairs(mrows) do
        local mid = tonumber(row.character_id) or 0
        if mid > 0 then
            buildingManagers[mid] = true
        end
    end
    return true
end

function AptosDB_isBuildingManager(characterID)
    return buildingManagers[tonumber(characterID) or 0] == true
end

function AptosDB_getBuildingManagers()
    local out = {}
    for characterID in pairs(buildingManagers) do
        out[#out + 1] = characterID
    end
    table.sort(out)
    return out
end

function AptosDB_addBuildingManager(characterID)
    characterID = tonumber(characterID) or 0
    if characterID <= 0 then
        return false, "invalid"
    end
    if building.ownerCharacterID == characterID then
        return false, "primary"
    end
    if buildingManagers[characterID] then
        return false, "exists"
    end
    local maxManagers = tonumber(AptosCfg.maxBuildingManagers) or 5
    local count = 0
    for _ in pairs(buildingManagers) do
        count = count + 1
    end
    if count >= maxManagers then
        return false, "limit"
    end
    local now = getRealTime().timestamp
    local ok = exports.sql:query_free(
        "INSERT INTO isla_cossi_building_managers (character_id, added_at) VALUES (" ..
            characterID .. ", " .. now .. ")"
    )
    if ok then
        buildingManagers[characterID] = true
    end
    return ok and true or false
end

function AptosDB_removeBuildingManager(characterID)
    characterID = tonumber(characterID) or 0
    if characterID <= 0 or not buildingManagers[characterID] then
        return false
    end
    local ok = exports.sql:query_free(
        "DELETE FROM isla_cossi_building_managers WHERE character_id = " .. characterID
    )
    if ok then
        buildingManagers[characterID] = nil
    end
    return ok and true or false
end

function AptosDB_getBuilding()
    return building
end

function AptosDB_setBuildingOwner(characterID)
    characterID = tonumber(characterID) or 0
    local now = getRealTime().timestamp
    local ok = exports.sql:query_free(
        "UPDATE isla_cossi_building SET owner_characterID = " .. characterID .. ", claimed_at = " .. now .. " WHERE id = 1"
    )
    if ok then
        building.ownerCharacterID = characterID
        building.claimedAt = now
    end
    return ok and true or false
end

function AptosDB_getApartment(floor)
    return apartments[tostring(floor or "")]
end

function AptosDB_getAllApartments()
    return apartments
end

function AptosDB_setApartmentOwner(floor, characterID, price, forSale)
    floor = tostring(floor or "")
    local apt = apartments[floor]
    if not apt then
        return false
    end
    characterID = tonumber(characterID) or 0
    price = tonumber(price)
    if price == nil then
        price = apt.price
    end
    forSale = tonumber(forSale)
    if forSale == nil then
        forSale = apt.for_sale
    end
    local now = getRealTime().timestamp
    local ok = exports.sql:query_free(
        "UPDATE isla_cossi_apartments SET owner_characterID = " .. characterID ..
            ", price = " .. price ..
            ", for_sale = " .. forSale ..
            ", updated_at = " .. now ..
            " WHERE floor_label = '%s'",
        floor
    )
    if ok then
        apt.owner_characterID = characterID
        apt.price = price
        apt.for_sale = forSale
        apt.updated_at = now
        if characterID == 0 then
            apt.password_hash = ""
            exports.sql:query_free(
                "UPDATE isla_cossi_apartments SET password_hash = '' WHERE floor_label = '%s'",
                floor
            )
        end
    end
    return ok and true or false
end

function AptosDB_setPassword(floor, plainPassword)
    floor = tostring(floor or "")
    local apt = apartments[floor]
    if not apt then
        return false
    end
    local hashed = ""
    if plainPassword and tostring(plainPassword) ~= "" then
        hashed = AptosShared.hashPassword(plainPassword)
    end
    local now = getRealTime().timestamp
    local ok = exports.sql:query_free(
        "UPDATE isla_cossi_apartments SET password_hash = '%s', updated_at = " .. now .. " WHERE floor_label = '%s'",
        hashed,
        floor
    )
    if ok then
        apt.password_hash = hashed
        apt.updated_at = now
    end
    return ok and true or false
end

function AptosDB_checkPassword(floor, plainPassword)
    local apt = apartments[tostring(floor or "")]
    if not apt then
        return false
    end
    if not apt.password_hash or apt.password_hash == "" then
        return false
    end
    return apt.password_hash == AptosShared.hashPassword(plainPassword)
end
