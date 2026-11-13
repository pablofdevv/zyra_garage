local QBCore = exports['qb-core']:GetCoreObject()

-- Auto Install SQL
MySQL.ready(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `zyra_garages_list` (
            `id` varchar(50) NOT NULL,
            `name` varchar(50) DEFAULT NULL,
            `label` varchar(50) DEFAULT NULL,
            `type` varchar(50) DEFAULT 'public',
            `price` int(11) DEFAULT 0,
            `interior` varchar(50) DEFAULT NULL,
            `coords` longtext DEFAULT NULL,
            `pedCoords` longtext DEFAULT NULL,
            `spawnPoints` longtext DEFAULT NULL,
            `jobs` longtext DEFAULT NULL,
            `owner` varchar(50) DEFAULT NULL,
            `holders` longtext DEFAULT NULL,
            PRIMARY KEY (`id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]])
    print('^2[Zyra Garages] Tablas SQL inyectadas/verificadas automáticamente.^0')

    -- Columna image_url para preview de vehículos (add-ons incluidos)
    pcall(function()
        MySQL.query.await('ALTER TABLE `player_vehicles` ADD COLUMN `image_url` VARCHAR(512) NULL DEFAULT NULL')
        print('^2[Zyra Garages] Columna image_url verificada en player_vehicles.^0')
    end)
    pcall(function()
        MySQL.query.await('ALTER TABLE `owned_vehicles` ADD COLUMN `image_url` VARCHAR(512) NULL DEFAULT NULL')
        print('^2[Zyra Garages] Columna image_url verificada en owned_vehicles.^0')
    end)

    -- Inserción de garajes predeterminados si la tabla está vacía
    local count = MySQL.scalar.await('SELECT COUNT(*) FROM zyra_garages_list')
    if count == 0 then
        local defaultGarages = {
            { name = "legion", label = "Garaje de Legion Square", Position = vector3(220.1418, -800.1686, 30.7227), PedPosition = vector4(215.4677, -808.5453, 30.7597, 248.1795), SpawnPosition = vector4(229.3425, -801.4708, 30.5659, 161.8591), Interior = 'large' },
            { name = "pillbox", label = "Garaje Pillbox Hill", Position = vector3(273.0, -343.85, 44.91), PedPosition = vector4(276.0835, -343.4283, 44.9198, 344.8690), SpawnPosition = vector4(270.75, -340.51, 44.92, 342.03), Interior = 'large' },
            { name = "davis", label = "Garaje Davis", Position = vector3(-71.46, -1821.83, 26.94), PedPosition = vector4(-71.1413, -1829.9701, 26.9420, 230.2688), SpawnPosition = vector4(-66.51, -1828.01, 26.94, 235.64), Interior = 'large' },
            { name = "mesa", label = "Garaje La Mesa", Position = vector3(1032.84, -765.1, 58.18), PedPosition = vector4(1035.1685, -765.1791, 57.9946, 152.8775), SpawnPosition = vector4(1023.2, -764.27, 57.96, 319.66), Interior = 'large' },
            { name = "delperro", label = "Garaje Del Perro", Position = vector3(-1248.69, -1425.71, 4.32), PedPosition = vector4(-1253.3109, -1420.1212, 4.3231, 306.8438), SpawnPosition = vector4(-1244.27, -1422.08, 4.32, 37.12), Interior = 'large' },
            { name = "vespucci", label = "Garaje Vespucci", Position = vector3(-2961.58, 375.93, 15.02), PedPosition = vector4(-2961.7307, 375.5100, 14.8210, 171.7270), SpawnPosition = vector4(-2964.96, 372.07, 14.78, 86.07), Interior = 'small' },
            { name = "alta", label = "Garaje Alta Street", Position = vector3(217.33, 2605.65, 46.04), PedPosition = vector4(217.9141, 2602.0601, 45.7792, 13.1270), SpawnPosition = vector4(216.94, 2608.44, 46.33, 14.07), Interior = 'small' },
            { name = "sandy", label = "Garaje Sandy Shores", Position = vector3(1878.44, 3760.1, 32.94), PedPosition = vector4(1873.9102, 3752.6917, 32.9840, 306.1647), SpawnPosition = vector4(1880.14, 3757.73, 32.93, 215.54), Interior = 'small' },
            { name = "vinewood", label = "Garaje Vinewood", Position = vector3(365.21, 295.6, 103.46), PedPosition = vector4(363.3373, 296.9839, 103.5044, 251.6143), SpawnPosition = vector4(364.84, 289.73, 103.42, 164.23), Interior = 'large' },
            { name = "grapeseed", label = "Garaje Grapeseed", Position = vector3(1713.06, 4745.32, 41.96), PedPosition = vector4(1713.2983, 4742.9219, 42.0254, 16.6958), SpawnPosition = vector4(1710.64, 4746.94, 41.95, 90.11), Interior = 'small' },
            { name = "paleto", label = "Garaje Paleto Bay", Position = vector3(107.32, 6611.77, 31.98), PedPosition = vector4(106.0233, 6613.0356, 31.9787, 230.0135), SpawnPosition = vector4(110.84, 6607.82, 31.86, 265.28), Interior = 'small' },
            { name = "rockford", label = "Garaje Rockford Hills", Position = vector3(328.6457, -210.4855, 54.0863), PedPosition = vector4(337.9874, -214.8659, 54.0863, 73.4874), SpawnPosition = vector4(325.5470, -211.0033, 54.0863, 156.9495), Interior = 'large' },
            { name = "cypress", label = "Garaje Cypress Flats", Position = vector3(-176.8074, -1305.2096, 31.2980), PedPosition = vector4(-167.2547, -1310.2228, 31.3727, 8.5375), SpawnPosition = vector4(-164.0872, -1306.4490, 31.3066, 9.2604), Interior = 'large' },
            { name = "airport", label = "Garaje Aeropuerto", Position = vector3(-1182.7245, -2852.9495, 14.0404), PedPosition = vector4(-1186.2985, -2841.2820, 13.9461, 236.5903), SpawnPosition = vector4(-1178.4406, -2845.8442, 13.9457, 333.0016), Interior = 'large' },
            { name = "puerto", label = "Garaje Puerto", Position = vector3(-802.3275, -1415.8136, 1.5952), PedPosition = vector4(-797.7064, -1419.6964, 1.5952, 54.2872), SpawnPosition = vector4(-803.2337, -1421.8733, -0.4749, 230.6403), Interior = 'large' }
        }

        for i, gar in ipairs(defaultGarages) do
            local pedsList = {'mp_m_freemode_01', 'mp_f_freemode_01', 'a_m_y_business_0'}
            local chosenPed = pedsList[(i % 3) + 1]

            local mappedInterior = ''
            if gar.Interior == 'large' then mappedInterior = 'aw_zyra_garage_deluxe3_shell'
            elseif gar.Interior == 'small' then mappedInterior = 'aw_zyra_garage_deluxe1_shell'
            else mappedInterior = false end

            local pedData = { coords = gar.PedPosition, model = chosenPed }
            local spawnPoints = { gar.SpawnPosition }
            
            MySQL.insert.await('INSERT INTO zyra_garages_list (id, name, label, type, price, interior, coords, pedCoords, spawnPoints, jobs, owner, holders) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)', {
                gar.name, gar.name, gar.label, 'public', 0, mappedInterior,
                json.encode(gar.Position), json.encode(pedData), json.encode(spawnPoints), json.encode({}), '', json.encode({})
            })
        end
        print('^2[Zyra Garages] '..#defaultGarages..' garajes predeterminados inyectados.^0')
    end

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `zyra_garages_furniture` (
            `id` int(11) NOT NULL AUTO_INCREMENT,
            `garage_id` varchar(50) NOT NULL,
            `model` varchar(100) NOT NULL,
            `coords` longtext NOT NULL,
            `rotation` longtext NOT NULL,
            PRIMARY KEY (`id`),
            KEY `garage_id` (`garage_id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]])
    print('^2[Zyra Garages] Tablas SQL inyectadas/verificadas automáticamente.^0')
