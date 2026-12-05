screen_width, screen_height = guiGetScreenSize()
screen_scale = math.max(0.6, screen_height / 1080)

--- Carga un PNG de files/assets. No pisa el dxCreateTexture nativo.
function loadInvTexture(name, ...)
	if type(name) ~= "string" or name == "" then
		return false
	end
	local path = name
	if not name:find("%.png", 1, true) and not name:find("/", 1, true) then
		path = "files/assets/" .. name .. ".png"
	end
	if not fileExists(path) then
		return false
	end
	return dxCreateTexture(path, ...)
end

local _dxCreateFont = dxCreateFont
--- @param font string
--- @param size number
--- @param ... any
--- @return dx-font
function dxCreateFont(font, size, ...)
	if not font or type(font) ~= "string" then
		outputDebugString("@dxCreateFont: Invalid argument at argument #1, expected string got " .. type(font), 1)
		return false
	end
	if not size or type(size) ~= "number" then
		outputDebugString("@dxCreateFont: Invalid argument at argument #2, expected number got " .. type(size), 1)
		return false
	end
	local path = font
	if not font:find("/", 1, true) and not font:find("%.ttf", 1, true) then
		path = "files/fonts/" .. font .. ".ttf"
	end
	if not fileExists(path) then
		outputDebugString("@dxCreateFont: File not found: " .. path, 2)
		return false
	end
	return _dxCreateFont(path, size, ...)
end

