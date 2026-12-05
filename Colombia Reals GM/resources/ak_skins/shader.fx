// Reemplazo de textura AK/M4. Blancos suavizados para que no brillen de más.
texture gTexture;
float gBrightness = 1.08;

sampler Sampler0 = sampler_state
{
    Texture = (gTexture);
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = Linear;
};

struct PSInput
{
    float4 Position : POSITION0;
    float2 TexCoord : TEXCOORD0;
};

float4 BrightPS(PSInput PS) : COLOR0
{
    float4 c = tex2D(Sampler0, PS.TexCoord);
    c.rgb *= gBrightness;
    float m = max(max(c.r, c.g), c.b);
    if (m > 0.76)
    {
        float t = saturate((m - 0.76) / 0.24);
        c.rgb = lerp(c.rgb, c.rgb * (0.76 / m), t * 0.72);
    }
    c.rgb = saturate(c.rgb);
    return c;
}

technique TexReplace
{
    pass P0
    {
        Lighting = false;
        FogEnable = false;
        PixelShader = compile ps_2_0 BrightPS();
    }
}

technique fallback
{
    pass P0
    {
        Lighting = false;
        FogEnable = false;
        Texture[0] = gTexture;
        ColorOp[0] = SelectArg1;
        ColorArg1[0] = Texture;
        AlphaOp[0] = SelectArg1;
        AlphaArg1[0] = Texture;
        ColorOp[1] = Disable;
        AlphaOp[1] = Disable;
    }
}
