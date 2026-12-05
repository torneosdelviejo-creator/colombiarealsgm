// Perspectiva + recorte del minimapa.
// Comprime la parte superior (efecto "mapa echado hacia atrás") y recorta con
// el canal alpha de la máscara (círculo / rectángulo). Todo sigue siendo 2D.
texture sPicTexture;
texture sMaskTexture;

// gPower > 1 curva el eje Y (más perspectiva). gConverge estrecha la parte
// superior en X para reforzar la fuga (0 = sin estrechar).
float gPower = 1.35;
float gConverge = 0.18;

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

float4 PerspectivePS(float2 uv : TEXCOORD0) : COLOR0
{
    // Compresión vertical: la parte de arriba (uv.y pequeño) se aleja.
    float y = pow(uv.y, gPower);
    // Estrechado horizontal hacia el fondo (arriba más angosto).
    float shrink = lerp(1.0 - gConverge, 1.0, y);
    float x = (uv.x - 0.5) / shrink + 0.5;

    float2 srcUV = float2(x, y);
    float4 pic = tex2D(PicSampler, srcUV);
    float4 mask = tex2D(MaskSampler, uv);

    // Fuera del rango válido tras la deformación -> transparente.
    float inside = (x >= 0.0 && x <= 1.0) ? 1.0 : 0.0;
    return float4(pic.rgb, pic.a * mask.a * inside);
}

technique perspective_mask
{
    pass P0
    {
        PixelShader = compile ps_2_0 PerspectivePS();
    }
}
