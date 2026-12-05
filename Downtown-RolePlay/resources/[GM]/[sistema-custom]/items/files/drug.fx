texture ScreenSource;
float blurStrength = 0.0035;

sampler ScreenSampler = sampler_state
{
    Texture = ScreenSource;
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = Linear;
    AddressU = Clamp;
    AddressV = Clamp;
};

float4 PixelShaderFunction(float2 uv : TEXCOORD0) : COLOR0
{
    float4 color = tex2D(ScreenSampler, uv);

    color += tex2D(ScreenSampler, uv + float2( blurStrength, 0));
    color += tex2D(ScreenSampler, uv + float2(-blurStrength, 0));
    color += tex2D(ScreenSampler, uv + float2(0,  blurStrength));
    color += tex2D(ScreenSampler, uv + float2(0, -blurStrength));

    color /= 5;

    return color;
}

technique Blur
{
    pass P0
    {
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}