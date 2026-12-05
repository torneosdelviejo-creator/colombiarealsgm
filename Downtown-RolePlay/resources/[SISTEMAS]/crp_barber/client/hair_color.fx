texture gTexture0 < string textureState="0,Texture"; >;
float4 gColor = float4(1.0, 1.0, 1.0, 1.0);

sampler Sampler0 = sampler_state
{
    Texture = <gTexture0>;
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = Linear;
    AddressU = Wrap;
    AddressV = Wrap;
};

float4 PixelShaderFunction(float2 texCoord : TEXCOORD0) : COLOR0
{
    float4 texel = tex2D(Sampler0, texCoord);
    float lum = dot(texel.rgb, float3(0.299, 0.587, 0.114));
    // Muchos mods de pelo son grises/oscuros: solo multiplicar deja el tinte apagado o invisible.
    float3 tinted = lum * gColor.rgb;
    float3 mult = texel.rgb * gColor.rgb;
    texel.rgb = lerp(mult, tinted, 0.65);
    texel.a *= gColor.a;
    return texel;
}

technique HairColor
{
    pass P0
    {
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}
