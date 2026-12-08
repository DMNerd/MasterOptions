# DialogKey_Pawn: the quest reward selected for you - an upgrade for the spec you play, else the biggest for your off-spec
# (said in chat), else the one worth most at a vendor; waits for item data; a choice of yours stays.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (the tests' folder, for -I)
from shared_lua import Checks, fake_frames, module_source, module_test
MODULE = sys.argv[1]
lua = module_test(MODULE)
fake_frames(lua)
check = Checks()
L, E = lua.execute, lua.eval
L(r"""
  LOADED = { GearMatic = true }
  MasterOptions_Shared.AddOnLoaded = function(n) return LOADED[n] == true end
  function UnitName() return "Me" end; function GetRealmName() return "" end
  SAID = {}; function print(s) SAID[#SAID + 1] = s end
  REWARDS, PRICE, UP, OFF = { 11, 12, 13 }, { [11] = 100, [12] = 900, [13] = 300 }, {}, {}
  local function ID(link) return tonumber(link:match("item:(%d+)")) end
  function GetNumQuestChoices() return #REWARDS end
  function GetQuestItemLink(_, i) return "|Hitem:" .. REWARDS[i] .. "|h[Item " .. REWARDS[i] .. "]|h" end
  function GetQuestItemInfo() return "n", "t", 1 end
  C_Item = { GetItemInfo = function(link) if LATE then return nil end return "n", link, 2, 1, 1, "", "", 1, "INVTYPE_HEAD", "t", PRICE[ID(link)] end }
  GearMatic = { BagOverlay = { MarkerVerdict = function(link) return { upgrade = UP[ID(link)] == true, alt = false, skull = false } end } }
  MasterOptions_GearMaticSpecKeeps = { BestFor = function(link) local p = OFF[ID(link)]; return p and { { spec = "Restoration", pct = p } } or {} end }
  QuestFrameRewardPanel = { IsVisible = function() return true end }
  function IsModifierKeyDown() return false end
  MasterOptionsDB = { offSpec = { ["Me-"] = "RESTO" } }
  MasterOptions_DialogKeyPawnDB = { mode = "gearmatic" }
  function Reward() QuestInfoFrame, SAID = { itemChoice = CHOSEN or 0 }, {}; Fire("QUEST_COMPLETE"); RunTimers(); return QuestInfoFrame.itemChoice end
""")
lua.eval("function(s) return load(s, '=reward') end")(module_source(MODULE))("MasterOptions_DialogKey_Pawn")
L("GetItemInfo = C_Item.GetItemInfo")
check("no upgrade at all: the one worth most at a vendor, nothing said", (E("Reward()"), E("#SAID")), (2, 0))
L("OFF = { [11] = 4, [13] = 9 }")
check("none for the spec you play: the biggest for your off-spec", E("Reward()"), 3)
check("...chat says which and why", "[Item 13]|h picked: an upgrade for your Restoration spec (+9%)" in (E("SAID[1]") or ""), True)
L("UP = { [11] = true }")
check("an upgrade for the spec you play: that one, nothing said", (E("Reward()"), E("#SAID")), (1, 0))
L("UP = {}; CHOSEN = 2")
check("you chose one already: left, nothing said", (E("Reward()"), E("#SAID")), (2, 0))
L("CHOSEN = nil; MasterOptionsDB.offSpec['Me-'] = 'none'")
check("no off-spec: the one worth most, as before", E("Reward()"), 2)
L("MasterOptionsDB.offSpec['Me-'] = 'RESTO'; LATE = true; Reward()")
check("item data not in yet: nothing selected", E("QuestInfoFrame.itemChoice"), 0)
L("LATE = false; RunTimers()")
check("...selected when it is", E("QuestInfoFrame.itemChoice"), 3)
# several upgrades: the biggest, not the first
L("UP, OFF = { [11] = true, [13] = true }, {}; PCT = { [11] = 5, [13] = 20 }")
L('''CheapUpgrades = { ctx = {}, WatchedInfo = function(_, link) local p = PCT[tonumber(link:match("item:(%d+)"))]
  return { { info = { state = "upgrade", pct = p ~= 0 and p or nil } } } end }''')
check("two upgrades, a GearMatic without its own pick: CheapUpgrades' bigger one", E("Reward()"), 3)
L("PCT[11] = 0")
check("...an empty slot before any percent", E("Reward()"), 1)
L('''
  DELTA, GAIN = { [11] = 100, [13] = 12 }, { [11] = 3, [13] = 40 }
  local function ID(link) return tonumber(link:match("item:(%d+)")) end
  GearMaticDB = { chars = { me = {} } }
  GearMatic.Compat = { CurrentCharKey = function() return "me" end }
  GearMatic.Scoring2 = { EvaluateForChar = function(key, data, link, loc)
    assert(key == "me" and data == GearMaticDB.chars.me and loc == "INVTYPE_HEAD"); return { delta = DELTA[ID(link)], gain = GAIN[ID(link)] } end }
  GearMatic.QuestRewardHook = { _gainOf = function(eval) return eval.gain end,
    _pickBest = function(records) local best = 0; for _, r in ipairs(records) do best = math.max(best, r.gain) end
      local marks = {}; for _, r in ipairs(records) do if r.gain == best then marks[r.idx] = "current" end end; return marks end }
''')
check("GearMatic's own pick: the one its arrow is on (the most score, not percent)", E("Reward()"), 3)
L("GAIN[11] = 40")
check("...its arrow on both: the bigger percent", E("Reward()"), 1)
# one choice still loading while another is an upgrade: a reward can't be given back
L('''GAIN[11] = 3; FULL = C_Item.GetItemInfo
  SLOW = 13; LINK = GetQuestItemLink; GetQuestItemLink = function(k, i) if REWARDS[i] == SLOW then return nil end return LINK(k, i) end
  Reward()''')
check("an upgrade found, another choice not in yet: nothing selected", E("QuestInfoFrame.itemChoice"), 0)
L("SLOW = nil; RunTimers()")
check("...when it's in, the better one", E("QuestInfoFrame.itemChoice"), 3)
L("SLOW = 13; Reward(); for _ = 1, 20 do RunTimers() end")
check("...never in: left to you", E("QuestInfoFrame.itemChoice"), 0)
L("""SLOW = nil; GearMatic.UPGRADE_COLOR_GREEN = {}; NOTYET = true
  GearMatic.BagOverlay.DebugFreshColor = function(link) if NOTYET then return nil, true end
    return UP[tonumber(link:match("item:(%d+)"))] and GearMatic.UPGRADE_COLOR_GREEN or nil, false end; Reward()""")
check("GearMatic hasn't its data: nothing selected by price meanwhile", E("QuestInfoFrame.itemChoice"), 0)
L("NOTYET = false; RunTimers()")
check("...then its pick", E("QuestInfoFrame.itemChoice"), 3)
L("MasterOptions_DialogKeyPawnDB.mode = 'off'")
check("Off: nothing selected", E("Reward()"), 0)
check("no errors", E("ERRS"), 0)
check.done()