end)

-- Helper to get player identifier (citizenid and license)
local function GetIdentifier(source)
    local citizenid, license = nil, nil
    if Config.Framework == 'qb-core' or Config.Framework == 'qbx_core' then
        local Player = (QBCore and QBCore.Functions and QBCore.Functions.GetPlayer(source))
        if Player and Player.PlayerData then
            citizenid = Player.PlayerData.citizenid
            license = Player.PlayerData.license
        end
        if not citizenid and exports.qbx_core then
            local p = exports.qbx_core:GetPlayer(source)
            if p and p.PlayerData then
                citizenid = p.PlayerData.citizenid
                license = p.PlayerData.license
            end
        end
    elseif Config.Framework == 'esx' then
        local xPlayer = exports['es_extended']:getSharedObject().GetPlayerFromId(source)
        if xPlayer then
            citizenid = xPlayer.identifier
            license = xPlayer.identifier
        end
    end

    if not license then
        for _, id in ipairs(GetPlayerIdentifiers(source)) do
            if string.sub(id, 1, 8) == "license:" or string.sub(id, 1, 9) == "license2:" then
                license = id
                break
            end
        end
    end

    return citizenid or license, license
end

local function GetPlayerMoney(source)
    if Config.Framework == 'qb-core' or Config.Framework == 'qbx_core' then
        local Player = QBCore.Functions.GetPlayer(source)
        return Player and Player.PlayerData.money['bank'] or 0
    elseif Config.Framework == 'esx' then
        local xPlayer = exports['es_extended']:getSharedObject().GetPlayerFromId(source)
        return xPlayer and xPlayer.getAccount('bank').money or 0
    end
    return 0
end

local function RemovePlayerMoney(source, amount)
    if Config.Framework == 'qb-core' or Config.Framework == 'qbx_core' then
        local Player = QBCore.Functions.GetPlayer(source)
        if Player then Player.Functions.RemoveMoney('bank', amount) end
    elseif Config.Framework == 'esx' then
        local xPlayer = exports['es_extended']:getSharedObject().GetPlayerFromId(source)
        if xPlayer then xPlayer.removeAccountMoney('bank', amount) end
    end
