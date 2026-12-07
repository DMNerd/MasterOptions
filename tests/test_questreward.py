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
check("no errors", E("ERRS"), 0)
check.done()
