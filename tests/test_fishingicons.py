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
  function t:GetWidth() return 64 end
  return t
end
function Button(name, icon) local b = { icon = icon }; if name then _G[name] = b end return b end
GEAR = Button("ForeverFishingGearActionButton", Icon(MEDIA .. "Buttons\\FishingGear", 0))
LURE = Button("ForeverFishingLureActionButton", Icon(MEDIA .. "LureNoBoarder", 0.07))
CHEF = Button(nil, Icon(MEDIA .. "Cooking1", 0))
JOURNAL = Button(nil, Icon(MEDIA .. "Buttons\\Journal", 0))
ForeverFishingTools = { GetChildren = function() return GEAR, LURE, CHEF, JOURNAL end }
FISH, LABEL = Icon(MEDIA .. "Castbar", 0), Icon("Interface\\RaidFrame\\ReadyCheck-Ready", 0)
function Region() local r = { alpha = 1 }; return setmetatable(r, { __index = function(_, k)
  if k == "SetAlpha" then return function(self, a) self.alpha = a end end
  if k == "SetTexture" then return function(self, f) self.file = f end end
  return function() end end }) end
CAST = { surface = Region(), stripe = Region(), made = {} }
function CAST:GetRegions() return FISH, LABEL end
function CAST:CreateTexture() local t = Region(); self.made[#self.made + 1] = t; return t end
ForeverFishingStatusButton = CAST
FONT = { colour = { 0.18, 0.78, 0.82 } }
function FONT:SetTextColor(r, g, b) self.colour = { r, g, b } end
function FONT:GetTextColor() return unpack(self.colour) end
BORDER = Region(); BORDER.SetBackdropBorderColor = function() end
BIND = { surface = Region(), made = {}, scripts = {} }
function BIND:CreateTexture() local t = Region(); self.made[#self.made + 1] = t; return t end
function BIND:GetChildren() return BORDER end
function BIND:GetFontString() return FONT end
function BIND:HookScript(k, fn) self.scripts[k] = fn end
ForeverFishingBindButton = BIND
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
check("the bar: its navy surface and teal stripe faded, the dialog background under them",
      (E("CAST.surface.alpha"), E("CAST.stripe.alpha"), E("CAST.made[1].file")), (0, 0, "Interface\\DialogFrame\\UI-DialogBox-Background"))
check("...the fish in a slot", E("CAST.made[2].file"), "Interface\\Buttons\\UI-Quickslot2")
check("the key button: a red game button (three pieces), its own surface and teal border faded",
      (E("#BIND.made"), E("BIND.made[1].file"), E("BIND.surface.alpha"), E("BORDER.alpha")), (3, "Interface\\Buttons\\UI-Panel-Button-Up", 0, 0))
L('BIND.scripts.OnMouseDown()')
check("...pressed while held", E("BIND.made[2].file"), "Interface\\Buttons\\UI-Panel-Button-Down")
check("...its teal writing gold", tuple(round(x, 2) for x in E("FONT.colour").values()), (1, 0.82, 0))
L('FONT:SetTextColor(1, 0.18, 0.18)')
check("...its red no-key warning stays", tuple(round(x, 2) for x in E("FONT.colour").values()), (1, 0.18, 0.18))
L('FONT:SetTextColor(0.18, 0.78, 0.82)')
check("...teal again: gold again", round(E("FONT.colour[3]"), 2), 0)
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
