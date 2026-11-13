--@param text Text to show
--@param key Key to show
local helpId = nil

Custom.DrawText = function(text, key)
    local msg = text or ''
    local k = key or 'E'

    -- zyra_notify usa CreateHelp / RemoveHelp (no TextUI clásico)
    if GetResourceState('zyra_notify') == 'started' then
        if helpId then
            pcall(function() exports['zyra_notify']:RemoveHelp(helpId) end)
            helpId = nil
        end
        local ok, id = pcall(function()
            return exports['zyra_notify']:CreateHelp(k, msg)
        end)
        if ok and id then
            helpId = id
            return
        end
    end

    lib.showTextUI(('[%s] - %s'):format(k, msg))
end

Custom.HideText = function()
    if helpId and GetResourceState('zyra_notify') == 'started' then
        pcall(function() exports['zyra_notify']:RemoveHelp(helpId) end)
        helpId = nil
    end
    pcall(function() lib.hideTextUI() end)
end

--@param text Text to show
--@param type Notification type
--@param length Duration of the notification
Custom.Notify = function(text, type, length)
    if not text or text == '' then return end

    local nType = type or 'inform'
    -- Mapear tipos comunes
    if nType == 'primary' then nType = 'inform' end
    if nType == 'success' or nType == 'error' or nType == 'warning' or nType == 'inform' then
        -- ok
    else
        nType = 'inform'
    end

    local timeout = length or 5000

    -- zyra_notify export real: ShowNotification(text, type, timeout)
    if GetResourceState('zyra_notify') == 'started' then
        local ok = pcall(function()
            exports['zyra_notify']:ShowNotification(text, nType, timeout)
        end)
        if ok then return end
    end

    -- Fallbacks
    if lib and lib.notify then
        lib.notify({ description = text, type = nType, duration = timeout })
        return
    end

    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(tostring(text))
    EndTextCommandThefeedPostTicker(false, true)
end
