--[[
  Previews compartidas: se guardan como data URI en DB (fiable en NUI).
  El PNG en disco es opcional; la NUI NO depende de SaveResourceFile en caliente.
]]

local PreviewCache = {} -- [model] = dataUri

local function normalizeKey(model)
    if not model then return nil end
    local s = tostring(model):lower():gsub('%s+', '')
    if s == '' or tonumber(s) then return nil end
    if not s:match('^[%w_%-]+$') then return nil end
    if #s > 40 then return nil end
    return s
end

local function isDataUri(s)
    return type(s) == 'string' and s:sub(1, 5) == 'data:'
end

local function loadCacheFromDb()
    PreviewCache = {}
    local ok, rows = pcall(function()
        return MySQL.query.await('SELECT model, image FROM zyra_vehicle_previews WHERE image IS NOT NULL')
    end)
    if not ok or type(rows) ~= 'table' then return end
    for i = 1, #rows do
        local m = normalizeKey(rows[i].model)
        if m and isDataUri(rows[i].image) then
            PreviewCache[m] = rows[i].image
        end
    end
end

MySQL.ready(function()
    pcall(function()
        MySQL.query.await([[
            CREATE TABLE IF NOT EXISTS `zyra_vehicle_previews` (
                `model` varchar(64) NOT NULL,
                `version` int(11) NOT NULL DEFAULT 1,
                `image` MEDIUMTEXT NULL,
                `updated_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                PRIMARY KEY (`model`)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
        ]])
    end)
    pcall(function()
        MySQL.query.await('ALTER TABLE `zyra_vehicle_previews` ADD COLUMN `image` MEDIUMTEXT NULL')
    end)
    loadCacheFromDb()
    local n = 0
    for _ in pairs(PreviewCache) do n = n + 1 end
    print(('[zyra_garage] Previews en DB: %s'):format(n))
end)

--- Índice ligero (solo keys) — por compatibilidad
lib.callback.register('zyra_garages:cb:getVehiclePreviewIndex', function()
    local out = {}
    for k, _ in pairs(PreviewCache) do
        out[k] = true
    end
    return out
end)

--- Devuelve data URIs de los modelos pedidos (al abrir garaje)
lib.callback.register('zyra_garages:cb:getVehiclePreviews', function(_, models)
    local out = {}
    if type(models) ~= 'table' then return out end
    for i = 1, #models do
        local k = normalizeKey(models[i])
        if k and PreviewCache[k] then
            out[k] = PreviewCache[k]
        end
    end
    return out
end)

RegisterNetEvent('zyra_garages:server:saveVehiclePreview', function(model, dataUri)
    local src = source
    local key = normalizeKey(model)
    if not key or not isDataUri(dataUri) or #dataUri < 200 then return end
    -- Límite ~1.5MB data URI
    if #dataUri > 1500000 then return end

    local ply = Player(src)
    if ply and ply.state and ply.state.ogPreviewBusy then return end
    if ply and ply.state then ply.state.ogPreviewBusy = true end

    PreviewCache[key] = dataUri

    local version = os.time()
    pcall(function()
        MySQL.insert.await([[
            INSERT INTO zyra_vehicle_previews (model, version, image)
            VALUES (?, ?, ?)
            ON DUPLICATE KEY UPDATE version = VALUES(version), image = VALUES(image)
        ]], { key, version, dataUri })
    end)

    -- Solo al jugador que capturó (evitar hitch a todos con data URI)
    TriggerClientEvent('zyra_garages:client:vehiclePreviewReady', src, key, dataUri)

    if ply and ply.state then ply.state.ogPreviewBusy = false end
    print(('[zyra_garage] Preview DB guardada: %s (%d bytes)'):format(key, #dataUri))
end)
