texture sTex;
sampler Sampler0 = sampler_state {
    Texture = <sTex>;
    AddressU = Clamp;
    AddressV = Clamp;
    MinFilter = Linear;
    MagFilter = Linear;
};

float4 PixelShaderFunction(float2 uv : TEXCOORD0, float4 diffuse : COLOR0) : COLOR0 {
    float4 color = tex2D(Sampler0, uv) * diffuse;
    float2 p = uv * 2.0 - 1.0;
    float r = length(p);
    float edge = saturate((0.98 - r) / 0.06);
    color.a *= edge;
    if (r > 1.0) color.a = 0;
    return color;
}

technique tec {
    pass P0 {
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}
