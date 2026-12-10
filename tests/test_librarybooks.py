# OpenMap_LibraryBooks: a pin for every book you miss (not one carried or handed in) and the librarians; its click;
# the route: the order by Shortest Path's times (checked against every order there is), what's left out, the librarian
# at the end, fights waited out, nothing to reach, stopping it.
import itertools, random, sys
import os as _os, sys as _sys; _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))  # (run with -I)
from shared_lua import module_test, module_source, fake_frames, Checks
lua = module_test(sys.argv[1])
fake_frames(lua)
lua.execute(r'''
  MasterOptionsDB = {}
  FACTION, LEVEL, DONE, BAG, SAID, COMBAT = "Alliance", 60, {}, {}, {}, false
  function print(s) SAID[#SAID + 1] = s end
  function Said(s) for _, l in ipairs(SAID) do if l:find(s, 1, true) then return true end end return false end
  function UnitFactionGroup() return FACTION end
  function UnitLevel() return LEVEL end
  function UnitName() return "Testchar", "Alpha" end
  function GetRealmName() return "" end
  function InCombatLockdown() return COMBAT end
  NUM_BAG_SLOTS = 0
  C_QuestLog = { IsQuestFlaggedCompleted = function(q) return DONE[q] or false end }
  C_Container = { GetContainerNumSlots = function() return #BAG end,
                  GetContainerItemLink = function(_, s) return "|cffffffff|Hitem:1|h[" .. BAG[s] .. "]|h|r" end }
  C_Map = { GetMapInfo = function(m) return { name = "Zone " .. m } end }
  TIP = {}
  GameTooltip = { SetOwner = function() TIP = {} end, AddLine = function(_, l) TIP[#TIP + 1] = l end,
                  Show = function() end, Hide = function() end }
  function Tip(s) for _, l in ipairs(TIP) do if l:find(s, 1, true) then return true end end return false end
  ItemRefTooltip = {}
  Enum = { TooltipDataType = { Item = 0 } }
  TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) ITEMTIP = fn end }
  NAMES = { [209848] = "Goaz Scrolls", [2589] = "Linen Cloth", [215815] = "Defensive Magics 101" }
  function GetItemInfo(id) return NAMES[id] end
  Baganator = { API = { RegisterCornerWidget = function(_, id, update, init) MARK_ID, UPDATE, INIT = id, update, init end } }
  function Marked(id, link)
    MasterOptions_Shared.CornerIcon = function() return { tex = { SetTexture = function(_, t) TEXTURE = t end } } end
    return UPDATE(INIT({}), { itemID = id, itemLink = link })
  end
  function Hover(id) TIP = {}; ITEMTIP(GameTooltip, { id = id }) end
  WorldMapFrame = { IsShown = function() return true end, HookScript = function(_, _, fn) MAPSHOW = fn end }

  SET = { pins = {}, on = true }
  OpenMap = { MapLevels = { [1422] = { 51, 58 }, [1423] = { 53, 60 } }, GetModule = function() end,
    MapStitch = { IsBuilt = function() return true end, PinSet = function() return SET end,
      ClearPinSet = function(s) s.pins = {} end, SetPinSetOn = function(s, on) s.on = on end,
      AddPin = function(s, u, v, look, data)
        local p = { u = u, v = v, look = look, data = data, SetScript = function(self, k, fn) self[k] = fn end }
        s.pins[#s.pins + 1] = p; return p end } }
  OpenMapAPI = { WorldFromMap = function(m, x, y) return x, y end, RegisterMenuToggle = function(_, spec) if spec.id == "books" then TOGGLE = spec else MINITOGGLE = spec end end,
                 RefreshMenuToggles = function() REFRESHED = true end, RegisterCallback = function() end }
  function Pin(title) for _, p in ipairs(SET.pins) do if p.data.title == title then return p end end end

  -- Shortest Path: a minute for each hundredth of a map and five for each map between (a plain distance)
  ASKED, ROUTE, OWNER, NOWAY = 0, nil, nil, {}
  local function Where(m, x, y) if m == "player" then return 1453, 0.5, 0.5 end return m, x, y end
  function Seconds(m1, x1, y1, m2, x2, y2)
    m1, x1, y1 = Where(m1, x1, y1)
    return 60 * (math.abs(x1 - x2) + math.abs(y1 - y2)) * 100 + 300 * math.abs(m1 - m2) end
  ShortestPathForever = { API = {
    Estimate = function(m1, x1, y1, m2, x2, y2)
      if COMBAT then return nil, "combat" end
      ASKED = ASKED + 1
      if ALLBLOCKED or NOWAY[m2] then return nil, "unreachable" end
      return Seconds(m1, x1, y1, m2, x2, y2) end,
    NavigateRoute = function(owner, stops) if COMBAT then return false end OWNER, ROUTE = owner, stops; return true end,
    CurrentStop = function(owner) return ROUTE ~= nil and owner == OWNER and 1 or nil end,
    Cancel = function(owner) local had = ROUTE ~= nil and owner == OWNER; ROUTE = nil; return had end } }
  function SetItemRef() end
  function hooksecurefunc(name, fn) local was = _G[name]; _G[name] = function(...) was(...); fn(...) end end
  local registered = {}
  MasterOptions_Modules = { RegisterCommand = function(w, fn) registered[w] = fn end }
  function Cmd(rest) SAID = {}; registered.books(rest) end
''')
lua.eval("function(s) return load(s, '=librarybooks') end")(module_source(sys.argv[1]))("MasterOptions_OpenMap_LibraryBooks")
E, L, check = lua.eval, lua.execute, Checks()
L('M = MasterOptions_LibraryBooks; Fire("PLAYER_LOGIN"); MAPSHOW(); Run(3)')

