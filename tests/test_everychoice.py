# Every value of every row, not only the recommended one: picked as the window does it, the row reads it back, the next
# login leaves it, and no other row changes with it (but for the ones named in ALONG). With every addon there, then
# without Pawn, GearMatic, OpenMap or Dungeon Journal: a choice that can't work there isn't offered.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (the tests' folder, for -I)
from shared_lua import master_options_test, Checks
from wow_harness import PAWN_FOREVER
check = Checks()

MODULES = ["GearMatic_RepairGuard", "KeepFood", "RunningLow", "ExtendedVendor_AmmoRestock", "ExtendedVendor_SellGuard", "WhatsTraining_TotalCost",
           "CraftersJournal_BankMats", "KeepCooking", "KeepRecipes", "GearMatic_SellGuard", "CraftersJournal_VendorSell",
           "DungeonJournal_OpenMap", "OpenMap_LibraryBooks", "CheapUpgrades_GearMatic", "GearMatic_LootRolls", "LevelUpGear",
           "CraftersJournal_Baganator", "GearMatic_Baganator", "DialogKey_Pawn", "OpenMapMiniMap_Border", "MinimapButtons", "GameWindows", "AddonWindows", "GearSlots", "ForeverFishing_Icons"]
ADDONS = ["ShortestPathForever", "ExtendedVendorForever", "ForeverDungeonJournal", "ForeverFishing", "CraftersJournal", "OpenMap",
          "OpenMap_MiniMap", "OpenMap_Tweaks", "Questie", "Pawn", "Pawn_Forever", "Auctionator", "CheapUpgrades", "Syndicator",
          "BetterBlizzFrames", "BetterBlizzPlates", "DeleteCheapestItem", "Spoken", "Spoken_Bosses", "LFGForever", "Chattynator", "Details", "DialogueUI", "LegacyForever", "FarmLog"]
