# CraftersJournal_Keep: what Crafter's Journal's started routes (the whole route, from your skill) and shopping lists
# need, read from its addon table - kept a while, worked out again at a vendor; an error inside it is left out, not thrown.
import sys
import os as _os, sys as _sys; _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))  # (run with -I)
from shared_lua import module_test; lua = module_test(_sys.argv[1])
from shared_lua import fake_frames; fake_frames(lua)
from shared_lua import Checks; check = Checks()
lua.execute(r'''
  NOW = 100
  function GetTime() return NOW end
  ERRS = 0
  function MasterOptions_ReportError() ERRS = ERRS + 1 end
  ROUTES = 0
  CraftersJournal = {
    PROFESSIONS = { { key = "Tailoring" }, { key = "Cooking" }, { key = "Leatherworking" } },
    Data = { Tailoring = { skillLine = 197 }, Cooking = { skillLine = 185 }, Leatherworking = { skillLine = 165 } },
    -- Leatherworking: not started, its route open in Crafter's Journal (lastRoute) and worked out (CachedPlan);
    -- Cooking: a route open too, but not a profession you have
    db = { prof = { Leatherworking = { lastRoute = { reached = 225 } }, Cooking = { lastRoute = {} } } },
    ProfessionTarget = function(self, key) return 225 end,
    CachedPlan = function(self, key, from, to, cap) if key == "Leatherworking" and from == 177 and to == 225 then return { prof = key } end end,
    RouteLock = function(self, key) return key == "Tailoring" and { started = 1 } or nil end,
    LockedPlan = function(self, key) return { prof = key } end,
    GetProfessionSkill = function(self, line) if line == 197 then return 50, 75 elseif line == 165 then return 177, 225 end end,
    Planner = { RouteNeed = function(key, plan, level, opts)
      if key == "Leatherworking" then return level == 177 and opts.keep == true and { [4234] = { need = 60 } } or {} end
      ROUTES = ROUTES + 1
      if opts.keep ~= true or level ~= 50 then return {} end
      return { [2589] = { need = 40 }, [2320] = { need = 0 } } end },
    Shopping = { Lists = function() return { { title = "Earn money", items = { { itemID = 2592, need = 5 }, { itemID = 2589, need = 2 } } } } end },
  }
''')
lua.eval("function(s) return load(s, '=p') end")(open(sys.argv[1], encoding="utf-8").read())("MasterOptions_CraftersJournal_Keep")
E, L = lua.eval, lua.execute
K = "MasterOptions_CraftersJournalKeep"
check("a started route's material needed (the whole route, from your skill)", E(K + ".IsNeeded(2589)"), True)
check("...how many: the route's and the shopping list's", E(K + ".Need(2589)"), 42)
check("...why", E(K + ".Why(2589)"), "your Tailoring route in Crafter's Journal")
check("a shopping list's material needed, its list named", (E(K + ".IsNeeded(2592)"), E(K + ".Why(2592)")), (True, 'your shopping list "Earn money"'))
check("none left to make (0): not needed; something else: not needed", (E(K + ".IsNeeded(2320)"), E(K + ".IsNeeded(4306)")), (False, False))
check("a profession without a started route isn't worked out", E("ROUTES"), 1)
check("a route not started but open in a profession you have (what you level by): needed, said so",
      (E(K + ".Need(4234)"), E(K + ".Why(4234)")), (60, "your Leatherworking route in Crafter's Journal (not started)"))
