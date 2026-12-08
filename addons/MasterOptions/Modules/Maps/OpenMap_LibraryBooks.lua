-- Master Options module: runs when OpenMap is loaded.
MasterOptions_Module("OpenMap_LibraryBooks", { "OpenMap" }, function(ADDON)

-- The library books (40, each handed in once to your faction's librarian) on OpenMap's world map, and the shortest
-- trip through the ones you're missing.
--   * a book icon where each one lies, gone once you carry the book or have handed it in (each is a quest of its own);
--     and the librarians. Questie knows these quests but keeps them off its map, so nothing shows twice.
--   * the same icons on the minimap as you come near one (below), and the librarian you carry a book for
--   * click one: Shortest Path's journey there (without it: OpenMap follows the spot)
--   * the route (right-click on the Library books button on OpenMap's map, or /mo books route): Shortest Path's own
--     travel times between the books (walks, flights, boats, zeppelins), the order worked out here - its own stop
--     ordering isn't in its API - and handed to it as one journey with numbered stops, ending at the librarian.
--   * skip one (Shift-click its icon, or /mo books skip for the next): later on the route, before the higher-level books
--   * a book you carry: the hand-in question mark on its slot in Baganator's bags, and who takes it in its tooltip
-- The switches are in OpenMap's menu (Show > Master Options), saved in MasterOptionsDB.booksHidden (both maps) and
-- booksMiniHidden (the minimap's).

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON)

local OWNER = "Master Options: library books" -- (Shortest Path's name for whose journey it is)
local ICON = "Interface\\Icons\\INV_Misc_Book_09"
local NPC_ICON = "Interface\\Icons\\INV_Misc_Book_11"
local CROP = { 0.08, 0.92, 0.08, 0.92 }

-- quest, book, what it looks like, map, x, y, how to get it. Quests: QuestieDB. The last eight (LATE) go to another NPC
-- than the rest. Where they are and how to get them is the work of these guides' authors - thank you:
--   Wowhead, "Collecting Library Books" by Serenal (2026-12-01): the places
--   Method, "All Library Books Locations and Rewards", and Warcraft Tavern, "Library Books Guide": how to get each one
--   ForeverChanges (Vektor), ForeverSpec (Geery), WarcraftMaps (Miisuto), SPACE4GAMES (Kevin Link): where those two differ,
--   and the two books neither has
local BOOKS = {
    { 79948, "Defensive Magics 101", "Manual", 1416, 48.4, 57.6,
      "The ogre tower at Gallows' Corner: the manual is on a crate inside. Ogres of level 35-40; alone, wait behind the crate until the one in the room walks off." },
    { 79949, "A Web of Lies: Debunking Myths and Legends", "Scrolls", 1417, 73.6, 65.2,
      "Witherbark Village, east side: scrolls on the ground by the tent against the mountain. Trolls of level 32-34; you can loot them through the tent's wall." },
    { 81952, "Everyday Etiquette", "Book", 1447, 20.7, 62.0,
      "Haldarr Encampment, west side: on a box. Satyrs of level 45-46." },
    { 79951, "Mummies: A Guide to the Unsavory Undead", "Scrolls", 1418, 56.7, 39.9,
      "A crypt in the butte southeast of Angor Fortress: climb to the camp with two dwarves and follow the path in. Scrolls beside two bodies." },
    { 78145, "Arcanic Systems Manual", "Manual", 1413, 56.3, 8.8,
      "The Sludge Fen: the control room at the top of the oil rig, on the chair behind Supervisor Lugwizzle." },
    { 79097, "Baxtan: On Destructive Magics", "Goblin Tome", 1413, 62.7, 36.3,
      "Ratchet: upstairs in the engineering shop, on the table between Gagsprocket and Gazlowe." },
    -- (52.8, 54.7 on the map of the cave outside the dungeon, uiMap 11: here as a point of The Barrens, the map
    -- OpenMap and Shortest Path both know)
    { 78143, "Secrets of the Dreamers", "Scrolls", 1413, 47.6, 34.2,
      "Wailing Caverns: the last room of the cave outside the dungeon (way in at 46.0, 36.5). Don't go through the dungeon's portal." },
    { 81956, "Conjurer's Codex", "Book", 1419, 55.4, 32.2,
      "On the ground in the rubble by the road." },
    { 81953, "Stonewrought Design", "Book", 1428, 29.0, 28.9,
      "Blackrock Mountain: down the chain to the island in the middle, then downstairs in the tomb, by Franclorn Forgewright. Outside the dungeons." },
    { 78124, "Nar'thalas Almanac, Vol. 74", "Scrolls", 1439, 59.6, 22.2,
      "Ruins of Mathystra: down the stairs in the middle, on the landing before the water. Naga of level 19-21." },
    { 79950, "Demons and You", "Mysterious Book", 1443, 55.1, 26.2,
      "Thunder Axe Fortress: on the table in the main room of the large building. Enemies of level 30-32." },
    { 78147, "Crimes Against Anatomy", "Spellbook", 1431, 16.6, 28.5,
      "Raven Hill Cemetery: the westernmost crypt, down the stairs to the last room, on the table at its far end. Undead of level 27-28, many of them." },
    { 79952, "RwlRwlRwlRwl!", "Waterlogged Book", 1445, 57.2, 20.8,
      "The murloc camp by Witch Hill, east side: on the ground by the fire. Murlocs of level 35-36." },
    { 79092, "Archmage Theocritus' Research Journal", "Library Book", 1429, 65.4, 70.1,
      "Tower of Azora: the top floor, on the low table by the stairs." },
    { 81951, "The Liminal and the Arcane", "Book", 1444, 50.6, 15.7,
      "Nobody has reported finding it in Forever: in Season of Discovery it lay behind a Nightmare Incursion portal." },
    { 81954, "Venomous Journeys", "Book", 1425, 36.0, 72.8,
      "Shadra'Alor, the eastern pyramid: on the floor inside. Trolls and spiders of level 44-45; you can pull the one on top and loot through the wall." },
    { 79091, "Archmage Antonidas: The Unabridged Autobiography", "Library Book", 1455, 75.7, 10.5,
      "The Hall of Explorers: on the large table in the small room at the back." },
    { 78148, "Runes of the Sorcerer-Kings", "Scrolls", 1432, 77.4, 14.0,
      "Mo'grosh Stronghold: the middle cave (way in at 74.5, 19.6), in the small side room on the left, by the wall. Elite ogres of level 19-20." },
    { 79094, "The Lessons of Ta'zo", nil, 1454, 38.7, 78.4,
      "Valley of Spirits, Darkbriar Lodge: click the large painted stone by the mage trainer (Mural of Ta'zo)." },
    { 81955, "A Mind of Metal", "Book", 1427, 37.8, 49.3,
      "The Cauldron, northwest camp: on the table in the tent apart from the others. Dark Iron dwarves of level 45-46." },
    { 79096, "Ataeric: On Arcane Curiosities", nil, 1421, 43.4, 41.2,
      "The Sepulcher: the main building's ground floor, on the shelf by Sebastian Meloche (Arcane Secrets)." },
    { 78127, "The Dalaran Digest, Vol. 23", "Dalaran Digest", 1421, 63.5, 63.1,
      "Ambermill: the shelf in the main hall of the town hall. Mages of level 17-18, neutral to the Alliance." },
    { 78149, "Fury of the Land", "Scrolls", 1442, 74.4, 85.7,
      "Grimtotem Post, east side: on a barrel in the small tent by the large totem. Grimtotem of level 16-18." },
    { 79535, "Basilisks: Should Petrification be Feared?", "Research Notes", 1434, 41.4, 50.9,
      "Crystalvein Mine: on the table outside the cave (the path up starts at 37.1, 48.8). Basilisks of level 40-41." },
    { 79953, "A Luddite's Guide to Caring for Your Demonic Pet", nil, 1435, 61.4, 22.4,
      "Fallow Sanctuary: in a locked cage. The Rusted Cage Key is a rare drop from Lost One Hunters and Riftseekers and says Mage only; some loot the book through the bars." },
    { 81947, "Sanguine Sorcery", "Book", 1435, 70.0, 51.0,
      "The Temple of Atal'Hakkar: on the ground at the back of its top level, outside. Swim across the Pool of Tears; don't go into the dungeon." },
    { 81949, "Legends of the Tidesages", "Book", 1446, 72.7, 47.8,
      "Lost Rigger Cove: the bookshelf in the middle one of the three buildings. Pirates of level 44-45." },
    { 79947, "Geomancy: The Stone-Cold Truth", "Scrolls", 1441, 34.4, 40.1,
      "Darkcloud Pinnacle, over the rope bridges: the large hut at the top, on the left. One Grimtotem of level 28 inside, a few outside." },
    { 79095, "The Apothecary's Metaphysical Primer", "Apothecary Society Primer", 1420, 59.4, 52.3,
      "Brill: the alchemist's small house by the stables, on the shelf as you walk in." },
    { 78142, "Bewitchments and Glamours", "Spellbook", 1436, 45.4, 70.5,
      "Moonbrook: on a shelf in the first small house. Defias of level 14-15." },
    { 79093, "Rumi of Gnomeregan: The Collected Works", "Gnomish Tome", 1436, 52.7, 53.8,
      "Sentinel Hill: in the inn, behind the innkeeper. The same book is in Loch Modan too (35.6, 48.9): upstairs in Thelsamar's inn, on the table." },
    { 78146, "Goaz Scrolls", "Scrolls", 1437, 33.6, 47.9,
      "Whelgar's Excavation Site: the lower level, along the right wall to its end, in the half-buried pottery." },
    { 84396, "Magma or Lava?", nil, 1428, 29.6, 28.2,
      "Blackrock Mountain: down the chains, past Lothos Riftwaker, on the floor as you come into the quarry. Outside Blackrock Depths." },
    { 84398, "A Study of the Light", nil, 1423, 71.8, 48.2,
      "Light's Hope Chapel: on the floor inside, at the back on the left." },
    { 84401, "Scourge: Undead Menace or Misunderstood?", nil, 1423, 31.3, 21.0,
      "Plaguewood: on a table. Undead of level 54-55 and a patrolling elite: let it walk on first. Not there? Some guides have it on a box before the bridge to Stratholme (26.6, 14.5)." },
    { 84400, "The Knight and the Lady", nil, 1423, 47.3, 42.3,
      "Blackwood Lake, east side: on the floor of the burnt-down house. Bats and plaguehounds of level 54-55." },
    { 84397, "Northern Kalimdor - A Comprehensive Guide", nil, 1448, 65.2, 3.3,
      "Timbermaw Hold's tunnel, about halfway: beside the bridge, on the left. Furbolgs of level 52-55, unless they're friendly to you." },
    { 84402, "Necromancy 101", nil, 1422, 69.4, 72.8,
      "Caer Darrow: in the ruined keep above Scholomance, turn right and go upstairs, on a table. Not behind the dungeon's locked door." },
    { 84395, "Undead Potatoes", nil, 1422, 38.3, 54.6,
      "Felstone Field: upstairs in the house by the barn. Undead of level 50-52 around it, one in the room." },
    { 84399, "Ka-Boom!", nil, 1452, 60.7, 37.7,
      "Everlook: the alchemy shop, on the shelf behind the vendor." },
}
for i, b in ipairs(BOOKS) do
    BOOKS[i] = { quest = b[1], title = b[2], look = b[3], map = b[4], x = b[5] / 100, y = b[6] / 100, how = b[7],
                 late = b[1] >= 84395 }
end
-- who takes them: [faction] = { the first 32, the last eight } (QuestieDB's traces: finishedBy, per faction)
local NPCS = {
    Alliance = { { npc = 211033, title = "Garion Wendell", map = 1453, x = 0.488, y = 0.866, where = "Mage Quarter, Stormwind" },
                 { npc = 5497, title = "Jennea Cannon", map = 1453, x = 0.376, y = 0.808, where = "Mage Quarter, Stormwind" } },
    Horde = { { npc = 211022, title = "Owen Thadd", map = 1458, x = 0.736, y = 0.330, where = "Magic Quarter, Undercity" },
              { npc = 7825, title = "Oran Snakewrithe", map = 1458, x = 0.733, y = 0.326, where = "Magic Quarter, Undercity" } },
}
-- the other side's cities: guards all the way, so not on a route unless you ask for all
local CITY = { [1455] = "Alliance", [1454] = "Horde" }

local function Say(text) print("|cffffd200Master Options:|r " .. text) end
local function Faction() return UnitFactionGroup("player") == "Horde" and "Horde" or "Alliance" end
local function Librarian(book) return NPCS[Faction()][book.late and 2 or 1] end
local function HandInTo(book)
    local to = Librarian(book)
    return "Hand in to: " .. to.title .. ", " .. to.where
end
-- what the librarian gives for so many books, one of each: { how many, { item, name } ... } (item IDs: Warcraft Tavern's
-- and Method's library book guides, 2026-12-07)
local REWARDS = {
    { 10, { 277203, "Scholarly Pendant" }, { 277204, "Erudite's Amulet" } },
    { 20, { 281634, "Field Researcher's Loop" }, { 281635, "Philanthropist's Ring" } },
    { 25, { 277254, "Truthseeker's Bow" }, { 277258, "Crest of Elucidation" }, { 277260, "Researcher's Night Light" } },
    { 35, { 281637, "Antique Bulwark" }, { 281636, "Museum Keeper's Chain" }, { 277202, "Artifact Seeker's Pendant" } },
}

-- what a reward is to you, by whoever judges upgrades: " (upgrade +12%)" green, " (+8% Resto)" blue for your off-spec, " (from
-- level 30)" grey; "" for none of these, or not known yet (worked out in the background: there at the next look)
local function RewardMark(item, name)
    local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    local real, link = info(item)
    if not link then
        S.LoadItem(item, function() end)
        return ""
    end
    local locale = GetLocale and GetLocale() or ""
    if locale:find("^en") and real ~= name then return "" end -- (not the item we take it for: nothing said)
    local later = S.GearForLater(link)
    if later then return (" |cff9d9d9d(from level %d)|r"):format(later) end
    local pawn = _G.MasterOptions_Pawn
    local judge = type(pawn) == "table" and type(pawn.Judge) == "function" and pawn.Judge() or nil
    local v = S.GearVerdictSoon(link)
    local up, pct = v and v.upgrade, nil
    if judge == "Pawn" then
        pct = pawn.UpgradePercent(link)
        up, pct = pct and true or false, pct and pct * 100 or nil
    elseif up then
        local best = S.CheapUpgradesBest(link)
        pct = type(best) == "table" and tonumber(best.pct) or nil
    end
    if up then return (" |cff1eff00(upgrade%s)|r"):format(pct and (" +%.0f%%"):format(pct) or "") end
    if v and v.off then return (" |cff66ccff(+%.0f%% %s)|r"):format(v.off.pct, S.OffSpecShort() or v.off.spec) end
    return ""
end
local function Progress(done) return ("Handed in: %d of %d"):format(done, #BOOKS) end
local function NextReward(done)
    for _, r in ipairs(REWARDS) do
        if done < r[1] then
            local names = {}
            for i = 2, #r do
                local ok, mark = pcall(RewardMark, r[i][1], r[i][2])
                names[#names + 1] = r[i][2] .. (Check("a library book reward", ok, mark) and mark or "")
            end
            local last = table.remove(names)
            return ("Next reward at %d: %s or %s"):format(r[1], table.concat(names, ", "), last)
        end
    end
    return "No more rewards: you've handed in enough for all of them"
end

---------------------------------------------------------------------------
-- What you have: handed in (its quest done), carried (its name on an item in your bags)
---------------------------------------------------------------------------
local function HandedIn(book)
    local q = _G.C_QuestLog
    local done = q and q.IsQuestFlaggedCompleted or _G.IsQuestFlaggedCompleted
    return done and done(book.quest) and true or false
end

local BY_TITLE = {}
for _, b in ipairs(BOOKS) do BY_TITLE[b.title] = b end

local bookOf = {} -- [itemID] = its book, or false (the items are named as their books)
local function BookOf(id, link)
    if bookOf[id] == nil then
        local name = type(link) == "string" and link:match("%[(.-)%]")
            or ((C_Item and C_Item.GetItemInfo) or GetItemInfo)(id)
        if not name or name == "" then return nil end -- (not loaded yet: asked again)
        bookOf[id] = BY_TITLE[name] or false
    end
    return bookOf[id] or nil
end

-- (by item ID: each one's name read once - this is looked at whenever you loot)
local function Carried()
    local names = {}
    local idOf = C_Container.GetContainerItemID
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local id = idOf and idOf(bag, slot)
            if id then
                if bookOf[id] == nil then BookOf(id, C_Container.GetContainerItemLink(bag, slot)) end
                if bookOf[id] then names[bookOf[id].title] = true end
            elseif not idOf then
                local link = C_Container.GetContainerItemLink(bag, slot)
                local name = type(link) == "string" and link:match("%[(.-)%]")
                if name then names[name] = true end
            end
        end
    end
    return names
end

-- the books still to find, those you carry, and how many are handed in
local function Sort()
    local missing, carried, done, bags = {}, {}, 0, Carried()
    for _, b in ipairs(BOOKS) do
        if HandedIn(b) then done = done + 1
        elseif bags[b.title] then carried[#carried + 1] = b
        else missing[#missing + 1] = b end
    end
    return missing, carried, done
end

local function ZoneLevels(map)
    local om = _G.OpenMap
    local lv = type(om) == "table" and type(om.MapLevels) == "table" and om.MapLevels[map]
    if type(lv) == "table" then return lv[1], lv[2] end
end
local function TooHigh(book)
    local low = ZoneLevels(book.map)
    return low ~= nil and low > (UnitLevel("player") or 1)
end
local function EnemyCity(book) return CITY[book.map] ~= nil and CITY[book.map] ~= Faction() end

local function ZoneName(map)
    local info = C_Map.GetMapInfo(map)
    return info and info.name or "?"
end

---------------------------------------------------------------------------
-- Shortest Path
---------------------------------------------------------------------------
local function PathAPI()
    local spf = _G.ShortestPathForever
    local api = type(spf) == "table" and spf.API
    if type(api) == "table" and type(api.Estimate) == "function" and type(api.NavigateRoute) == "function" then return api end
end

-- the route under way, this character's: { books = { quest, ... in order }, ends = how many librarians }. Saved, as Shortest
-- Path picks its journey up again after a reload
local function Saved(new)
    MasterOptionsDB = MasterOptionsDB or {}
    local all = MasterOptionsDB.booksRoute or {}
    MasterOptionsDB.booksRoute = all
    local me = S.CharacterKey() or "?"
    if new ~= nil then all[me] = new or nil end
    return all[me]
end
local function UnderWay()
    local api = PathAPI()
    return api and type(api.CurrentStop) == "function" and api.CurrentStop(OWNER) and Saved() or nil
end
local function OnRoute(book)
    local route = UnderWay()
    for _, quest in ipairs(route and route.books or {}) do if quest == book.quest then return true end end
    return false
end

local function GoTo(spot)
    local api = PathAPI()
    if api and api.NavigateRoute(OWNER, { { map = spot.map, x = spot.x, y = spot.y, title = spot.title, tooltip = spot.how } }) then
        Saved(false) -- (in the route's place)
        return
    end
    local mod = S.OpenMapWorldMap() -- (no Shortest Path, or it said no: OpenMap follows the spot)
    if mod and type(mod.TrackPoint) == "function" then mod.TrackPoint(spot.map, spot.x, spot.y, spot.title) end
end

---------------------------------------------------------------------------
-- The icons on OpenMap's map (its pin sets: Stitch.lua's S.PinSet / S.AddPin)
---------------------------------------------------------------------------
local function Shown() return not (MasterOptionsDB and MasterOptionsDB.booksHidden) end

local handed = 0 -- (as last drawn: every tooltip's count)
local drawn      -- what the icons showed as last drawn (State), nil: draw them whatever it is

local function Enter(pin)
    local spot = pin.data
    local lines = {}
    if spot.npc then
        lines[1] = spot.where
        lines[2] = spot.carried and #spot.carried > 0 and "You carry for them:" or "Takes library books"
        for _, b in ipairs(spot.carried or {}) do lines[#lines + 1] = "  " .. b.title end
    else
        local low, high = ZoneLevels(spot.map)
        lines[1] = ZoneName(spot.map) .. (low and (" (level %d-%d)"):format(low, high) or "")
            .. (" - %.1f, %.1f"):format(spot.x * 100, spot.y * 100)
        lines[#lines + 1] = "|cffffd200How to get it:|r " .. spot.how
        if spot.look then lines[#lines + 1] = "Looks like: " .. spot.look end
        lines[#lines + 1] = HandInTo(spot)
        if EnemyCity(spot) then lines[#lines + 1] = "|cffff5555In an enemy city|r"
        elseif TooHigh(spot) then lines[#lines + 1] = "|cffff5555The zone is above your level|r" end
    end
    lines[#lines + 1] = Progress(handed)
    lines[#lines + 1] = NextReward(handed)
    local hint = PathAPI() and "Click: journey there (Shortest Path)" or "Click: follow it"
    if not spot.npc and OnRoute(spot) then hint = hint .. "\nShift-click: skip it for now (later on the route)" end
    S.MarkerTooltip(pin, spot.title, lines, hint, "Library books")
end
local function Leave() GameTooltip:Hide() end
local Skip -- (below, with the route)
local function Click(pin)
    if IsShiftKeyDown and IsShiftKeyDown() and not pin.data.npc then Check("skipping a library book", pcall(Skip, pin.data))
    else Check("going to a library book", pcall(GoTo, pin.data)) end
end

-- what the icons depend on: which books are missing and carried, and your level
local function State(missing, carried)
    local t = { UnitLevel("player") or 0 }
    for _, b in ipairs(missing) do t[#t + 1] = b.quest end
    t[#t + 1] = "carried"
    for _, b in ipairs(carried) do t[#t + 1] = b.quest end
    return table.concat(t, " ")
end

local function Draw()
    local api, om = _G.OpenMapAPI, _G.OpenMap
    local stitch = type(om) == "table" and om.MapStitch
    if not (type(api) == "table" and type(stitch) == "table" and stitch.IsBuilt and stitch.IsBuilt()) then return end
    local set = stitch.PinSet("mo_books", 1, 3)
    stitch.ClearPinSet(set)
    stitch.SetPinSetOn(set, Shown())
    if not Shown() then return end
    local missing, carried, done = Sort()
    handed, drawn = done, State(missing, carried)
    NextReward(done) -- (its rewards judged by the time you hover one)
    local function Add(spot, icon, size, color)
        local u, v = api.WorldFromMap(spot.map, spot.x, spot.y)
        if not u then return end
        local pin = stitch.AddPin(set, u, v, { texture = icon, coords = CROP, size = size, color = color }, spot)
        pin:SetScript("OnEnter", Enter)
        pin:SetScript("OnLeave", Leave)
        pin.OnClick = Click
    end
    for _, b in ipairs(missing) do
        Add(b, ICON, 16, (TooHigh(b) or EnemyCity(b)) and { 1, 0.45, 0.45 } or nil)
    end
    if #missing + #carried == 0 then return end -- (all handed in: no librarians either)
    for _, npc in ipairs(NPCS[Faction()]) do
        npc.carried = {}
        for _, b in ipairs(carried) do if Librarian(b) == npc then table.insert(npc.carried, b) end end
        Add(npc, NPC_ICON, 18)
    end
end
local function DrawNow() Check("the library books on OpenMap's map", pcall(Draw)) end
local DrawSoon = S.Debounce(function()
    if not (Shown() and WorldMapFrame and WorldMapFrame:IsShown()) then return end -- (closed: drawn as it opens)
    local missing, carried = Sort()
    if State(missing, carried) ~= drawn then DrawNow() end -- (most loot is no book: the icons stay as they are)
end, 0.3)

---------------------------------------------------------------------------
-- On the minimap: HereBeDragons' pins, as Questie's icons are (LibStub's copy - GearMatic brings one - or Questie's own;
-- without either, none). OpenMap_MiniMap has no way in for other addons' pins on its painted map, but keeps these seen
-- over it. Put by where they are in the world, not by zone: one over a border, or from inside a cave, shows too.
---------------------------------------------------------------------------
local MINI = "MasterOptions_LibraryBooks"
local miniPins, miniPool, miniDrawn = {}, {}, nil

local function Dragons()
    local stub = _G.LibStub
    local function Lib(name)
        local ok, lib = false, nil
        if stub then ok, lib = pcall(stub, name, true) end
        return ok and type(lib) == "table" and lib or nil
    end
    local pins, hbd = Lib("HereBeDragons-Pins-2.0"), Lib("HereBeDragons-2.0")
    if not (pins and hbd) then pins, hbd = S.QuestieModule("HBDPins"), S.QuestieModule("HBD") end
    if pins and hbd and type(pins.AddMinimapIconWorld) == "function" and type(pins.RemoveMinimapIcon) == "function"
        and type(hbd.GetWorldCoordinatesFromZone) == "function" then return pins, hbd end
end

local function MiniPin()
    local pin = table.remove(miniPool)
    if not pin then
        pin = CreateFrame("Button", nil, Minimap)
        pin.icon = pin:CreateTexture(nil, "ARTWORK")
        pin.icon:SetAllPoints()
        pin:SetScript("OnEnter", Enter)
        pin:SetScript("OnLeave", Leave)
        pin:SetScript("OnClick", Click)
    end
    return pin
end

local function MiniShown() return Shown() and not (MasterOptionsDB and MasterOptionsDB.booksMiniHidden) end

local function DrawMini()
    local pins, hbd = Dragons()
    if not (pins and Minimap) then return end
    local missing, carried, done = Sort()
    local state = MiniShown() and State(missing, carried) or "off"
    if state == miniDrawn then return end
    miniDrawn, handed = state, done
    for i = #miniPins, 1, -1 do -- (one by one: OpenMap_MiniMap follows each taken off)
        local pin = table.remove(miniPins, i)
        pins:RemoveMinimapIcon(MINI, pin)
        miniPool[#miniPool + 1] = pin
    end
    if state == "off" then return end
    local function Add(spot, icon, size, color)
        local x, y, instance = hbd:GetWorldCoordinatesFromZone(spot.x, spot.y, spot.map)
        if not (x and y and instance) then return end
        local pin = MiniPin()
        pin.data = spot
        pin:SetSize(size, size)
        pin.icon:SetTexture(icon)
        pin.icon:SetTexCoord(CROP[1], CROP[2], CROP[3], CROP[4])
        if color then pin.icon:SetVertexColor(color[1], color[2], color[3]) else pin.icon:SetVertexColor(1, 1, 1) end
        miniPins[#miniPins + 1] = pin
        pin:Hide() -- (the library shows it once it's in range)
        pins:AddMinimapIconWorld(MINI, pin, instance, x, y)
        pin:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 5)
    end
    for _, b in ipairs(missing) do Add(b, ICON, 14, (TooHigh(b) or EnemyCity(b)) and { 1, 0.45, 0.45 } or nil) end
    for _, npc in ipairs(NPCS[Faction()]) do -- (a librarian only when you carry a book for them)
        npc.carried = {}
        for _, b in ipairs(carried) do if Librarian(b) == npc then table.insert(npc.carried, b) end end
        if #npc.carried > 0 then Add(npc, NPC_ICON, 16) end
    end
end
local function DrawMiniNow() Check("the library books on the minimap", pcall(DrawMini)) end
local DrawMiniSoon = S.Debounce(DrawMiniNow, 1)

---------------------------------------------------------------------------
-- The route. An open trip: from you, through every book, to the librarian.
-- Times: Shortest Path's Estimate, one a frame (its advice: an uncached one can take a millisecond or more). Going to
-- the nearest next asks, at each book, for the time to every book left: each pair once. Taken as the same both ways,
-- that is every time there is, so the order is then improved (stretches turned round, up to three books moved
-- elsewhere) without asking for more.
---------------------------------------------------------------------------
local FAR = 1e7 -- seconds: no way there

-- order: stops' numbers; cost(a, b), 0 being you and `last` (or nil) where it ends. Improved in place. pause(), if
-- given, after each bit of work: all of it in one frame is a stutter (40 books: 20 ms and more)
local function Improve(order, cost, last, pause)
    local n = #order
    local function At(t, i)
        if i == 0 then return 0 end
        return t[i] or last
    end
    local function Leg(a, b) return b and cost(a, b) or 0 end -- (no fixed end: the last leg costs nothing)
    local function Turn()
        for i = 1, n - 1 do
            for j = i + 1, n do
                local a, b, c, d = At(order, i - 1), order[i], order[j], At(order, j + 1)
                if Leg(a, c) + Leg(b, d) < Leg(a, b) + Leg(c, d) - 0.5 then
                    for k = 0, (j - i - 1) / 2 do
                        order[i + k], order[j - k] = order[j - k], order[i + k]
                    end
                    return true
                end
            end
        end
    end
    local function Move()
        for len = 1, math.min(3, n - 1) do
            for i = 1, n - len + 1 do
                local first, final = order[i], order[i + len - 1]
                local before, after = At(order, i - 1), At(order, i + len)
                local saved = Leg(before, first) + Leg(final, after) - Leg(before, after)
                local rest = {}
                for k = 1, n do if k < i or k >= i + len then rest[#rest + 1] = order[k] end end
                if pause and i % 10 == 0 then pause() end
                for k = 0, #rest do
                    local a, b = At(rest, k), At(rest, k + 1)
                    if Leg(a, first) + Leg(final, b) - Leg(a, b) < saved - 0.5 then
                        local moved = {}
                        for m = i, i + len - 1 do moved[#moved + 1] = order[m] end
                        for m = len, 1, -1 do table.insert(rest, k + 1, moved[m]) end
                        for m = 1, n do order[m] = rest[m] end
                        return true
                    end
                end
            end
        end
    end
    for _ = 1, 500 do -- (each pass shortens the trip: it ends by itself long before)
        if not (Turn() or Move()) then break end
        if pause then pause() end
    end
end

local job -- the route being worked out: a coroutine, or nil

local function Duration(seconds)
    local m = math.floor(seconds / 60 + 0.5)
    if m < 60 then return ("%d min"):format(m) end
    return ("%d h %02d min"):format(math.floor(m / 60), m % 60)
end

-- in the job: the time from one spot to another (nil from: you), FAR when there's no way; waits for a fight to end
local function Time(api, from, to)
    local tries = 0
    while true do
        local seconds, why
        if from then seconds, why = api.Estimate(from.map, from.x, from.y, to.map, to.x, to.y)
        else seconds, why = api.Estimate("player", nil, nil, to.map, to.x, to.y) end
        if seconds then coroutine.yield(0) return seconds end
        if why ~= "combat" and why ~= "loading" then
            coroutine.yield(0)
            return FAR, why
        end
        if why == "loading" then tries = tries + 1 end
        if tries > 30 then return FAR, why end
        coroutine.yield(1)
    end
end

-- the journey's stops: books in order, then the librarians
local function Stops(books, ends)
    local route = {}
    for _, b in ipairs(books) do
        route[#route + 1] = { map = b.map, x = b.x, y = b.y, title = b.title, tooltip = b.how }
    end
    for _, npc in ipairs(ends) do
        route[#route + 1] = { map = npc.map, x = npc.x, y = npc.y, title = npc.title .. " (hand in)", npc = npc.npc }
    end
    return route
end
local function Start(api, books, ends)
    if not api.NavigateRoute(OWNER, Stops(books, ends)) then return false end
    local quests = {}
    for i, b in ipairs(books) do quests[i] = b.quest end
    Saved({ books = quests, ends = #ends })
    return true
end
-- the librarians who take these books
local function Takers(books, carried)
    local wanted, ends = {}, {}
    for _, b in ipairs(books) do wanted[Librarian(b)] = true end
    for _, b in ipairs(carried) do wanted[Librarian(b)] = true end
    for _, npc in ipairs(NPCS[Faction()]) do if wanted[npc] then ends[#ends + 1] = npc end end
    return ends
end

local function Plan(api, stops, carried, note)
    local times = {}
    local function Cost(a, b) return times[a] and times[a][b] or times[b] and times[b][a] or FAR end
    local function Ask(a, b, to)
        times[a] = times[a] or {}
        local why
        times[a][b], why = Time(api, stops[a], to)
        return times[a][b], why
    end
    -- the nearest next
    local order, left, at = {}, {}, 0
    for i = 1, #stops do left[i] = i end
    while #left > 0 do
        local best, bestTime, reason = nil, FAR, nil
        for k, i in ipairs(left) do
            local t, why = Ask(at, i, stops[i])
            reason = reason or why
            if t < bestTime then best, bestTime = k, t end
        end
        if not best then
            if #order == 0 and reason ~= "unreachable" then
                Say("no library book route from here (Shortest Path: " .. tostring(reason) .. "). Try again outside, on foot.")
                return
            end
            break -- (no way to the ones left)
        end
        at = table.remove(left, best)
        order[#order + 1] = at
    end
    -- the librarians who take what you'll have by then (a book there's no way to doesn't count)
    local found = {}
    for k, i in ipairs(order) do found[k] = stops[i] end
    local ends = Takers(found, carried)
    local last = ends[1] and "end" or nil
    if last then
        local reach = false
        for _, i in ipairs(order) do reach = Ask(i, last, ends[1]) < FAR or reach end
        if #order == 0 then reach = Ask(0, last, ends[1]) < FAR end
        if not reach then last, ends = nil, {} end
    end
    Improve(order, Cost, last, function() coroutine.yield(0) end)

    local books, total, from = {}, 0, 0
    for k, i in ipairs(order) do
        books[k] = stops[i]
        total, from = total + Cost(from, i), i
    end
    if last then total = total + Cost(from, last) end
    if #books + #ends == 0 then Say("Shortest Path finds no way to any of the library books left.") return end
    while InCombatLockdown() do coroutine.yield(1) end
    if not Start(api, books, ends) then
        Say("Shortest Path didn't take the library book route (are its journeys turned off?).")
        return
    end
    if #left > 0 then note[#note + 1] = ("%d with no way there"):format(#left) end
    Say(("library book route: %d book%s%s%s.%s"):format(#order, #order == 1 and "" or "s",
        total < FAR and (", about " .. Duration(total) .. " of travel") or "",
        ends[1] and (", ending at " .. ends[1].title) or "",
        #note > 0 and (" Left out: " .. table.concat(note, ", ") .. (note.all and "" or " (/mo books route all takes them too)") .. ".") or ""))
end

local function Step(co)
    if job ~= co then return end -- (stopped, or a newer one)
    local ok, wait = coroutine.resume(co)
    if not ok then
        job = nil
        Check("working out the library book route", false, wait)
    elseif coroutine.status(co) == "dead" then job = nil
    else C_Timer.After(wait or 0, function() Step(co) end) end
end

local function Route(all)
    local api = PathAPI()
    if not api then Say("the library book route needs Shortest Path Forever.") return end
    local missing, carried, done = Sort()
    if done == #BOOKS then Say("every library book is handed in.") return end
    local stops, note, high, city = {}, { all = all }, 0, 0
    for _, b in ipairs(missing) do
        if not all and EnemyCity(b) then city = city + 1
        elseif not all and TooHigh(b) then high = high + 1
        else stops[#stops + 1] = b end
    end
    if high > 0 then note[#note + 1] = ("%d above your level"):format(high) end
    if city > 0 then note[#note + 1] = ("%d in an enemy city"):format(city) end
    if #stops + #carried == 0 then
        Say("no library book left at your level: " .. table.concat(note, ", ") .. " (/mo books route all takes them too).")
        return
    end
    Say(("working out the shortest way through %d library book%s ..."):format(#stops, #stops == 1 and "" or "s"))
    local co = coroutine.create(function() Plan(api, stops, carried, note) end)
    job = co
    Step(co)
end

-- Skipping a book: later on the route, but not behind the higher-level ones. At least LATER books further on where there's room,
-- at the spot that costs the least extra travel, and before the first book whose zone starts more than HIGHER levels
-- above its own (when that one is next anyway: right after it). The rest of the order stays.
local LATER, HIGHER = 2, 5

-- how many of the books after it (in order) it may go behind: from, to
local function SkipRange(book, rest)
    local low, to = ZoneLevels(book.map), #rest
    for i = 2, #rest do
        local level = ZoneLevels(rest[i].map)
        if low and level and level > low + HIGHER then to = i - 1 break end
    end
    return math.min(LATER, to), to
end

-- the route's books you still miss, in order
local function Ahead()
    local route, missing, out = UnderWay(), {}, {}
    for _, b in ipairs((Sort())) do missing[b.quest] = b end
    for _, quest in ipairs(route and route.books or {}) do out[#out + 1] = missing[quest] end
    return out, route
end

local function PutLater(api, book, rest, last)
    local best, least = nil, nil
    local from, to = SkipRange(book, rest)
    for i = from, to do
        local a, b = rest[i], rest[i + 1] or last
        local extra = Time(api, a, book)
        if b then extra = extra + Time(api, book, b) - Time(api, a, b) end
        if not least or extra < least then best, least = i, extra end
    end
    while InCombatLockdown() do coroutine.yield(1) end
    local ahead, route = Ahead() -- (as it is by now: a fight may have been waited out)
    local after, books, had = rest[best], {}, false
    for _, b in ipairs(ahead) do
        if b == book then had = true else books[#books + 1] = b end
    end
    if not (route and had) then return end
    local at = #books + 1
    for i, b in ipairs(books) do if b == after then at = i + 1 end end
    table.insert(books, at, book)
    local _, carried = Sort()
    if not Start(api, books, route.ends > 0 and Takers(books, carried) or {}) then
        Say("Shortest Path didn't take the changed library book route.")
        return
    end
    Say(("%s skipped for now: it comes after %s. Next: %s."):format(book.title, after.title, books[1].title))
end

-- book: nil for the next one (one you've reached but not picked up is still next)
Skip = function(book)
    local api = PathAPI()
    local ahead, route = Ahead()
    if job then Say("the library book route is still being worked out.") return end
    if not (api and route) then Say("no library book route under way (/mo books route starts one).") return end
    book = book or ahead[1]
    if not book then Say("no book left to skip on the route.") return end
    local rest, on = {}, false
    for _, b in ipairs(ahead) do
        if on then rest[#rest + 1] = b end
        if b == book then on = true end
    end
    if not on then Say(book.title .. " isn't on the route.") return end
    if #rest == 0 then Say(book.title .. " is the last book on the route already.") return end
    local co = coroutine.create(function() PutLater(api, book, rest, route.ends > 0 and Librarian(book) or nil) end)
    job = co
    Step(co)
end

local function Stop()
    local was = job ~= nil
    job = nil
    Saved(false)
    local api = PathAPI()
    if api and type(api.Cancel) == "function" and api.Cancel(OWNER) then was = true end
    Say(was and "library book route stopped." or "no library book route under way.")
end

---------------------------------------------------------------------------
-- The books you carry: their slots in Baganator's bags (Bags > Library book mark in bags), their tooltips
---------------------------------------------------------------------------
local bags = _G.Baganator and _G.Baganator.API
if type(bags) == "table" and bags.RegisterCornerWidget then
    Check("adding the library book mark to Baganator", pcall(bags.RegisterCornerWidget,
        "Library book to hand in (Master Options)", "masteroptions_library_book",
        function(icon, details)
            local id = type(details) == "table" and details.itemID
            local book = id and BookOf(id, details.itemLink)
            if id and bookOf[id] == nil then return nil end -- (its name isn't in yet: Baganator asks again)
            if not book or HandedIn(book) then return false end
            S.RaiseCornerIcon(icon) -- (above the item's cooldown sweep)
            return true
        end,
        function(button)
            local icon = S.CornerIcon(button, 16)
            icon.tex:SetTexture("Interface\\GossipFrame\\ActiveQuestIcon")
            return icon
        end, { corner = "bottom_right", priority = 3 }))
end

local function AddToTooltip(tooltip, id)
    local book = BookOf(id)
    if not book then return end
    local done = 0
    for _, b in ipairs(BOOKS) do if HandedIn(b) then done = done + 1 end end
    tooltip:AddLine("Library book", 1, 0.82, 0)
    if HandedIn(book) then tooltip:AddLine("You've handed this one in already", 0.7, 0.7, 0.7, true)
    else tooltip:AddLine(HandInTo(book), 1, 1, 1, true) end
    tooltip:AddLine(Progress(done), 0.7, 0.7, 0.7, true)
    tooltip:AddLine(NextReward(done), 0.7, 0.7, 0.7, true)
    tooltip:Show()
end
S.OnItemTooltip(function(tooltip, id) Check("a library book's tooltip", pcall(AddToTooltip, tooltip, id)) end)

---------------------------------------------------------------------------
-- The switch, the command, and when to draw
---------------------------------------------------------------------------
local function SetShown(on)
    MasterOptionsDB = MasterOptionsDB or {}
    MasterOptionsDB.booksHidden = (not on) or nil
    DrawNow()
    DrawMiniNow()
end
local function SetMiniShown(on)
    MasterOptionsDB = MasterOptionsDB or {}
    MasterOptionsDB.booksMiniHidden = (not on) or nil
    if on and not Shown() then SetShown(true) else DrawMiniNow() end -- (off with the map's: both on)
end

local function Command(rest)
    local word, more = (rest or ""):lower():match("^%s*(%S*)%s*(%S*)")
    if word == "route" then Check("the library book route", pcall(Route, more == "all"))
    elseif word == "skip" then Check("skipping a library book", pcall(Skip))
    elseif word == "stop" then Check("stopping the library book route", pcall(Stop))
    elseif word == "minimap" or word == "show" or word == "hide" then
        if word == "minimap" then
            SetMiniShown(not MiniShown())
            Say("library books on the minimap: " .. (MiniShown() and "on" or "off") .. (Dragons() and "." or " (they need GearMatic or Questie, for its pin library)."))
        else
            SetShown(word == "show")
        end
        local api = _G.OpenMapAPI
        if type(api) == "table" and api.RefreshMenuToggles then api.RefreshMenuToggles() end
    else
        local missing, carried, done = Sort()
        Say(("library books: %d of %d handed in, %d in your bags, %d to find. %s."):format(done, #BOOKS, #carried, #missing, NextReward(done)))
        print("  /mo books route - the shortest way through the ones at your level (route all: every one), /mo books skip (the next one later), stop, show, hide, minimap")
        print("  Where the books are and how to get them: thanks to the guides of Wowhead, Method, Warcraft Tavern, ForeverChanges, ForeverSpec, WarcraftMaps and SPACE4GAMES.")
    end
end
S.Command("books", Command, "books [route | route all | skip | stop | show | hide | minimap] - library books: what's left, and the shortest way through them")

-- where the librarians stand, by QuestieDB (they moved, or our spot is off): ours when it doesn't know
local function Librarians()
    local db, zones = S.QuestieModule("QuestieDB"), S.QuestieModule("ZoneDB")
    if not (db and zones and type(db.QueryNPCSingle) == "function" and type(zones.GetUiMapIdByAreaId) == "function") then return end
    for _, npc in ipairs(NPCS[Faction()]) do
        local ok, spawns = pcall(db.QueryNPCSingle, npc.npc, "spawns")
        for area, spots in pairs(ok and type(spawns) == "table" and spawns or {}) do
            local p = type(spots) == "table" and spots[1]
            if type(p) == "table" and zones:GetUiMapIdByAreaId(area) == npc.map and (p[1] or -1) > 0 and (p[2] or -1) > 0 then
                npc.x, npc.y = p[1] / 100, p[2] / 100
            end
        end
    end
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("QUEST_TURNED_IN")
f:RegisterEvent("BAG_UPDATE_DELAYED")
f:RegisterEvent("PLAYER_LEVEL_UP")
local carriedWas -- the books in your bags as last looked at: most loot is no book, and nothing is drawn for it
local LookInBags = S.Debounce(function()
    local names, t = Carried(), {}
    for _, b in ipairs(BOOKS) do if names[b.title] then t[#t + 1] = b.quest end end
    local now = table.concat(t, " ")
    if now == carriedWas then return end
    carriedWas = now
    DrawSoon()
    DrawMiniSoon()
end, 0.5)
f:SetScript("OnEvent", function(_, event)
    if event == "BAG_UPDATE_DELAYED" then LookInBags() return end
    if event ~= "PLAYER_LOGIN" then DrawSoon() DrawMiniSoon() return end
    C_Timer.After(4, function() -- (the quests done, your bags and Questie's database are in by then)
        Check("where the librarians stand", pcall(Librarians))
        miniDrawn = nil
        DrawMiniNow()
    end)
    local api = _G.OpenMapAPI
    if type(api) == "table" and type(api.RegisterMenuToggle) == "function" then
        Check("the Library books switch in OpenMap's menu", pcall(api.RegisterMenuToggle, "MasterOptions", {
            id = "books", label = "Library books", icon = ICON, tab = "show", section = "Master Options",
            get = Shown, set = SetShown,
            onRightClick = function() Check("the library book route", pcall(Route, false)) end,
            rightClickTip = "the shortest way through the ones you're missing" }))
        Check("the minimap's Library books switch in OpenMap's menu", pcall(api.RegisterMenuToggle, "MasterOptions", {
            id = "booksMini", label = "Library books on the minimap", icon = ICON, tab = "show", section = "Master Options",
            get = MiniShown, set = SetMiniShown }))
        if type(api.RegisterCallback) == "function" then
            api.RegisterCallback("MasterOptions_LibraryBooks", "OpenMap_StitchedChanged", function() drawn = nil; DrawSoon() end)
        end
    end
    if WorldMapFrame and WorldMapFrame.HookScript then
        local asked = false
        WorldMapFrame:HookScript("OnShow", function()
            C_Timer.After(0, function() -- (OpenMap builds its map as it first opens: after it)
                if not asked then -- (Questie's database is in by now)
                    asked = true
                    Check("where the librarians stand", pcall(Librarians))
                end
                DrawNow()
            end)
        end)
    end
end)

MasterOptions_LibraryBooks = { NextReward = NextReward, BOOKS = BOOKS, NPCS = NPCS, Improve = Improve, Route = Route, Stop = Stop, Draw = DrawNow }
end)
