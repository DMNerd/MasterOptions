# ExtendedVendor_AmmoRestock: one entry on Extended Vendor's Restock list for your best ammo - the best ammo the vendor
# sells for your weapon and level (when at least as good as what you carry), up to Keep your best ammo's number less
# the ammo as good you carry; a vendor with none leaves it; a better one replaces it; Off takes it away; your own
# entries stay yours.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (the tests' folder, for -I)
import shared_lua
lua = shared_lua.module_test(sys.argv[1])
shared_lua.fake_frames(lua)
check = shared_lua.Checks()
lua.execute(r'''
  UnitName = function() return "Ana Tester" end
  GetRealmName = function() return "" end
  UnitLevel = function() return LEVEL end
  LEVEL = 30
  -- id -> { kind subclass (2 arrow, 3 bullet), required level, dps }
  AMMO = { [2512] = { 2, 1, 1.5 }, [2515] = { 2, 10, 3.5 }, [3030] = { 2, 25, 7.5 }, [9399] = { 2, 40, 11.5 },
           [2519] = { 3, 10, 3.5 }, [7777] = { 2, 20, 9.0 } }
  C_Item = {
    GetItemInfoInstant = function(id) local a = AMMO[id]; return id, "", "", "", 0, a and 6 or 0, a and a[1] or 0 end,
    GetItemInfo = function(id) local a = AMMO[id]; if not a then return nil end; return "x", "", 1, 1, a[2] end,
  }
  BAG = {}
  C_Container = { GetContainerNumSlots = function(b) return b == 0 and #BAG or 0 end,
    GetContainerItemInfo = function(b, s) return b == 0 and BAG[s] or nil end }
  SALE = {}
  GetMerchantNumItems = function() return #SALE end
  GetMerchantItemID = function(i) return SALE[i] end
  KINDS = { arrow = true }
  MasterOptions_KeepFood = {
    Amount = function(k) if k == "keepAmmo" then return KEEP end end,
    AmmoKinds = function() return KINDS end,
    AmmoDps = function(id) return AMMO[id] and AMMO[id][3] or 0 end,
  }
  KEEP = 1000
  EVF = { charDB = {} }
  function EVF:GetRestockEntries() self.charDB.restock = self.charDB.restock or {}; return self.charDB.restock end
  function List() local o = {} for _, e in ipairs(EVF:GetRestockEntries()) do o[#o + 1] = e.itemID .. "x" .. e.quantity end
    return table.concat(o, " ") end
  MasterOptionsDB = {}
''')
lua.eval("function(s) return load(s, '=ammorestock') end")(shared_lua.module_source(sys.argv[1]))("MasterOptions_ExtendedVendor_AmmoRestock")
E, L = lua.eval, lua.execute
U = lambda: L("MasterOptions_AmmoRestock.Update()")
L('SALE = { 2512, 2515, 3030, 9399, 2519 }'); U()
check("a vendor: its best arrows for your level (razor, not the level-40 ones, not bullets), 1000", E("List()"), "3030x1000")
L('BAG = { { itemID = 3030, stackCount = 400 } }'); U()
check("what you carry of it counts toward the 1000 (Extended Vendor's own count): the entry unchanged", E("List()"), "3030x1000")
L('BAG = { { itemID = 3030, stackCount = 400 }, { itemID = 7777, stackCount = 300 } }'); U()
check("better arrows from a drop (300): the razor entry asks 700", E("List()"), "3030x700")
L('SALE = { 4540 }'); U()
check("a vendor with no ammo: the entry stays", E("List()"), "3030x700")
L('SALE = { 2512, 2515, 3030 }; BAG = { { itemID = 7777, stackCount = 1200 } }'); U()
check("better arrows you carry cover the 1000: no entry", E("List()"), "")
L('BAG = {}'); U()
L('LEVEL = 40; SALE = { 3030, 9399 }'); U()
check("a better one for sale now: it replaces the old entry", E("List()"), "9399x1000")
L('KINDS = { bullet = true }; SALE = { 3030, 9399 }'); U()
check("a gun now, at a vendor with arrows only: the arrow entry goes, no arrows bought", E("List()"), "")
L('KINDS = { arrow = true }'); U()
L('KINDS = { bullet = true }; SALE = { 2519, 9399 }'); U()
check("a gun now: bullets", E("List()"), "2519x1000")
L('KINDS = { arrow = true, bullet = true }; SALE = { 2519, 9399 }'); U()
check("a bow worn, a better gun in the bags: both kinds, an entry each", sorted(E("List()").split(" ")), ["2519x1000", "9399x1000"])
L('KINDS = { bullet = true }; SALE = { 4540 }'); U()
check("...the gun worn: the arrows go, at any vendor", E("List()"), "2519x1000")
L('GUESS = true; MasterOptions_KeepFood.AmmoKinds = function() return KINDS, GUESS end; KINDS = { arrow = true, bullet = true }; SALE = { 2519, 9399 }'); U()
check("a hunter with no ranged weapon: the best of either, not both", E("List()"), "9399x1000")
L('GUESS = nil; KINDS = { bullet = true }'); U()
L('MasterOptionsDB.ammoRestockItem["Ana Tester-"] = 2519'); U()
check("an entry from before (one item saved): still known as Master Options'", (E("List()"), E('MasterOptionsDB.ammoRestockItem["Ana Tester-"].bullet')), ("2519x1000", 2519))
L('table.insert(EVF:GetRestockEntries(), { itemID = 2515, quantity = 50 }); KINDS = { arrow = true }; LEVEL = 12; SALE = { 2515 }'); U()
check("your own entry for that ammo: yours (quantity kept), ours removed", E("List()"), "2515x50")
L('EVF.charDB.restock = {}; MasterOptionsDB.ammoRestockItem = {}; SALE = { 2515 }'); U()
L('KEEP = 0'); U()
check("Keep your best ammo Off: the entry goes", E("List()"), "")
L('KEEP = 1000'); U()
L('MasterOptionsDB.ammoRestock = false'); U()
check("this row off: the entry goes", E("List()"), "")
L('MasterOptionsDB.ammoRestock = nil'); U()
L('EVF.restockRun = {}; KEEP = 0'); U()
check("never touched while Extended Vendor is buying", E("List()"), "2515x1000")

