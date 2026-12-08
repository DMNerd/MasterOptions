# LFGForever_Upgrades: "3 upgrades" after each group's dungeon in LFG Forever's list - Dungeon Journal's count
# (DungeonJournal_Upgrades) for the group finder activity, by ID or by name; several dungeons together; raids not;
# redrawn whenever LFG Forever sets the row's dungeon line; after its zone and playstyle labels.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (the tests' folder, for -I)
import shared_lua
lua = shared_lua.module_test(sys.argv[1])
shared_lua.fake_frames(lua, timers_now=True)
do, val = lua.execute, lua.eval
check = shared_lua.Checks()
do(r'''-- Dungeon Journal's dungeons and the count it gives; the group finder's results and activities; LFG Forever's window
  ForeverDungeonJournal_NS = { DB = { ["The Deadmines"] = {}, ["Wailing Caverns"] = {}, ["Brand New Keep"] = {} } }
  UPGRADES = { ["The Deadmines"] = 2, ["Wailing Caverns"] = 1, ["Brand New Keep"] = 4 }
  MasterOptions_DungeonJournalUpgrades = { Count = function(names)
    local n, skull = 0, false
    for _, name in ipairs(names) do n = n + (UPGRADES[name] or 0); skull = skull or name == "Wailing Caverns" end
    return n, skull, false end }
  ACTIVITIES = { [799] = { fullName = "The Deadmines", categoryID = 2 }, [796] = { fullName = "Wailing Caverns", categoryID = 2 },
    [2001] = { fullName = "Brand New Keep", shortName = "New Keep", categoryID = 2 }, [839] = { fullName = "Molten Core", categoryID = 114 },
    [2002] = { fullName = "Brand New Keep", categoryID = 114 } }
  RESULTS = { [1] = { activityIDs = { 799 } }, [2] = { activityIDs = { 799, 796 } }, [3] = { activityIDs = { 2001 } },
    [4] = { activityIDs = { 839 } }, [5] = { activityIDs = { 2002 } }, [6] = { activityIDs = nil } }
  C_LFGList = { GetSearchResultInfo = function(id) return RESULTS[id] end,
    GetActivityInfoTable = function(id) return ACTIVITIES[id] end }
  function hooksecurefunc(t, k, fn) local o = t[k]; t[k] = function(...) local r = o(...); fn(...); return r end end
  local function Text()
    local t = { shown = true }
    function t:SetText(s) self.text = s end
    function t:SetFormattedText(f, ...) self.text = f:format(...) end
    function t:GetText() return self.text end
    function t:IsShown() return self.shown end
    function t:SetWordWrap() end
    function t:ClearAllPoints() end
    function t:SetPoint(_, rel) self.after = rel end
    return t
  end
  local function Frame(children)
    local f = { kids = children or {}, shown = true }
    function f:GetChildren() return table.unpack(self.kids) end
    function f:IsShown() return self.shown end
    function f:HookScript(k, fn) self[k] = fn end
    function f:CreateFontString() return Text() end
    return f
  end
  function Row() local r = Frame(); r.ActivityName = Text(); r.LFGFZone = Text(); r.LFGFZone.shown = false; r.LFGFPlaystyle = Text(); r.LFGFPlaystyle.shown = false; return r end
  ROW1, ROW2 = Row(), Row()
  LFGForeverFrame = Frame({ Frame({ Frame({ ROW1, ROW2 }) }) })
  -- LFG Forever filling a row: the result, then its dungeon line
  function Fill(row, id, name) row.resultID = id; row.ActivityName:SetText(name) end
''')
lua.eval("function(s) return load(s, '=lfg') end")(shared_lua.module_source(sys.argv[1]))("MasterOptions_LFGForever_Upgrades")
do("Fire('LFG_LIST_SEARCH_RESULTS_RECEIVED')")
Label = lambda r: val("MasterOptions_LFGForeverUpgrades.Label(%s)" % r)
do("Fill(ROW1, 1, 'The Deadmines')")
check("a group's dungeon: its upgrades for you, after the dungeon's name", Label("ROW1"), "|cff1eff002 upgrades|r")
check("...placed after the dungeon line (no zone or playstyle shown)",
      val("MasterOptions_LFGForeverUpgrades.Region(ROW1).after == ROW1.ActivityName"), True)
