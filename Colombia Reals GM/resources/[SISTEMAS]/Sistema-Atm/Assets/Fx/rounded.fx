texture sTex;
float2 sTargetSize = float2(100, 100);
float sRadius = 10.0;
float4 sColor = float4(1, 1, 1, 1);
float4 sFillColor = float4(0, 0, 0, 1);
float4 sBorderColor = float4(1, 1, 1, 1);
float sBorderWidth = 0.0;
float sProgress = 1.0;
bool sUseGradient = false;
float4 sGradientBase = float4(0, 0, 0, 1);

sampler Sampler0 = sampler_state
{
    Texture = (sTex);
};

struct PSInput
{
    float2 TexCoord : TEXCOORD0;
    float4 Color : COLOR0;
};

float4 PixelShaderFunction(PSInput In) : COLOR0
{
    float2 pos = In.TexCoord * sTargetSize;
    float2 center = sTargetSize * 0.5;
    float2 q = abs(pos - center) - (sTargetSize * 0.5 - sRadius);
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - sRadius;
    if (d > 0.0) discard;
    float4 finalColor = sFillColor;
    if (sUseGradient) {
        finalColor = lerp(sFillColor, sGradientBase, In.TexCoord.y);
    }
    finalColor *= sColor;
    if (sBorderWidth > 0.0)
    {
        if (d > -sBorderWidth)
        {
            finalColor = sBorderColor;
        }
    }
    if (sProgress < 1.0)
    {
        if (In.TexCoord.x > sProgress) discard;
    }
    return finalColor * In.Color;
}

technique RoundedBox
{
    pass P0
    {
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}
