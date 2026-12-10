# DungeonJournal_QuestRoute: the quests of the dungeons you track (Dungeon Journal's filters, less done and in your log), a
# chain's first step still to do, left out and why (inside, item, level, busy, nowhere), Dungeon Journal's spot else QuestieDB's,
# givers together as one stop, the journey and its order, a stop off once its quests are picked up, the end, Pick up all.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # (run with -I)
from shared_lua import frames_test, module_source, Checks
lua = frames_test(sys.argv[1], r'''
  unpack = unpack or table.unpack
  SAID, COMBAT, LEVEL, DONE, LOG = {}, false, 30, {}, {}
  function print(s) SAID[#SAID + 1] = s end
  function Said(s) for _, l in ipairs(SAID) do if l:find(s, 1, true) then return true end end return false end
  function InCombatLockdown() return COMBAT end
  function UnitFactionGroup() return "Alliance" end
  function UnitLevel() return LEVEL end
  function hooksecurefunc(t, k, fn) local orig = t[k]; t[k] = function(...) orig(...); fn(...) end end
  C_QuestLog = { IsQuestFlaggedCompleted = function(id) return DONE[id] == true end,
                 GetLogIndexForQuestID = function(id) return LOG[id] and 1 or nil end }
  -- frames that take any call (buttons)
  local plain = CreateFrame
  function CreateFrame(...) local f = plain(...)
    f.shown = true
    function f:SetShown(v) self.shown = v and true or false end
    function f:IsShown() return self.shown end
    function f:SetText(t) self.text = t end
    function f:GetParent() return self.parent end
    function f:SetPoint(_, rel) self.rel = rel end
    return setmetatable(f, { __index = function() return function() end end }) end
  local SPOT = function(map, x, y, who) return { mapID = map, x = x, y = y, targetName = who } end
  -- Dungeon Journal: two tracked dungeons and one not
  ForeverDungeonJournal_NS = {
    DB = {
      ["The Deadmines"] = { quests = {
        { id = 1, name = "Red Silk Bandanas", faction = "Alliance", requires = 14 },               -- Questie's NPC 501
        { id = 2, name = "Collecting Memories", faction = "Alliance", requires = 14, startMap = SPOT(10, 0.5, 0.5, "Wilder") },
        { id = 3, name = "Oh Brother", faction = "Alliance", requires = 14, startMap = SPOT(10, 0.5, 0.5, "Wilder") }, -- same giver
        { id = 4, name = "Horde only", faction = "Horde", requires = 14, startMap = SPOT(10, 0.2, 0.2) },
        { id = 5, name = "Inside", faction = "Both", requires = 14, startsInDungeon = true },
        { id = 6, name = "Dropped", faction = "Both", requires = 14, startItem = { 99 } },
        { id = 7, name = "Too high", faction = "Both", requires = 40, startMap = SPOT(10, 0.9, 0.9) },
        { id = 8, name = "Done already", faction = "Both", requires = 14, startMap = SPOT(10, 0.3, 0.3) },
        { id = 9, name = "In my log", faction = "Both", requires = 14, startMap = SPOT(10, 0.3, 0.3) },
        { id = 10, name = "Daily", faction = "Both", repeatable = true, startMap = SPOT(10, 0.3, 0.3) },
        { id = 11, name = "Chain end", faction = "Both", requires = 14, startMap = SPOT(10, 0.95, 0.1) },
        { id = 12, name = "Busy chain", faction = "Both", requires = 14, startMap = SPOT(10, 0.95, 0.2) },
        { id = 13, name = "Nowhere", faction = "Both", requires = 14 },
      } },
      ["Wailing Caverns"] = { quests = {
        { id = 20, name = "Serpentbloom", faction = "Both", requires = 15, startMap = SPOT(20, 0.4, 0.6, "Apothecary Zamah") },
        { id = 2, name = "Collecting Memories", faction = "Alliance", requires = 14, startMap = SPOT(10, 0.5, 0.5, "Wilder") }, -- (in both)
      } },
      ["Ragefire Chasm"] = { quests = { { id = 30, name = "Not tracked", faction = "Both", startMap = SPOT(30, 0.5, 0.5) } } },
    },
    QUEST_PREREQ_CHAINS = { [11] = { { id = 111, name = "Chain start" }, { id = 112, name = "Chain middle" } },
                            [12] = { { id = 121, name = "Under way" } } },
    QUEST_PREREQ_DETAILS = { [112] = { requires = 12, startMap = SPOT(10, 0.6, 0.1, "Middle Giver") } },
    QuestTurnedIn = function(id) return DONE[id] == true end,
    IsQuestInLog = function(id) return LOG[id] == true end,
    QuestMatchesFaction = function(q, f) return q.faction == "Both" or q.faction == f end,
    QuestCountsForCharacter = function() return true end,
    PrereqChainOf = function(id) return ForeverDungeonJournal_NS.QUEST_PREREQ_CHAINS[id] end,
    UpdateQuestTrackButton = function() end,
  }
  ForeverDungeonJournalCharacterDB = { trackedDungeons = { "The Deadmines", "Wailing Caverns", "Gone Dungeon" } }
  -- Questie: quest 1 by NPC 501 in area 40 (map 10)
  local MODS = { QuestieDB = {
      QueryQuestSingle = function(id, k) if id == 1 and k == "startedBy" then return { { 501 } } end end,
      QueryNPCSingle = function(id, k) if id == 501 then return ({ spawns = { [40] = { { 70, 20 } } }, name = "Gryan Stoutmantle" })[k] end end,
      QueryObjectSingle = function() end },
    ZoneDB = { GetUiMapIdByAreaId = function(_, area) return area == 40 and 10 or nil end } }
  QuestieLoader = { ImportModule = function(_, n) return MODS[n] end }
  -- Shortest Path: you at x = 0, a straight line on each map (another map: far)
  FakePath(function(m1, x1, _, m2, x2) local fx = m1 == "player" and 0 or x1
    if m1 ~= "player" and m1 ~= m2 then return 5000 end return 1000 * math.abs(fx - x2) + (m2 == 20 and 3000 or 0) end)
  local commands = FakeCommands()
  function Cmd(rest) SAID = {}; commands.djquests(rest); Run(500) end
  function Order() local t = {} for _, s in ipairs(ROUTE or {}) do t[#t + 1] = s.title end return table.concat(t, ", ") end
  DONE[8], DONE[111], LOG[9], LOG[121] = true, true, true, true -- (the chain's first step done: its second is next)
''')
lua.eval("function(s) return load(s, '=djquestroute') end")(module_source(sys.argv[1]))("MasterOptions_DungeonJournal_QuestRoute")
E, L, check = lua.eval, lua.execute, Checks()

