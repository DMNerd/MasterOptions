# CraftersJournal_CheapConsumables: food, drink, buff food and ammo you can use, priced from Crafter's Journal's last
# scan and Auctionator's quick scan (Master Options' one feed of the auction house's scans - no scan of its own); Best and
# Best value; the Cooking section: recipes known or learnable now, where to learn them, reagents' cost against buying.
import os as _os, sys as _sys; _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))  # (run with -I)
from shared_lua import module_test, module_source, Checks
lua = module_test(_sys.argv[1]); src = module_source(_sys.argv[1])
check = Checks()
lua.execute(r'''
  FRAMES, TIMERS, ERRS, NOW = {}, {}, 0, 100000
  function time() return NOW end
  function MasterOptions_ReportError(_, _, e) ERRS = ERRS + 1; io.write("ERR ", tostring(e), "\n") end
  local function Region()
    local r = { scripts = {}, shown = false }
    for _, m in ipairs({ "SetSize", "SetPoint", "SetHeight", "SetWidth", "SetJustifyH", "SetAllPoints", "SetColorTexture",
      "EnableMouse", "EnableMouseWheel", "SetTexture", "SetFrameLevel", "SetHitRectInsets", "SetWordWrap", "SetAtlas",
      "ClearAllPoints", "SetTextColor", "SetAutoFocus", "ClearFocus" }) do r[m] = function() end end
    function r:GetText() return self.text end
    function r:LockHighlight() self.lit = true end
    function r:UnlockHighlight() self.lit = false end
    function r:GetFrameLevel() return 1 end
    function r:GetHeight() return 600 end
    function r:SetText(t) self.text = t end
    function r:SetScript(k, fn) self.scripts[k] = fn end
    function r:HookScript(k, fn) self.scripts[k] = fn end
    function r:GetScript(k) return self.scripts[k] end
    function r:IsObjectType() return true end
    function r:Show() local was = self.shown; self.shown = true; if not was and self.scripts.OnShow then self.scripts.OnShow(self) end end
    function r:Hide() self.shown = false end
    function r:IsShown() return self.shown end
    function r:CreateTexture() return Region() end
    function r:CreateFontString() return Region() end
    return r
  end
  function CreateFrame(kind, name)
    local f = Region(); f.ev = {}
    function f:RegisterEvent(e) self.ev[e] = true end
    if name then _G[name] = f end
    FRAMES[#FRAMES + 1] = f; return f
  end
  C_Timer = { After = function(d, fn) TIMERS[#TIMERS + 1] = fn end }
  function Run() for _ = 1, 20 do local t = TIMERS; TIMERS = {}; for _, fn in ipairs(t) do fn() end end end
  function Fire(e, ...) for _, f in ipairs(FRAMES) do if f.ev[e] and f.scripts.OnEvent then f.scripts.OnEvent(f, e, ...) end end end
  function UnitLevel() return 30 end
  function UnitName() return "Me" end
  function UnitClass() return "Hunter", "HUNTER" end
  function UnitFactionGroup() return "Alliance" end
  -- the items: { class, subclass, required level, quality }; FOOD: health, mana, tooltip lines
  ITEMS = {
    [2001] = { 0, 5, 1 }, [2002] = { 0, 5, 25 }, [2003] = { 0, 5, 25 }, [2004] = { 0, 5, 15 }, [2005] = { 0, 5, 45 },
    [2101] = { 0, 5, 25 }, [2102] = { 0, 5, 20 }, [2201] = { 0, 5, 25 }, [2202] = { 0, 5, 25 },
    [4001] = { 0, 1, 12 }, [4002] = { 0, 1, 21 }, [4003] = { 0, 1, 35 }, [4004] = { 0, 1, 22 }, [4005] = { 0, 1, 5 },
    [4006] = { 0, 1, 5 }, [4007] = { 0, 1, 20 }, [4008] = { 0, 2, 5 },
    [3001] = { 6, 2, 25 }, [3002] = { 6, 3, 25 }, [3003] = { 6, 2, 10 }, [9001] = { 7, 5, 0 },
    [7001] = { 7, 8, 0 }, [7002] = { 7, 8, 0 }, [2678] = { 7, 8, 0 }, [5001] = { 9, 5, 0 },
    [5002] = { 9, 2, 0 }, [5003] = { 9, 2, 0 }, [5004] = { 9, 5, 0 }, [5005] = { 9, 2, 0 },
  }
  FOOD = { [2001] = { 61, 0 }, [2002] = { 874, 0 }, [2003] = { 874, 0 }, [2004] = { 552, 0 }, [2005] = { 2148, 0 },
    [2101] = { 0, 1344 }, [2102] = { 500, 500 }, [2201] = { 874, 0 }, [2202] = { 0, 0 } }
  TIPS = {
    [4001] = { "Use: Restores 280 to 360 health. (2 Min Cooldown)" }, [4002] = { "Use: Restores 455 to 585 health." },
    [4003] = { "Use: Restores 700 to 900 health." }, [4004] = { "Use: Restores 1,100 to 1,300 mana. (2 Min Cooldown)" },
    [4005] = { "Use: Restores 90 to 150 mana and 70 to 130 health." },
    [4006] = { "Use: Increases run speed by 50% for 15 sec. (2 Min Cooldown)" },
    [4007] = { "Use: Restores 12 mana every 5 sec for 1 hour." }, [4008] = { "Use: Increases Agility by 4." },
    [2201] = { "Use: Restores 874 health over 27 sec. If you spend at least 10 seconds eating you will become well fed and gain 8 Stamina and Spirit for 15 min." },
    [2202] = { "Use: Occasionally belch fire at your enemies." },
  }
  function GetItemInfoInstant(id) local i = ITEMS[id]; if i then return id, "", "", "", 1, i[1], i[2] end end
  function GetItemInfo(id) local i = ITEMS[id]; if not i then return nil end
    return "Item " .. id, "|Hitem:" .. id .. "|h[Item " .. id .. "]|h", 1, 1, i[3], "", "", 20, "", "tex" .. id end
  C_TooltipInfo = { GetItemByID = function(id)
    local lines = { { leftText = "Item " .. id } }
    for _, t in ipairs(TIPS[id] or { "Use: Restores some health." }) do lines[#lines + 1] = { leftText = t } end
    return { lines = lines } end }
  MANA, KINDS = true, { arrow = true }
  DPS = { [3001] = 7.5, [3002] = 7.5, [3003] = 4 }
  MasterOptions_KeepFood = {
    Restores = function(id) local f = FOOD[id]; if f then return f[1], f[2] end return 0, 0 end,
    AmmoDps = function(id) return DPS[id] or 0 end,
    AmmoKinds = function() return KINDS end, UsesMana = function() return MANA end,
  }
  -- Crafter's Journal: its last scan (each item's lowest price), its Cooking recipes, vendor prices, where recipes are sold
  SCAN = { time = 1000, items = {
    [2001] = { minUnit = 5 }, [2002] = { minUnit = 400 }, [2003] = { minUnit = 300 }, [2004] = { minUnit = 50 }, [2005] = { minUnit = 10 },
    [2101] = { minUnit = 400 }, [2102] = { minUnit = 100 }, [2201] = { minUnit = 600 }, [2202] = { minUnit = 800 },
    [4001] = { minUnit = 100 }, [4002] = { minUnit = 500 }, [4003] = { minUnit = 1 }, [4004] = { minUnit = 700 },
    [4005] = { minUnit = 50 }, [4006] = { minUnit = 90 }, [4007] = { minUnit = 400 }, [4008] = { minUnit = 5 },
    [3001] = { minUnit = 1 }, [3002] = { minUnit = 1 }, [3003] = { minUnit = 1 }, [9001] = { minUnit = 99 },
    [7001] = { minUnit = 100 }, [2678] = { minUnit = 50 },
    -- recipe items: 5001 (Buff Fish, you can learn it), 5002 (Tailoring: your alt lacks it), 5003 (Tailoring: your alt
    -- knows it), 5004 (Known Stew: you know it), 5005 (Tailoring: a vendor sells it for less)
    [5001] = { minUnit = 900 }, [5002] = { minUnit = 300 }, [5003] = { minUnit = 10 }, [5004] = { minUnit = 10 }, [5005] = { minUnit = 5000 } } }
  COOK, KNOWN, USESAUC = 150, { [100] = true }, false
  CraftersJournal = {
    db = { scans = { ["r"] = SCAN }, known = { ["Alt-Realm"] = { Tailoring = { 201 } } } }, RealmKey = function() return "r" end,
    OnScanComplete = function() end,
    GetProfessionSkill = function(_, line) if line == 185 then return COOK, 225 end end,
    IsRecipeKnown = function(_, id) return KNOWN[id] == true end,
    Scanner = { UsesAuctionator = function() return USESAUC end },
    PROFESSIONS = { { key = "Cooking" }, { key = "Tailoring" } },
    ProfLabel = function(_, k) return k end, HasSpecialization = function() return true end,
    CharKey = function() return "Me-Realm" end,
    Data = {
      Tailoring = { skillLine = 197, recipes = {
        [200] = { name = "Alt Robe", train = 50, scroll = 5002, r = {}, out = { 9001, 1 } },
        [201] = { name = "Known Robe", train = 50, scroll = 5003, r = {}, out = { 9001, 1 } },
        [202] = { name = "Vendor Gloves", train = 50, scroll = 5005, scrollPrice = 400, r = {}, out = { 9001, 1 } },
      } },
      Cooking = { skillLine = 185, recipes = {
        [100] = { name = "Known Stew", train = 50, fee = 100, scroll = 5004, r = { { 7001, 1 }, { 2678, 1 } }, out = { 2003, 1 } },
        [101] = { name = "Trainer Pie", train = 100, fee = 500, r = { { 7002, 2 } }, out = { 2004, 1 } },
        [102] = { name = "Too Hard", train = 200, fee = 500, r = { { 7001, 1 } }, out = { 2002, 1 } },
        [103] = { name = "Buff Fish", train = 50, scroll = 5001, scrollPrice = 1200, r = { { 7001, 2 } }, out = { 2201, 1 } },
        [104] = { name = "Horde Only", train = 1, fee = 1, faction = "Horde", r = { { 7001, 1 } }, out = { 2004, 1 } },
        [105] = { name = "High Level", train = 1, fee = 1, r = { { 7001, 1 } }, out = { 2005, 1 } },
        [106] = { name = "Not Food", train = 1, fee = 1, r = { { 7001, 1 } }, out = { 9001, 1 } },
      } },
      VendorPrices = { [2678] = 4 },
      ItemSources = { [5001] = { v = { 10, 11 } }, [5002] = { d = { 1 } }, [5005] = { v = { 11 } } },
      NPCs = { [10] = { "Horde Vendor", "H" }, [11] = { "Ally Vendor", "A" } },
    },
  }
  function SetItemRef() end
  MasterOptions_Modules = { RegisterCommand = function(w, fn) if w == 'restock' then RESTOCKCMD = fn end end }
  function hooksecurefunc(t, k, fn) if type(t) == 'string' then t, k, fn = _G, t, k end local o = t[k]; t[k] = function(...) local r = o(...); fn(...); return r end end
  Auctionator = {
    EventBus = { Register = function(_, obj, events) LISTENER = obj end },
    IncrementalScan = { Events = { ScanComplete = "quick_done" } }, FullScan = { Events = { ScanComplete = "full_done" } },
    State = { IncrementalScanFrameRef = { InitiateScan = function() QUICKS = (QUICKS or 0) + 1 end } },
  }
  AuctionHouseFrame = { SearchBar = { SearchBox = { SetText = function(_, t) SEARCHED = t end }, StartSearch = function() end },
    SetDisplayMode = function() end, SetTitle = function(_, t) TITLE = t end, GetFrameLevel = function() return 1 end,
    Tabs = { { name = "Buy" }, { name = "Sell" } } }
  AuctionHouseFrameDisplayMode = { Buy = {} }
  MasterOptionsDB = {}
  function Ids(list) local o = {} for _, e in ipairs(list) do o[#o + 1] = e.itemID end return table.concat(o, ",") end
  function L(section, mode) return Ids(MasterOptions_CheapConsumables.Lists(section, mode)) end
  function Find(list, id) for _, e in ipairs(list) do if e.itemID == id then return e end end end
''')
libs = _os.path.join(_os.path.dirname(_os.path.dirname(_os.path.dirname(_os.path.abspath(_sys.argv[1])))), "Libs")
lua.execute("function PanelTemplates_TabResize() end; function PanelTemplates_DeselectTab(t) t.selected = false end; function PanelTemplates_SelectTab(t) t.selected = true end")
for lib in ("LibStub.lua", "LibAHTab.lua"):
    lua.eval("function(s, n) return load(s, '=' .. n) end")(open(_os.path.join(libs, lib), encoding="utf-8").read(), lib)()
