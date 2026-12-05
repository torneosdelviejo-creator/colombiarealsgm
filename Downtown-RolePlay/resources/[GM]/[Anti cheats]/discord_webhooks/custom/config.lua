--[[
	Author: https://github.com/Fernando-A-Rocha

	Discord Webhooks MTA Resource (Config)
]]

--[[
	List of defined webhooks
	Format: name => URL

		name: can be any string of your choice,
			it is what you will use to trigger it
		URL: webhook URL must be the one you copied
			from channel settings -> Integrations -> Webhooks -> Your webhook -> Copy URL
]]
WEB_HOOKS = {
	-- Example:
	["my_webhook"] = "https://discord.com/api/webhooks/1185761637022584933/21EAhzNtTO7P_ly-B-dPI5b3wNQut1BDHgzs1pcN2CyysAHv6YrG-mwKaZd86t6NHaTM",

	-- SistemaSeteo (solo servidor; rotar en Discord si ya se filtraron)
	["seteo_weapons"] = "https://discord.com/api/webhooks/1519885916494237746/yB54PfNLsI5CiXigAktPKywQjzYUbxJNdT1HUBhS-zgx6NNCbQbvRk2eGYIxOUrDVJVD",
	["seteo_skins"] = "https://discord.com/api/webhooks/1519885232361443418/9uUQ3Xp2jUT_X2BBNLa2Wp4mPwVZGKeq8YYFtfRWMCaBDGWNWoBlfWcSEseiuTGlsnKF",
	["seteo_money"] = "https://discord.com/api/webhooks/1519884928412684340/BA7uVpooCHFKexVOl0SV6FEG4MYtVF-2BbaIlDVkHJ4iOUZ1xqfMX-txlnehbm5Dd1fS",
	["seteo_revivir"] = "https://discord.com/api/webhooks/1519885457381523476/2lCIIH5W8vEUKPxLw62ZmDHpk-THa99Uiqa10gHjtGrOCCpOI9Z6h6DjGCjmo-tF_hI8",
}

-- Custom Log messages format (e.g. add prefix, etc.):
_outputDebugString = outputDebugString
function outputDebugString(message, ...)
	return _outputDebugString("[Discord Webhooks] " .. tostring(message), ...)
end
_outputServerLog = outputServerLog
function outputServerLog(message)
	return _outputServerLog("[Discord Webhooks] " .. tostring(message))
end

-- Set to true to log informative messages to debug console:
LOG_INFO_DEBUG = true

-- Set to true to log errors to debug console:
LOG_ERRORS_DEBUG = true

-- (OPTIONAL) You may want to add a setting to your server's Settings Registry to disable Webhooks
-- 		e.g. You are running a Development server which mirrors your Production server's resources
-- 		and you want to prevent Webhooks from being triggered on the Development server
-- Set it to "1" or "true" to disable webhooks from being triggered
-- Custom Setting name:
SETTING_DISABLE = "@discord_webhooks.disabled"
