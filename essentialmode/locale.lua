Locales = {}
local Config = {}
Config.Locale = 'en'
function _(str, ...)  

	if Locales[Config.Locale] ~= nil then

		if Locales[Config.Locale][str] ~= nil then
			return string.format(Locales[Config.Locale][str], ...)
		else
			return 'Translation [' .. Config.Locale .. '][' .. str .. '] Peyda Nashod'
		end

	else
		return 'Locale [' .. Config.Locale .. '] Peyda Nashod'
	end

end

function _U(str, ...) 
	return tostring(_(str, ...):gsub("^%l", string.upper))
end

