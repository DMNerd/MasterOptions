# GearMatic_LootRolls: a line under the item's name on each group loot roll (upgrade +N% for you, for an alt, binds
# to you, best in slot, Crafter's Journal plans, else not an upgrade and its vendor price); opt-in Greed on gear none
# of your characters wants (not bind on pickup, not a recipe or a plan's material).
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (the tests' folder, for -I)
import shared_lua
lua = shared_lua.module_test(sys.argv[1])
shared_lua.fake_frames(lua)
run, ev = lua.execute, lua.eval
check = shared_lua.Checks()
run(r'''-- rolls: id -> item, binds on pickup, may greed; items: id -> equip slot, vendor price; GearMatic's verdicts
  ROLLS = {
    [1] = { item = 101, bop = false, greed = true }, [2] = { item = 102, bop = false, greed = true },
    [3] = { item = 103, bop = true, greed = true }, [4] = { item = 104, bop = false, greed = true },
    [5] = { item = 105, bop = false, greed = true }, [6] = { item = 106, bop = true, greed = true },
  }
  ITEMS = { [101] = { "INVTYPE_CHEST", 1234 }, [102] = { "INVTYPE_HAND", 50 }, [103] = { "INVTYPE_HAND", 50 },
    [104] = { "INVTYPE_WAIST", 20500 }, [105] = { "", 300 }, [106] = { "INVTYPE_FEET", 0 } }
  VERDICT = { [101] = { upgrade = true, skull = true }, [102] = { alt = true }, [103] = { alt = true } }
  local function Link(id) return "|Hitem:" .. id .. "::|h[Item " .. id .. "]|h" end
  function GetLootRollItemLink(r) return ROLLS[r] and Link(ROLLS[r].item) end
  function GetLootRollItemInfo(r) local x = ROLLS[r]; return "tex", "n", 1, 2, x.bop, true, x.greed end
  C_Item = { GetItemInfo = function(link)
    local id = tonumber(tostring(link):match("item:(%d+)")); local it = ITEMS[id]
    if not it then return nil end
    return "Item " .. id, Link(id), 2, 10, 1, "Armor", "Cloth", 1, it[1], "tex", it[2] end }
  C_CurrencyInfo = { GetCoinTextureString = function(c) return c .. "c" end }
  GearMatic = { BagOverlay = { MarkerVerdict = function(link)
    local id = tonumber(link:match("item:(%d+)")); local v = VERDICT[id] or {}
    return { upgrade = v.upgrade == true, alt = v.alt == true, skull = v.skull == true } end } }
  CheapUpgrades = { ctx = {}, WatchedInfo = function(_, link) return { { info = { state = "upgrade", pct = 12 } } } end }
  MasterOptions_CraftersJournalKeep = { IsNeeded = function(id) return id == 105 end }
  ROLLED, SAID = {}, {}
  function RollOnLoot(r, how) ROLLED[#ROLLED + 1] = r .. ":" .. how end
  function print(s) SAID[#SAID + 1] = s end
  function hooksecurefunc(name, fn) local o = _G[name]; _G[name] = function(...) o(...); fn(...) end end
  function GroupLootFrame_OpenNewFrame() end
  -- the game's roll frames: GroupLootFrame1, 2
  local function RollFrame()
    local f = { hooks = {}, shown = false }
    function f:IsShown() return self.shown end
    function f:HookScript(k, fn) self.hooks[k] = fn end
    function f:CreateFontString()
      local t = {}
      for _, m in ipairs({ "SetPoint", "SetWidth", "SetJustifyH", "SetWordWrap" }) do t[m] = function() end end
      function t:SetText(s) self.text = s end
      function t:GetText() return self.text end
      return t
    end
    return f
  end
  GroupLootFrame1, GroupLootFrame2 = RollFrame(), RollFrame()
  function Open(frame, id) frame.rollID, frame.shown = id, true; GroupLootFrame_OpenNewFrame(id, 60000) end
''')
lua.eval("function(s) return load(s, '=lootrolls') end")(shared_lua.module_source(sys.argv[1]))("MasterOptions_GearMatic_LootRolls")
lines = {}
for rid in range(1, 7):
    run("Open(GroupLootFrame1, %d)" % rid)
    lines[rid] = ev("MasterOptions_LootRolls.Label(GroupLootFrame1)")
check("an upgrade for you: green, CheapUpgrades' size, best in slot", lines[1], "|cff1eff00Upgrade +12%, best in slot|r")
check("an upgrade for an alt: yellow", lines[2], "|cffffd100Upgrade for an alt|r")
check("...greyed when it binds on pickup", lines[3], "|cff9d9d9dUpgrade for an alt, but it binds to you|r")
check("gear nobody wants: not an upgrade, its vendor price", lines[4], "|cff9d9d9dNot an upgrade - sells for 20500c|r")
check("a material your Crafter's Journal plans need", lines[5], "|cff66bbffYour Crafter's Journal plans need it|r")
check("no vendor price: no price said", lines[6], "|cff9d9d9dNot an upgrade|r")
check("Greed off by default: nothing rolled", ev("#ROLLED"), 0)
# two rolls at once: each frame its own line
run("Open(GroupLootFrame2, 2); Open(GroupLootFrame1, 1)")
check("two rolls: each frame its own line", ev("MasterOptions_LootRolls.Label(GroupLootFrame2)"), "|cffffd100Upgrade for an alt|r")
# a roll gone: its line cleared
run("GroupLootFrame2.shown = false; Fire('PLAYER_EQUIPMENT_CHANGED')")
check("a roll closed: its line cleared", ev("MasterOptions_LootRolls.Label(GroupLootFrame2)"), "")
# the item not sent yet: nothing said, asked again
run("ITEMS[107] = nil; ROLLS[7] = { item = 107, bop = false, greed = true }; Open(GroupLootFrame1, 7)")
check("item not here yet: nothing said", ev("MasterOptions_LootRolls.Label(GroupLootFrame1)"), "")
run("ITEMS[107] = { 'INVTYPE_HEAD', 10 }; RunTimers()")
check("...said once it is", ev("MasterOptions_LootRolls.Label(GroupLootFrame1)"), "|cff9d9d9dNot an upgrade - sells for 10c|r")
# an upgrade for another spec of yours (GearMatic_SpecKeep): said in blue, before an alt's
run("MasterOptions_GearMaticSpecKeeps = { BestFor = function(link) if link:find('item:102') or link:find('item:108') then return { { spec = 'Holy', pct = 8 } } end return {} end }")
run("ITEMS[108] = { 'INVTYPE_LEGS', 900 }; ROLLS[8] = { item = 108, bop = false, greed = true }; Open(GroupLootFrame1, 8)")
check("an upgrade for another spec of yours", ev("MasterOptions_LootRolls.Label(GroupLootFrame1)"), "|cff66ccffUpgrade for your Holy spec +8%|r")
run("Open(GroupLootFrame1, 2)")
check("...said before an alt's", ev("MasterOptions_LootRolls.Label(GroupLootFrame1)"), "|cff66ccffUpgrade for your Holy spec +8%|r")
run("Open(GroupLootFrame1, 1)")
check("...an upgrade for the spec you play: that, not another's", ev("MasterOptions_LootRolls.Label(GroupLootFrame1)"), "|cff1eff00Upgrade +12%, best in slot|r")
# gear for later: your class will use it, GearMatic can't judge it yet
run("""UnitLevel = function() return 20 end; UnitClass = function() return "Rogue", "ROGUE" end; EVER, WEAR = true, true
  local info = C_Item.GetItemInfo
  NEEDS = {}
  C_Item.GetItemInfo = function(link) local r = table.pack(info(link)); local id = tonumber(tostring(link):match("item:(%d+)")); if NEEDS[id] then r[5] = NEEDS[id] end return table.unpack(r, 1, r.n) end
  GearMatic.Compat = { CanClassEverWearItem = function() return EVER end, CanWearItem = function() return WEAR end }
  ITEMS[111] = { "INVTYPE_CHEST", 900 }; NEEDS[111] = 43; ROLLS[11] = { item = 111, bop = false, greed = true }
  ITEMS[112] = { "INVTYPE_CHEST", 900 }; ROLLS[12] = { item = 112, bop = false, greed = true }""")
later = ev("function(r) return MasterOptions_Shared.GearForLater(GetLootRollItemLink(r), nil, true) end")
check("gear above your level: the level; what you can use now: nothing; a type not learned: 0", (later(11), later(12), ev("(function() WEAR = false; local r = MasterOptions_Shared.GearForLater(GetLootRollItemLink(12), nil, true); WEAR = true; return r end)()")), (43, None, 0))
check("...kept from selling only within a few levels", (ev("MasterOptions_Shared.GearForLater(GetLootRollItemLink(11), 5)"), ev("MasterOptions_Shared.GearForLater(GetLootRollItemLink(11), 25)")), (None, 43))
check("...never for your class: nothing", ev("(function() EVER = false; local r = MasterOptions_Shared.GearForLater(GetLootRollItemLink(11), nil, true); EVER = true; return r end)()"), None)
wants = ev("function(t) return MasterOptions_LootRolls.WantsGreed(t) end")
base = dict(judged=True, altsAsked=True, gear=True, bop=False, canGreed=True)
check("Greed: gear nobody wants yes; for later, or your alts not asked: left to you",
      (bool(wants(lua.table(**base))), bool(wants(lua.table(**dict(base, later=43)))), bool(wants(lua.table(**dict(base, altsAsked=False))))), (True, False, False))
check("...said on the roll", ev("MasterOptions_LootRolls.Text({ gear = true, later = 43, sell = 0 })"), "|cff9d9d9dFor level 43: can't be judged yet|r")
run("GearMatic.Compat = nil")
# opt-in Greed
run("MasterOptionsDB = { lootRollAutoGreed = true }")
run("Open(GroupLootFrame1, 8)")
for rid in range(1, 7):
    run("Open(GroupLootFrame1, %d)" % rid)
run("Open(GroupLootFrame1, 4)")
check("Greed on: only the gear nobody wants that doesn't bind on pickup, once",
      ev("table.concat(ROLLED, ',')"), "4:2")
check("...and chat says so", "Greed on" in (ev("SAID[1]") or ""), True)
# GearMatic's budget per frame spent: MarkerVerdict says no, its verdict without the budget is asked
run("""GearMatic.UPGRADE_COLOR_GREEN, GearMatic.UPGRADE_COLOR_YELLOW = { 1 }, { 2 }; ROLLED = {}
  GearMatic.BagOverlay.MarkerVerdict = function() return { upgrade = false, alt = false, skull = false } end
  GearMatic.BagOverlay.DebugFreshColor = function(link) if NOTREADY then return nil, true end return GearMatic.UPGRADE_COLOR_GREEN, false end
  ROLLS[9] = { item = 104, bop = false, greed = true }; NOTREADY = true; Open(GroupLootFrame1, 9)""")
check("GearMatic not ready: nothing said, no Greed", (ev("MasterOptions_LootRolls.Label(GroupLootFrame1)"), ev("#ROLLED")), ("", 0))
run("NOTREADY = false; RunTimers()")
check("its budget spent: still an upgrade, no Greed", (ev("MasterOptions_LootRolls.Label(GroupLootFrame1)"), ev("#ROLLED")), ("|cff1eff00Upgrade +12%|r", 0))
run("""FRESH = 0; local f = GearMatic.BagOverlay.DebugFreshColor; GearMatic.BagOverlay.DebugFreshColor = function(l) FRESH = FRESH + 1; return f(l) end
  for _ = 1, 50 do Fire('GET_ITEM_INFO_RECEIVED'); MasterOptions_LootRolls.Refresh() end""")
check("a roll is judged once, not for every item arriving", ev("FRESH"), 0)
run("Fire('PLAYER_EQUIPMENT_CHANGED')")
check("...again when your gear changes", ev("FRESH"), 1)
run("GearMatic.db = { profile = { autoDetect = false } }; ROLLS[10] = { item = 104, bop = false, greed = true }; Open(GroupLootFrame1, 10)")
check("GearMatic's marks turned off: it can't say, so no Greed", ev("#ROLLED"), 0)
# GearMatic 7.1.0: only characters set as alts are asked - with others and none set, nobody was
run("""ALTSET, IGN = {}, {}
  GearMatic.db = nil; GearMatic.UPGRADE_COLOR_GREEN = nil
  GearMatic.BagOverlay = { MarkerVerdict = function() return { upgrade = false, alt = false, skull = false } end }
  GearMatic.Compat = { CurrentCharKey = function() return "me" end, IsAltSet = function(k) return ALTSET[k] == true end,
    IsAltUpgradeIgnored = function(k) return IGN[k] == true end }
  GearMaticDB = { chars = { me = {}, bank = {} } }
  ROLLS[20] = { item = 104, bop = false, greed = true }
  function Asked() Fire("PLAYER_EQUIPMENT_CHANGED"); return MasterOptions_LootRolls.Verdict(20).altsAsked end""")
asked = [ev("Asked()")]
for change in ("ALTSET.bank = true", "ALTSET.bank = nil; IGN.bank = true", "IGN.bank = nil; GearMaticDB.chars.bank = nil"):
    run(change)
    asked.append(ev("Asked()"))
check("alts asked: none set no; one set, the others ignored, or no other character yes", asked, [False, True, True, True])
check("no errors", ev("ERRS"), 0)
check.done()
