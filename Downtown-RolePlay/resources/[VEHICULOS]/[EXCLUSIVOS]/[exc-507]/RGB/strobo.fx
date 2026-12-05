//=====================================================
// strobo.fx - Shader Neon Vehicular (Final con Auto2)
//=====================================================

#include "mta-helper.fx"

//---------------------------------------------
// Parámetros desde Lua
//---------------------------------------------
float4 gManualColor = float4(1,1,1,1); // Color manual
float gMode = 0;                       // 0 = Auto1, 1 = Manual, 2 = Auto2
float gMultiplier = 20.0;              // Intensidad general
float alpha = 1.5;                     // Brillo base
float gScale = 0.95;                   // Escala textura
float speed = 2.0;                     // Velocidad animación

// Textura base del vehículo
texture gTextureVehicle : VEHICLE;
sampler SamplerVehicle = sampler_state {
    Texture = <gTextureVehicle>;
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = Linear;
};

//---------------------------------------------
// Entrada / salida
//---------------------------------------------
struct VSInput {
    float3 Position : POSITION0;
    float2 TexCoord : TEXCOORD0;
};

struct PSInput {
    float4 Position : POSITION0;
    float2 TexCoord : TEXCOORD0;
};

PSInput VertexShaderFunction(VSInput VS) {
    PSInput PS = (PSInput)0;
    PS.Position = MTACalcScreenPosition(VS.Position);
    PS.TexCoord = VS.TexCoord;
    return PS;
}

//---------------------------------------------
// Normalizar color manual (por si llega 0-255)
//---------------------------------------------
float3 normalizeManualColor(float4 mc)
{
    float3 outc = mc.rgb;
    if (outc.r > 1.0 || outc.g > 1.0 || outc.b > 1.0)
        outc /= 255.0;
    return saturate(outc);
}

//---------------------------------------------
// AUTO 1: RGB clásico (rápido / strobe)
//---------------------------------------------
float3 getAutoRGB(float2 uv, float t)
{
    float time = t * speed;
    float offset = sin(time) * 0.5;
    uv.x += offset;
    uv *= gScale;

    float phase = frac(time + uv.x);
    float3 col;

    if (phase < 0.33) {
        float p = phase / 0.33;
        col.r = lerp(1.5, 0.0, p);
        col.g = lerp(0.0, 1.5, p);
        col.b = 0.0;
    } else if (phase < 0.66) {
        float p = (phase - 0.33) / 0.33;
        col.r = 0.0;
        col.g = lerp(1.5, 0.0, p);
        col.b = lerp(0.0, 1.5, p);
    } else {
        float p = (phase - 0.66) / 0.34;
        col.r = lerp(0.0, 1.5, p);
        col.g = 0.0;
        col.b = lerp(1.5, 0.0, p);
    }

    col *= (alpha * gMultiplier * 0.05);
    return saturate(col);
}

//---------------------------------------------
// AUTO 2: Ciclo RGB suave (fluido tipo neón)
//---------------------------------------------
float3 getAutoRGB2(float t)
{
    float time = t * 1.5; // más lento y fluido
    float3 col;

    // Ciclo suave RGB → morado → cian → verde → amarillo → rojo
    col.r = 0.5 + 0.5 * sin(time + 0.0);
    col.g = 0.5 + 0.5 * sin(time + 2.1);
    col.b = 0.5 + 0.5 * sin(time + 4.2);

    // Ajustar brillo y suavizar
    col = pow(col, 1.4); // suaviza los picos de color
    col *= alpha * 0.8;  // menos saturado que el modo 1
    return saturate(col * gMultiplier * 0.05);
}

//---------------------------------------------
// Programa principal del shader
//---------------------------------------------
float4 PixelShaderFunction(PSInput PS) : COLOR0 {
    float3 result = float3(0,0,0);
    float3 manual = normalizeManualColor(gManualColor);

    if (gMode < 0.5) {
        // AUTO 1: RGB rápido
        result = getAutoRGB(PS.TexCoord, gTime);
    }
    else if (gMode < 1.5) {
        // MANUAL: color fijo
        float intensity = (gMultiplier / 20.0) * alpha;
        intensity = clamp(intensity, 0.0, 3.0);
        result = manual * intensity;
    }
    else {
        // AUTO 2: ciclo RGB suave
        result = getAutoRGB2(gTime);
    }

    return float4(saturate(result), 1.0);
}

//---------------------------------------------
// Técnica principal
//---------------------------------------------
technique strobo {
    pass P0 {
        VertexShader = compile vs_2_0 VertexShaderFunction();
        PixelShader  = compile ps_2_0 PixelShaderFunction();
    }
}