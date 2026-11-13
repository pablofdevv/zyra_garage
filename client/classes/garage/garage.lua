cGarage = {
    Utils = {}
}
cGarage.__index = cGarage
cGarage.Table = {}
cGarage.Loaded = false
local props = {}

local function isTypeAllowed(vehicleType, allowedType)
    if not allowedType or type(allowedType) ~= 'table' or #allowedType == 0 then
        return true
    end
    if vehicleType == 'automobile' or vehicleType == 'bike' then
        return lib.table.contains(allowedType, 'car')
    elseif vehicleType == 'heli' or vehicleType == 'plane' then
        return lib.table.contains(allowedType, 'air')
    elseif vehicleType == 'boat' or vehicleType == 'submarine' then
        return lib.table.contains(allowedType, 'boat')
    end
    return true
end

local function requestInteriorFurniture(id)
    local furniture = lib.callback.await('zyra_garages:cb:server:getFurniture', false, id)

    return furniture
end

function cGarage.new(data)
    if cGarage.Table[data.id] then
        debugger('cGarage.new', 'Garage already exists', data.id)
        return cGarage.Table[data.id]
    end

    -- Helper: convierte tabla {x,y,z,w} o vector a vector4 nativo
    local function toVec4(t)
        if not t then return vector4(0.0, 0.0, 0.0, 0.0) end
        if type(t) == 'vector4' then return t end
        if type(t) == 'vector3' then return vector4(t.x, t.y, t.z, 0.0) end
        if type(t) == 'string' then
            local ok, decoded = pcall(json.decode, t)
            if ok and decoded then t = decoded else return vector4(0.0, 0.0, 0.0, 0.0) end
        end
        if type(t) ~= 'table' then return vector4(0.0, 0.0, 0.0, 0.0) end
        local x = tonumber(t.x) or tonumber(t[1]) or 0.0
        local y = tonumber(t.y) or tonumber(t[2]) or 0.0
        local z = tonumber(t.z) or tonumber(t[3]) or 0.0
        local w = tonumber(t.w) or tonumber(t[4]) or tonumber(t.heading) or 0.0
        return vector4(x, y, z, w)
    end
    local function toVec3(t)
        if not t then return vector3(0.0, 0.0, 0.0) end
        if type(t) == 'vector3' then return t end
        if type(t) == 'vector4' then return vector3(t.x, t.y, t.z) end
        if type(t) == 'string' then
            local ok, decoded = pcall(json.decode, t)
            if ok and decoded then t = decoded else return vector3(0.0, 0.0, 0.0) end
        end
        if type(t) ~= 'table' then return vector3(0.0, 0.0, 0.0) end
        local x = tonumber(t.x) or tonumber(t[1]) or 0.0
        local y = tonumber(t.y) or tonumber(t[2]) or 0.0
        local z = tonumber(t.z) or tonumber(t[3]) or 0.0
        return vector3(x, y, z)
    end

    local self = setmetatable({}, cGarage)

    self.id = data.id
    self.name = data.name or ("cGarage " .. tostring(self.id))
    self.shared = data.shared
    self.label = data.label or "Garage"
    self.capacity = data.capacity or 0
    self.interior = (data.interior and data.interior ~= 'none') and { id = data.interior } or false
    self.restrictions = data.restrictions or false
    self.vehicleTypes = data.vehicleTypes or false
    self.states = data.states or { Config.VehicleStates.STORED }
    self.spawnPoints = data.spawnPoints or false
    self.spawner = data.spawner or {}
    self.stayCharge = data.stayCharge
    self.purchasable = data.purchasable or false
    local priceNum = tonumber(data.price) or 0
    self.price = priceNum > 0 and priceNum or false
    self.owner = (data.owner and data.owner ~= '' and data.owner ~= 'false') and data.owner or false
    self.furniture = {}
    self.location = data.ped?.coords and GetLabelText(GetNameOfZone(data.ped.coords.x, data.ped.coords.y, data.ped.coords.z)) or "Desconocida"
    self.pedData = data.ped
    self.blipData = data.blip

    self.isShell = (self.interior and Config.Interiors[self.interior.id] and Config.Interiors[self.interior.id].type == 'shell') and true or false
    self.shell = nil
    self.shellPoints = nil

    self.createdFurniture = {}

    self.holders = data.holders or {}

    -- Guard: el modelo del NPC siempre debe ser mp_m_freemode_01 por petición del usuario
    if not data.ped or type(data.ped) ~= 'table' then
        data.ped = {}
    end
    data.ped.model = 'mp_m_freemode_01'
    data.ped.coords = data.ped.coords or data.coords or vector4(0.0, 0.0, 0.0, 0.0)

    -- Convertir ped.coords a vector4 nativo
    data.ped.coords = toVec4(data.ped.coords)
    if data.coords then data.coords = toVec4(data.coords) end

    -- Convertir spawnPoints a vectores nativos
    if type(data.spawnPoints) == 'table' then
        for si, sp in ipairs(data.spawnPoints) do
            data.spawnPoints[si] = toVec4(sp)
        end
        self.spawnPoints = data.spawnPoints
    end

    lib.requestModel(data.ped.model)

    self.ped = CreatePed(4, data.ped.model, data.ped.coords.x, data.ped.coords.y, data.ped.coords.z - 1.0, data.ped.coords.w, false, true)
    SetEntityAsMissionEntity(self.ped, true, true)
    SetEntityInvincible(self.ped, true)
    SetBlockingOfNonTemporaryEvents(self.ped, true)
    SetPedCanPlayAmbientAnims(self.ped, false)
    SetPedCanRagdoll(self.ped, false)
    FreezeEntityPosition(self.ped, true)

    local pedV3 = toVec3(data.ped.coords)
    self.point = lib.points.new({
        coords = pedV3,
        distance = 3.5,
        canInteractGarage = false
    })

    self.point.onEnter = function()
        self.canInteractGarage = self:canAccess(true)
    end

    self.point.onExit = function()
        self.canInteractGarage = false
        TextManager:RemoveText('garage_' .. self.id)
    end

    self.point.nearby = function(p)
        local canInteract = self.canInteractGarage or self:canAccess(true)
        if canInteract and not gEntity then
            if not cache.vehicle then
                TextManager:ManageText('garage_' .. self.id, locale('access_garage', self.label), 'E', p.currentDistance, 2.5)
            else
                TextManager:RemoveText('garage_' .. self.id)
            end

            if p.currentDistance <= 2.5 and IsControlJustReleased(0, 38) then
                if self.price and not self.owner then
                    self:openGarageBuy()
                else
                    if self.interior and Config.Interiors[self.interior.id] then
                        local forwardVector = GetEntityForwardVector(self.ped)
                        local interior = Interior:new({
                            id = self.id,
                            name = self.name,
                            shared = self.shared,
                            interior = Config.Interiors[self.interior.id].interior,
                            coords = toVec3(data.ped.coords),
                            isShell = self.isShell,
                            entry = vector4(
                                GetEntityCoords(self.ped).x + forwardVector.x * 1.0,
                                GetEntityCoords(self.ped).y + forwardVector.y * 1.0,
                                GetEntityCoords(self.ped).z,
                                GetEntityHeading(self.ped) + 180.0
                            ),
                            spawnPoints = self.spawnPoints
                        })

                        if self.isShell then
                            local furniture = requestInteriorFurniture(self.id)
                            self.furniture = furniture or {}
                            interior:CreateShell({
                                onEnter = function(entity)
                                    self.shell = entity
                                    self.shellPoints = interior.zone
                                    self:LoadFurniture()
                                    LocalPlayer.state.interiorId = self.id
                                end,
                                onExit = function()
                                    self:DeleteFurniture()
                                    self.shell = nil
                                    self.shellPoints = nil
                                    LocalPlayer.state.interiorId = nil
                                end
                            })
                        else
                            interior:EnterIPL({
                                onEnter = function()
                                    local furniture = lib.callback.await('zyra_garages:cb:server:getFurniture', false, self.id)
                                    self.furniture = furniture or {}
                                    self:LoadFurniture()
                                    LocalPlayer.state.interiorId = self.id
                                end,
                                onExit = function()
                                    self:DeleteFurniture()
                                    LocalPlayer.state.interiorId = nil
                                end
                            })
                        end
                    else
                        self:openGarageMenu()
                    end
                end
                TextManager:RemoveText('garage_' .. self.id)
            end
        else
            TextManager:RemoveText('garage_' .. self.id)
        end
    end

    self:createBlips()

    local dropPoint = nil
    local dropCoords = nil
    -- Priorizar las coordenadas del NPC tal y como solicitó el usuario
    if data.ped and data.ped.coords then
        dropCoords = toVec3(data.ped.coords)
    elseif data.pedCoords then
        dropCoords = toVec3(data.pedCoords)
    elseif data.coords then
        dropCoords = toVec3(data.coords)
    elseif data.dropPoint and (type(data.dropPoint) == 'table' or type(data.dropPoint) == 'vector3' or type(data.dropPoint) == 'vector4') then
        dropCoords = toVec3(data.dropPoint)
    else
        dropCoords = vector3(0.0, 0.0, 0.0)
    end

    -- Radio de interacción cercano al NPC (15 metros por defecto)
    local interactionDist = 15.0
    if type(data.dropPoint) == 'table' and data.dropPoint.interactionDistance and tonumber(data.dropPoint.interactionDistance) then
        interactionDist = math.max(15.0, tonumber(data.dropPoint.interactionDistance))
    end

    if lib.table.contains(self.states, Config.VehicleStates.STORED) then
        self.dropPoint = lib.points.new({
            coords = dropCoords,
            distance = interactionDist + 8.0,
        })

        self.dropPoint.onExit = function()
            dropPoint = false
            TextManager:RemoveText('drop_' .. self.id)
        end

        self.dropPoint.canInteractDrop = function()
            local ped = cache.ped or PlayerPedId()
            local veh = cache.vehicle or GetVehiclePedIsIn(ped, false)
            if not veh or veh == 0 or GetPedInVehicleSeat(veh, -1) ~= ped then return false end
            if not self:canAccess() then return false end
            if not cGarage.Utils.isTypeAllowed(GetVehicleType(veh), self.vehicleTypes) then return false end
            return true
        end

        self.dropPoint.nearby = function(p)
            if self.dropPoint.canInteractDrop() then
                local ped = cache.ped or PlayerPedId()
                local veh = cache.vehicle or GetVehiclePedIsIn(ped, false)

                -- Dibujar marcador visible en el suelo
                DrawMarker(
                    36,
                    dropCoords.x, dropCoords.y, dropCoords.z + 0.3,
                    0.0, 0.0, 0.0,
                    0.0, 0.0, 0.0,
                    1.2, 1.2, 1.2,
                    0, 160, 255, 180,
                    false, true, 2, true, nil, nil, false
                )

                TextManager:ManageText('drop_' .. self.id, self.stayCharge and locale('park_vehicle_stay_charge', self.stayCharge) or locale('park_vehicle'), 'E', p.currentDistance, interactionDist)
                if p.currentDistance <= interactionDist then
                    if IsControlJustReleased(0, 38) then
                        if not veh or veh == 0 or GetPedInVehicleSeat(veh, -1) ~= ped then return end
                        TextManager:RemoveText('drop_' .. self.id)
                        if self.interior and Config.Interiors[self.interior.id] then
                            local forwardVector = GetEntityForwardVector(self.ped)
                            local interior = Interior:new({
                                id = self.id,
                                name = self.name,
                                shared = self.shared,
                                interior = Config.Interiors[self.interior.id].interior,
                                coords = data.ped.coords,
                                isShell = self.isShell,
                                entry = vector4(
                                    GetEntityCoords(self.ped).x + forwardVector.x * 1.0,
                                    GetEntityCoords(self.ped).y + forwardVector.y * 1.0,
                                    GetEntityCoords(self.ped).z,
                                    GetEntityHeading(self.ped) + 180.0
                                ),
                                spawnPoints = self.spawnPoints
                            })

                            if self.isShell then
                                local furniture = requestInteriorFurniture(self.id)
                                self.furniture = furniture or {}
                                interior:CreateShell({
                                    onEnter = function(entity)
                                        self.shell = entity
                                        self.shellPoints = interior.zone
                                        self:LoadFurniture()
                                        LocalPlayer.state.interiorId = self.id
                                    end,
                                    onExit = function()
                                        self:DeleteFurniture()
                                        self.shell = nil
                                        self.shellPoints = nil
                                        LocalPlayer.state.interiorId = nil
                                    end
                                })
                            else
                                interior:EnterIPL({
                                    onEnter = function()
                                        local furniture = lib.callback.await('zyra_garages:cb:server:getFurniture', false, self.id)
                                        self.furniture = furniture or {}
                                        self:LoadFurniture()
                                        LocalPlayer.state.interiorId = self.id
                                    end,
                                    onExit = function()
                                        self:DeleteFurniture()
                                        LocalPlayer.state.interiorId = nil
                                    end
                                })
                            end
                        else
                            self:storeVehicle(veh)
                        end
                    end
                end
            else
                TextManager:RemoveText('drop_' .. self.id)
            end
        end
    end
    cGarage.Table[self.id] = self
    return self
