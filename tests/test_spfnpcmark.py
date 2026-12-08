# ShortestPathForever_NpcMark: friendly NPC nameplates lent near the journey's NPC and always given back, never saved by
# BetterBlizzPlates; the NPC of a waypoint found by its name and spot in Questie's database.
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (run with -I)
import shared_lua
lua = shared_lua.module_test(sys.argv[1])
shared_lua.fake_frames(lua)
lua.execute(r"""
  COMBAT, INSIDE, ME, PLATES, AT, SAVED = false, false, "Player-1", "0", { 0, 0 }, 0
  function InCombatLockdown() return COMBAT end
  function IsInInstance() return INSIDE end
  function UnitGUID() return ME end
  function UnitFactionGroup() return "Alliance" end
  function UnitPosition() return AT[1], AT[2], 0, 0 end
  function CreateVector2D(x, y) return { x = x, y = y } end
  C_Map = { GetWorldPosFromMapPos = function(map, p) return 0, { x = map * 10000 + p.x * 1000, y = p.y * 1000 } end } -- (a map: 1000 yards)
  BBP = {}
  C_CVar = { GetCVar = function(n) return n == "nameplateShowFriendlyNpcs" and PLATES or nil end,
    SetCVar = function(_, v) if COMBAT then error("blocked") end PLATES = v; if not BBP.CVarTrackingDisabled then SAVED = SAVED + 1 end end }
  NPC = { [1] = { name = "Marshal Dughan", friendlyToFaction = "A", spawns = { [12] = { { 42, 65 } } } },
    [2] = { name = "Stormwind Guard", friendlyToFaction = "A", spawns = { [12] = { { 10, 10 } } } },
    [3] = { name = "Stormwind Guard", friendlyToFaction = "AH", spawns = { [12] = { { 50, 50 }, { 80, 80 } } } },
    [4] = { name = "Hogger", spawns = { [12] = { { 25, 90 } } } }, [5] = { name = "Thrall", friendlyToFaction = "H", spawns = { [12] = { { 30, 30 } } } } }
  for i = 100, 600 do NPC[i] = { name = "Someone " .. i, friendlyToFaction = "A" } end
  local mods = { QuestieDB = { NPCPointers = NPC, QueryNPCSingle = function(id, k) return NPC[id][k] end }, ZoneDB = { GetUiMapIdByAreaId = function(_, a) return a == 12 and 1 or nil end } }
  MasterOptions_Shared.QuestieModule = function(n) return QUESTIE ~= false and mods[n] or nil end
  local function Start(owner, stops) if REFUSE or type(stops) ~= "table" then return false, "invalid" end STOPS = stops; J = { owner = owner, goal = stops[1] }; CHANGED(); return true end
  API = { Estimate = function() end, NavigateRoute = function(o, s, opt) OPTIONS = opt; return Start(o, s) end,
    Navigate = function(o, m, x, y, t) PLAIN = true; return Start(o, { { map = m, x = x, y = y, title = t } }) end,
    Journey = function() if LOADING then return nil, "loading" end if J then return J end return nil, "none" end,
    Subscribe = function(fn) CHANGED = fn end }
  ShortestPathForever = { API = API }
  ShortestPathForeverDB = { npcArrows = true }
  function Go(x, y, title, npc) return API.NavigateRoute("TomTom", { { map = 1, x = x, y = y, title = title, npc = npc } }) end
  function Walk(x, y) AT = { 10000 + x * 1000, y * 1000 }; Run(2) end
  function End() J = nil; CHANGED() end
""")
lua.eval("function(s) return load(s, '=npcmark') end")(shared_lua.module_source(sys.argv[1]))()
E, L, check = lua.eval, lua.execute, shared_lua.Checks()

# before Questie's names are read: a stop that names its NPC
L('Fire("PLAYER_LOGIN"); Walk(0.9, 0.9); Go(0.2, 0.2, "Innkeeper", 77)')
check("far from the NPC: the nameplates stay off", E("PLATES"), "0")
L("Walk(0.2, 0.25)")
check("near: on, and BetterBlizzPlates didn't save it", E("PLATES == '1' and SAVED == 0 and BBP.CVarTrackingDisabled == nil"), True)
L("Walk(0.2, 0.27); KEPT = PLATES; Walk(0.2, 0.3); GONE = PLATES; Walk(0.2, 0.21)")
check("a few steps back: still on; away: off; back: on", E("KEPT .. GONE .. PLATES"), "101")
L("LOADING = true; CHANGED(); KEPT = PLATES; LOADING = false; End()")
check("a new plan loading: as it was; the journey ends: off at once", E("KEPT .. PLATES"), "10")
check("...nothing left in the saved data, no timers going", E("MasterOptionsDB.npcPlatesLent == nil and (Run(3) or #TIMERS == 0)"), True)
L('Run(20)')

