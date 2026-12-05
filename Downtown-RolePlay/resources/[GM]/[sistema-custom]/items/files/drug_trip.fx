// Viaje de droga GTA V para MTA:SA. Un shader, un color por sustancia.
texture gScreenSource;

sampler ScreenSampler = sampler_state
{
    Texture = (gScreenSource);
    MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = None;
    AddressU = Clamp;
    AddressV = Clamp;
};

float4x4 gWorldViewProjection : WORLDVIEWPROJECTION;

struct FullscreenVSInput
{
    float3 Position : POSITION0;
    float2 TexCoord : TEXCOORD0;
};

struct FullscreenVSOutput
{
    float4 Position : POSITION0;
    float2 TexCoord : TEXCOORD0;
};

FullscreenVSOutput VSFullscreen(FullscreenVSInput input)
{
    FullscreenVSOutput output = (FullscreenVSOutput)0;
    output.Position = mul(float4(input.Position, 1.0), gWorldViewProjection);
    output.TexCoord = input.TexCoord;
    return output;
}

float2 gTexelSize = float2(0.00078125, 0.00138889);
float2 gWave = float2(0.0, 0.0);
float gBreath = 0.0;
float gIntensity = 0.0;

float gSoftFocus = 0.33;
float gBloomThreshold = 0.58;
float gBloomStrength = 0.48;
float gChromaStrength = 0.16;
float gZoomStrength = 0.008;
float gWarpStrength = 0.006;
float gSwayPixels = 2.50;

float3 gTint = float3(1.04, 1.12, 0.72);
float3 gBloomTint = float3(1.10, 1.04, 0.52);

float2 WarpUVFull(float2 uv, float motion)
{
    float2 centeredUV = uv - float2(0.5, 0.5);
    float2 inverseUV = float2(1.0, 1.0) - uv;

    float edgeDistance = min(
        min(uv.x, inverseUV.x),
        min(uv.y, inverseUV.y)
    );

    float edgeFade = saturate(edgeDistance * 24.0);
    float zoomScale = 1.0 - gZoomStrength * motion * saturate(gBreath);
    float2 warpedUV = float2(0.5, 0.5) + centeredUV * zoomScale;

    float2 curve = float2(
        centeredUV.y * abs(centeredUV.y),
        centeredUV.x * abs(centeredUV.x)
    );

    warpedUV += curve * gWave * gWarpStrength * motion * edgeFade;
    warpedUV += gWave * gTexelSize * gSwayPixels * motion * edgeFade;

    return saturate(warpedUV);
}

float2 WarpUVLite(float2 uv, float motion)
{
    float2 centeredUV = uv - float2(0.5, 0.5);
    float2 inverseUV = float2(1.0, 1.0) - uv;

    float edgeDistance = min(
        min(uv.x, inverseUV.x),
        min(uv.y, inverseUV.y)
    );

    float edgeFade = saturate(edgeDistance * 24.0);
    float zoomScale = 1.0 - gZoomStrength * motion * saturate(gBreath);
    float2 warpedUV = float2(0.5, 0.5) + centeredUV * zoomScale;

    warpedUV += gWave * gTexelSize * gSwayPixels * motion * edgeFade;
    return saturate(warpedUV);
}

float3 ApplyFullGrade(float3 color, float level)
{
    float luminance = dot(color, float3(0.299, 0.587, 0.114));
    float3 tintLuma = luminance * gTint;
    color = lerp(color, tintLuma, 0.14 * level);
    float3 gradeScale = lerp(float3(1.0, 1.0, 1.0), gTint, 0.70 * level);
    return color * gradeScale;
}

float3 ApplyLiteGrade(float3 color, float level)
{
    float3 gradeScale = lerp(float3(1.0, 1.0, 1.0), gTint, 0.62 * level);
    return color * gradeScale;
}

