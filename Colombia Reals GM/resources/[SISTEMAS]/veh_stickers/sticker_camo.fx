// Camo de carrocería. Wrap + tile, mínimo ALU para ps_2_0.
texture gStickerTexture;

float gMix = 0.72;
float gBright = 1.0;
float gTile = 3.2;

sampler Sampler0 = sampler_state
{
    Texture = <gStickerTexture>;
    MinFilter = Linear;
    MagFilter = Linear;
    AddressU = Wrap;
    AddressV = Wrap;
};

struct PSInput
{
    float4 Position : POSITION0;
    float4 Diffuse : COLOR0;
    float2 TexCoord : TEXCOORD0;
};

float4 PixelShaderFunction(PSInput PS) : COLOR0
{
    float4 decal = tex2D(Sampler0, PS.TexCoord * max(gTile, 1.0));
    return float4(saturate(decal.rgb * gBright), saturate(decal.a * gMix));
}

technique stickerCamo
{
    pass P0
    {
        AlphaBlendEnable = TRUE;
        SrcBlend = SRCALPHA;
        DestBlend = INVSRCALPHA;
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}
