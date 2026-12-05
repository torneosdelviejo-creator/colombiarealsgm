function addLogMessage(...)
    local res = getResourceFromName("GMCore")
    if res and getResourceState(res) == "running" and exports.GMCore and exports.GMCore.addLogMessage then
        return exports.GMCore:addLogMessage(...)
    end
    outputDebugString("[logsic stub] GMCore no disponible", 2)
    return false
end