end

-- ==========================================
-- GARAGES MANAGEMENT
-- ==========================================

local function getGaragesFunc()
    local garages = MySQL.query.await('SELECT * FROM zyra_garages_list', {})
    if not garages then return {} end
    
    for i=1, #garages do
        garages[i].coords = json.decode(garages[i].coords)
        
        -- Fix dropPoint to prevent crash
        garages[i].dropPoint = garages[i].coords
        if type(garages[i].dropPoint) == 'table' and not garages[i].dropPoint.interactionDistance then
            garages[i].dropPoint.interactionDistance = 5.0
        end
        
        local pedData = json.decode(garages[i].pedCoords)
        local pedCoords = nil
        if type(pedData) == 'table' then
            pedCoords = pedData.coords or pedData
        end
        garages[i].ped = { coords = pedCoords or garages[i].coords, model = 'mp_m_freemode_01' }
        
        if garages[i].interior == '' or garages[i].interior == 'null' or garages[i].interior == 'false' or garages[i].interior == false or garages[i].interior == nil then
            garages[i].interior = 'none'
        end

        -- Default blip si la base de datos no lo soporta
        garages[i].blip = { enabled = true, sprite = 357, scale = 0.8, color = 4 }

        garages[i].spawnPoints = json.decode(garages[i].spawnPoints)
        garages[i].jobs = json.decode(garages[i].jobs)
        garages[i].holders = json.decode(garages[i].holders)
    end
    
    return garages
end

lib.callback.register('zyra_garages:cb:getGarages', function(source)
    return getGaragesFunc()
end)

-- Alias para la versión antigua del callback
lib.callback.register('zyra_garages:server:getGarages', function(source)
    return getGaragesFunc()
end)

lib.callback.register('zyra_garages:cb:addGarage', function(source, data)
    -- Sanitize ID
    if not data.id or type(data.id) ~= 'string' or data.id == '' then
        data.id = 'gar_' .. tostring(os.time()) .. tostring(math.random(1000, 9999))
    end

    -- Sanitize all fields
    local safeName    = (type(data.name) == 'string' and data.name ~= '') and data.name or data.id
    local safeLabel   = (type(data.label) == 'string') and data.label or safeName
    local safeType    = (type(data.type) == 'string') and data.type or 'public'
    local safePrice   = (type(data.price) == 'number') and data.price or 0
    local safeInt     = (type(data.interior) == 'string' and data.interior ~= '') and data.interior or 'none'
    local safeCoords  = (type(data.coords) == 'table') and json.encode(data.coords) or 'null'

    -- Forzar modelo de ped por defecto
    if type(data.ped) ~= 'table' then data.ped = {} end
    if not data.ped.model or data.ped.model == '' then
        data.ped.model = 'mp_m_freemode_01'
    end
    if not data.ped.coords and data.coords then
        data.ped.coords = data.coords
    end
    local safePed     = json.encode(data.ped)

    local safeSpawns  = (type(data.spawnPoints) == 'table') and json.encode(data.spawnPoints) or '[]'
    local safeJobs    = json.encode((type(data.jobs) == 'table') and data.jobs or {})
    local safeOwner   = (type(data.owner) == 'string') and data.owner or ''
    local safeHolders = json.encode((type(data.holders) == 'table') and data.holders or {})

    local insert = MySQL.insert.await('INSERT INTO zyra_garages_list (id, name, label, type, price, interior, coords, pedCoords, spawnPoints, jobs, owner, holders) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)', {
        data.id, safeName, safeLabel, safeType, safePrice, safeInt,
        safeCoords, safePed, safeSpawns, safeJobs, safeOwner, safeHolders
    })
    
    if insert then
        data.name      = safeName
        data.label     = safeLabel
        data.interior  = safeInt
        data.dropPoint = data.coords or {}
        if type(data.dropPoint) == 'table' and not data.dropPoint.interactionDistance then
            data.dropPoint.interactionDistance = 5.0
        end
        TriggerClientEvent('zyra_garages:client:UpdateGarage', -1, data)
        return true
    end
    return false
end)

lib.callback.register('zyra_garages:cb:editGarage', function(source, data)
    -- Validar ID obligatorio
    if not data.id or type(data.id) ~= 'string' or data.id == '' then
        return false
    end

    -- Sanitize all fields
    local safeName   = (type(data.name) == 'string' and data.name ~= '') and data.name or data.id
    local safeLabel  = (type(data.label) == 'string') and data.label or safeName
    local safeType   = (type(data.type) == 'string') and data.type or 'public'
    local safePrice  = (type(data.price) == 'number') and data.price or 0
    local safeInt    = (type(data.interior) == 'string' and data.interior ~= '') and data.interior or 'none'
    local safeCoords = (type(data.coords) == 'table') and json.encode(data.coords) or 'null'

    if type(data.ped) ~= 'table' then data.ped = {} end
    data.ped.model = 'mp_m_freemode_01'
    if not data.ped.coords and data.coords then
        data.ped.coords = data.coords
    end
    local safePed    = json.encode(data.ped)
    local safeSpawns = (type(data.spawnPoints) == 'table') and json.encode(data.spawnPoints) or '[]'
    local safeJobs   = json.encode((type(data.jobs) == 'table') and data.jobs or {})

    MySQL.update.await('UPDATE zyra_garages_list SET name = ?, label = ?, type = ?, price = ?, interior = ?, coords = ?, pedCoords = ?, spawnPoints = ?, jobs = ? WHERE id = ?', {
        safeName, safeLabel, safeType, safePrice, safeInt,
        safeCoords, safePed, safeSpawns, safeJobs,
        data.id
    })
    data.dropPoint = data.coords or {}
    if type(data.dropPoint) == 'table' and not data.dropPoint.interactionDistance then
        data.dropPoint.interactionDistance = 5.0
    end
    TriggerClientEvent('zyra_garages:client:UpdateGarage', -1, data)
    return true
end)

