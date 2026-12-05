texture ScreenSource;

sampler Sampler0 = sampler_state
{
    Texture = <ScreenSource>;
    MinFilter = Linear;
    MagFilter = Linear;
    AddressU = Clamp;
    AddressV = Clamp;
};

float4 PixelShaderFunction(float2 uv : TEXCOORD0) : COLOR0
{
    float2 px = float2(1.0 / 1920.0, 1.0 / 1080.0) * 2.4;
    float4 color = 0;
    color += tex2D(Sampler0, uv + float2(-px.x, -px.y));
    color += tex2D(Sampler0, uv + float2(0, -px.y));
    color += tex2D(Sampler0, uv + float2(px.x, -px.y));
    color += tex2D(Sampler0, uv + float2(-px.x, 0));
    color += tex2D(Sampler0, uv);
    color += tex2D(Sampler0, uv + float2(px.x, 0));
    color += tex2D(Sampler0, uv + float2(-px.x, px.y));
    color += tex2D(Sampler0, uv + float2(0, px.y));
    color += tex2D(Sampler0, uv + float2(px.x, px.y));
    return color / 9.0;
}

technique KillBlur
{
    pass P0
    {
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}