end

function cGarage:createBlips()
    if not self.blipData.enabled then
        return
    end

    if self.blip and DoesBlipExist(self.blip) then
        RemoveBlip(self.blip)
    end

    if self.price and not self.owner then
        self.blip = AddBlipForCoord(self.pedData.coords.x, self.pedData.coords.y, self.pedData.coords.z)
        SetBlipSprite(self.blip, 369)
        SetBlipDisplay(self.blip, 4)
        SetBlipScale(self.blip, 0.8)
        SetBlipColour(self.blip, 4)
        BeginTextCommandSetBlipName("STRING")
        AddTextComponentSubstringPlayerName(locale('garage_for_sale', self.label, self.price))
        EndTextCommandSetBlipName(self.blip)
        SetBlipAsShortRange(self.blip, true)
    elseif self:canAccess() then
        self.blip = AddBlipForCoord(self.pedData.coords.x, self.pedData.coords.y, self.pedData.coords.z)
        SetBlipSprite(self.blip, self.blipData.sprite or 357)
        SetBlipDisplay(self.blip, 4)
        SetBlipScale(self.blip, tonumber(self.blipData.scale) or 0.8)
        SetBlipColour(self.blip, self.blipData.color or 4)
        BeginTextCommandSetBlipName("STRING")
        AddTextComponentSubstringPlayerName(self.label)
        EndTextCommandSetBlipName(self.blip)
        SetBlipAsShortRange(self.blip, true)
    end
