local function impoundVehicle(plate)
    return lib.callback.await('zyra_garages:cb:impoundVehicle', false, plate)
end

exports('impoundVehicle', impoundVehicle)