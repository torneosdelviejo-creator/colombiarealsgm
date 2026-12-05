/// Shadow enhancement shader for MTA:SA
/// Post-process that makes shadows on peds, objects, poles, walls, etc. more visible

//------------------------------------------------------------------------------------------
// Settings
//------------------------------------------------------------------------------------------
float2 fViewportSize = float2(800, 600);
float2 fViewportScale = float2(1, 1);
float2 fViewportPos = float2(0, 0);
texture sTex0;

//------------------------------------------------------------------------------------------
// Sampler for the main texture
//------------------------------------------------------------------------------------------
sampler _tex0 = sampler_state {
    Texture = (sTex0);
	MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = Linear;
    AddressU = Clamp;
    AddressV = Clamp;
};

//------------------------------------------------------------------------------------------
// Structures
//------------------------------------------------------------------------------------------
struct VSInput
{
    float4 Position  : POSITION0;
    float4 TexCoord  : TEXCOORD0;
};

struct PSInput
{
    float4 Position  : POSITION0;
    float2 TexCoord  : TEXCOORD0;
};

//--------------------------------------------------------------------------------------
// Returns a translation matrix
//--------------------------------------------------------------------------------------
float4x4 makeTranslation( float3 trans) 
{
  return float4x4(
     1,  0,  0,  0,
     0,  1,  0,  0,
     0,  0,  1,  0,
     trans.x, trans.y, trans.z, 1
  );
}

//--------------------------------------------------------------------------------------
// Creates projection matrix of a shadered dxDrawImage
//--------------------------------------------------------------------------------------
float4x4 createImageProjectionMatrix(float2 viewportPos, float2 viewportSize, float2 viewportScale, float adjustZFactor, float nearPlane, float farPlane)
{
    float Q = farPlane / ( farPlane - nearPlane );
    float rcpSizeX = 2.0f / viewportSize.x;
    float rcpSizeY = -2.0f / viewportSize.y;
    rcpSizeX *= adjustZFactor;
    rcpSizeY *= adjustZFactor;
    float viewportPosX = 2 * viewportPos.x;
    float viewportPosY = 2 * viewportPos.y;
	
    float4x4 sProjection = {
        float4(rcpSizeX * viewportScale.x, 0, 0,  0), float4(0, rcpSizeY * viewportScale.y, 0, 0), float4(viewportPosX, -viewportPosY, Q, 1),
        float4(( -viewportSize.x / 2.0f - 0.5f ) * rcpSizeX,( -viewportSize.y / 2.0f - 0.5f ) * rcpSizeY, -Q * nearPlane , 0)
    };

    return sProjection;
}

//------------------------------------------------------------------------------------------
// VertexShaderFunction
//------------------------------------------------------------------------------------------
PSInput VS_Shadows(VSInput IN)
{
    PSInput OUT;
    IN.Position.xyz = float3(IN.TexCoord.xy, 0);
    IN.Position.xy *= fViewportSize;
    float4x4 sProjection = createImageProjectionMatrix(fViewportPos, fViewportSize, fViewportScale, 1000, 100, 10000);
    float4 viewPos = mul(float4(IN.Position.xyz, 1), makeTranslation(float3(0, 0, 1000)));
    OUT.Position = mul(viewPos, sProjection);
    OUT.TexCoord = IN.TexCoord.xy;
    return OUT;
}

//------------------------------------------------------------------------------------------
// PixelShaderFunction: enhance shadows and contrast
//------------------------------------------------------------------------------------------
float4 PS_Shadows(PSInput IN) : COLOR0
{
    float4 color = tex2D(_tex0, IN.TexCoord);
    float luminance = dot(color.rgb, float3(0.299, 0.587, 0.114));
    
    // Ajuste ligero de contraste (evitar sumarlo con SSAO fuerte)
    float contrast = 1.02;
    float3 c = saturate((color.rgb - 0.5) * contrast + 0.5);
    
    c = pow(c, 1.02);
    
    c = lerp(c * 0.96, c, saturate(luminance * 1.2));
    
    return float4(c, color.a);
}

//------------------------------------------------------------------------------------------
// Techniques
//------------------------------------------------------------------------------------------
technique shadows
{
    pass P0
    {
        VertexShader = compile vs_3_0 VS_Shadows();
        PixelShader  = compile ps_3_0 PS_Shadows();
    }
}

// Fallback
technique Fallback
{
    pass P0
    {
        // Just draw normally
    }
}
