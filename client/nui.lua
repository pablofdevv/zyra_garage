ActiveGarageContext = ActiveGarageContext or nil
GarageUiFocused = false

local function releaseGarageFocus()
    GarageUiFocused = false
    if SetGarageMenuOpen then SetGarageMenuOpen(false) end
    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)
    SetCursorLocation(0.5, 0.5)
    SendNUIMessage({ action = 'garageCaptureMode', enabled = false })
    SendNUIMessage({ action = 'forceReleaseCursor' })
end

local function releaseGarageFocusSoon()
    releaseGarageFocus()
    CreateThread(function()
        for _ = 1, 8 do
            Wait(50)
            releaseGarageFocus()
        end
    end)
end

--- Failsafe: si el menú murió en NUI pero el focus quedó, ESC / Backspace lo suelta
CreateThread(function()
    while true do
        local sleep = 400
        if GarageUiFocused or IsNuiFocused() then
            sleep = 0
            if IsControlJustPressed(0, 322) or IsControlJustPressed(0, 177) or IsDisabledControlJustPressed(0, 322) then
                -- ESC / Back
                if GarageUiFocused or (ActiveGarageContext ~= nil) then
                    releaseGarageFocusSoon()
                    ActiveGarageContext = nil
                    if AbortVehiclePreviewCapture then pcall(AbortVehiclePreviewCapture) end
                    SendNUIMessage({ action = 'forceReleaseCursor' })
                end
            end
        end
        Wait(sleep)
    end
end)

RegisterCommand('fixcursor', function()
    releaseGarageFocusSoon()
    ActiveGarageContext = nil
end, false)

local function resolveSpawnPoint(garageId, serverSpawn)
    if serverSpawn and serverSpawn.x then
        return {
            x = serverSpawn.x + 0.0,
            y = serverSpawn.y + 0.0,
            z = serverSpawn.z + 0.0,
            w = serverSpawn.w or 0.0,
        }
    end

    local ctx = ActiveGarageContext
    local points = ctx and ctx.spawnPoints
    if (not points or type(points) ~= 'table') and garageId and cGarage and cGarage.Table then
        local g = cGarage.Table[garageId]
        if not g then
            for _, garage in pairs(cGarage.Table) do
                if garage.id == garageId or garage.name == garageId or tostring(garage.id) == tostring(garageId) then
                    g = garage
                    break
                end
            end
        end
        points = g and g.spawnPoints
    end

    if type(points) == 'table' then
        local sp = points[1] or points
        if sp and (sp.x or sp[1]) then
            return {
                x = (sp.x or sp[1]) + 0.0,
                y = (sp.y or sp[2]) + 0.0,
                z = (sp.z or sp[3]) + 0.0,
                w = sp.w or sp[4] or sp.heading or 0.0,
            }
        end
    end

    local ped = cache.ped or PlayerPedId()
    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)
    local forward = GetEntityForwardVector(ped)
    return {
        x = coords.x + forward.x * 3.0,
        y = coords.y + forward.y * 3.0,
        z = coords.z,
        w = heading,
    }
end

RegisterNUICallback('closeGarage', function(_, cb)
    releaseGarageFocusSoon()
    if cb then cb(1) end

    if AbortVehiclePreviewCapture then
        pcall(AbortVehiclePreviewCapture)
    end
    releaseGarageFocusSoon()
    ActiveGarageContext = nil

    local res = GetCurrentResourceName()
    if exports[res] and exports[res].IsOpenedFromHub and exports[res]:IsOpenedFromHub() then
        exports[res]:ResetHubFlag()
        if GetResourceState('zyra_hub') == 'started' then
            exports['zyra_hub']:ReturnToHub('Zyra Garage')
        end
    end
end)