lua.eval("function(s) return load(s, '=p') end")(src)("MasterOptions_CraftersJournal_CheapConsumables")
# Pattern Market (its sibling: the same fake game, the same scans)
pm = _os.path.join(_os.path.dirname(_os.path.abspath(_sys.argv[1])), "CraftersJournal_PatternMarket.lua")
lua.eval("function(s) return load(s, '=pm') end")(module_source(pm))("MasterOptions_CraftersJournal_PatternMarket")
E, X = lua.eval, lua.execute

check("Food, Best: the most health first, the cheaper of two the same; what needs a higher level, drinks, buff food left out",
      E('L("food", "best")'), "2003,2002,2004,2102,2001")
check("Food, Best value: health per gold, among what's at least half as good as the best (the 1-copper bread doesn't win)",
      E('L("food", "value")'), "2004,2003,2102,2002")
check("...a food you can cook: the cheaper of its reagents and the auction house counts, both known",
      E('(function(e) return e.price .. " " .. e.buy .. " " .. e.cost .. " " .. e.prof .. " " .. #e.reagents end)(Find(MasterOptions_CheapConsumables.Lists("food", "best"), 2003))'), "104.0 300 104.0 Cooking 2")
check("Drink: by the mana (one that restores both is food and drink)", E('L("drink", "best")'), "2101,2102")
X('MANA = false; MasterOptions_CheapConsumables.Stale()')
check("...a character without mana: no drinks", E('L("drink", "best")'), "")
X('MANA = true; MasterOptions_CheapConsumables.Stale()')
check("Buff food: Well Fed, and food that does something else than restore", E('L("buff", "best")'), "2201,2202")
check("...the buff it gives", E('Find(MasterOptions_CheapConsumables.Lists("buff", "best"), 2201).buff'), "8 Stamina and Spirit")
# buff food by what it's worth to your spec: CheapUpgrades' weights (a hunter: Agility 1, ranged AP 0.45, no Spirit)
X('''
  for id, lvl in pairs({ [2203] = 25, [2204] = 25, [2205] = 20, [2206] = 25 }) do ITEMS[id] = { 0, 5, lvl } end
  FOOD[2203], FOOD[2204], FOOD[2205], FOOD[2206] = { 874, 0 }, { 874, 0 }, { 552, 0 }, { 874, 0 }
  TIPS[2203] = { "Use: Restores 874 health over 27 sec. If you spend at least 10 seconds eating you will become well fed and gain 20 Agility and 20 Spirit for 30 min." }
  TIPS[2204] = { "Use: Restores 874 health over 27 sec. If you spend at least 10 seconds eating you will become well fed. Well Fed: increases your attack power by 40 and your Spirit by 20 for 30 min." }
  TIPS[2205] = { "Use: Restores 552 health over 27 sec. If you spend at least 10 seconds eating you will become well fed and gain 12 Spirit for 15 min." }
  TIPS[2206] = { "Use: Restores 874 health over 27 sec. If you spend at least 10 seconds eating you will become well fed and gain 10 critical strike rating and 20 Spirit for 30 min." }
  SCAN.items[2203], SCAN.items[2204], SCAN.items[2205], SCAN.items[2206] = { minUnit = 2000 }, { minUnit = 500 }, { minUnit = 100 }, { minUnit = 900 }
  CheapUpgrades = { GetWeights = function() return { AGILITY = 1, RANGED_ATTACK_POWER = 0.45, CRIT = 9, SPIRIT = 0 }, 'your profile "GearMatic"' end }
  MasterOptions_CheapConsumables.Stale()
''')
check("Buff food, Best: worth to your spec - 20 Agility, 40 attack power (ranged AP's weight), 1% crit, 8 Stamina (a little), Spirit nothing",
      E('L("buff", "best")'), "2203,2204,2206,2201,2205,2202")
