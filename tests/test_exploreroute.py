# OpenMap_ExploreRoute: which places of the zone are unexplored (the game's pieces, the same a few px off, the ground there,
# the achievement's list, another character's achievement), the zone around a city, the journey and its order, a place
# explored taken off it, fights, its end, the menu's switch.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (run with -I)
from shared_lua import Checks, fake_frames, module_source, module_test
path = sys.argv[1]
lua = module_test(path)
fake_frames(lua)
lua.execute(r'''
  SAID, COMBAT, MAP = {}, false, 10
  function print(s) SAID[#SAID + 1] = s end
  function Said(s) for _, l in ipairs(SAID) do if l:find(s, 1, true) then return true end end return false end
  function InCombatLockdown() return COMBAT end
  AREAS = { [1] = "Crossroads", [2] = "Ratchet", [3] = "Far Watch", [4] = "Dry Hills", [5] = "Fray Island" }
  C_Map = { GetBestMapForUnit = function() return MAP end, GetAreaInfo = function(a) return AREAS[a] end,
            GetMapInfo = function(m) return ({ [10] = { name = "The Barrens", parentMapID = 1 }, [11] = { name = "A City", parentMapID = 10 },
              [1] = { name = "Kalimdor", parentMapID = 0 }, [20] = { name = "Elsewhere", parentMapID = 1 } })[m] end }
  OpenMap = { MapExplore = { achievements = { [750] = { 10, 100 } }, pieces = { [100] = {
    ["50:50:100:0"] = { 750, { 1 }, 0.1, 0.5 }, ["50:50:200:0"] = { 750, { 2 }, 0.2, 0.5 }, ["50:50:300:0"] = { 750, { 3 }, 0.3, 0.5 },
    ["50:50:400:0"] = { 750, { 4 }, 0.4, 0.5 }, ["50:50:500:0"] = { 750, { 5 }, 0.5, 0.5, indoor = true } } } } }
  OpenMapAPI = { RegisterMenuToggle = function(_, spec) TOGGLE = spec end, RefreshMenuToggles = function() end }
  TEX, GROUND, CRIT, COMPLETED, MINE = {}, {}, {}, false, true
  function Tex(w, x) TEX[#TEX + 1] = { textureWidth = w, textureHeight = 50, offsetX = x, offsetY = 0 } end
  C_MapExplorationInfo = { GetExploredMapTextures = function() return TEX end, GetExploredAreaIDsAtPosition = function(_, v) return GROUND[v.x] end }
  function CreateVector2D(x, y) return { x = x, y = y } end
  function GetAchievementInfo(id) return id, "Explore The Barrens", 10, COMPLETED, nil, nil, nil, "", 0, 0, "", false, MINE end
  function GetAchievementNumCriteria() return 5 end
  function GetAchievementCriteriaInfo(_, i) return AREAS[i], 0, CRIT[i] or false end
  -- Shortest Path: you at 0.32, a straight line
  ROUTE, AT, NOWAY, SENT, WHY = nil, 1, {}, 0, nil
  ShortestPathForever = { API = {
    Estimate = function(m1, x1, _, _, x2) if NOWAY[x2] then return nil, "unreachable" end return 1000 * math.abs((m1 == "player" and 0.32 or x1) - x2) end,
    NavigateRoute = function(owner, stops) if COMBAT then return false end ROUTE, OWNER, AT, SENT = stops, owner, 1, SENT + 1; return true end,
    CurrentStop = function(owner) return ROUTE and owner == OWNER and AT or nil end, Ended = function() return WHY end,
    Cancel = function(owner) local had = ROUTE ~= nil and owner == OWNER; ROUTE = nil; return had end } }
  local registered = {}
  MasterOptions_Modules = { RegisterCommand = function(w, fn) registered[w] = fn end }
  function Cmd(rest) SAID = {}; registered.explore(rest); Run(500) end
  function Order() local t = {} for _, s in ipairs(ROUTE or {}) do t[#t + 1] = s.title end return table.concat(t, ", ") end
  function Left() local map, ach, pieces = M.Zone() local t = {} for _, p in ipairs((M.Unexplored(map, ach, pieces))) do t[#t + 1] = p.title end return table.concat(t, ", ") end
''')
lua.eval("function(s) return load(s, '=exploreroute') end")(module_source(path))("MasterOptions_OpenMap_ExploreRoute")
E, L, check = lua.eval, lua.execute, Checks()
L('M = MasterOptions_ExploreRoute; Fire("PLAYER_LOGIN")')

