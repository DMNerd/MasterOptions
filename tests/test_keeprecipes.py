# KeepRecipes: one copy of a recipe you or an alt doesn't know yet is kept - the first in the bags, or none there when
# a copy is in the bank; the reason says who; Crafter's Journal's verdict keeps one; GearMatic's sell guard keeps that
# slot only; off by the switch.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (the tests' folder, for -I)
import shared_lua
kr = shared_lua.module_test(sys.argv[1])
shared_lua.fake_frames(kr, timers_now=True)
shared_lua.fake_cj_recipes(kr)
check = shared_lua.Checks()
kr.execute(r'''
  -- bag 0: two robes (300: you don't know it), the known robe (302: Alt doesn't), linen
  BAG = { { itemID = 300, stackCount = 1 }, { itemID = 2589, stackCount = 5 }, { itemID = 300, stackCount = 1 },
          { itemID = 302, stackCount = 1 } }
  BANK = {}
  C_Container = { GetContainerNumSlots = function(b) return b == 0 and #BAG or 0 end,
    GetContainerItemInfo = function(b, s) return b == 0 and BAG[s] or nil end }
  C_Item = { GetItemCount = function(id, bank)
    local n = 0
    for _, i in ipairs(BAG) do if i.itemID == id then n = n + i.stackCount end end
    return n + (bank and BANK[id] or 0) end }
  MasterOptionsDB = {}
  CraftersJournal.Inventory = { List = function() return {
    { itemID = 300, count = 2, keep = 0, vendorN = 2, vendorUnit = 50 },
    { itemID = 2589, count = 5, keep = 0, vendorN = 5, vendorUnit = 10 } } end }
''')
kr.eval("function(s) return load(s, '=keeprecipes') end")(shared_lua.module_source(sys.argv[1]))("MasterOptions_KeepRecipes")
E, L = kr.eval, kr.execute
KR = "MasterOptions_KeepRecipes"
check("one copy of each recipe someone is missing; not linen, not another faction's",
      (E(KR + ".Need(300)"), E(KR + ".Need(302)"), E(KR + ".Need(2589)"), E(KR + ".Need(303)")), (1, 1, 0, 0))
check("who: you, your alt", (E(KR + ".Why(300)"), E(KR + ".Why(302)")),
      ("a recipe you don't know yet", "a recipe Alt doesn't know yet"))
check("you and your alt", E(KR + ".Why(301)"), "a recipe you and Alt don't know yet")
check("the first copy in the bags is the one kept; the second sells",
      (E(KR + ".KeepsSlot(300, 0, 1)"), E(KR + ".KeepsSlot(300, 0, 3)")), (True, False))
check("Master Options' shared keep check (deletion, vendor selling) - not slot by slot",
      (E("MasterOptions_Shared.KeptForYou(300)"), E("MasterOptions_Shared.KeptForYou(300, true)")), ("a recipe you don't know yet", None))
check("Crafter's Journal said vendor both robes: one kept, one still for the vendor",
      E("(function() local e = MasterOptions_Shared.CraftersJournalBags()[300]; return e.keep .. '/' .. e.vendorN .. '/' .. tostring(e.keptRecipe) end)()"),
      "1/1/1")
L('BANK[300] = 1')
check("a copy in the bank: that one is kept, none in the bags", (E(KR + ".Need(300)"), E(KR + ".KeepsSlot(300, 0, 1)")), (0, False))
L('BANK[300] = nil; MasterOptionsDB.keepRecipes = false')
check("switched off: nothing kept", (E(KR + ".Need(300)"), E("MasterOptions_Shared.KeptForYou(302)")), (0, None))
check("no errors", E("ERRS"), 0)
check.done()