float4 PSCannabisFull(float2 uv : TEXCOORD0) : COLOR0
{
    float level = saturate(gIntensity);
    float motion = level * level;
    float2 warpedUV = WarpUVFull(uv, motion);

    float sampleRadius = 1.25 + 1.75 * level;
    float2 sampleStep = gTexelSize * sampleRadius;
    float2 offsetX = float2(sampleStep.x, 0.0);
    float2 offsetY = float2(0.0, sampleStep.y);

    float3 centerColor = tex2D(ScreenSampler, warpedUV).rgb;
    float3 rightColor = tex2D(ScreenSampler, warpedUV + offsetX).rgb;
    float3 leftColor = tex2D(ScreenSampler, warpedUV - offsetX).rgb;
    float3 upColor = tex2D(ScreenSampler, warpedUV - offsetY).rgb;
    float3 downColor = tex2D(ScreenSampler, warpedUV + offsetY).rgb;

    float3 blurColor =
        centerColor * 0.20 +
        (rightColor + leftColor) * 0.12 +
        (upColor + downColor) * 0.12;

    blurColor +=
        (
            tex2D(ScreenSampler, warpedUV + offsetX + offsetY).rgb +
            tex2D(ScreenSampler, warpedUV + offsetX - offsetY).rgb +
            tex2D(ScreenSampler, warpedUV - offsetX + offsetY).rgb +
            tex2D(ScreenSampler, warpedUV - offsetX - offsetY).rgb
        ) * 0.08;

    float softAmount = saturate(gSoftFocus * level);
    float3 color = lerp(centerColor, blurColor, softAmount);

    float chromaAmount = saturate(gChromaStrength * motion);
    color.r = lerp(color.r, rightColor.r, chromaAmount);
    color.b = lerp(color.b, leftColor.b, chromaAmount);

    color = ApplyFullGrade(color, level);

    float bloomLuma = dot(blurColor, float3(0.299, 0.587, 0.114));
    float bloomRange = max(0.05, 1.0 - gBloomThreshold);
    float bloomMask = saturate((bloomLuma - gBloomThreshold) / bloomRange);
    bloomMask *= bloomMask;

    color += blurColor * gBloomTint * (bloomMask * gBloomStrength * level);

    float2 screenUV = uv * 2.0 - 1.0;
    float vignette = saturate((dot(screenUV, screenUV) - 0.30) * 0.80);
    float vignetteStrength = (0.055 + 0.045 * saturate(gBreath)) * level;

    color *= 1.0 - vignette * vignetteStrength;
    return float4(saturate(color), 1.0);
}

float4 PSCannabisLite(float2 uv : TEXCOORD0) : COLOR0
{
    float level = saturate(gIntensity);
    float motion = level * level;
    float2 warpedUV = WarpUVLite(uv, motion);

    float sampleRadius = 1.0 + 1.20 * level;
    float2 sampleStep = gTexelSize * sampleRadius;
    float2 offsetX = float2(sampleStep.x, 0.0);
    float2 offsetY = float2(0.0, sampleStep.y);

    float3 centerColor = tex2D(ScreenSampler, warpedUV).rgb;
    float3 rightColor = tex2D(ScreenSampler, warpedUV + offsetX).rgb;
    float3 leftColor = tex2D(ScreenSampler, warpedUV - offsetX).rgb;
    float3 upColor = tex2D(ScreenSampler, warpedUV - offsetY).rgb;
    float3 downColor = tex2D(ScreenSampler, warpedUV + offsetY).rgb;

    float3 blurColor =
        centerColor * 0.40 +
        (rightColor + leftColor + upColor + downColor) * 0.15;

    float3 color = lerp(
        centerColor,
        blurColor,
        saturate(gSoftFocus * level * 0.75)
    );

    float chromaAmount = saturate(gChromaStrength * motion * 0.80);
    color.r = lerp(color.r, rightColor.r, chromaAmount);
    color.b = lerp(color.b, leftColor.b, chromaAmount);
    color = ApplyLiteGrade(color, level);

    float bloomLuma = dot(blurColor, float3(0.299, 0.587, 0.114));
    float bloomMask = saturate((bloomLuma - gBloomThreshold) * 2.40);
    bloomMask *= bloomMask;

    color += blurColor * gBloomTint * (bloomMask * gBloomStrength * level * 0.72);

    return float4(saturate(color), 1.0);
}

technique CannabisFull
{
    pass P0
    {
        VertexShader = compile vs_2_0 VSFullscreen();
        PixelShader = compile ps_2_a PSCannabisFull();
    }
}

technique CannabisSM2
{
    pass P0
    {
        VertexShader = compile vs_2_0 VSFullscreen();
        PixelShader = compile ps_2_0 PSCannabisLite();
    }
}

technique CopyFallback
{
    pass P0
    {
        Texture[0] = gScreenSource;
        ColorOp[0] = SelectArg1;
        ColorArg1[0] = Texture;
        AlphaOp[0] = SelectArg1;
        AlphaArg1[0] = Texture;
        ColorOp[1] = Disable;
        AlphaOp[1] = Disable;
    }
}
