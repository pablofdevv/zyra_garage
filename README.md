# zyra_garage

Sistema de garajes para servidores FiveM (`zyra_garage`, versión 1.1.0, autor "Zyra Store"). Según el manifiesto, provee `zyra_garages`.

## Características

- Garajes públicos, privados e interiores, con configuración de interiores en `config/interiors.lua`.
- Guardar y sacar vehículos desde garaje, con comprobación de propiedad y de trabajo.
- Depósito (impound) con tarifa configurable (`Config.DepotPrice`).
- Compra de garajes (`buyGarage`) con propietario, titulares y trabajos asignados.
- Muebles colocables en interiores con gizmo y raycast (`client/furniture.lua`, `client/gizmo.lua`, `client/raycast.lua`).
- Gestión de llaves (`client/keys.lua`) y sistema de clima (`client/weather.lua`).
- Vista previa de vehículos con imagen por modelo (`config/vehicle_images.lua`, `ui/vehicles/`).
- Menú de administración de garajes, abierto con el comando configurado en `Config.OpenAdministrationMenu`.
- Textos en español e inglés (`locales/es.json`, `locales/en.json`).

## Dependencias

Según `fxmanifest.lua` y `init.lua`:

- **ox_lib** (`@ox_lib/init.lua`): callbacks `lib.callback`, `lib.addKeybind` y otros.
- **oxmysql** (`@oxmysql/lib/MySQL.lua`): acceso a base de datos.
- **Framework** (detección automática en `init.lua`): `qbx_core`, `qb-core` o `es_extended`.

Recursos opcionales que `init.lua` detecta si están iniciados:

- Llaves: `esx_vehiclelock`, `qbx_vehiclekeys`, `qb-vehiclekeys`, `qs-vehiclekeys`, `wasabi_carlock`.
- Clima: `Renewed-Weathersync`, `qb-weathersync`, `cd_easytime`.

## Requisitos

- Servidor FiveM con `fx_version 'cerulean'` y `lua54 'yes'`.
- ox_lib y oxmysql instalados.
- Uno de los frameworks indicados arriba.
- Tablas de vehículos del framework: `player_vehicles` (QBCore/QBox) u `owned_vehicles` (ESX).

## Instalación

1. Copia la carpeta `zyra_garage` en tu directorio de recursos.
2. Inicia `ox_lib`, `oxmysql` y el framework antes que este recurso.
3. Opcional: ejecuta `install.sql` en tu base de datos. Al arrancar, `server.lua` crea las tablas `zyra_garages_list` y `zyra_garages_furniture` si no existen, y añade la columna `image_url` a `player_vehicles` u `owned_vehicles`. El SQL manual sirve si el arranque automático no se ejecuta.
4. Añade a `server.cfg`:

```
ensure zyra_garage
```

La instalación no se ha probado en un servidor FiveM.

## Configuración

- `config/main.lua`: idioma (`Config.Language`), cuenta de pago (`Config.PaymentMethod`), precio de depósito, `Config.IgnoreGarageId`, permisos del menú de administración (`Config.Permissions`), sistema de llaves (`Config.GiveKeys`), comando de administración (`Config.OpenAdministrationMenu`), teclas (`Config.Keybinds`) y mapeo de columnas por framework (`Config.Columns`).
- `config/interiors.lua`: interiores disponibles.
- `config/furniture.lua`: catálogo de muebles.
- `config/vehicle_images.lua`: mapa `modelo -> url` (`Config.VehicleImages`) y orígenes de imágenes.
- `custom/`: puentes para framework, combustible, llaves, notificaciones y clima. Están excluidos de escrow en el manifiesto.

## Uso

Comandos y teclas encontrados en el código:

- `openadmin` (configurable con `Config.OpenAdministrationMenu`): menú de administración.
- `guardarcoche` y `park`: guardar el vehículo en el garaje.
- `deleteFurniture`: eliminar el mueble seleccionado (tecla por defecto `DELETE`).
- Tecla `H`: modo de muebles (`Config.Keybinds.furniture`).
- Tecla `J`: gestión de llaves (`Config.Keybinds.keysManagement`).

Callbacks de servidor `zyra_garages:cb:*` (por ejemplo `getVehicles`, `takeOutVehicle`, `storeVehicle`, `buyGarage`), registrados con `lib.callback.register` en `server.lua`.

## Estructura

```
zyra_garage/
├── fxmanifest.lua
├── init.lua                   Detección de framework y utilidades compartidas
├── server.lua                 Tablas, callbacks de garajes y vehículos
├── server/vehicle_previews.lua
├── client/                    Lógica de cliente (garajes, muebles, llaves, impound, NUI)
├── custom/client/             Puentes: framework, combustible, llaves, notificaciones, clima
├── config/                    main, interiors, furniture, vehicle_images
├── locales/                   es.json, en.json
├── install.sql                Esquema de tablas
├── sql_vehicle_images.sql     Columna image_url (instalación manual)
├── VEHICLE_IMAGES.md          Notas de las vistas previas de vehículos
└── ui/                        Interfaz NUI compilada (index.html, assets, vehicles)
```

## Estado

- Las imágenes de vehículos: `ui/vehicles/README.txt` y `VEHICLE_IMAGES.md` indican `.webp`, pero la carpeta contiene archivos `.png`. El código de `client/classes/garage/utils.lua` busca `./vehicles/<modelo>.webp`, por lo que las imágenes locales en `.png` no se encontrarán por esa ruta. Hay que revisar la convención.
- `ui/assets/` contiene un bundle compilado (`index-*.js`, `index-*.css`). Los cambios de interfaz deben hacerse en el código fuente que lo generó, que no está en esta carpeta.
- El recurso `zyra_fuel` dispara el evento `zyra_garages:server:UpdateMods`, que no está definido en este recurso.
- No verificado: ejecución en FiveM, migraciones automáticas sobre una base de datos real y comportamiento de las integraciones de llaves y clima.

## Licencia

El propietario (Zyra Store) todavía no ha definido la licencia de este recurso.
