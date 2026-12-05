
--[[
  Librería de marcadores visuales en mundo (icono 2D en pantalla + aura checkpoint en suelo).
  El aura usa checkpoint_ring.png (anillo de 4 segmentos) con color auraRGB y rotación.

  Uso (cliente), tras <include resource="dx_world_markers" />:

    exports.dx_world_markers:attachWorldIcon(miMarker, {
      label = "Tienda",
      auraRGB = { 255, 0, 0 },
      showFloorAura = true,
      rotationSpeed = 1.0,
    })

    exports.dx_world_markers:detachWorldIcon(miMarker)
]]

local sin, cos, floor, min = math.sin, math.cos, math.floor, math.min

local FLOOR_TEX_REL = "assets/checkpoint_ring.png"
local FLOOR_TEX_FALLBACK = "assets/circle.png"

local registry = {}
local registryCount = 0
local textureCache = {}
local floorTex = nil
local floorTexUsesAdd = false

local renderAttached = false
local nearbyMarkers = {}
local nearbyCount = 0
local cullTimer = nil
local CULL_MS = 350
local CULL_MARGIN = 4

local function getFloorTexturePath( )
	if fileExists( FLOOR_TEX_REL ) then
		return FLOOR_TEX_REL
	end
	local res = getResourceName( getThisResource( ) )
	local abs = ":" .. res .. "/" .. FLOOR_TEX_REL
	if fileExists( abs ) then
		return abs
	end
	if fileExists( FLOOR_TEX_FALLBACK ) then
		return FLOOR_TEX_FALLBACK
	end
	local absFallback = ":" .. res .. "/" .. FLOOR_TEX_FALLBACK
	if fileExists( absFallback ) then
		return absFallback
	end
	return nil
end

local function loadFloorTexture( )
	if floorTex and isElement( floorTex ) then
		destroyElement( floorTex )
	end
	floorTex = nil
	floorTexUsesAdd = false

	local path = getFloorTexturePath( )
	if not path then
		outputDebugString( "[dx_world_markers] No se encontro checkpoint_ring.png ni circle.png", 1 )
		return nil
	end

	floorTex = dxCreateTexture( path, "argb", true, "wrap" )
	if not floorTex then
		floorTex = dxCreateTexture( path, "dxt5", true, "wrap" )
	end
	if not floorTex then
		outputDebugString( "[dx_world_markers] dxCreateTexture fallo: " .. tostring( path ), 1 )
		return nil
	end

	-- checkpoint_ring.png tiene fondo negro: solo las flechas blancas deben sumarse al suelo.
	floorTexUsesAdd = path:find( "checkpoint_ring", 1, true ) ~= nil
	return floorTex
end

local function getFloorTexture( )
	if floorTex and isElement( floorTex ) then
		return floorTex
	end
	return loadFloorTexture( )
end

local function getIconTexture( path )
	if not path or type( path ) ~= "string" then
		return nil
	end
	local t = textureCache[ path ]
	if t and isElement( t ) then
		return t
	end
	t = dxCreateTexture( path, "argb", true, "clamp" )
	if t then
		textureCache[ path ] = t
	end
	return t
end