end

function cGarage:storeVehicle(vehicle)
    local plate = GetVehicleNumberPlateText(vehicle)
    local mods = lib.getVehicleProperties(vehicle)
    if not mods then mods = {} end
    mods.fuelLevel = Custom.GetFuel and Custom.GetFuel(vehicle) or mods.fuelLevel
    local result, msg = lib.callback.await('zyra_garages:cb:storeVehicle', false, {
        plate = plate,
        garage = self.name,
        id = self.id,
        shared = self.shared,
        vehicleType = GetVehicleType(vehicle),
        mods = mods
    })

    if not result then
        Custom.Notify(msg and msg ~= '' and msg or 'No se pudo guardar el vehículo', 'error')
        return
    end

    SetVehicleDoorsLocked(vehicle, 2)
    cGarage.Utils.kickOutPeds(vehicle)
    Custom.RemoveVehicleKeys(plate)
    Wait(500)
    SetEntityAsMissionEntity(vehicle, true, true)
    DeleteVehicle(vehicle)
    if DoesEntityExist(vehicle) then
        DeleteEntity(vehicle)
    end
    Custom.Notify(msg and msg ~= '' and msg or 'Vehículo guardado correctamente', 'success')
end

function cGarage:delete()
    debugger('cGarage:delete', 'Deleting garage', self.id)
    
    TextManager:RemoveText('garage_' .. self.id)
    TextManager:RemoveText('drop_' .. self.id)
    
    if self.point then
        debugger('cGarage:delete', 'Deleting point', self.point)
        self.point:remove()
    end

    if self.dropPoint then
        debugger('cGarage:delete', 'Deleting dropPoint', self.dropPoint)
        self.dropPoint:remove()
    end

    if self.interiorPoint then
        debugger('cGarage:delete', 'Deleting interiorPoint', self.interiorPoint)
        self.interiorPoint:remove()
    end

    if self.ped then
        debugger('cGarage:delete', 'Deleting ped', self.ped)
        DeleteEntity(self.ped)
    end
    
    if self.blip then
        debugger('cGarage:delete', 'Removing blip', self.blip)
        RemoveBlip(self.blip)
    end

    cGarage.Table[self.id] = nil
