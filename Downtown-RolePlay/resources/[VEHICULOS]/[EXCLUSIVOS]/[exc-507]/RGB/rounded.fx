// rounded.fx - Shader para recortar esquinas (bordes redondeados limpios)

float4 sColor = float4(1, 1, 1, 1);
float2 sSize = float2(200, 200);
float sRadius = 10.0;

float4 main(float2 uv : TEXCOORD0) : COLOR0
{
    float2 pos = uv * sSize;

    // Calcula distancia a los bordes rectos
    float2 cornerDist = min(pos, sSize - pos);

    // Valor mínimo entre distancias a los bordes
    float minDist = min(cornerDist.x, cornerDist.y);

    // Si el píxel está dentro del radio, dibuja color; si no, transparente
    if (minDist < 0.0 || pos.x < 0.0 || pos.y < 0.0 || pos.x > sSize.x || pos.y > sSize.y)
        discard;

    // Calcula distancias desde las esquinas para el recorte
    float2 corner = 0;
    if (pos.x < sRadius && pos.y < sRadius) corner = float2(sRadius, sRadius);
    else if (pos.x > sSize.x - sRadius && pos.y < sRadius) corner = float2(sSize.x - sRadius, sRadius);
    else if (pos.x < sRadius && pos.y > sSize.y - sRadius) corner = float2(sRadius, sSize.y - sRadius);
    else if (pos.x > sSize.x - sRadius && pos.y > sSize.y - sRadius) corner = float2(sSize.x - sRadius, sSize.y - sRadius);
    else return sColor;

    float dist = distance(pos, corner);
    if (dist > sRadius)
        discard; // recorta fuera del borde

    return sColor;
}

technique Draw
{
    pass P0
    {
        PixelShader = compile ps_2_0 main();
    }
}