--[[
  Zyra Garage (Zyra Store) — Imágenes de vehículos

  Cómo añadir un add-on:
  1) Pon la foto en: ui/vehicles/<spawnname>.webp  (o .png)
  2) Opcional: Config.VehicleImages
  3) ensure zyra_garage

  Las previews generadas se guardan en DB y se hidratan tras abrir el menú
  (sin meter data URI pesadas en el open → mejor FPS).
]]

--- Mapa model (spawn name en minúsculas) -> URL o ruta NUI
--- Acepta: './vehicles/x.webp', 'nui://...', 'https://...'
Config.VehicleImages = {
    -- Pon aquí add-ons con foto local o URL:
    -- ['bgmscout'] = './vehicles/bgmscout.png',
    -- ['cara'] = './vehicles/cara.png',
}

--- CDNs de preview (usados desde Lua + NUI)
Config.VehicleImageCDNs = {
    'https://docs.fivem.net/vehicles/%s.webp',
    'https://gta-images.s3.fr-par.scw.cloud/vehicle/%s.webp',
}

--- Imagen si no hay model válido
Config.VehicleImageFallback = './images/default.png'

--- Si true, prioriza ./vehicles/<model>.webp antes que docs.fivem.net
--- false = vanilla se ve al instante desde docs.fivem.net
Config.VehicleImagePreferLocal = false

--- Si true, la NUI intentará docs.fivem.net cuando falle el local
Config.VehicleImageRemoteFallback = true

--- Generar foto real de add-ons (SOLO al seleccionar el coche, no en masa)
Config.VehicleImageAutoCapture = true

--- Normaliza el nombre de spawn a clave de imagen
---@param model string|number|nil
---@return string|nil
function NormalizeVehicleImageKey(model)
    if model == nil then return nil end
    if type(model) == 'number' then
        return tostring(model)
    end
    local s = tostring(model):gsub('^%s+', ''):gsub('%s+$', '')
    if s == '' then return nil end
    return s:lower()
end

--- Resuelve la URL/ruta de preview de un vehículo
---@param model string|number|nil spawn name o display name
---@param plate string|nil
---@param owner string|nil
---@param dbUrl string|nil image_url desde BD
---@return string
function GetVehicleImage(model, plate, owner, dbUrl)
    if type(dbUrl) == 'string' and dbUrl ~= '' then
        return dbUrl
    end

    local key = NormalizeVehicleImageKey(model)
    if not key then
        return Config.VehicleImageFallback
    end

    local mapped = Config.VehicleImages[key]
    if type(mapped) == 'string' and mapped ~= '' then
        return mapped
    end

    if Config.VehicleImagePreferLocal then
        return ('./vehicles/%s.webp'):format(key)
    end

    -- Vanilla: docs.fivem.net (add-ons → pon foto en ui/vehicles o Config.VehicleImages)
    return ('https://docs.fivem.net/vehicles/%s.webp'):format(key)
end