lib.callback.register('zyra_garages:cb:deleteGarage', function(source, data)
    MySQL.query.await('DELETE FROM zyra_garages_list WHERE id = ?', {data.id})
    TriggerClientEvent('zyra_garages:client:DeleteGarage', -1, data.id)
    return true
end)

lib.callback.register('zyra_garages:cb:buyGarage', function(source, garageId)
    local identifier = GetIdentifier(source)
    local garage = MySQL.query.await('SELECT * FROM zyra_garages_list WHERE id = ?', {garageId})
    if garage[1] and garage[1].price > 0 then
        local money = GetPlayerMoney(source)
        if money >= garage[1].price then
            RemovePlayerMoney(source, garage[1].price)
            MySQL.update.await('UPDATE zyra_garages_list SET owner = ? WHERE id = ?', {identifier, garageId})
            return true
        end
    end
    return false
end)

-- ==========================================
-- VEHICLES MANAGEMENT (owned_vehicles + player_vehicles)
-- ==========================================

lib.callback.register('zyra_garages:cb:getVehicles', function(source, data)
    local citizenid, license = GetIdentifier(source)
    if not citizenid and not license then return {} end

    local results = {}
    local seenPlates = {}

    -- 1. Consultar en owned_vehicles (prioridad indicada por el usuario)
    pcall(function()
        local rows = MySQL.query.await('SELECT * FROM owned_vehicles WHERE owner = ? OR owner = ?', {citizenid or '', license or ''})
        if rows and #rows > 0 then
            for _, v in ipairs(rows) do
                if v.plate and not seenPlates[v.plate] then
                    seenPlates[v.plate] = true
                    table.insert(results, {
                        plate  = v.plate,
                        garage = v.garage_id or '',
                        state  = v.state or v.stored or 1,
                        label  = v.plate,
                        mods   = v.vehicle or '{}',
                        model  = v.type or 'car',
                        type   = v.type or 'car',
                        -- ESX: columna vehicle es JSON de props, no spawn name
                        image_url = v.image_url,
                        image = v.image_url,
                    })
                end
            end
        end
    end)

    -- 2. Consultar también en player_vehicles (para compatibilidad total con Qbox)
    pcall(function()
        local rows = MySQL.query.await('SELECT * FROM player_vehicles WHERE citizenid = ? OR license = ?', {citizenid or '', license or ''})
        if rows and #rows > 0 then
            for _, v in ipairs(rows) do
                if v.plate and not seenPlates[v.plate] then
                    seenPlates[v.plate] = true
                    table.insert(results, {
                        plate  = v.plate,
                        garage = v.garage or v.garage_id or '',
                        state  = v.state or 1,
                        label  = v.plate,
                        mods   = v.mods or '{}',
                        model  = v.vehicle or '',
                        vehicle = v.vehicle or '', -- spawn name add-on / vanilla
                        type   = v.type or 'car',
                        image_url = v.image_url,
                        image = GetVehicleImage(v.vehicle, v.plate, citizenid, v.image_url),
                    })
                end
            end
        end
    end)

    -- Filtrar por estados y garaje
    local filtered = {}
    for _, veh in ipairs(results) do
        local stateMatch = true
        if data.states and #data.states > 0 then
            stateMatch = false
            for _, s in ipairs(data.states) do
                if tonumber(veh.state) == tonumber(s) then
                    stateMatch = true
                    break
                end
            end
        end

        local garageMatch = true
        if not Config.IgnoreGarageId and data.garage and data.garage ~= '' then
            garageMatch = (veh.garage == data.garage or veh.garage == '' or veh.garage == nil)
        end

        if stateMatch and garageMatch then
            table.insert(filtered, veh)
        end
    end

    return filtered
end)

lib.callback.register('zyra_garages:cb:getVehiclesInside', function(source, garageId)
    -- Vehículos dentro de un interior (estado OUT pero en bucket)
    return {}
end)

