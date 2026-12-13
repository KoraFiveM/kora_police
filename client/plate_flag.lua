-- Flag/unflag a plate, and a lightweight ALPR-style poll: while on duty in a
-- vehicle, nearby plates are checked against the flag list and trigger
-- `FlaggedPlateTriggered` for every on-duty officer (server-side dedupe of
-- who gets notified; this client only decides when to ask).

local function registerPlateFlagTargets()
    Police.target.reset('plateFlag')
    Police.target.global('plateFlag', 'vehicle', {
        {
            label = Kora.lang('Menu.flag_plate'),
            icon = 'flag',
            canInteract = function()
                return Police.isOnDuty()
            end,
            onSelect = function(entity)
                local plate = GetVehicleNumberPlateText(entity)
                local result = Kora.nui.openInputDialog(
                    { { id = 'reason', label = Kora.lang('Menu.reason'), type = 'text', default = 'BOLO' } },
                    ('Flag %s'):format(plate)
                )
                if not result or not result.values then
                    return
                end
                TriggerServerEvent('kora_police:server:flagPlate', plate, result.values.reason)
            end,
        },
        {
            label = Kora.lang('Menu.unflag_plate'),
            icon = 'flag-off',
            canInteract = function()
                return Police.isOnDuty()
            end,
            onSelect = function(entity)
                TriggerServerEvent('kora_police:server:unflagPlate', GetVehicleNumberPlateText(entity))
            end,
        },
    })
end
registerPlateFlagTargets()

AddEventHandler('onClientResourceStart', function(resourceName)
    if resourceName == 'kora_target' then
        registerPlateFlagTargets()
    end
end)

local checked = {}
local lastReset = GetGameTimer()
local scanRunning = false

local function canScan()
    return Police.isOnDuty() and Kora.cache.vehicle() and Kora.cache.seat() == -1
end

local function startScan()
    if scanRunning or not canScan() then
        return
    end
    scanRunning = true

    CreateThread(function()
        local scans, vehicles = 0, 0
        while canScan() do
            Wait(3000)
            if not canScan() then
                break
            end

            local vehicle = Kora.cache.vehicle()
            local coords = GetEntityCoords(vehicle)
            local maxDistanceSq = 20.0 * 20.0
            if Config.performance.diagnostics then
                scans = scans + 1
            end

            if GetGameTimer() - lastReset > 60000 then
                checked = {}
                lastReset = GetGameTimer()
            end

            for _, other in ipairs(GetGamePool('CVehicle')) do
                if other ~= vehicle then
                    if Config.performance.diagnostics then
                        vehicles = vehicles + 1
                    end
                    local otherCoords = GetEntityCoords(other)
                    local dx = otherCoords.x - coords.x
                    local dy = otherCoords.y - coords.y
                    local dz = otherCoords.z - coords.z
                    if dx * dx + dy * dy + dz * dz <= maxDistanceSq then
                        local plate = GetVehicleNumberPlateText(other)
                        if not checked[plate] then
                            checked[plate] = true
                            TriggerServerEvent('kora_police:server:plateSpotted', plate)
                        end
                    end
                end
            end
        end

        scanRunning = false
        if Config.performance.diagnostics then
            Kora.logging.info(
                'plate_flag.scanner_stopped',
                'ALPR scanner stopped',
                { scans = scans, vehicleChecks = vehicles }
            )
        end
    end)
end

-- kora_lib drops every onChange registration when it restarts, so these are
-- registered at load and again on its restart (startScan seeds the current state).
local function watchDriving()
    Kora.cache.onChange('vehicle', function(vehicle)
        if vehicle then
            startScan()
        end
    end)
    Kora.cache.onChange('seat', function(seat)
        if seat == -1 then
            startScan()
        end
    end)
end

watchDriving()
AddEventHandler('onClientResourceStart', function(resource)
    if resource == 'kora_lib' then
        watchDriving()
        startScan()
    end
end)

-- The replicated player-data mirror is push-driven. A duty transition can
-- make an already-seated driver eligible without a vehicle cache change.
exports.kora_core:onPlayerDataChange({ 'job' }, startScan)

CreateThread(function()
    Wait(0)
    startScan()
end)

RegisterNetEvent('kora_police:client:flaggedPlateTriggered', function(plate, reason)
    Police.notify((Kora.lang('Notify.flagged_plate_spotted')):format(plate, reason), 'warning')
end)
RegisterNetEvent('police:client:FlaggedPlateTriggered', function(plate, reason)
    Police.notify((Kora.lang('Notify.flagged_plate_spotted')):format(plate, reason), 'warning')
end)
