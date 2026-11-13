-- Preview de vehículos (add-ons / custom). Ejecutar una vez si hace falta.
-- QBox / QBCore:
ALTER TABLE `player_vehicles` ADD COLUMN `image_url` VARCHAR(512) NULL DEFAULT NULL;
-- ESX:
ALTER TABLE `owned_vehicles` ADD COLUMN `image_url` VARCHAR(512) NULL DEFAULT NULL;