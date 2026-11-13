Custom = {}
Config = {}
Framework = {}
Internal = {}
Utils = {}

local isServer = IsDuplicityVersion()
local resource_name = GetCurrentResourceName()
local version = GetResourceMetadata(resource_name, 'version', 0) or '1.0.0'

function debugger(...)
    if Config.Debug then print ('[^6DEBUG^0]', ...) end
end

local resourceCategories = {
    framework = {
        'qbx_core',
        'qb-core',
        'es_extended'
    },
    keysystem = {
        'esx_vehiclelock',
        'qbx_vehiclekeys',
        'qb-vehiclekeys',
        'qs-vehiclekeys',
        'wasabi_carlock',
    },
    weather = {
        'Renewed-Weathersync',
        'qb-weathersync',
        'cd_easytime',
    },
}

local function checkResourceState(resource)
    return GetResourceState(resource) == 'starting' or GetResourceState(resource) == 'started'
end

local function findActiveResource(resourceList)
    for _, resource in ipairs(resourceList) do
        if checkResourceState(resource) then
            return resource
        end
    end
    return nil
end

local activeResources = {}
for category, resources in pairs(resourceCategories) do
    activeResources[category] = findActiveResource(resources)
end

activeResources.framework = activeResources.framework == 'es_extended' and 'esx' or activeResources.framework == 'qb-core' and 'qb-core' or activeResources.framework
activeResources.weather = activeResources.weather or '^3No weather resource found'
activeResources.keysystem = activeResources.keysystem or '^3No keysystem resource found^0'
Config.Framework = activeResources.framework
Config.KeySystem = activeResources.keysystem
Config.Weather = activeResources.weather

local function GetFrameworkObject()
    if Config.Framework == 'esx' then
        return exports['es_extended']:getSharedObject()
    elseif Config.Framework == 'qb-core' then
        return exports["qb-core"]:GetCoreObject()
    elseif Config.Framework == 'qbx_core' then
        return exports["qb-core"]:GetCoreObject()
    end
    return nil
end

local frameworkEvents = {
    ['qb-core'] = {
        ['load'] = 'QBCore:Client:OnPlayerLoaded',
        ['unload'] = 'QBCore:Client:OnPlayerUnload',
       ['jobUpdate'] = 'QBCore:Client:OnJobUpdate',
    },
    ['qbx_core'] = {
        ['load'] = 'QBCore:Client:OnPlayerLoaded',
        ['unload'] = 'QBCore:Client:OnPlayerUnload',
        ['jobUpdate'] = 'QBCore:Client:OnJobUpdate',
    },
    ['esx'] = {
        ['load'] = 'esx:playerLoaded',
        ['unload'] = 'esx:playerLogout',
        ['jobUpdate'] = 'esx:setJob',
    },
}

