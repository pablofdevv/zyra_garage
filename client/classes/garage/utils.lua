local vehicleClasses = {
    [0] = 'automobile',
    [1] = 'automobile',
    [2] = 'automobile',
    [3] = 'automobile',
    [4] = 'automobile',
    [5] = 'automobile',
    [6] = 'automobile',
    [7] = 'automobile',
    [8] = 'bike',
    [9] = 'automobile',
    [10] = 'automobile',
    [11] = 'automobile',
    [12] = 'automobile',
    [13] = 'bike',
    [14] = 'boat',
    [15] = 'heli',
    [16] = 'plane',
    [17] = 'automobile',
    [18] = 'automobile',
    [19] = 'automobile',
    [20] = 'automobile',
    [21] = 'automobile',
    [22] = 'automobile',
}

function cGarage:GetVehicles(data)
    local vehicles = lib.callback.await('zyra_garages:cb:getVehicles', false, data)
    return vehicles or {}
end

cGarage.Utils.canInteract = function(restrictions)
    if not restrictions or type(restrictions) ~= 'table' or not restrictions.enabled then return true end

    local job = Framework.GetPlayerJob()
    local gang = Framework.GetPlayerGang()

    if restrictions.job and restrictions.job[job.name] and job.grade >= (restrictions.job[job.name] or 0) then
        return true
    end
    if restrictions.gang and restrictions.gang[gang.name] and gang.grade >= (restrictions.gang[gang.name] or 0) then
        return true
    end
    
    return false
end

cGarage.Utils.kickOutPeds = function(vehicle)
    for i = -1, 5, 1 do
        local seat = GetPedInVehicleSeat(vehicle, i)
        if seat then
            TaskLeaveVehicle(seat, vehicle, 0)
        end
    end
end

cGarage.Utils.prepareVehicles = function(vehicles, spawner, allowedTypes)
    local formatted = {}
    if not vehicles then return formatted end

    for id, vehicle in pairs(vehicles) do
        local mods = vehicle.mods
        if type(mods) == 'string' then
            local ok, decoded = pcall(json.decode, mods)
            mods = (ok and decoded) or {}
            vehicle.mods = mods
        elseif type(mods) ~= 'table' then
            mods = {}
            vehicle.mods = mods
        end

        -- Spawn name (add-on) antes de sobrescribir model con el display name GTA
        local dbImage = vehicle.image_url or vehicle.image
        local spawnFromDb = vehicle.vehicle or vehicle.spawnName
        -- Ignorar JSON de props ESX u otros valores no-spawn
        if type(spawnFromDb) ~= 'string' or spawnFromDb == '' or tonumber(spawnFromDb)
            or spawnFromDb:find('[{[]', 1) then
            spawnFromDb = nil
        end

        local model = spawner and vehicle or (mods and mods.model) or vehicle.model or 'adder'
        vehicle = spawner and {} or vehicle
        vehicle.id = id

        local spawnKey = NormalizeVehicleImageKey(spawnFromDb)
            or NormalizeVehicleImageKey(type(model) == 'string' and not tonumber(model) and model or nil)
            or NormalizeVehicleImageKey(GetDisplayNameFromVehicleModel(model))

        vehicle.spawnName = spawnKey
        vehicle.model = GetDisplayNameFromVehicleModel(model)

        if allowedTypes and not cGarage.Utils.isTypeAllowed(cGarage.Utils.getVehicleType(vehicle.model), allowedTypes) then
            debugger("Vehicle "..tostring(vehicle.model).." skipped due to type restrictions.")
            goto continue
        end

        vehicle.name = GetLabelText(vehicle.model)
        vehicle.brand = GetLabelText(GetMakeNameFromVehicleModel(model))
        vehicle.hash = type(model) == "number" and model or GetHashKey(model)
        vehicle.class = GetLabelText("VEH_CLASS_"..GetVehicleClassFromName(spawner and model or vehicle.model))
        vehicle.stats = not spawner and {
            fuel = (mods and mods.fuelLevel) or 100,
            damage = 100 - math.floor(((mods and mods.bodyHealth) or 1000) / 10),
        } or nil

        -- Imagen: CDN primero + alternativas (la NUI rota si 404)
        if type(dbImage) == 'string' and dbImage:find('^%./vehicles/') and not Config.VehicleImagePreferLocal then
            local mapped = spawnKey and Config.VehicleImages and Config.VehicleImages[spawnKey]
            if not mapped then
                dbImage = nil
            end
        end

        local key = spawnKey or NormalizeVehicleImageKey(vehicle.model)
        local image, imageAlts = nil, {}

        local cachedPreview = GetCachedVehiclePreview and GetCachedVehiclePreview(key, vehicle.plate, vehicle.model)
        -- data URI pesadas NO van en el open inicial (bajón FPS); se hidratan después
        if cachedPreview and type(cachedPreview) == 'string' and cachedPreview:sub(1, 5) == 'data:' then
            vehicle._hasLocalPreview = true
            image = ('https://docs.fivem.net/vehicles/%s.webp'):format(key or 'adder')
            imageAlts = {
                ('https://gta-images.s3.fr-par.scw.cloud/vehicle/%s.webp'):format(key),
                ('./vehicles/%s.webp'):format(key),
                ('./vehicles/%s.png'):format(key),
            }
        elseif cachedPreview then
            image = cachedPreview
        elseif dbImage and dbImage ~= '' and not (type(dbImage) == 'string' and dbImage:find('^%./vehicles/')) then
            image = dbImage
        elseif key and Config.VehicleImages and Config.VehicleImages[key]
            and type(Config.VehicleImages[key]) == 'string'
            and Config.VehicleImages[key]:sub(1, 5) ~= 'data:'
            and not Config.VehicleImages[key]:find('^%./vehicles/') then
            image = Config.VehicleImages[key]
        elseif key then
            image = ('https://docs.fivem.net/vehicles/%s.webp'):format(key)
            imageAlts = {
                ('https://gta-images.s3.fr-par.scw.cloud/vehicle/%s.webp'):format(key),
                ('./vehicles/%s.webp'):format(key),
                ('./vehicles/%s.png'):format(key),
                ('./vehicles/%s.jpg'):format(key),
            }
        end

        vehicle.image = image
        vehicle.image_url = image
        vehicle.imageAlts = imageAlts

        -- Candidato a preview real (add-ons sin foto en CDN)
        if RegisterVehiclePreviewCandidate and spawnKey and vehicle.hash then
            RegisterVehiclePreviewCandidate(spawnKey, vehicle.hash, vehicle.plate, mods, vehicle.model)
        end

        vehicle.mods = nil
        table.insert(formatted, vehicle)

        ::continue::
    end

    return formatted
end

cGarage.Utils.isTypeAllowed = function(vehType, allowedTypes)
    if not allowedTypes or type(allowedTypes) ~= 'table' or #allowedTypes == 0 then
        return true
    end
    if vehType == 'automobile' or vehType == 'bike' then
        return lib.table.contains(allowedTypes, 'car')
    elseif vehType == 'heli' or vehType == 'plane' then
        return lib.table.contains(allowedTypes, 'air')
    elseif vehType == 'boat' or vehType == 'submarine' then
        return lib.table.contains(allowedTypes, 'boat')
    end
    return true
end

cGarage.Utils.getVehicleType = function(vehName)
    local class = GetVehicleClassFromName(vehName)
    return vehicleClasses[class] or 'car'
end

cGarage.Utils.centerCamera = function()
    SetGameplayCamRelativeHeading(0.0)
    SetGameplayCamRelativePitch(0.0, 1.0)
end