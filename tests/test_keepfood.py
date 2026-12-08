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
    -- ammo and ranged weapons: { nil, required level, class, subclass, damage per second added }
    [2512] = { nil, 1, 6, 2, 1.5 },  -- Rough Arrow (the worst, a big stack)
    [2515] = { nil, 10, 6, 2, 3.5 }, -- Sharp Arrow
    [3030] = { nil, 25, 6, 2, 7.5 }, -- Razor Arrow (the best)
    [9399] = { nil, 45, 6, 2, 11.5 },-- Precision Arrow (too high for you)
    [2516] = { nil, 1, 6, 3, 1.5 },  -- Light Shot (a bullet)
    [2504] = { nil, 1, 2, 2 },       -- Worn Shortbow
    [2508] = { nil, 1, 2, 3 },       -- Old Blunderbuss (a gun)
  }
  BAG = {
    { itemID = 8952, stackCount = 10 }, { itemID = 4599, stackCount = 5 }, { itemID = 3771, stackCount = 8 },
    { itemID = 4541, stackCount = 20 }, { itemID = 4541, stackCount = 20 }, { itemID = 1179, stackCount = 20 },
    { itemID = 2589, stackCount = 20 },
    { itemID = 2512, stackCount = 1000 }, { itemID = 2515, stackCount = 200 }, { itemID = 3030, stackCount = 200 },
    { itemID = 3030, stackCount = 200 }, { itemID = 9399, stackCount = 200 }, { itemID = 2516, stackCount = 400 },
  }
  WORN = nil -- (the ranged slot)
  GetInventoryItemID = function(unit, slot) if slot == 18 then return WORN end end
  C_Container = { GetContainerNumSlots = function(b) return b == 0 and #BAG or 0 end,
    GetContainerItemInfo = function(b, s) return b == 0 and BAG[s] or nil end }
  C_Item = {
    GetItemInfoInstant = function(id) local i = ITEMS[id]; return id, "", "", "", 0, i and i[3], i and i[4] end,
    GetItemInfo = function(id) local i = ITEMS[id]; return "x", "", 1, 1, i and i[2] or 0 end,
  }
  C_TooltipInfo = { GetItemByID = function(id)
    local i = ITEMS[id]
    local lines = { { leftText = "Item " .. id } }
    if i and i[5] then lines[2] = { leftText = ("Adds %s damage per second"):format(i[5]) }
    elseif i and i[1] then lines[2] = { leftText = ("Use: Restores %d health over 21 sec."):format(i[1]) }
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
# ammo: the kind your ranged weapon fires, the most damage per second first
def ammo():
    return E("(function() local o = {} for _, id in ipairs({3030, 2515, 2512, 9399, 2516}) do "
             "o[#o + 1] = id .. '=' .. MasterOptions_KeepFood.Need(id) end return table.concat(o, ' ') end)()")
check("a warrior with no bow or gun: no ammo kept", ammo(), "3030=0 2515=0 2512=0 9399=0 2516=0")
L('WORN = 2504; Fire("PLAYER_EQUIPMENT_CHANGED")')
check("a bow worn, 1000 (the default): the razor arrows (400), the sharp (200), the rough's big stack whole; no bullets, "
      "nothing above your level", ammo(), "3030=400 2515=200 2512=1000 9399=0 2516=0")
check("the reason given", E("MasterOptions_KeepFood.Why(3030)"), "your best ammo (keep 1000)")
L('WORN = 2508; Fire("PLAYER_EQUIPMENT_CHANGED")')
check("a gun instead: the bullets, no arrows", ammo(), "3030=0 2515=0 2512=0 9399=0 2516=400")
L("""UPGRADE = true; BAG[#BAG + 1] = { itemID = 2504, hyperlink = "item:2504", stackCount = 1 }
  GearMatic = { BagOverlay = { MarkerVerdict = function(link) return { upgrade = UPGRADE } end } }; Fire("BAG_UPDATE_DELAYED")""")
L("""READS = 0; local own = MasterOptions_Shared.BagSlots; MasterOptions_Shared.BagSlots = function() READS = READS + 1; return own() end
  MasterOptions_KeepFood.Refresh(); MasterOptions_KeepFood.Need(3030); MasterOptions_Shared.BagSlots = own""")
check("the bags read once for all of it", E("READS"), 1)
check("...the ammo kinds asked alone (Extended Vendor's Restock): the same", E("(function() local k = MasterOptions_KeepFood.AmmoKinds(); return k.arrow and k.bullet end)()"), True)
check("a gun worn, a better bow in the bags: arrows kept too", ammo(), "3030=400 2515=200 2512=1000 9399=0 2516=400")
L('UPGRADE = false; Fire("BAG_UPDATE_DELAYED")')
check("...a bow that's no upgrade: bullets only", ammo(), "3030=0 2515=0 2512=0 9399=0 2516=400")
L('table.remove(BAG); GearMatic = nil; Fire("BAG_UPDATE_DELAYED")')
L('WORN = nil; UnitClass = function() return "Hunter", "HUNTER" end; MasterOptionsDB.keepAmmo = 200; MasterOptions_KeepFood.Refresh()')
check("a hunter with neither worn, 200: both kinds, the best of each (and the bigger stacks up to 200)",
      ammo(), "3030=200 2515=0 2512=200 9399=0 2516=200")
L('GearMatic = { AmmoForever = { ammo = { [2512] = { kind = "arrow", dps = 20 } } } }; WORN = 2504; MasterOptions_KeepFood.Refresh()')
check("GearMatic's ammo table beats the tooltip: the rough arrows first", ammo(), "3030=0 2515=0 2512=200 9399=0 2516=0")
L('MasterOptionsDB.keepAmmo = 0; MasterOptions_KeepFood.Refresh()')
check("Off: no ammo kept", ammo(), "3030=0 2515=0 2512=0 9399=0 2516=0")
L('MasterOptionsDB.keepAmmo = nil; GearMatic = nil; WORN = nil; UnitClass = function() return "Warrior", "WARRIOR" end; MasterOptions_KeepFood.Refresh()')
# potions: health for everyone, mana for who uses it, the strongest first; other potions not
L('''
  for id, i in pairs({ [929] = { 12, "Restores 280 to 360 health." }, [1710] = { 21, "Restores 455 to 585 health." },
    [3928] = { 45, "Restores 700 to 900 health." }, [3827] = { 22, "Restores 455 to 585 mana." }, [2459] = { 5, "Increases run speed by 50% for 15 sec." } }) do
    ITEMS[id] = { nil, i[1], 0, 1 }; BAG[#BAG + 1] = { itemID = id, stackCount = id == 929 and 4 or 8 }; POTION = POTION or {}; POTION[id] = i[2]
  end
  local tip = C_TooltipInfo.GetItemByID
  C_TooltipInfo.GetItemByID = function(id) if POTION[id] then return { lines = { { leftText = "Use: " .. POTION[id] } } } end return tip(id) end
  MasterOptions_KeepFood.Refresh()
''')
def potions():
    return E("(function() local o = {} for _, id in ipairs({1710, 929, 3928, 3827, 2459}) do "
             "o[#o + 1] = id .. '=' .. MasterOptions_KeepFood.Need(id) end return table.concat(o, ' ') end)()")
check("10 (the default): the strongest health potion (8), 2 of the next; none above your level, no mana on a warrior, no swiftness",
      potions(), "1710=8 929=2 3928=0 3827=0 2459=0")
check("the reason given", E("MasterOptions_Shared.KeptForYou(1710)"), "your best health potions (keep 10)")
L('UnitClass = function() return "Mage", "MAGE" end; MasterOptionsDB.keepPotion = 5; MasterOptions_KeepFood.Refresh()')
check("a mage, 5: mana potions too, 5 of each", potions(), "1710=5 929=0 3928=0 3827=5 2459=0")
L('MasterOptionsDB.keepPotion = 0; MasterOptions_KeepFood.Refresh()')
check("Off: no potion kept", potions(), "1710=0 929=0 3928=0 3827=0 2459=0")
L('MasterOptionsDB.keepPotion = nil; UnitClass = function() return "Warrior", "WARRIOR" end; MasterOptions_KeepFood.Refresh()')
# bandages, cures, healthstones, buff food, what's made for your class
L('''
  SKILL = 225; GetProfessions = function() return nil, 2 end; GetProfessionInfo = function() return "First Aid", 1, SKILL, 300, 1, 1, 129 end
  NAMES, LINES = {}, {}
  for id, i in pairs({ [8545] = { 7, 0, "Heals 1360 damage over 8 sec.", "Requires First Aid (175)", 12 }, [14530] = { 7, 0, "Heals 2504 damage over 8 sec.", "Requires First Aid (225)", 5 },
    [1251] = { 7, 0, "Heals 84 damage over 6 sec.", "Requires First Aid (1)", 3 }, [6453] = { 8, 0, "Target is cured of poisons up to level 35. (1 Min Cooldown)", "", 2 },
    [255721] = { 8, 0, "Target is cured of bleeds up to level 45. Not usable in combat. (1 Min Cooldown)", "", 1 }, [5512] = { 8, 10, "Instantly restores 120 life. (2 Min Cooldown)", "Unique", 1 },
    [7676] = { 5, 5, "Instantly restores 100 energy. (5 Min Cooldown)", "Classes: |cfffff468Rogue|r, |cffff7c0aDruid|r", 10 },
    [249868] = { 5, 25, "Restores 1679.4 mana over 27 sec. Must remain seated while drinking. If you spend at least 10 sec eating, you will become well fed and gain 22 Healing Power for 15 min. Additionally, experience gained from kills is increased by 5%.", "", 6 } }) do
    ITEMS[id] = { nil, i[2], 0, i[1] }; LINES[id] = { { leftText = i[4] }, { leftText = "Use: " .. i[3] } }; BAG[#BAG + 1] = { itemID = id, stackCount = i[5] }
  end
  local tip2 = C_TooltipInfo.GetItemByID
  C_TooltipInfo.GetItemByID = function(id) if LINES[id] then return { lines = LINES[id] } end return tip2(id) end
  UnitClass = function() return "Rogue", "ROGUE" end; MasterOptions_KeepFood.Refresh()
''')
def kept(*ids):
    return " ".join("%d=%d" % (i, E("MasterOptions_KeepFood.Need(%d)" % i)) for i in ids)
check("20 (the default): the best bandages first, each cure and the healthstone", kept(14530, 8545, 1251, 6453, 255721, 5512), "14530=5 8545=12 1251=3 6453=2 255721=1 5512=1")
check("...why", (E("MasterOptions_KeepFood.Why(14530)"), E("MasterOptions_KeepFood.Why(6453)")), ("your best bandages (keep 20)", "your best poison cures (keep 20)"))
L('SKILL = 175; Fire("SKILL_LINES_CHANGED")')
check("...too little First Aid for the best: not kept, the next are", kept(14530, 8545, 1251), "14530=0 8545=12 1251=3")
L('MasterOptionsDB.keepAid = 5; MasterOptions_KeepFood.Refresh()')
check("...5: the best cover it", kept(8545, 1251), "8545=5 1251=0")
L('MasterOptionsDB.keepAid = 0; MasterOptions_KeepFood.Refresh()')
check("...Off: none", kept(8545, 6453, 5512), "8545=0 6453=0 5512=0")
check("a rogue's Thistle Tea: kept, and why", (kept(7676), E("MasterOptions_Shared.KeptForYou(7676)")), ("7676=10", "your best Rogue consumables (keep 20)"))
L('MasterOptionsDB.keepClass = 0; MasterOptions_KeepFood.Refresh()')
check("...Off: not", kept(7676), "7676=0")
L('CheapUpgrades = { GetWeights = function() return W, "x" end }; W = { AGILITY = 1 }; MasterOptionsDB.keepAid, MasterOptionsDB.keepClass = nil, nil; MasterOptions_KeepFood.Refresh()')
check("Triage Tea, its Healing Power worth nothing to a rogue: not kept", kept(249868), "249868=0")
L('W = { HEALING = 1 }; MasterOptions_KeepFood.Refresh()')
check("...to a healer: your best buff food", (kept(249868), E("MasterOptions_KeepFood.Why(249868)")), ("249868=6", "your best buff food (keep 20)"))
L('MasterOptionsDB.keepBuff = 0; MasterOptions_KeepFood.Refresh()')
check("...Off: not", kept(249868), "249868=0")
L('MasterOptionsDB.keepBuff = nil; MasterOptions_KeepFood.Refresh()')
check("...a tooltip's 1679.4 isn't 16794, 1,344 is 1344", (E("select(2, MasterOptions_KeepFood.Restores(249868))"), E("MasterOptions_Shared.Number('1,344')"), E("MasterOptions_Shared.Number('12,345,678')")), (1679.4, 1344, 12345678))
check("the ranks of one thing go together", E("MasterOptions_Shared.RankGroup('Instant Poison III') .. ',' .. MasterOptions_Shared.RankGroup('Great Rage Potion') .. ',' .. MasterOptions_Shared.RankGroup('Thistle Tea')"), "Instant Poison,Rage Potion,Thistle Tea")
L('CheapUpgrades = nil; UnitClass = function() return "Warrior", "WARRIOR" end; MasterOptions_KeepFood.Refresh()')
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