lib.callback.register('zyra_garages:cb:takeOutVehicle', function(source, data)
    data = data or {}
    local rawPlate = data.plate and tostring(data.plate) or ''
    local plate = rawPlate:gsub('^%s+', ''):gsub('%s+$', '')
    if plate == '' then
        return false, 'Matrícula inválida'
    end

    local function normPlate(p)
        return tostring(p or ''):gsub('%s+', ''):upper()
    end

    local plateKey = normPlate(plate)
    local citizenid, license = GetIdentifier(source)
    local mods = nil
    local spawnNameHint = nil
    local foundPlate = plate

    local function decodeMods(raw)
        if type(raw) == 'table' then return raw end
        if type(raw) == 'string' and raw ~= '' then
            local ok, dec = pcall(json.decode, raw)
            if ok and type(dec) == 'table' then return dec end
        end
        return {}
    end

    local function takeModelFromRow(row, modsTbl)
        modsTbl = modsTbl or {}
        if modsTbl.model then return modsTbl end
        local col = row.vehicle or row.hash
        if type(col) == 'number' then
            modsTbl.model = col
        elseif type(col) == 'string' and col ~= '' and not col:find('[{[]', 1) then
            modsTbl.model = tonumber(col) or col
            if not tonumber(col) then spawnNameHint = col end
        end
        if not modsTbl.model then
            local clientModel = data.hash or data.model or data.spawnName or data.vehicle
            if clientModel and clientModel ~= true and clientModel ~= false then
                modsTbl.model = clientModel
                if type(clientModel) == 'string' and not tonumber(clientModel) then
                    spawnNameHint = clientModel
                end
            end
        end
        return modsTbl
    end

    if citizenid or license then
        pcall(function()
            local rows = MySQL.query.await(
                'SELECT * FROM player_vehicles WHERE citizenid = ? OR license = ?',
                { citizenid or '', license or '' }
            )
            if not rows then return end
            for _, row in ipairs(rows) do
                if normPlate(row.plate) == plateKey then
                    foundPlate = row.plate
                    mods = takeModelFromRow(row, decodeMods(row.mods))
                    break
                end
            end
        end)
    end

    if not mods or not mods.model then
        pcall(function()
            local rows = MySQL.query.await(
                'SELECT * FROM player_vehicles WHERE TRIM(plate) = ? OR plate = ? OR REPLACE(TRIM(plate), \' \', \'\') = ? LIMIT 5',
                { plate, plate, plateKey }
            )
            if not rows then return end
            for _, row in ipairs(rows) do
                if normPlate(row.plate) == plateKey then
                    foundPlate = row.plate
                    mods = takeModelFromRow(row, decodeMods(row.mods))
                    break
                end
            end
            if (not mods or not mods.model) and rows[1] then
                foundPlate = rows[1].plate
                mods = takeModelFromRow(rows[1], decodeMods(rows[1].mods))
            end
        end)
    end

    if not mods or not mods.model then
        pcall(function()
            local rows = MySQL.query.await(
                'SELECT * FROM owned_vehicles WHERE TRIM(plate) = ? OR plate = ? OR REPLACE(TRIM(plate), \' \', \'\') = ? LIMIT 5',
                { plate, plate, plateKey }
            )
            if not rows then return end
            for _, row in ipairs(rows) do
                if normPlate(row.plate) == plateKey then
                    foundPlate = row.plate
                    mods = takeModelFromRow(row, decodeMods(row.vehicle))
                    break
                end
            end
        end)
    end

    if not mods or not mods.model then
        local clientModel = data.hash or data.model or data.spawnName or data.vehicle
        if clientModel and clientModel ~= true and clientModel ~= false and tostring(clientModel) ~= '' then
            mods = { model = clientModel }
            if type(clientModel) == 'string' and not tonumber(clientModel) then
                spawnNameHint = clientModel
            end
            print(('[zyra_garage] takeOut fallback modelo NUI plate=%s model=%s'):format(plate, tostring(clientModel)))
        end
    end

    if not mods or not mods.model then
        print(('[zyra_garage] takeOut FAIL plate=%s key=%s citizenid=%s'):format(plate, plateKey, tostring(citizenid)))
        return false, 'Vehículo no encontrado en la base de datos'
    end

    pcall(function()
        MySQL.update.await(
            'UPDATE player_vehicles SET state = ?, garage = ? WHERE plate = ? OR TRIM(plate) = ? OR REPLACE(TRIM(plate), \' \', \'\') = ?',
            { Config.VehicleStates.OUT, '', foundPlate, plate, plateKey }
        )
    end)
    pcall(function()
        MySQL.update.await(
            'UPDATE owned_vehicles SET state = ?, stored = ?, garage_id = ? WHERE plate = ? OR TRIM(plate) = ?',
            { Config.VehicleStates.OUT, 0, '', foundPlate, plate }
        )
    end)

    local function decodeVec4(raw)
        if not raw or raw == '' then return nil end
        if type(raw) == 'table' then
            if raw[1] and (raw[1].x or raw[1][1]) then
                local p = raw[1]
                return {
                    x = p.x or p[1],
                    y = p.y or p[2],
                    z = p.z or p[3],
                    w = p.w or p[4] or 0.0,
                }
            end
            if raw.x then
                return { x = raw.x, y = raw.y, z = raw.z, w = raw.w or raw.heading or 0.0 }
            end
            return nil
        end
        local ok, decoded = pcall(json.decode, raw)
        if not ok or not decoded then return nil end
        return decodeVec4(decoded)
    end

    local spawn = nil
    pcall(function()
        local garage = MySQL.query.await(
            'SELECT spawnPoints, pedCoords, coords FROM zyra_garages_list WHERE id = ? OR name = ? LIMIT 1',
            { data.garage, data.garage }
        )
        if garage and garage[1] then
            spawn = decodeVec4(garage[1].spawnPoints)
                or decodeVec4(garage[1].pedCoords)
                or decodeVec4(garage[1].coords)
        end
    end)

    return {
        spawn = spawn,
        spawnName = spawnNameHint,
        plate = foundPlate,
        vehicle = { mods = mods }
    }, ''
end)

