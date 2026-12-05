// Reemplazo de textura mundo/vehículo (vehiclegrunge256).
// MTA prueba técnicas en orden y usa la primera que valide en el hardware del jugador:
// primero la de etapas fijas explícitas; si falla, la mínima (wiki Shader → world textures).

texture Tex0;

technique grunge_fixed
{
    pass P0
    {
        Texture[0] = Tex0;
        ColorOp[0] = SelectArg1;
        ColorArg1[0] = Texture;
        AlphaOp[0] = SelectArg1;
        AlphaArg1[0] = Texture;
        ColorOp[1] = Disable;
        AlphaOp[1] = Disable;
    }
}

technique fallback
{
    pass P0
    {
        Texture[0] = Tex0;
    }
}