check("...the scores: 20 Agility = 20, 40 AP at 0.45 = 18, 10 crit rating at 9 per 1% (14 rating) = 6.43, 8 Stamina at 0.1",
      E('(function(l) local o = {} for _, id in ipairs({ 2203, 2204, 2206, 2201 }) do o[#o + 1] = ("%.2f"):format(Find(l, id).score) end return table.concat(o, " ") end)(MasterOptions_CheapConsumables.Lists("buff", "best"))'),
      "20.00 18.00 6.43 0.80")
check("Buff food, Best value: worth per gold, among what's at least half as good as the best", E('L("buff", "value")'), "2204,2203")
X('CheapUpgrades = nil; MasterOptions_CheapConsumables.Stale()')
check("...without CheapUpgrades: by the level it needs (the same level: the cheapest first), as before", E('L("buff", "best")'), "2204,2201,2202,2206,2203,2205")
X('for _, id in ipairs({ 2203, 2204, 2205, 2206 }) do SCAN.items[id] = nil end; MasterOptions_CheapConsumables.Stale()')
check("Health potions: the most health first (the middle of the range); none above your level, no elixirs", E('L("health", "best")'), "4002,4001,4005")
check("...Best value: health per gold, among those at least half as good", E('L("health", "value")'), "4001,4002")
check("...the middle of its range", E('Find(MasterOptions_CheapConsumables.Lists("health", "best"), 4001).stat'), 320)
check("Mana potions: 1,200 read whole; one that restores both is in both", E('L("mana", "best") .. ":" .. Find(MasterOptions_CheapConsumables.Lists("mana", "best"), 4004).stat // 1 .. ":" .. Find(MasterOptions_CheapConsumables.Lists("mana", "best"), 4005).stat // 1'), "4004,4005:1200.0:120.0")
check("Other potions: what neither heals nor gives mana at once, by level; Best value: the cheapest", (E('L("potion", "best")'), E('L("potion", "value")')), ("4007,4006", "4006,4007"))
check("...what it does, without its cooldown", E('Find(MasterOptions_CheapConsumables.Lists("potion", "best"), 4006).buff'), "Increases run speed by 50% for 15 sec.")
X('MANA = false; MasterOptions_CheapConsumables.Stale()')
check("...a character without mana: no mana potions, health potions still", (E('L("mana", "best")'), E('L("health", "best")')), ("", "4002,4001,4005"))
X('MANA = true; MasterOptions_CheapConsumables.Stale()')
check("Ammo: only the kind your ranged weapon fires (a bow: arrows), the most damage first", E('L("ammo", "best")'), "3001,3003")
check("...nothing that isn't food, drink or ammo", E('Find(MasterOptions_CheapConsumables.Lists("food", "best"), 9001)'), None)

# bandages, cures, what's made for your class (Forever's tooltips); made with a recipe you know, listed or not
X('''SKILL = 150; function GetProfessions() return nil, nil, nil, 4 end; function GetProfessionInfo(i) return "First Aid", 1, SKILL, 300, 1, 1, 129 end
  for id, i in pairs({ [6001] = { 7, 0, "Use: Heals 1000 damage over 8 sec.", "Requires First Aid (150)", 60 }, [6002] = { 7, 0, "Use: Heals 2504 damage over 8 sec.", "Requires First Aid (225)", 5 },
    [6003] = { 7, 0, "Use: Heals 640 damage over 8 sec.", "Requires First Aid (115)", 10 }, [6004] = { 8, 0, "Use: Target is cured of poisons up to level 25. (1 Min Cooldown)", "", 30 },
    [6005] = { 8, 0, "Use: Target is cured of diseases up to level 35. Not usable in combat. (1 Min Cooldown)", "", 30 }, [6006] = { 8, 0, "Use: Cures diseases and neutralizes poisons up to level 35.", "", 90 },
    [6007] = { 5, 5, "Use: Instantly restores 100 energy. (5 Min Cooldown)", "Classes: |cfffff468Rogue|r, |cffff7c0aDruid|r", 70 }, [6008] = { 1, 25, "Use: Increases Rage by 30 to 60.", "Classes: Warrior, Druid", 80 },
    [6009] = { 7, 0, "Use: Heals 2000 damage over 8 sec. Usable only inside Warsong Gulch.", "", 1 } }) do
    ITEMS[id] = { 0, i[1], i[2] }; TIPS[id] = { i[4], i[3] }; SCAN.items[id] = { minUnit = i[5] }
  end
  ITEMS[6010], TIPS[6010] = { 0, 7, 0 }, { "Requires First Aid (80)", "Use: Heals 161 damage over 7 sec." }
  SCAN.items[7003] = { minUnit = 20 }; ITEMS[7003] = { 7, 5, 0 }; ITEMS[7004] = { 7, 5, 0 }
  CraftersJournal.Data.FirstAid = { skillLine = 129, recipes = { [300] = { name = "Bandage", r = { { 7003, 1 } }, out = { 6001, 1 } }, [301] = { name = "Old Bandage", r = { { 7003, 2 } }, out = { 6010, 4 } },
    [302] = { name = "Unknown", r = { { 7003, 1 } }, out = { 6003, 1 } } } }
  KNOWN[300], KNOWN[301] = true, true
  MasterOptions_CheapConsumables.Stale()''')
check("First aid: bandages by what they heal (none above your First Aid or for a battleground), then poison and disease cures; one you can make is there unlisted",
      E('L("aid", "best")'), "6001,6003,6010,6006,6004,6005")
check("...Best value: what you get per gold, what you make at its reagents' cost", E('L("aid", "value")'), "6003,6001,6004,6006,6005")
check("...made by you: the reagents' cost for one; not on the auction house: no price to buy",
      E('(function(l) local a, b, c = Find(l, 6001), Find(l, 6010), Find(l, 6003); return a.price == 20 and a.buy == 60 and b.price == 10 and b.buy == nil and c.cost == nil end)(MasterOptions_CheapConsumables.Lists("aid", "best"))'), True)
check("Your class: nothing made for a hunter; not among buff food either", (E('L("class", "best")'), E('Find(MasterOptions_CheapConsumables.Lists("buff", "best"), 6007)')), ("", None))
X('''ALIAS, NEXT = {}, 6100
  function Reread(id) local old = ALIAS[id] or id; NEXT = NEXT + 1; ALIAS[id] = NEXT
    ITEMS[NEXT], TIPS[NEXT], SCAN.items[NEXT], SCAN.items[old] = ITEMS[old], TIPS[old], SCAN.items[old], nil end''')