lib.callback.register('zyra_garages:cb:takeOutExternal', function(source, data)
    local plate = data and data.plate and tostring(data.plate):gsub('^%s+', ''):gsub('%s+$', '') or nil
    if not plate or plate == '' then
        return false, 'Matrícula inválida'
    end
    local mods = nil

    pcall(function()
        local inOwned = MySQL.query.await(
            'SELECT * FROM owned_vehicles WHERE TRIM(plate) = ? OR plate = ? LIMIT 1',
            { plate, plate }
        )
        if not (inOwned and inOwned[1]) then return end
        pcall(function()
            MySQL.update.await(
                'UPDATE owned_vehicles SET state = ?, stored = ?, garage_id = ? WHERE TRIM(plate) = ? OR plate = ?',
                { Config.VehicleStates.OUT, 0, '', plate, plate }
            )
        end)
        local raw = inOwned[1].vehicle
        if type(raw) == 'string' then
            local ok, dec = pcall(json.decode, raw)
            mods = (ok and type(dec) == 'table' and dec) or {}
        elseif type(raw) == 'table' then
            mods = raw
        else
            mods = {}
        end
    end)

    if not mods or not mods.model then
        pcall(function()
            local inPlayer = MySQL.query.await(
                'SELECT * FROM player_vehicles WHERE TRIM(plate) = ? OR plate = ? LIMIT 1',
                { plate, plate }
            )
            if not (inPlayer and inPlayer[1]) then return end
            pcall(function()
                MySQL.update.await(
                    'UPDATE player_vehicles SET state = ?, garage = ? WHERE TRIM(plate) = ? OR plate = ?',
                    { Config.VehicleStates.OUT, '', plate, plate }
                )
            end)
            local raw = inPlayer[1].mods
            if type(raw) == 'string' then
                local ok, dec = pcall(json.decode, raw)
                mods = (ok and type(dec) == 'table' and dec) or {}
            elseif type(raw) == 'table' then
                mods = raw
            else
                mods = {}
            end
            local col = inPlayer[1].vehicle
            if (not mods.model) and type(col) == 'string' and col ~= '' and not col:find('[{[]', 1) then
                mods.model = tonumber(col) or col
            end
        end)
    end

    if mods and mods.model then
        return { vehicle = { mods = mods } }, ''
    end
    return false, 'Vehículo no encontrado'
end)

lib.callback.register('zyra_garages:cb:getVehicle', function(source, plate)
    if not plate then return nil end

    -- 1. Consultar owned_vehicles
    local inOwned = MySQL.query.await('SELECT * FROM owned_vehicles WHERE plate = ?', {plate})
    if inOwned and inOwned[1] then
        local raw = inOwned[1].vehicle
        local mods = {}
        if type(raw) == 'string' then
            local ok, dec = pcall(json.decode, raw)
            mods = (ok and dec) or {}
        elseif type(raw) == 'table' then
            mods = raw
        end
        local model = mods.model or inOwned[1].type or 'adder'
        return {
            plate = plate,
            mods = mods,
            model = model
        }
    end

    -- 2. Consultar player_vehicles
    local inPlayer = MySQL.query.await('SELECT * FROM player_vehicles WHERE plate = ?', {plate})
    if inPlayer and inPlayer[1] then
        local raw = inPlayer[1].mods
        local mods = {}
        if type(raw) == 'string' then
            local ok, dec = pcall(json.decode, raw)
            mods = (ok and dec) or {}
        elseif type(raw) == 'table' then
            mods = raw
        end
        local model = mods.model or inPlayer[1].vehicle or 'adder'
        return {
            plate = plate,
            mods = mods,
            model = model
        }
    end

    return nil
end)

lib.callback.register('zyra_garages:cb:searchVehicle', function(source, plate, unknown, name, searchAll)
    local inOwned = MySQL.query.await('SELECT * FROM owned_vehicles WHERE plate = ?', {plate})
    if inOwned and inOwned[1] then return inOwned[1] end
    local inPlayer = MySQL.query.await('SELECT * FROM player_vehicles WHERE plate = ?', {plate})
    return inPlayer and inPlayer[1] or nil
end)