local function defaultCfg( options )
	local ic = options.iconColor or { 0, 194, 12, 230 }
	local ar = options.auraRGB or { ic[ 1 ] or 0, ic[ 2 ] or 194, ic[ 3 ] or 12 }
	local lc = options.labelColor or { 255, 255, 255, 255 }
	local slc = options.subLabelColor or lc
	local maxDrawDist = tonumber( options.maxDrawDist ) or 25
	local floorAuraDist = tonumber( options.floorAuraDist ) or 18
	return {
		image = options.image,
		label = type( options.label ) == "string" and options.label ~= "" and options.label or nil,
		subLabel = type( options.subLabel ) == "string" and options.subLabel ~= "" and options.subLabel or nil,
		labelScale = tonumber( options.labelScale ) or 1,
		subLabelScale = tonumber( options.subLabelScale ) or 1.35,
		labelColor = { tonumber( lc[ 1 ] ) or 255, tonumber( lc[ 2 ] ) or 255, tonumber( lc[ 3 ] ) or 255, tonumber( lc[ 4 ] ) or 255 },
		subLabelColor = { tonumber( slc[ 1 ] ) or 255, tonumber( slc[ 2 ] ) or 255, tonumber( slc[ 3 ] ) or 255, tonumber( slc[ 4 ] ) or 255 },
		subLabelGap = tonumber( options.subLabelGap ) or 18,
		subLabelBounce = tonumber( options.subLabelBounce ) or 0.15,
		size = tonumber( options.size ) or 32,
		iconColor = { ic[ 1 ], ic[ 2 ], ic[ 3 ], ic[ 4 ] or 255 },
		auraRGB = { ar[ 1 ], ar[ 2 ], ar[ 3 ] },
		maxDrawDist = maxDrawDist,
		maxDrawDistSq = maxDrawDist * maxDrawDist,
		floorAuraDist = floorAuraDist,
		floorAuraDistSq = floorAuraDist * floorAuraDist,
		showFloorAura = options.showFloorAura ~= false,
		zOffset = tonumber( options.zOffset ) or 1.2,
		bounce = tonumber( options.bounce ) or 0.25,
		timeScale = tonumber( options.timeScale ) or 600,
		floorRadius = tonumber( options.floorRadius ) or 0.85,
		floorRadiusPulse = tonumber( options.floorRadiusPulse ) or 0.25,
		rotationSpeed = tonumber( options.rotationSpeed ) or 0.8,
		alphaPulseSpeed = tonumber( options.alphaPulseSpeed ) or 1.2,
	}
end

local function drawFloorCheckpointAura( cfg, x, y, z, animT )
	local tex = getFloorTexture( )
	if not tex or not isElement( tex ) then
		return
	end

	local jumpPhase = sin( animT ) * 0.5 + 0.5
	local radius = cfg.floorRadius + jumpPhase * cfg.floorRadiusPulse
	local alphaPiso = floor( 180 + 50 * sin( animT * cfg.alphaPulseSpeed ) )
	local ac = cfg.auraRGB
	local color = tocolor( ac[ 1 ], ac[ 2 ], ac[ 3 ], alphaPiso )
	local angle = animT * cfg.rotationSpeed
	local c, s = cos( angle ), sin( angle )
	local x1, y1 = x - radius * c + radius * s, y - radius * s - radius * c
	local x2, y2 = x + radius * c + radius * s, y + radius * s - radius * c
	local x3, y3 = x - radius * c - radius * s, y - radius * s + radius * c
	local x4, y4 = x + radius * c - radius * s, y + radius * s + radius * c

	local blendMode = floorTexUsesAdd and false or "postfx"
	if floorTexUsesAdd then
		dxSetBlendMode( "add" )
	end
	dxDrawMaterialPrimitive3D( "trianglestrip", tex, blendMode,
		{ x1, y1, z + 0.03, color, 0, 0 }, { x2, y2, z + 0.03, color, 1, 0 },
		{ x3, y3, z + 0.03, color, 0, 1 }, { x4, y4, z + 0.03, color, 1, 1 } )
	if floorTexUsesAdd then
		dxSetBlendMode( "blend" )
	end
end

local onRender

local function refreshNearbyMarkers( )
	local px, py, pz = getElementPosition( localPlayer )
	local n = 0
	for marker, cfg in pairs( registry ) do
		if not isElement( marker ) then
			registry[ marker ] = nil
			registryCount = registryCount - 1
		else
			local x, y, z = getElementPosition( marker )
			local dx, dy, dz = px - x, py - y, pz - z
			local distSq = dx * dx + dy * dy + dz * dz
			local lim = ( cfg.maxDrawDist or 25 ) + CULL_MARGIN
			if distSq <= lim * lim then
				n = n + 1
				nearbyMarkers[ n ] = marker
				cfg._x, cfg._y, cfg._z = x, y, z
				cfg._distSq = distSq
			end
		end
	end
	for i = n + 1, nearbyCount do
		nearbyMarkers[ i ] = nil
	end
	nearbyCount = n

	if registryCount <= 0 and renderAttached and onRender then
		removeEventHandler( "onClientRender", root, onRender )
		renderAttached = false
		if isTimer( cullTimer ) then
			killTimer( cullTimer )
			cullTimer = nil
		end
	end
