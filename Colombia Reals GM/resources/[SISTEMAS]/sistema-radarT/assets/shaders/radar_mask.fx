// Máscara de forma del radar (portado desde crp_radar_creative).

texture gTexture;
texture gMaskTexture;

float gMaskType = 0;
float gAspect = 1.0;

sampler TextureSampler = sampler_state
{
    Texture = <gTexture>;
    MinFilter = Linear;
    MagFilter = Linear;
    AddressU = Clamp;
    AddressV = Clamp;
};

sampler MaskSampler = sampler_state
{
    Texture = <gMaskTexture>;
    MinFilter = Linear;
    MagFilter = Linear;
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

    float4 texColor = tex2D(TextureSampler, uv);
    float mask = 1.0;

    if (gMaskType == 0)
    {
        float dist = length(centered) * 2.0;
        mask = 1.0 - smoothstep(0.95, 1.0, dist);
    }
    else if (gMaskType == 1)
    {
        mask = 1.0;
    }
    else if (gMaskType == 2)
    {
        float2 c = centered;
        c.x *= gAspect;
        float2 absUV = abs(c) * 2.0;
        float oct = max(max(absUV.x, absUV.y), (absUV.x + absUV.y) * 0.70710678);
        float procMask = 1.0 - smoothstep(0.92, 1.0, oct);
        float texMask = tex2D(MaskSampler, uv).a;
        mask = procMask * texMask;
    }

    texColor.a *= mask;
    return texColor;
}

technique MaskShape
{
    pass P0
    {
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}
