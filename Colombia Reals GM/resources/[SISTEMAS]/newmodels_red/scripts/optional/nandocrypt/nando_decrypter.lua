--[[
  Stub NandoCrypt: evita el error "missing NandoCrypt decrypter" si queda
  alguna ruta .nandocrypt vieja en memoria. No descifra nada útil.
  mansion_guette usa pcrypt → escribe models/*.dff y registra rutas en claro.
]]

function ncDecrypt(fileName, callback)
    outputDebugString("[newmodels_red] ncDecrypt stub: ignore encrypted path " .. tostring(fileName), 2)
    if type(callback) == "function" then
        callback(nil)
    end
    return false
end