check("39 books, each quest and title once", E('''(function() local q, t, n = {}, {}, 0
  for _, b in ipairs(M.BOOKS) do if not q[b.quest] and not t[b.title] and b.x > 0 and b.x < 1 and b.y > 0 and b.y < 1 then n = n + 1 end
    q[b.quest], t[b.title] = true, true end return n end)()'''), 39)
check("a pin for each book, one book's second copy and the two librarians", E("#SET.pins"), 42)
L('RUMI = "Rumi of Gnomeregan: The Collected Works"; function Copies(pins) local t = {} for k, p in pairs(pins) do local d = (p.data or k.data); if d.title == RUMI then t[#t + 1] = d.map end end table.sort(t) return table.concat(t, " ") end')
check("...Rumi of Gnomeregan in Loch Modan and in Westfall", E("Copies(SET.pins)"), "1432 1436")
L('Pin("Undead Potatoes"):OnEnter()')
check("its tooltip: zone, levels, the later books' librarian", E('Tip("Zone 1422 (level 51-58)") and Tip("Jennea Cannon") and Tip("Felstone Field: upstairs")'), True)
L('DONE[79948] = true; BAG = { "Goaz Scrolls", "Hearthstone" }; Fire("BAG_UPDATE_DELAYED"); Run(2)')
check("handed in and carried: gone from the map", E('#SET.pins == 40 and not Pin("Defensive Magics 101") and not Pin("Goaz Scrolls")'), True)
L('Pin("Garion Wendell"):OnEnter()')
check("the librarian's tooltip lists what you carry, and the count", E('Tip("Goaz Scrolls") and Tip("Handed in: 1 of 39")'), True)
check("in the bags: marked when it's a book still to hand in", E('MARK_ID == "masteroptions_library_book" and Marked(209848) and not Marked(2589) and not Marked(215815)'), True)
check("...by the link's name; a name not loaded yet is asked again", E('''(function() local before = Marked(1)
  NAMES[1] = "Demons and You"; return before == nil and Marked(1) and Marked(2, "|Hitem:2|h[Ka-Boom!]|h") end)()'''), True)
L("Hover(209848)")
check("its item tooltip: who takes it, the count", E('#TIP == 4 and Tip("Hand in to: Garion Wendell, Mage Quarter") and Tip("Handed in: 1 of 39")'), True)
check("...and the next reward", E("Tip('Next reward at 10: Scholarly Pendant or')"), True)
check("the next reward by how many you've handed in, none after 35",
      [E("M.NextReward(%d)" % n)[:17] for n in (9, 10, 24, 25, 34, 35, 40)],
      ["Next reward at 10", "Next reward at 20", "Next reward at 25", "Next reward at 35", "Next reward at 35", "No more rewards: ", "No more rewards: "])