# by name and spot
L('Walk(0.42, 0.66); Go(0.42, 0.65, "Marshal Dughan")')
check("a waypoint with an NPC's name: the ID added, marked", E("STOPS[1].npc == 1 and PLATES == '1'"), True)
L('End(); ASKED = { { map = 1, x = 0.5, y = 0.5, title = "Stormwind Guard", hold = true } }; API.NavigateRoute("X", ASKED, { loop = false })')
check("two of one name: the one who stands there; the caller's table untouched, the rest passed on",
      E("STOPS[1].npc == 3 and STOPS[1].hold and ASKED[1].npc == nil and OPTIONS.loop == false"), True)
L('End(); Go(0.42, 0.65, "Marshal Dughan (hand in)")')
check("a note behind the name: found", E("STOPS[1].npc"), 1)
for what, args in (("another spot", '0.9, 0.2, "Marshal Dughan"'), ("a mob to kill", '0.25, 0.9, "Hogger"'),
                   ("the other faction's", '0.3, 0.3, "Thrall"'), ("a place", '0.42, 0.65, "Goldshire"'), ("no title", "0.42, 0.65")):
    L("End(); Go(%s); Walk(STOPS[1].x, STOPS[1].y)" % args)
    check(what + ": no NPC, the nameplates off", E("STOPS[1].npc == nil and PLATES == '0'"), True)
L('End(); Walk(0.42, 0.65); PLAIN = false; API.Navigate("OpenMap", 1, 0.42, 0.65, "Marshal Dughan")')
check("Navigate with an NPC's name: the same", E("STOPS[1].npc == 1 and PLATES == '1' and not PLAIN"), True)
L('End(); API.Navigate("OpenMap", 1, 0.42, 0.65)')
check("...without: as it was", E("PLAIN and PLATES == '0'"), True)
check("what Shortest Path refuses is still refused, with its reason", E("(function() local a, b = API.NavigateRoute('X', nil); return a == false and b end)()"), "invalid")
L('End(); J = { owner = "X", goal = { map = 1, x = 0.42, y = 0.65, title = "Marshal Dughan" } }; CHANGED()')
check("a journey back after a reload: marked by its name", E("PLATES"), "1")
L('J = { owner = "X", goal = { map = 1, x = 0.9, y = 0.9, title = "Marshal Dughan" } }; CHANGED()')
check("the route goes on to its next stop: off", E("PLATES"), "0")

# always given back
L('End(); Go(0.42, 0.65, "Marshal Dughan"); COMBAT = true; End(); KEPT = PLATES; COMBAT = false; Fire("PLAYER_REGEN_ENABLED")')
check("the journey ends in a fight: off after it", E("KEPT .. PLATES"), "10")
L('COMBAT = true; J = nil; Go(0.42, 0.65, "Marshal Dughan"); KEPT = PLATES; COMBAT = false; Fire("PLAYER_REGEN_ENABLED")')
check("near the NPC in a fight: on after it", E("KEPT .. PLATES"), "01")
L('Fire("PLAYER_LOGOUT")')
check("logging out on the way: off", E("PLATES == '0' and MasterOptionsDB.npcPlatesLent == nil"), True)
L('Fire("PLAYER_REGEN_ENABLED"); CRASH = PLATES; J = nil; ME = "Player-2"; Fire("PLAYER_LOGIN"); OTHER = PLATES; ME = "Player-1"; Fire("PLAYER_LOGIN")')
check("the game closed while lent: off at that character's next login, another's left alone", E("CRASH .. OTHER .. PLATES"), "110")
L('End(); Run(20); Go(0.42, 0.65, "Marshal Dughan"); PLATES = "0"; Run(3)')
check("you turn them off meanwhile: they stay off", E("PLATES == '0' and MasterOptionsDB.npcPlatesLent == nil"), True)
L('End(); Go(0.42, 0.65, "Marshal Dughan"); PLATES = "0"; Fire("PLAYER_ENTERING_WORLD"); Run(5)')
check("a loading screen turned them off (BetterBlizzPlates): on again", E("PLATES"), "1")
L('End(); PLATES = "1"; Go(0.42, 0.65, "Marshal Dughan"); Run(3); End()')
check("on anyway: never touched", E("PLATES == '1' and MasterOptionsDB.npcPlatesLent == nil"), True)
L('PLATES = "0"; ShortestPathForeverDB.npcArrows = false; Go(0.42, 0.65, "Marshal Dughan"); Run(3); OFF = PLATES; ShortestPathForeverDB.npcArrows = true; INSIDE = true; Run(3)')
check("Shortest Path's arrows off, or in an instance: nothing lent", E("OFF .. PLATES"), "00")
check("never saved by BetterBlizzPlates; no errors", E("SAVED + ERRS"), 0)
check.done()
