-- Thin wrapper over kora_core's Core.jail (exports.kora_core:jailPlayer). Adds
-- nothing to the jail mechanism itself -- teleport/timer/persistence and the
-- external-prison-resource deference all already live in kora_core -- this file
-- only adds the police-specific bookkeeping (officer authority, minutes
-- default, and clearing cuff/escort/drag state on booking).

---@param officerSrc integer
---@param targetSrc integer
---@param minutes number|nil
---@param reason string|nil
---@return boolean, string|nil
function Police.jailPlayer(officerSrc, targetSrc, minutes, reason)
    if not Police.isPolice(officerSrc) then
        return false, Kora.lang('Notify.on_duty_police')
    end
    if not Kora.guard.rate(officerSrc, 'police:jail', 5, 10000) then
        return false, Kora.lang('Notify.slow_down')
    end
    if not targetSrc or not exports.kora_core:getPlayerData(targetSrc) then
        return false, Kora.lang('Notify.player_not_found')
    end

    local maxDistance = Config.jail.maxDistance
    if maxDistance and Police.distanceBetween(officerSrc, targetSrc) > maxDistance then
        return false, Kora.lang('Notify.too_far_away')
    end

    minutes = tonumber(minutes) or Config.jail.defaultMinutes
    if not Kora.util.isFiniteNumber(minutes) then
        return false, Kora.lang('Notify.invalid_jail_time')
    end
    local maxMinutes = Config.jail.maxMinutes
    if maxMinutes and maxMinutes > 0 and minutes > maxMinutes then
        return false, Kora.lang('Notify.invalid_jail_time')
    end
    if type(reason) == 'string' then
        reason = reason:gsub('%c', ' '):sub(1, 120)
    else
        reason = nil
    end
    local ok, err = exports.kora_core:jailPlayer(targetSrc, minutes, reason)
    if not ok then
        return false, err
    end

    Police.deEscort(officerSrc, targetSrc)
    Police.stopDrag(officerSrc, targetSrc)
    -- Taken into custody, not freed: no uncuff animation or "you are free" notification.
    Police.uncuff(officerSrc, targetSrc, { silent = true })
    return true
end

RegisterNetEvent('kora_police:server:jailPlayer', function(target, minutes, reason)
    local ok, err = Police.jailPlayer(source, tonumber(target), minutes, reason)
    if not ok then
        TriggerClientEvent('QBCore:Notify', source, err, 'error')
    end
end)
