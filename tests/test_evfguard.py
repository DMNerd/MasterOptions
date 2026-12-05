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
  function EVF:Print(msg) if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(self.prefix .. " " .. tostring(msg)) end end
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
# Forever Fishing: its fishing gear (per character) and the lures it knows are kept; the row off: sold again
ev.execute(r'''
  ForeverFishing = { db = { gearItems = { [16] = { id = 6256 } } } }
  function ForeverFishing:IsKnownFishingLure(id) return id == 6529 end
''')
check("Forever Fishing's pole", E("Ask(6256)"), "false|kept by Master Options: your fishing gear (Forever Fishing)")
check("Forever Fishing's lure", E("Ask(6529)"), "false|kept by Master Options: a fishing lure (Forever Fishing)")
ev.execute("MasterOptionsDB = MasterOptionsDB or {}; MasterOptionsDB.keepFishing = false")
check("the row off: the pole sells", E("Ask(6256)"), "true|matched")
ev.execute("MasterOptionsDB.keepFishing = nil; ForeverFishing = nil")
# one sale total: with GearMatic loaded (it says the visit's grand total), Extended Vendor's sale line is left out of chat
ev.execute('''
  SAID = {}; EVF.prefix = "EVF"; LOADED_GM = true
  C_AddOns = { IsAddOnLoaded = function(n) return n == "GearMatic" and LOADED_GM end }
  DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) SAID[#SAID + 1] = m end }
  function Said() local s = table.concat(SAID, "|"); SAID = {}; return s end
  MONEY = 1000; function GetMoney() return MONEY end
''')
ev.execute('Fire("MERCHANT_SHOW"); EVF:Print("sold 3 stacks / 7 items for 1g 2s."); EVF:Print("blacklisted item 5")')
check("GearMatic loaded: Extended Vendor's sale line left out, its other lines kept", E("Said()"), "EVF blacklisted item 5")
ev.execute('MONEY = 11200; Fire("MERCHANT_CLOSED")')
check("...money gained over the visit (GearMatic says the total): still left out", E("Said()"), "")
ev.execute('Fire("MERCHANT_SHOW"); EVF:Print("sold 3 stacks / 7 items for 1g 2s."); MONEY = 900; Fire("MERCHANT_CLOSED")')
check("...spent more than sold (GearMatic says nothing since 6.15.4): its sale line said after all",
      E("Said()"), "EVF sold 3 stacks / 7 items for 1g 2s.")
ev.execute('EVF:Print("sold 3 stacks / 7 items for 1g 2s.")')
check("...away from a vendor visit: said", E("Said()"), "EVF sold 3 stacks / 7 items for 1g 2s.")
ev.execute('Fire("MERCHANT_SHOW"); MasterOptionsDB = { oneSaleTotal = false }; EVF:Print("sold 3 stacks / 7 items for 1g 2s.")')
check("One sale total off: its sale line said", E("Said()"), "EVF sold 3 stacks / 7 items for 1g 2s.")
ev.execute('MasterOptionsDB = {}; LOADED_GM = false; EVF:Print("sold 3 stacks / 7 items for 1g 2s."); Fire("MERCHANT_CLOSED")')
check("without GearMatic: its sale line said", E("Said()"), "EVF sold 3 stacks / 7 items for 1g 2s.")
ev.execute('MasterOptions_NeverSell.Has = function() error("boom") end')
check("an error: kept, not sold by a guess", E("Ask(2488)"), "false|kept by Master Options (it couldn't check)")
check("...and reported", E("ERRS"), 1)
check.done()
