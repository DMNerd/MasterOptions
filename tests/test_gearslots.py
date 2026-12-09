# GearSlots: each item's level on the character window's slots in its quality colour, a durability bar once worn (its
# length and colour), the inspected player's levels, your average item level in the header, and what Gear slots show picks.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (the tests' folder, for -I)
from shared_lua import module_test, fake_frames, Checks
lua = module_test(sys.argv[1])
fake_frames(lua)
lua.execute(r'''
MasterOptionsDB = {}
local plain = CreateFrame
function Region()
  local r = { shown = true }
  function r:SetText(t) self.text = t end
  function r:GetText() return self.text end
  function r:SetTextColor(...) self.colour = { ... } end
  function r:SetColorTexture(...) self.colour = { ... } end
  function r:SetShown(v) self.shown = v end
  function r:SetHeight(h) self.h = h end
  return setmetatable(r, { __index = function() return function() end end })
end
function CreateFrame(kind, name, parent)
  local f = plain()
  f.CreateFontString = function(self) local r = Region(); self.fs = r; return r end
  f.CreateTexture = function(self) local r = Region(); self.tex = rawget(self, "tex") or {}; self.tex[#self.tex + 1] = r; return r end
  setmetatable(f, { __index = function() return function() end end })
  return f
end
function Panel(shown)
  local p = { shown = shown, hooks = {} }
  function p:IsVisible() return self.shown end
  function p:HookScript(_, fn) self.hooks[#self.hooks + 1] = fn end
  function p:Show() self.shown = true; for _, fn in ipairs(self.hooks) do fn() end end
  return p
end
PaperDollFrame = Panel(false)
local function Slot() return { GetFrameLevel = function() return 3 end, GetHeight = function() return 37 end } end
for _, n in ipairs({ "Head", "Chest", "MainHand", "Finger0" }) do _G["Character" .. n .. "Slot"] = Slot(); _G["Inspect" .. n .. "Slot"] = Slot() end
GEAR = { player = { [1] = "item:1", [5] = "item:5", [16] = "item:16" }, target = { [1] = "item:9" } }
ITEMS = { ["item:1"] = { 30, 3 }, ["item:5"] = { 25, 2 }, ["item:16"] = { 34, 4 }, ["item:9"] = { 60, 4 } }
WEAR = { [1] = { 50, 50 }, [5] = { 30, 100 }, [16] = { 10, 100 } }
function GetInventoryItemLink(unit, slot) return GEAR[unit] and GEAR[unit][slot] end
function GetInventoryItemDurability(slot) local w = WEAR[slot]; if w then return w[1], w[2] end end
function GetDetailedItemLevelInfo(link) return ITEMS[link] and ITEMS[link][1] end
function GetItemInfo(link) local i = ITEMS[link]; if i then return "x", link, i[2], i[1] end end
ITEM_QUALITY_COLORS = { [2] = { r = 0.1, g = 1, b = 0 }, [3] = { r = 0, g = 0.44, b = 0.87 }, [4] = { r = 0.64, g = 0.21, b = 0.93 } }
function HookFrame(slot) local f = slot.mark; return f end
''')
lua.execute(open(sys.argv[1], encoding="utf-8").read())
L, E = lua.execute, lua.eval
check = Checks()
L('Fire("PLAYER_LOGIN"); PaperDollFrame:Show()')
# our overlays: found by the item level they show (fs: its text; tex[1]: the bar's background, tex[2]: the bar)
L(r'''-- the frames made, in order of the slots shown: map each to its slot by the link shown
  function Texts() local t = {}; for _, f in ipairs(FRAMES) do if rawget(f, 'fs') then t[#t + 1] = f end end return t end''')
