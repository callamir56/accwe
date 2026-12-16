resource_manifest_version '44febabe-d386-4d18-afbe-5e627f4af937'

description 'EssentialMode roleplay framework'
lua54 'yes'
server_scripts {
	'@async/async.lua',
	'@mysql-async/lib/MySQL.lua',

	'locale.lua',
	'locales/fr.lua',
	'locales/en.lua',

	'config.lua',
	'config.weapons.lua',

	'server/util.lua',
	'server/common.lua',
	'server/functions.lua',
	'server/paycheck.lua',
	'server/main.lua',
	'server/db.lua',
	'server/classes/player.lua',
	'server/classes/groups.lua',
	'server/player/login.lua',
	-- 'server/commands.lua',
	'shared/modules/math.lua',
	'shared/functions.lua'
}
shared_scripts {
	'@ox_lib/init.lua',
}

client_scripts {
	'locale.lua',
	'locales/fr.lua',
	'locales/en.lua',

	'config.lua',
	'config.weapons.lua',

	'client/common.lua',
	'client/entityiter.lua',
	'client/functions.lua',
	'client/main.lua',

	'client/modules/death.lua',
	'client/modules/scaleform.lua',
	'client/modules/streaming.lua',

	'shared/modules/math.lua',
	'shared/functions.lua'
}

ui_page {
	'html/ui.html'
}

files {
	-- 'locale.js',
	'html/ui.html',
	'html/sound.mp3',

	'html/css/app.css',

	'html/js/*.js',
	'shared/data/vehicle_names.json',
	'html/img/accounts/bank.png',
	'html/img/accounts/black_money.png',
	'html/img/notificationImages/*.jpg'
}

exports {
	'getUser'
}

server_exports {
	'addAdminCommand',
	'addCommand',
	'addGroupCommand',
	'addACECommand',
	'canGroupTarget',
	'log',
	'debugMsg',
	'GetPlayerICName',
	'StopScript',
}