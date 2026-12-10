# ForeverFishing_Icons: Forever Fishing's own pictures on its tools and bar shown as the game's icons, cut like an action
# button's; swapped again each time it sets one; an item's icon (the lure you carry) left with its own crop.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (the tests' folder, for -I)
from shared_lua import module_test, fake_frames, Checks
lua = module_test(sys.argv[1])
fake_frames(lua, timers_now=True)
lua.execute(r'''
unpack = unpack or table.unpack
function hooksecurefunc(t, k, fn) local orig = t[k]; t[k] = function(...) local r = { orig(...) }; fn(...); return unpack(r) end end
local MEDIA = "Interface\\AddOns\\ForeverFishing\\Media\\"
function Icon(file, crop)
  local t = { file = file, coords = { crop, 1 - crop, crop, 1 - crop } }
  function t:SetTexture(f) self.file = f end
  function t:GetTexture() return self.file end
  function t:SetTexCoord(...) self.coords = { ... } end
  function t:GetTexCoord() return unpack(self.coords) end
  return t
end
function Button(name, icon) local b = { icon = icon }; if name then _G[name] = b end return b end
GEAR = Button("ForeverFishingGearActionButton", Icon(MEDIA .. "Buttons\\FishingGear", 0))
LURE = Button("ForeverFishingLureActionButton", Icon(MEDIA .. "LureNoBoarder", 0.07))
CHEF = Button(nil, Icon(MEDIA .. "Cooking1", 0))
JOURNAL = Button(nil, Icon(MEDIA .. "Buttons\\Journal", 0))
ForeverFishingTools = { GetChildren = function() return GEAR, LURE, CHEF, JOURNAL end }
FISH, LABEL = Icon(MEDIA .. "Castbar", 0), Icon("Interface\\RaidFrame\\ReadyCheck-Ready", 0)
ForeverFishingStatusButton = { GetRegions = function() return FISH, LABEL end }
ForeverFishing = { gearButton = GEAR, lureButton = LURE }
''')
lua.execute(open(sys.argv[1], encoding="utf-8").read())
L, E = lua.execute, lua.eval
check = Checks()
L('Fire("PLAYER_LOGIN")')
check("the tools: the game's icons", (E("GEAR.icon.file"), E("CHEF.icon.file"), E("JOURNAL.icon.file"), E("LURE.icon.file")),
      ("Interface\\Icons\\INV_Fishingpole_02", "Interface\\Icons\\INV_Misc_Food_15", "Interface\\Icons\\INV_Misc_Book_09", "Interface\\Icons\\INV_Misc_Orb_03"))
check("...cut like an action button's", round(E("GEAR.icon.coords[1]"), 2), 0.07)
check("the bar's gold fish: Fishing's icon; its status mark left", (E("FISH.file"), E("LABEL.file")),
      ("Interface\\Icons\\Trade_Fishing", "Interface\\RaidFrame\\ReadyCheck-Ready"))
L('GEAR.icon:SetTexture("Interface\\\\AddOns\\\\ForeverFishing\\\\Media\\\\Buttons\\\\FishingRodPurchase")')
check("no rod: its purchase picture swapped too", E("GEAR.icon.file"), "Interface\\Icons\\INV_Fishingpole_01")
L('LURE.icon:SetTexture("Interface\\\\Icons\\\\INV_Misc_Food_26")')
check("the lure you carry: its item icon left, with its own crop", (E("LURE.icon.file"), round(E("LURE.icon.coords[1]"), 2)),
      ("Interface\\Icons\\INV_Misc_Food_26", 0.07))
L('GEAR.icon:SetTexture(12345)')
check("...an icon by number: left, their crop back", (E("GEAR.icon.file"), E("GEAR.icon.coords[1]")), (12345, 0))
L('Fire("PLAYER_LOGIN")')
check("looked over again: hooked once (still theirs)", E("GEAR.icon.file"), 12345)
check("no errors", E("ERRS"), 0)
check.done()
