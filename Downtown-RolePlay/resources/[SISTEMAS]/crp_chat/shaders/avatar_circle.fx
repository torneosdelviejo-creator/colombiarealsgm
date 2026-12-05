// Máscara circular MTA-compatible (ps_2_0)
texture sPicTexture;

sampler Sampler0 = sampler_state {
    Texture = <sPicTexture>;
    MinFilter = Linear;
    MagFilter = Linear;
    AddressU = Clamp;
    AddressV = Clamp;
};

float4 PixelShaderFunction(float2 uv : TEXCOORD0) : COLOR0 {
    float4 c = tex2D(Sampler0, uv);
    float2 p = uv - 0.5;
    float d = sqrt(p.x * p.x + p.y * p.y);
    float edge0 = 0.45;
    float edge1 = 0.5;
    float t = saturate((d - edge0) / (edge1 - edge0));
    float mask = 1.0 - (t * t * (3.0 - 2.0 * t));
    c.a = c.a * mask;
    return c;
}

technique Technique0 {
    pass P0 {
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}
