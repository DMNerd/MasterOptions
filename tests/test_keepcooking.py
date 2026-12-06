# KeepCooking: the materials of the Cooking recipes you know that are still orange or yellow for you are kept (enough
# for a craft per point up to green, at most 20 crafts; the largest of what the recipes ask); green or grey, unknown,
# or no Cooking: nothing; off: nothing; and Master Options' shared keep check (KeptForYou) says why.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (the tests' folder, for -I)
import shared_lua
lua = shared_lua.module_test(sys.argv[1])
run = lua.execute
shared_lua.fake_frames(lua)
ask = lua.eval
check = shared_lua.Checks()
run(r'''-- Crafter's Journal: Cooking (skill line 185) - your skill, what you know, the recipes' colours and reagents
  SKILL, KNOWN = 60, { [1] = true, [2] = true, [3] = true, [5] = true }
  CraftersJournal = { Data = { Cooking = { skillLine = 185, recipes = {
    [1] = { name = "Brilliant Smallfish", t = { 1, 45, 65, 85 }, r = { { 6291, 1 } } },     -- yellow: 5 crafts
    [2] = { name = "Longjaw Mud Snapper", t = { 50, 90, 110, 130 }, r = { { 6289, 1 } } },  -- orange: 50, at most 20
    [3] = { name = "Herb Baked Egg", t = { 1, 40, 60, 80 }, r = { { 6889, 1 } } },          -- green: nothing
    [4] = { name = "Rainbow Fin Albacore", t = { 50, 90, 110, 130 }, r = { { 6361, 1 } } }, -- not known
    [5] = { name = "Smallfish Soup", t = { 30, 50, 70, 90 }, r = { { 6291, 2 }, { 159, 1 } } }, -- yellow: 10 crafts, 2 each
  } } } }
  function CraftersJournal:GetProfessionSkill(line) if line == 185 then return SKILL end end
  function CraftersJournal:IsRecipeKnown(spell) return KNOWN[spell] == true end
''')
lua.eval("function(s) return load(s, '=kc') end")(shared_lua.module_source(sys.argv[1]))("MasterOptions_KeepCooking")
need = lambda i: ask("MasterOptions_KeepCooking.Need(%d)" % i)
check("a yellow recipe's fish: a craft per point up to green - the largest asked (Smallfish Soup: 2 x 10)", need(6291), 20)
check("an orange recipe: at most 20 crafts", need(6289), 20)
check("a green recipe's material: not kept", need(6889), 0)
check("a recipe you don't know: not kept", need(6361), 0)
check("the other material of a yellow recipe (water): kept too", need(159), 10)
check("the shared keep check says why",
      ask("MasterOptions_Shared.KeptForYou(6289)"), "your Cooking still levels from it (Longjaw Mud Snapper)")
run("SKILL = 105; Fire('SKILL_LINES_CHANGED')")
check("your skill up: worked out again (Longjaw: 5 crafts left; Smallfish green now)", (need(6289), need(6291)), (5, 0))
run("SKILL = nil; Fire('SKILL_LINES_CHANGED')")
check("no Cooking: nothing kept", need(6289), 0)
run("SKILL = 60; MasterOptionsDB = { keepCooking = false }; MasterOptions_KeepCooking.Refresh()")
check("turned off: nothing kept", (need(6289), ask("MasterOptions_Shared.KeptForYou(6289)")), (0, None))
check("no errors", ask("ERRS"), 0)
check.done()
