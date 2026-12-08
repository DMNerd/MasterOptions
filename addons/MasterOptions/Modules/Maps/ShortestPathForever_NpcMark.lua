-- Master Options module: runs when ShortestPathForever is loaded; Questie's database, if there, finds more NPCs.
MasterOptions_Module("ShortestPathForever_NpcMark", { "ShortestPathForever" }, function(ADDON)

-- ShortestPathForever marks the NPC a journey goes to with two arrows at its nameplate (its "npcArrows" setting). Two
-- things kept them from showing:
--   * friendly NPCs have no nameplate unless the game's nameplateShowFriendlyNpcs is on. Here it's lent: turned on when
--     you're near the NPC, off again when the journey ends or goes on, when you walk away, and at logout (after a crash:
--     at the next login). On already: never touched. Turned off by you meanwhile: not turned on again for that NPC.
--     BetterBlizzPlates saves every change of it as your choice, except while its own CVarTrackingDisabled is set: ours
--     are made with that.
--   * only a stop that names its NPC gets them: its own Nearby services. A Questie waypoint has just the name and the spot.
--     Questie's database knows who that is: the NPC's ID is added to the stop as the journey starts.
-- The arrows are ShortestPathForever's. Nothing here in a dungeon, or in a fight (the game doesn't allow the change).

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON)
local CVAR = "nameplateShowFriendlyNpcs"
local NEAR, AWAY = 60, 90 -- yards: lent, given back (nameplates show nearer than that)
local SPOT = 60 -- yards between a journey's goal and where the NPC of its name stands
local SLICE = 150 -- NPCs read a frame

local api = S.PathAPI()
if not (api and type(api.Journey) == "function" and type(api.Subscribe) == "function") then return end

---------------------------------------------------------------------------
-- Who stands there
---------------------------------------------------------------------------
-- a place on a map in the game's world: continent, yards
local function World(map, x, y)
    if type(map) ~= "number" or type(x) ~= "number" or type(y) ~= "number" then return nil end
    local continent, pos = C_Map.GetWorldPosFromMapPos(map, CreateVector2D(x, y))
    if continent and pos then return { continent, pos.x, pos.y } end