check("nothing explored: every place", E("Left()"), "Crossroads, Ratchet, Far Watch, Dry Hills, Fray Island")
L("Tex(50, 100); Tex(70, 203)")
check("explored: the game's piece, or one of another size a few px off", E("Left()"), "Far Watch, Dry Hills, Fray Island")
L("GROUND[0.3] = { 99, 3 }; CRIT[4] = true")
check("...the ground there, the achievement's list", E("Left()"), "Fray Island")
L("COMPLETED, MINE = true, false")
check("another character's achievement: its list says nothing of yours", E("Left()"), "Dry Hills, Fray Island")
L("MINE = true")
check("your own: all explored", E("Left()"), "")
L('Cmd("")')
check("...said, no journey", E('ROUTE == nil and Said("The Barrens is explored: all 5 places")'), True)

L("TEX, GROUND, CRIT, COMPLETED = {}, {}, {}, false; MAP = 20; Cmd('')")
check("a zone with no such achievement: said", E('ROUTE == nil and Said("nothing to explore")'), True)
L("MAP = 11; Cmd('')")
check("in a city: the zone around it, the shortest order from where you are", E("Order()"), "Dry Hills, Fray Island, Far Watch, Ratchet, Crossroads")
check("...each on the zone's map; the menu's switch is on", E("ROUTE[1].map == 10 and #ROUTE == 5 and TOGGLE.get() == true"), True)
check("...said", E('Said("exploring The Barrens: 5 places left") and Said("of travel")'), True)

L('FIRST = ROUTE[1]; SENT = 0; Fire("ZONE_CHANGED"); Run(5)')
check("nothing new explored: the journey left alone", E("SENT"), 0)
L('Tex(50, FIRST.x * 1000); Fire("MAP_EXPLORATION_UPDATED"); Run(5)')
check("the first explored at its edge: on to the next", E("SENT == 1 and #ROUTE == 4 and ROUTE[1].title ~= FIRST.title"), True)
L('AT, P = 2, ROUTE[1]; Tex(50, P.x * 1000); Fire("MAP_EXPLORATION_UPDATED"); Run(5)')
check("one Shortest Path has passed already: left alone", E("SENT"), 1)
L('COMBAT = true; Tex(50, ROUTE[2].x * 1000); Fire("MAP_EXPLORATION_UPDATED"); Run(5); HELD = SENT; COMBAT = false; Fire("PLAYER_REGEN_ENABLED"); Run(5)')
check("in a fight: after it", E("HELD == 1 and SENT == 2 and #ROUTE == 2"), True)
L('SAID = {}; for _, s in ipairs(ROUTE) do Tex(50, s.x * 1000) end; Fire("MAP_EXPLORATION_UPDATED"); Run(5)')
check("the last: the journey ends, said; the switch off", E('ROUTE == nil and Said("is explored: all 5 places") and TOGGLE.get() == false'), True)

L("TEX = {}; NOWAY[0.5] = true; Cmd('')")
check("no way to one: left out and named", E('#ROUTE == 4 and Said("No way found to: Fray Island")'), True)
L('SAID = {}; for _, s in ipairs(ROUTE) do Tex(50, s.x * 1000) end; Fire("MAP_EXPLORATION_UPDATED"); Run(5)')
check("...and named at the end", E('ROUTE == nil and Said("4 of 5 places explored. Still to go: Fray Island")'), True)
L("NOWAY, TEX = {}, {}; Cmd(''); SAID = {}; ROUTE, WHY = nil, 'replaced'; Fire('ZONE_CHANGED'); Run(5)")
check("another journey in its place: nothing said, not taken back", E("#SAID == 0 and ROUTE == nil"), True)
L("TOGGLE.set(true); Run(500); HAD = ROUTE ~= nil; TOGGLE.set(false)")
check("the menu's switch starts and stops it", E("HAD and ROUTE == nil"), True)
L("OpenMap.MapExplore = nil; Cmd('')")
check("an OpenMap without the list: said", E('Said("no list of places")'), True)
check("no errors", E("ERRS"), 0)
check.done()
