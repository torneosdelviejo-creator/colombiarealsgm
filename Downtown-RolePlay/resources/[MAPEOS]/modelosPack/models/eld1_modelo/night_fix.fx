// Shader para corregir self-illumination en modelos custom
// Fuerza que el modelo reciba iluminacion del mundo correctamente

texture Tex0;

sampler Sampler0 = sampler_state
{
    Texture = (Tex0);
};

float4x4 gWorld : WORLD;
float4x4 gView : VIEW;
float4x4 gProjection : PROJECTION;
float4x4 gWorldViewProj : WORLDVIEWPROJECTION;

float3 gSunColor : SUNCOLOR;
float3 gAmbientColor : AMBIENTCOLOR;

struct VSInput
{
    float4 Position : POSITION;
    float3 Normal   : NORMAL;
    float4 Diffuse  : COLOR0;
    float2 TexCoord : TEXCOORD0;
};

struct PSInput
{
    float4 Position : POSITION;
    float4 Diffuse  : COLOR0;
    float2 TexCoord : TEXCOORD0;
};

PSInput VertexShaderFunction(VSInput VS)
{
    PSInput PS;
    PS.Position = mul(VS.Position, gWorldViewProj);
    PS.TexCoord = VS.TexCoord;

    // Calcula iluminacion usando la normal del vertice + luz ambiente del mundo
    float3 normalWorld = normalize(mul(VS.Normal, (float3x3)gWorld));
    float3 sunDir = normalize(float3(0.5, 0.5, -1.0));
    float diff = max(dot(normalWorld, sunDir), 0.0);

    // Se aumenta el ambient minimo para evitar que quede muy oscuro de dia y de noche
    float3 ambientBoosted = max(gAmbientColor, float3(0.35, 0.35, 0.35));
    float3 lighting = ambientBoosted + gSunColor * diff * 1.2;
    lighting = clamp(lighting, 0.0, 1.0);

    PS.Diffuse = float4(lighting, VS.Diffuse.a);
    return PS;
}

float4 PixelShaderFunction(PSInput PS) : COLOR0
{
    float4 texColor = tex2D(Sampler0, PS.TexCoord);
    texColor.rgb *= PS.Diffuse.rgb;
    return texColor;
}

technique night_fix
{
    pass P0
    {
        VertexShader = compile vs_2_0 VertexShaderFunction();
        PixelShader  = compile ps_2_0 PixelShaderFunction();
    }
}