end

function cGarage:update(garageData)
    self:delete()
    cGarage.new(garageData)
end

function cGarage:canBuy()
    if not self.price then
        return false
    end

    if self.owner then
        return false
    end

    return true
end

function cGarage:getHolders()
    return self.holders
end

function cGarage:LoadFurniture()
    if not self.furniture or not next(self.furniture) then
        return
    end

    local function createAndSetupEntity(id, data)
        local coords = data.position
        local rotation = data.rotation

        if not IsModelValid(data.model) then
            -- debugger('Model not valid', data.model)
            return {
                id = id,
            }
        end

        lib.requestModel(data.model)

        local newCoords = nil

        if self.isShell then
            newCoords = GetOffsetFromEntityInWorldCoords(self.shell, coords.x, coords.y, coords.z)
        else
            newCoords = vector3(coords.x, coords.y, coords.z)
        end

        local min, max = GetModelDimensions(data.model)
        local entity = CreateObject(data.model, newCoords.x, newCoords.y, newCoords.z, false, true, false)
        SetEntityRotation(entity, rotation.x, rotation.y, rotation.z, 2, true)
        SetEntityCoords(entity, newCoords.x, newCoords.y, newCoords.z)
        SetEntityLodDist(entity, Config.RenderDistance)
        SetModelAsNoLongerNeeded(data.model)

        Entity(entity).state.entityID = id
        Entity(entity).state.min = vector3(0.0, 0.0, -min.z)

        props[#props + 1] = entity

        FreezeEntityPosition(entity, true)

        CreateThread(function()
            for alpha = 55, 255, 50 do
                SetEntityAlpha(entity, alpha, false)
                Wait(0)
            end
        end)

        return {
            entity = entity,
            id = id,
            model = data.model,
            position = coords,
            rotation = rotation,
            type = data.type,
        }
    end

    for id, data in pairs(self.furniture) do
        self.createdFurniture[id] = createAndSetupEntity(id, data)

        local furniture = self.createdFurniture[id]

        if furniture and furniture.entity then
            props[#props + 1] = furniture.entity
        end
    end
end

function cGarage:canAccess(buy)
    if not self.owner or self.owner == '' or self.owner == 'false' or self.type == 'public' or (self.price and self.price == 0) then
        return cGarage.Utils.canInteract(self.restrictions)
    end

    if self.price and self.price > 0 and (not self.owner or self.owner == '' or self.owner == 'false') and buy then
        return true
    end

    local identifier = Framework.GetPlayerIdentifier()
    
    if self.owner and self.owner ~= '' and self.owner ~= 'false' then
        return (self.owner == identifier or (self.holders and self.holders[identifier]))
    end
    
    return true
end

function cGarage:DeleteFurniture()

    local furniture = self.createdFurniture

    if not next(furniture) then
        return
    end

    for _, data in pairs(furniture) do
        if data.entity and DoesEntityExist(data.entity) then
            DeleteEntity(data.entity)
        end
    end

    table.wipe(self.createdFurniture)
end

function cGarage:UpdateObject(id, data)
    _entity = nil

    local function handleObject(furniture, id, data)
        local object = furniture[id]
        if not object then
            local coords = data.position
            local rotation = data.rotation
            
            lib.requestModel(data.model)

            local newCoords = nil

            if self.isShell then
                newCoords = GetOffsetFromEntityInWorldCoords(self.shell, coords.x, coords.y, coords.z)
            else
                newCoords = vector3(coords.x, coords.y, coords.z)
            end

            local min, max = GetModelDimensions(data.model)
            local entity = CreateObject(data.model, newCoords.x, newCoords.y, newCoords.z, false, true, false)

            SetEntityRotation(entity, rotation.x, rotation.y, rotation.z, 2, true)
            SetEntityCoords(entity, newCoords.x, newCoords.y, newCoords.z)
            SetEntityLodDist(entity, Config.RenderDistance)
            SetEntityAsMissionEntity(entity, true, true)
            SetModelAsNoLongerNeeded(data.model)

            Entity(entity).state.entityID = id
            Entity(entity).state.min = vector3(0.0, 0.0, -min.z)

            CreateThread(function()
                for alpha = 55, 255, 50 do
                    SetEntityAlpha(entity, alpha, false)
                    Wait(0)
                end
            end)

            furniture[id] = {
                entity = entity,
                id = id,
                model = data.model,
                position = coords,
                rotation = rotation,
                type = data.type,
            }

            props[#props + 1] = entity
        else
            if not data then
                DeleteEntity(object.entity)
                furniture[id] = nil
            else
                local coords = data.position
                local rotation = data.rotation

                local newCoords = vector3(coords.x, coords.y, coords.z)

                if self.isShell then
                    newCoords = GetOffsetFromEntityInWorldCoords(self.shell, coords.x, coords.y, coords.z)
                else
                    newCoords = vector3(coords.x, coords.y, coords.z)
                end

                SetEntityCoords(object.entity, newCoords.x, newCoords.y, newCoords.z)
                SetEntityRotation(object.entity, rotation.x, rotation.y, rotation.z, 2, true)

                furniture[id] = {
                    entity = object.entity,
                    id = id,
                    model = data.model,
                    position = newCoords,
                    rotation = rotation,
                    type = data.type,
                }
            end
        end
    end

    handleObject(self.createdFurniture, id, data)
end

function cGarage.Get(id)
    return cGarage.Table[id]
end

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        -- Limpiar el TextManager
        TextManager.activePoints = {}
        Custom.HideText()
        
        for _, garage in pairs(cGarage.Table) do
            if garage.ped then
                DeleteEntity(garage.ped)
            end
        end

        if props then
            for _, prop in pairs(props) do
                DeleteEntity(prop)
            end
        end
    end
end)

Citizen.CreateThread(function()
    if Framework.isPlayerLoaded() then
        Wait(1000)
        TriggerEvent('zyra_garages:client:onPlayerLoad')
    end
end)

RegisterNetEvent('zyra_garages:client:onPlayerLoad', function()
    if cGarage.Loaded then return end
    cGarage.Loaded = true
    local garages = lib.callback.await('zyra_garages:server:getGarages', false)
    for name, data in pairs(garages) do
        cGarage.new(data)
    end
end)

RegisterNetEvent('zyra_garages:client:onPlayerUnload', function()
    -- Limpiar el TextManager
    cGarage.Loaded = false
    TextManager.activePoints = {}
    Custom.HideText()
    
    for _, garage in pairs(cGarage.Table) do
        garage:delete()
    end
    cGarage.Table = {}
end)

RegisterNetEvent('zyra_garages:client:onJobUpdate', function(job)
    for _, garage in pairs(cGarage.Table) do
        garage:createBlips()
    end
end)

lib.addKeybind({
    name = 'toggleManagement',
    description = 'Toggle garage management',
    defaultMapper = 'KEYBOARD',
    defaultKey = Config.Keybinds.keysManagement or 'J',
    onPressed = function(self)
        if not LocalPlayer.state.interiorId then return end
        local garage = cGarage.Get(LocalPlayer.state.interiorId)

        if not garage or garage.owner ~= Framework.GetPlayerIdentifier() then return end

        SendNUIMessage({
            action = 'toggleManagement',
            keys = garage:getHolders()
        })
    end
})


--- NUEVO CODIGO ---
function cGarage:openGarageMenu()
    local vehicles = lib.callback.await('zyra_garages:cb:getVehicles', false, {
        garage = not Config.IgnoreGarageId and self.name or nil,
        states = self.states,
        select = { 'garage', 'mods', 'plate', 'label' },
        citizen = not self.shared and Framework.GetPlayerIdentifier() or false,
    })

    vehicles = cGarage.Utils.prepareVehicles(vehicles, false, self.vehicleTypes)

    if not vehicles or #vehicles == 0 and not self.spawner?.enabled then
        Custom.Notify(locale('no_vehicles_in_garage'), 'error')
        return
    end

    SetGarageMenuOpen(true)
    GarageUiFocused = true
    SetNuiFocus(true, true)
    ActiveGarageContext = {
        id = self.id,
        name = self.name,
        spawnPoints = self.spawnPoints,
    }

    -- Abrir YA (sin bloquear con data URI pesadas) → sin bajón de FPS
    SendNUIMessage({
        action = 'openGarage',
        data = {
            vehicles = vehicles,
            garage = {
                id = self.id,
                label = self.label,
                spawner = self.spawner?.enabled and {
                    enabled = self.spawner.enabled,
                    models = cGarage.Utils.prepareVehicles(self.spawner.models, true, self.vehicleTypes)
                } or nil
            }
        }
    })

    -- Hidratar previews en segundo plano, una a una
    CreateThread(function()
        Wait(150)
        if FetchSharedPreviewsForVehicles then
            FetchSharedPreviewsForVehicles(vehicles)
        end
        Wait(50)
        if PushCachedVehiclePreviews then
            PushCachedVehiclePreviews(vehicles)
        end
    end)
end

function cGarage:openGarageBuy()
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'openBuyGarageModal',
        data = {
            garage = {
                id = self.id,
                name = self.label,
                price = self.price,
                location = self.location,
                capacity = self.capacity,
                type = type(self.vehicleTypes) == "table" and self.vehicleTypes[1] or 'automobile', -- Gonna select the first type because I don't know why we can have multiple types in a single garage :(
            }
        }
    })
