WEB_HOOKS = {
    ["triggerEventLog"] = "https://discord.com/api/webhooks/1369467144290435245/P3xhMG9IX5FruQCfNjSH_JNhmCkaXH9z-FwE_NU_i-LJJs0Pp9K-cE2JfzT3lVoSPbE5",
    ["elementDataLog"] = "https://discord.com/api/webhooks/1369467144290435245/P3xhMG9IX5FruQCfNjSH_JNhmCkaXH9z-FwE_NU_i-LJJs0Pp9K-cE2JfzT3lVoSPbE5",
    ["loadLog"] = "https://discord.com/api/webhooks/1369467144290435245/P3xhMG9IX5FruQCfNjSH_JNhmCkaXH9z-FwE_NU_i-LJJs0Pp9K-cE2JfzT3lVoSPbE5",
	["eventThreshold"] = "https://discord.com/api/webhooks/1369467144290435245/P3xhMG9IX5FruQCfNjSH_JNhmCkaXH9z-FwE_NU_i-LJJs0Pp9K-cE2JfzT3lVoSPbE5",
	["invalidEvent"] = "https://discord.com/api/webhooks/1369467144290435245/P3xhMG9IX5FruQCfNjSH_JNhmCkaXH9z-FwE_NU_i-LJJs0Pp9K-cE2JfzT3lVoSPbE5",
	["adminEvents"] = "https://discord.com/api/webhooks/1369467144290435245/P3xhMG9IX5FruQCfNjSH_JNhmCkaXH9z-FwE_NU_i-LJJs0Pp9K-cE2JfzT3lVoSPbE5",
}

LogCfg = {
    elementDataLogAll = false,
    sendDiscord = true,
    -- No volcar embeds enormes a la consola web (Discord sigue recibiendo el payload).
    quietConsoleCategories = {
        invalidEvent = true,
        triggerEventLog = true,
        eventThreshold = true,
        elementDataLog = true,
        loadLog = true,
        adminEvents = true,
    },
    -- Falsos positivos conocidos.
    ignoreInvalidEvents = {
        onRequestLoginPanel = true,
    },
}
