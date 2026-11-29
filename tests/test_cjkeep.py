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
    PROFESSIONS = { { key = "Tailoring" }, { key = "Cooking" } },
    Data = { Tailoring = { skillLine = 197 }, Cooking = { skillLine = 185 } },
    RouteLock = function(self, key) return key == "Tailoring" and { started = 1 } or nil end,
    LockedPlan = function(self, key) return { prof = key } end,
    GetProfessionSkill = function(self, line) return line == 197 and 50 or nil end,
    Planner = { RouteNeed = function(key, plan, level, opts)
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
L(K + '.IsNeeded(2589); NOW = NOW + 10; ' + K + '.IsNeeded(2592)')
check("asked again soon: the same answer, not worked out again", E("ROUTES"), 1)
L('NOW = NOW + 31; ' + K + '.IsNeeded(2589)')
check("after a while: worked out again", E("ROUTES"), 2)
L('Fire("MERCHANT_SHOW"); ' + K + '.IsNeeded(2589)')
check("at a vendor: worked out again at once", E("ROUTES"), 3)
L('CraftersJournal.Planner.RouteNeed = function() error("boom") end; ' + K + '.Refresh()')
check("Crafter's Journal's route failing: left out (its own error, not Master Options'), its shopping lists still read",
      (E("ERRS"), E(K + ".IsNeeded(2592)"), E(K + ".Need(2589)")), (0, True, 2))
L('CraftersJournal = nil; ' + K + '.Refresh()')
check("Crafter's Journal gone: nothing needed, no error", (E(K + ".IsNeeded(2592)"), E("ERRS")), (False, 0))
check.done()
