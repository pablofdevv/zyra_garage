--[[
  Previews add-on:
  - Cámara 3/4 FRONTAL (capó)
  - Velo opaco (sin chroma verde a la vista)
  - Se guarda en servidor → todos los jugadores la usan
  - No rompe el menú del garaje al cerrar
]]

local PreviewByKey = {}
local Capturing = false
local CaptureCam = nil
local CaptureVeh = nil
local DrawingStudio = false
local AbortRequested = false
local GarageMenuOpen = false
local SharedPreviewIndex = {}

local KVP_PREFIX = 'ogprev_v5_'
local STUDIO = { r = 12, g = 14, b = 20 }

local setCaptureVeil

local function restoreUiAfterCapture()
    if setCaptureVeil then setCaptureVeil(false) end
    -- Nunca forzar focus ON (deja el cursor pillado al cerrar el menú)
    if not GarageMenuOpen then
        SetNuiFocus(false, false)
        SetNuiFocusKeepInput(false)
    end
end

function SetGarageMenuOpen(isOpen)
    GarageMenuOpen = isOpen == true
end

local function forceCloseNui()
    GarageMenuOpen = false
    if setCaptureVeil then setCaptureVeil(false) end
    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)
end

local function screenshotResourceReady()
    return GetResourceState('screencapture') == 'started'
        or GetResourceState('screenshot-basic') == 'started'
end

local function requestScreenshot(opts, cb)
    if GetResourceState('screencapture') == 'started' then
        return exports['screencapture']:requestScreenshot(opts, cb)
    end
    return exports['screenshot-basic']:requestScreenshot(opts, cb)
end

local function kvpKey(spawnKey)
    return KVP_PREFIX .. tostring(spawnKey)
end

local function getCached(spawnKey)
    if not spawnKey then return nil end
    local data = GetResourceKvpString(kvpKey(spawnKey))
    if type(data) == 'string' and #data > 200 then
        return data
    end
    return nil
end

function GetCachedVehiclePreview(spawnKey, plate, displayName)
    local k1 = NormalizeVehicleImageKey(spawnKey)
    local k2 = NormalizeVehicleImageKey(displayName)

    -- 1) KVP local (data URI) — siempre prioritario y fiable
    local localCached = getCached(k1) or getCached(k2)
        or (plate and getCached('plate_' .. tostring(plate):lower():gsub('%s+', '')))
    if localCached then return localCached end

    -- 2) Compartido desde servidor (también data URI)
    if k1 and SharedPreviewIndex[k1] and SharedPreviewIndex[k1]:sub(1, 5) == 'data:' then
        return SharedPreviewIndex[k1]
    end
    if k2 and SharedPreviewIndex[k2] and SharedPreviewIndex[k2]:sub(1, 5) == 'data:' then
        return SharedPreviewIndex[k2]
    end

    return nil
end

local function setCached(spawnKey, data)
    if not spawnKey or type(data) ~= 'string' or #data < 200 then return end
    SetResourceKvp(kvpKey(spawnKey), data)
end

local function setCachedMulti(entry, data)
    if not entry or type(data) ~= 'string' then return end
    setCached(entry.key, data)
    if entry.display and entry.display ~= entry.key then
        setCached(entry.display, data)
    end
    if entry.plate then
        setCached('plate_' .. entry.plate:lower(), data)
    end
end

