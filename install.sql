CREATE TABLE IF NOT EXISTS `zyra_garages_list` (
    `id` varchar(50) NOT NULL,
    `name` varchar(100) DEFAULT NULL,
    `label` varchar(100) DEFAULT NULL,
    `type` varchar(50) DEFAULT 'public',
    `price` int(11) DEFAULT 0,
    `interior` varchar(50) DEFAULT NULL,
    `coords` longtext DEFAULT NULL,
    `pedCoords` longtext DEFAULT NULL,
    `spawnPoints` longtext DEFAULT NULL,
    `jobs` longtext DEFAULT '[]',
    `owner` varchar(100) DEFAULT NULL,
    `holders` longtext DEFAULT '[]',
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `zyra_garages_furniture` (
    `id` int(11) NOT NULL AUTO_INCREMENT,
    `garage_id` varchar(50) NOT NULL,
    `model` varchar(100) NOT NULL,
    `coords` longtext NOT NULL,
    `rotation` longtext NOT NULL,
    PRIMARY KEY (`id`),
    KEY `garage_id` (`garage_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Preview de vehículos (add-ons / custom). Ejecutar una vez si el auto-migrate no corre.
-- QBox / QBCore:
-- ALTER TABLE `player_vehicles` ADD COLUMN `image_url` VARCHAR(512) NULL DEFAULT NULL;
-- ESX:
-- ALTER TABLE `owned_vehicles` ADD COLUMN `image_url` VARCHAR(512) NULL DEFAULT NULL;
