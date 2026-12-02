# The UI style row (AddonSettings.lua STYLES): WoW is the classic Blizzard look, not Forever's newer bronze - it takes
# the bronze off where an addon lets it go (BetterBlizzFrames' action bars and cast bars, DeleteCheapestItem's frame,
# Spoken's windows), and Dark leaves the bronze as it is; Spoken redrawn at once.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (the tests' folder, for -I)
from shared_lua import master_options_test

lua = master_options_test(sys.argv[1], extra_addons=("Spoken", "OpenMap_MiniMap"), setup=r'''
Baganator = { API = { RequestItemButtonsRefresh = function() end } }
CheapUpgrades = {}
OpenMapMiniMapDB = { profile = { shape = "square", border = "gold" } }
-- Spoken: its private environment, its profile's Frame settings, its window
REDRAWN = 0
SpokenEnv = { Addon = { db = { profile = { Frame = { BronzeTint = true, MinimalBackground = "parchment" } } } },
              PlayerFrame = { RefreshConfig = function() REDRAWN = REDRAWN + 1 end } }
-- DeleteCheapestItem's AceDB, as AceDB keeps it (the character's profile)
local dciDB = { sv = DCI_ProfilesDB, profile = DCI_ProfilesDB.profiles["Testchar Alpha"] }
local fakeStub = LibStub
LibStub = function(name, silent) if name == "AceDB-3.0" then return { db_registry = { [dciDB] = true } } end return fakeStub and fakeStub(name, silent) end
''')
L, E = lua.execute, lua.eval
L('''
  for _, o in ipairs(MO.OPTIONS) do if o.label == "UI style" then STYLE = o end end
  BBF, SP = BetterBlizzFramesDB, SpokenEnv.Addon.db.profile.Frame
  function DCI() return MO.DCIProfile() end
  -- (the login's recommended setup already chose WoW: the bronze back on, as a player who never chose has it)
  BBF.removeBronzeTint = nil; DCI().HideBronzeTheme = false; SP.BronzeTint = true
''')
res = {}
res["the bronze on, as a player who never chose has it: Mixed"] = E("STYLE.get()") == "Mixed"
L('STYLE.set("WoW")')
res["WoW: BetterBlizzFrames' bronze off, action bars and cast bars"] = E(
    "BBF.removeBronzeTint == true and BBF.removeBronzeTintActionBars == true and BBF.removeBronzeTintCastbars == true and BBF.darkModeUi == false") is True
res["...DeleteCheapestItem's bronze frame off"] = E("DCI().HideBronzeTheme == true") is True
res["...Spoken: no bronze tint, the parchment small window, redrawn at once"] = E(
    "SP.BronzeTint == false and SP.MinimalBackground == 'parchment' and REDRAWN > 0") is True
res["...OpenMap's minimap: its classic round one (WOW Default)"] = E("OpenMapMiniMapDB.profile.shape .. '/' .. OpenMapMiniMapDB.profile.border") == "round/wow"
res["...and the row says WoW"] = E("STYLE.get()") == "WoW"
L('REDRAWN = 0; STYLE.set("Dark")')
res["Dark: the dark looks (BetterBlizzFrames' dark mode, Spoken's dark small window)"] = E(
    "BBF.darkModeUi == true and SP.MinimalBackground == 'dark' and REDRAWN > 0") is True
res["...the bronze left as it was"] = E("BBF.removeBronzeTint == true and DCI().HideBronzeTheme == true and SP.BronzeTint == false") is True
res["...and the row says Dark"] = E("STYLE.get()") == "Dark"
# Look > Minimap look: WoW classic (the default) or Master Options' action-bar frame round the square map
L('for _, o in ipairs(MO.OPTIONS) do if o.label == "Minimap look" then LOOK = o end end')
res["Minimap look: WoW classic recommended"] = E("LOOK.rec") == "WoW classic"
L('LOOK.set("Action bar")')
res["...Action bar: square with the dark border under our frame, the frame on"] = E(
    "OpenMapMiniMapDB.profile.shape .. '/' .. OpenMapMiniMapDB.profile.border .. '/' .. tostring(MasterOptions_MinimapBorderDB.on)") == "square/dark/true"
res["...and the row says so"] = E("LOOK.get()") == "Action bar"
L('LOOK.set("WoW classic")')
res["...WoW classic: round, WOW Default, our frame off"] = (E("LOOK.get()"), E("MasterOptions_MinimapBorderDB.on")) == ("WoW classic", False)
L('SpokenEnv.Addon.db = nil')
res["Spoken before its settings are set up: left out, no error"] = E("pcall(STYLE.get) and pcall(STYLE.set, 'WoW')") is True
for k, v in res.items():
    print(("ok   " if v else "FAIL ") + k)
sys.exit(0 if all(res.values()) else 1)