lib.callback.register('zyra_garages:cb:storeVehicle', function(source, data)
    local plate = data.plate
    if not plate then return false, 'Matrícula inválida' end

    local trimmedPlate = string.gsub(plate, '^%s*(.-)%s*$', '%1')
    local garageName = data.garage or ''
    local modsJson = data.mods and json.encode(data.mods) or nil

    local function resolveImageToStore(spawnHint, existingUrl)
        if type(existingUrl) == 'string' and existingUrl ~= '' then
            -- No reescribir si ya hay URL útil (http/nui/config)
            if existingUrl:find('^https?://') or existingUrl:find('^nui://') then
                return existingUrl
            end
            if Config.VehicleImages then
                for _, url in pairs(Config.VehicleImages) do
                    if url == existingUrl then return existingUrl end
                end
            end
        end
        local key = NormalizeVehicleImageKey and NormalizeVehicleImageKey(spawnHint) or nil
        if key and Config.VehicleImages and Config.VehicleImages[key] then
            return Config.VehicleImages[key]
        end
        return nil -- no guardar stubs auto en BD
    end

    local updated = false

    -- 1. Actualizar owned_vehicles si existe
    local inOwned = MySQL.query.await('SELECT plate, image_url, vehicle FROM owned_vehicles WHERE plate = ? OR TRIM(plate) = ?', {plate, trimmedPlate})
    if inOwned and inOwned[1] then
        local foundPlate = inOwned[1].plate
        local img = resolveImageToStore(data.vehicle or (data.mods and data.mods.model), inOwned[1].image_url)
        if modsJson and img then
            MySQL.update.await('UPDATE owned_vehicles SET state = ?, stored = ?, garage_id = ?, vehicle = ?, image_url = ? WHERE plate = ?', {
                Config.VehicleStates.STORED, 1, garageName, modsJson, img, foundPlate
            })
        elseif modsJson then
            MySQL.update.await('UPDATE owned_vehicles SET state = ?, stored = ?, garage_id = ?, vehicle = ? WHERE plate = ?', {
                Config.VehicleStates.STORED, 1, garageName, modsJson, foundPlate
            })
        elseif img then
            MySQL.update.await('UPDATE owned_vehicles SET state = ?, stored = ?, garage_id = ?, image_url = ? WHERE plate = ?', {
                Config.VehicleStates.STORED, 1, garageName, img, foundPlate
            })
        else
            MySQL.update.await('UPDATE owned_vehicles SET state = ?, stored = ?, garage_id = ? WHERE plate = ?', {
                Config.VehicleStates.STORED, 1, garageName, foundPlate
            })
        end
        updated = true
    end

    -- 2. Actualizar player_vehicles si existe
    local inPlayer = MySQL.query.await('SELECT plate, image_url, vehicle FROM player_vehicles WHERE plate = ? OR TRIM(plate) = ?', {plate, trimmedPlate})
    if inPlayer and inPlayer[1] then
        local foundPlate = inPlayer[1].plate
        local vehSpawn = inPlayer[1].vehicle or data.vehicle
        local img = resolveImageToStore(vehSpawn, inPlayer[1].image_url)
        if modsJson and img then
            MySQL.update.await('UPDATE player_vehicles SET state = ?, garage = ?, mods = ?, image_url = ? WHERE plate = ?', {
                Config.VehicleStates.STORED, garageName, modsJson, img, foundPlate
            })
        elseif modsJson then
            MySQL.update.await('UPDATE player_vehicles SET state = ?, garage = ?, mods = ? WHERE plate = ?', {
                Config.VehicleStates.STORED, garageName, modsJson, foundPlate
            })
        elseif img then
            MySQL.update.await('UPDATE player_vehicles SET state = ?, garage = ?, image_url = ? WHERE plate = ?', {
                Config.VehicleStates.STORED, garageName, img, foundPlate
            })
        else
            MySQL.update.await('UPDATE player_vehicles SET state = ?, garage = ? WHERE plate = ?', {
                Config.VehicleStates.STORED, garageName, foundPlate
            })
        end
        updated = true
    end

    if not updated then
        return false, 'Este vehículo no te pertenece o no está registrado en el garaje'
    end

    return true, 'Vehículo guardado correctamente'
end)

-- ==========================================
-- INTERIORS / BUCKETS
-- ==========================================

RegisterNetEvent('zyra_garages:sv:enterGarage')
AddEventHandler('zyra_garages:sv:enterGarage', function(garageId, playerIds, data)
    local src = source
    -- Generamos un bucket único para esta instancia
    local bucketId = math.random(100000, 999999)
    SetPlayerRoutingBucket(src, bucketId)
    -- Notificar al cliente si necesita algo más
end)

RegisterNetEvent('zyra_garages:sv:exitGarage')
AddEventHandler('zyra_garages:sv:exitGarage', function(garageId, playerIds)
    local src = source
    SetPlayerRoutingBucket(src, 0)
end)

-- ==========================================
-- ADMIN
-- ==========================================

lib.callback.register('zyra_garages:cb:hasAdminPerms', function(source)
    local hasPerms = false
    if Config.Framework == 'qb-core' or Config.Framework == 'qbx_core' then
        hasPerms = QBCore.Functions.HasPermission(source, Config.Permissions or 'admin')
    end
    return {hasPerms = hasPerms, ignoreGarageId = false}
end)