end

function cGarage.openExternalGarage(id, coords, business)
    if cache.vehicle then
        cGarage.storeExternalVehicle(id, cache.vehicle, business)
    else
        local vehicles = lib.callback.await('zyra_garages:cb:getVehicles', false, {
            garage = id,
            states = { Config.VehicleStates.STORED },
            select = { 'garage', 'mods', 'plate', 'label' },
            citizen = business and id or false,
        })

        vehicles = cGarage.Utils.prepareVehicles(vehicles)

        if not vehicles or #vehicles == 0 then
            Custom.Notify(locale('no_vehicles_in_garage'), 'error')
            return
        end

        SetGarageMenuOpen(true)
        GarageUiFocused = true
        SetNuiFocus(true, true)
        ActiveGarageContext = {
            id = id,
            name = id,
            spawnPoints = { coords },
        }
        SendNUIMessage({
            action = 'openGarage',
            data = {
                vehicles = vehicles,
                garage = {
                    id = id,
                    label = locale('external_garage'),
                    external = coords
                }
            }
        })

        CreateThread(function()
            Wait(150)
            if FetchSharedPreviewsForVehicles then
                FetchSharedPreviewsForVehicles(vehicles)
            end
            Wait(50)
            if PushCachedVehiclePreviews then
                PushCachedVehiclePreviews(vehicles)
            end
        end)
    end
