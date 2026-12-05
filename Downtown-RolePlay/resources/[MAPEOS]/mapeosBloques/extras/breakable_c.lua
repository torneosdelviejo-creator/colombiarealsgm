-- Atributo breakable de los .map del editor (antes lo aplicaba mapEditorScriptingExtension_c)
addEventHandler("onClientElementStreamIn", resourceRoot, function()
    if getElementType(source) ~= "object" then return end
    local breakable = getElementData(source, "breakable")
    if breakable ~= nil then
        setObjectBreakable(source, breakable == "true" or breakable == true)
    end
end)