end

onRender = function( )
	if nearbyCount <= 0 then
		return
	end
	-- Textos/iconos en pantalla: cada frame (everyN=2 provocaba parpadeo visible).
	do
		local res = getResourceFromName( "crp_perf" )
		if res and getResourceState( res ) == "running" then
			local ok, run = pcall( function( )
				return exports.crp_perf:shouldRun( "dx_world_markers", 1 )
			end )
			if ok and not run then
				return
			end
		end
	end
	local now = getTickCount( )
	local px, py, pz = getElementPosition( localPlayer )

	for i = 1, nearbyCount do
		local marker = nearbyMarkers[ i ]
		local cfg = marker and registry[ marker ]
		if cfg and isElement( marker ) then
			local x, y, z = cfg._x, cfg._y, cfg._z
			if not x then
				x, y, z = getElementPosition( marker )
			end
			local dx, dy, dz = px - x, py - y, pz - z
			local distSq = dx * dx + dy * dy + dz * dz
			local maxSq = cfg.maxDrawDistSq or ( ( cfg.maxDrawDist or 25 ) * ( cfg.maxDrawDist or 25 ) )
			if distSq <= maxSq then
				local tscale = cfg.timeScale > 0 and cfg.timeScale or 600
				local animT = now / tscale
				local bounce = sin( animT ) * cfg.bounce
				local floorSq = cfg.floorAuraDistSq or ( ( cfg.floorAuraDist or 18 ) * ( cfg.floorAuraDist or 18 ) )

				if cfg.showFloorAura and distSq <= floorSq then
					drawFloorCheckpointAura( cfg, x, y, z, animT )
				end

				local sx, sy = getScreenFromWorldPosition( x, y, z + cfg.zOffset + bounce )
				if sx and sy then
					local tex = cfg._tex
					if tex and isElement( tex ) then
						local ic = cfg.iconColor
						dxDrawImage(
							sx - cfg.size / 2, sy - cfg.size / 2, cfg.size, cfg.size,
							tex, 0, 0, 0, tocolor( ic[ 1 ], ic[ 2 ], ic[ 3 ], ic[ 4 ] )
						)
					elseif cfg.label then
						local lc = cfg.labelColor
						local col = tocolor( lc[ 1 ], lc[ 2 ], lc[ 3 ], lc[ 4 ] or 255 )
						local tw, mainH = 480, 40
						local blockTop = sy - mainH / 2 - ( cfg.subLabel and 14 or 6 )
						dxDrawText(
							cfg.label,
							sx - tw / 2, blockTop, sx + tw / 2, blockTop + mainH,
							col, cfg.labelScale, "default-bold", "center", "center",
							false, false, true, false, false
						)
						if cfg.subLabel then
							local slc = cfg.subLabelColor
							local subCol = tocolor( slc[ 1 ], slc[ 2 ], slc[ 3 ], slc[ 4 ] or 255 )
							local arrowY = blockTop + mainH + cfg.subLabelGap + sin( animT * 1.35 ) * cfg.subLabelBounce * 14
							dxDrawText(
								cfg.subLabel,
								sx - tw / 2, arrowY, sx + tw / 2, arrowY + 36,
								subCol, cfg.subLabelScale, "default-bold", "center", "top",
								false, false, true, false, false
							)
						end
					end
				end
			end
		end
	end
end

local function ensureRender( )
	if not renderAttached then
		addEventHandler( "onClientRender", root, onRender )
		renderAttached = true
	end
	if not isTimer( cullTimer ) then
		refreshNearbyMarkers( )
		cullTimer = setTimer( refreshNearbyMarkers, CULL_MS, 0 )
	end
end

