fx_version 'cerulean'
game 'gta5'
discord 'https://discord.gg/rxhz2EMQSX'
author 'Project-M'
description 'Nametag Script'
lua54 'yes'

shared_scripts {
    '@es_extended/imports.lua',
    '@ox_lib/init.lua',
    'shared.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server.lua'
}

client_scripts {
    'utils.lua',
    'client.lua'
}

dependencies {
    'es_extended',
    'oxmysql',
    'ox_lib'
}