L("Hover(215815)")
check("...one handed in says so", E('Tip("handed this one in already") and not Tip("Hand in to")'), True)
L("Hover(2589)")
check("...nothing on other items, nor in a fight", E("#TIP == 0 and (function() COMBAT = true; Hover(209848); COMBAT = false; return #TIP == 0 end)()"), True)
L('LEVEL = 20; Fire("PLAYER_LEVEL_UP"); Run(2)')
check("above your level and the enemy's city: red", E('''Pin("Undead Potatoes").look.color ~= nil and Pin("The Lessons of Ta'zo").look.color ~= nil and Pin("Conjurer's Codex").look.color == nil'''), True)
L('MARK = SET.pins[1]; BAG[#BAG + 1] = "Linen Cloth"; Fire("BAG_UPDATE_DELAYED"); Run(2)')
check("loot that's no book: the icons left as they are", E("SET.pins[1] == MARK"), True)
L('''Pin("Conjurer's Codex"):OnClick()''')
check("a click: a journey there", E("#ROUTE == 1 and ROUTE[1].map == 1419"), True)
L("TOGGLE.set(false)")
check("the switch off: no pins, saved", E("SET.on == false and #SET.pins == 0 and MasterOptionsDB.booksHidden == true and TOGGLE.get() == false"), True)
L('Cmd("show")')
check("/mo books show: back, OpenMap's button told", E("SET.on and #SET.pins == 40 and REFRESHED and MasterOptionsDB.booksHidden == nil"), True)

# which of the next rewards is an upgrade for you
L('''
  LINKS = { [281634] = "Field Researcher's Loop", [281635] = "Philanthropist's Ring", [277254] = "Truthseeker's Bow", [277258] = "Something Else", [277260] = "Researcher's Night Light" }
  local info = GetItemInfo
  function GetItemInfo(id) if LINKS[id] then return LINKS[id], "item:" .. id, 2, 30, NEEDS and NEEDS[id] or 1 end return info(id) end
  function GetLocale() return "enUS" end
  local S = MasterOptions_Shared
  REALS = { S.GearVerdictSoon, S.CheapUpgradesBest, S.OffSpecShort, S.GearForLater }
  S.GearVerdictSoon = function(link) return ({ ["item:281634"] = { upgrade = true }, ["item:281635"] = { upgrade = false, off = { spec = "Restoration", pct = 8 } }, ["item:277258"] = { upgrade = true } })[link] end
  S.CheapUpgradesBest = function() return { pct = 12 } end
  S.OffSpecShort = function() return "Resto" end
  S.GearForLater = function(link) return link == "item:277254" and 30 or nil end
''')
check("the next reward: an upgrade for you in green, for your off-spec in blue", E("M.NextReward(12)"),
      "Next reward at 20: Field Researcher's Loop |cff1eff00(upgrade +12%)|r or Philanthropist's Ring |cff66ccff(+8% Resto)|r")
check("...for a later level said; an item that isn't the one we take it for, or not judged yet: just the name", E("M.NextReward(20)"),
      "Next reward at 25: Truthseeker's Bow |cff9d9d9d(from level 30)|r, Crest of Elucidation or Researcher's Night Light")
L("local S = MasterOptions_Shared; S.GearVerdictSoon, S.CheapUpgradesBest, S.OffSpecShort, S.GearForLater = table.unpack(REALS); LINKS = {}")

# the minimap: HereBeDragons' pins, by where they are in the world
check("no pin library: nothing on the minimap, no error", E("ERRS"), 0)
L('''
  ONMINI, LEVELS = {}, {}
  Minimap = { GetFrameLevel = function() return 3 end }
  local plain = CreateFrame
  function CreateFrame(kind, ...) if kind ~= "Button" then return plain(kind, ...) end
    MADE = (MADE or 0) + 1
    local tex = { red = false, SetAllPoints = function() end, SetTexture = function(s, t) s.tex = t end, SetTexCoord = function() end,
      SetVertexColor = function(s, r, g) s.red = g < 1 end, ClearAllPoints = function() end, SetSize = function() end,
      SetPoint = function(s, p, rel, rp, x, y) s.dx, s.dy = x, y end }
    return { CreateTexture = function() return tex end, SetSize = function() end, Hide = function() end,
      SetHitRectInsets = function(s, l, r, t, b) s.hit = { l, r, t, b } end,
      SetFrameLevel = function(s, l) s.level = l end, SetScript = function(s, k, fn) s[k] = fn end } end
  local PINS = { AddMinimapIconWorld = function(_, ref, pin, instance, x, y) ONMINI[pin] = instance .. ":" .. ("%.1f"):format(x) end,
    RemoveMinimapIcon = function(_, ref, pin) ONMINI[pin] = nil end }
  local HBD = { GetWorldCoordinatesFromZone = function(_, x, y, map) if map == 1452 then return nil end return x * 1000, y * 1000, map > 1437 and 1 or 0 end }
  LibStub = function(name) return name == "HereBeDragons-Pins-2.0" and PINS or name == "HereBeDragons-2.0" and HBD or nil end
  function Mini(title) for p in pairs(ONMINI) do if p.data.title == title then return p end end end
  function MiniCount() local n = 0 for _ in pairs(ONMINI) do n = n + 1 end return n end
  Fire("PLAYER_LEVEL_UP"); Run(3)
''')
check("minimap: each book you miss, the librarian you carry one for only; one on a map it doesn't know left out",
      E('MiniCount() == 38 and Mini("Garion Wendell") ~= nil and Mini("Jennea Cannon") == nil and Mini("Goaz Scrolls") == nil and Mini("Ka-Boom!") == nil'), True)
