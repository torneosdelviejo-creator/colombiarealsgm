float2 v02 = float2(800, 600);
static float2 v05 = float2(1 / v02.x, 1 / v02.y);
float2 v03 = float2(1, 1);
float2 v04 = float2(0, 0);
texture v01;
static const float4 t01Params0 = {0.04f, 0.20f, 1.25f, 1.0f};
static const float4 t01Params1 = {4.f, 0.05f, 0.125f, 0.0f};
int CUSTOMFLAGS <string skipUnusedParameters = "yes"; >;
sampler s0 = sampler_state {
    Texture = (v01);
	MinFilter = Linear;
    MagFilter = Linear;
    MipFilter = Linear;
    AddressU = Clamp;
    AddressV = Clamp;
};
struct x29
{
    float4 Position  : POSITION0;
    float4 x43     : TEXCOORD0;
};
struct x30
{
    float4 x44  : POSITION0;
    float4 x43     : TEXCOORD0;
    float4 x42	: TEXCOORD1;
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
x30 x40(x29 IN)
{
    x30 OUT = (x30)0;
    IN.Position.xyz = float3(IN.x43.xy, 0);
    IN.Position.xy *= v02;
    float4x4 y52 = x01(v04, v02, v03, 1000, 100, 10000);
    float4 y53 = mul(float4(IN.Position.xyz, 1), x11(float3(0,0, 1000)));
    OUT.x44 = mul(y53, y52);
    OUT.x43.xy = IN.x43.xy;
    OUT.x42.xy = IN.x43.xy - 0.5 * v05.xy;
    OUT.x42.zw = IN.x43.xy + 0.5 * v05.xy;
    return OUT;
}
float4 x41(x30 IN) : COLOR0
{
	float2 x85 = v05.xy * 1.0;
	float4 x86 = tex2Dlod(s0, float4(IN.x43.xy,0,0));
	float4 OUT = x86;
	float y01 = x86.r;
	float y02 = tex2Dlod(s0, float4(IN.x43.xy + float2( 0, 1) * x85.xy,0,0)).r;
	float y03  = tex2Dlod(s0, float4(IN.x43.xy + float2( 1, 0) * x85.xy,0,0)).r;
	float y05    = tex2Dlod(s0, float4(IN.x43.xy + float2( 0,-1) * x85.xy,0,0)).r;
	float y04   = tex2Dlod(s0, float4(IN.x43.xy + float2(-1, 0) * x85.xy,0,0)).r;
    float y08 = max(max(y05, y04), max(y03, max(y02, y01)));
    float y09 = min(min(y05, y04), min(y03, min(y02, y01)));
    float fRange = y08 - y09;
    if(fRange < max(t01Params0.x, y08 * t01Params0.y))
		return OUT;
	float x99     = tex2Dlod(s0, float4(IN.x43.xy + float2(-1,-1) * x85.xy,0,0)).r;
	float x87 = tex2Dlod(s0, float4(IN.x43.xy + float2( 1, 1) * x85.xy,0,0)).r;
	float x98	  = tex2Dlod(s0, float4(IN.x43.xy + float2( 1,-1) * x85.xy,0,0)).r;
	float x88  = tex2Dlod(s0, float4(IN.x43.xy + float2(-1, 1) * x85.xy,0,0)).r;
    float x93 = y05  + y02;
    float x94 = y04 + y03;
    float x95 = x93 + x94;
    float y25 = (-2.0 * y01) + x93;
    float y26 = (-2.0 * y01) + x94;
    float x89 = x98 + x87;
    float x92 = x99 + x98;
    float y27 = (-2.0 * y03) + x89;
    float y28 = (-2.0 * y05) + x92;
    float x91 = x99 + x88;
    float x90 = x88 + x87;
    float fEdgeH4 = (abs(y25) * 2.0) + abs(y27);
    float fEdgeV4 = (abs(y26) * 2.0) + abs(y28);
    float y29 = (-2.0 * y04) + x91;
    float y30 = (-2.0 * y02) + x90;
    float fEdgeH = abs(y29) + fEdgeH4;
    float fEdgeV = abs(y30) + fEdgeV4;
    float v07SubPixel = x91 + x89;
    float fLengthSign = x85.x;
    bool y13 = fEdgeH >= fEdgeV;
    float y21 = x95 * 2.0 + v07SubPixel;
    if(!y13) y05 = y04;
    if(!y13) y02 = y03;
    if(y13) fLengthSign = x85.y;
    float y22 = (y21 * (1.0/12.0)) - y01;
    float y11 = y05 - y01;
    float y12 = y02 - y01;
    float x96 = y05 + y01;
    float x97 = y02 + y01;
    bool y31 = abs(y11) >= abs(y12);
    float fGradient = max(abs(y11), abs(y12));
    if(y31) fLengthSign = -fLengthSign;
    float fSubPixelC = saturate(abs(y22) * (1.0 / fRange));
    float2 vPositionB;
    vPositionB.x = IN.x43.x;
    vPositionB.y = IN.x43.y;
    float2 vOffsetNP;
    vOffsetNP.x = (!y13) ? 0.0 : x85.x;
    vOffsetNP.y = ( y13) ? 0.0 : x85.y;
    if(!y13) vPositionB.x += fLengthSign * 0.5;
    if( y13) vPositionB.y += fLengthSign * 0.5;
    float2 y19;
    y19.x = vPositionB.x - vOffsetNP.x;
    y19.y = vPositionB.y - vOffsetNP.y;
    float2 y20;
    y20.x = vPositionB.x + vOffsetNP.x;
    y20.y = vPositionB.y + vOffsetNP.y;
    float fSubPixelD = ((-2.0)*fSubPixelC) + 3.0;
    float y06 = tex2Dlod(s0, float4(y19,0,0)).r;
    float y07 = tex2Dlod(s0, float4(y20,0,0)).r;
    float fSubPixelE = (fSubPixelC * fSubPixelC);
    if(!y31) x96 = x97;
    float y10 = fGradient * 1.0/4.0;
    float fSubPixelF = fSubPixelD * fSubPixelE;
    bool y16 = (y01 - x96 * 0.5) < 0.0;
    y06 -= x96 * 0.5;
    y07 -= x96 * 0.5;
    bool y17 = abs(y06) >= y10;
    bool y18 = abs(y07) >= y10;
    if(!y17) y19.x -= vOffsetNP.x;
    if(!y17) y19.y -= vOffsetNP.y;
    bool bDoneNP = (!y17) || (!y18);
    if(!y18) y20.x += vOffsetNP.x;
    if(!y18) y20.y += vOffsetNP.y;
    static const half fSearchScale[11] = {1.0, 1.0, 1.0, 1.0, 1.5, 2.0, 2.0, 2.0, 2.0, 4.0, 8.0};
    for(int i = 0; i < 11; i++)
    {
        if(!y17) y06 = tex2Dlod(s0, float4(y19.xy,0,0)).r;
        if(!y18) y07 = tex2Dlod(s0, float4(y20.xy,0,0)).r;
        if(!y17) y06 = y06 - x96 * 0.5;
        if(!y18) y07 = y07 - x96 * 0.5;
        y17 = abs(y06) >= y10;
        y18 = abs(y07) >= y10;
        if(!y17) y19.x -= vOffsetNP.x * fSearchScale[i];
        if(!y17) y19.y -= vOffsetNP.y * fSearchScale[i];
        bDoneNP = (!y17) || (!y18);
        if(!y18) y20.x += vOffsetNP.x * fSearchScale[i];
        if(!y18) y20.y += vOffsetNP.y * fSearchScale[i];
    }
    float fDestN = IN.x43.x - y19.x;
    float fDestP = y20.x - IN.x43.x;
    if(!y13) fDestN = IN.x43.y - y19.y;
    if(!y13) fDestP = y20.y - IN.x43.y;
    float fSpanLength = (fDestP + fDestN);
    bool y14 = (y06 < 0.0) != y16;
    bool y15 = (y07 < 0.0) != y16;
    bool bDirectionN = fDestN < fDestP;
    float fDest = min(fDestN, fDestP);
    bool bGoodSpan = bDirectionN ? y14 : y15;
    float y23 = fSubPixelF * fSubPixelF;
    float fPixelOffset = (fDest * (-(1.0/fSpanLength))) + 0.5;
    float y24 = y23 * t01Params0.z;
    float fPixelOffsetGood = bGoodSpan ? fPixelOffset : 0.0;
    float fPixelOffsetSubpix = max(fPixelOffsetGood, y24);
    if(!y13) IN.x43.x += fPixelOffsetSubpix * fLengthSign;
    if( y13) IN.x43.y += fPixelOffsetSubpix * fLengthSign;
    OUT = tex2Dlod(s0, float4(IN.x43.xy,0,0));
    return OUT;
}
technique t01
{
    pass P0
    {
        VertexShader = compile vs_3_0 x40();
        PixelShader  = compile ps_3_0 x41();
    }
}
technique t99
{
    pass P0
    {
    }
}
