# ShortestPathForever_OpenMapFlightmap: the journey's next flight shown on OpenMap Flightmap's map as if pointed at, back
# after pointing elsewhere, only from this flight master, both ends in view. The fake map keeps the real one's calls.
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (run with -I)
import shared_lua
from shared_lua import module_source, Checks
lua = shared_lua.module_test(sys.argv[1])
shared_lua.fake_frames(lua)
lua.execute(r"""
  function hooksecurefunc(t, name, fn) local was = t[name]; t[name] = function(...) was(...); fn(...) end end
  ShortestPathForeverDB = { taxiRoute = true }
  OpenMapAPI = { WorldFromMap = function(map, x, y) if map == 1 then return x, y end end }
  ShortestPathForever = { API = { Estimate = function() end, NavigateRoute = function() end,
    Journey = function() if LEGS then return { legs = LEGS } end return nil, "none" end,
    Subscribe = function(fn) CHANGED = fn end } }
  POINTS = { { "SW", 0.5, 0.5, "CURRENT" }, { "Westfall", 0.45, 0.55, "REACHABLE" }, { "Menethil", 0.5, 0.1, "REACHABLE" }, { "Nowhere", 0.8, 0.8, "DISTANT" } }
  local pins, nodes, hovered = {}, {}, nil
  function Shown() return hovered and hovered.name or nil end
  local function Pin(n) local p = { node = n, s = {} }
    function p:HookScript(k, fn) local was = self.s[k]; self.s[k] = function(me) was(me); fn(me) end end
    p.s.OnEnter = function(me) hovered = me.node end
    p.s.OnLeave = function(me) if hovered == me.node then hovered = nil end end
    return p end
  TM = {}
  function TM.SetExternalHoveredNode(n) hovered = n end
  function TM.FindNearestFlightNode(u, v) local best, d
    for _, n in ipairs(nodes) do local e = (n.u - u) ^ 2 + (n.v - v) ^ 2
      if n.state ~= "DISTANT" and (not d or e < d) then best, d = n, e end end return best end
  function TM.RebuildPins() for i, n in ipairs(nodes) do pins[i] = pins[i] or Pin(n); pins[i].node = n end; DUNGEON = TM.SetExternalHoveredNode end
  function TM.ZoomToRect(l, r, t, b) RECT = { l, r, t, b } end
  function TM.OnTaxiOpened() nodes = {}; for i, p in ipairs(POINTS) do nodes[i] = { name = p[1], u = p[2], v = p[3], state = p[4] } end; TM.RebuildPins() end
  function TM.OnTaxiClosed() hovered = nil end
  STBU_OpenMapFlightmap = { TaxiMap = TM, Config = { Get = function() return CONTINENT end },
    MapEngine = { PinRoot = function() return { GetChildren = function() return table.unpack(pins) end } end } }
  function Point(i) pins[i].s.OnEnter(pins[i]) end
  function Leave(i) pins[i].s.OnLeave(pins[i]) end
  function Open() RECT = nil; TM.OnTaxiOpened() end
  function At(i) return { map = 1, x = POINTS[i][2] + 0.001, y = POINTS[i][3] - 0.001 } end
  function Fly(a, b) return { mode = "flight", from = At(a), to = At(b) } end
  WALK = { mode = "walk" }
""")
lua.eval("function(s) return load(s, '=flightmap') end")(module_source(sys.argv[1]))()
E, L, check = lua.eval, lua.execute, Checks()
L("Open()")
check("no journey: the map as it was", E("Shown() == nil and RECT == nil"), True)
L("Point(2); Leave(2)")
check("...pointing and leaving too", E("Shown()"), None)
L("TM.OnTaxiClosed(); LEGS = { WALK, Fly(1, 3), WALK }; Open()")
check("the flight after the walk to the flight master: shown", E("Shown()"), "Menethil")
check("...both ends in view, with room around", E("RECT[1] < 0.5 and RECT[2] > 0.5 and RECT[3] <= 0.1 and RECT[4] >= 0.5"), True)
L("Point(2); OTHER = Shown(); Leave(2)")
check("pointing at another: that one, then the journey's again", E("OTHER == 'Westfall' and Shown()"), "Menethil")
L("Point(3); Leave(3)")
check("...at the journey's own too", E("Shown()"), "Menethil")
L("DUNGEON({ name = 'near a dungeon' }); OTHER = Shown(); DUNGEON(nil)")
check("pointing at a dungeon: its flight point, then the journey's again", E("OTHER == 'near a dungeon' and Shown()"), "Menethil")
L("Point(2); LEGS = { Fly(1, 2) }; LEGS[1].to = At(3); CHANGED(); OTHER = Shown(); Leave(2); LEGS = { Fly(1, 2) }; CHANGED()")
check("the journey changes while it's open: shown, not while you point elsewhere", E("OTHER == 'Westfall' and Shown()"), "Westfall")
L("TM.RebuildPins()")
check("its pins made anew (a search): still shown", E("Shown()"), "Westfall")
L("LEGS = nil; CHANGED()")
check("the journey ends: nothing shown", E("Shown()"), None)
L("TM.OnTaxiClosed(); LEGS = { Fly(1, 3) }; CHANGED()")
check("the map closed: nothing done", E("Shown()"), None)
for name, setup in (("a flight from another flight master", "LEGS = { Fly(2, 3) }"), ("to one you don't have", "LEGS = { Fly(1, 4) }"),
                    ("the flight two steps on", "LEGS = { WALK, WALK, Fly(1, 3) }"), ("an end it can't place", "LEGS = { Fly(1, 3) }; LEGS[1].to = nil"),
                    ("Shortest Path's setting off", "LEGS = { Fly(1, 3) }; ShortestPathForeverDB.taxiRoute = false")):
    L("TM.OnTaxiClosed(); %s; Open()" % setup)
    check(name + ": not shown", E("Shown() == nil and RECT == nil"), True)
L("ShortestPathForeverDB.taxiRoute = nil; CONTINENT = true; LEGS = { Fly(1, 3) }; TM.OnTaxiClosed(); Open()")
check("opening on the whole continent: shown, the zoom left alone", E("Shown() == 'Menethil' and RECT == nil"), True)
L("TM.ZoomToRect = nil")
lua.eval("function(s) return load(s, '=flightmap') end")(module_source(sys.argv[1]))()
check("a version without what's needed: left alone; no errors", E("ERRS"), 0)
check.done()
