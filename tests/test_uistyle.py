# The UI style row (AddonSettings.lua STYLES): Blizzard bronze is WoW Forever's own look; WoW classic takes the bronze off
# where an addon lets it go (BetterBlizzFrames' action bars and cast bars, DeleteCheapestItem's frame, Spoken's and Master
# Options' windows); Dark leaves the bronze as it is. Spoken and Master Options' windows redrawn at once.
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
-- Master Options' window as the game makes it: the template's textures (one of them hidden), a close button, levels
local plain = CreateFrame
local function Level(f, n) f.level = n; f.GetFrameLevel = function(s) return s.level end; f.SetFrameLevel = function(s, v) s.level = v end end
function CreateFrame(kind, name, parent, template)
  local f = plain(kind, name)
  if template == "BasicFrameTemplateWithInset" then
    local a, b = NewFrame(), NewFrame(); a._shown, b._shown = true, false
    f.GetRegions = function() return a, b end
    f.CloseButton = NewFrame(); Level(f, 3); Level(f.CloseButton, 5)
    if name == "MasterOptionsFrame" then ART, HIDDEN = a, b end
  elseif template == "DefaultPanelFlatTemplate" then
    Level(f, 4); f.TitleContainer = { TitleText = NewFrame() }; BRONZE = f
  end
  return f
end
-- Details: one window; a skin brings its own font
DWIN = { ativa = true, skin = "Minimalistic", row_info = { font_face = "Accidental Presidency" } }
function DWIN:ChangeSkin(v) self.skin = v; self.row_info.font_face = "Accidental Presidency" end
function DWIN:SetBarTextFontFace(v) self.row_info.font_face = v end
Details = { GetAllInstances = function() return { DWIN } end }
LibStub = function(name, silent) if name == "AceDB-3.0" then return { db_registry = { [dciDB] = true } } end return fakeStub and fakeStub(name, silent) end
''')
L, E = lua.execute, lua.eval
L('''
  for _, o in ipairs(MO.OPTIONS) do if o.label == "UI style" then STYLE = o end end
  BBF, SP = BetterBlizzFramesDB, SpokenEnv.Addon.db.profile.Frame
  function DCI() return MO.DCIProfile() end
