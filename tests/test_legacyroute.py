# LegacyForever_Route: one Shortest Path journey through the zone's unfinished Legacy objectives with a place, the shortest
# order; one done off it, the next five joining it, the end; placeless ones counted; loading; the menu's switch.
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (run with -I)
import shared_lua
path = sys.argv[1]
lua = shared_lua.module_test(path)
shared_lua.fake_frames(lua)
Checks, module_source = shared_lua.Checks, shared_lua.module_source
lua.execute(r'''
  SAID, COMBAT, READY = {}, false, true
  function print(s) SAID[#SAID + 1] = s end
  function Said(s) for _, l in ipairs(SAID) do if l:find(s, 1, true) then return true end end return false end
  function InCombatLockdown() return COMBAT end
  -- Legacy Forever: the zone's objectives (x; nil: no place), five at a time
  OBJ = {}
  for i, x in ipairs({ 0.1, 0.5, false, 0.3, 0.9, 0.7, 0.2 }) do OBJ[i] = { key = "1:" .. i, x = x or nil, text = "Obj" .. i } end
  function Done(i) for k, o in ipairs(OBJ) do if o.key == "1:" .. i then table.remove(OBJ, k) end end; SUB({ targets = true }); Run(500) end
  LegacyForever = { API = {
    ZoneSummary = function() if not READY then return nil, "loading" end return { map = 1429, name = "Elwynn Forest" } end,
    Targets = function(map, limit)
      if not READY then return nil, "loading" end
      local t = {}
      for i = 1, math.min(limit, #OBJ) do local o = OBJ[i]
        t[i] = { key = o.key, text = o.text, achievementName = "Legacy", place = o.x and { map = map, x = o.x, y = 0.5 } or nil } end
      return t end,
    Subscribe = function(fn) SUB = fn; return function() end end } }
  OpenMapAPI = { RegisterMenuToggle = function(_, spec) TOGGLE = spec end, RefreshMenuToggles = function() end }
  -- Shortest Path: you at 0.32, a straight line
  FakePath(function(m1, x1, _, _, x2) return 1000 * math.abs((m1 == "player" and 0.32 or x1) - x2) end)
  local commands = FakeCommands()
  function Cmd(rest) SAID = {}; commands.legacy(rest); Run(500) end
  function Order() local t = {} for _, s in ipairs(ROUTE or {}) do t[#t + 1] = s.title end return table.concat(t, ", ") end
''')
lua.eval("function(s) return load(s, '=legacyroute') end")(module_source(path))("MasterOptions_LegacyForever_Route")
E, L, check = lua.eval, lua.execute, Checks()
L('Fire("PLAYER_LOGIN")')

L("READY = false; Cmd('')")
check("Legacy Forever loading: said, no journey", E('ROUTE == nil and Said("still loading")'), True)
L("READY = true; Cmd('')")
check("the first five's placed ones, shortest order from you", E("Order()"), "Obj4, Obj1, Obj2, Obj5")
check("...on the zone's map; said, with the one with no place counted; the menu's switch on",
      E('ROUTE[1].map == 1429 and Said("Legacy in Elwynn Forest: 4 objectives on the way") and Said("1 more needs no place") and TOGGLE.get()'), True)
L("SENT = 0; Done(1)")
check("one done (not the first): off the way; the sixth joins it, planned again", E("Order()"), "Obj4, Obj2, Obj6, Obj5")
check("...said as more", E('SENT == 1 and Said("more Legacy in Elwynn Forest")'), True)
L("SENT = 0; Done(4)")
check("the first done: on to the next; the seventh joins", E("SENT == 1 and Order()"), "Obj7, Obj2, Obj6, Obj5")
L("COMBAT = true; Done(7); HELD = SENT; COMBAT = false; Fire('PLAYER_REGEN_ENABLED'); Run(500)")
check("in a fight: after it", E("HELD == 1 and SENT == 2 and Order()"), "Obj2, Obj6, Obj5")
L("SAID = {}; Done(2); Done(6); Done(5)")
check("all with a place done: ends, said; the switch off", E('ROUTE == nil and Said("every objective with a place done") and not TOGGLE.get()'), True)
L("Cmd('')")
check("only placeless ones left: said, no journey", E('ROUTE == nil and Said("no Legacy objectives with a place left") and Said("1 more needs no place")'), True)
L("OBJ[2] = { key = '1:9', x = 0.4, text = 'Obj9' }; Cmd(''); SAID = {}; ROUTE, WHY = nil, 'replaced'; SUB({ targets = true }); Run(5)")
check("another journey in its place: nothing said, not taken back", E("#SAID == 0 and ROUTE == nil"), True)
L("TOGGLE.set(true); Run(500); HAD = ROUTE ~= nil; TOGGLE.set(false)")
check("the menu's switch starts and stops it", E("HAD and ROUTE == nil"), True)
L("MENU.legacy.run(); Run(500); HAD = MENU.legacy.on(); MENU.legacy.stop()")
check("the minimap button's menu: ticked while under way, starts and stops it", E("HAD and ROUTE == nil and not MENU.legacy.on()"), True)
check("no errors", E("ERRS"), 0)
check.done()
