fx_version 'cerulean'
game 'gta5'

name 'zyra_garage'
description 'Zyra Garage — Sistema de garajes'
author 'Zyra Store'
version '1.1.0'
lua54 'yes'

provide 'zyra_garages'

-- init primero (crea Config={}), luego ox_lib, luego configs
shared_scripts {
	'init.lua',
	'@ox_lib/init.lua',
	'config/*.lua',
}

client_scripts {
	'client/*.lua',
	'custom/client/*.lua',
	'client/classes/**/*.lua',
}

server_scripts {
	'@oxmysql/lib/MySQL.lua',
	'server.lua',
	'server/*.lua',
}

files {
    'ui/index.html',
    'ui/assets/*.*',
	'ui/images/*.*',
	'ui/furniture/*.*',
	'ui/vehicles/*.*',
	'ui/sounds/*.*',
	'locales/*.json',
}

ui_page 'ui/index.html'

escrow_ignore {
    'config/*.lua',
	'custom/**/*.lua',
	'server/vehicle_previews.lua',
	'client/vehicle_previews.lua',
	'init.lua',
}
