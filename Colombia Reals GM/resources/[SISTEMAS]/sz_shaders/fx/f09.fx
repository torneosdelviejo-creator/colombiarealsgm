float2 v19 = float2(1,1);
float2 v20 = float2(0,0);
float v18 = 1;
float v21 = 1;
float v15 = 1;
float x24 = 1;
float x25 = 0.2;
float v23 = 0.1;
float v24 = 1.1;
float v22 = 2;
bool v26 = false;
texture v17;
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
  float2 TexCoord1 : TEXCOORD1;
};
struct x38
{
  float4 Position : POSITION0;
  float4 Diffuse : COLOR0;
  float4 Specular : COLOR1;
  float2 TexCoord : TEXCOORD0;
  float3 Normal : TEXCOORD1;
  float4 y32 : TEXCOORD2;
};
x38 x09(x37 VS)
{
    x38 PS = (x38)0;
    MTAFixUpNormal( VS.Normal );
    PS.TexCoord = VS.TexCoord;
    float4 y32 = mul(float4(VS.Position.xyz,1) , gWorld);
    PS.y32.xyz = y32.xyz;
    float4 y53 = mul( y32 , gView );
    PS.y32.w = y53.z / y53.w;
    PS.Position = mul( y53, gProjection);
    PS.Normal = normalize(mul(VS.Normal, (float3x3)gWorld));
    PS.Diffuse = MTACalcGTACompleteDiffuse( PS.Normal, VS.Diffuse );
    PS.Specular.rgb = gMaterialSpecular.rgb * MTACalculateSpecular( gCameraDirection, gLight1Direction, PS.Normal, gMaterialSpecPower ) * x24;
    PS.Specular.a = pow( mul( VS.Normal, (float3x3)gWorld ).z ,2 );
    float3 h = normalize(normalize(gCameraPosition - y32.xyz) - normalize(gCameraDirection));
    PS.Specular.a *=  1 - saturate(pow(saturate(dot(PS.Normal,h)), 2));
    PS.Specular.a *= saturate(1 + gCameraDirection.z);
    return PS;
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
    float x47 = 1.00;
    float4 texel = tex2D(x36, PS.TexCoord);
    float3 x62 = normalize(PS.Normal);
    float3 view = normalize(PS.y32.xyz - gCameraPosition);
    float3 x63 = normalize(reflect(view, x62));
    float3 x64 = PS.y32.xyz + x63 * v18;
    float y60 = gProjection[3][2] / (1 - gProjection[2][2]);
    x64 += 2 * gWorld[2].xyz * (1.0 + (PS.y32.w / y60));
    float3 nuv = x34(x64 , gViewProjection);
    float4 y40 = tex2D(x16, nuv.xy);
    y40 += v23;
    y40 = pow(y40, v22);
    y40 *= v24;
    y40 = saturate(y40 * v15);
    float4 x65 = texel * PS.Diffuse;
    x65.rgb += PS.Specular.rgb;
    x65.rgb += y40.rgb * PS.Specular.a;
    x65.a *= max(0, texel.a);
    x65.rgb += saturate(0.5 * gMaterialSpecular.rgb * x25);
    x65.rgb = saturate(x65.rgb);
    x65.rgb = x33(x65.rgb, PS.y32.xyz);
    return x65;
}
technique t09
{
    pass P0
    {
        VertexShader = compile vs_3_0 x09();
        PixelShader = compile ps_3_0 x10();
    }
}
technique t99
{
    pass P0
    {
    }
}