check("...where it is in the world, over the minimap, red above your level", E('''ONMINI[Mini("Conjurer's Codex")] == "0:554.0" and Mini("Conjurer's Codex").level == 8 and Mini("Undead Potatoes").icon.red
  and not Mini("Conjurer's Codex").icon.red'''), True)
check("...the librarian's icon beside them (up and right, where the mouse takes it too), not over Questie's ?; a book's on its spot",
      E('''Mini("Garion Wendell").icon.dx > 0 and Mini("Garion Wendell").icon.dy > 0 and Mini("Garion Wendell").hit[1] > 0
  and Mini("Garion Wendell").hit[3] < 0 and Mini("Conjurer's Codex").icon.dx == 0'''), True)
L('''Mini("Conjurer's Codex"):OnEnter(); ROUTE = nil; Mini("Conjurer's Codex"):OnClick()''')
check("...its tooltip and click as on the map", E('Tip("Zone 1419") and #ROUTE == 1 and ROUTE[1].map == 1419'), True)
L('WAS = MADE; BAG[#BAG + 1] = "Demons and You"; Fire("BAG_UPDATE_DELAYED"); Run(3)')
check("...picked up: gone, with the world map closed or not; the pins used again", E('Mini("Demons and You") == nil and MiniCount() == 37 and MADE == WAS'), True)
L('''READ, SORTED = 0, 0
  IDS = { ["Linen Cloth"] = 2589, ["Goaz Scrolls"] = 209848, ["Demons and You"] = 77, Hearthstone = 6948 }
  C_Container.GetContainerItemID = function(_, s) return IDS[BAG[s]] end
  local link, done = C_Container.GetContainerItemLink, C_QuestLog.IsQuestFlaggedCompleted
  C_Container.GetContainerItemLink = function(...) READ = READ + 1; return link(...) end
  C_QuestLog.IsQuestFlaggedCompleted = function(q) SORTED = SORTED + 1; return done(q) end
  Fire("BAG_UPDATE_DELAYED"); Run(3); READ, SORTED = 0, 0
  for _ = 1, 5 do Fire("BAG_UPDATE_DELAYED"); Run(3) end''')
check("looting no book: no name read, no quest asked about, nothing drawn", E("READ + SORTED"), 0)
check("...the books carried known by item ID", E('Mini("Demons and You") == nil and Mini("Goaz Scrolls") == nil and MiniCount() == 37'), True)
L("MINITOGGLE.set(false)")
check("its own switch off: only the minimap's gone", E("MiniCount() == 0 and #SET.pins > 0 and MasterOptionsDB.booksMiniHidden == true"), True)
L("TOGGLE.set(false); MINITOGGLE.set(true)")
check("...on again while the map's are off: both on", E("MiniCount() == 37 and SET.on and MasterOptionsDB.booksHidden == nil"), True)
L("TOGGLE.set(false)")
check("the map's switch off: both gone", E("MiniCount() == 0 and SET.on == false"), True)
L('TOGGLE.set(true); table.remove(BAG); Fire("BAG_UPDATE_DELAYED"); Run(3)')

