# GearMatic_RepairGuard: GearMatic's automatic repair (its VendorAutomation.AutoRepair, called at MERCHANT_SHOW) held
# back while an upgrade in your bags (Pawn's or GearMatic's word) would replace a damaged piece you wear - chat names
# it; equip it at the vendor and the repair runs; an upgrade for an undamaged slot, or the switch off: repairs as always.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (the tests' folder, for -I)
import shared_lua
rg = shared_lua.module_test(sys.argv[1])
shared_lua.fake_frames(rg, timers_now=True)
check = shared_lua.Checks()
rg.execute(r'''
  SAID = {}
  print = function(s) SAID[#SAID + 1] = s end
  REPAIRS = 0
  GearMatic = { VendorAutomation = { AutoRepair = function() REPAIRS = REPAIRS + 1 end },
    BagOverlay = { MarkerVerdict = function(link) return { upgrade = link == "item:boots" } end } }
  -- the bags: boots (GearMatic: an upgrade), a helm (Pawn: an upgrade), a ring (an upgrade, no durability)
  BAG = { { hyperlink = "item:boots" }, { hyperlink = "item:helm" }, { hyperlink = "item:ring" } }
  LOC = { ["item:boots"] = "INVTYPE_FEET", ["item:helm"] = "INVTYPE_HEAD", ["item:ring"] = "INVTYPE_FINGER" }
  C_Container = { GetContainerNumSlots = function(b) return b == 0 and #BAG or 0 end,
    GetContainerItemInfo = function(b, s) return b == 0 and BAG[s] or nil end }
  C_Item = { GetItemInfoInstant = function(l) return 1, "", "", LOC[l] end }
  PawnGetItemData = function(l) return { l = l } end
  PawnIsItemAnUpgrade = function(it) if it.l == "item:helm" or it.l == "item:ring" then return { { PercentUpgrade = 5 } } end return nil end
  DUR = {}   -- inventory slot -> { cur, max }
  GetInventoryItemDurability = function(s) local d = DUR[s]; if d then return d[1], d[2] end end
  MasterOptionsDB = {}
  function Visit() SAID = {}; Fire("MERCHANT_SHOW"); GearMatic.VendorAutomation.AutoRepair() end
''')
rg.eval("function(s) return load(s, '=repairguard') end")(shared_lua.module_source(sys.argv[1]))("MasterOptions_GearMatic_RepairGuard")
E, L = rg.eval, rg.execute

L('Visit()')
check("nothing worn is damaged: GearMatic repairs as always", E("REPAIRS"), 1)
L('DUR[1] = { 40, 50 }; Visit()')
check("a damaged helm, Pawn's upgrade for it in your bags: repair held, chat names it",
      (E("REPAIRS"), "item:helm" in (E("SAID[1]") or "")), (1, True))
L('DUR[1] = { 50, 50 }; Fire("PLAYER_EQUIPMENT_CHANGED")')
check("...equipped at the vendor: GearMatic repairs then", E("REPAIRS"), 2)
L('Fire("MERCHANT_CLOSED"); DUR[8] = { 40, 60 }; Visit()')
check("damaged boots, GearMatic's upgrade for them: held too", (E("REPAIRS"), "item:boots" in (E("SAID[1]") or "")), (2, True))
L('Fire("MERCHANT_CLOSED"); DUR[8] = nil; DUR[11] = nil; DUR[5] = { 1, 90 }; Visit()')
check("a damaged chest with no upgrade for it (the ring's an upgrade, but has no durability): repairs", E("REPAIRS"), 3)
L('Fire("MERCHANT_CLOSED"); DUR[1] = { 1, 50 }; MasterOptionsDB.repairWaitsForUpgrade = false; Visit()')
check("switched off: repairs whatever you carry", E("REPAIRS"), 4)
L('Fire("MERCHANT_CLOSED"); MasterOptionsDB = {}; DUR = { [1] = { 40, 50 } }; Visit()')
check("switched on again, the helm's upgrade still in your bags: held", E("REPAIRS"), 4)
L('Fire("MERCHANT_CLOSED"); DUR[5] = { 10, 90 }; Visit()')
check("...but not once something you wear is below 30%", E("REPAIRS"), 5)
L('Fire("MERCHANT_CLOSED"); DUR[5] = nil; LATER = MasterOptions_Shared.GearForLater; MasterOptions_Shared.GearForLater = function(l) return l == "item:helm" and 40 or nil end; Visit(); MasterOptions_Shared.GearForLater = LATER')
check("an upgrade you can't wear yet holds nothing back", E("REPAIRS"), 6)
check("no errors", E("ERRS"), 0)
check.done()