local function slimProps(mods)
    if type(mods) ~= 'table' then return nil end
    return {
        color1 = mods.color1, color2 = mods.color2,
        pearlescentColor = mods.pearlescentColor, wheelColor = mods.wheelColor,
        wheels = mods.wheels, windowTint = mods.windowTint, xenonColor = mods.xenonColor,
        neonEnabled = mods.neonEnabled, neonColor = mods.neonColor,
        tyreSmokeColor = mods.tyreSmokeColor, modSpoilers = mods.modSpoilers,
        modFrontBumper = mods.modFrontBumper, modRearBumper = mods.modRearBumper,
        modSideSkirt = mods.modSideSkirt, modExhaust = mods.modExhaust,
        modFrame = mods.modFrame, modGrille = mods.modGrille, modHood = mods.modHood,
        modFender = mods.modFender, modRightFender = mods.modRightFender, modRoof = mods.modRoof,
        modEngine = mods.modEngine, modBrakes = mods.modBrakes, modTransmission = mods.modTransmission,
        modHorns = mods.modHorns, modSuspension = mods.modSuspension, modArmor = mods.modArmor,
        modTurbo = mods.modTurbo, modXenon = mods.modXenon,
        modFrontWheels = mods.modFrontWheels, modBackWheels = mods.modBackWheels,
        modLivery = mods.modLivery, livery = mods.livery, extras = mods.extras,
    }
end

setCaptureVeil = function(enabled)
    SendNUIMessage({ action = 'garageCaptureMode', enabled = enabled == true })
end

local function pushImageToNui(entry, image)
    if not entry or not image then return end
    SendNUIMessage({
        action = 'updateVehicleImage',
        data = {
            spawnName = entry.key,
            model = entry.display,
            plate = entry.plate,
            hash = entry.hash,
            image = image,
            studio = true,
        }
    })
end

local function uploadSharedPreview(entry, dataUri)
    if not entry or not entry.key or type(dataUri) ~= 'string' then return end
    if dataUri:sub(1, 5) ~= 'data:' then return end
    TriggerServerEvent('zyra_garages:server:saveVehiclePreview', entry.key, dataUri)
end

--- 3/4 FRONTAL (capó / monitor delantero)
local function frontCamPos(veh, camDist, height)
    return GetOffsetFromEntityInWorldCoords(
        veh,
        -camDist * 0.58,
        camDist * 0.98,
        math.max(0.6, height * 0.34)
    )
end

function RegisterVehiclePreviewCandidate(spawnKey, hash, plate, mods, displayName)
    if not spawnKey and not hash then return end
    local key = NormalizeVehicleImageKey(spawnKey)
        or NormalizeVehicleImageKey(displayName)
        or tostring(hash)

    local entry = {
        key = key,
        hash = type(hash) == 'number' and hash or joaat(tostring(hash)),
        plate = plate and tostring(plate):gsub('%s+', '') or nil,
        display = displayName and tostring(displayName):lower() or nil,
        props = slimProps(mods),
    }

    PreviewByKey[key] = entry
    if entry.display then PreviewByKey[entry.display] = entry end
    if entry.plate then PreviewByKey['plate:' .. entry.plate:lower()] = entry end
end

local function resolveEntry(key)
    if not key then return nil end
    local k = tostring(key):lower():gsub('%s+', '')
    return PreviewByKey[k]
        or PreviewByKey[NormalizeVehicleImageKey(k)]
        or PreviewByKey['plate:' .. k]
end

local function drawQuad(p1, p2, p3, p4, r, g, b, a)
    a = a or 255
    DrawPoly(p1.x, p1.y, p1.z, p2.x, p2.y, p2.z, p3.x, p3.y, p3.z, r, g, b, a)
    DrawPoly(p1.x, p1.y, p1.z, p3.x, p3.y, p3.z, p4.x, p4.y, p4.z, r, g, b, a)
    DrawPoly(p3.x, p3.y, p3.z, p2.x, p2.y, p2.z, p1.x, p1.y, p1.z, r, g, b, a)
    DrawPoly(p4.x, p4.y, p4.z, p3.x, p3.y, p3.z, p1.x, p1.y, p1.z, r, g, b, a)
end

