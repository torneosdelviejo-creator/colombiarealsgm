-- Persistencia de gráficos (XML privado del cliente MTA).
-- Importante: en cliente hay que usar prefijo "@" para private storage.
GRAPHICS_PERSIST_ENABLED = true

local XML_NAME = "@sz_shaders_prefs.xml"
local LEGACY_XML = "@graphics_prefs.xml"
local LEGACY_BOOST_XML = "@boost_pref.xml"
-- Nombres viejos sin @ (por si alguien guardó en la carpeta del resource)
local LEGACY_PLAIN = {
	"sz_shaders_prefs.xml",
	"graphics_prefs.xml",
	"boost_pref.xml",
}

local DEFAULT_PREFS = {
	configured = false,
	boost = false,
	fpsLimit = nil,
	fxaa = false,
	shadows = false,
	ssao = false,
	pedShadows = false,
	reflections = false,
	visionIdx = 0,
	fogIdx = 0,
	pedLodIdx = 0,
	vehLodIdx = 0,
	optSun = false,
	optMoon = false,
	optSky = false,
	noClouds = false,
	noOccl = false,
	noTrees = false,
}

local function copyDefaults()
	local t = {}
	for k, v in pairs(DEFAULT_PREFS) do
		t[k] = v
	end
	return t
end

local function boolAttr(node, name)
	local v = xmlNodeGetAttribute(node, name)
	if v == "1" or v == "true" then return true end
	if v == "0" or v == "false" then return false end
	return nil
end

local function setBoolAttr(node, name, value)
	xmlNodeSetAttribute(node, name, value and "1" or "0")
end

local function readPrefsNode(node)
	if not node then return nil end
	local p = copyDefaults()
	local configured = boolAttr(node, "configured")
	p.configured = configured == true
	p.boost = boolAttr(node, "boost")
	if p.boost == nil then p.boost = DEFAULT_PREFS.boost end
	local fps = tonumber(xmlNodeGetAttribute(node, "fpsLimit"))
	if fps and fps > 0 then p.fpsLimit = fps end

	p.fxaa = boolAttr(node, "fxaa"); if p.fxaa == nil then p.fxaa = DEFAULT_PREFS.fxaa end
	p.shadows = boolAttr(node, "shadows"); if p.shadows == nil then p.shadows = DEFAULT_PREFS.shadows end
	p.ssao = boolAttr(node, "ssao"); if p.ssao == nil then p.ssao = DEFAULT_PREFS.ssao end
	p.pedShadows = boolAttr(node, "pedShadows"); if p.pedShadows == nil then p.pedShadows = DEFAULT_PREFS.pedShadows end
	p.reflections = boolAttr(node, "reflections"); if p.reflections == nil then p.reflections = DEFAULT_PREFS.reflections end

	p.visionIdx = tonumber(xmlNodeGetAttribute(node, "visionIdx")) or 0
	p.fogIdx = tonumber(xmlNodeGetAttribute(node, "fogIdx")) or 0
	p.pedLodIdx = tonumber(xmlNodeGetAttribute(node, "pedLodIdx")) or 0
	p.vehLodIdx = tonumber(xmlNodeGetAttribute(node, "vehLodIdx")) or 0

	p.optSun = boolAttr(node, "optSun") == true
	p.optMoon = boolAttr(node, "optMoon") == true
	p.optSky = boolAttr(node, "optSky") == true
	p.noClouds = boolAttr(node, "noClouds") == true
	p.noOccl = boolAttr(node, "noOccl") == true
	p.noTrees = boolAttr(node, "noTrees") == true
	return p
end

local function writePrefsNode(node, prefs)
	setBoolAttr(node, "configured", prefs.configured == true)
	setBoolAttr(node, "boost", prefs.boost == true)
	if prefs.fpsLimit then
		xmlNodeSetAttribute(node, "fpsLimit", tostring(prefs.fpsLimit))
	else
		xmlNodeSetAttribute(node, "fpsLimit", "")
	end
	setBoolAttr(node, "fxaa", prefs.fxaa == true)
	setBoolAttr(node, "shadows", prefs.shadows == true)
	setBoolAttr(node, "ssao", prefs.ssao == true)
	setBoolAttr(node, "pedShadows", prefs.pedShadows == true)
	setBoolAttr(node, "reflections", prefs.reflections == true)
	xmlNodeSetAttribute(node, "visionIdx", tostring(prefs.visionIdx or 0))
	xmlNodeSetAttribute(node, "fogIdx", tostring(prefs.fogIdx or 0))
	xmlNodeSetAttribute(node, "pedLodIdx", tostring(prefs.pedLodIdx or 0))
	xmlNodeSetAttribute(node, "vehLodIdx", tostring(prefs.vehLodIdx or 0))
	setBoolAttr(node, "optSun", prefs.optSun == true)
	setBoolAttr(node, "optMoon", prefs.optMoon == true)
	setBoolAttr(node, "optSky", prefs.optSky == true)
	setBoolAttr(node, "noClouds", prefs.noClouds == true)
	setBoolAttr(node, "noOccl", prefs.noOccl == true)
	setBoolAttr(node, "noTrees", prefs.noTrees == true)
