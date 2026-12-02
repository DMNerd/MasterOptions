# ExtendedVendor_SellGuard: Extended Vendor Forever's sell check (EVF:ShouldSellItem) keeps what Master Options keeps -
# the never-sell list, Crafter's Journal plans / best food (KeptForYou), the one kept copy of a recipe, gear Pawn or
# GearMatic keeps, loadout pieces - with the reason; what it refused itself stays its own reason; an error keeps the item.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (the tests' folder, for -I)
import shared_lua
ev = shared_lua.module_test(sys.argv[1])
shared_lua.fake_frames(ev, timers_now=True)
check = shared_lua.Checks()
ev.execute(r'''
  function GetTime() return 100 end
  GEAR = { [2488] = true, [2961] = true, [5555] = true }
  C_Item = { IsEquippableItem = function(l) return GEAR[tonumber(l:match("%d+"))] == true end }
  MasterOptions_GearKeeps = function(l) if l == "item:2961" then return true, "Pawn: an upgrade" end return false end
  MasterOptions_NeverSell = { Has = function(id) return id == 765 end }
  MasterOptions_CraftersJournalKeep = { IsNeeded = function(id) return id == 2996 end }
  MasterOptions_KeepRecipes = { KeepsSlot = function(id, bag, slot) return id == 300 and bag == 0 and slot == 1 end,
    Why = function() return "a recipe Alt doesn't know yet" end }
  GearMatic = { db = { profile = {} } }
  GearMaticDB = {}
  -- Extended Vendor: its own rule says yes to everything but a crafting material (4306)
  EVF = { InvalidateSellPreviews = function() end }
  function EVF:ShouldSellItem(item, modeName)
    if item.itemID == 4306 then return false, "crafting material protected" end
    return true, "matched"
  end
  function EVF:CanSellItemForMode(item, modeName) return self:ShouldSellItem(item, modeName) end
  function Item(id, bag, slot) return { itemID = id, link = "item:" .. id, bag = bag or 0, slot = slot or 1 } end
  function Ask(id, bag, slot) local ok, why = EVF:CanSellItemForMode(Item(id, bag, slot), "green"); return tostring(ok) .. "|" .. tostring(why) end
''')
ev.eval("function(s) return load(s, '=evfguard') end")(shared_lua.module_source(sys.argv[1]))("MasterOptions_ExtendedVendor_SellGuard")
E = ev.eval
check("a sword nobody keeps: sold", E("Ask(2488)"), "true|matched")
check("never-sell list", E("Ask(765)"), "false|kept by Master Options: on the never-sell list")
check("your Crafter's Journal plans need it", E("Ask(2996)"), "false|kept by Master Options: your Crafter's Journal plans need it")
check("Pawn's upgrade", E("Ask(2961)"), "false|kept by Master Options: Pawn: an upgrade")
check("a recipe: the kept copy stays, the other sells", (E("Ask(300, 0, 1)"), E("Ask(300, 0, 2)")),
      ("false|kept by Master Options: a recipe Alt doesn't know yet", "true|matched"))
check("what Extended Vendor refused itself: its own reason", E("Ask(4306)"), "false|crafting material protected")
ev.execute('MasterOptions_NeverSell.Has = function() error("boom") end')
check("an error: kept, not sold by a guess", E("Ask(2488)"), "false|kept by Master Options (it couldn't check)")
check("...and reported", E("ERRS"), 1)
check.done()
