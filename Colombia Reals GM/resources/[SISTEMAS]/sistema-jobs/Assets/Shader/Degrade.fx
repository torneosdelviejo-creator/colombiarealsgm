float2 gSize;
float gRadius;

float roundedBoxSDF(float2 uv, float2 size, float radius)
{
    float2 halfSize = size * 0.5;
    float2 p = uv * size - halfSize;
    float2 q = abs(p) - halfSize + radius;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

float4 PixelShaderFunction(float4 color : COLOR0, float2 uv : TEXCOORD0) : COLOR0
{
    float dist = roundedBoxSDF(uv, gSize, gRadius);
    float alpha = 1.0 - smoothstep(0.0, 1.0, dist);
    
    float4 col1 = float4(10.0/255.0, 10.0/255.0, 10.0/255.0, 1.0);
    float4 col2 = float4(0.0/255.0, 120.0/255.0, 230.0/255.0, 0.4);
    
    float4 finalCol = lerp(col1, col2, uv.y);
    finalCol.a *= alpha * color.a;
    
    return finalCol;
}

technique Transition
{
    pass P0
    {
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}