end

function cGarage.storeExternalVehicle(garageId, vehicle, business)
    local plate = GetVehicleNumberPlateText(vehicle)
    local mods = lib.getVehicleProperties(vehicle)
    mods.fuelLevel = Custom.GetFuel and Custom.GetFuel(vehicle) or mods.fuelLevel
    local result, msg = lib.callback.await('zyra_garages:cb:storeVehicleExternal', false, {
        plate = plate,
        garage = garageId,
        id = garageId,
        mods = mods,
        business = business and garageId or false
    })

    if not result then Custom.Notify(msg, 'error') return end

    SetVehicleDoorsLocked(vehicle, 2)
    cGarage.Utils.kickOutPeds(vehicle)
    Custom.RemoveVehicleKeys(plate)
    Wait(2000)
    DeleteEntity(vehicle)
    Custom.Notify(msg, 'success')
end

function cGarage.openExternalInteriorGarage(id, entryCoords, interiorId, business, spawnPoints, shared, vehicleTypes)
    if not Config.Interiors[interiorId] then
        Custom.Notify(locale('interior_not_found'), 'error')
        return
    end
    
    TriggerServerEvent('zyra_garages:sv:registerTemporaryGarage', {
        id = id,
        name = id,
        label = 'External Garage',
        capacity = Config.Interiors[interiorId] and #Config.Interiors[interiorId].interior.spawns or 10,
        interior = interiorId,
        shared = shared or false,
        vehicleTypes = vehicleTypes or {'car'},
        states = {Config.VehicleStates.STORED},
        spawnPoints = spawnPoints or {},
        owner = business or nil
    })
    
    Wait(100)
    
    local interior = Interior:new({
        id = id,
        name = id,
        shared = shared or false,
        interior = Config.Interiors[interiorId].interior,
        coords = entryCoords,
        isShell = false,
        entry = entryCoords,
        spawnPoints = spawnPoints or {}
    })
    
    if #interior.spawnPoints == 0 then
        table.insert(interior.spawnPoints, interior.entry)
    end

    local tempGarage = {
        id = id,
        furniture = {},
        isShell = false,
        createdFurniture = {},
        LoadFurniture = cGarage.LoadFurniture,
        DeleteFurniture = cGarage.DeleteFurniture,
        UpdateObject = cGarage.UpdateObject
    }

    interior:EnterIPL({
        onEnter = function()
            local furniture = lib.callback.await('zyra_garages:cb:server:getFurniture', false, id)
            tempGarage.furniture = furniture or {}
            tempGarage:LoadFurniture()
            LocalPlayer.state.interiorId = id
        end,
        onExit = function()
            tempGarage:DeleteFurniture()
            LocalPlayer.state.interiorId = nil
        end
    })
