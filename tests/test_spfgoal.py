# ShortestPathForever_OpenMapMiniMap: SPF's minimap goal texture (made on Minimap itself) ignores the parent's
# alpha once SPF creates it - possibly well after login. And at OpenMap_MiniMap's far zoom the route covers its whole map.
import sys
from lupa import LuaRuntime
import os as _os
sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))  # (run with -I)
from shared_lua import load_shared
src = open(sys.argv[1], encoding="utf-8").read()
STUBS = r'''
  FRAMES, TM = {}, {}
  C_Timer = { After = function(d, fn) TM[#TM + 1] = fn end }
  function RunTimers() local t = TM; TM = {}; for _, fn in ipairs(t) do fn() end end
  function CreateFrame() local f = { ev = {}, SetScript = function(self, k, fn) self[k] = fn end,
    RegisterEvent = function(self, e) self.ev[e] = true end }; FRAMES[#FRAMES + 1] = f; return f end
  function Fire(e) for _, f in ipairs(FRAMES) do if f.ev[e] and f.OnEvent then f.OnEvent(f, e) end end end
  function Tick(dt) for _, f in ipairs(FRAMES) do if f.OnUpdate then f.OnUpdate(f, dt) end end end
  function hooksecurefunc(t, k, fn) local o = t[k]; t[k] = function(...) local r = o(...); fn(...); return r end end
  -- the minimap (OpenMap shrinks it at far zoom) and OpenMap's map frame, found by its border frame
  local function Sized(w) return { w = w, GetWidth = function(self) return self.w end, IsShown = function() return true end } end
  EDGE = { lines = { 1, 2, 3, 4 }, texture = {} }
  BODY = Sized(200); BODY.GetChildren = function() return EDGE end
  Minimap = Sized(200)
  Minimap.GetParent = function() return { GetChildren = function() return BODY end } end
  Minimap.HookScript = function(self, k, fn) self[k] = fn end
  function Resize(w) Minimap.w = w; if Minimap.OnSizeChanged then Minimap.OnSizeChanged(Minimap) end end
  C_Minimap = { GetViewRadius = function() return 233 end }
  CVAR = "0"; GetCVar = function() return CVAR end; GetPlayerFacing = function() return 1.5 end
  MasterOptions_ReportError = function(_, where, err) REPORTED = tostring(where) .. ": " .. tostring(err) end
  function MakeRoute()
    WOKEN = 0
    ShortestPathForeverMinimapRoute = { usesForeverMinimapView = true, on = Minimap, IsShown = function() return true end,
      ClearAllPoints = function(self) self.on = nil end, SetAllPoints = function(self, f) self.on = f end,
      GetScript = function() return function() WOKEN = WOKEN + 1 end end }
    ROUTE = ShortestPathForeverMinimapRoute
  end
  function MakeGoal()
    local goal = { ignore = false }
    function goal:SetIgnoreParentAlpha(v) self.ignore = v; CALLS = (CALLS or 0) + 1 end
    ShortestPathForeverMinimapRoute = { Goal = goal, SetIgnoreParentAlpha = function(self, v) self.ignore = v end }
    return goal
  end
'''
def runtime(with_api, before=""):
    lua = LuaRuntime()
    load_shared(lua, sys.argv[1])
    lua.execute("function MasterOptions_Module(name, needs, body) body('MasterOptions_' .. name) end")
    lua.execute(STUBS)
    if with_api:
        lua.execute("SUBS = {}; ShortestPathForever = { API = { Subscribe = function(fn) SUBS[#SUBS + 1] = fn end } }"
                    "; function Journey() for _, fn in ipairs(SUBS) do fn() end end")
    lua.execute(before)
    lua.eval("function(s) return load(s, '=p') end")(src)("MasterOptions_ShortestPathForever_OpenMapMiniMap")
    return lua

res = {}
# ShortestPathForever's API there: looked for at login and when a journey starts - no polling
lua = runtime(True)
L, E = lua.execute, lua.eval
L('Fire("PLAYER_LOGIN"); RunTimers(); Tick(5)')
res["with SPF's API: no goal yet, nothing polled, no error"] = E("CALLS == nil")
L('GOAL = MakeGoal(); Journey()')
res["a journey starts (the goal is made): it ignores the minimap's alpha"] = E("GOAL.ignore == true")
L('Journey(); Tick(5)')
res["...once"] = E("CALLS == 1")
# without the API (an older ShortestPathForever): once a second until the goal is there
lua = runtime(False)
L, E = lua.execute, lua.eval
L('Tick(1); Tick(1)')
res["no SPF frame yet: nothing happens, no error"] = E("CALLS == nil")
L('GOAL = MakeGoal(); Tick(0.5)')
res["checks only once a second"] = E("GOAL.ignore == false")
L('Tick(0.6)')
res["goal made later: ignores the minimap's alpha"] = E("GOAL.ignore == true")
L('Tick(1); Tick(1)')
res["then stops looking"] = E("CALLS == 1")

L('ShortestPathForeverMinimapRoute:SetIgnoreParentAlpha(false)')
res["OpenMap_MiniMap hides the route while you drag the map: the goal hides with it"] = E("GOAL.ignore == false")
L('ShortestPathForeverMinimapRoute:SetIgnoreParentAlpha(true)')
res["...and shows again with it"] = E("GOAL.ignore == true")
# the far zoom: the minimap a disc on OpenMap's bigger map
lua = runtime(True)
L, E = lua.execute, lua.eval
L('Resize(100); MakeRoute(); Resize(200)')
res["no route yet, then the game's own zooms: the route stays on the minimap"] = E("ROUTE.on == Minimap and ForeverMinimap.routeView() == nil")
L('Resize(50); R, F = ForeverMinimap.routeView()')
res["zoomed far out: the route covers OpenMap's whole map"] = E("ROUTE.on == BODY")
res["...and is drawn for the yards it shows, north up"] = E("R == 932 and F == 0")
res["...at once"] = E("WOKEN > 0")
L('Resize(9); R = ForeverMinimap.routeView()')
res["the furthest zooms too"] = E("ROUTE.on == BODY and math.abs(R - 233 * 200 / 9) < 0.01")
L('CVAR = "1"; R, F = ForeverMinimap.routeView()')
res["with Rotate Minimap: turned with you"] = E("F == 1.5")
L('Resize(1)')
res["the map dragged (the minimap a dot): back on the minimap"] = E("ROUTE.on == Minimap and ForeverMinimap.routeView() == nil")
L('Resize(50); Resize(200)')
res["zoomed back in: back on the minimap"] = E("ROUTE.on == Minimap and ForeverMinimap.routeView() == nil")
L('ROUTE.usesForeverMinimapView = nil; Resize(50)')
res["a Shortest Path that doesn't ask for the yards: left as it is"] = E("ROUTE.on == Minimap and ForeverMinimap.routeView() == nil")
res["no errors"] = E("REPORTED == nil")
lua = runtime(True, "THEIRS = {}; ForeverMinimap = THEIRS")
L, E = lua.execute, lua.eval
L('MakeRoute(); Resize(50)')
res["the addon ForeverMinimap there: left alone"] = E("ForeverMinimap == THEIRS and THEIRS.routeView == nil and ROUTE.on == Minimap")
for k, v in res.items():
    print(("ok   " if v else "FAIL ") + k)
print("ERRORS:", sum(1 for v in res.values() if not v))
