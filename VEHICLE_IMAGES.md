# Zyra Garages — Fotos de vehículos (add-ons)

## Framework
QBox / QBCore / ESX (auto-detect). En este server: **QBox** (`player_vehicles`).

## Qué se añadió

### BD
Columna `image_url` en:
- `player_vehicles` (QB/QBox)
- `owned_vehicles` (ESX)

Auto-migrate al arrancar el resource. SQL manual: `sql_vehicle_images.sql`

```sql
ALTER TABLE `player_vehicles` ADD COLUMN `image_url` VARCHAR(512) NULL DEFAULT NULL;
ALTER TABLE `owned_vehicles` ADD COLUMN `image_url` VARCHAR(512) NULL DEFAULT NULL;
```

### Config
`config/vehicle_images.lua`
- `Config.VehicleImages` — mapa `spawnname -> url`
- `GetVehicleImage(model, plate, owner, dbUrl)`

### Flujo imagen
1. `image_url` en BD  
2. `Config.VehicleImages[spawn]`  
3. `./vehicles/<spawn>.webp`  
4. Fallback `./images/default.png` (+ remote docs.fivem.net en NUI para vanilla)

### Archivos tocados
- `config/vehicle_images.lua` (nuevo)
- `config/main.lua` (nota)
- `server.lua` (SELECT/UPDATE + migrate)
- `client/classes/garage/utils.lua` (`prepareVehicles` → `image` / `image_url` / `spawnName`)
- `ui/assets/index-ChhinnuX.js` (lee `image` / `image_url`)
- `ui/index.html` (CSS preview visible)
- `fxmanifest.lua` (`ui/vehicles/*.*`)
- `ui/vehicles/` (pon aquí las fotos)

## Cómo añadir un add-on

1. Copia la foto a:
   `zyra_garages/ui/vehicles/<spawnname>.webp`
   Ejemplo: `ui/vehicles/rmodgt63.webp`

2. (Opcional) En `config/vehicle_images.lua`:
```lua
Config.VehicleImages['rmodgt63'] = './vehicles/rmodgt63.webp'
-- o URL externa:
-- Config.VehicleImages['rmodgt63'] = 'https://cdn.tudominio.com/cars/rmodgt63.png'
```

3. Reinicia:
```
ensure zyra_garages
```

El **spawn name** es el del `vehicles.meta` / nombre del resource del coche (el mismo que en `player_vehicles.vehicle`).

## Notas
- Vanilla suele verse con docs.fivem.net si no hay archivo local.
- Add-ons **necesitan** foto en `ui/vehicles/` o URL en config (no existen en docs.fivem).
- No rompe spawn, guardar ni inspección; solo añade preview en la lista NUI.
