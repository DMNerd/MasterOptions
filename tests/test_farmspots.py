# FarmLog_Spots: where you are while a FarmLog session runs, kept for its zone when FarmLog adds the session there (not on a
# reset, not paused, not flying); the spot (the square you were in most); /mo farm: FarmLog's zones by gold an hour, [Go].
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (run with -I)
import shared_lua as sl
path = sys.argv[1]
Checks, module_source, lua = sl.Checks, sl.module_source, sl.module_test(path)
sl.fake_frames(lua)
lua.execute(r'''
  SAID, MAP, X, Y, TAXI, NOW = {}, 1429, 0.5, 0.5, false, 1000
  function print(s) SAID[#SAID + 1] = s end
  function Said(s) for _, l in ipairs(SAID) do if l:find(s, 1, true) then return true end end return false end
  function UnitName() return "Me", "" end
  function GetRealmName() return "" end
  function UnitOnTaxi() return TAXI end
  function IsInInstance() return false end
  C_Map = { GetBestMapForUnit = function() return MAP end,
    GetPlayerMapPosition = function() return { GetXY = function() return X, Y end } end }
  C_Item = { GetItemInfo = function(id) if id == 2589 then return "Linen Cloth", nil, 1, 1, 1, "", "", 20, "", 0, 13 end end }
  FarmLogCharDB = { zones = {} }
  function StartFarm() FarmLogCharDB.current = { started = NOW, runSince = NOW, zone = ZONE, items = {}, money = 0 } end
  function StopFarm(t, money, items)
    local z = FarmLogCharDB.zones[ZONE] or { time = 0, sessions = 0, money = 0, items = {} }
    FarmLogCharDB.zones[ZONE] = z
    z.time, z.sessions, z.money, z.last = z.time + t, z.sessions + 1, z.money + money, NOW
    for id, n in pairs(items or {}) do z.items[id] = (z.items[id] or 0) + n end
    FarmLogCharDB.current = nil end
  function At(x, y) X, Y = x, y; M.Look() end
  FakePath(function() return 60 end)
  local commands = FakeCommands()
  function Cmd(rest) SAID = {}; commands.farm(rest) end
''')
lua.execute("MasterOptionsDB = {}")
lua.eval("function(s) return load(s, '=farmspots') end")(module_source(path))("MasterOptions_FarmLog_Spots")
E, L, check = lua.eval, lua.execute, Checks()
L('M = MasterOptions_FarmSpots; Fire("PLAYER_LOGIN")')

L("Cmd('')")
check("no farming yet: said", E('Said("no farming yet")'), True)
L("ZONE = 'Elwynn Forest'; StartFarm(); At(0.31, 0.62); At(0.32, 0.63); At(0.33, 0.61); At(0.80, 0.20)")
L("TAXI = true; At(0.9, 0.9); TAXI = false; FarmLogCharDB.current.runSince = nil; At(0.1, 0.1); FarmLogCharDB.current.runSince = NOW")
check("a running session: where you are noted (not flying, not paused)", E("#MasterOptionsDB.farmSpots['Me-'].session.places"), 4)
L("NOW = NOW + 3600; StopFarm(3600, 10000, { [2589] = 100 }); M.Look()")
check("stopped, added to its zone: kept for the zone", E("#MasterOptionsDB.farmSpots['Me-'].zones['Elwynn Forest']"), 4)
spot = E("M.Spot(MasterOptionsDB.farmSpots['Me-'].zones['Elwynn Forest'])")
check("the spot: the middle of the square you were in most", (spot.map, round(spot.x, 3), round(spot.y, 3)), (1429, 0.32, 0.62))
L("ZONE = 'Westfall'; StartFarm(); At(0.5, 0.5); NOW = NOW + 10; StartFarm(); M.Look()")
check("a reset (a new session, the zone not added to): the places dropped, the new one's begun", E("MasterOptionsDB.farmSpots['Me-'].zones['Westfall'] == nil and #MasterOptionsDB.farmSpots['Me-'].session.places"), 1)
L("At(0.6, 0.6); NOW = NOW + 1800; StopFarm(1800, 50000); M.Look()")
L("FarmLogCharDB.zones['Duskwood'] = { time = 30, money = 99999, items = {} }")
L("Cmd('')")
check("/mo farm: most gold an hour first; under a minute left out", (E('Said("1. Westfall")'), E('Said("2. Elwynn Forest")'), E('Said("Duskwood")')), (True, True, False))
check("...Elwynn: its money and items at the vendor price (1g + 100 x 13c), an hour", E('Said("Elwynn Forest: 1g 13s 0c an hour (1 session, 1 h 00 min)")'), True)
check("...a [Go] link where there's a spot", E('Said("|Haddon:MasterOptions:farm:2|h[Go]")'), True)
L("Cmd('2')")
check("go: a Shortest Path journey to the spot", E("ROUTE and ROUTE[1].map == 1429 and math.abs(ROUTE[1].x - 0.32) < 0.001 and ROUTE[1].title"), "Farming: Elwynn Forest")
L("ROUTE = nil; SUBS = MENU.farm.items(); SUBS[2].run()")
check("the minimap button's menu: the zones with a spot, gold an hour, each the way there",
      E("SUBS[2].text .. ' > ' .. ROUTE[1].title"), "Elwynn Forest (1g 13s 0c an hour) > Farming: Elwynn Forest")
check("no errors", E("ERRS"), 0)
check.done()
