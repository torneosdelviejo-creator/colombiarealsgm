texture v17;
texture v16;
texture x26;
float2 v19 = float2(1,1);
float2 v20 = float2(0,0);
float v18 = 1;
float v21 = 1;
float v15 = 1;
float v25 = 0.25;
float v23 = 0.1;
float v24 = 1.1;
float v22 = 2;
int gFogEnable  < string renderState="FOGENABLE"; >;
float4 gFogColor < string renderState="FOGCOLOR"; >;
float gFogStart  < string renderState="FOGSTART"; >;
float gFogEnd < string renderState="FOGEND"; >;
#define GENERATE_NORMALS
#include "f06.fx"
sampler x36 = sampler_state
{
    Texture = (gTexture0);
};
sampler2D x17 = sampler_state
{
   Texture = (x26);
   MinFilter = Linear;
   MipFilter = Linear;
   MagFilter = Linear;
   AddressU  = Clamp;
   AddressV  = Clamp;
};
sampler3D x18 = sampler_state
{
   Texture = (v16);
   MinFilter = Linear;
   MagFilter = Linear;
   MipFilter = Point;
};
sampler2D x16 = sampler_state
{
   Texture = (v17);
   AddressU = Mirror;
   AddressV = Mirror;
   MinFilter = Linear;
   MagFilter = Linear;
   MipFilter = Linear;
};
struct x37
{
    float3 Position : POSITION0;
    float3 Normal : NORMAL0;
    float4 Diffuse : COLOR0;
    float2 TexCoord : TEXCOORD0;
};
struct x38
{
    float4 Position : POSITION0;
    float4 Diffuse : COLOR0;
    float2 TexCoord : TEXCOORD0;
    float3 y61 : TEXCOORD1;
    float3 y33 : TEXCOORD2;
    float3 Normal : TEXCOORD3;
    float4 y32 : TEXCOORD4;
    float3 View : TEXCOORD5;
    float3 y54 : TEXCOORD6;
    float4 y63 : COLOR1;
};
x38 x09(x37 VS)
{
    x38 PS = (x38)0;
    float3 x61 = MTACalcWorldPosition( VS.Position );
    PS.View = (gCameraPosition - x61);
    float3 y61 = VS.Normal.yxz;
    y61.xz = VS.TexCoord.xy;
    float3 y33 = normalize( cross(y61, VS.Normal) );
    y61 = normalize( cross(y33, VS.Normal) );
    PS.TexCoord.xy = VS.TexCoord.xy;
    PS.y61 = normalize(mul(y61, (float3x3)gWorldInverseTranspose).xyz);
    PS.y33 = normalize(mul(y33, (float3x3)gWorldInverseTranspose).xyz);
    PS.Normal = normalize(mul(VS.Normal, (float3x3)gWorld));
    float4 y32 = mul( float4(VS.Position.xyz,1) , gWorld);
    float4 y53 = mul( y32 , gView );
    PS.y32 = float4(y32.xyz, y53.z / y53.w);
    float4 projPos = mul( y53, gProjection);
    PS.Position = projPos;
    PS.y54.x = fmod( VS.Position.x, 10 ) * 16 * v21;
    PS.y54.y = fmod( VS.Position.y, 10 ) * 16 * v21;
    PS.y54.z = fmod( VS.Position.z, 10 ) * 16 * v21;
    float NormalZ = pow( mul( VS.Normal, (float3x3)gWorld ).z ,2 );
    float3 h = normalize(normalize(gCameraPosition - x61.xyz) - normalize(gCameraDirection));
    PS.y63.a =  NormalZ * (1 - saturate(pow(saturate(dot(PS.Normal,h)), 2))) * saturate(1 + gCameraDirection.z);
    PS.y63.rgb = gMaterialSpecular.rgb * MTACalculateSpecular( gCameraDirection, gLight1Direction, PS.Normal, gMaterialSpecPower ) * 0.5;
    PS.y63.rgb += MTACalcGTADynamicDiffuse( PS.Normal ).rgb * saturate(gMaterialDiffuse.rgb/2 + 0.2);
    PS.y63.rgb = saturate(PS.y63.rgb);
    PS.Diffuse = MTACalcGTABuildingDiffuse( VS.Diffuse );
    return PS;
}
float3x3 x15(float3 N, float3 p, float2 uv)
{
    float3 dp1 = ddx( p );
    float3 dp2 = ddy( p );
    float2 duv1 = ddx( uv );
    float2 duv2 = ddy( uv );
    float3 dp2perp = cross( dp2, N );
    float3 dp1perp = cross( N, dp1 );
    float3 T = dp2perp * duv1.x + dp1perp * duv2.x;
    float3 B = dp2perp * duv1.y + dp1perp * duv2.y;
    float invmax = rsqrt( max( dot(T,T), dot(B,B) ) );
    return float3x3( -T * invmax, -B * invmax, N );
}
float3 x34(float3 position, float4x4 ViewProjection)
{
    float4 pVP = mul(float4(position, 1.0f), ViewProjection);
    pVP.xy = float2(0.5f, 0.5f) + float2(0.5f, -0.5f) * ((pVP.xy / pVP.w) * v19) + v20;
    return float3(pVP.xy, pVP.z / pVP.w);
}
float3 x33( float3 texel, float3 y32 )
{
    if ( !gFogEnable )
        return texel;
    float y55 = distance( gCameraPosition, y32 );
    float y56 = ( y55 - gFogStart )/( gFogEnd - gFogStart );
    texel.rgb = lerp(texel.rgb, gFogColor.rgb, saturate( y56 ) );
    return texel;
}
float4 x10(x38 PS) : COLOR0
{
    float4 y41 = 1;
    float x47 = 1.00;
    float x48 = 1.00;
    float x46 = 0.10;
    float4 base = gMaterialAmbient;
    float4 x51;
    float4 x52;
    float4 x53;
    float4 x50;
    x51 = base;
    x52.r = base.g / 2 + base.b / 2;
    x52.g = (base.r / 2 + base.b / 2);
    x52.b = base.r / 2 + base.g / 2;
    x53.r = base.r / 2 + base.g / 2;
    x53.g = (base.g / 2 + base.b / 2);
    x53.b = base.b / 2 + base.r / 2;
    x50.r = base.r / 2 + base.b / 2;
    x50.g = (base.g / 2 + base.r / 2);
    x50.b = base.b / 2 + base.g / 2;
    float3 y38 = normalize(PS.Normal);
    float3 x56 = tex3D(x18, PS.y54).rgb;
    x56 = 2 * x56 - 1.0;
    float3 y36 = x46 * x56 + x48 * y38 ;
    float3 y37 = x47 * ( x56 + y38 ) ;
    float3 y39 = normalize( PS.View );
    float3x3 x55 = transpose( float3x3( PS.y61, PS.y33, PS.Normal ) );
    float3 x57 = normalize( mul( x55, y38 ));
    float y59 = saturate(dot(x57, y39));
    x56 = v25 * x56;
    float3 x62 = normalize(refract(PS.Normal, x56, 1));
    float3 x63 = normalize(reflect(-y39, x62));
    float3 x64 = PS.y32.xyz + x63 * v18;
    float y60 = gProjection[3][2] / (1 - gProjection[2][2]);
    x64 += 2 * gWorld[2].xyz * (1.0 + (PS.y32.w / y60));
    float3 nuv = x34(x64 , gViewProjection);
    float4 y40 = tex2D(x16, nuv.xy);
    y40 += v23;
    y40 = pow(y40, v22);
    y40 *= v24;
    y40.rgb = saturate(y40.rgb);
    y40.rgb += gMaterialDiffuse * 0.4;
    y40.rgb = saturate(y40.rgb * v15);
    y40.rgb *= PS.y63.a;
    float4 y58 = tex2D(x36,PS.TexCoord.xy);
    float3 y34 = normalize( mul( x55, y36) );
    float x59 = saturate( dot( y34, y39 ));
    float3 y35 = normalize( mul( x55, y37 ));
    float x60 = saturate( dot( y35, y39 ));
    float x58 = x59 * (x60);
    float4 x54 = x59 * x53 +
        x58 * x51 +
        x58 * x58 * x52 +
        pow( x60, 32 ) * x50;
    float x49 = 1.0 - 0.5 * y59;
    float4 x65 = y40 * x49 + x54 * 0.8;
    x65.rgb += PS.y63.rgb  * (1 + x60 * 0.3);
    x65.a = 1.0;
    float4 Color = 0.017 + x65 / 1 + PS.Diffuse * 0.8;
    Color.rgb += x65 * PS.Diffuse;
    Color *= y58;
    Color.rgb = x33(Color.rgb, PS.y32.xyz);
    Color.a = PS.Diffuse.a;
    return Color;
}
technique t07
{
    pass P0
    {
        VertexShader = compile vs_3_0 x09();
        PixelShader  = compile ps_3_0 x10();
    }
}
technique t99
{
    pass P0
    {
    }
}
