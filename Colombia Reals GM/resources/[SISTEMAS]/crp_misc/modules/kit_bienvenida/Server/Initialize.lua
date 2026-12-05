function Initialize()
    if(not exports["sql"]:query_free("CREATE TABLE IF NOT EXISTS StarterKit (characterID INT, kitClaimed INT)")) then
        outputDebugString("Failed to create StarterKit table.")
        iprint('test')
    end
end
addEventHandler("onResourceStart", resourceRoot, Initialize)