L('Cmd("")')
check("one journey, nearest first: Questie's giver, the chain's next step, the two together, the other dungeon's", E("Order()"),
      "Wilder (2 quests), Middle Giver, Gryan Stoutmantle, Apothecary Zamah")
check("...owned by the module, on the giver's map; Questie's NPC id handed on",
      E('OWNER == "Master Options: dungeon quests" and ROUTE[3].map == 10 and ROUTE[3].x == 0.7 and ROUTE[3].npc == 501'), True)
check("...a stop's tooltip names its quests and dungeons; a chain step for which quest",
      E('ROUTE[1].tooltip:find("Collecting Memories - The Deadmines", 1, true) ~= nil and ROUTE[2].tooltip:find("Chain middle (for Chain end)", 1, true) ~= nil'), True)
check("...said, with what's left out",
      E('Said("5 to pick up from 4 quest givers") and Said("Left out: 1 picked up inside the dungeon, 1 started by an item, 1 above your level, 1 waiting on a quest in your log, 1 with no known place.")'), True)
check("not: another faction's, done, in your log, repeatable, not tracked, twice",
      E('(function() for _, s in ipairs(ROUTE) do for _, q in ipairs(s.quests) do if q == 4 or q == 8 or q == 9 or q == 10 or q == 30 then return false end end end return #ROUTE[1].quests == 2 end)()'), True)