L(K + '.IsNeeded(2589); NOW = NOW + 10; ' + K + '.IsNeeded(2592)')
check("asked again soon: the same answer, not worked out again", E("ROUTES"), 1)
L('NOW = NOW + 31; ' + K + '.IsNeeded(2589)')
check("after a while: worked out again", E("ROUTES"), 2)
L('Fire("MERCHANT_SHOW"); ' + K + '.IsNeeded(2589)')
check("at a vendor: worked out again at once", E("ROUTES"), 3)
# a route's saved shopping list: the route's own materials, not counted twice; gone once the route is done
L("""OLD = CraftersJournal.Shopping.Lists
  CraftersJournal.Shopping.Lists = function() return { { kind = "route", key = "Tailoring", title = "Tailoring 1-75", items = { { itemID = 2589, need = 40 } } },
    { kind = "route", key = "Alchemy", title = "Alchemy", items = { { itemID = 765, need = 9 } } }, { kind = "route", key = "Done", title = "Done", items = { { itemID = 3371, need = 9 } } } } end
  CraftersJournal.Shopping.RouteDone = function(key) return key == "Done" end""")
L(K + ".Refresh()")
check("a route's saved list beside the route: counted once; another route's list counted, a finished one's not",
      (E(K + ".Need(2589)"), E(K + ".Need(765)"), E(K + ".Need(3371)")), (40, 9, 0))
L("CraftersJournal.Shopping.Lists = OLD; " + K + ".Refresh()")
# the Earn money batch you started (0.77.0): 4 of 10 robes left, each 3 bolts (2 made on the way, 1 had already) and a
# thread; a bolt takes 4 cloth. 2 bolts carried
L('''
  RECIPES = { [900] = { r = { { 14048, 3 }, { 14341, 1 } }, out = { 13868, 1 } }, [901] = { r = { { 14047, 4 } }, out = { 14048, 1 } } }
  function CraftersJournal:RecipeByID(id) return RECIPES[id] end
  C_Item = { GetItemCount = function(id) return id == 14048 and 2 or 0 end }
  BATCH = { lines = { { recipeID = 900, itemID = 13868, crafts = 10, done = 6, made = { { itemID = 14048, recipeID = 901, per = 2 } },
    buy = { { itemID = 14047, per = 8 }, { itemID = 14341, per = 1 }, { itemID = 7000, per = 0.5 } } } } }
  CraftersJournal.Earn = { ActiveBatch = function() return BATCH end }
''')
L(K + ".Refresh()")
check("a started batch: what the crafts left take, had already or bought", (E(K + ".Need(14048)"), E(K + ".Need(14341)"), E(K + ".Need(7000)")), (12, 4, 2))
check("...the cloth for the bolts still to make (8, not the 2 carried twice)", E(K + ".Need(14047)"), 32)
check("...why; what it makes to sell isn't kept", (E(K + ".Why(14047)"), E(K + ".IsNeeded(13868)")), ("your Earn money batch in Crafter's Journal", False))
L("BATCH.lines[1].done = 10; " + K + ".Refresh()")
check("...all crafted: nothing needed for it", (E(K + ".IsNeeded(14048)"), E(K + ".IsNeeded(14047)")), (False, False))
L("BATCH = nil; " + K + ".Refresh()")
check("no batch: the routes and lists as before", E(K + ".Need(2589)"), 42)
# an open route Crafter's Journal hasn't worked out again since your last skill point: its recipes followed from your skill
L('''
  SKILL, PLANS = 178, 0
  function CraftersJournal:GetProfessionSkill(line) if line == 197 then return 50, 75 elseif line == 165 then return SKILL, 225 end end
  CraftersJournal.db.prof.Leatherworking.lastRoute = { reached = 225, choice = { [178] = 7, [179] = 7 }, via = { [1] = "buy" } }
  function CraftersJournal:ForcedPlanOptions(key, from, to, cap, choice, via) return { key = key, from = from, to = to, forced = choice, via = via, excluded = { [7] = true } } end
  function CraftersJournal.Planner:Plan(data, o) PLANS = PLANS + 1; assert(data == CraftersJournal.Data.Leatherworking)
    return { from = o.from, to = o.to, forced = o.forced[178] == 7 and o.via[1] == "buy" and not o.excluded } end
  NEEDED = CraftersJournal.Planner.RouteNeed
  CraftersJournal.Planner.RouteNeed = function(key, plan, level, opts)
    if key == "Leatherworking" then return plan.forced and plan.from == level and { [4234] = { need = plan.to - level } } or {} end
    return NEEDED(key, plan, level, opts) end
''')
L(K + ".Refresh()")
check("a skill point further: the open route's materials still needed, from your skill", (E(K + ".Need(4234)"), E("PLANS")), (47, 1))
L(K + ".Refresh()")
check("...worked out once for a skill", E("PLANS"), 1)
L("SKILL = 179; " + K + ".Refresh()")
check("...again for the next", (E(K + ".Need(4234)"), E("PLANS")), (46, 2))
L("SKILL = 225; " + K + ".Refresh()")
check("...at its end: nothing", E(K + ".Need(4234)"), 0)
L("SKILL = 179; " + K + ".Refresh()")
# Crafter's Journal failing: what was needed stays needed
L('''GOOD = { CraftersJournal.Planner.RouteNeed, CraftersJournal.Shopping.Lists }
  CraftersJournal.Planner.RouteNeed = function() error("boom") end; ''' + K + '.Refresh()')
