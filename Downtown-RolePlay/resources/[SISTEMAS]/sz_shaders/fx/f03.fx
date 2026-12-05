float3 x23 = float3(0, 0, 0);
float2 v02 = float2(800, 600);
float2 v03 = float2(1, 1);
float2 v04 = float2(0, 0);
float2 v07 = float2(1, 3);
float2 v05 = float2(0.00125, 0.00166);
float v06 = 800 / 600;
#include "f05.txt"
uniform float v29 = 1.22;
uniform float v30 = 0.56;
uniform float3 v31 = float3(0.52, 0.49, 0.45);
uniform float v27 = 0.70;
uniform float v28 = 0.94;
uniform float v32 = 1.0;
uniform float v33 = 0.070;
texture v14 < string renderTarget = "yes"; >;
texture v13 < string renderTarget = "yes"; >;
texture gDepthBuffer : DEPTHBUFFER;
float4x4 gProjection : PROJECTION;
float4x4 gView : VIEW;
float4x4 gViewInverse : VIEWINVERSE;
float3 gCameraPosition : CAMERAPOSITION;
int CUSTOMFLAGS < string skipUnusedParameters = "yes"; >;
sampler2D x21 = sampler_state
{
    Texture = (v14);
    AddressU = Clamp;
    AddressV = Clamp;
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = Linear;
};
sampler2D x20 = sampler_state
{
    Texture = (v13);
    AddressU = Clamp;
    AddressV = Clamp;
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = None;
};
sampler x22 = sampler_state
{
    Texture = (gDepthBuffer);
    AddressU = Clamp;
    AddressV = Clamp;
    MinFilter = Point;
    MagFilter = Point;
    MipFilter = None;
};
struct x37
{
    float3 Position : POSITION0;
    float2 TexCoord : TEXCOORD0;
    float4 Diffuse : COLOR0;
};
struct x38
{
    float4 Position : POSITION0;
    float2 TexCoord : TEXCOORD0;
    float2 PixPos : TEXCOORD1;
    float4 y64 : TEXCOORD2;
    float4 Diffuse : COLOR0;
};
float4x4 x11( float3 trans)
{
    return float4x4(
     1,  0,  0,  0,
     0,  1,  0,  0,
     0,  0,  1,  0,
     trans.x, trans.y, trans.z, 1
    );
}
float4x4 x01(float2 y44, float2 y45, float2 y46, float y47, float y48, float y49)
{
    float Q = y49 / ( y49 - y48 );
    float y50 = 2.0f / y45.x;
    float y51 = -2.0f / y45.y;
    y50 *= y47;
    y51 *= y47;
    float y42 = 2 * y44.x;
    float y43 = 2 * y44.y;
    float4x4 y52 = {
        float4(y50 * y46.x, 0, 0,  0), float4(0, y51 * y46.y, 0, 0), float4(y42, -y43, Q, 1),
        float4(( -y45.x / 2.0f - 0.5f ) * y50,( -y45.y / 2.0f - 0.5f ) * y51, -Q * y48 , 0)
    };
    return y52;
}
x38 x09(x37 VS)
{
    x38 PS = (x38)0;
    VS.Position.xyz = float3(VS.TexCoord.xy, 0);
    VS.Position.xy *= v02;
    float4x4 y52 = x01(v04, v02, v03, 1000, 100, 10000);
    float4 y53 = mul(float4(VS.Position.xyz, 1), x11(float3(0,0, 1000.5)));
    PS.Position = mul(y53, y52);
    PS.TexCoord = VS.TexCoord;
    PS.PixPos = VS.Position.xy;
    PS.Diffuse = VS.Diffuse;
    float2 uvToViewADD = - 1 / float2(gProjection[0][0], gProjection[1][1]);
    float2 uvToViewMUL = -2.0 * uvToViewADD.xy;
    PS.y64 = float4(uvToViewMUL, uvToViewADD);
    return PS;
}
float x07( float2 uv )
{
    float4 texel = tex2D(x22, uv);
#if IS_DEPTHBUFFER_RAWZ
    float3 rawval = floor(255.0 * texel.arg + 0.5);
    float3 valueScaler = float3(0.996093809371817670572857294849, 0.0038909914428586627756752238080039, 1.5199185323666651467481343000015e-5);
    return dot(rawval, valueScaler / 255.0);
#else
    return texel.r;
#endif
}
float x35(float posZ)
{
    return gProjection[3][2] / (posZ - gProjection[2][2]);
}
float x13(float posZ)
{
    return (gProjection[3][2] / posZ) + gProjection[2][2];
}
float x12(float posZ)
{
    return (1 - gProjection[2][2])/ (posZ - gProjection[2][2]);
}
float3 x05(float2 coords, float4 uvToView)
{
    return float3(coords.x * uvToView.x + uvToView.z, (1 - coords.y) * uvToView.y + uvToView.w, 1.0)
        * x35(x07(coords.xy));
}
float3 x06(float2 coords, float4 uvToView)
{
    float3 offs = float3(v05.xy, 0);
    float3 f = x05(coords.xy, uvToView);
    float3 d_dx1 = - f + x05(coords.xy + offs.xz, uvToView);
    float3 d_dx2 =   f - x05(coords.xy - offs.xz, uvToView);
    float3 d_dy1 = - f + x05(coords.xy + offs.zy, uvToView);
    float3 d_dy2 =   f - x05(coords.xy - offs.zy, uvToView);
    d_dx1 = lerp(d_dx1, d_dx2, abs(d_dx1.z) > abs(d_dx2.z));
    d_dy1 = lerp(d_dy1, d_dy2, abs(d_dy1.z) > abs(d_dy2.z));
    return (- normalize(cross(d_dy1, d_dx1)));
}
float x08(float2 pixelpos)
{
    float finalBayer = 0.0;
    for(float i = 1-v34; i<= 0; i++)
    {
        float bayerSize = exp2(i);
        float2 bayerCoord = floor(pixelpos * bayerSize) % 2.0;
        float bayer = 2.0 * bayerCoord.x - 4.0 * bayerCoord.x * bayerCoord.y + 3.0 * bayerCoord.y;
        finalBayer += exp2(2.0*(i+v34))* bayer;
    }
    float finalDivisor = 4.0 * exp2(2.0 * v34)- 4.0;
    return finalBayer/ finalDivisor + 1.0/exp2(2.0 * v34);
}
struct x45
{
    float4 World : COLOR0;
    float4 Color : COLOR1;
};
x45 x04(x38 PS)
{
    x45 output;
    float3 y53 = x05(PS.TexCoord, PS.y64);
    float3 y32 = mul(float4(y53, 1), gViewInverse).xyz;
    float3 x72 = normalize(x06(PS.TexCoord.xy, PS.y64));
    float radiusJitter	= x08(PS.PixPos.xy);
    float scenedepth = x12(x07(PS.TexCoord));
    y53 += x72 * scenedepth;
    float SampleRadiusScaled  = 0.2 * v09 * v09 / (v35 * y53.z);
    float mipFactor = SampleRadiusScaled * 3200.0;
    float2 currentVector;
    sincos(2.0*3.14159274*radiusJitter, currentVector.y, currentVector.x);
    static const float fNegInvR2 = -1.0 / (v09 * v09);
    currentVector *= SampleRadiusScaled;
    float z02 = 0.0;
    float2 currentOffset;
    for(int iSample=0; iSample < v35; iSample++)
    {
        currentVector = mul(currentVector.xy, float2x2(0.575, 0.81815, -0.81815, 0.575));
        currentOffset = PS.TexCoord.xy + currentVector.xy * float2(1.0, v06) * (iSample + radiusJitter);
        float mipLevel = saturate(log2(mipFactor * iSample) * 0.2 - 0.6) * 5.0;
        float3 posLod = x05(currentOffset.xy, PS.y64);
        float3 occlVec = -y53 + posLod;
        float  occlDistanceRcp 	= rsqrt(dot(occlVec, occlVec));
        float  occlAngle = dot(occlVec, x72) * occlDistanceRcp;
        float z01 = saturate(1.0 + fNegInvR2 / occlDistanceRcp)  * saturate(occlAngle - v10);
        z02 += z01;
    }
    float res = saturate(z02/(0.4 * (1.0 - v10)*v35 * sqrt(v09)));
    res = pow(abs(res), 1.0 / v36);
    x72 = float3(x72.xyz * 0.5) + 0.5;
    output.Color = float4(x72.xy, res, 1);
    output.World = 0;
    return output;
}
float x14(float4 x81, float4 x79, float x66)
{
    float x70 = abs(x81.w-x79.w);
    float x69 = 1 - saturate(dot(normalize(x81.xyz),normalize(x79.xyz)));
    float x68 = saturate(rcp(v37*x70*5.0*x66));
    float x67 = saturate(rcp(v37*x69*10.0));
    return min(x67,x68);
}
x45 x03(x38 PS)
{
    x45 output;
    float4 x76;
    float4 x79 , x81;
    float  x77, x78;
    float x66;
    float4 x75 = 0.0;
    float z02 = 0.0;
    float2 x73 = tex2D(x21, PS.TexCoord.xy).xy;
    float3 x72 = float3((x73.xy - 0.5) * 2, 0);
    x72.z =  1 - length(x72.xy);
    x72 = normalize(x72);
    float x71 = x12(x07(PS.TexCoord.xy));
    x79 = float4(x72, x71);
    x77  = 0.5;
    z02 = tex2D(x21, PS.TexCoord.xy).z * 0.5;
    x66 = saturate(-dot(x79.xyz, normalize(float3(PS.TexCoord.xy * 2.0 - 1.0, 1.0) * x79.w)));
    for(int x84=-1; x84<=1; x84+=1)
    {
        for(float iStep = 1.0; iStep <= v38; iStep++)
        {
            x75.xy = (2.0 * iStep - 0.5) * x84 * float2(1.0,0.0) * v05 + PS.TexCoord.xy;
            x76.xy = (tex2D(x21, x75.xy).xy - 0.5) * 2;
            x76.z =  1 - length(x76.xy);
			x76.xyz = normalize(x76.xyz);
            x76.w = tex2D(x21, x75.xy).z;
            float x74 = x12(x07(x75.xy));
            x81 = float4(x76.xyz, x74);
            x78 = x14(x81, x79, x66);
            z02 += x76.w * x78;
            x77   += x78;
        }
    }
    output.Color = saturate(float4(x73.xy, z02 / x77, 1));
    output.World = 0;
    return output;
}
struct x39
{
    float4 World : COLOR0;
    float Depth : DEPTH;
};
x39 x02(x38 PS)
{
    x39 output;
    float4 x76;
    float4 x79 , x81;
    float  x77, x78;
    float x66;
    float4 x75 = 0.0;
    float z02  = 0.0;
    float2 x73 = tex2D(x21, PS.TexCoord.xy).xy;
    float3 x72 = float3((x73.xy - 0.5) * 2, 0);
    x72.z = 1 - length(x72.xy);
    x72 = normalize(x72);
    float x71 = x12(x07(PS.TexCoord.xy));
    x79 = float4(x72, x71);
    x77  = 0.5;
    z02 = tex2D(x21,PS.TexCoord.xy).z * 0.5;
    x66 = saturate(-dot(x79.xyz, normalize(float3(PS.TexCoord.xy * 2.0 - 1.0, 1.0)*x79.w)));
    for(int x84=-1; x84<=1; x84+=1)
    {
        for(float iStep = 1.0; iStep <= v38; iStep++)
        {
            x75.xy = (2.0 * iStep - 0.5) * x84 * float2(0.0,1.0) * v05 + PS.TexCoord.xy;
            x76.xy = (tex2D(x21, x75.xy).xy - 0.5) * 2;
            x76.z =  1 - length(x76.xy);
			x76.xyz = normalize(x76.xyz);
            x76.w = tex2D(x21, x75.xy).z;
            float x74 = x12(x07(x75.xy));
            x81 = float4(x76.xyz, x74);
            x78 = x14(x81, x79, x66);
            z02 += x76.w * x78;
            x77 += x78;
        }
    }
    z02 = pow(z02 / x77, v36);
    z02 = 1.0-pow(1.0-z02, v08 * 4.0);
    z02 = lerp(z02, 0.0, smoothstep(v11, v12, x71));
    z02 = saturate(z02);
    z02 = pow(z02, v29);
    z02 *= 1.0 - smoothstep(0.985, 0.9995, x71);
    float dC = x71;
    float dL = x12(x07(PS.TexCoord.xy + float2(-v05.x * 2.0, 0)));
    float dR = x12(x07(PS.TexCoord.xy + float2( v05.x * 2.0, 0)));
    float dU = x12(x07(PS.TexCoord.xy + float2(0, -v05.y * 2.0)));
    float dD = x12(x07(PS.TexCoord.xy + float2(0,  v05.y * 2.0)));
    float gradient = max(max(abs(dL - dC), abs(dR - dC)), max(abs(dU - dC), abs(dD - dC)));
    gradient /= max(dC, 0.0001);
    z02 *= 1.0 - smoothstep(v33 * 0.5, v33, gradient);
    float3 scene = tex2D(x20, PS.TexCoord.xy).rgb;
    float luma = dot(scene, float3(0.2126, 0.7152, 0.0722));
    z02 *= 1.0 - smoothstep(v27, v28, luma);
    z02 = min(z02, v30);
    float3 y41 = lerp(float3(1, 1, 1), v31, z02);
    output.World = float4(saturate(y41.rgb), PS.Diffuse.a);
    output.Depth = x07(PS.TexCoord.xy);
    return output;
}
technique t03
{
  pass P0
  {
    ZEnable = false;
    ZWriteEnable = false;
    CullMode = 1;
    ShadeMode = Gouraud;
    AlphaBlendEnable = true;
    SrcBlend = SrcAlpha;
    DestBlend = InvSrcAlpha;
    AlphaTestEnable = false;
    AlphaRef = 1;
    AlphaFunc = GreaterEqual;
    Lighting = false;
    FogEnable = false;
    VertexShader = compile vs_3_0 x09();
    PixelShader  = compile ps_3_0 x04();
  }
  pass P1
  {
    ZEnable = false;
    ZWriteEnable = false;
    CullMode = 1;
    ShadeMode = Gouraud;
    AlphaBlendEnable = true;
    SrcBlend = SrcAlpha;
    DestBlend = InvSrcAlpha;
    AlphaTestEnable = false;
    AlphaRef = 1;
    AlphaFunc = GreaterEqual;
    Lighting = false;
    FogEnable = false;
    VertexShader = compile vs_3_0 x09();
    PixelShader  = compile ps_3_0 x03();
  }
  pass P2
  {
    ZEnable = true;
    ZWriteEnable = true;
    CullMode = 1;
    ShadeMode = Gouraud;
    AlphaBlendEnable = true;
    SrcBlend = v07.x;
    DestBlend = v07.y;
    AlphaTestEnable = false;
    AlphaRef = 1;
    AlphaFunc = GreaterEqual;
    Lighting = false;
    FogEnable = false;
    VertexShader = compile vs_3_0 x09();
    PixelShader  = compile ps_3_0 x02();
  }
}
technique t99
{
  pass P0
  {
  }
}
