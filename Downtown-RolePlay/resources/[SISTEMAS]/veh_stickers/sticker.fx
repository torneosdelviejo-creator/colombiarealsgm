// Overlay UV movible. Sin ramas: cabe en ps_2_0 (max 64 ALU).
texture gStickerTexture;

float2 gMaskMin = float2(0.14, 0.14);
float2 gMaskMax = float2(0.38, 0.40);
float2 gOffset = float2(0.0, 0.0);
float gFade = 0.10;
float gMix = 0.86;
float gBright = 1.0;
float gKeyDark = 0.0;
float gBlacken = 0.0;
float gScale = 1.0;

sampler Sampler0 = sampler_state
{
    Texture = <gStickerTexture>;
    MinFilter = Linear;
    MagFilter = Linear;
    AddressU = Clamp;
    AddressV = Clamp;
};

struct PSInput
{
    float4 Position : POSITION0;
    float4 Diffuse : COLOR0;
    float2 TexCoord : TEXCOORD0;
};

float4 PixelShaderFunction(PSInput PS) : COLOR0
{
    float2 size = max((gMaskMax - gMaskMin) * max(gScale, 0.25), float2(0.01, 0.01));
    float2 t = (PS.TexCoord - gMaskMin - gOffset) / size;
    float4 decal = tex2D(Sampler0, t);

    float inside = step(0.0, t.x) * step(t.x, 1.0) * step(0.0, t.y) * step(t.y, 1.0);
    float edge = saturate(min(min(t.x, 1.0 - t.x), min(t.y, 1.0 - t.y)) / max(gFade, 0.02));
    float lum = dot(decal.rgb, float3(0.30, 0.59, 0.11));
    float mag = step(0.55, decal.r) * step(0.45, decal.b) * step(decal.g, 0.42);

    float a = saturate(decal.a * gMix) * inside * edge * (1.0 - mag);
    a *= lerp(1.0, step(0.10, lum), gKeyDark);

    float3 rgb = lerp(decal.rgb, float3(0.05, 0.05, 0.05), gBlacken) * gBright;
    return float4(saturate(rgb), a);
}

technique stickerLayer
{
    pass P0
    {
        AlphaBlendEnable = TRUE;
        SrcBlend = SRCALPHA;
        DestBlend = INVSRCALPHA;
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}