local function drawNavyStudio(cx, cy, cz, half, height)
    local r, g, b = STUDIO.r, STUDIO.g, STUDIO.b
    local z0, z1 = cz - 1.35, cz + height
    local x0, x1 = cx - half, cx + half
    local y0, y1 = cy - half, cy + half
    drawQuad(vector3(x0, y0, z0), vector3(x1, y0, z0), vector3(x1, y1, z0), vector3(x0, y1, z0), r, g, b, 255)
    drawQuad(vector3(x0, y0, z1), vector3(x0, y1, z1), vector3(x1, y1, z1), vector3(x1, y0, z1), r, g, b, 255)
    drawQuad(vector3(x0, y0, z0), vector3(x1, y0, z0), vector3(x1, y0, z1), vector3(x0, y0, z1), r, g, b, 255)
    drawQuad(vector3(x1, y1, z0), vector3(x0, y1, z0), vector3(x0, y1, z1), vector3(x1, y1, z1), r, g, b, 255)
    drawQuad(vector3(x0, y1, z0), vector3(x0, y0, z0), vector3(x0, y0, z1), vector3(x0, y1, z1), r, g, b, 255)
    drawQuad(vector3(x1, y0, z0), vector3(x1, y1, z0), vector3(x1, y1, z1), vector3(x1, y0, z1), r, g, b, 255)
end

local function drawStudioLights(cx, cy, cz, camPos)
    -- Luces suaves (las fuertes quemaban pinturas claras tipo sunrise)
    DrawLightWithRange(cx - 2.0, cy + 3.5, cz + 2.4, 255, 250, 245, 10.0, 8.0)
    DrawLightWithRange(cx + 2.5, cy + 1.5, cz + 1.8, 230, 235, 245, 9.0, 5.0)
end

local function prepareVehicleForPhoto(veh)
    if not veh or not DoesEntityExist(veh) then return end
    SetVehicleLights(veh, 1) -- apagadas
    SetVehicleFullbeam(veh, false)
    SetVehicleEngineOn(veh, false, true, true)
    SetVehicleDirtLevel(veh, 0.0)
    SetVehicleInteriorlight(veh, false)
    pcall(function()
        SetVehicleLightMultiplier(veh, 0.0)
    end)
end

function AbortVehiclePreviewCapture()
    AbortRequested = true
    DrawingStudio = false
    local ped = PlayerPedId()

    if CaptureCam then
        RenderScriptCams(false, false, 0, true, true)
        DestroyCam(CaptureCam, false)
        CaptureCam = nil
    end
    if CaptureVeh and DoesEntityExist(CaptureVeh) then
        -- Solo borrar si es el vehículo fantasma del estudio (no el del jugador)
        local playerVeh = GetVehiclePedIsIn(ped, false)
        if CaptureVeh ~= playerVeh then
            DeleteEntity(CaptureVeh)
        end
    end
    CaptureVeh = nil

    SetEntityVisible(ped, true, false)
    ResetEntityAlpha(ped)
    DisplayHud(true)
    DisplayRadar(true)
    ClearWeatherTypePersist()
    ClearOverrideWeather()
    restoreUiAfterCapture()
    Capturing = false
end

local function takeScreenshotAsync()
    local p = promise.new()
    local done = false
    local ok, err = pcall(function()
        requestScreenshot({
            encoding = 'png', quality = 1.0, maxWidth = 1280, maxHeight = 720,
        }, function(data)
            if done then return end
            done = true
            p:resolve(type(data) == 'string' and data or nil)
        end)
    end)
    if not ok then
        print(('[zyra_garage] screenshot error: %s'):format(tostring(err)))
        p:resolve(nil)
        return Citizen.Await(p)
    end
    SetTimeout(8000, function()
        if done then return end
        done = true
        p:resolve(nil)
    end)
    return Citizen.Await(p)
end

local PendingProcess = {}

local function waitProcessedImage(token, fallback)
    local p = promise.new()
    PendingProcess[token] = p
    SetTimeout(5000, function()
        if PendingProcess[token] then
            PendingProcess[token] = nil
            p:resolve(fallback)
        end
    end)
    return Citizen.Await(p)
end