--- @param withouth_filled boolean
--- @return shader
local function rectangle_shader(withouth_filled)
	local woF = not withouth_filled and ""
	return [[
        texture sourceTexture;
        float4 color = float4(1,1,1,1);
        bool textureLoad = false;
        bool textureRotated = false;
        float4 isRelative = 0;
        float4 radius = 0.2;
        float borderSoft = 0.01;
        bool colorOverwritten = true;
        ]] .. (woF or [[
        float2 borderThickness = float2(0.02,0.02);
        float radiusMultipler = 0.95;
        ]]) .. [[
        SamplerState tSampler
        {
            Texture = sourceTexture;
            MinFilter = Linear;
            MagFilter = Linear;
            MipFilter = Linear;
        };
        float4 rndRect(float2 tex: TEXCOORD0, float4 _color : COLOR0):COLOR0{
            float4 result = textureLoad?tex2D(tSampler,textureRotated?tex.yx:tex)*color:color;
            float alp = 1;
            float2 tex_bk = tex;
            float2 dx = ddx(tex);
            float2 dy = ddy(tex);
            float2 dd = float2(length(float2(dx.x,dy.x)),length(float2(dx.y,dy.y)));
            float a = dd.x/dd.y;
            float2 center = 0.5*float2(1/(a<=1?a:1),a<=1?1:a);
            float4 nRadius;
            float aA = borderSoft*100;
            if(a<=1){
                tex.x /= a;
                aA *= dd.y;
                nRadius = float4(isRelative.x==1?radius.x/2:radius.x*dd.y,isRelative.y==1?radius.y/2:radius.y*dd.y,isRelative.z==1?radius.z/2:radius.z*dd.y,isRelative.w==1?radius.w/2:radius.w*dd.y);
            }
            else{
                tex.y *= a;
                aA *= dd.x;
                nRadius = float4(isRelative.x==1?radius.x/2:radius.x*dd.x,isRelative.y==1?radius.y/2:radius.y*dd.x,isRelative.z==1?radius.z/2:radius.z*dd.x,isRelative.w==1?radius.w/2:radius.w*dd.x);
            }
            float2 fixedPos = tex-center;
            float2 corner[] = {center-nRadius.x,center-nRadius.y,center-nRadius.z,center-nRadius.w};
            //LTCorner
            if(-fixedPos.x >= corner[0].x && -fixedPos.y >= corner[0].y)
            {
                float dis = distance(-fixedPos,corner[0]);
                alp = 1-(dis-nRadius.x+aA)/aA;
            }
            //RTCorner
            if(fixedPos.x >= corner[1].x && -fixedPos.y >= corner[1].y)
            {
                float dis = distance(float2(fixedPos.x,-fixedPos.y),corner[1]);
                alp = 1-(dis-nRadius.y+aA)/aA;
            }
            //RBCorner
            if(fixedPos.x >= corner[2].x && fixedPos.y >= corner[2].y)
            {
                float dis = distance(float2(fixedPos.x,fixedPos.y),corner[2]);
                alp = 1-(dis-nRadius.z+aA)/aA;
            }
            //LBCorner
            if(-fixedPos.x >= corner[3].x && fixedPos.y >= corner[3].y)
            {
                float dis = distance(float2(-fixedPos.x,fixedPos.y),corner[3]);
                alp = 1-(dis-nRadius.w+aA)/aA;
            }
            if (fixedPos.y <= 0 && -fixedPos.x <= corner[0].x && fixedPos.x <= corner[1].x && (nRadius[0] || nRadius[1])){
                alp = (fixedPos.y+center.y)/aA;
            }else if (fixedPos.y >= 0 && -fixedPos.x <= corner[3].x && fixedPos.x <= corner[2].x && (nRadius[2] || nRadius[3])){
                alp = (-fixedPos.y+center.y)/aA;
            }else if (fixedPos.x <= 0 && -fixedPos.y <= corner[0].y && fixedPos.y <= corner[3].y && (nRadius[0] || nRadius[3])){
                alp = (fixedPos.x+center.x)/aA;
            }else if (fixedPos.x >= 0 && -fixedPos.y <= corner[1].y && fixedPos.y <= corner[2].y && (nRadius[1] || nRadius[2])){
                alp = (-fixedPos.x+center.x)/aA;
            }
            alp = clamp(alp,0,1);
            ]] .. (woF or [[
            float2 newborderThickness = borderThickness*dd*100;
            tex_bk = tex_bk+tex_bk*newborderThickness;
            dx = ddx(tex_bk);
            dy = ddy(tex_bk);
            dd = float2(length(float2(dx.x,dy.x)),length(float2(dx.y,dy.y)));
            a = dd.x/dd.y;
            center = 0.5*float2(1/(a<=1?a:1),a<=1?1:a);
            aA = borderSoft*100;
            if(a<=1){
                tex_bk.x /= a;
                aA *= dd.y;
                nRadius = float4(isRelative.x==1?radius.x/2:radius.x*dd.y,isRelative.y==1?radius.y/2:radius.y*dd.y,isRelative.z==1?radius.z/2:radius.z*dd.y,isRelative.w==1?radius.w/2:radius.w*dd.y);
            }
            else{
                tex_bk.y *= a;
                aA *= dd.x;
                nRadius = float4(isRelative.x==1?radius.x/2:radius.x*dd.x,isRelative.y==1?radius.y/2:radius.y*dd.x,isRelative.z==1?radius.z/2:radius.z*dd.x,isRelative.w==1?radius.w/2:radius.w*dd.x);
            }
            fixedPos = (tex_bk-center*(newborderThickness+1));
            float4 nRadiusHalf = nRadius*radiusMultipler;
            corner[0] = center-nRadiusHalf.x;
            corner[1] = center-nRadiusHalf.y;
            corner[2] = center-nRadiusHalf.z;
            corner[3] = center-nRadiusHalf.w;
            //LTCorner
            float nAlp = 0;
            if(-fixedPos.x >= corner[0].x && -fixedPos.y >= corner[0].y)
            {
                float dis = distance(-fixedPos,corner[0]);
                nAlp = (dis-nRadiusHalf.x+aA)/aA;
            }
            //RTCorner
            if(fixedPos.x >= corner[1].x && -fixedPos.y >= corner[1].y)
            {
                float dis = distance(float2(fixedPos.x,-fixedPos.y),corner[1]);
                nAlp = (dis-nRadiusHalf.y+aA)/aA;
            }
            //RBCorner
            if(fixedPos.x >= corner[2].x && fixedPos.y >= corner[2].y)
            {
                float dis = distance(float2(fixedPos.x,fixedPos.y),corner[2]);
                nAlp = (dis-nRadiusHalf.z+aA)/aA;
            }
            //LBCorner
            if(-fixedPos.x >= corner[3].x && fixedPos.y >= corner[3].y)
            {
                float dis = distance(float2(-fixedPos.x,fixedPos.y),corner[3]);
                nAlp = (dis-nRadiusHalf.w+aA)/aA;
            }
            if (fixedPos.y <= 0 && -fixedPos.x <= corner[0].x && fixedPos.x <= corner[1].x && (nRadiusHalf[0] || nRadiusHalf[1])){
                nAlp = 1-(fixedPos.y+center.y)/aA;
            }else if (fixedPos.y >= 0 && -fixedPos.x <= corner[3].x && fixedPos.x <= corner[2].x && (nRadiusHalf[2] || nRadiusHalf[3])){
                nAlp = 1-(-fixedPos.y+center.y)/aA;
            }else if (fixedPos.x <= 0 && -fixedPos.y <= corner[0].y && fixedPos.y <= corner[3].y && (nRadiusHalf[0] || nRadiusHalf[3])){
                nAlp = 1-(fixedPos.x+center.x)/aA;
            }else if (fixedPos.x >= 0 && -fixedPos.y <= corner[1].y && fixedPos.y <= corner[2].y && (nRadiusHalf[1] || nRadiusHalf[2])){
                nAlp = 1-(-fixedPos.x+center.x)/aA;
            }
            alp *= clamp(nAlp,0,1);
            ]]) .. [[
            result.rgb = colorOverwritten?result.rgb:_color.rgb;
            result.a *= _color.a*alp;
            return result;
        }
        
        technique rndRectTech
        {
            pass P0
            {
                PixelShader = compile ps_2_a rndRect();
            }
        }
	]]