RegisterNUICallback('takeOutVehicle', function(data, cb)
    releaseGarageFocusSoon()
    if cb then cb(1) end

    data = data or {}
    -- Por si el NUI manda el vehículo entero en vez de {plate,garage}
    if not data.plate and data[1] and type(data[1]) == 'table' then
        data = {
            plate = data[1].plate,
            garage = data.garage or (ActiveGarageContext and ActiveGarageContext.id),
            spawner = data[2] or data[1].isSpawner,
            external = data.external,
            spawnName = data[1].spawnName,
            model = data[1].model or data[1].hash,
            vehicle = data[1].vehicle,
        }
    elseif data.plate == nil and (data.spawnName or data.hash or data.model) then
        -- payload = vehículo completo
        data = {
            plate = data.plate,
            garage = (ActiveGarageContext and ActiveGarageContext.id) or data.garage,
            spawner = data.isSpawner or data.spawner,
            external = data.external,
            spawnName = data.spawnName,
            model = data.model or data.hash,
            vehicle = data.vehicle,
        }
    end

    local plate = data.plate and tostring(data.plate):gsub('^%s+', ''):gsub('%s+$', '') or nil
    if plate then
        plate = plate:gsub('%s+', '') -- quitar espacios internos de placa NUI
    end

    local function normalizeModel(model)
        if model == nil or model == false or model == true then return nil end
        if type(model) == 'string' then
            local asNum = tonumber(model)
            if asNum then return asNum end
            return joaat(model)
        end
        if type(model) == 'number' then return model end
        return nil
    end

    local function spawnOwnedVehicle(spawn, mods, plateText, garageId, isSpawner, spawnNameHint)
        local model = nil
        if isSpawner and isSpawner ~= true and isSpawner ~= false then
            model = normalizeModel(isSpawner)
        end
        if not model then
            model = normalizeModel(mods and mods.model)
                or normalizeModel(spawnNameHint)
                or normalizeModel(data.spawnName)
                or normalizeModel(data.model)
                or normalizeModel(data.vehicle)
        end
        if not model or ((not IsModelInCdimage(model)) and (not IsModelValid(model))) then
            print(('[zyra_garage] takeOut invalid model plate=%s mods.model=%s hint=%s'):format(
                tostring(plateText), tostring(mods and mods.model), tostring(spawnNameHint)))
            Custom.Notify(locale('invalid_model') or 'Modelo inválido', 'error')
            releaseGarageFocusSoon()
            return false
        end

        spawn = resolveSpawnPoint(garageId, spawn)
        if not spawn or not spawn.x then
            Custom.Notify('No hay punto de spawn en este garaje', 'error')
            releaseGarageFocusSoon()
            return false
        end

        DoScreenFadeOut(400)
        local fadeTimeout = GetGameTimer() + 2000
        while not IsScreenFadedOut() and GetGameTimer() < fadeTimeout do Wait(10) end

        lib.requestModel(model, 5000)
        local veh = CreateVehicle(model, spawn.x + 0.0, spawn.y + 0.0, spawn.z + 0.0, spawn.w or 0.0, true, false)

        local waitUntil = GetGameTimer() + 3000
        while (not veh or veh == 0 or not DoesEntityExist(veh)) and GetGameTimer() < waitUntil do
            Wait(50)
        end

        if not veh or veh == 0 or not DoesEntityExist(veh) then
            SetModelAsNoLongerNeeded(model)
            DoScreenFadeIn(400)
            Custom.Notify('No se pudo crear el vehículo', 'error')
            return false
        end

        SetEntityAsMissionEntity(veh, true, true)
        SetVehicleHasBeenOwnedByPlayer(veh, true)
        SetVehicleOnGroundProperly(veh)
        SetVehicleDoorsLocked(veh, 1)

        local usePlate = plateText or GetVehicleNumberPlateText(veh)
        if not isSpawner and mods then
            pcall(function() lib.setVehicleProperties(veh, mods) end)
            if Custom.SetFuel and mods.fuelLevel then
                pcall(function() Custom.SetFuel(veh, mods.fuelLevel) end)
            end
        end

        if isSpawner and garageId then
            pcall(function() Entity(veh).state:set('spawner', garageId, true) end)
        end

        local netId = 0
        local netWait = GetGameTimer() + 2000
        while GetGameTimer() < netWait do
            if NetworkGetEntityIsNetworked(veh) then
                netId = NetworkGetNetworkIdFromEntity(veh)
                if netId and netId ~= 0 then break end
            else
                NetworkRegisterEntityAsNetworked(veh)
            end
            Wait(50)
        end

        pcall(function()
            if netId and netId ~= 0 then
                Internal.GiveVehicleKeys(netId, usePlate)
            else
                Internal.GiveVehicleKeys(veh, usePlate)
            end
        end)
        pcall(function()
            TriggerEvent('vehiclekeys:client:SetOwner', GetVehicleNumberPlateText(veh))
        end)
        pcall(function()
            Custom.GiveVehicleKeys(veh, usePlate)
        end)

        TaskWarpPedIntoVehicle(cache.ped or PlayerPedId(), veh, -1)

        SetVehicleEngineOn(veh, true, true, false)
        SetVehicleUndriveable(veh, false)
        SetVehicleNeedsToBeHotwired(veh, false)
        if GetVehiclePetrolTankHealth then
            local tank = GetVehiclePetrolTankHealth(veh)
            if tank and tank < 100.0 then
                SetVehiclePetrolTankHealth(veh, 1000.0)
            end
        end

        SetModelAsNoLongerNeeded(model)
        DoScreenFadeIn(450)
        releaseGarageFocusSoon()
        -- No captura live al sacar: congela el coche y deja el cursor pillado
        return true
    end

    CreateThread(function()
        if not data.external then
            local result, msg = lib.callback.await('zyra_garages:cb:takeOutVehicle', false, {
                plate = plate,
                spawner = data.spawner,
                garage = data.garage,
                spawnName = data.spawnName,
                model = data.model,
                hash = data.hash,
                vehicle = data.vehicle,
            })

            if not result then
                Custom.Notify(msg or 'No se pudo sacar el vehículo', 'error')
                releaseGarageFocusSoon()
                return
            end

            spawnOwnedVehicle(
                result.spawn,
                result.vehicle and result.vehicle.mods,
                result.plate or plate,
                data.garage,
                data.spawner,
                result.spawnName or data.spawnName or data.model or data.hash or data.vehicle
            )
        else
            local result, msg = lib.callback.await('zyra_garages:cb:takeOutExternal', false, {
                plate = plate,
                garage = data.garage
            })

            if not result then
                Custom.Notify(msg or 'No se pudo sacar el vehículo', 'error')
                releaseGarageFocusSoon()
                return
            end

            spawnOwnedVehicle(
                data.external,
                result.vehicle and result.vehicle.mods,
                plate,
                data.garage,
                nil,
                data.spawnName or data.model or data.vehicle
            )
        end
        releaseGarageFocusSoon()
        ActiveGarageContext = nil
    end)
end)