local function processAndStore(entry, data, keepPlayerVehicle)
    local finalImage = nil
    if type(data) == 'string' and #data > 200 then
        local token = ('prev_%s_%s'):format(entry.key, GetGameTimer())
        SendNUIMessage({
            action = 'processVehicleStudioImage',
            data = {
                token = token,
                image = data,
                spawnName = entry.key,
                plate = entry.plate,
                model = entry.display,
            }
        })
        finalImage = waitProcessedImage(token, data)
        if type(finalImage) ~= 'string' or #finalImage < 200 then
            finalImage = data
        end
        setCachedMulti(entry, finalImage)
        uploadSharedPreview(entry, finalImage)
    end
    return finalImage
end

local function runStudioCapture(veh, entry, sx, sy, sz, deleteAfter)
    local model = GetEntityModel(veh)
    local minDim, maxDim = GetModelDimensions(model)
    local length = math.abs((maxDim.y or 0.0) - (minDim.y or 0.0))
    local width = math.abs((maxDim.x or 0.0) - (minDim.x or 0.0))
    local height = math.abs((maxDim.z or 0.0) - (minDim.z or 0.0))
    local camDist = math.max(3.8, math.max(length, width) * 1.08 + 0.6)

    CaptureCam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    local camPos = frontCamPos(veh, camDist, height)
    SetCamCoord(CaptureCam, camPos.x, camPos.y, camPos.z)
    PointCamAtCoord(CaptureCam, sx, sy, sz + height * 0.28)
    SetCamFov(CaptureCam, 32.0)
    SetCamActive(CaptureCam, true)
    RenderScriptCams(true, false, 0, true, true)

    local studioHalf = math.max(7.0, camDist + 3.5)
    local studioHeight = math.max(5.5, height + 3.5)
    DrawingStudio = true
    CreateThread(function()
        while DrawingStudio do
            drawNavyStudio(sx, sy, sz, studioHalf, studioHeight)
            drawStudioLights(sx, sy, sz, camPos)
            Wait(0)
        end
    end)

    Wait(700)
    if AbortRequested then
        DrawingStudio = false
        return nil
    end

    local data = takeScreenshotAsync()
    DrawingStudio = false
    Wait(30)

    RenderScriptCams(false, false, 0, true, true)
    if CaptureCam then
        DestroyCam(CaptureCam, false)
        CaptureCam = nil
    end

    if deleteAfter and CaptureVeh and DoesEntityExist(CaptureVeh) then
        DeleteEntity(CaptureVeh)
    end
    CaptureVeh = nil

    return processAndStore(entry, data)
end

local function generatePreview(entry)
    if not entry or not entry.hash then return nil end
    if not screenshotResourceReady() then return nil end

    local model = entry.hash
    if not IsModelInCdimage(model) or not IsModelAVehicle(model) then return nil end

    AbortRequested = false
    RequestModel(model)
    local deadline = GetGameTimer() + 8000
    while not HasModelLoaded(model) and GetGameTimer() < deadline do Wait(20) end
    if not HasModelLoaded(model) or AbortRequested then return nil end

    local ped = PlayerPedId()
    local pcoords = GetEntityCoords(ped)
    local sx, sy, sz = pcoords.x + 55.0, pcoords.y + 55.0, pcoords.z - 120.0

    setCaptureVeil(true)
    DisplayHud(false)
    DisplayRadar(false)
    SetEntityVisible(ped, false, false)
    NetworkOverrideClockTime(12, 0, 0)
    SetWeatherTypeNowPersist('EXTRASUNNY')
    SetRainLevel(0.0)

    local veh = CreateVehicle(model, sx, sy, sz, 200.0, false, false)
    CaptureVeh = veh
    if not veh or veh == 0 or not DoesEntityExist(veh) or AbortRequested then
        SetModelAsNoLongerNeeded(model)
        AbortVehiclePreviewCapture()
        return nil
    end

    SetEntityAsMissionEntity(veh, true, true)
    SetEntityCoordsNoOffset(veh, sx, sy, sz, false, false, false)
    SetEntityHeading(veh, 200.0) -- capó mirando hacia la cámara frontal
    FreezeEntityPosition(veh, true)
    SetEntityCollision(veh, false, false)
    SetVehicleEngineOn(veh, false, true, true)
    prepareVehicleForPhoto(veh)
    SetVehicleDirtLevel(veh, 0.0)
    SetVehicleFixed(veh)

    if entry.props and lib and lib.setVehicleProperties then
        pcall(lib.setVehicleProperties, veh, entry.props)
        prepareVehicleForPhoto(veh)
        SetVehicleDirtLevel(veh, 0.0)
    end

    local image = runStudioCapture(veh, entry, sx, sy, sz, true)
    SetModelAsNoLongerNeeded(model)
    SetEntityVisible(ped, true, false)
    DisplayHud(true)
    DisplayRadar(true)
    ClearWeatherTypePersist()
    ClearOverrideWeather()
    restoreUiAfterCapture()
    return image
