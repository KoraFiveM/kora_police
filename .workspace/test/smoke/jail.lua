-- Police.jailPlayer -- thin wrapper over exports.kora_core:jailPlayer: officer
-- authority check, default minutes, and clearing cuff/escort/drag state on
-- booking. The jail mechanism itself (teleport/timer/persistence/external-
-- prison deference) is kora_core's own Core.jail and is not re-tested here.
local h = dofile('.workspace/test/harness.lua')
local mocks = dofile('.workspace/test/mocks.lua'); local handle = mocks.install()
dofile('config.lua')
dofile('server/core.lua')
dofile('server/cuff.lua')
dofile('server/escort.lua')
dofile('server/jail.lua')

local OFFICER, SUSPECT, CIVILIAN = 1, 2, 3

handle.addPlayer(OFFICER, { job = { name = 'police', onduty = true, grade = { level = 1 } } })
handle.addPlayer(SUSPECT, { job = { name = 'unemployed', onduty = false, grade = { level = 1 } } })
handle.addPlayer(CIVILIAN, { job = { name = 'unemployed', onduty = false, grade = { level = 1 } } })

h.test('an off-duty player cannot jail anyone', function()
    handle.players[OFFICER].job.onduty = false
    local ok, err = Police.jailPlayer(OFFICER, SUSPECT, 10)
    h.assertFalse(ok)
    h.assertTrue(err ~= nil)
    handle.players[OFFICER].job.onduty = true
end)

h.test('jailing an unknown target fails', function()
    local ok, err = Police.jailPlayer(OFFICER, 999, 10)
    h.assertFalse(ok)
    h.assertTrue(err ~= nil)
end)

h.test('an on-duty officer jails a target for the given minutes', function()
    local ok = Police.jailPlayer(OFFICER, SUSPECT, 15, 'grand theft auto')
    h.assertTrue(ok)
    h.assertEqual(handle.players[SUSPECT].jailed.minutes, 15)
    h.assertEqual(handle.players[SUSPECT].jailed.reason, 'grand theft auto')
end)

h.test('omitting minutes falls back to Config.jail.defaultMinutes', function()
    local ok = Police.jailPlayer(OFFICER, CIVILIAN)
    h.assertTrue(ok)
    h.assertEqual(handle.players[CIVILIAN].jailed.minutes, Config.jail.defaultMinutes)
end)

h.test('booking clears cuff/escort state', function()
    handle.setCoords(OFFICER, 0.0, 0.0, 0.0)
    handle.setCoords(SUSPECT, 0.0, 0.0, 0.0)
    Police.cuff(OFFICER, SUSPECT)
    Police.escort(OFFICER, SUSPECT)
    h.assertTrue(Police.isCuffed(SUSPECT))
    h.assertEqual(Police.getEscorted(SUSPECT), OFFICER)

    Police.jailPlayer(OFFICER, SUSPECT, 5)

    h.assertFalse(Police.isCuffed(SUSPECT))
    h.assertEqual(Police.getEscorted(SUSPECT), nil)
end)

h.test('a non-positive sentence is rejected by the underlying jail (surfaced through the wrapper)', function()
    local ok, err = Police.jailPlayer(OFFICER, SUSPECT, 0)
    h.assertFalse(ok)
    h.assertTrue(err ~= nil)
end)

h.test('sentence length and officer distance are limited, and the config flags restore the old behaviour', function()
    local jailedBefore = handle.players[SUSPECT].jailed
    local ok = Police.jailPlayer(OFFICER, SUSPECT, Config.jail.maxMinutes + 1)
    h.assertFalse(ok, 'a sentence above the cap is refused')
    h.assertFalse((Police.jailPlayer(OFFICER, SUSPECT, math.huge)), 'a non-finite sentence is refused')
    handle.setCoords(SUSPECT, 500.0, 0.0, 0.0)
    h.assertFalse((Police.jailPlayer(OFFICER, SUSPECT, 5)), 'a distant target is refused')
    Config.jail.maxDistance = false
    h.assertTrue((Police.jailPlayer(OFFICER, SUSPECT, 5)), 'maxDistance=false restores the old behaviour')
    Config.jail.maxMinutes = 0
    h.assertTrue((Police.jailPlayer(OFFICER, SUSPECT, 100000)), 'maxMinutes=0 restores the old behaviour')
    Config.jail.maxDistance, Config.jail.maxMinutes = 10.0, 120
    handle.setCoords(SUSPECT, 0.0, 0.0, 0.0)
end)

h.report('jail')
