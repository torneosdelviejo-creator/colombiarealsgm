// Estrella coronastar — additive + Z-test
texture gTex;
float gBright = 1.0;

sampler StarSamp = sampler_state {
    Texture = (gTex);
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = None;
    AddressU = Clamp;
    AddressV = Clamp;
};

float4 PixelShaderStar(float2 uv : TEXCOORD0) : COLOR0 {
    float4 t = tex2D(StarSamp, uv);
    float lum = max(t.r, max(t.g, t.b));
    float a = saturate(lum * max(t.a, lum) * gBright);
    clip(a - 0.02);
    return float4(t.rgb * gBright, a);
}

technique star_world {
    pass P0 {
        AlphaBlendEnable = TRUE;
        SrcBlend = SRCALPHA;
        DestBlend = ONE;
        ZEnable = TRUE;
        ZWriteEnable = FALSE;
        ZFunc = LessEqual;
        CullMode = None;
        Lighting = FALSE;
        PixelShader = compile ps_2_0 PixelShaderStar();
    }
}
