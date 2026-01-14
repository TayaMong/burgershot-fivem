fx_version 'cerulean'
game 'gta5'

author 'WAROENG MODS OPPUNG(WMO TAYA)'
description 'Burgershot Job'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
}

client_scripts {
    'bridge/client/**.lua',
    'cl_burgershot.lua',
}

server_scripts {
    'bridge/server/**.lua',
    'sv_burgershot.lua',
}

lua54 'yes'