end

local filled = dxCreateShader(rectangle_shader())
local not_filled = dxCreateShader(rectangle_shader(true))

--- @param x number
--- @param y number
--- @param width number
--- @param height number
--- @param color table {number, number, number, number}
--- @param radius table {number, number, number, number}
--- @param empty boolean
function dxDrawRoundedRectangle(x, y, width, height, color, radius, empty, borderThickness)
	local color = color or { 0, 0, 0, 0 }
	local r, g, b, a = unpack(color)
	local empty = empty or false
	if empty then
		dxSetShaderValue(not_filled, "radius", radius)
		dxSetShaderValue(not_filled, "color", r / 255, g / 255, b / 255, a / 255)
		dxSetShaderValue(not_filled, "textureLoad", false)
		local t = tonumber(borderThickness) or 0.02
		dxSetShaderValue(not_filled, "borderThickness", t, t)
		dxDrawImage(x, y, width, height, not_filled)
		return
	end
	dxSetShaderValue(filled, "radius", radius)
	dxSetShaderValue(filled, "color", r / 255, g / 255, b / 255, a / 255)
	dxSetShaderValue(filled, "textureLoad", false)
	dxDrawImage(x, y, width, height, filled)
end

--- Halloween: naranja sólido. No crea textura en blanco.
function dxDrawRoundedGradient(x, y, width, height, radius, alpha)
	local a = tonumber(alpha) or 255
	dxDrawRoundedRectangle(x, y, width, height, { 255, 148, 20, a }, radius)
end

--- Fondo escalable (9-slice) para paneles y slots sin distorsionar esquinas.
--- @param texture dx-texture
--- @param x number
--- @param y number
--- @param w number
--- @param h number
--- @param slice number|nil Tamaño de esquina/borde en px de la textura fuente
--- @param color number|nil tocolor()
--- @param postGUI boolean|nil
function dxDrawNineSlice(texture, x, y, w, h, slice, color, postGUI)
	if not isElement(texture) then
		return false
	end
	color = color or tocolor(255, 255, 255, 255)
	postGUI = postGUI == true

	local tw, th = dxGetMaterialSize(texture)
	tw = (tw and tw > 0) and tw or 547
	th = (th and th > 0) and th or 547
	slice = slice or 27
	slice = math.min(slice, math.floor(math.min(tw, th) / 2) - 1)
	if slice < 2 then
		dxDrawImage(x, y, w, h, texture, 0, 0, 0, color, postGUI)
		return true
	end
	if w < slice * 2 or h < slice * 2 then
		dxDrawImage(x, y, w, h, texture, 0, 0, 0, color, postGUI)
		return true
	end

	local sw, sh = slice, slice
	local mw, mh = w - sw * 2, h - sh * 2
	local tsw, tsh = tw - sw * 2, th - sh * 2

	dxDrawImageSection(x, y, sw, sh, 0, 0, sw, sh, texture, 0, 0, 0, color, postGUI)
	dxDrawImageSection(x + sw, y, mw, sh, sw, 0, tsw, sh, texture, 0, 0, 0, color, postGUI)
	dxDrawImageSection(x + sw + mw, y, sw, sh, tw - sw, 0, sw, sh, texture, 0, 0, 0, color, postGUI)
	dxDrawImageSection(x, y + sh, sw, mh, 0, sh, sw, tsh, texture, 0, 0, 0, color, postGUI)
	dxDrawImageSection(x + sw, y + sh, mw, mh, sw, sh, tsw, tsh, texture, 0, 0, 0, color, postGUI)
	dxDrawImageSection(x + sw + mw, y + sh, sw, mh, tw - sw, sh, sw, tsh, texture, 0, 0, 0, color, postGUI)
	dxDrawImageSection(x, y + sh + mh, sw, sh, 0, th - sh, sw, sh, texture, 0, 0, 0, color, postGUI)
	dxDrawImageSection(x + sw, y + sh + mh, mw, sh, sw, th - sh, tsw, sh, texture, 0, 0, 0, color, postGUI)
	dxDrawImageSection(x + sw + mw, y + sh + mh, sw, sh, tw - sw, th - sh, sw, sh, texture, 0, 0, 0, color, postGUI)
	return true
