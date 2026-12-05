texture gTexture;
float gProgress = 1.0;
float3 gColor = float3(1.0, 1.0, 1.0);
float3 gBgColor = float3(1.0, 1.0, 1.0);

sampler texSampler = sampler_state {
    Texture = <gTexture>;
    MinFilter = Linear;
    MagFilter = Linear;
};

float4 PS_Main(float2 uv : TEXCOORD0) : COLOR0 {
    float4 tex = tex2D(texSampler, uv);
    if (tex.a < 0.08)
        return float4(0, 0, 0, 0);

    // Vacía de arriba (y=0) hacia abajo (y=1): el resto queda abajo.
    if (uv.y >= (1.0 - saturate(gProgress))) {
        return float4(gColor, tex.a);
    }
    return float4(gBgColor, tex.a * 0.45);
}

technique Main {
    pass P0 {
        PixelShader = compile ps_2_0 PS_Main();
    }
}
