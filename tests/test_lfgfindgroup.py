# LFGForever_FindGroup: shift-click on Dungeon Journal's eye (its secure overlay) opens LFG Forever on that dungeon,
# picked (category, the one dungeon ticked) and searched with its own search; a plain or right click stays Dungeon
# Journal's; one search per click (down and up); an unknown dungeon said, not searched; not in combat.
import sys
from os import path
sys.path.insert(0, path.dirname(path.abspath(__file__)))  # (the tests' folder, for -I)
from shared_lua import Checks, module_test, module_source, fake_frames
lua = module_test(sys.argv[1])
fake_frames(lua)
check, run, ev = Checks(), lua.execute, lua.eval
run(r'''-- the group finder, LFG Forever's window and panel, Dungeon Journal's eye and overlay
  ACTS = { [799] = { fullName = "The Deadmines", categoryID = 2 }, [2001] = { fullName = "Brand New Keep", categoryID = 2 },
    [2003] = { fullName = "High Keep", categoryID = 2 } }
  C_LFGList = { GetActivityInfoTable = function(id) return ACTS[id] end,
    GetAvailableActivities = function() return { 799, 2001, 2003 } end }
  SHIFT, COMBAT, NOW, SAID = false, false, 0, {}
  function IsShiftKeyDown() return SHIFT end
  function InCombatLockdown() return COMBAT end
  function GetTime() return NOW end
  function print(s) SAID[#SAID + 1] = s end
  GameTooltip = { lines = {} }
  function GameTooltip:AddLine(s) self.lines[#self.lines + 1] = s end
  function GameTooltip:Show() end
  function hooksecurefunc(t, k, fn) local o = t[k]; t[k] = function(...) o(...); fn(...) end end
  SEARCHES, MENUS = {}, 0
  PANEL = { selectedCategoryID = 5, selectedActivityIDs = { 7, 8 }, selectionRestored = false, searching = false,
    CategoryDropdown = { GenerateMenu = function() MENUS = MENUS + 1 end } }
  -- as LFG Forever's: what the menu doesn't offer (High Keep, above your level) is unticked; every change of the ticks is
  -- saved, unless it's picking for you
  SAVED = "5:7,8"
  function PANEL:SetupActivityMenu()
    local kept = {}
    for _, id in ipairs(self.selectedActivityIDs) do if id ~= 2003 then kept[#kept + 1] = id end end
    if #kept < #self.selectedActivityIDs then self.selectedActivityIDs = kept; self:UpdateActivityHeader() end
  end
  function PANEL:UpdateActivityHeader()
    if self.selectionRestored and not self.autoPicking then SAVED = self.selectedCategoryID .. ":" .. table.concat(self.selectedActivityIDs, ",") end
  end
  function PANEL:UpdateSearchState() end
  function PANEL:RequestSearch()
    if self.searching then return false end
    SEARCHES[#SEARCHES + 1] = self.selectedCategoryID .. ":" .. table.concat(self.selectedActivityIDs, ",")
    return true
  end
  WINDOW_SHOWN, TOGGLES = false, 0
  function LFGForever_ToggleWindow()
    TOGGLES = TOGGLES + 1
    LFGForeverFrame = { Content = { FilterPanel = PANEL } }
    function LFGForeverFrame:IsShown() return WINDOW_SHOWN end
    WINDOW_SHOWN = not WINDOW_SHOWN
  end
  JOURNAL_SHOWN = true
  ForeverDungeonJournalFrame = { IsShown = function() return JOURNAL_SHOWN end, Hide = function() JOURNAL_SHOWN = false end }
  -- the overlay: Dungeon Journal's PreClick sets its action each click, then ours; then the PostClicks
  OVERLAY = { scripts = {}, attrs = {} }
  function OVERLAY:HookScript(k, fn) local l = self.scripts[k] or {}; l[#l + 1] = fn; self.scripts[k] = l end
  function OVERLAY:SetAttribute(k, v) self.attrs[k] = v end
  OVERLAY:HookScript("PreClick", function(o, button) if button ~= "RightButton" then o:SetAttribute("type", "macro") end end)
  function Click(button)
    for _, down in ipairs({ true, false }) do
      for _, k in ipairs({ "PreClick", "PostClick" }) do
        for _, fn in ipairs(OVERLAY.scripts[k] or {}) do fn(OVERLAY, button, down) end
      end
    end
    NOW = NOW + 1
  end
  EYE = { fdjOverlay = OVERLAY }
  ForeverDungeonJournal_NS = { UpdateLFGButton = function(frame, name) frame.lfgButton.fdjDungeon = name end }
''')
lua.eval("function(s) return load(s, '=findgroup') end")(module_source(sys.argv[1]))("MasterOptions_LFGForever_FindGroup")
run("ForeverDungeonJournal_NS.UpdateLFGButton({ lfgButton = EYE }, 'The Deadmines')")
run("ForeverDungeonJournal_NS.UpdateLFGButton({ lfgButton = EYE }, 'The Deadmines')")
check("hooked once however often the page updates", ev("#OVERLAY.scripts.PostClick"), 1)
run("Click('LeftButton')")
check("a plain click: Dungeon Journal's (its macro), no search", ev("OVERLAY.attrs.type .. #SEARCHES"), "macro0")
run("SHIFT = true; Click('RightButton')")
check("a shift right-click: Dungeon Journal's menu, no search", ev("#SEARCHES"), 0)
run("Click('LeftButton')")
check("shift-click: Dungeon Journal's action swapped for none", ev("OVERLAY.attrs.type"), "mofindgroup")
check("...LFG Forever opened, the dungeon's category and only it ticked, searched once", ev("TOGGLES .. '|' .. table.concat(SEARCHES, ';')"), "1|2:799")
check("...its saved pick not put back over it", ev("PANEL.selectionRestored"), True)
check("...your own pick there still the saved one, the next you make saved again", ev("SAVED .. tostring(PANEL.autoPicking)"), "5:7,8false")
check("...the category dropdown redrawn", ev("MENUS"), 1)
check("...Dungeon Journal closed, as it does for the group finder", ev("JOURNAL_SHOWN"), False)
run("SHIFT = false; Click('LeftButton')")
check("the next plain click is Dungeon Journal's again", ev("OVERLAY.attrs.type .. #SEARCHES"), "macro1")
# a window already open: not toggled shut; a dungeon found by name
run("SHIFT = true; ForeverDungeonJournal_NS.UpdateLFGButton({ lfgButton = EYE }, 'Brand New Keep'); Click('LeftButton')")
check("window open: left open; a dungeon matched by name", ev("TOGGLES .. '|' .. SEARCHES[2]"), "1|2:2001")
# a search still running: the dungeon picked, nothing sent
run("PANEL.searching = true; ForeverDungeonJournal_NS.UpdateLFGButton({ lfgButton = EYE }, 'The Deadmines'); Click('LeftButton')")
check("a search running: picked, not sent", ev("#SEARCHES .. '|' .. PANEL.selectedActivityIDs[1]"), "2|799")
run("PANEL.searching = false")
# a dungeon outside your level: LFG Forever's menu leaves it out
run("ForeverDungeonJournal_NS.UpdateLFGButton({ lfgButton = EYE }, 'High Keep'); Click('LeftButton')")
check("a dungeon above your level: searched, not every dungeon", ev("SEARCHES[3]"), "2:2003")
run("table.remove(SEARCHES)")
# a dungeon the group finder doesn't have
run("ForeverDungeonJournal_NS.UpdateLFGButton({ lfgButton = EYE }, 'Nowhere Keep'); Click('LeftButton')")
check("an unknown dungeon: said, no search", (ev("#SEARCHES") == 2) and "no Nowhere Keep" in (ev("SAID[#SAID]") or ""), True)
# in combat: nothing swapped
run("COMBAT = true; ForeverDungeonJournal_NS.UpdateLFGButton({ lfgButton = EYE }, 'The Deadmines'); Click('LeftButton')")
check("in combat: left to Dungeon Journal", ev("OVERLAY.attrs.type .. #SEARCHES"), "macro2")
# the tooltip
run("for _, fn in ipairs(OVERLAY.scripts.OnEnter) do fn(OVERLAY) end")
check("the eye's tooltip says shift-click", "Shift-click" in (ev("GameTooltip.lines[1]") or ""), True)
check("no errors", ev("ERRS"), 0)
check.done()