SETUP = r'''
for _, n in ipairs(GONE) do LOADED[n] = false end
Baganator = { API = { RequestItemButtonsRefresh = function() end } }
CheapUpgrades = { chardb = {}, Scoring = { SPECS = { ROGUE = { { key = "ASSA", name = "Assassination" }, { key = "COMBAT", name = "Combat" },
  { key = "SUB", name = "Subtlety" } } } }, GetClass = function() return "ROGUE" end }
CheapUpgradesDB = CheapUpgradesDB or {}
local auc = { auction_tooltips = true, vendor_tooltips = false, auction_chat_log = true }
Auctionator = { Config = { Get = function(k) return auc[k] end, Set = function(k, v) auc[k] = v end } }
ExtendedVendorForeverDB = { profile = {} }
ForeverDungeonJournalDB = {}
ShortestPathForeverDB = {}
OpenMapTweaksDB = { gather = true, gatherMinimap = true }
OpenMapMiniMapDB = { profile = {} }
BetterBlizzFramesDB, BetterBlizzPlatesDB = BetterBlizzFramesDB or {}, BetterBlizzPlatesDB or {}
Questie = { db = { profile = { townsfolkConfig = { Banker = true } } } }
local wm = { db = { townsfolk = {}, flight = true, coords = true, unexplored = "show" } }
LegacyForeverDB = {}
OpenMap = { GetModule = function() return wm end }
local track = { { name = "Banker", active = false }, { name = "Mailbox", active = false } }
C_Minimap = { GetNumTrackingTypes = function() return #track end, GetTrackingInfo = function(i) return track[i] end,
  SetTracking = function(i, on) track[i].active = on end }
local move = false
Settings = { GetSetting = function(n) if n == "ShortestPathForever_arrowMove" then
  return { GetValue = function() return move end, SetValue = function(_, v) move = v end } end end }
SpokenEnv = { Addon = { db = { profile = { Frame = {} } } }, PlayerFrame = {} }
local dciDB = { sv = DCI_ProfilesDB, profile = DCI_ProfilesDB.profiles["Testchar Alpha"] }
LibStub = function(name) if name == "AceDB-3.0" then return { db_registry = { [dciDB] = true } } end end
function GetTime() return 0 end
CHATTYNATOR_CONFIG, CHATTYNATOR_CURRENT_PROFILE = { Profiles = { DEFAULT = { current_skin = "dark" } } }, "DEFAULT"
local dwin = { ativa = true, skin = "Minimalistic", row_info = { font_face = "Accidental Presidency" } }
function dwin:ChangeSkin(v) self.skin = v end
function dwin:SetBarTextFontFace(v) self.row_info.font_face = v end
Details = { GetAllInstances = function() return { dwin } end }
'''
WALK = r'''
OUT = {}
local function Say(...) OUT[#OUT + 1] = table.concat({ ... }, " | ") end
local function Val(o) local ok, v = pcall(o.get); return ok and tostring(v) or "error: " .. tostring(v) end
local function All() local t = {}; for _, o in ipairs(MO.OPTIONS) do if o.label and MO.Available(o) then t[o.label] = Val(o) end end return t end
-- (as the window's Choose / tick box does it)
local function Pick(o, v) local ok, e = pcall(o.set, v); if not ok then Say(o.label, tostring(v), "error " .. tostring(e)) end; MO.Remember(o); MO.RefreshAll() end
function Login() MO.ApplyShared(); MO.SyncIcons() end
TRIED, ROWS, OFFERED, MISSING = 0, 0, {}, {}
for _, o in ipairs(MO.OPTIONS) do
  if o.label and not MO.Available(o) then MISSING[#MISSING + 1] = o.label end
  if o.label and MO.Available(o) then
    ROWS = ROWS + 1
    local values = { false, true }
    if o.kind == "choice" then
      values = {}
      for _, c in ipairs(o.choices) do if MO.ChoiceShown(o, c) then values[#values + 1] = c; OFFERED[o.label .. ": " .. c] = true end end
    end
    local was = o.get()
    for _, v in ipairs(values) do
      TRIED = TRIED + 1
      local before = All()
      Pick(o, v)
      local after = All()
      if after[o.label] ~= tostring(v) then Say(o.label, tostring(v), "reads " .. after[o.label]) end
      for label, b in pairs(before) do
        if label ~= o.label and after[label] ~= b and not ALONG[o.label .. " > " .. label] then
          Say(o.label, tostring(v), "changes " .. label .. ": " .. b .. " to " .. tostring(after[label])) end
      end
      Login()
      local later = All()
      for label, a in pairs(after) do
        local now = later[label]
        if now ~= a then Say(o.label, tostring(v), "after a login " .. label .. ": " .. a .. " to " .. tostring(now)) end
      end
    end
    if was ~= "Both (conflict)" and was ~= "Mixed" then Pick(o, was) end
  end
end
'''
# a row that means to move another
ALONG = ["UI style > Minimap look", "Minimap pins from > World map pins from",
         "World map pins from > Minimap pins from", "Map inside dungeons > Dungeon entrance click",
         "Crafter's Journal advice in bags > GearMatic vendor badge"]
# UI style is a preset over the rows of Style
STYLE_ROWS = ["Game windows", "Addon windows", "Master Options windows", "Baganator windows", "Chattynator windows", "Details windows",
              "DeleteCheapestItem windows", "Dungeon Journal windows", "Spoken colour", "Spoken small window", "Unit frames", "Cast bars", "Action bar colour",
              "Cast bar colour", "BetterBlizzFrames dark mode"]
ALONG += ["UI style > " + r for r in STYLE_ROWS] + [r + " > UI style" for r in STYLE_ROWS]


def walk(gone=()):
    # (the fake game is made inside master_options_test: which addons are gone goes in front of the setup)
    setup = "GONE = { %s }\n" % ", ".join('"%s"' % g for g in gone) + SETUP + PAWN_FOREVER
    lua = master_options_test(sys.argv[1], setup=setup, extra_addons=ADDONS + ["MasterOptions_" + m for m in MODULES])
    lua.execute("ALONG = { %s }" % ", ".join('["%s"] = true' % a for a in ALONG))
    lua.execute(WALK)
    return lua


for gone in ((), ("Pawn", "Pawn_Forever"), ("GearMatic", "MasterOptions_GearMatic_Baganator"), ("OpenMap",),
             ("ForeverDungeonJournal",), ("MasterOptions_GearMatic_Baganator",), ("OpenMap_Tweaks",)):
    lua = walk(gone)
    bad = list(lua.eval("OUT").values())
    name = "without " + ", ".join(gone) if gone else "every addon there"
    for b in bad:
        print("    ", b)
    check("%s: %d values of %d rows stick" % (name, lua.eval("TRIED"), lua.eval("ROWS")), len(bad), 0)
    if not gone:
        check("every row tried", list(lua.eval("MISSING").values()), [])
        check("both quest reward markers can be picked", lua.eval('OFFERED["Quest reward marker: Both"]'), True)