end

local function loadXmlPrefs(path)
	local xml = xmlLoadFile(path)
	if not xml then return nil end
	local node = xmlFindChild(xml, "prefs", 0) or xml
	local prefs = readPrefsNode(node)
	xmlUnloadFile(xml)
	return prefs
end

local function loadLegacyBoostPrefs()
	local xml = xmlLoadFile(LEGACY_BOOST_XML)
	if not xml then
		xml = xmlLoadFile("boost_pref.xml")
	end
	if not xml then return nil end
	local p = copyDefaults()
	local boostNode = xmlFindChild(xml, "boost", 0)
	if boostNode then
		local v = xmlNodeGetAttribute(boostNode, "active")
		if v == "1" or v == "true" then p.boost = true end
		if v == "0" or v == "false" then p.boost = false end
	end
	local fpsNode = xmlFindChild(xml, "fps", 0)
	if fpsNode then
		p.fpsLimit = tonumber(xmlNodeGetAttribute(fpsNode, "limit"))
	end
	xmlUnloadFile(xml)
	return p
end

function loadGraphicsPrefs()
	if not GRAPHICS_PERSIST_ENABLED then
		return nil
	end

	local prefs = loadXmlPrefs(XML_NAME)
	if prefs then return prefs end

	-- Migración: graphics_prefs del shaders-intensive / sin @
	prefs = loadXmlPrefs(LEGACY_XML)
	if prefs then return prefs end
	prefs = loadXmlPrefs("graphics_prefs.xml")
	if prefs then return prefs end
	prefs = loadXmlPrefs("sz_shaders_prefs.xml")
	if prefs then return prefs end

	return nil
end

function loadLegacyBoostPrefsOnly()
	return loadLegacyBoostPrefs()
end

function isGraphicsConfigured()
	local prefs = loadGraphicsPrefs()
	return prefs ~= nil and prefs.configured == true
end

function saveGraphicsPrefs(prefs)
	if not GRAPHICS_PERSIST_ENABLED then
		return false
	end
	if not prefs then return false end

	prefs.configured = true

	local xml = xmlLoadFile(XML_NAME)
	if not xml then
		xml = xmlCreateFile(XML_NAME, "settings")
	end
	if not xml then
		outputDebugString("[sz_shaders] No se pudo crear " .. XML_NAME, 1)
		return false
	end

	local node = xmlFindChild(xml, "prefs", 0)
	if not node then
		node = xmlCreateChild(xml, "prefs")
	end
	if not node then
		xmlUnloadFile(xml)
		outputDebugString("[sz_shaders] No se pudo crear nodo prefs", 1)
		return false
	end

	writePrefsNode(node, prefs)
	local ok = xmlSaveFile(xml)
	xmlUnloadFile(xml)
	if not ok then
		outputDebugString("[sz_shaders] xmlSaveFile fallo para " .. XML_NAME, 1)
		return false
	end
	return true
end

function deleteGraphicsPrefsFile()
	local xml = xmlLoadFile(XML_NAME)
	if xml then
		xmlUnloadFile(xml)
	end
	if fileExists and fileDelete then
		if fileExists(XML_NAME) then fileDelete(XML_NAME) end
		if fileExists("sz_shaders_prefs.xml") then fileDelete("sz_shaders_prefs.xml") end
	end
end

function deleteLegacyBoostPrefsFile()
	for _, name in ipairs({ LEGACY_XML, LEGACY_BOOST_XML, "graphics_prefs.xml", "boost_pref.xml" }) do
		local xml = xmlLoadFile(name)
		if xml then
			xmlUnloadFile(xml)
		end
		if fileExists and fileExists(name) and fileDelete then
			fileDelete(name)
		end
	end
end

function clearAllStoredGraphicsPrefs()
	deleteGraphicsPrefsFile()
	deleteLegacyBoostPrefsFile()
end

function getDefaultGraphicsPrefs()
	return copyDefaults()
end
