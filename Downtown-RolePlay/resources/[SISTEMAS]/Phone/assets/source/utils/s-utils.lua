local system, others, geral = getSettings();

_getPlayerName = getPlayerName;
function getPlayerName(element)
    return _getPlayerName(element):gsub("#%x%x%x%x%x%x", "") or _getPlayerName(element);
end

function isElementPlayer(element)
    if (element and isElement(element) and getElementType(element) == "player") then
        return true;
    end
    return false;
end

function generatePhoneNumber()
    local str = math.random(0, 9);
    for i = 1, 6 do
        str = ((str)..(math.random(0, 9)));
    end
    return ((string.sub(str, 1, 3)).."-" ..(string.sub(str, 5, 7)));
end

function formatNumber(number) 
    while true do      
        number, k = string.gsub(number, "^(-?%d+)(%d%d%d)", '%1.%2');
        if (k == 0) then      
            break;
        end  
    end  
    return number;
end

function getPlayerByID(id)
    local searchedPlayer;
    local idNum = tonumber(id);
    if (idNum) then
        for _, player in ipairs(getElementsByType("player")) do
            local pid = others.getPlayerID(player);
            if (pid ~= "N/A" and (tonumber(pid) == idNum or tostring(pid) == tostring(idNum))) then
                searchedPlayer = player;
                break;
            end
        end
    end
    return searchedPlayer;
end

function isPlayerHavePermission(element, permissions)
    if (isElementPlayer(element)) then
        if (permissions and type(permissions) == "table") then
            for k, v in ipairs(permissions) do
                if (isObjectInACLGroup("user."..(getAccountName(getPlayerAccount(element))), aclGetGroup(v))) then
                    return true;
                end
            end
        elseif (permissions and type(permissions) == "string") then
            if (isObjectInACLGroup("user."..(getAccountName(getPlayerAccount(element))), aclGetGroup(permissions))) then
                return true;
            end
        end
    end
    return false;
end

function createDiscordLogs(title, description, fields, link, image)
    local data = {
        embeds = {
            {
                ['color'] = 16711680,
                ['title'] = title,
                
                ['description'] = "> "..(description),
                ['fields'] = fields,
                
                ['image'] = {
                    ['url'] = image
                },

                ["footer"] = {
                    ["text"] = "Colombia Reals",
                    ['icon_url'] = ""
                },
            }
        },
    }

    data = toJSON(data);
    data = data:sub(2, -2);
    fetchRemote(link, {["queueName"] = "logs", ["connectionAttempts"] = 5, ["connectTimeout"] = 5000, ["headers"] = {["Content-Type"] = "application/json"}, ['postData'] = data}, function() end);
end