check("Crafter's Journal's route failing: its last good answer stays (its own error, not Master Options'), its shopping lists still read",
      (E("ERRS"), E(K + ".IsNeeded(2592)"), E(K + ".Need(2589)"), E(K + ".Need(4234)")), (0, True, 42, 46))
L('CraftersJournal.Shopping.Lists = function() error("boom") end; ' + K + '.Refresh()')
check("...its shopping lists too", (E("ERRS"), E(K + ".Need(2592)"), E(K + ".Need(2589)")), (0, 5, 42))
L("CraftersJournal.Planner.RouteNeed, CraftersJournal.Shopping.Lists = GOOD[1], function() return {} end; " + K + ".Refresh()")
check("...working again: as it says now", (E(K + ".Need(2592)"), E(K + ".Need(2589)")), (0, 40))
L("CraftersJournal.Shopping.Lists = GOOD[2]; " + K + ".Refresh()")
L('CraftersJournal = nil; ' + K + '.Refresh()')
check("Crafter's Journal gone: nothing needed, no error", (E(K + ".IsNeeded(2592)"), E("ERRS")), (False, 0))
# the scan Crafter's Journal works with (0.77.0: the community's when it's newer), else your saved one
L('CraftersJournal = { RealmKey = function() return "r" end, db = { scans = { r = { time = 5, items = { [1] = { minUnit = 10 } } } } } }')
check("before 0.77.0: your saved scan", E('(function() local i, at, n = MasterOptions_Shared.AuctionScan(); return i[1].minUnit .. ":" .. at .. ":" .. n end)()'), "10:5:Crafter's Journal's scan")
L('function CraftersJournal:CurrentScan() return { time = 9, community = true, items = { [1] = { minUnit = 8 } } } end')
check("since: the one it works with, named as the community's", E('(function() local i, at, n = MasterOptions_Shared.AuctionScan(); return i[1].minUnit .. ":" .. at .. ":" .. n end)()'), "8:9:Crafter's Journal's community prices")
# the tabs' price line: green while fresh, yellow "old" past Crafter's Journal's cut-off (its option), an hour without it
L('NOWT = 100000; time = function() return NOWT end; function CraftersJournal:CurrentScan() return { time = NOWT - 1800, items = {} } end')
check("prices half an hour old, its default (an hour): green", E("MasterOptions_Shared.AuctionNow.Text()"), "|cff40ff40Prices: Crafter's Journal's scan, 30 min ago|r")
L('CraftersJournal.CommunityPrices = { StaleSeconds = function() return 900 end }')
check("...its option at 15 min: old, scan again", E("MasterOptions_Shared.AuctionNow.Text()"), "|cffffd200Prices: Crafter's Journal's scan, 30 min ago - old: scan again|r")
check.done()