lib.callback.register('zyra_garages:cb:renameVehicle', function(source, plate, newLabel)
    -- Asumir que la etiqueta no existe nativamente, la ignoramos o la metemos en mods
    return true
end)

-- Callback para inspeccionar vehículo individual (showVehicleInfo)
lib.callback.register('zyra_garages:cb:getVehicle', function(source, plate)
    local mods = nil
    local model = nil

    -- 1. Buscar en owned_vehicles
    local inOwned = MySQL.query.await('SELECT * FROM owned_vehicles WHERE plate = ?', {plate})
    if inOwned and inOwned[1] then
        local raw = inOwned[1].vehicle
        if type(raw) == 'string' then
            local ok, dec = pcall(json.decode, raw)
            mods = (ok and dec) or {}
        elseif type(raw) == 'table' then
            mods = raw
        end
        model = inOwned[1].type or (mods and mods.model)
    else
        -- 2. Buscar en player_vehicles
        local inPlayer = MySQL.query.await('SELECT * FROM player_vehicles WHERE plate = ?', {plate})
        if inPlayer and inPlayer[1] then
            local raw = inPlayer[1].mods
            if type(raw) == 'string' then
                local ok, dec = pcall(json.decode, raw)
                mods = (ok and dec) or {}
            elseif type(raw) == 'table' then
                mods = raw
            end
            model = inPlayer[1].vehicle or (mods and mods.model)
        end
    end

    if not mods then mods = {} end
    if not mods.model and model then
        mods.model = model
    end
    if not mods.plate then
        mods.plate = plate
    end

    return {
        plate = plate,
        mods = mods,
        model = mods.model or model or 'adder'
    }
end)

lib.callback.register('zyra_garages:cb:exitVehicleView', function(source, netId, bucket)
    return true
end)

lib.callback.register('zyra_garages:cb:editVehicle', function(source, data)
    return true
end)

lib.callback.register('zyra_garages:cb:storeVehicleExternal', function(source, data)
    local plate = data.plate
    if not plate then return false, 'Matrícula inválida' end
    local trimmedPlate = string.gsub(plate, '^%s*(.-)%s*$', '%1')

    local inOwned = MySQL.query.await('SELECT plate FROM owned_vehicles WHERE plate = ? OR TRIM(plate) = ?', {plate, trimmedPlate})
    if inOwned and inOwned[1] then
        MySQL.update.await('UPDATE owned_vehicles SET state = ?, stored = ? WHERE plate = ?', {
            Config.VehicleStates.STORED, 1, inOwned[1].plate
        })
        return true, 'Vehículo guardado correctamente'
    end
    local inPlayer = MySQL.query.await('SELECT plate FROM player_vehicles WHERE plate = ? OR TRIM(plate) = ?', {plate, trimmedPlate})
    if inPlayer and inPlayer[1] then
        MySQL.update.await('UPDATE player_vehicles SET state = ? WHERE plate = ?', {
            Config.VehicleStates.STORED, inPlayer[1].plate
        })
        return true, 'Vehículo guardado correctamente'
    end
    return false, 'Este vehículo no te pertenece o no está registrado'
end)

lib.callback.register('zyra_garages:cb:impoundVehicle', function(source, plate)
    local inOwned = MySQL.query.await('SELECT plate FROM owned_vehicles WHERE plate = ?', {plate})
    if inOwned and inOwned[1] then
        MySQL.update.await('UPDATE owned_vehicles SET state = ?, stored = ? WHERE plate = ?', {
            Config.VehicleStates.IMPOUNDED, 0, plate
        })
    end
    local inPlayer = MySQL.query.await('SELECT plate FROM player_vehicles WHERE plate = ?', {plate})
    if inPlayer and inPlayer[1] then
        MySQL.update.await('UPDATE player_vehicles SET state = ? WHERE plate = ?', {
            Config.VehicleStates.IMPOUNDED, plate
        })
    end
    return true
end)

lib.callback.register('zyra_garages:cb:addHolder', function(source, data)
    return true
end)

lib.callback.register('zyra_garages:cb:removeHolder', function(source, data)
    return true
end)

lib.callback.register('zyra_garages:cb:getPlayersInside', function(source, garageId)
    return {}
end)

lib.callback.register('zyra_garages:cb:server:getFurniture', function(source, garageId)
    local res = MySQL.query.await('SELECT * FROM zyra_garages_furniture WHERE garage_id = ?', {garageId}) or {}
    local furniture = {}
    for _, item in ipairs(res) do
        furniture[tostring(item.id)] = {
            id = item.id,
            model = item.model,
            coords = json.decode(item.coords),
            rotation = json.decode(item.rotation)
        }
    end
    return furniture
end)

lib.callback.register('zyra_garages:cb:server:BuyFurniture', function(source, data)
    return true
end)

lib.callback.register('zyra_garages:cb:server:UpdateFurniture', function(source, data)
    return true
end)

lib.callback.register('zyra_garages:cb:ParkVehicle', function(source, slot, plate)
    return true
end)

lib.callback.register('zyra_garages:cb:UnParkVehicle', function(source, plate)
    return true
end)

