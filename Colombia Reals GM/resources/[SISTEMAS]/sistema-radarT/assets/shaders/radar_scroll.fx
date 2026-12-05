// Mueve y gira el minimapa ya dibujado. Un blit por frame, sin rehacer el mapa.
texture sPicTexture;

float2 gCenter = float2(0.5, 0.5);
float gRot = 0;
float2 gScale = float2(0.55, 0.55);

sampler PicSampler = sampler_state
{
    Texture = (sPicTexture);
    MinFilter = Linear;
    MagFilter = Linear;
    AddressU = Clamp;
    AddressV = Clamp;
};

float4 ScrollPS(float2 uv : TEXCOORD0) : COLOR0
{
    float2 p = uv - float2(0.5, 0.5);
    float c = cos(gRot);
    float s = sin(gRot);
    float2 r = float2(p.x * c - p.y * s, p.x * s + p.y * c);
    return tex2D(PicSampler, gCenter + r * gScale);
}

technique radar_scroll
{
    pass P0
    {
        PixelShader = compile ps_2_0 ScrollPS();
    }
}
