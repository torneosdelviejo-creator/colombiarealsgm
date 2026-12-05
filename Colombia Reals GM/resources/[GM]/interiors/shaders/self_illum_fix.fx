// Corrige self-illumination en modelos custom de interiores cerrados.
// El alpha sale de la textura, no del vértice: en este DFF el alpha de vértice es 0
// y con alphaTransparency el modelo desaparece.

texture Tex0;

sampler Sampler0 = sampler_state
{
    Texture = (Tex0);
};

float4x4 gWorld : WORLD;
float4x4 gWorldViewProj : WORLDVIEWPROJECTION;

float3 gSunColor : SUNCOLOR;
float3 gAmbientColor : AMBIENTCOLOR;

float gAmbientMin = 0.32;
float gSunStrength = 0.45;
float gBrightness = 1.15;

struct VSInput
{
    float4 Position : POSITION;
    float3 Normal   : NORMAL;
    float2 TexCoord : TEXCOORD0;
};

struct PSInput
{
    float4 Position : POSITION;
    float3 Lighting : TEXCOORD1;
    float2 TexCoord : TEXCOORD0;
};

PSInput VertexShaderFunction(VSInput VS)
{
    PSInput PS;
    PS.Position = mul(VS.Position, gWorldViewProj);
    PS.TexCoord = VS.TexCoord;

    float3 lighting = max(gAmbientColor, float3(gAmbientMin, gAmbientMin, gAmbientMin));

    float nLen = length(VS.Normal);
    float safeN = step(0.001, nLen);
    float3 n = VS.Normal / max(nLen, 0.001);
    float3 normalWorld = mul(n, (float3x3)gWorld);
    float wn = length(normalWorld);
    float safeW = step(0.001, wn);
    normalWorld /= max(wn, 0.001);

    float3 sunDir = normalize(float3(0.35, 0.45, -0.85));
    float diff = max(dot(normalWorld, sunDir), 0.0) * safeN * safeW;

    lighting += gSunColor * diff * gSunStrength;
    lighting *= gBrightness;
    PS.Lighting = saturate(lighting);
    return PS;
}

float4 PixelShaderFunction(PSInput PS) : COLOR0
{
    float4 texColor = tex2D(Sampler0, PS.TexCoord);
    texColor.rgb *= PS.Lighting;
    return texColor;
}

technique night_fix
{
    pass P0
    {
        VertexShader = compile vs_2_0 VertexShaderFunction();
        PixelShader  = compile ps_2_0 PixelShaderFunction();
    }
}
