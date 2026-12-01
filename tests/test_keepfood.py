# KeepFood: your best food kept from selling and deleting - the best first until the number you set is covered, and a
# worse food you carry more of than of every better one kept too; food above your level and drinks (no health) left
# out; Off keeps nothing; Crafter's Journal's verdict says keep for it, and the vendor selling refuses it.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (the tests' folder, for -I)
import shared_lua
kf = shared_lua.module_test(sys.argv[1])
shared_lua.fake_frames(kf, timers_now=True)
check = shared_lua.Checks()
kf.execute(r'''
  -- id -> { health restored (nil: no "Restores" line), required level, class, subclass }
  ITEMS = {
    [8952] = { 874, 45, 0, 5 },   -- Roasted Quail (the best, too high for you)
    [4599] = { 552, 35, 0, 5 },   -- Cured Ham Steak (the best you can eat)
    [3771] = { 243, 25, 0, 5 },   -- Wild Hog Shank
    [4541] = { 61, 5, 0, 5 },     -- Freshly Baked Bread (worse, but a big stack)
    [1179] = { nil, 15, 0, 5 },   -- Ice Cold Milk (a drink: mana only)
    [2589] = { nil, 0, 7, 5 },    -- Linen Cloth (not food)
  }
  BAG = {
    { itemID = 8952, stackCount = 10 }, { itemID = 4599, stackCount = 5 }, { itemID = 3771, stackCount = 8 },
    { itemID = 4541, stackCount = 20 }, { itemID = 4541, stackCount = 20 }, { itemID = 1179, stackCount = 20 },
    { itemID = 2589, stackCount = 20 },
  }
  C_Container = { GetContainerNumSlots = function(b) return b == 0 and #BAG or 0 end,
    GetContainerItemInfo = function(b, s) return b == 0 and BAG[s] or nil end }
  C_Item = {
    GetItemInfoInstant = function(id) local i = ITEMS[id]; return id, "", "", "", 0, i and i[3], i and i[4] end,
    GetItemInfo = function(id) local i = ITEMS[id]; return "x", "", 1, 1, i and i[2] or 0 end,
  }
  C_TooltipInfo = { GetItemByID = function(id)
    local i = ITEMS[id]
    local lines = { { leftText = "Item " .. id } }
    if i and i[1] then lines[2] = { leftText = ("Use: Restores %d health over 21 sec."):format(i[1]) }
    else lines[2] = { leftText = "Use: Restores 1,344 mana over 24 sec." } end
    return { lines = lines }
  end }
  UnitLevel = function() return 40 end
  MasterOptionsDB = {}
''')
kf.eval("function(s) return load(s, '=keepfood') end")(shared_lua.module_source(sys.argv[1]))("MasterOptions_KeepFood")
E, L = kf.eval, kf.execute
def needs():
    return E("(function() local o = {} for _, id in ipairs({8952, 4599, 3771, 4541, 1179, 2589}) do "
             "o[#o + 1] = id .. '=' .. MasterOptions_KeepFood.Need(id) end return table.concat(o, ' ') end)()")
check("20 (the default): the best you can eat (5), the next (8), the bread for the rest - and its big stack kept up to 20",
      needs(), "8952=0 4599=5 3771=8 4541=20 1179=0 2589=0")
L('MasterOptionsDB.keepFood = 5; MasterOptions_KeepFood.Refresh()')
check("5: the best covers it; the shank (8, more than the 5 ham) and the bread (40) are kept too - larger stacks - up to 5",
      needs(), "8952=0 4599=5 3771=5 4541=5 1179=0 2589=0")
L('UnitLevel = function() return 45 end; Fire("PLAYER_LEVEL_UP")')
check("level 45: the quail now the best (10 of it), the rest by stack size", needs(), "8952=5 4599=0 3771=0 4541=5 1179=0 2589=0")
L('MasterOptionsDB.keepFood = 0; MasterOptions_KeepFood.Refresh()')
check("Off: nothing kept", needs(), "8952=0 4599=0 3771=0 4541=0 1179=0 2589=0")
L('MasterOptionsDB.keepFood = nil; UnitLevel = function() return 40 end; MasterOptions_KeepFood.Refresh()')
check("the reason given", E("MasterOptions_KeepFood.Why(4599)"), "your best food (keep 20)")
check("...and by Master Options' shared keep check (sell guard, deletion, vendor selling)",
      E("MasterOptions_Shared.KeptForYou(4541)"), "your best food (keep 20)")
check("...not for what isn't kept", E("MasterOptions_Shared.KeptForYou(2589)"), None)
# drinks: only for a character that uses mana
check("no mana (a warrior): no drink kept", E("MasterOptions_KeepFood.Need(1179)"), 0)
L('UnitClass = function() return "Mage", "MAGE" end; MasterOptions_KeepFood.Refresh()')
check("a mage: the milk kept as your best drink (20 of 20); the food as before",
      (needs(), E("MasterOptions_KeepFood.Why(1179)"), E("MasterOptions_KeepFood.Why(4599)")),
      ("8952=0 4599=5 3771=8 4541=20 1179=20 2589=0", "your best drink (keep 20)", "your best food (keep 20)"))
L('MasterOptionsDB.keepDrink = 0; MasterOptions_KeepFood.Refresh()')
check("Keep your best drink Off: the milk not kept", E("MasterOptions_KeepFood.Need(1179)"), 0)
L('MasterOptionsDB.keepDrink = nil; UnitClass = function() return "Warrior", "WARRIOR" end; UnitPowerMax = function() return 0 end; MasterOptions_KeepFood.Refresh()')
# Crafter's Journal says to vendor all the bread: Master Options keeps 20 of it, the other 20 can still go
L('''
  CraftersJournal = { db = {}, Inventory = { List = function()
    return { { itemID = 4541, count = 40, vendorN = 40, vendorUnit = 1 } } end } }
  local e = MasterOptions_Shared.CraftersJournalBags()[4541]
  BREAD = e
''')
check("Crafter's Journal said vendor all 40 bread: 20 kept as your best food, 20 still for the vendor",
      (E("BREAD.keep"), E("BREAD.vendorN"), E("BREAD.keptFood"), E("MasterOptions_Shared.CraftersJournalVerdict(BREAD)")),
      (20, 20, 20, "keep"))
check.done()
