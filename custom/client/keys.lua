Custom.GiveVehicleKeys = function(vehicle, plate)
    -- QBox / qb-vehiclekeys fallback
    pcall(function()
        TriggerEvent('vehiclekeys:client:SetOwner', plate)
    end)
    pcall(function()
        TriggerServerEvent('qb-vehiclekeys:server:AcquireVehicleKeys', plate)
    end)
    pcall(function()
        if GetResourceState('qbx_vehiclekeys') == 'started' then
            exports.qbx_vehiclekeys:GiveKeys(plate)
        end
    end)
end

Custom.RemoveVehicleKeys = function(plate)
    pcall(function()
        TriggerEvent('qb-vehiclekeys:client:RemoveKeys', plate)
    end)
end