L('SENT = 0; Fire("QUEST_LOG_UPDATE"); Run(5)')
check("nothing picked up: the journey left alone", E("SENT"), 0)
L('LOG[2] = true; Fire("QUEST_ACCEPTED"); Run(5)')
check("one of a giver's two: the stop stays", E("SENT"), 0)
L('LOG[3] = true; Fire("QUEST_ACCEPTED"); Run(5)')
check("both: on to the next", E("SENT == 1 and Order()"), "Middle Giver, Gryan Stoutmantle, Apothecary Zamah")
L('COMBAT = true; LOG[112] = true; Fire("QUEST_ACCEPTED"); Run(5); HELD = SENT; COMBAT = false; Fire("PLAYER_REGEN_ENABLED"); Run(5)')
check("in a fight: after it", E("HELD == 1 and SENT == 2 and Order()"), "Gryan Stoutmantle, Apothecary Zamah")
L('SAID = {}; LOG[1], LOG[20] = true, true; Fire("QUEST_ACCEPTED"); Run(5)')
check("the last: the journey ends, said", E('ROUTE == nil and Said("dungeon quests: all picked up.")'), True)

L('LOG = { [121] = true }; DONE = { [8] = true, [111] = true }; Cmd(""); SAID = {}; for _, s in ipairs(ROUTE) do for _, q in ipairs(s.quests) do if q ~= 112 then LOG[q] = true end end end')
L('DONE[112] = true; Fire("QUEST_TURNED_IN"); Run(5)') # (the chain's middle handed in on the way: its end is open now, not on the journey)
check("a chain step done: its quest is next, named at the end", E('ROUTE == nil and Said("1 more to pick up now (/mo djquests again)")'), True)
L("Cmd(''); SAID = {}; ROUTE, WHY = nil, 'replaced'; Fire('QUEST_LOG_UPDATE'); Run(5)")
check("another journey in its place: nothing said", E("#SAID"), 0)
L("Cmd(''); Cmd('stop')")
check("/mo djquests stop", E('ROUTE == nil and Said("stopped")'), True)
L("ForeverDungeonJournalCharacterDB.trackedDungeons = {}; Cmd('')")
check("nothing tracked: said how", E('ROUTE == nil and Said("track a dungeon in Dungeon Journal first")'), True)

# Pick up all, beside the Track button: shown while it is and a dungeon is tracked
L(r'''
  TRACK = CreateFrame("Button"); TRACK.parent = CreateFrame("Frame")
  ForeverDungeonJournalFrame = { questTrackButton = TRACK }
  ForeverDungeonJournal_NS.UpdateQuestTrackButton("The Deadmines")
  PICK = (function() for i = #FRAMES, 1, -1 do if FRAMES[i].text == "Pick up all" then return FRAMES[i] end end end)()
  NONE = PICK and PICK.shown
  ForeverDungeonJournalCharacterDB.trackedDungeons = { "Wailing Caverns" }
  ForeverDungeonJournal_NS.UpdateQuestTrackButton("Wailing Caverns")
  SHOWN = PICK and PICK.shown
  TRACK.shown = false; ForeverDungeonJournal_NS.UpdateQuestTrackButton(nil)
  HID = PICK and PICK.shown
''')
check("Pick up all: beside Track, shown with a dungeon tracked, hidden with Track or none",
      E("PICK ~= nil and PICK.rel == TRACK and NONE == false and SHOWN == true and HID == false"), True)
L('LOG, DONE = {}, {}; ForeverDungeonJournalCharacterDB.trackedDungeons = { "Wailing Caverns" }; SAID = {}; PICK.OnClick(PICK); Run(500)')
check("...a click starts the journey", E('ROUTE ~= nil and Said("dungeon quests:")'), True)
check("no errors", E("ERRS"), 0)
check.done()