X('OWNCLASS = UnitClass; UnitClass = function() return "Rogue", "ROGUE" end; Reread(6007); Reread(6008); MasterOptions_CheapConsumables.Stale()')
check("...a rogue: Thistle Tea, no rage potions", E('L("class", "best")'), E("tostring(ALIAS[6007])"))
X('''UnitClass = function() return "Druid", "DRUID" end; Reread(6007); Reread(6008); MasterOptions_CheapConsumables.Stale()''')
check("...a druid: rage potions too, still among the other potions", (E('L("class", "best")'), E("tostring(ALIAS[6008])") in E('L("potion", "best")')), (E("ALIAS[6007] .. ',' .. ALIAS[6008]"), True))
X('UnitClass = OWNCLASS; for id in pairs(ALIAS) do SCAN.items[ALIAS[id]] = nil end; SCAN.items[6007], SCAN.items[6008] = nil, nil; MasterOptions_CheapConsumables.Stale()')

# elixirs, flasks and scrolls (Forever's tooltips)
X("""for id, i in pairs({ [6201] = { 2, 27, "Increases Agility by 15 for 1 hour. (3 Sec Cooldown)", 300 }, [6202] = { 2, 20, "Increases Agility by 8 and chance to get a critical hit by 2%. Lasts for 30 min.", 900 },
    [6203] = { 3, 30, "Increases the player's maximum health by 1200 for 2 hrs. You can only have the effect of one flask at a time.", 9000 }, [6204] = { 4, 25, "Increases the target's Agility by 9 for 30 min.", 30 },
    [6205] = { 4, 20, "Increases the target's Spirit by 7 for 30 min.", 5 }, [6206] = { 2, 8, "Allows the Imbiber to breathe water for 30 min.", 10 }, [6207] = { 2, 38, "Increases Agility by 25 for 1 hour.", 1 } }) do
    ITEMS[id], TIPS[id], SCAN.items[id] = { 0, i[1], i[2] }, { "Use: " .. i[3] }, { minUnit = i[4] } end
  SCAN.items[4008] = nil; W = { AGILITY = 1, CRIT = 9, SPIRIT = 0 }; CheapUpgrades = { GetWeights = function() return W, "x" end }; MasterOptions_CheapConsumables.Stale()""")
check("Elixirs: elixirs, flasks and scrolls by what they're worth to your spec; worthless ones and those without stats last, none above your level",
      E('L("elixir", "best")'), "6202,6201,6203,6204,6205,6206")
check("...Best value: worth per gold, each against the best of its kind; nothing worthless", E('L("elixir", "value")'), "6204,6201,6202,6203")
check("...water breathing: no stats to rate; not among the other potions",
      E('(function(e) return e.unrated and e.score == nil and e.brew == "Elixir" end)(Find(MasterOptions_CheapConsumables.Lists("elixir", "best"), 6206)) and not L("potion", "best"):find("62")'), True)
def worth(use, w): return E('MasterOptions_Shared.BuffWorth("%s", { %s })' % (use, w))
check("what a buff gives is read right: schools, healing, both stats, mana, resistance", (
      worth("Increases spell fire damage by up to 10 for 30 min.", "FIRE_DAMAGE_DONE = 1, SPELL_POWER = 5"), worth("Drink to increase nature spell damage by up to 40. Lasts for 30 min.", "NATURE_DAMAGE_DONE = 1, SPELL_POWER = 5"),
      worth("Drink to increase healing done by spells and effects by up to 30. Lasts 30 min.", "HEALING = 1"), worth("Increases damage done by magical spells and effects by up to 150 for 2 hrs.", "SPELL_POWER = 1"),
      worth("Increases Strength and Stamina by 18 for 1 hour.", "STRENGTH = 1, STAMINA = 0.5"), worth("Drink to gain 400 Maximum Health and 500 Armor. Lasts for 30 min.", "STAMINA = 1, ARMOR = 0.1"),
      worth("Drink to restore 9 health and 10 mana every 5 sec. Lasts for 30 min.", "MP5 = 2"), worth("Drink to increase your Intellect by 25 and chance to critically hit by 2%. Lasts for 30 min.", "INTELLECT = 1, SPELL_CRIT = 10"),
      worth("Increases the player's maximum Mana by 2000 for 2 hrs.", "INTELLECT = 0.15"), worth("Increases your resistance to all schools of magic by 25 for 2 hrs.", "STAMINA = 1")),
      (10, 40, 30, 150, 27, 90, 20, 45, 20, None))
X('CheapUpgrades = nil; MasterOptions_CheapConsumables.Stale()')
check("...without CheapUpgrades: by the level they need", E('L("elixir", "best")'), "6203,6201,6204,6205,6202,6206")

# For you: one of each kind for your class, spec and weapon (Forever's tooltips)
X('''for id, i in pairs({ [6301] = { 25, "Increase sharp weapon damage by 6 for 30 minutes.", 40 }, [6302] = { 25, "Increase the damage of a blunt weapon by 6 for 30 minutes.", 40 },
    [6303] = { 15, "Increase sharp weapon damage by 4 for 30 minutes.", 10 }, [6304] = { 24, "When applied to a melee weapon it gives a 15% chance of casting Shadowbolt III at the opponent when it hits. Lasts 30 minutes.", 5 },
    [6305] = { 30, "While applied to target weapon it increases spell damage and healing by up to 16. Lasts for 30 minutes.", 90 },
    [6306] = { 20, "While applied to target weapon it restores 5 mana to the caster every 5 seconds and increases healing done by up to 10. Lasts for 30 minutes.", 90 } }) do
    ITEMS[id], TIPS[id], SCAN.items[id] = { 0, 6, i[1] }, { "Use: " .. i[2] }, { minUnit = i[3] } end
  ITEMS[8001], ITEMS[8002], ITEMS[8003] = { 2, 7, 1 }, { 2, 4, 1 }, { 2, 10, 1 } -- (a sword, a mace, a staff)
  HANDS = { [16] = 8001 }; GetInventoryItemID = function(_, slot) return HANDS[slot] end; UnitAttackSpeed = function() return 2, HANDS[17] and 1.5 or nil end
  W = { STRENGTH = 2, AGILITY = 1, ATTACK_POWER = 1, DPS = 5 }
  CheapUpgrades = { GetWeights = function() return W, "x" end, GetSpec = function() return { key = "ARMS", name = "Arms" } end }
  SPELLS = {}; IsPlayerSpell = function(id) return SPELLS[id] == true end
  function As(name, token) UnitClass = function() return name, token end; MasterOptions_CheapConsumables.Stale() end
  function Pick(label, mode) for _, e in ipairs(MasterOptions_CheapConsumables.Lists("you", mode or "best")) do if e.pick == label then return e.itemID, e end end end
  function Picked() local o = {} for _, e in ipairs(MasterOptions_CheapConsumables.Lists("you", "best")) do o[#o + 1] = e.pick end return table.concat(o, ",") end
  MANA = false; As("Warrior", "WARRIOR")''')
check("For you, a warrior with a sword: one of each kind, nothing worthless (no buff food with Strength here but Stamina's), no mana",
      E("Picked()"), "Buff food,Elixir,Flask,Scroll,Weapon,Arrows,Health potion,Food,Bandage")