end

local function captureAroundEntity(veh, entry)
    if not veh or not DoesEntityExist(veh) or not entry then return nil end
    if not screenshotResourceReady() then return nil end

    AbortRequested = false
    local coords = GetEntityCoords(veh)
    local sx, sy, sz = coords.x, coords.y, coords.z
    local wasFrozen = IsEntityPositionFrozen(veh)
    local engineWasOn = GetIsVehicleEngineRunning(veh)

    -- No apagar motor / no velo agresivo: el jugador acaba de sacar el coche
    DisplayHud(false)
    DisplayRadar(false)
    FreezeEntityPosition(veh, true)
    SetVehicleDirtLevel(veh, 0.0)
    CaptureVeh = veh

    local image = runStudioCapture(veh, entry, sx, sy, sz, false)

    FreezeEntityPosition(veh, wasFrozen)
    if engineWasOn then
        SetVehicleEngineOn(veh, true, true, false)
    end
    DisplayHud(true)
    DisplayRadar(true)
    restoreUiAfterCapture()
    forceCloseNui()
    return image
end

function CapturePreviewFromSpawnedVehicle(veh, spawnKey, plate, displayName)
    -- Desactivado tras sacar el coche: congelaba el vehículo y podía dejar el cursor.
    -- Las previews se generan al abrir el menú / desde DB compartida.
    return
end

function QueueVehiclePreview(keyOrEntry, force)
    if Config.VehicleImageAutoCapture == false and not force then return end
    if Capturing then return end

    local entry = type(keyOrEntry) == 'table' and keyOrEntry or resolveEntry(keyOrEntry)
    if not entry or not entry.key then return end

    if SharedPreviewIndex[entry.key] and SharedPreviewIndex[entry.key]:sub(1, 5) == 'data:' then
        pushImageToNui(entry, SharedPreviewIndex[entry.key])
        return
    end
    if Config.VehicleImages and Config.VehicleImages[entry.key]
        and type(Config.VehicleImages[entry.key]) == 'string'
        and Config.VehicleImages[entry.key]:sub(1, 5) == 'data:'
        and not force then
        pushImageToNui(entry, Config.VehicleImages[entry.key])
        return
    end

    local cached = getCached(entry.key)
    if cached and not force then
        pushImageToNui(entry, cached)
        uploadSharedPreview(entry, cached)
        return
    end

    Capturing = true
    CreateThread(function()
        local ok, err = pcall(function()
            local image = generatePreview(entry)
            if image then pushImageToNui(entry, image) end
        end)
        if not ok then
            print(('[zyra_garage] preview fail: %s'):format(tostring(err)))
            AbortVehiclePreviewCapture()
        end
        Capturing = false
        restoreUiAfterCapture()
    end)
end

function PushCachedVehiclePreviews(vehicles)
    if type(vehicles) ~= 'table' then return end
    for i = 1, #vehicles do
        local v = vehicles[i]
        local key = v and (v.spawnName or NormalizeVehicleImageKey(v.model))
        local cached = GetCachedVehiclePreview(key, v and v.plate, v and v.model)
        if cached then
            pushImageToNui({
                key = key or NormalizeVehicleImageKey(v.model),
                plate = v.plate,
                display = v.model and tostring(v.model):lower() or nil,
                hash = v.hash,
            }, cached)
            Wait(0) -- no spike FPS: 1 imagen por frame
        end
    end