RegisterNUICallback('renameVehicle', function(data, cb)
    lib.callback.await('zyra_garages:cb:renameVehicle', function(success)
        cb(success)
    end, data.plate, data.newLabel)
end)


RegisterNUICallback('getLocales', function(data, cb)
    if EnsureLocales then
        EnsureLocales()
    end
    local tries = 0
    while (not getLocale('nui')) and tries < 40 do
        Wait(50)
        if EnsureLocales then EnsureLocales() end
        tries = tries + 1
    end
    cb(getLocale('nui') or {})
end)

RegisterNUICallback('useRaycast', function(data, cb)
    SetNuiFocus(false, false)
    local model = data.model or data.type == 'vehicle' and 'sultan' or 'player_one'
    local coords = entityPositioning(data.type, model)
    
    SetNuiFocus(true, true)
    if coords then
        local coordsTable = {
            x = math.floor(coords.x * 100) / 100,
            y = math.floor(coords.y * 100) / 100,
            z = math.floor(coords.z * 100) / 100,
            w = math.floor(coords.w * 100) / 100
        }
        cb(coordsTable)
    else
        cb(nil)
    end
end)

RegisterNUICallback('updateGarage', function(data,cb)
    -- Si no hay ID válido, es un garaje nuevo (redirigir a addGarage)
    if not data.id or type(data.id) ~= 'string' or data.id == '' then
        local response = lib.callback.await('zyra_garages:cb:addGarage', false, data)
        cb(response)
    else
        local response = lib.callback.await('zyra_garages:cb:editGarage', false, data)
        cb(response)
    end
end)

