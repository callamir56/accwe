function tLength(t)
	local l = 0
	for k,v in pairs(t)do
		l = l + 1
	end

	return l
end
db = {}

-- Database updates are deliberately server-only. Accepting this as a network
-- event would let clients write their own money, permissions, or inventory.
local allowedUserColumns = {
	money = true, bank = true, group = true, inventory = true, loadout = true,
	permission_level = true, license = true, position = true, status = true,
	playerName = true, job = true, job_grade = true, gang = true,
	gang_grade = true, roles = true, is_dead = true
}

function db.updateUser(identifier, new, callback)
	if type(new) ~= 'table' or type(identifier) ~= 'string' then
		if callback then callback(false) end
		return
	end

	local assignments, parameters = {}, { ['@identifier'] = identifier }
	for column, value in pairs(new) do
		if allowedUserColumns[column] and value ~= nil then
			local valueType = type(value)
			if valueType == 'table' then
				value = json.encode(value)
			elseif valueType ~= 'string' and valueType ~= 'number' and valueType ~= 'boolean' then
				value = nil
			end
			if value ~= nil then
				assignments[#assignments + 1] = ('`%s`=@%s'):format(column, column)
				parameters['@' .. column] = value
			end
		end
	end

	if #assignments == 0 then
		if callback then callback(false) end
		return
	end

	exports.ghmattimysql:execute(
		'UPDATE users SET ' .. table.concat(assignments, ', ') .. ' WHERE `identifier`=@identifier',
		parameters,
		function()
			if callback then callback(true) end
		end
	)
end

function db.createUser(identifier, license, callback)
	exports.ghmattimysql:execute('INSERT INTO users (`identifier`, `money`, `bank`, `group`, `inventory`, `loadout`,`permission_level`, `license`) VALUES (@identifier, @money, @bank, @group, @inventory, @loadout, @permission_level, @license);', 
	{
		['@identifier'] 			= identifier, 
		['@money'] 				= settings.defaultSettings.startingCash, 
		['@bank'] 				= settings.defaultSettings.startingBank, 
		['@license'] 			= license, 
		['@group'] 				= "user", 
		['@inventory'] 			= '[]',
		['@loadout']	 			= '[]',
		['@permission_level'] 	= 0 
	}, function(e)
		callback()
	end)
end

function db.doesUserExist(identifier, callback)
	exports.ghmattimysql:execute('SELECT * FROM `users` WHERE `identifier` = @identifier', 
	{
		['@identifier'] = identifier
	}, function(users)
		if users[1] then
			callback(true)
		else
			callback(false)
		end
	end)
end

function db.retrieveUser(identifier, callback)
	exports.ghmattimysql:execute('SELECT * FROM users WHERE `identifier`=@identifier;', 
	{
		['@identifier'] = identifier
	}, function(users)
		if users[1] then
			callback(users[1])
		else
			callback(false)
		end
	end)
end

