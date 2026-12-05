texture tex;
float4 color1 = float4(0.02, 0.02, 0.02, 1);
float4 color2 = float4(0, 0.2, 0.4, 1);

float2 gSize = float2(1200, 750);
float gRadius = 20.0;

sampler Sampler0 = sampler_state
{
    Texture = (tex);
};

struct PSInput
{
    float2 TexCoord : TEXCOORD0;
    float4 Diffuse : COLOR0;
};

float roundedBoxSDF(float2 uv, float2 size, float radius)
{
    float2 halfSize = size * 0.5;
    float2 p = uv * size - halfSize;
    float2 q = abs(p) - halfSize + radius;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

float4 PixelShaderFunction(PSInput In) : COLOR0
{
    float4 col = lerp(color1, color2, In.TexCoord.y);
    float dist = roundedBoxSDF(In.TexCoord, gSize, gRadius);
    float alpha = 1.0 - smoothstep(-1.5, 0.5, dist);
    col.a *= alpha;
    return col * In.Diffuse;
}

technique LinearGradient
{
    pass P0
    {
        AlphaBlendEnable = true;
        SrcBlend = SrcAlpha;
        DestBlend = InvSrcAlpha;
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}