RegisterNUICallback('deleteGarage', function(data, cb)
    local response = lib.callback.await('zyra_garages:cb:deleteGarage', false, data)
    cb(response)
end)

RegisterNUICallback('showVehicleInfo', function(data, cb)
    SetNuiFocus(false, false)
    DoScreenFadeOut(300)
    local fadeTimeout = GetGameTimer() + 800
    while not IsScreenFadedOut() and GetGameTimer() < fadeTimeout do
        Wait(10)
    end
    local gar = data.garage and cGarage.Get(data.garage)
    local spawn = (gar and gar.spawnPoints and gar.spawnPoints[1]) or nil
    if not spawn then
        local ped = cache.ped or PlayerPedId()
        local fv = GetEntityForwardVector(ped)
        local pcoords = GetEntityCoords(ped)
        spawn = vector4(pcoords.x + fv.x * 3.0, pcoords.y + fv.y * 3.0, pcoords.z, GetEntityHeading(ped) + 180.0)
    end
    local success = inspectCar(data.plate, spawn)
    if not success then
        pcall(function()
            exports[GetCurrentResourceName()]:stopDragCam()
        end)
        SendNUIMessage({ action = 'hideHelp' })
        SendNUIMessage({ action = 'showInterface' })
        SetNuiFocus(true, true)
        DoScreenFadeIn(350)
    else
        DoScreenFadeIn(350)
    end
    cb(true)
end)

RegisterNUICallback('exitVehicleView', function(data, cb)
    local response = lib.callback.await('zyra_garages:cb:exitVehicleView', false, data.netId, data.bucket)
    cb(response)
end)

RegisterNUICallback('addGarage', function(data, cb)
    local response = lib.callback.await('zyra_garages:cb:addGarage', false, data)
    cb(response)
end)

RegisterNUICallback('editVehicle', function(data, cb)
    local response = lib.callback.await('zyra_garages:cb:editVehicle', false, data)
    cb(response)
end)

RegisterNUICallback('searchVehicle', function(plate, cb)
    local response = lib.callback.await('zyra_garages:cb:searchVehicle', false, plate, false, true)
    if response then
        response.mods = json.decode(response.mods)
        response.model = GetDisplayNameFromVehicleModel(response.mods.model)
        response.mods = nil
        cb(response)
    else
        cb(nil)
    end
end)

RegisterNUICallback('getGarageVehicles', function(data, cb)
    local response = lib.callback.await('zyra_garages:cb:searchVehicle', false, false, data.name, false)

    for _, vehicle in pairs(response) do
        vehicle.mods = json.decode(vehicle.mods)
        vehicle.model = GetDisplayNameFromVehicleModel(vehicle.mods.model)
        vehicle.mods = nil
    end
    
    cb(response)
end)



RegisterNUICallback('confirmGaragePurchase', function(data)
    SetNuiFocus(false, false)
    local canBuy = lib.callback.await('zyra_garages:cb:buyGarage', false, data.garage)
    if not canBuy then
        Custom.Notify(locale('garages_cant_buy'), 'error', 5000)
        return
    end
    Custom.Notify(locale('garages_success_buy'), 'success', 5000)
end)