L(r'''function Find(level) for _, f in ipairs(Texts()) do if f.fs.text == level then return f end end end''')
L("HEAD, CHEST, WEAPON = Find('30'), Find('25'), Find('34')")
head, chest, weapon = "HEAD", "CHEST", "WEAPON"
check("item levels on the slots", E("HEAD ~= nil and CHEST ~= nil and WEAPON ~= nil"), True)
check("...in the quality colour (rare blue on the head)", tuple(round(x, 2) for x in E(head + ".fs.colour").values()), (0, 0.44, 0.87))
check("full durability: no bar", E(head + ".tex[2].shown"), False)
check("worn to 30%: a yellow bar 30% of the slot", (E(chest + ".tex[2].shown"), round(E(chest + ".tex[2].h"), 1), E(chest + ".tex[2].colour[1]")), (True, 10.5, 0.95))
check("worn to 10%: red", E(weapon + ".tex[2].colour[1]"), 0.9)
L('MasterOptionsDB.gearSlots = "durability"; MasterOptions_GearSlots.Refresh()')
check("Durability only: no levels, the bars stay", (E(chest + ".fs.text"), E(chest + ".tex[2].shown")), ("", True))
L('MasterOptionsDB.gearSlots = "off"; MasterOptions_GearSlots.Refresh()')
check("Nothing: no levels, no bars", (E(chest + ".fs.text"), E(chest + ".tex[2].shown")), ("", False))
L('''MasterOptionsDB.gearSlots = nil; Fire("PLAYER_EQUIPMENT_CHANGED")''')
check("back on: shown again", E(chest + ".fs.text"), "25")
L('''InspectFrame = Panel(false); InspectFrame.unit = "target"; Fire("ADDON_LOADED", "Blizzard_InspectUI"); InspectFrame:Show()''')
check("an inspected player's item levels", E("Find('60') ~= nil"), True)
check("...without durability bars (theirs isn't known)", E("Find('60').tex[2].shown"), False)
L('PaperDollFrame.shown = false; GEAR.player[5] = "item:16"; Fire("PLAYER_EQUIPMENT_CHANGED")')
check("the window closed: left as it was until it's shown", E(chest + ".fs.text"), "25")
# the header: the game's level line, your average item level after it
L('''PaperDollFrame.shown = true; GEAR.player[5] = "item:5"
  CharacterLevelText = Region(); CharacterNameText = Region(); CharacterNameText.text = "Sir Adam"
  function UnitName() return "Adam" end
  function PaperDollFrame_SetLevel() CharacterLevelText:SetText("Level 34 Human Warrior") end
  function hooksecurefunc(name, fn) local orig = _G[name]; _G[name] = function(...) orig(...); fn(...) end end
  Fire("PLAYER_LOGIN"); PaperDollFrame_SetLevel()''')
check("your average item level after your level (30, 25, 34: 29)", E("CharacterLevelText.text"), "Level 34 Human Warrior  |cffc8c8c8iLvl 29|r")
L('Fire("PLAYER_EQUIPMENT_CHANGED")')
check("...written once, not again on each change", E("CharacterLevelText.text"), "Level 34 Human Warrior  |cffc8c8c8iLvl 29|r")
L('ITEMS["item:16"] = { 34, 4, "INVTYPE_2HWEAPON" }; function GetItemInfo(link) local i = ITEMS[link]; if i then return "x", link, i[2], i[1], nil, nil, nil, nil, i[3] end end; Fire("PLAYER_EQUIPMENT_CHANGED")')
check("...a two-hander with nothing in the off hand counted twice (30, 25, 34, 34: 30)", E("CharacterLevelText.text"), "Level 34 Human Warrior  |cffc8c8c8iLvl 30|r")
L('function GetAverageItemLevel() return 41.7, 40.6 end; Fire("PLAYER_EQUIPMENT_CHANGED")')
check("...the game's own number where it has one (what you wear)", E("CharacterLevelText.text"), "Level 34 Human Warrior  |cffc8c8c8iLvl 40|r")
L('CharacterNameText.text = "Thrall"; CharacterLevelText.text = "Level 60 Orc Shaman"; Fire("PLAYER_EQUIPMENT_CHANGED")')
check("GearMatic's view of an alt: its header left", E("CharacterLevelText.text"), "Level 60 Orc Shaman")
L('CharacterNameText.text = "Adam"; MasterOptionsDB.gearSlots = "durability"; PaperDollFrame_SetLevel(); MasterOptions_GearSlots.Refresh()')
check("Durability only: no average", E("CharacterLevelText.text"), "Level 34 Human Warrior")
check("no errors", E("ERRS"), 0)
check.done()