check("...the first of each list: the best elixir for the spec, potion, food, bandage", (E('(Pick("Elixir"))'), E('(Pick("Health potion"))'), E('(Pick("Food"))'), E('(Pick("Bandage"))')), (6201, 4002, 2003, 6001))
check("...the sharpening stone for the sword: 6 damage at speed 2, 5 a point; no chance-of-a-Shadowbolt oil", (E('(Pick("Weapon"))'), E('select(2, Pick("Weapon")).score')), (6301, 15))
X("HANDS = { [16] = 8002 }; MasterOptions_CheapConsumables.Stale()")
check("...a mace: the weightstone", E('(Pick("Weapon"))'), 6302)
X("HANDS = { [16] = 8002, [17] = 8001 }; W.DPS = nil; MasterOptions_CheapConsumables.Stale()")
check("...a mace and a sword, weights without weapon damage: attack power's, the main hand first", (E('(Pick("Weapon"))'), E('select(2, Pick("Weapon")).score')), (6302, 42))
X("HANDS = {}; MasterOptions_CheapConsumables.Stale()")
check("...nothing in hand: none", E('(Pick("Weapon"))'), None)
X('HANDS = { [16] = 8001 }; As("Shaman", "SHAMAN")')
check("a shaman who fights: no stone over the weapon's own imbue", E('(Pick("Weapon"))'), None)
X('HANDS = { [16] = 8003 }; MANA = true; W = { HEALING = 1, MP5 = 3, INTELLECT = 0.5 }; As("Priest", "PRIEST")')
check("a healer: the mana oil (5 mana every 5 at 3, 10 healing) over more spell damage and healing; a mana potion and a drink too",
      (E('(Pick("Weapon"))'), E('select(2, Pick("Weapon")).score'), E('(Pick("Mana potion"))'), E('(Pick("Drink"))')), (6306, 25, 4004, 2101))
X('W = { SPELL_POWER = 1, INTELLECT = 0.5 }; As("Mage", "MAGE")')
check("a mage: the wizard oil; food and drink to buy", (E('(Pick("Weapon"))'), E('Pick("Food") ~= nil and Pick("Drink") ~= nil')), (6305, True))
X("SPELLS = { [587] = true, [5504] = true }; MasterOptions_CheapConsumables.Stale()")
check("...who conjures them: neither", (E('(Pick("Food"))'), E('(Pick("Drink"))')), (None, None))
# a rogue's poisons: made, not bought; free with the Legacy perk Reagent Economy
X('''NAMES = { [6947] = "Instant Poison", [6949] = "Instant Poison II", [8926] = "Instant Poison IV", [2892] = "Deadly Poison", [3775] = "Crippling Poison" }
  local own = GetItemInfo; GetItemInfo = function(id) local r = { own(id) }; if r[1] and NAMES[id] then r[1] = NAMES[id] end return table.unpack(r, 1, 10) end
  for id, lvl in pairs({ [6947] = 20, [6949] = 28, [8926] = 44, [2892] = 30, [3775] = 20 }) do ITEMS[id], TIPS[id] = { 0, 8, lvl }, { "Classes: Rogue", "Use: Coats a weapon with poison that lasts for 30 minutes." } end
  CraftersJournal.Data.VendorPrices[3372] = 40
  HANDS, W, MANA, SPELLS = { [16] = 8001 }, { AGILITY = 1, ATTACK_POWER = 0.5, DPS = 5 }, false, {}; As("Rogue", "ROGUE")''')
check("a rogue who knows no poison yet: a sharpening stone", (E('(Pick("Weapon"))'), E('(Pick("Main hand poison"))')), (6301, None))
X("SPELLS = { [8681] = true, [8687] = true, [11341] = true, [2835] = true, [3420] = true }; MasterOptions_CheapConsumables.Stale()")
check("...who makes them: the highest Instant and Deadly Poison usable, no stone, no Crippling", (E('(Pick("Main hand poison"))'), E('(Pick("Off hand poison"))'), E('(Pick("Weapon"))'), "Crippling" in E("Picked()")), (6949, 2892, None, False))
check("...Class lists all three kinds, each rank", E('L("class", "best")'), "3775,2892,6949,6947")
check("...a reagent without a known price: what it costs isn't known", E('(function(e) return e.unsure and e.cost == 40 and e.prof == "Poisons" and not e.free and e.make.vendor end)(select(2, Pick("Main hand poison")))'), True)
X("SPELLS[1262662] = true; MasterOptions_CheapConsumables.Stale()")
check("...with Reagent Economy: free, nothing to put on a shopping list", E('(function(e) return e.free and e.price == 0 and not e.unsure and e.make == nil end)(select(2, Pick("Main hand poison")))'), True)
check("...only the poisons: what a profession makes still costs its reagents", E('select(2, Pick("Bandage")).price'), 20)
X('GetRealmName = GetRealmName or function() return "" end; MasterOptionsDB.reagentEconomy = { [MasterOptions_Shared.CharacterKey()] = false }; MasterOptions_CheapConsumables.Stale()')
check("...said you don't have it: not free", E('select(2, Pick("Main hand poison")).free'), False)
X('MasterOptionsDB.reagentEconomy[MasterOptions_Shared.CharacterKey()] = true; SPELLS[1262662] = nil; MasterOptions_CheapConsumables.Stale()')
check("...said you do: free", E('select(2, Pick("Main hand poison")).free'), True)
X('CheapUpgrades = nil; MasterOptions_CheapConsumables.Stale()')
check("without stat weights: nothing that depends on them", E("Picked()"), "Main hand poison,Off hand poison,Arrows,Health potion,Food,Bandage")
X('''FORYOU = function() CheapUpgrades = { GetWeights = function() return W, "x" end, GetSpec = function() return { name = "Combat" } end }; SPELLS = { [8687] = true, [1225503] = true }; As("Rogue", "ROGUE")
    C_Item = { GetItemCount = function(id) return id == 6949 and 12 or 0 end } end
  DONE = function() W = { AGILITY = 1, CRIT = 9, SPIRIT = 0 }; CheapUpgrades, C_Item, MasterOptionsDB.reagentEconomy, SPELLS, MANA, HANDS = nil, nil, nil, {}, true, {}; for id = 6301, 6306 do SCAN.items[id] = nil end; UnitClass = OWNCLASS; MasterOptions_CheapConsumables.Stale() end
  DONE()''')

# the scans: Auctionator's quick scan (newer than Crafter's Journal's) over it; Crafter's Journal's newer scan after it
check("Master Options' one feed hooked Auctionator's scans", E("LISTENER ~= nil"), True)
X('''LISTENER:ReceiveEvent("quick_done", {
  { itemKey = { itemID = 2002 }, minPrice = 100, totalQuantity = 3 },
  { itemKey = { itemID = 2004 }, minPrice = 1, totalQuantity = 1, containsOwnerItem = true } })''')
check("Auctionator's quick scan: its lower price used (your own lone listing not)", E('L("food", "best")'), "2002,2003,2004,2102,2001")
check("...the price from it", E('Find(MasterOptions_CheapConsumables.Lists("food", "best"), 2002).price'), 100)
X('SCAN.time = NOW + 10; CraftersJournal:OnScanComplete(SCAN, true)')
check("Crafter's Journal's newer scan: its prices again (Auctionator's older rows dropped)", E('Find(MasterOptions_CheapConsumables.Lists("food", "best"), 2002).price'), 400)
X('''USESAUC = true; NOW = NOW + 100; LISTENER:ReceiveEvent("full_done", {
  { replicateInfo = { "x", "t", 1, 1, true, 1, 0, 0, 0, 7, 0, false, nil, "Seller", "x", 0, 2002, true } } })''')
check("Auctionator's full scan while Crafter's Journal reads it itself: not read twice", E('Find(MasterOptions_CheapConsumables.Lists("food", "best"), 2002).price'), 400)
X('''USESAUC = false; LISTENER:ReceiveEvent("full_done", {
  { replicateInfo = { "x", "t", 1, 1, true, 1, 0, 0, 0, 7, 0, false, nil, "Seller", "x", 0, 2002, true } },
  { replicateInfo = { "x", "t", 1, 1, true, 1, 0, 0, 0, 1, 0, false, nil, "Me", "x", 0, 2002, true } } })''')
