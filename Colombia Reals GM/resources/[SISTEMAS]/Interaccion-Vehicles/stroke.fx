float4 BorderColor;
float Radius;
float BorderWidth;
float2 Size;

float Softness = 1.5;

float roundedBoxSDF(float2 p, float2 b, float r)
{
    float2 q = abs(p) - b + r;
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

float4 PixelShader_Stroke(float2 uv : TEXCOORD0) : COLOR0
{
    float2 pos = uv * Size;
    float2 center = Size * 0.5;
    
    // Calculate distance field
    float d = roundedBoxSDF(pos - center, center, Radius);
    
    // Smoothness factor
    float delta = Softness;
    
    // Create a band between -BorderWidth and 0
    // Inside edge (at -BorderWidth)
    float alphaInside = smoothstep(-BorderWidth - delta, -BorderWidth, d);
    
    // Outside edge (at 0)
    float alphaOutside = smoothstep(-delta, 0, d);
    
    // Mask is the difference: 1.0 inside the band, fading out at edges
    float mask = alphaInside - alphaOutside;
    
    return BorderColor * max(0.0, mask);
}

technique HollowRect
{
    pass P0
    {
        PixelShader = compile ps_2_0 PixelShader_Stroke();
        AlphaBlendEnable = true;
        SrcBlend = SrcAlpha;
        DestBlend = InvSrcAlpha;
    }
}