# the route
L('ROUTE = nil; Cmd("route"); Run(2000)')
check("the route: without those above your level (5) and Orgrimmar", E('#ROUTE'), 39 - 2 - 5 - 1 + 2)
check("...said, with the librarian it ends at", E('Said("5 above your level") and Said("1 in an enemy city") and Said("ending at Garion Wendell")'), True)
check("...the librarians last", E("ROUTE[#ROUTE - 1].npc == 211033 and ROUTE[#ROUTE].npc == 5497"), True)
L('ROUTE = nil; Cmd("route all"); Run(2000)')
check("route all: every book you miss, once", E('''(function() local t, n = {}, 0 for _, s in ipairs(ROUTE) do if not t[s.title] then n = n + 1 end t[s.title] = true end
  return n == #ROUTE and n end)()'''), 39)

L('ROUTE = nil; COMBAT = true; Cmd("route"); Run(20); IDLE = ROUTE == nil; COMBAT = false; Run(2000)')
check("a fight: waited out", E("IDLE and ROUTE ~= nil"), True)
L('NOWAY[1419] = true; Cmd("route"); Run(2000); NOWAY = {}')
check("no way to one: left out and said", E('#ROUTE == 32 and Said("1 with no way there")'), True)
L('ROUTE = nil; BAG = {}; ALLBLOCKED = true; Cmd("route"); Run(2000)')
check("no way to any: no journey", E('ROUTE == nil and Said("finds no way")'), True)
L('ALLBLOCKED = false; for _, b in ipairs(M.BOOKS) do NOWAY[b.map] = true end; Cmd("route"); Run(2000)')
check("...nor one to the librarian with nothing to hand in", E("ROUTE == nil"), True)
L('BAG = { "Goaz Scrolls" }; Cmd("route"); Run(2000); NOWAY = {}')
check("...but with a book in the bags: to the one who takes it", E("#ROUTE == 1 and ROUTE[1].npc == 211033"), True)
L('ROUTE = nil; Cmd("route"); Run(5); Cmd("stop"); Run(2000)')
check("stopped while it's worked out: no journey", E('ROUTE == nil and Said("route stopped")'), True)

# skipping: six books left, in a line by level, each a step further
L('''KEPT = { {}, OpenMap.MapLevels, Seconds, ShortestPathForever.API.Estimate, LEVEL }
  for _, b in ipairs(M.BOOKS) do DONE[b.quest] = true end
  LINE = { "Conjurer's Codex", "Demons and You", "Goaz Scrolls", "Ka-Boom!", "Undead Potatoes", "Necromancy 101" }
  SPOT, LEVEL, OpenMap.MapLevels = {}, 60, {}
  for i, t in ipairs(LINE) do for _, b in ipairs(M.BOOKS) do if b.title == t then DONE[b.quest] = nil; SPOT[b.map .. b.x] = i end end end
  ShortestPathForever.API.Estimate = function(m1, x1, _, m2, x2)
    local a, b = m1 == "player" and 0 or SPOT[m1 .. x1] or 7, SPOT[m2 .. x2] or 7
    return 600 * math.abs(a - b) end
  function Levels(...) for i, l in ipairs({ ... }) do for _, b in ipairs(M.BOOKS) do if b.title == LINE[i] then OpenMap.MapLevels[b.map] = { l, l + 9 } end end end end
  function Order() local t = {} for _, s in ipairs(ROUTE) do for i, l in ipairs(LINE) do if s.title == l then t[#t + 1] = i end end end return table.concat(t) end
  function Find(i) for _, b in ipairs(M.BOOKS) do if b.title == LINE[i] then return b end end end
  ROUTE = nil; BAG = {}; Cmd("skip")''')