check("...when it doesn't: read here (your own auction left out)", E('Find(MasterOptions_CheapConsumables.Lists("food", "best"), 2002).price'), 7)

# a whole quick scan (not a few rows): what isn't in it is sold out
X("""NOW = NOW + 100; ROWS = {}
  for id, e in pairs(SCAN.items) do if id ~= 2002 and id ~= 7001 then ROWS[#ROWS + 1] = { itemKey = { itemID = id }, minPrice = e.minUnit, totalQuantity = 2 } end end
  LISTENER:ReceiveEvent("quick_done", ROWS)""")
check("a newer whole scan without it: sold out, not listed at the old price", E('L("food", "best")'), "2003,2004,2102,2001")
check("...a reagent sold out: its last price still known", E("(MasterOptions_Shared.AuctionNow.Price(7001, SCAN.items, SCAN.time, true))"), 100)
X("""LISTENER:ReceiveEvent("full_done", { { replicateInfo = { "x", "t", 1, 1, true, 1, 0, 0, 0, 7, 0, false, nil, "Seller", "x", 0, 2002, true } } })""")
# an item two modules want: each told when it's in
X("""GOT, LOADING = "", {}; Item = { CreateFromItemID = function() return { ContinueOnItemLoad = function(_, fn) LOADING[#LOADING + 1] = fn end } end }
  local a, b = function() GOT = GOT .. "a" end, function() GOT = GOT .. "b" end
  for _ = 1, 2 do MasterOptions_Shared.LoadItem(777, a); MasterOptions_Shared.LoadItem(777, b) end
  for _, fn in ipairs(LOADING) do fn() end; Item = nil""")
check("an item two modules wait for: both told, once each", E("GOT"), "ab")

# Cooking
X('R = MasterOptions_CheapConsumables.Recipes(); function RIds() local o = {} for _, e in ipairs(R) do o[#o + 1] = e.spellID end table.sort(o) return table.concat(o, ",") end')
check("Cooking: known and learnable now (your skill, faction), food you can eat - not too hard, the other faction's, too high, not food",
      E("RIds()"), "100,101,103")
check("...a known one: reagents at the cheaper of vendor and auction house, against buying it",
      E("(function() local e = Find(R, 2003); return e.known and e.cost == 104 and e.buy == 300 and e.reagents[2].from == 'vendor' end)()"), True)
check("...learnable at the trainer: where, and the fee; a reagent without a price marked",
      E("(function() local e = Find(R, 2004); return not e.known and e.learn:find('Cooking trainer') ~= nil and e.partial end)()"), True)
check("...a recipe from a vendor: your faction's vendor named, its price",
      E("(function() local l = Find(R, 2201).learn; return l:find('Ally Vendor') ~= nil and l:find('Horde Vendor') == nil and l:find('more') == nil end)()"), True)
check("...buff food from a recipe: in the buff part", E("Find(R, 2201).section"), "buff")
X('SCAN.items[2004].minUnit = 5000; R = MasterOptions_CheapConsumables.Recipes()')
check("...Best value: one with a reagent nobody has a price for goes last, however cheap it looks",
      (E('(function(l) return l[#l].itemID end)(MasterOptions_CheapConsumables.Lists("cook", "value"))'), E("Find(R, 2004).buy > Find(R, 2004).cost")), (2004, True))
X('SCAN.items[2004].minUnit = 50; COOK = nil')
check("without Cooking: none, and why", E("select(2, MasterOptions_CheapConsumables.Recipes())"), "You don't have Cooking - learn it at a Cooking trainer to cook your own food.")
X('COOK = 150')

# Patterns: recipe items on the auction house one of your characters is missing (Crafter's Journal's word)
check("Pattern Market, Best: yours to learn now first, then your alts'; one a vendor sells for less last; known ones not listed",
      E('Ids(MasterOptions_PatternMarket.List("best"))'), "5001,5002,5005")
check("Pattern Market, Best value: the cheapest first (a vendor's cheaper one still last)", E('Ids(MasterOptions_PatternMarket.List("value"))'), "5002,5001,5005")
check("...Alts too off: only yours", E('Ids(MasterOptions_PatternMarket.List("best", true))'), "5001")
# Upgrades: GearMatic's verdict on what the recipe makes (Alt Robe 9001: an alt's upgrade; Vendor Gloves 9002: yours,
# CheapUpgrades +12%)
X('''
  ITEMS[9002] = { 4, 2, 0 }; CraftersJournal.Data.Tailoring.recipes[202].out = { 9002, 1 }
  VERDICT = { [9001] = { alt = true }, [9002] = { upgrade = true, skull = true } }
  GearMatic = { BagOverlay = { MarkerVerdict = function(link) return VERDICT[tonumber(link:match("item:(%d+)"))] or { upgrade = false } end } }
  CheapUpgrades = { ctx = {}, WatchedInfo = function(_, link) if link:find("item:9002") then return { { info = { state = "upgrade", pct = 12 } } } end return {} end }
''')
check("Pattern Market, Upgrades: an upgrade for you first (even one a vendor sells for less), then an alt's, then the rest",
      E('Ids(MasterOptions_PatternMarket.List("upgrades"))'), "5005,5002,5001")
check("...how big: CheapUpgrades' percent; GearMatic's best in slot",
      E('(function(e) return e.upgrade .. " " .. e.pct .. " " .. tostring(e.bis) end)(Find(MasterOptions_PatternMarket.List("upgrades"), 5005))'), "you 12 true")
X("""GetRealmName = function() return "" end; MasterOptionsDB.offSpec = { [MasterOptions_Shared.CharacterKey()] = "SV" }
  MasterOptions_GearMaticSpecKeeps = { BestFor = function(link) return link:find("item:9001") and { { spec = "Survival", pct = 8 } } or {} end }""")
check("...an upgrade for your off-spec: said with its name and GearMatic's percent, before an alt's",
      E('(function(e) return e.upgrade .. " " .. tostring(e.spec) .. " " .. tostring(e.pct) end)(MasterOptions_PatternMarket.List("upgrades")[2])'), "off Survival 8")
X("MasterOptionsDB.offSpec, MasterOptions_GearMaticSpecKeeps = nil, nil")
X('CraftersJournal.Data.Tailoring.recipes[202].bop = true')
check("...bound when made, and only an alt missing the recipe: not your upgrade", E('Ids(MasterOptions_PatternMarket.List("upgrades"))'), "5002,5001,5005")
X('CraftersJournal.Data.Tailoring.recipes[202].bop = nil; CraftersJournal.Data.Tailoring.recipes[202].out = { 9001, 1 }; GearMatic, CheapUpgrades = nil, nil')
X('P = MasterOptions_PatternMarket.List("best")')
check("...yours: learnable now, where else it comes from",
      E("(function() local e = Find(P, 5001); return e.you and e.learnNow and #e.alts == 0 and e.where:find('Ally Vendor') ~= nil end)()"), True)
check("...your alt's: named, and the drop it otherwise comes from",
      E("(function() local e = Find(P, 5002); return not e.you and e.alts[1] == 'Alt' and e.where == 'Recipe: a drop' end)()"), True)
check("...a vendor sells it for less: said", E("Find(P, 5005).cheaperAtVendor"), True)