end

local function applySharedPreview(key, image)
    if not key or type(image) ~= 'string' then return end
    key = NormalizeVehicleImageKey(key) or key
    -- Ignorar rutas de archivo rotas (SaveResourceFile no sirve en caliente)
    if image:sub(1, 2) == './' or (image:find('vehicles/') and image:sub(1, 5) ~= 'data:') then
        return
    end
    if image:sub(1, 5) ~= 'data:' and not image:find('^https?://') then
        return
    end
    SharedPreviewIndex[key] = image
    setCached(key, image)
    if not Config.VehicleImages then Config.VehicleImages = {} end
    -- No poner rutas ./vehicles en Config (rompen la card)
    if image:sub(1, 5) == 'data:' then
        Config.VehicleImages[key] = image
    end
    SendNUIMessage({
        action = 'updateVehicleImage',
        data = { spawnName = key, model = key, image = image }
    })
end

RegisterNetEvent('zyra_garages:client:vehiclePreviewReady', function(key, image)
    applySharedPreview(key, image)
end)

--- Al abrir garaje: pedir previews DB por lotes (sin freeze)
function FetchSharedPreviewsForVehicles(vehicles)
    if type(vehicles) ~= 'table' then return end
    local models = {}
    local seen = {}
    for i = 1, #vehicles do
        local v = vehicles[i]
        local keys = {
            v and v.spawnName,
            v and NormalizeVehicleImageKey(v.model),
        }
        for _, k in ipairs(keys) do
            if k and not seen[k] then
                seen[k] = true
                models[#models + 1] = k
            end
        end
    end
    if #models == 0 then return end

    -- Lotes de 4 modelos → menos hitch en el callback
    local batchSize = 4
    for i = 1, #models, batchSize do
        local batch = {}
        for j = i, math.min(i + batchSize - 1, #models) do
            batch[#batch + 1] = models[j]
        end
        local map = lib.callback.await('zyra_garages:cb:getVehiclePreviews', false, batch)
        if type(map) == 'table' then
            for k, image in pairs(map) do
                applySharedPreview(k, image)
                Wait(0)
            end
        end
        Wait(0)
    end
end

CreateThread(function()
    Wait(2000)
    -- Limpiar Config contaminado con rutas rotas de sesiones anteriores
    if Config.VehicleImages then
        for k, v in pairs(Config.VehicleImages) do
            if type(v) == 'string' and (v:sub(1, 2) == './' or (v:find('vehicles/') and v:sub(1, 5) ~= 'data:')) then
                Config.VehicleImages[k] = nil
            end
        end
    end
end)

RegisterNUICallback('requestVehiclePreview', function(data, cb)
    cb({ ok = true })
    if type(data) ~= 'table' then return end
    if data.fromError == true and data.force ~= true then return end
    local key = data.spawnName or data.model or data.key
    if data.plate then
        local byPlate = resolveEntry('plate:' .. tostring(data.plate):lower():gsub('%s+', ''))
        if byPlate then
            QueueVehiclePreview(byPlate, data.force == true)
            return
        end
    end
    QueueVehiclePreview(key, data.force == true)
end)

RegisterNUICallback('vehiclePreviewProcessed', function(data, cb)
    cb({ ok = true })
    if type(data) ~= 'table' or not data.token then return end
    local p = PendingProcess[data.token]
    if not p then return end
    PendingProcess[data.token] = nil
    if type(data.image) == 'string' and #data.image > 200 then
        p:resolve(data.image)
    else
        p:resolve(nil)
    end
end)

RegisterNUICallback('abortVehiclePreview', function(_, cb)
    cb({ ok = true })
    AbortVehiclePreviewCapture()
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    AbortVehiclePreviewCapture()
end)

AddEventHandler('onClientResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end
    SetTimeout(400, function()
        GarageMenuOpen = false
        AbortVehiclePreviewCapture()
    end)
end)
