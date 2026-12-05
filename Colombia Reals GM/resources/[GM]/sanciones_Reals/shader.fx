texture ScreenSource;

sampler ScreenSampler = sampler_state
{
    Texture = <ScreenSource>;
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = Linear;
};

float4 PS(float2 uv : TEXCOORD0) : COLOR0
{
    float4 color = tex2D(ScreenSampler, uv);

    float lum = dot(color.rgb, float3(0.299, 0.587, 0.114));

    // Luz ambiental global
    color.rgb += 0.18;

    // Levantar sombras
    float shadowLift = saturate(1.0 - lum);
    color.rgb += shadowLift * 0.12;

    // Contraste suave
    color.rgb = ((color.rgb - 0.5) * 1.12) + 0.5;

    // Saturación suave
    float gray = dot(color.rgb, float3(0.299,0.587,0.114));
    color.rgb = lerp(gray.xxx, color.rgb, 1.18);

    // Luces más limpias
    color.rgb *= 1.04;

    return saturate(color);
}

technique Tecnique1
{
    pass P0
    {
        PixelShader = compile ps_2_0 PS();
    }
}