end
local function Yards(a, b)
    if not (a and b) or a[1] ~= b[1] then return math.huge end
    return math.sqrt((a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
end

-- [name] = the ID of your faction's (or everyone's) friendly NPC of that name, a list where several share it (a list for
-- each of thousands would be memory for nothing); read a bit a frame after login
local names
local function ReadNames(done)
    local db = S.QuestieModule("QuestieDB")
    local all = db and db.NPCPointers
    if type(all) ~= "table" or type(db.QueryNPCSingle) ~= "function" then return end
    local mine = UnitFactionGroup("player") == "Horde" and "H" or "A"
    local found, id = {}, nil
    local function Step()
        for _ = 1, SLICE do
            id = next(all, id)
            if not id then
                names = found
                done()
                return
            end
            local friendly = db.QueryNPCSingle(id, "friendlyToFaction")
            local name = (friendly == "AH" or friendly == mine) and db.QueryNPCSingle(id, "name")
            if name then
                local had = found[name]
                if not had then found[name] = id
                elseif type(had) == "table" then had[#had + 1] = id
                else found[name] = { had, id } end
            end
        end
        C_Timer.After(0, function() Check("reading the NPCs' names", pcall(Step)) end)
    end
    Step()
end

-- the friendly NPC of that name who stands at the spot: the ID
local function NpcAt(title, at)
    if not (names and at and type(title) == "string") then return nil end
    local ids = names[title] or names[(title:gsub(" %([^()]*%)$", ""))] -- ("Garion Wendell (hand in)")
    local db, zones = S.QuestieModule("QuestieDB"), S.QuestieModule("ZoneDB")
    if not (ids and db and zones) then return nil end
    local best, least = nil, SPOT
    for _, id in ipairs(type(ids) == "table" and ids or { ids }) do
        for area, spots in pairs(db.QueryNPCSingle(id, "spawns") or {}) do
            local map = zones:GetUiMapIdByAreaId(area)
            for _, p in ipairs(map and spots or {}) do
                local d = Yards(World(map, p[1] / 100, p[2] / 100), at)
                if d < least then best, least = id, d end
            end
        end
    end
    return best
end

local noted = {} -- the stops of the last route that name an NPC: where they are
local function WithNpcs(stops)
    local out, spots, added = {}, {}, false
    for i, stop in ipairs(stops) do
        out[i] = stop
        local at = World(stop.map, stop.x, stop.y)
        local npc = stop.npc or NpcAt(stop.title, at)
        if npc and at then spots[#spots + 1] = at end
        if npc and not stop.npc then
            out[i] = {}
            for k, v in pairs(stop) do out[i][k] = v end
            out[i].npc, added = npc, true
        end
    end
    return added and out or stops, spots
end

-- every journey with stops starts here (Questie's waypoints too, through ShortestPathForever's stand-in for TomTom)
local navigateRoute, navigate = api.NavigateRoute, api.Navigate
function api.NavigateRoute(owner, stops, ...)
    local ok, with, spots = pcall(WithNpcs, stops) -- (not ok: a caller's mistake, ShortestPathForever's to answer)
    if not ok then return navigateRoute(owner, stops, ...) end
    local before = noted
    noted = spots -- (the journey's first news may come during the call)
    local started, why = navigateRoute(owner, with, ...)
    if not started then noted = before end
    return started, why
end
if type(navigate) == "function" then
    function api.Navigate(owner, map, x, y, title, kind, ...)
        local ok, npc = pcall(function() return NpcAt(title, World(map, x, y)) end)
        if ok and npc then return api.NavigateRoute(owner, { { map = map, x = x, y = y, title = title, kind = kind, npc = npc } }) end
        noted = {}
        return navigate(owner, map, x, y, title, kind, ...)
    end
end

---------------------------------------------------------------------------
-- The nameplates lent
---------------------------------------------------------------------------
local target -- where the journey's NPC stands; nil: it goes to none
local key, judged -- the goal last looked at; with the names read
local refused -- turned off by you while lent: not again for this goal

-- MasterOptionsDB.npcPlatesLent[character] = true while lent: the setting can be each character's own
local function Lent() return ((MasterOptionsDB or {}).npcPlatesLent or {})[UnitGUID("player") or ""] == true end
local function SetLent(on)
    MasterOptionsDB = MasterOptionsDB or {}
    local all = MasterOptionsDB.npcPlatesLent or {}
    all[UnitGUID("player") or ""] = on or nil
    MasterOptionsDB.npcPlatesLent = next(all) and all or nil
end
local function Set(value)
    local bbp = _G.BBP
    local was = type(bbp) == "table" and bbp.CVarTrackingDisabled
    if type(bbp) == "table" then bbp.CVarTrackingDisabled = true end
    local ok, err = pcall(C_CVar.SetCVar, CVAR, value)
    if type(bbp) == "table" then bbp.CVarTrackingDisabled = was or nil end
    if not ok then error(err, 0) end
end
local function Lend()
    if refused or InCombatLockdown() then return end
    local now = C_CVar.GetCVar(CVAR)
    if Lent() then
        if now == "0" then
            refused = true
            SetLent(nil)
        end
        return
    end
    if now ~= "0" then return end -- (on already, or this game has no such setting)
    SetLent(true)
    Set("1")
end
local function GiveBack(leaving)
    if not Lent() or (InCombatLockdown() and not leaving) then return end -- (PLAYER_REGEN_ENABLED looks again)
    if C_CVar.GetCVar(CVAR) == "1" then Set("0") end
    if C_CVar.GetCVar(CVAR) ~= "1" then SetLent(nil) end -- (refused at logout: the next login's)
end

-- where the NPC of the stop under way stands, or nil
local function Goal()
    local journey, why = api.Journey()
    if journey == nil and why ~= "none" then return end -- (loading: as it was)
    if not journey then noted = {} end
    local goal = journey and journey.owner and journey.goal
    local k = goal and ("%s|%s|%s|%s"):format(tostring(goal.map), tostring(goal.x), tostring(goal.y), tostring(goal.title))
    if k == key and (target or judged == (names ~= nil)) then return end
    if k ~= key then refused = nil end
    key, judged, target = k, names ~= nil, nil
    local at = goal and World(goal.map, goal.x, goal.y)
    if not at then return end
    for _, spot in ipairs(noted) do if Yards(spot, at) < 10 then target = at end end
    if not target and NpcAt(goal.title, at) then target = at end
end

local Tick
local function Look()
    Goal()
    local db = _G.ShortestPathForeverDB
    if not target or (type(db) == "table" and db.npcArrows == false) or IsInInstance() then
        GiveBack()
        if target then Tick() end
        return
    end
    local x, y, _, continent = UnitPosition("player")
    local away = x and Yards({ continent, x, y }, target) or math.huge
    if away <= NEAR then Lend() elseif away > AWAY then GiveBack() end
    Tick()
end
local function SafeLook() Check("the mark on the journey's NPC", pcall(Look)) end
Tick = S.Debounce(SafeLook, 1) -- (once a second, only while a journey goes to an NPC)

api.Subscribe(SafeLook)
local f = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_LOGOUT" }) do f:RegisterEvent(e) end
f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGOUT" then
        pcall(GiveBack, true)
    elseif event == "PLAYER_LOGIN" then
        Check("the nameplates put back", pcall(GiveBack)) -- (the game closed while they were lent)
        C_Timer.After(10, function() Check("reading the NPCs' names", pcall(ReadNames, SafeLook)) end) -- (Questie's database is in)
    elseif event == "PLAYER_ENTERING_WORLD" then
        C_Timer.After(2, function() -- (BetterBlizzPlates sets its own choice again on a loading screen: that isn't you)
            if Lent() and C_CVar.GetCVar(CVAR) == "0" then SetLent(nil) end
            refused = nil
            SafeLook()
        end)
    else
        SafeLook()
    end
end)
end)
