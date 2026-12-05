// Shader de perspectiva para radar MTA:SA (crp_radar_creative, sin modificaciones).
// Crea efecto 3D similar a GTA V.

texture gTexture;

float gRotation = 0.0;
float gPerspective = 0.4;
float gZoom = 1.0;
float2 gMapOffset = float2(0, 0);
float2 gAnchorUV = float2(0.5, 0.5);

sampler TextureSampler = sampler_state
{
    Texture = <gTexture>;
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = Linear;
    AddressU = Clamp;
    AddressV = Clamp;
};

struct PSInput
{
    float2 TexCoord : TEXCOORD0;
};

float4 PixelShaderFunction(PSInput input) : COLOR0
{
    float2 uv = input.TexCoord;
    float2 centered = uv - 0.5;

    float perspectiveFactor = 1.0 - (centered.y * gPerspective);
    centered.x *= perspectiveFactor;

    float depth = 1.0 - pow(1.0 - uv.y, 1.0 + gPerspective * 0.8);
    centered.y = (depth - 0.5) * (1.0 + gPerspective * 0.3);

    float2 centerPivot = float2(0.0, 0.0);
    {
        float2 pivotUV = gAnchorUV;
        float2 pivotCentered = pivotUV - 0.5;
        float pivotPerspective = 1.0 - (pivotCentered.y * gPerspective);
        pivotCentered.x *= pivotPerspective;
        float pivotDepth = 1.0 - pow(1.0 - pivotUV.y, 1.0 + gPerspective * 0.8);
        pivotCentered.y = (pivotDepth - 0.5) * (1.0 + gPerspective * 0.3);
        centerPivot = pivotCentered;
    }
    centered -= centerPivot;

    float cosR = cos(gRotation);
    float sinR = sin(gRotation);
    float2 rotated;
    rotated.x = centered.x * cosR - centered.y * sinR;
    rotated.y = centered.x * sinR + centered.y * cosR;

    rotated /= gZoom;
    rotated += gMapOffset;

    float2 finalUV = rotated + 0.5;

    if (finalUV.x < 0.0 || finalUV.x > 1.0 || finalUV.y < 0.0 || finalUV.y > 1.0)
    {
        return float4(0.04, 0.05, 0.07, 0.0);
    }

    float4 mapColor = tex2D(TextureSampler, finalUV);
    float depthShade = lerp(0.6, 1.0, uv.y);
    mapColor.rgb *= depthShade;

    return mapColor;
}

technique RadarPerspective
{
    pass P0
    {
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}