local function CompareVersions(localVer, remoteVer)
    local a = {}
    for n in localVer:gmatch("(%d+)") do a[#a+1] = tonumber(n) end

    local b = {}
    for n in remoteVer:gmatch("(%d+)") do b[#b+1] = tonumber(n) end

    for i = 1, math.max(#a, #b) do
        local x = a[i] or 0
        local y = b[i] or 0
        if x ~= y then
            return y > x
        end
    end

    return false
end

if isServer then
    Framework = GetFrameworkObject()

    local function GetScriptVersion()
        local function ToNumber(str)
            return tonumber(str)
        end
        local update = false
        PerformHttpRequest('https://raw.githubusercontent.com/ElZyraCompanyES/ScriptsVersions/master/'..resource_name..'.txt', function(error, result, headers)
            if not result then 
                CreateThread(function()
                    print('^3========================================================^0')
                    print('^3['..resource_name..']^0')
                    print('* Framework: ^3'..activeResources.framework..'^0')
                    print('* Weather: ^3'..Config.Weather..'^0')
                    print('* Keys: ^3'..Config.KeySystem..'^0')
                    print('* Language: ^3'..Config.Language..'^0')
                    print('* Debug: ' .. (Config.Debug and '^2Enabled' or '^1Disabled') .. '^0')
                    print('* Version: ^3'..version..'^0 Cant get version info!')
                    print('^3========================================================^0')
                end)
                loadScript = true
                return
            end

            local result = json.decode(result)
            
            update = CompareVersions(version, result.version)

            CreateThread(function()
                print('^3========================================================^0')
                print('^3['..resource_name..']^0')
                print('* Framework: ^3'..activeResources.framework..'^0')
                print('* Weather: ^3'..Config.Weather..'^0')
                print('* Keys: ^3'..Config.KeySystem..'^0')
                print('* Language: ^3'..Config.Language..'^0')
                print('* Debug: ' .. (Config.Debug and '^2Enabled' or '^1Disabled') .. '^0')
                print('* Version: ^3'..version..'^0 '..(update and '^1 New Version Available^0' or '^2 Latest Version^0'))
                if update and result.updates and #result.updates > 0 then
                    for _, newsItem in ipairs(result.updates) do
                        print('^2   - ' .. newsItem .. '^0')
                    end
                end
                print('^3========================================================^0')
            end)
            loadScript = true
        end, 'GET', '', {["Content-Type"]="application/json"})
    end

    GetScriptVersion()

else
    Framework = GetFrameworkObject()

    local function onPlayerLoaded()
        TriggerEvent('zyra_garages:client:onPlayerLoad')
    end

    local function onPlayerUnload()
        TriggerEvent('zyra_garages:client:onPlayerUnload')
    end

    local function onJobUpdate(job)
        TriggerEvent('zyra_garages:client:onJobUpdate', job)
    end
    
    local eventName = frameworkEvents[Config.Framework]['load']
    local unloadEventName = frameworkEvents[Config.Framework]['unload']
    local jobUpdateEventName = frameworkEvents[Config.Framework]['jobUpdate']
    
    if eventName then RegisterNetEvent(eventName, onPlayerLoaded) end
    if unloadEventName then RegisterNetEvent(unloadEventName, onPlayerUnload) end
    if jobUpdateEventName then RegisterNetEvent(jobUpdateEventName, onJobUpdate) end

    RegisterNetEvent('zyra_garages:client:notify', function(message, type, duration)
        Custom.Notify(message, type, duration)
    end)
end

local Translations = {}

local function loadLocaleFile(key)
    local res = GetCurrentResourceName()
    local file = LoadResourceFile(res, ('locales/%s.json'):format(key))
        or LoadResourceFile(res, 'locales/es.json')
        or LoadResourceFile(res, 'locales/en.json')

    if not file then
        print(('[zyra_garage] Locale no encontrado: %s'):format(tostring(key)))
        return {}
    end

    local ok, decoded = pcall(json.decode, file)
    if not ok or type(decoded) ~= 'table' then
        print('[zyra_garage] Locale JSON inválido')
        return {}
    end
    return decoded
end

local function flattenDict(source, target, prefix)
    for key, value in pairs(source) do
        local fullKey = prefix and (prefix .. '.' .. key) or key

        if type(value) == 'table' then
            flattenDict(value, target, fullKey)
        else
            target[fullKey] = value
        end
    end

    return target
end

function locale(str, ...)
    local game = Translations['game']
    local lstr = game and game[str]

    if lstr then
        if ... then
            return lstr:format(...)
        end
        return lstr
    end

    return str
end

function getLocale(type)
    return Translations[type]
end

--- Carga síncrona (NUI no puede recibir null)
function EnsureLocales()
    if type(Translations.nui) == 'table' then
        return true
    end
    local lang = (Config and Config.Language) or 'es'
    local locales = loadLocaleFile(lang)
    for category, translations in pairs(locales) do
        if type(translations) == 'table' then
            Translations[category] = {}
            for id, translation in pairs(translations) do
                Translations[category][id] = translation
            end
        end
    end
    return type(Translations.nui) == 'table'
end

__indexFurniture = {}

CreateThread(function()
    while not Config or not Config.Language do
        Wait(0)
    end
    EnsureLocales()
end)

CreateThread(function()
    while not Config or not Config.Furniture do
        Wait(0)
    end
    for _, category in ipairs(Config.Furniture) do
        if category.items then
            for _, item in ipairs(category.items) do
                __indexFurniture[item.model] = item
            end
        end
    end
end)