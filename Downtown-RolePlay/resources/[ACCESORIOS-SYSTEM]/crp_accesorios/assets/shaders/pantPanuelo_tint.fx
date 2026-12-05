// Tinte sólido sobre Tex_0007_0 (base negra del TXD).
texture gTexture0 < string textureState="0,Texture"; >;
float4 gColor = float4(1, 1, 1, 1);

sampler Sampler0 = sampler_state
{
    Texture = (gTexture0);
};

struct PSInput
{
    float2 TexCoord : TEXCOORD0;
    float4 Diffuse : COLOR0;
};

float4 PixelShaderFunction(PSInput PS) : COLOR0
{
    float4 texel = tex2D(Sampler0, PS.TexCoord);
    float a = texel.a;
    if (a < 0.01)
        a = 1.0;
    // Base negra: reemplazar RGB por gColor, conservar alpha
    return float4(gColor.rgb, a) * PS.Diffuse;
}

technique tec0
{
    pass P0
    {
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}