check("skip with no route: said", E('ROUTE == nil and Said("no library book route under way")'), True)
L('Levels(20, 20, 20, 20, 55, 55); Cmd("route"); Run(2000)')
check("the line in its order (two zones shared: the same level)", E("Order()"), "123456")
L('Cmd("skip"); Run(2000)')
check("skip: two later, the rest as it was, the librarians still last", E('Order() == "231456" and ROUTE[#ROUTE].npc ~= nil'), True)
check("...said: what moved, after what, what's next", E('''Said("Conjurer's Codex skipped for now: it comes after Goaz Scrolls. Next: Demons and You")'''), True)
L('Levels(20, 20, 55, 55, 55, 55); Cmd("route"); Run(2000); Cmd("skip"); Run(2000)')
check("a higher-level book two on: before it", E("Order()"), "213456")
L('Levels(20, 55, 55, 55, 55, 55); Cmd("route"); Run(2000); Cmd("skip"); Run(2000)')
check("only higher-level ones left: just after the next", E("Order()"), "213456")
L('Levels(20, 24, 24, 24, 24, 24); Cmd("route"); Run(2000); SHIFT = true; function IsShiftKeyDown() return SHIFT end; M.Draw(); Pin(LINE[2]):OnEnter(); Pin(LINE[2]):OnClick(); Run(2000)')
check("Shift-click on an icon: that one, those before it stay", E('Order() == "134256" and Tip("Shift-click: skip it")'), True)
L('DONE[Find(1).quest] = true; Cmd("skip"); Run(2000)')
check("...the book you have is off the route, every other still on it", E('''#Order() == 5 and not Order():find("1") and Order():sub(1, 1) ~= "3"'''), True)
L('DONE = {}; for _, b in ipairs(M.BOOKS) do DONE[b.quest] = b.title ~= LINE[6] end; Cmd("skip"); Run(2000)')
check("the last one: can't go later, said", E('Said("is the last book on the route already")'), True)
L('SHIFT = false; Pin(LINE[2]):OnClick(); Cmd("skip")')
check("a plain click replaces the route: nothing to skip", E('Said("no library book route under way")'), True)
L('''OpenMap.MapLevels, ShortestPathForever.API.Estimate, LEVEL = KEPT[2], KEPT[4], KEPT[5]; DONE = {}; ROUTE = nil''')
check("every book says how to get it; no line breaks in it", E('''(function() for _, b in ipairs(M.BOOKS) do if type(b.how) ~= "string" or #b.how < 20 or b.how:find("\\n") then return b.title end end return 40 end)()'''), 40)

# a book with two copies: the nearer one on the route, never both
L("""KEPT = { ShortestPathForever.API.Estimate, OpenMap.MapLevels }; OpenMap.MapLevels = {}; LEVEL, BAG, DONE = 60, {}, {}
  for _, b in ipairs(M.BOOKS) do DONE[b.quest] = b.title ~= RUMI and b.title ~= "Goaz Scrolls" and b.title ~= "Ka-Boom!" end
  NEARER = 1432
  ShortestPathForever.API.Estimate = function(m1, _, _, m2) if NOWAY[m2] then return nil, "unreachable" end
    return m2 == NEARER and 60 or (m2 == 1432 or m2 == 1436) and 900 or 300 end
  function Maps() local t = {} for _, s in ipairs(ROUTE or {}) do if s.title == RUMI then t[#t + 1] = s.map end end return table.concat(t, " ") end
  ROUTE = nil; Cmd("route"); Run(200)""")
check("two copies: the nearer one only, counted once", E('Maps() == "1432" and Said("through 3 library books") and Said("route: 3 books")'), True)
L('M.Draw(); SHIFT = true; for _, p in ipairs(SET.pins) do if p.data.map == 1436 and p.data.title == RUMI then p:OnClick() end end; Run(200); SHIFT = false')
check("...skipped by the other copy's icon: later, still to the one on the route", E('Maps() == "1432" and ROUTE[1].title ~= RUMI and Said("skipped for now")'), True)
L('NEARER = 1436; Cmd("route"); Run(200)')
check("...the other one when that's nearer", E("Maps()"), "1436")
L('NOWAY[1436] = true; Cmd("route"); Run(200)')
check("...no way to one: the other, nothing left out", E('Maps() == "1432" and not Said("no way there")'), True)
L('NOWAY[1432] = true; Cmd("route"); Run(200); NOWAY = {}')
check("...to neither: one book left out, not two", E('Maps() == "" and Said("1 with no way there")'), True)
L('ROUTE = nil; SAID = {}; SetItemRef("addon:MasterOptions:books:1432"); Run(200)')
check("...Loch Modan's books: its copy there", E("#ROUTE == 1 and Maps()"), "1432")
L('DONE[79093] = true; M.Draw()')
check("...handed in: both icons gone", E("Copies(SET.pins)"), "")
L("ShortestPathForever.API.Estimate, OpenMap.MapLevels = KEPT[1], KEPT[2]; DONE, ROUTE, SAID = {}, nil, {}")

# coming into a zone: the books you miss there, once, with a link to a journey through them
L("""HERE, TAXI, INSIDE, BAG, LEVEL = 1419, false, false, {}, 60
  C_Map.GetBestMapForUnit = function() return HERE end
  C_Map.GetMapInfo = function(m) return { name = "Zone " .. m, parentMapID = m == 9999 and 1422 or 947 } end
  function UnitOnTaxi() return TAXI end
  function IsInInstance() return INSIDE end
  function Enter(map, event) SAID = {}; HERE = map; Fire(event or "ZONE_CHANGED_NEW_AREA"); Run(5) end
  TAXI = true; Enter(1419)""")