end

local slot_premul_shader = dxCreateShader([[
	texture tex;
	float4 tint = float4(1, 1, 1, 1);

	sampler Sampler0 = sampler_state {
		Texture = tex;
		MinFilter = Linear;
		MagFilter = Linear;
		AddressU = Clamp;
		AddressV = Clamp;
	};

	float4 main(float2 uv : TEXCOORD0) : COLOR0 {
		float4 c = tex2D(Sampler0, uv);
		// Evita halos blancos: pixeles transparentes no aportan color al filtrar.
		c.rgb *= c.a;
		return float4(c.rgb * tint.rgb, c.a * tint.a);
	}

	technique t {
		pass P0 {
			PixelShader = compile ps_2_0 main();
			AlphaBlendEnable = true;
			SrcBlend = One;
			DestBlend = InvSrcAlpha;
		}
	}
]])

--- Dibuja base_info.png centrado en el slot, respetando alpha y márgenes transparentes.
--- @param texture dx-texture
--- @param x number
--- @param y number
--- @param w number
--- @param h number
--- @param tint table|nil {r,g,b,a} 0-255
--- @param postGUI boolean|nil
function dxDrawSlotBg(texture, x, y, w, h, tint, postGUI)
	if not isElement(texture) then
		return false
	end
	tint = tint or { 255, 255, 255, 255 }
	postGUI = postGUI == true

	local tw, th = dxGetMaterialSize(texture)
	tw = (tw and tw > 0) and tw or 1
	th = (th and th > 0) and th or 1

	-- Recorte de 1px en la textura fuente para no muestrear franjas blancas del PNG.
	local uvInset = 1
	local srcW = math.max(1, tw - uvInset * 2)
	local srcH = math.max(1, th - uvInset * 2)

	local scale = math.min(w / srcW, h / srcH)
	local drawW = srcW * scale
	local drawH = srcH * scale
	local drawX = x + (w - drawW) * 0.5
	local drawY = y + (h - drawH) * 0.5

	local material = texture
	local color = tocolor(tint[1], tint[2], tint[3], tint[4])
	if isElement(slot_premul_shader) then
		dxSetShaderValue(slot_premul_shader, "tex", texture)
		dxSetShaderValue(slot_premul_shader, "tint", tint[1] / 255, tint[2] / 255, tint[3] / 255, tint[4] / 255)
		material = slot_premul_shader
		color = tocolor(255, 255, 255, 255)
	end

	dxDrawImageSection(
		drawX, drawY, drawW, drawH,
		uvInset, uvInset, srcW, srcH,
		material, 0, 0, 0, color, postGUI
	)
	return true
end

-- Limpieza de recursos DX
addEventHandler("onClientResourceStop", resourceRoot, function()
	if isElement(filled) then destroyElement(filled) end
	if isElement(not_filled) then destroyElement(not_filled) end
	if isElement(slot_premul_shader) then destroyElement(slot_premul_shader) end
end)

--- @param tbl table
--- @param value any
--- @return number, any | nil
function table.findItem(tbl, value)
	if (not tbl) or (type(tbl) ~= "table") then
		return false
	end
	for key, val in pairs(tbl) do
		if table.compare(val, value) then
			return key, val
		end
	end
	return false
end

--- @param tbl table
--- @param value any
--- @return number, any | nil
function table.findItemReverse(tbl, value)
	if (not tbl) or (type(tbl) ~= "table") then
		return false
	end
	for key = #tbl, 1, -1 do
		local val = tbl[key]
		if table.compare(value, val) then
			return key, val
		end
	end
	return false
end

--- @param tbl1 table
--- @param tbl2 table
--- @return boolean
function table.compare(tbl1, tbl2)
	if (not tbl1) or not tbl2 or (type(tbl1) ~= "table") or (type(tbl2) ~= "table") then
		return false
	end
	for key, value in pairs(tbl1) do
		if value ~= tbl2[key] or tbl2.item == 29 and value ~= tonumber(tbl2[key]) then
			return false
		end
	end
	return true
end

--- @param tbl table
--- @return table
function table.copy(tbl)
	if (not tbl) or (type(tbl) ~= "table") then
		return false
	end
	local newTable = {}
	for key, value in pairs(tbl) do
		if type(value) == "table" then
			newTable[key] = table.copy(value)
		else
			newTable[key] = value
		end
	end
	return newTable
end