RegisterNUICallback('SetNuiFocus', function(focus, cb)
    if cb then cb(true) end
    if focus then
        SetNuiFocus(true, true)
    else
        SetNuiFocus(false, false)
        SetNuiFocusKeepInput(false)
        SendNUIMessage({ action = 'garageCaptureMode', enabled = false })
    end
end)

RegisterNUICallback('addHolder', function(data, cb)
    local response = lib.callback.await('zyra_garages:cb:addHolder', false, {
        id = LocalPlayer.state.interiorId,
        identifier = data
    })
    if response then
        Custom.Notify(locale('garages_success_add_holder'), 'success', 5000)
        cb(response)
    else
        Custom.Notify(locale('garages_cant_add_holder'), 'error', 5000)
        cb(false)
    end
end)

RegisterNUICallback('removeHolder', function(data, cb)
    local response = lib.callback.await('zyra_garages:cb:removeHolder', false, {
        id = LocalPlayer.state.interiorId,
        identifier = data
    })
    if response then
        Custom.Notify(locale('garages_success_remove_holder'), 'success', 5000)
        cb(response)
    else
        Custom.Notify(locale('garages_cant_remove_holder'), 'error', 5000)
        cb(false)
    end
end)

RegisterNUICallback('setIgnoreGarageId', function(data, cb)
    TriggerServerEvent('zyra_garages:setIgnoreGarageId', data.ignore)
end)

local function openManagementMenu(delayFocus)
    local response = lib.callback.await('zyra_garages:cb:hasAdminPerms', false)
    if not response.hasPerms then return false end

    local garages = lib.callback.await('zyra_garages:cb:getGarages', false)
    local newGarages = {}

    for _, garage in ipairs(garages) do
        if not garage.temporary then
            if garage.ped and garage.ped.coords then
                local c = garage.ped.coords
                garage.location = GetLabelText(GetNameOfZone(c.x, c.y, c.z))
            else
                garage.location = 'Unknown'
            end
            table.insert(newGarages, garage)
        end
    end

    -- Serializar Config.Interiors completamente (incluyendo sub-tablas de interior)
    local safeInteriors = {}
    for k, v in pairs(Config.Interiors) do
        local safeInner = nil
        if v.interior then
            local inn = v.interior
            safeInner = {
                exit = inn.exit and { x = inn.exit.x, y = inn.exit.y, z = inn.exit.z, w = inn.exit.w } or nil,
                spawns = {},
                type = inn.type or v.type
            }
            if inn.spawns then
                for _, sp in ipairs(inn.spawns) do
                    table.insert(safeInner.spawns, { x = sp.x, y = sp.y, z = sp.z, w = sp.w })
                end
            end
        end
        safeInteriors[k] = { name = v.name, type = v.type, id = k, interior = safeInner }
    end

    SendNUIMessage({
        action = 'openAdminGarages',
        data = {
            garages = newGarages,
            interiors = safeInteriors,
            ignoreGarageId = response.ignoreGarageId,
        }
    })
    
    -- Solo activar focus si no se especifica delayFocus
    if not delayFocus then
        SetNuiFocus(true, true)
    end
    
    return true
end

RegisterCommand(Config.OpenAdministrationMenu, function(source, args, rawCommand)
    openManagementMenu()
end)

-- Variable para rastrear si fue abierto desde el hub
local openedFromHub = false

-- Exports auxiliares para el flag
exports('IsOpenedFromHub', function() return openedFromHub end)
exports('ResetHubFlag', function() openedFromHub = false end)

-- Export para el hub de Zyra
exports('openManagement', function()
    -- Marcar que fue abierto desde el hub
    openedFromHub = true
    
    CreateThread(function()
        -- Abrir el panel pero SIN activar el focus todavía
        local success = openManagementMenu(true)  -- true = delayFocus
        
        if success then
            -- Esperar 2.8 segundos
            Wait(2800)
            -- AHORA activar el focus
            SetNuiFocus(true, true)
        else
            openedFromHub = false
        end
    end)
end)