# class reagents: an entry for each reagent a spell you know uses (the highest rank's), changed by you: yours
L('EVF.restockRun = nil; EVF.charDB.restock = {}; MasterOptionsDB = {}; KEEP = 0; SALE = {}')
L('CLASS = "ROGUE"; UnitClass = function() return "Rogue", CLASS end; SPELLS = {}; IsPlayerSpell = function(id) return SPELLS[id] == true end')
U()
check("a rogue without Vanish or Blind: nothing", E("List()"), "")
L('SPELLS = { [1857] = true }'); U()
check("Vanish (rank 2) learned: Flash Powder, 20 - away from a vendor too", E("List()"), "5140x20")
L('SPELLS = { [1857] = true, [2094] = true }'); U()
check("Blind too: Blinding Powder, 10", E("List()"), "5140x20 5530x10")
U()
check("again: unchanged", E("List()"), "5140x20 5530x10")
L('EVF:GetRestockEntries()[1].quantity = 40'); U()
check("Flash Powder's number changed in Extended Vendor: yours, kept", E("List()"), "5140x40 5530x10")
check("... and no longer Master Options'", E("(select(2, next(MasterOptionsDB.reagentRestockItems)) or {})[5140]"), None)
L('table.remove(EVF:GetRestockEntries(), 2)'); U()
check("Blinding Powder taken off the list: not put back", E("List()"), "5140x40")
L('MasterOptionsDB.reagentRestock = false'); U()
check("the row off: only yours stays", E("List()"), "5140x40")
L('MasterOptionsDB.reagentRestock = nil'); U()
check("on again: Blinding Powder back", E("List()"), "5140x40 5530x10")
L('SPELLS = { [1857] = true }'); U()
check("Blind no longer known: its entry goes", E("List()"), "5140x40")
L('EVF.charDB.restock = {}; MasterOptionsDB = {}; CLASS = "DRUID"; SPELLS = { [20484] = true, [20739] = true, [20748] = true, [21849] = true }'); U()
check("a druid: Rebirth's highest rank's seed (Ironwood, 5), Gift of the Wild's Wild Berries (20)", sorted(E("List()").split(" ")), ["17021x20", "17038x5"])
L('SPELLS[26994] = true'); U()
check("a higher rank learned: Flintweed Seed replaces Ironwood", sorted(E("List()").split(" ")), ["17021x20", "22147x5"])
# the Legacy perk Reagent Economy: what a vendor sells isn't needed, 2 for when the perk stops after a death
L('EVF.charDB.restock = {}; MasterOptionsDB = {}; CLASS = "ROGUE"; SPELLS = { [1857] = true, [2094] = true }'); U()
L('SPELLS[1225503] = true'); U()
check("Reagent Economy: 2 Flash Powder, Blinding Powder (no vendor has it) as before", E("List()"), "5140x2 5530x10")
L('MasterOptionsDB.reagentEconomy = { ["Ana Tester-"] = false }'); U()
check("...said you don't have it: as many as ever", E("List()"), "5140x20 5530x10")
L('EVF.charDB.restock = {}; MasterOptionsDB = { reagentEconomy = { ["Ana Tester-"] = true } }; CLASS = "SHAMAN"; SPELLS = { [20608] = true, [546] = true }'); U()
check("...said you do, a shaman: all the Ankhs (cast right after dying), 2 Fish Oil", sorted(E("List()").split(" ")), ["17030x5", "17058x2"])
check.done()