# an addon's main switch off: picking its part turns that on, and doesn't bring the part of another row with it
lua = walk()
L, E = lua.execute, lua.eval
L(r'''
  function Row(l) for _, o in ipairs(MO.OPTIONS) do if o.label == l then return o end end end
  GMP, CUD = GearMatic.db.profile, CheapUpgradesDB
  GMP.autoDetect, GMP.autoDetectTooltip, GMP.autoDetectQuestReward = false, true, true
''')
check("GearMatic's detection off: its quest reward marker reads off", E('Row("Quest reward marker").get()') in ("Pawn", "Off"), True)
L('Row("Quest reward marker").set("GearMatic")')
check("...picked: the detection on, its tooltip line not", E('GMP.autoDetect and GMP.autoDetectQuestReward and not GMP.autoDetectTooltip'), True)
L('CUD.tooltip, CUD.tooltipPrice, CUD.tooltipUpgrades = false, true, true; Row("Upgrade % per spec").set("CheapUpgrades")')
check("CheapUpgrades' tooltips off, its upgrade lines picked: those only, no second auction price",
      E('CUD.tooltip and CUD.tooltipUpgrades and not CUD.tooltipPrice'), True)

# UI style and one addon's skin changed in that addon: not set back at every login, but a new character gets the style
L('Row("Same choices on every character").set(true); MO.ApplyShared(); Row("UI style").set("WoW classic"); MO.Remember(Row("UI style"))')
L('SpokenEnv.Addon.db.profile.Frame.MinimalBackground = "dark"; Login()')
check("a skin changed in its addon stays (the row: Mixed)", (E('SpokenEnv.Addon.db.profile.Frame.MinimalBackground'), E('Row("UI style").get()')), ("dark", "Mixed"))
L('PLAYER[2] = "Beta"; Login()')
check("...a character that never had the style gets it", E('Row("UI style").get()'), "WoW classic")

# GearMatic's badges and Crafter's Journal's advice icons
L(r'''ADVICE, BADGE = Row("Crafter's Journal advice in bags"), Row("GearMatic vendor badge")
  ADVICE.set(false); GMP.bestGoldShowVendor, GMP.bestGoldShowAuction, GMP.bestGoldShowDisenchant = true, nil, false
  ADVICE.set(true)''')
check("advice icons on: GearMatic's badges off", E('GMP.bestGoldShowVendor or GMP.bestGoldShowAuction or GMP.bestGoldShowDisenchant'), False)
L('BADGE.set("Gold $"); MasterOptions_Shared.BestGoldOff()')
check("...the vendor badge picked again: still on after a login", E('BADGE.get()'), "Gold $")
L('ADVICE.set(false)')
check("advice icons off: the badges as they were", (E('GMP.bestGoldShowVendor'), E('GMP.bestGoldShowAuction'), E('GMP.bestGoldShowDisenchant')), (True, True, False))
L('''ADVICE.set(true); MasterOptionsDB.bestGoldWas = nil; MasterOptions_Shared.BestGoldOff(); ADVICE.set(false)''')
check("...turned off by an older version: GearMatic's default, on", E('GMP.bestGoldShowVendor and GMP.bestGoldShowDisenchant'), True)

# CheapUpgrades' own switch wins over "Spec for Pawn and CheapUpgrades"
L(r'''GearMatic.ScaleImport.GetActiveSpecIndex = function() return 2 end
  Row("Spec for Pawn and CheapUpgrades").set("Follow GearMatic"); FOLLOWED = CheapUpgrades.chardb.spec
  Row("CheapUpgrades follows GearMatic's spec").set(false); CheapUpgrades.chardb.spec = "SUB"; MO.FollowSpec()''')
check("CheapUpgrades follows GearMatic's spec, and with its row off keeps yours", (E("FOLLOWED"), E("CheapUpgrades.chardb.spec")), ("COMBAT", "SUB"))
check("no errors", len(list(E("ERRORS").values())), 0)
check.done()