''')
res = {}
res["Blizzard bronze recommended, but the kept choice (WoW, its old name) wins at a login"] = (E("STYLE.rec"), E("STYLE.get()")) == ("Blizzard bronze", "WoW classic")
L('BBF.removeBronzeTint, BBF.removeBronzeTintActionBars, BBF.removeBronzeTintCastbars = true, true, false')
res["only the action bars' bronze off: Mixed"] = E("STYLE.get()") == "Mixed"
L('OpenMapMiniMapDB.profile.shape, OpenMapMiniMapDB.profile.border = "square", "gold"; STYLE.set("WoW classic"); OpenMapMiniMapDB.profile.border = "sky"')
L('DWIN.skin = "Minimalistic"; REDRAWN = 0; STYLE.set("Blizzard bronze")')
res["Blizzard bronze: the bronze on in BetterBlizzFrames, DeleteCheapestItem and Spoken"] = E(
    "BBF.removeBronzeTint == false and BBF.darkModeUi == false and DCI().HideBronzeTheme == false and SP.BronzeTint == true and REDRAWN > 0") is True
res["...Details: the WoW skin, then the game's font"] = E("DWIN.skin .. '/' .. DWIN.row_info.font_face") == "WoW Interface/Friz Quadrata TT"
MAP = "OpenMapMiniMapDB.profile.shape .. '/' .. OpenMapMiniMapDB.profile.border"
res["...OpenMap's minimap: the game's own bronze ring"] = E(MAP) == "round/forever"
L('OpenMapMiniMapDB.profile.border = "wow"; STYLE.set("Blizzard bronze", true)')
res["...a login leaves the minimap you picked since, still Blizzard bronze"] = (E(MAP), E("STYLE.get()")) == ("round/wow", "Blizzard bronze")
res["...Master Options' windows bronze"] = E("MasterOptionsDB.windowLook") == "bronze"
WIN = "BRONZE._shown, ART._shown, HIDDEN._shown, MasterOptionsFrame.title._shown, MasterOptionsFrame.CloseButton.level"
res["...the bronze frame over it, the grey art and title hidden, the close button above the border"] = E(WIN) == (True, False, False, False, 523)
res["...the title in its title bar"] = E("BRONZE.TitleContainer.TitleText._text == MasterOptionsFrame.title._text and BRONZE.TitleContainer.TitleText._text ~= nil") is True
res["...and the row says so"] = E("STYLE.get()") == "Blizzard bronze"
L('DWIN.row_info.font_face = "Expressway"')
res["another font in Details: still Blizzard bronze, and a login leaves it"] = E(
    "STYLE.get() == 'Blizzard bronze' and (STYLE.set('Blizzard bronze', true) or DWIN.row_info.font_face) == 'Expressway'") is True
L('STYLE.set("WoW classic")')
res["WoW classic: Master Options' windows grey again"] = E("MasterOptionsDB.windowLook == nil") is True
res["...as it was: the template's hidden texture still hidden"] = E(WIN) == (False, True, False, True, 5)
res["WoW classic: BetterBlizzFrames' bronze off, action bars and cast bars"] = E(
    "BBF.removeBronzeTint == true and BBF.removeBronzeTintActionBars == true and BBF.removeBronzeTintCastbars == true and BBF.darkModeUi == false") is True
res["...DeleteCheapestItem's bronze frame off"] = E("DCI().HideBronzeTheme == true") is True
res["...Spoken: no bronze tint, the parchment small window, redrawn at once"] = E(
    "SP.BronzeTint == false and SP.MinimalBackground == 'parchment' and REDRAWN > 0") is True
res["...OpenMap's minimap: its classic round one (WOW Default)"] = E("OpenMapMiniMapDB.profile.shape .. '/' .. OpenMapMiniMapDB.profile.border") == "round/wow"
res["...and the row says WoW classic"] = E("STYLE.get()") == "WoW classic"
L('REDRAWN = 0; STYLE.set("Dark")')
res["Dark: the dark looks (BetterBlizzFrames' dark mode, Spoken's dark small window)"] = E(
    "BBF.darkModeUi == true and SP.MinimalBackground == 'dark' and REDRAWN > 0") is True
res["...the bronze left as it was"] = E("BBF.removeBronzeTint == true and DCI().HideBronzeTheme == true and SP.BronzeTint == false") is True
res["...and the row says Dark"] = E("STYLE.get()") == "Dark"
# Style > Minimap look: WoW classic (the default) or Master Options' action-bar frame round the square map
L('for _, o in ipairs(MO.OPTIONS) do if o.label == "Minimap look" then LOOK = o end end')
res["Minimap look: WoW classic recommended"] = E("LOOK.rec") == "WoW classic"
L('LOOK.set("Action bar")')
res["...Action bar: square with the dark border under our frame, the frame on"] = E(
    "OpenMapMiniMapDB.profile.shape .. '/' .. OpenMapMiniMapDB.profile.border .. '/' .. tostring(MasterOptions_MinimapBorderDB.on)") == "square/dark/true"
res["...and the row says so"] = E("LOOK.get()") == "Action bar"
L('LOOK.set("WoW classic")')
res["...WoW classic: round, WOW Default, our frame off"] = (E("LOOK.get()"), E("MasterOptions_MinimapBorderDB.on")) == ("WoW classic", False)
L('LOOK.set("WoW Forever")')
res["...WoW Forever: round, OpenMap's forever border, our frame off"] = E(
    "LOOK.get() .. ':' .. OpenMapMiniMapDB.profile.shape .. '/' .. OpenMapMiniMapDB.profile.border .. '/' .. tostring(MasterOptions_MinimapBorderDB.on)") == "WoW Forever:round/forever/false"
L('LOOK.set("Action bar"); BAR = OpenMapMiniMapDB.profile.border; LOOK.set("WoW Forever"); LOOK.set("OpenMap\'s own")')
res["...and back: a square map, its border one a square map can have"] = E(
    "BAR .. '/' .. LOOK.get() .. '/' .. OpenMapMiniMapDB.profile.shape .. '/' .. OpenMapMiniMapDB.profile.border") == "dark/OpenMap's own/square/gold"
# the old name, "WoW", kept for every character: read as WoW classic at the next login, not lost
L('''MasterOptionsDB.syncChars, MasterOptionsDB.seedPending = true, nil; STYLE.set("Dark")
  MasterOptionsDB.shared = { ["UI style"] = "WoW" }; MO.ApplyShared()''')
res["a kept choice from before the rename: WoW classic"] = (E("STYLE.get()"), E('MasterOptionsDB.shared["UI style"]')) == ("WoW classic", "WoW classic")
# the rows under the preset: each addon's style on its own
L('''function Row(l) for _, o in ipairs(MO.OPTIONS) do if o.label == l then return o end end end
  function Pick(l, v) Row(l).set(v); MO.Remember(Row(l)) end
  MasterOptionsDB.gameWindows = nil; BBF.classicFrames, BBF.noPortraitModes = nil, nil; Pick("UI style", "Blizzard bronze")''')
res["no recommendation of their own: an update sets none of them"] = E("Row('Game windows').rec == nil and Row('Unit frames').rec == nil") is True
L('Pick("Action bar colour", "Classic grey")')
res["Action bar colour alone: the cast bars stay bronze, UI style says Mixed"] = (E("Row('Action bar colour').get()"), E("Row('Cast bar colour').get()"), E("STYLE.get()")) == ("Classic grey", "Bronze", "Mixed")
res["...as BetterBlizzFrames reads it"] = E("BBF.removeBronzeTint and BBF.removeBronzeTintActionBars and not BBF.removeBronzeTintCastbars") is True
L('Pick("Action bar colour", "Bronze")')
res["...and back: Blizzard bronze"] = (E("STYLE.get()"), E("BBF.removeBronzeTint")) == ("Blizzard bronze", False)
L('Pick("UI style", "WoW classic")')
res["WoW classic: the unit frames and cast bars left as they were (other frames, not a colour)"] = (E("Row('Unit frames').get()"), E("Row('Cast bars').get()"), E("not BBF.classicFrames")) == ("Blizzard", "Blizzard", True)
L('Row("Unit frames").set("Classic"); Row("Cast bars").set("Classic"); Pick("UI style", "Blizzard bronze")')
res["...nor does Blizzard bronze take classic ones away"] = (E("Row('Unit frames').get()"), E("Row('Cast bars').get()")) == ("Classic", "Classic")
res["...and they don't count for which preset is on"] = E("STYLE.get()") == "Blizzard bronze"
L('Row("Unit frames").set("Blizzard"); Row("Cast bars").set("Blizzard"); MO.ApplyShared()')
res["...and a login doesn't change the unit frames"] = E("Row('Unit frames').get()") == "Blizzard"
# kept for every character: the preset and one skin, whichever was picked last
L('Pick("Details windows", "Serenity"); MO.ApplyShared()')
res["one skin picked after the preset: stays at a login"] = E("DWIN.skin") == "Serenity"
L('Pick("UI style", "Blizzard bronze"); MO.ApplyShared()')
res["a preset picked after that: the old skin doesn't come back"] = (E("DWIN.skin"), E("STYLE.get()")) == ("WoW Interface", "Blizzard bronze")
L('''MasterOptionsDB.shared["Details windows"] = nil; DWIN.skin = "Minimalistic"; MasterOptionsDB.sharedHad = nil; MO.ApplyShared()''')
res["a character that never had the style: the preset wins over its own skin"] = E("DWIN.skin") == "WoW Interface"
L('SpokenEnv.Addon.db = nil')
res["Spoken before its settings are set up: left out, no error"] = E("pcall(STYLE.get) and pcall(STYLE.set, 'WoW classic')") is True
for k, v in res.items():
    print(("ok   " if v else "FAIL ") + k)
sys.exit(0 if all(res.values()) else 1)