end

exports('openExternalGarage', cGarage.openExternalGarage)
exports('openExternalInteriorGarage', cGarage.openExternalInteriorGarage)

RegisterCommand('guardarcoche', function()
    local ped = cache.ped or PlayerPedId()
    local veh = cache.vehicle or GetVehiclePedIsIn(ped, false)
    if not veh or veh == 0 or GetPedInVehicleSeat(veh, -1) ~= ped then
        Custom.Notify('Debes estar en el asiento del conductor de un vehículo', 'error')
        return
    end

    local pcoords = GetEntityCoords(veh)
    local closestGarage, closestDist = nil, 999.0

    for _, gar in pairs(cGarage.Table) do
        local targetCoords = (gar.dropPoint and gar.dropPoint.coords) or (gar.ped and GetEntityCoords(gar.ped))
        if targetCoords then
            local dist = #(pcoords - targetCoords)
            if dist < closestDist then
                closestDist = dist
                closestGarage = gar
            end
        end
    end

    if closestGarage and closestDist <= 25.0 then
        closestGarage:storeVehicle(veh)
    else
        Custom.Notify('No estás cerca de ningún garaje (radio máximo 25m del NPC)', 'error')
    end
end, false)

RegisterCommand('park', function()
    ExecuteCommand('guardarcoche')
end, false)