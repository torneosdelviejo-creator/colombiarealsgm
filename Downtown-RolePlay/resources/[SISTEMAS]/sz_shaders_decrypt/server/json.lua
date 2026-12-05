-- Decodificador JSON propio: fromJSON de MTA falla con arrays en raiz y con
-- algunos escapes unicode que devuelve el backend de musica.

local ESCAPES = {
	['"'] = '"',
	["\\"] = "\\",
	["/"] = "/",
	b = "\b",
	f = "\f",
	n = "\n",
	r = "\r",
	t = "\t",
}

local function toUtf8(code)
	if type(utfChar) == "function" then
		local ok, char = pcall(utfChar, code)
		if ok and type(char) == "string" and char ~= "" then
			return char
		end
	end
	if code < 128 then
		return string.char(code)
	end
	return "?"
end

local function skipSpace(str, index)
	local _, last = str:find("^[ \t\r\n]*", index)
	return (last or index - 1) + 1
end

local decodeValue

local function decodeString(str, index)
	local parts = {}
	index = index + 1

	while true do
		local char = str:sub(index, index)
		if char == "" then
			return nil, index
		end
		if char == '"' then
			return table.concat(parts), index + 1
		end

		if char == "\\" then
			local escape = str:sub(index + 1, index + 1)
			if escape == "u" then
				local code = tonumber(str:sub(index + 2, index + 5), 16)
				parts[#parts + 1] = toUtf8(code or 63)
				index = index + 6
			else
				parts[#parts + 1] = ESCAPES[escape] or escape
				index = index + 2
			end
		else
			parts[#parts + 1] = char
			index = index + 1
		end
	end
end

local function decodeNumber(str, index)
	local text = str:match("^%-?%d+%.?%d*[eE]?[%+%-]?%d*", index)
	if not text or text == "" then
		return nil, index
	end
	return tonumber(text), index + #text
end

local function decodeArray(str, index)
	local result = {}
	index = skipSpace(str, index + 1)

	if str:sub(index, index) == "]" then
		return result, index + 1
	end

	while true do
		local value
		value, index = decodeValue(str, index)
		result[#result + 1] = value

		index = skipSpace(str, index)
		local char = str:sub(index, index)
		if char == "," then
			index = skipSpace(str, index + 1)
		elseif char == "]" then
			return result, index + 1
		else
			return result, index
		end
	end
end

local function decodeObject(str, index)
	local result = {}
	index = skipSpace(str, index + 1)

	if str:sub(index, index) == "}" then
		return result, index + 1
	end

	while true do
		index = skipSpace(str, index)
		if str:sub(index, index) ~= '"' then
			return result, index
		end

		local key
		key, index = decodeString(str, index)
		index = skipSpace(str, index)
		if str:sub(index, index) ~= ":" then
			return result, index
		end

		local value
		value, index = decodeValue(str, skipSpace(str, index + 1))
		if key then
			result[key] = value
		end

		index = skipSpace(str, index)
		local char = str:sub(index, index)
		if char == "," then
			index = index + 1
		elseif char == "}" then
			return result, index + 1
		else
			return result, index
		end
	end
end

decodeValue = function(str, index)
	index = skipSpace(str, index)
	local char = str:sub(index, index)

	if char == "{" then
		return decodeObject(str, index)
	elseif char == "[" then
		return decodeArray(str, index)
	elseif char == '"' then
		return decodeString(str, index)
	elseif char == "t" and str:sub(index, index + 3) == "true" then
		return true, index + 4
	elseif char == "f" and str:sub(index, index + 4) == "false" then
		return false, index + 5
	elseif char == "n" and str:sub(index, index + 3) == "null" then
		return nil, index + 4
	end

	return decodeNumber(str, index)
end

function sptJsonDecode(body)
	if type(body) ~= "string" or body == "" then
		return nil
	end

	body = body:gsub("^\239\187\191", "")
	local ok, value = pcall(decodeValue, body, 1)
	if not ok or type(value) ~= "table" then
		return nil
	end
	return value
end

function sptJsonEscape(text)
	text = tostring(text or "")
	text = text:gsub("\\", "\\\\")
	text = text:gsub('"', '\\"')
	text = text:gsub("\b", "\\b")
	text = text:gsub("\f", "\\f")
	text = text:gsub("\n", "\\n")
	text = text:gsub("\r", "\\r")
	text = text:gsub("\t", "\\t")
	return text
end

-- Convierte la respuesta (array plano o envuelto en results/data/queue/items)
-- en una lista indexada y ordenada.
function sptJsonList(data, maxItems)
	if type(data) ~= "table" then
		return {}
	end

	local source = data
	if type(data.results) == "table" then
		source = data.results
	elseif type(data.data) == "table" then
		source = data.data
	elseif type(data.queue) == "table" then
		source = data.queue
	elseif type(data.items) == "table" then
		source = data.items
	end

	local keys = {}
	for key, value in pairs(source) do
		local index = tonumber(key)
		if index and type(value) == "table" then
			keys[#keys + 1] = index
		end
	end
	table.sort(keys)

	local result = {}
	for _, key in ipairs(keys) do
		if maxItems and #result >= maxItems then
			break
		end
		result[#result + 1] = source[key]
	end
	return result
end
