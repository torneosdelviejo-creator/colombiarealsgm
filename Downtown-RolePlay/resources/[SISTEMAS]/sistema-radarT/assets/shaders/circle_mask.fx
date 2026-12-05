// Recorte circular del minimapa usando el canal alpha de mask.png.
texture sPicTexture;
texture sMaskTexture;

sampler PicSampler = sampler_state
{
    Texture = (sPicTexture);
    MinFilter = Linear;
    MagFilter = Linear;
    AddressU = Clamp;
    AddressV = Clamp;
};

sampler MaskSampler = sampler_state
{
    Texture = (sMaskTexture);
    MinFilter = Linear;
    MagFilter = Linear;
    AddressU = Clamp;
    AddressV = Clamp;
};

float4 CircleMaskPS(float2 uv : TEXCOORD0) : COLOR0
{
    float4 pic = tex2D(PicSampler, uv);
    float4 mask = tex2D(MaskSampler, uv);
    return float4(pic.rgb, pic.a * mask.a);
}

technique circle_mask
{
    pass P0
    {
        PixelShader = compile ps_2_0 CircleMaskPS();
    }
}
