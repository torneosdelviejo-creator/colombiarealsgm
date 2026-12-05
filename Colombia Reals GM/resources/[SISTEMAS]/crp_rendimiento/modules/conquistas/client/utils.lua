-- Escala de pantalla + shaders UI.
-- NO sobreescribir dxCreateFont/dxCreateTexture globales (rompe con cache vieja / rutas dobles).

do
	local sw, sh = guiGetScreenSize()
	sw = tonumber(sw) or 1920
	sh = tonumber(sh) or 1080
	if sh < 1 then
		sh = 1080
	end
	screen_width = sw
	screen_height = sh
	screen_scale = math.max(0.6, sh / 1080)
end

--- Helpers opcionales (rutas ya resueltas)
function conquistasCreateFont(nameOrPath, size, ...)
	if type(nameOrPath) ~= "string" or type(size) ~= "number" then
		return false
	end
	local path = nameOrPath
	if not path:find("[/\\]") and not path:lower():find("%.ttf$") then
		path = (ConqRoot or "") .. "files/fonts/" .. path .. ".ttf"
	end
	local ok, result = pcall(dxCreateFont, path, size, ...)
	if ok and result then
		return result
	end
	return false
end

function conquistasCreateTexture(nameOrPath, ...)
	if type(nameOrPath) ~= "string" then
		return false
	end
	local path = nameOrPath
	if not path:find("[/\\]") then
		path = (ConqRoot or "") .. "files/assets/" .. path
	end
	local ok, result = pcall(dxCreateTexture, path, ...)
	if ok and result then
		return result
	end
	return false
end

--- @param withouth_filled boolean
--- @return string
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

local filled, not_filled

local function destroyRoundedShaders()
	if isElement(filled) then
		destroyElement(filled)
	end
	if isElement(not_filled) then
		destroyElement(not_filled)
	end
	filled = nil
	not_filled = nil
end

local function createRoundedShaders()
	local ok1, s1 = pcall(dxCreateShader, rectangle_shader())
	local ok2, s2 = pcall(dxCreateShader, rectangle_shader(true))
	filled = (ok1 and isElement(s1) and s1) or nil
	not_filled = (ok2 and isElement(s2) and s2) or nil
end

function restoreConquistasDxShaders()
	destroyRoundedShaders()
	createRoundedShaders()
end

pcall(createRoundedShaders)

--- @param x number
--- @param y number
--- @param width number
--- @param height number
--- @param color table {number, number, number, number}
--- @param radius table {number, number, number, number}
--- @param empty boolean
function dxDrawRoundedRectangle(x, y, width, height, color, radius, empty)
	local color = color or { 0, 0, 0, 0 }
	local r, g, b, a = unpack(color)
	local empty = empty or false
	if empty then
		if isElement(not_filled) then
			dxSetShaderValue(not_filled, "radius", radius)
			dxSetShaderValue(not_filled, "color", r / 255, g / 255, b / 255, a / 255)
			dxSetShaderValue(not_filled, "textureLoad", false)
			dxDrawImage(x, y, width, height, not_filled)
		else
			dxDrawRectangle(x, y, width, height, tocolor(r, g, b, a))
		end
		return
	end
	if isElement(filled) then
		dxSetShaderValue(filled, "radius", radius)
		dxSetShaderValue(filled, "color", r / 255, g / 255, b / 255, a / 255)
		dxSetShaderValue(filled, "textureLoad", false)
		dxDrawImage(x, y, width, height, filled)
	else
		dxDrawRectangle(x, y, width, height, tocolor(r, g, b, a))
	end
end
