float2 v02 = float2(800, 600);
float2 v03 = float2(1, 1);
float2 v04 = float2(0, 0);
texture v01;
sampler s0 = sampler_state {
    Texture = (v01);
	MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = Linear;
    AddressU = Clamp;
    AddressV = Clamp;
};
struct x37
{
    float4 Position  : POSITION0;
    float4 TexCoord  : TEXCOORD0;
};
struct x38
{
    float4 Position  : POSITION0;
    float2 TexCoord  : TEXCOORD0;
};
float4x4 x11( float3 trans)
{
  return float4x4(
     1,  0,  0,  0,
     0,  1,  0,  0,
     0,  0,  1,  0,
     trans.x, trans.y, trans.z, 1
  );
}
float4x4 x01(float2 y44, float2 y45, float2 y46, float y47, float y48, float y49)
{
    float Q = y49 / ( y49 - y48 );
    float y50 = 2.0f / y45.x;
    float y51 = -2.0f / y45.y;
    y50 *= y47;
    y51 *= y47;
    float y42 = 2 * y44.x;
    float y43 = 2 * y44.y;
    float4x4 y52 = {
        float4(y50 * y46.x, 0, 0,  0), float4(0, y51 * y46.y, 0, 0), float4(y42, -y43, Q, 1),
        float4(( -y45.x / 2.0f - 0.5f ) * y50,( -y45.y / 2.0f - 0.5f ) * y51, -Q * y48 , 0)
    };
    return y52;
}
x38 x31(x37 IN)
{
    x38 OUT;
    IN.Position.xyz = float3(IN.TexCoord.xy, 0);
    IN.Position.xy *= v02;
    float4x4 y52 = x01(v04, v02, v03, 1000, 100, 10000);
    float4 y53 = mul(float4(IN.Position.xyz, 1), x11(float3(0, 0, 1000)));
    OUT.Position = mul(y53, y52);
    OUT.TexCoord = IN.TexCoord.xy;
    return OUT;
}
float4 x32(x38 IN) : COLOR0
{
    float4 color = tex2D(s0, IN.TexCoord);
    float luminance = dot(color.rgb, float3(0.299, 0.587, 0.114));
    float contrast = 1.02;
    float3 c = saturate((color.rgb - 0.5) * contrast + 0.5);
    c = pow(c, 1.02);
    c = lerp(c * 0.96, c, saturate(luminance * 1.2));
    return float4(c, color.a);
}
technique t02
{
    pass P0
    {
        VertexShader = compile vs_3_0 x31();
        PixelShader  = compile ps_3_0 x32();
    }
}
technique t99
{
    pass P0
    {
    }
}
