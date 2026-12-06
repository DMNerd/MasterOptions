# WhatsTraining_TotalCost: "Everything left: X" beside What's Training's "Available total" - every spell still to
# learn (now, next level, later levels) at What's Training's own prices; ranks of talents you don't have, ignored
# spells, weapon skills and what you know not counted; redrawn whenever What's Training redraws its total.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (the tests' folder, for -I)
import shared_lua
lua = shared_lua.module_test(sys.argv[1])
E, X = lua.eval, lua.execute
check = shared_lua.Checks()
shared_lua.fake_frames(lua)
X(r'''-- What's Training's page, its API and the game bits the module touches
  local function Region()
    local r = { scripts = {} }
    for _, m in ipairs({ "SetPoint", "SetAllPoints", "SetFontObject", "SetTextColor" }) do r[m] = function() end end
    function r:SetText(t) self.text = t end
    function r:GetText() return self.text end
    function r:SetScript(k, fn) self.scripts[k] = fn end
    function r:HookScript(k, fn) self.scripts[k] = fn end
    function r:CreateFontString() return Region() end
    function r:GetParent() return self.parent end
    function r:GetFontObject() return "SystemFont_Med3" end
    function r:GetTextColor() return 1, 1, 1 end
    return r
  end
  local plain = CreateFrame
  function CreateFrame(kind, name, parent) local f = plain(); local r = Region(); for k, v in pairs(r) do f[k] = f[k] or v end
    f.scripts, f.parent = {}, parent; return f end
  function hooksecurefunc(t, k, fn) local o = t[k]; t[k] = function(...) local r = o(...); fn(...); return r end end
  function C_CurrencyInfo_Coins(c) return c .. "c" end
  C_CurrencyInfo = { GetCoinTextureString = C_CurrencyInfo_Coins }
  GameTooltip = { lines = {} }
  function GameTooltip:SetOwner() self.lines = {} end
  function GameTooltip:AddDoubleLine(a, b) self.lines[#self.lines + 1] = a .. "=" .. tostring(b) end
  function GameTooltip:AddLine(a) self.lines[#self.lines + 1] = a end
  function GameTooltip:Show() end
  function GameTooltip:Hide() end
  -- What's Training: its API (spells with status and price), its page (built later, with the spellbook)
  READY = true
  SPELLS = {
    { id = 1, status = "available", cost = 100 }, { id = 2, status = "missingReqs", cost = 50 },
    { id = 3, status = "nextLevel", cost = 300 }, { id = 4, status = "notLevel", cost = 1000 },
    { id = 5, status = "notLevel", cost = 2000 }, { id = 6, status = "missingTalent", cost = 700 },
    { id = 7, status = "ignored", cost = 9000 }, { id = 8, status = "known", cost = 9000 },
    { id = 9, status = "weaponAvailable", cost = 9000 },
  }
  CALLBACKS = {}
  WT_API = {
    Status = { AVAILABLE = "available", MISSINGREQS = "missingReqs", NEXTLEVEL = "nextLevel", NOTLEVEL = "notLevel",
      MISSINGTALENT = "missingTalent", IGNORED = "ignored", KNOWN = "known", WEAPON_AVAILABLE = "weaponAvailable" },
    Event = { READY = "Ready", SPELLS_CHANGED = "SpellsChanged", LEVEL_CHANGED = "LevelChanged", IGNORED_CHANGED = "IgnoredChanged" },
    IsReady = function() return READY end,
    GetSpells = function() return SPELLS end,
    RegisterCallback = function(owner, event, fn) CALLBACKS[event] = fn end,
  }
  WhatsTrainingFrame = CreateFrame("Frame", "WhatsTrainingFrame")
''')
lua.eval("function(s) return load(s, '=wt') end")(shared_lua.module_source(sys.argv[1]))("MasterOptions_WhatsTraining_TotalCost")

check("the sums: now (with a spell after an earlier rank), next level, later; talent ranks apart; ignored, known, weapons not",
      E("(function(s) return s.total .. ' ' .. s.now .. ' ' .. s.next .. ' ' .. s.later .. ' ' .. s.count .. ' ' .. s.talent end)(MasterOptions_WhatsTrainingTotal.Sums())"),
      "3450 150 300 3000 5 700")
check("before What's Training's page has its total: nothing added, no error", E("ERRS"), 0)
# the page built (with the spellbook), then shown
X('''
  local hoverParent = CreateFrame("Button")
  WhatsTrainingFrame.total = CreateFrame("Frame"); WhatsTrainingFrame.total.parent = hoverParent
  WhatsTrainingFrame.scripts.OnShow(WhatsTrainingFrame)
''')
X('WhatsTrainingFrame.total:SetText("Available total: 150c")')
check("beside Available total, on its hover button (shown and hidden with it): Everything left",
      E("MasterOptions_WhatsTrainingTotal.Label()"), "Everything left: 3450c")
X('SPELLS[4].status = "known"; WhatsTrainingFrame.total:SetText("Available total: 150c")')
check("...redrawn with What's Training's total (a spell learned)", E("MasterOptions_WhatsTrainingTotal.Label()"), "Everything left: 2450c")
X('SPELLS[5].status = "ignored"; CALLBACKS.IgnoredChanged()')
check("...and on What's Training's news (a spell ignored)", E("MasterOptions_WhatsTrainingTotal.Label()"), "Everything left: 450c")
X('MasterOptions_WhatsTrainingTotal.Tooltip()')
check("hovering it: the split, and what isn't counted",
      E("table.concat(GameTooltip.lines, '|')").startswith("Everything left to train=450c|3 spells=|Now=150c|Next level=300c|Later levels=0c|Not counted: ranks of talents you don't have=700c"), True)
X('for _, s in ipairs(SPELLS) do if s.status ~= "missingTalent" then s.status = "known" end end; CALLBACKS.SpellsChanged()')
check("nothing left: no label", E("MasterOptions_WhatsTrainingTotal.Label()"), "")
X('READY = false; CALLBACKS.SpellsChanged()')
check("What's Training not ready: nothing said", E("MasterOptions_WhatsTrainingTotal.Label()"), "")
X('WhatsTrainingFrame.scripts.OnShow(WhatsTrainingFrame)')
check("shown again: one label, not two", E("MasterOptions_WhatsTrainingTotal.Count()"), 1)
check("no errors", E("ERRS"), 0)
check.done()
