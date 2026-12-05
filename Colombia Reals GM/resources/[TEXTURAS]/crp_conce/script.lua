txd = engineLoadTXD ( "4604.txd" )
engineImportTXD ( txd, 4604 ) 
col = engineLoadCOL ( "4604.col" ) 
engineReplaceCOL ( col, 4604 ) 
dff = engineLoadDFF ( "4604.dff", 0 ) 
engineReplaceModel ( dff, 4604,true )

local ledShader = dxCreateShader([[
float4x4 gWorldViewProjection : WORLDVIEWPROJECTION;

float4 VertexShaderFunction(float3 Position : POSITION) : POSITION
{
    return mul(float4(Position, 1.0), gWorldViewProjection);
}

float4 PixelShaderFunction() : COLOR0
{
    return float4(1.0, 1.0, 1.0, 1.0);
}

technique tlz_led_cool
{
    pass P0
    {
        VertexShader = compile vs_2_0 VertexShaderFunction();
        PixelShader = compile ps_2_0 PixelShaderFunction();
    }
}
]], 0, 60, false, "world")

if ledShader then
    engineApplyShaderToWorldTexture(ledShader, "tlz_led_cool")
else
    outputDebugString("[crp_conce] No se pudo crear el shader de tlz_led_cool", 1)
end