# Restock: up to your keep numbers, the first of each section
X('''KEEPS, CARRY = { keepFood = 20, keepDrink = 20, keepPotion = 10 }, { food = { { id = 1, count = 8, value = 700 }, { id = 2, count = 40, value = 61 } }, drink = { { id = 3, count = 20, value = 1344 } }, health = {}, mana = {} }
  MasterOptions_KeepFood.Amount = function(k) return KEEPS[k] end
  MasterOptions_KeepFood.Lists = function() return CARRY.food, CARRY.drink, {}, { health = CARRY.health, mana = CARRY.mana } end
  function Stock() local l, none = MasterOptions_CheapConsumables.Restock(); local o = {} for _, e in ipairs(l) do o[#o + 1] = e.quantity .. "x" .. e.itemID end return table.concat(o, " ") .. "|" .. table.concat(none, ",") end
  DBC = MasterOptionsDB.cheapConsumables; DBC.mode = nil; MasterOptions_CheapConsumables.Stale()''')
check("Restock: what you're short of (the old bread doesn't count, the drink's enough), the best of each", E("Stock()"), "12x2002 10x4002 10x4004|")
X("MANA = false")
check("...no mana: no drink, no mana potions", E("Stock()"), "12x2002 10x4002|")
X("MANA = true; KEEPS.keepPotion = 0; KEEPS.keepFood = 5")
check("...Off, or enough carried: nothing", E("Stock()"), "|")
# ...and what you normally carry beside these; the bank; making it
X('''function Rest() local l, none, r = MasterOptions_CheapConsumables.Restock(); local o = {}
    for _, w in ipairs({ { "buy", l }, { "make", r.make }, { "vendor", r.vendor }, { "bank", r.bank } }) do for _, e in ipairs(w[2]) do o[#o + 1] = w[1] .. " " .. e.quantity .. "x" .. e.itemID end end
    return table.concat(o, ", ") .. "|" .. table.concat(none, ",") end
  KEEPS.keepFood, KEEPS.keepDrink, KEEPS.keepAid, KEEPS.keepClass, KEEPS.keepBuff = 0, 0, 20, 20, 0
  HABITS, MORE, BAGS, VAULT = {}, {}, {}, {}
  MasterOptions_RunningLow = { Habits = function() return HABITS end }
  C_Item = { GetItemCount = function(id, bank) return (BAGS[id] or 0) + (bank and VAULT[id] or 0) end }
  MasterOptions_KeepFood.Lists = function() return CARRY.food, CARRY.drink, {}, { health = CARRY.health, mana = CARRY.mana }, MORE end''')
check("bandages you don't normally carry: not restocked", E("Rest()"), "|")
X('HABITS.bandages = { name = "bandages", option = "keepAid", value = 1000, ids = { 6001 } }; MORE.bandages = { { id = 6001, count = 4, value = 1000 }, { id = 6010, count = 50, value = 161 } }')
check("...normally carried, making them is cheaper: the reagents; far weaker ones don't count", E("Rest()"), "buy 16x7003, make 16x6001|")
X("VAULT[6001] = 6; BAGS[7003] = 3; VAULT[7003] = 2")
check("...less what the bank has, and the reagents you have", E("Rest()"), "buy 5x7003, make 10x6001, bank 6x6001, bank 2x7003|")
X("VAULT[6001] = 60")
check("...all of it in the bank: nothing to buy or make", E("Rest()"), "bank 16x6001|")
X("VAULT, BAGS = {}, {}; KNOWN[300] = nil; MasterOptions_CheapConsumables.Stale()")
check("...you can't make them: bought", E("Rest()"), "buy 16x6001|")
X("HABITS.bandages.value = 2504; MORE.bandages = nil; SCAN6001 = SCAN.items[6001]; SCAN.items[6001] = nil; MasterOptions_CheapConsumables.Stale()")
check("...nothing near as good to be had: said, no worse ones", E("Rest()"), "|bandages")
X("SCAN.items[6001] = SCAN6001; SCAN.items[6005].minUnit = 500; KNOWN[300] = true; HABITS = { ['poison cures'] = { name = 'poison cures', option = 'keepAid', value = 25, ids = {} }, ['disease cures'] = { name = 'disease cures', option = 'keepAid', value = 35, ids = {} } }; MasterOptions_CheapConsumables.Stale()")
check("a cure for both: bought once", E("Rest()"), "buy 20x6006|")
X('''HABITS = { ["class:Instant Poison"] = { name = "Instant Poison", option = "keepClass", value = 28, ids = { 6949 } } }; MORE = { ["class:Instant Poison"] = { { id = 6949, count = 15, value = 28 } } }
  SPELLS = { [8687] = true }; ITEMS[2928], ITEMS[3372] = { 7, 0, 0 }, { 7, 0, 0 }; BAGS[3372] = 1; As("Rogue", "ROGUE")''')
check("a rogue's poisons: made, their reagents a vendor's", E("Rest()"), "make 5x6949, vendor 15x2928, vendor 4x3372|")
X("SPELLS[1262662] = true; MasterOptions_CheapConsumables.Stale()")
check("...free with Reagent Economy: only made", E("Rest()"), "make 5x6949|")
X('''SAIDR, print0 = {}, print; print = function(s) SAIDR[#SAIDR + 1] = s end; TIMERS = {}
  ITEMS6949 = ITEMS[6949]; GAVE = GetItemInfo; GetItemInfo = function(id) if id == 6949 and not CAME then return nil end return GAVE(id) end
  MasterOptions_CheapConsumables.Stale(); SetItemRef("addon:MasterOptions:restock"); EARLY = #SAIDR; CAME = true; Run()
  ONCE = table.concat(SAIDR, "/"); SAIDR = {}; RESTOCKCMD(""); Run(); TWICE = table.concat(SAIDR, "/"); print = print0; GetItemInfo = GAVE''')
check("the link: waits for the item's data, then says it; /mo restock the same", (E("EARLY"), "then make: 5x Instant Poison II." in E("ONCE"), E("ONCE == TWICE")), (0, True, True))
X('''DONE(); HABITS, MORE, BAGS = {}, {}, {}; MasterOptions_RunningLow = nil; KEEPS.keepDrink = 20
  MasterOptions_CheapConsumables.Stale()''')
X("KEEPS.keepPotion = 10; KEEPS.keepFood = 20")

# the tab
X('Fire("AUCTION_HOUSE_SHOW"); MasterOptions_CheapConsumables.Open()')
check("at the auction house: a Cheap Consumables tab, opened with its title", E("MasterOptionsCheapConsumables ~= nil and MasterOptionsCheapConsumables.shown and TITLE"), "Cheap Consumables")
X("FORYOU(); MasterOptionsCheapConsumables.sections.you.scripts.OnClick(); function Row(id) for _, r in ipairs(MasterOptionsCheapConsumables.rows) do if r.entry and r.entry.itemID == id then return r end end end")
check("For you shown: who for, what it's for, free to make, how many you have", E("""(function(r, h) return h.name.text == "For you: Combat Rogue" and h.value.text == "You have" and r.sub.text:find("Main hand poison") ~= nil
      and r.sub.text:find("no reagents needed") ~= nil and r.price.text:find("free") ~= nil and r.value.text == "12" end)(Row(6949), MasterOptionsCheapConsumables.headers)"""), True)
X("DONE()")
X('MasterOptionsCheapConsumables.sections.food.scripts.OnClick()')
check("...another section: its own headers again", E("MasterOptionsCheapConsumables.headers.name.text"), "Item")
check("...Food: its rows, the best first, health per gold", E("MasterOptionsCheapConsumables.rows[1].entry.itemID"), 2002)
check("...where the prices come from", "Auctionator's full scan" in (E("MasterOptionsCheapConsumables.status.text") or ""), True)
X('MasterOptionsCheapConsumables.sections.mana.scripts.OnClick()')
check("...Mana potions: what it restores", E("MasterOptionsCheapConsumables.rows[1].stat.text"), "1200 mana")
X('MasterOptionsCheapConsumables.sections.potion.scripts.OnClick()')
check("...Other potions: its effect", "12 mana every 5 sec" in (E("MasterOptionsCheapConsumables.rows[1].stat.text") or ""), True)
X('MasterOptionsCheapConsumables.sections.cook.scripts.OnClick()')
check("...Cooking: the recipes, a learnable one says where to learn it",
      any("Cooking trainer" in (E("MasterOptionsCheapConsumables.rows[%d].stat.text" % i) or "") for i in range(1, 4)), True)