do("Fill(ROW1, 2, '2 activities')")
check("several dungeons: counted together, the skull when one is best in slot", Label("ROW1"), "|cff1eff003 upgrades, best in slot|r")
do("Fill(ROW2, 3, 'New Keep')")
check("a dungeon not in the table: matched by name", Label("ROW2"), "|cff1eff004 upgrades|r")
do("Fill(ROW2, 4, 'Molten Core')")
check("a raid: nothing", Label("ROW2"), "")
do("Fill(ROW2, 5, 'Brand New Keep')")
check("...even one named like a dungeon", Label("ROW2"), "")
do("Fill(ROW2, 6, '')")
check("activities unreadable (lockdown): nothing", Label("ROW2"), "")
do("UPGRADES['The Deadmines'] = 1; Fill(ROW1, 1, 'The Deadmines')")
check("one upgrade: singular", Label("ROW1"), "|cff1eff001 upgrade|r")
do("UPGRADES['The Deadmines'] = 0; Fill(ROW1, 1, 'The Deadmines')")
check("none: nothing said", Label("ROW1"), "")
# your off-spec's, in blue
do("""UnitName = function() return 'Me' end; GetRealmName = function() return '' end
  MasterOptionsDB = { offSpec = { ['Me-'] = 'RESTO' } }; COUNT = MasterOptions_DungeonJournalUpgrades.Count
  MasterOptions_DungeonJournalUpgrades.Count = function(names) local n, s, p = COUNT(names); return n, s, p, 2 end; Fill(ROW1, 1, 'The Deadmines')""")
check("only for your off-spec: how many, its name", Label("ROW1"), "|cff66ccff2 for Resto|r")
do("UPGRADES['The Deadmines'] = 3; Fill(ROW1, 1, 'The Deadmines')")
check("...beside yours", Label("ROW1"), "|cff1eff003 upgrades|r, |cff66ccff2 for Resto|r")
do("MasterOptions_DungeonJournalUpgrades.Count = COUNT")
# after LFG Forever's zone and playstyle labels, when they're there
do("UPGRADES['The Deadmines'] = 2; ROW1.LFGFZone.shown = true; ROW1.LFGFZone.text = 'Westfall'; ROW1.LFGFPlaystyle.shown = true; ROW1.LFGFPlaystyle.text = 'Fun'; Fill(ROW1, 1, 'The Deadmines')")
check("after LFG Forever's zone and playstyle", val("MasterOptions_LFGForeverUpgrades.Region(ROW1).after == ROW1.LFGFPlaystyle"), True)
do("ROW1.LFGFPlaystyle.shown = false; Fill(ROW1, 1, 'The Deadmines')")
check("...after the zone when there's no playstyle", val("MasterOptions_LFGForeverUpgrades.Region(ROW1).after == ROW1.LFGFZone"), True)
# loot not judged yet: one look a second for the whole list, as long as ten seconds
do('''LATER = {}; C_Timer.After = function(s, fn) LATER[#LATER + 1] = fn end
  function Second() local l = LATER; LATER = {}; for _, fn in ipairs(l) do fn() end return #l end
  Fire('LFG_LIST_SEARCH_RESULTS_RECEIVED'); Second(); LATER = {}
  MasterOptions_DungeonJournalUpgrades.Count = function(names) local n, s = COUNT(names); return n, s, true end
  Fill(ROW1, 1, 'The Deadmines'); Fill(ROW2, 3, 'New Keep')''')
check("two rows waiting: one look, not one each", val("#LATER"), 1)
do("for _ = 1, 8 do Second() end; UPGRADES['The Deadmines'] = 5; Second()")
check("...still looking nine seconds later", Label("ROW1"), "|cff1eff005 upgrades|r")
do("for _ = 1, 5 do Second() end")
check("...then no more", val("#LATER"), 0)
check("no errors", val("ERRS"), 0)
check.done()
