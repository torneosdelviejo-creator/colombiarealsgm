// Reemplaza Tex_0007_0 por una imagen (skin).
texture gImageTexture;

sampler SamplerImage = sampler_state
{
    Texture = (gImageTexture);
};

struct PSInput
{
    float2 TexCoord : TEXCOORD0;
    float4 Diffuse : COLOR0;
};

float4 PixelShaderFunction(PSInput PS) : COLOR0
{
    float4 texel = tex2D(SamplerImage, PS.TexCoord);
    return texel * PS.Diffuse;
}

technique tec0
{
    pass P0
    {
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}