X('MasterOptionsCheapConsumables.rows[1].scripts.OnClick(MasterOptionsCheapConsumables.rows[1])')
check("...a row's click: searched in Buy by its name", (E("SEARCHED") or "").startswith('"Item '), True)
X('''SAIDR, print0 = {}, print; print = function(s) SAIDR[#SAIDR + 1] = s end
  Auctionator.API = { v1 = { ConvertToSearchString = function(_, t) return t.searchString .. "x" .. t.quantity end, CreateShoppingList = function(_, n, s) RLIST = n .. ": " .. table.concat(s, ", ") end } }
  MasterOptionsCheapConsumables.restock.scripts.OnClick(); Run(); print = print0''')
check("Restock's click: Auctionator's list, said in chat", (E("RLIST"), "12x Item 2002" in (E("SAIDR[1]") or "")), ("Consumables: Item 2002x12, Item 4002x10, Item 4004x10", True))
X('CheapUpgrades = { GetWeights = function() return W, "x" end }; MasterOptions_CheapConsumables.Stale(); MasterOptionsCheapConsumables.sections.elixir.scripts.OnClick()')
check("Elixirs shown: the effect, its worth, its kind", E("(function(r, h) return r.stat.text:find('Agility by 8') ~= nil and r.value.text == '26.0' and r.sub.text:find('Elixir') ~= nil and h.value.text == 'Worth to your spec' end)(MasterOptionsCheapConsumables.rows[1], MasterOptionsCheapConsumables.headers)"), True)
X('CheapUpgrades = nil; MasterOptions_CheapConsumables.Stale()')
X('MasterOptionsCheapConsumables.sections.aid.scripts.OnClick()')
check("First aid shown: what it does, who makes it", E("(function(r) return r.entry.itemID == 6001 and r.stat.text:find('Heals 1000') ~= nil and r.sub.text:find('you make it') ~= nil end)(MasterOptionsCheapConsumables.rows[1])"), True)
X('''TIPLINES = {}; GameTooltip = { SetOwner = function() end, SetHyperlink = function() end, Show = function() end, Hide = function() end,
    AddLine = function(_, t) TIPLINES[#TIPLINES + 1] = t end, AddDoubleLine = function(_, a, b) TIPLINES[#TIPLINES + 1] = a .. "=" .. b end }
  for i = 1, 3 do local r = MasterOptionsCheapConsumables.rows[i]; r.scripts.OnEnter(r) end; TIPTEXT = table.concat(TIPLINES, "\\n")''')
check("...its tooltip: the reagents, what making saves; unlisted: make it", all(t in E("TIPTEXT") for t in
      ("You can make it (FirstAid).", "1x Item 7003", "Making saves", "for 4 of them", "Not on the auction house (at the last scan): make it.")), True)
check("Cheap Consumables has no Patterns section any more", E("MasterOptionsCheapConsumables.sections.patterns"), None)
X('MasterOptions_PatternMarket.Open(); MasterOptionsPatternMarket.best.scripts.OnClick()')
check("a Pattern Market tab of its own, with its title", E("MasterOptionsPatternMarket.shown and TITLE"), "Pattern Market")
check("...yours first, said so", "learn now" in (E("MasterOptionsPatternMarket.rows[1].who.text") or ""), True)
check("...the vendor's cheaper price shown in red", "vendor" in (E("MasterOptionsPatternMarket.rows[3].where.text") or ""), True)
# Ctrl-click: its materials on Crafter's Journal's shopping list
X('''LISTS, CTRL, SEARCHED = {}, true, nil
  CraftersJournal.Data.Cooking.recipes[103].r = { { 7001, 2 }, { 2678, 1 } }
  CraftersJournal.Shopping = { Lists = function() return LISTS end }
  function CraftersJournal:AddToShopping(kind, title, items, opts)
    for i = #LISTS, 1, -1 do if LISTS[i].key == opts.key then table.remove(LISTS, i) end end
    local l = { kind = kind, title = title, key = opts.key, items = items }; LISTS[#LISTS + 1] = l; return l end
  function IsControlKeyDown() return CTRL end
  function Listed() local o = {} for _, l in ipairs(LISTS) do for _, i in ipairs(l.items) do o[#o + 1] = i.itemID .. "x" .. i.quantity .. i.source .. i.unit end o[#o + 1] = l.title end return table.concat(o, " ") end
  FIRST = MasterOptionsPatternMarket.rows[1]; FIRST.scripts.OnClick(FIRST)''')
check("Ctrl-click: its materials on the shopping list, a vendor's bought there; not searched in Buy", (E("Listed()"), E("SEARCHED")), ("7001x2ah100 2678x1vendor4 Buff Fish", None))
X("FIRST.scripts.OnClick(FIRST)")
check("...again: for one more, on the same list", E("Listed()"), "7001x4ah100 2678x2vendor4 Buff Fish x2")
X("CTRL = false; FIRST.scripts.OnClick(FIRST)")
check("...a plain click: searched in Buy, as before", (E("#LISTS"), (E("SEARCHED") or "") != ""), (1, True))
X('MasterOptionsPatternMarket.alts.scripts.OnClick()')
check("...Alts too off: only yours left", E("MasterOptionsPatternMarket.rows[2].shown"), False)
X('MasterOptionsPatternMarket.alts.scripts.OnClick()')
X('function Type(box, t) box.text = t; box.scripts.OnTextChanged(box) end; Type(MasterOptionsPatternMarketSearch, "  DROP ")')
check("search: what matches - where else it comes from too, any case, spaces ignored", E("MasterOptionsPatternMarket.rows[1].entry.itemID .. ' ' .. tostring(MasterOptionsPatternMarket.rows[2].shown)"), "5002 false")
check("...the count says so", E("MasterOptionsPatternMarket.count.text"), "1-1 of 1")
X('Type(MasterOptionsPatternMarketSearch, "xyzzy")')
check("...nothing matches: said", E("MasterOptionsPatternMarket.empty.text"), 'Nothing here matches "xyzzy".')
X('Type(MasterOptionsPatternMarketSearch, "")')
check("...cleared: all of them again", E("MasterOptionsPatternMarket.rows[3].shown"), True)
X('MasterOptions_CheapConsumables.Open(); MasterOptionsCheapConsumables.sections.food.scripts.OnClick(); Type(MasterOptionsCheapConsumablesSearch, "item 2004")')
X('MasterOptionsCheapConsumables.stack.scripts.OnClick()')
check("Per stack: the price of a stack (20 of it), said in the header and under the name",
      E("(function(r) return r.price.text == MasterOptions_Shared.Money(r.entry.price * 20) and MasterOptionsCheapConsumables.headers.price.text == 'Price per stack' and r.sub.text:find('stack of 20') ~= nil end)(MasterOptionsCheapConsumables.rows[1])"), True)
X('MasterOptionsCheapConsumables.stack.scripts.OnClick()')
check("...off again: one", E("(function(r) return r.price.text == MasterOptions_Shared.Money(r.entry.price) and MasterOptionsCheapConsumables.headers.price.text == 'Price each' end)(MasterOptionsCheapConsumables.rows[1])"), True)
check("Cheap Consumables searches too: by the item's name", E("MasterOptionsCheapConsumables.rows[1].entry.itemID .. ' ' .. tostring(MasterOptionsCheapConsumables.rows[2].shown)"), "2004 false")
check("no errors", E("ERRS"), 0)
check.done()