check("zone line: not on a flight over it", E("#SAID"), 0)
L('TAXI = false; Enter(1419, "PLAYER_CONTROL_GAINED")')
check("...but where it lands: the books there and the link", E("""#SAID == 1 and Said("to find in Zone 1419") and Said("Conjurer's Codex") and Said("|Haddon:MasterOptions:books:1419|h[Take me there]|h")"""), True)
L("Enter(1419)")
check("...once a session", E("#SAID"), 0)
L('INSIDE = true; Enter(1422); QUIET = #SAID; INSIDE = false; LEVEL = 20; Enter(1422); QUIET = QUIET + #SAID; LEVEL = 60')
check("...not in an instance, nor above your level", E("QUIET"), 0)
L('MasterOptionsDB.booksZone = false; Enter(1422); QUIET = #SAID; MasterOptionsDB.booksZone = nil; ROUTE, OWNER = {}, "x"; Enter(9999)')
check("...switched off: nothing; in a cave's own map: the zone around it", E('QUIET == 0 and Said("to find in Zone 1422") and Said("Undead Potatoes")'), True)
L('ROUTE = nil; SetItemRef("addon:MasterOptions:other:1"); Run(50); NONE = ROUTE == nil; SetItemRef("addon:MasterOptions:books:1422"); Run(2000)')
check("the link: a journey through that zone's books only, no librarian", E("""NONE and ROUTE ~= nil and #ROUTE > 0 and (function()
  for _, s in ipairs(ROUTE) do if s.map ~= 1422 or s.npc then return false end end return true end)()"""), True)
L('Enter(1423)')
check("...with a book route under way: no line", E("#SAID"), 0)
L('for _, b in ipairs(M.BOOKS) do DONE[b.quest] = true end; SAID = {}; ROUTE = nil; SetItemRef("addon:MasterOptions:books:1422"); Run(50)')
check("...none left there: said", E('ROUTE == nil and Said("no library book left to find in Zone 1422")'), True)

L('for _, b in ipairs(M.BOOKS) do DONE[b.quest] = true end; BAG = {}; Cmd("route"); M.Draw()')
check("all handed in: said, no pins at all", E('Said("every library book is handed in") and #SET.pins == 0'), True)
L('FACTION = "Horde"; DONE = {}; M.Draw()')
check("Horde: the Undercity's librarians, Ironforge red", E('''Pin("Owen Thadd") ~= nil and Pin("Garion Wendell") == nil
  and Pin("Archmage Antonidas: The Unabridged Autobiography").look.color ~= nil and Pin("The Lessons of Ta'zo").look.color == nil'''), True)

# the order: against the best of all orders, on random maps of 7 (local search: close to it, never longer than it began)
random.seed(4)
improve, worst = E('''function(order, cost, last) local t = {} for i = 1, 7 do t[i] = order[i] end
  M.Improve(t, function(a, b) return cost[a][b] end, last) return t end'''), 1
kept = True
for _ in range(40):
    p = [(random.random() * 3600, random.random() * 3600) for _ in range(9)]
    d = [[abs(a[0] - b[0]) + abs(a[1] - b[1]) for b in p] for a in p]
    trip = lambda o: sum(d[a][b] for a, b in zip((0,) + tuple(o), tuple(o) + (8,)))
    cost = lua.table_from({a: lua.table_from({b: d[a][b] for b in range(9)}) for a in range(9)})
    out = list(improve(lua.table_from(range(1, 8)), cost, 8).values())
    kept = kept and sorted(out) == list(range(1, 8)) and trip(out) <= trip(range(1, 8)) + 1e-6
    worst = max(worst, trip(out) / min(trip(o) for o in itertools.permutations(range(1, 8))))
L('''PAUSES = 0; local t = {} for i = 1, 30 do t[i] = (i * 7) % 31 end
  M.Improve(t, function(a, b) return math.abs(a - b) * 60 end, nil, function() PAUSES = PAUSES + 1 end)''')
check("...worked out over many frames, not in one", E("PAUSES > 3"), True)
check("the order: every stop kept, never longer than before", kept, True)
check("...within 15%% of the shortest there is (worst %.3f)" % worst, worst < 1.15, True)
check("no errors", E("ERRS"), 0)
check.done()