function attachWorldIcon( marker, options )
	if not isElement( marker ) or getElementType( marker ) ~= "marker" then
		outputDebugString( "[dx_world_markers] attachWorldIcon: se esperaba un marker.", 2 )
		return false
	end
	if type( options ) ~= "table" then
		return false
	end
	local hasImage = type( options.image ) == "string" and options.image ~= ""
	local hasLabel = type( options.label ) == "string" and options.label ~= ""
	if not hasImage and not hasLabel then
		outputDebugString( "[dx_world_markers] attachWorldIcon: indica options.image (PNG) o options.label (texto).", 2 )
		return false
	end

	local cfg = defaultCfg( options )
	cfg._tex = nil
	if hasImage then
		cfg._tex = getIconTexture( options.image )
		if not cfg._tex then
			outputDebugString( "[dx_world_markers] No se pudo cargar textura: " .. tostring( options.image ), 2 )
			return false
		end
	end

	if not registry[ marker ] then
		registryCount = registryCount + 1
	end
	registry[ marker ] = cfg
	ensureRender( )
	return true
end

function detachWorldIcon( marker )
	if marker == nil then
		return
	end
	if registry[ marker ] then
		registry[ marker ] = nil
		registryCount = registryCount - 1
		if registryCount < 0 then
			registryCount = 0
		end
	end
end

function setWorldIconOptions( marker, partial )
	if marker == nil then
		return false
	end
	if not registry[ marker ] or type( partial ) ~= "table" then
		return false
	end
	local cur = registry[ marker ]
	for k, v in pairs( partial ) do
		cur[ k ] = v
	end
	if partial.image then
		cur._tex = getIconTexture( partial.image ) or cur._tex
	end
	if type( partial.label ) == "string" then
		cur.label = partial.label ~= "" and partial.label or nil
	end
	if type( partial.subLabel ) == "string" then
		cur.subLabel = partial.subLabel ~= "" and partial.subLabel or nil
	end
	if partial.labelColor and type( partial.labelColor ) == "table" then
		local lc = partial.labelColor
		cur.labelColor = { tonumber( lc[ 1 ] ) or 255, tonumber( lc[ 2 ] ) or 255, tonumber( lc[ 3 ] ) or 255, tonumber( lc[ 4 ] ) or 255 }
	end
	if partial.labelScale ~= nil then
		cur.labelScale = tonumber( partial.labelScale ) or cur.labelScale
	end
	if partial.subLabelColor and type( partial.subLabelColor ) == "table" then
		local slc = partial.subLabelColor
		cur.subLabelColor = { tonumber( slc[ 1 ] ) or 255, tonumber( slc[ 2 ] ) or 255, tonumber( slc[ 3 ] ) or 255, tonumber( slc[ 4 ] ) or 255 }
	end
	if partial.subLabelScale ~= nil then
		cur.subLabelScale = tonumber( partial.subLabelScale ) or cur.subLabelScale
	end
	if partial.maxDrawDist ~= nil then
		cur.maxDrawDist = tonumber( partial.maxDrawDist ) or cur.maxDrawDist
		cur.maxDrawDistSq = cur.maxDrawDist * cur.maxDrawDist
	end
	if partial.floorAuraDist ~= nil then
		cur.floorAuraDist = tonumber( partial.floorAuraDist ) or cur.floorAuraDist
		cur.floorAuraDistSq = cur.floorAuraDist * cur.floorAuraDist
	end
	return true
end

addEventHandler( "onClientResourceStart", resourceRoot,
	function( )
		loadFloorTexture( )
	end
)

addEventHandler( "onClientElementDestroy", root,
	function( )
		if getElementType( source ) == "marker" and registry[ source ] then
			registry[ source ] = nil
			registryCount = registryCount - 1
			if registryCount < 0 then
				registryCount = 0
			end
		end
	end
)

addEventHandler( "onClientResourceStop", resourceRoot,
	function( )
		if renderAttached then
			removeEventHandler( "onClientRender", root, onRender )
			renderAttached = false
		end
		if isTimer( cullTimer ) then
			killTimer( cullTimer )
			cullTimer = nil
		end
		registry = {}
		registryCount = 0
		nearbyMarkers = {}
		nearbyCount = 0
		for _, t in pairs( textureCache ) do
			if isElement( t ) then
				destroyElement( t )
			end
		end
		textureCache = { }
		if isElement( floorTex ) then
			destroyElement( floorTex )
		end
		floorTex = nil
	end
)
