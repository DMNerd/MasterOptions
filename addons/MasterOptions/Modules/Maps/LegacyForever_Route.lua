-- Master Options module: runs when Legacy Forever and Shortest Path Forever are loaded.
MasterOptions_Module("LegacyForever_Route", { "LegacyForever", "ShortestPathForever" }, function(ADDON)

-- The shortest way through the Legacy objectives you haven't done in the zone you're in: /mo legacy (or Legacy route
-- through this zone in OpenMap's menu). Legacy Forever knows them and where each is (LegacyForever.API.Targets), and a
-- click on one of its pins goes to that one; but it plans no way through them all.
--   * the order by Shortest Path's travel times (S.Tour, as /mo explore), one journey of numbered stops
--   * one done (Legacy Forever's Subscribe: "targets") comes off the journey; Legacy Forever hands out five of a zone's
--     objectives at a time, so as those are done the next ones join it (the journey planned again)
--   * objectives with no place (a level, a skill, a rank) can't be gone to: only counted

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON)

local OWNER = "Master Options: Legacy" -- (Shortest Path's name for whose journey it is)
local ICON = "Interface\\Icons\\Achievement_General"

local function Say(text) print("|cffffd200Master Options:|r " .. text) end

local function API()
    local lf = _G.LegacyForever
    local api = type(lf) == "table" and lf.API
    if type(api) == "table" and type(api.Targets) == "function" and type(api.ZoneSummary) == "function" then return api end
end

-- the zone you're in as Legacy Forever has it: map, name; or nil, why
local function Zone()
    local api = API()
    if not api then return nil, "this Legacy Forever has no list of objectives for other addons." end
    local ok, sum, why = pcall(api.ZoneSummary)
    if not ok or type(sum) ~= "table" or type(sum.map) ~= "number" then
        return nil, why == "loading" and "Legacy Forever is still loading: try again in a moment."
            or "Legacy Forever has nothing for this zone."
    end
    return sum.map, sum.name ~= "" and sum.name or "this zone"
end

-- the zone's unfinished objectives: those with a place (as stops), and how many without one; nil while loading
local function Objectives(map)
    local api = API()
    local ok, targets = pcall(api.Targets, map, 5)
    if not ok or type(targets) ~= "table" then return nil end
    local placed, placeless = {}, 0
    for _, t in ipairs(targets) do
        local p = type(t.place) == "table" and t.place
        if p and type(p.x) == "number" and type(p.y) == "number" then
            placed[#placed + 1] = { key = t.key, map = p.map or map, x = p.x, y = p.y, title = t.text or t.achievementName or "?",
                                    tooltip = t.achievementName }
        else
            placeless = placeless + 1
        end
    end
    return placed, placeless
end

---------------------------------------------------------------------------
-- The journey
---------------------------------------------------------------------------
local tour = S.Tour(OWNER, function(err) Check("working out the way through the Legacy objectives", false, err) end)
local job = tour.job
local route -- under way: { map, name }

local function MenuAgain()
    local om = _G.OpenMapAPI
    if type(om) == "table" and type(om.RefreshMenuToggles) == "function" then pcall(om.RefreshMenuToggles) end
end

local function Placeless(n)
    return n > 0 and (" %d more need%s no place (a level, a skill, a rank)."):format(n, n == 1 and "s" or "") or ""
end

local function Plan(api, places, placeless, again)
    local stops, total, none = tour.Plan(api, places, function(reason)
        Say(reason == "unreachable" and "Shortest Path finds no way to the Legacy objectives here."
            or ("no way to the Legacy objectives from here (Shortest Path: " .. tostring(reason) .. "). Try again outside, on foot."))
        route = nil
        MenuAgain()
    end, function()
        Say("Shortest Path didn't take the way through the Legacy objectives (are its journeys turned off?).")
        route = nil
        MenuAgain()
    end)
    if not stops then return end
    local missed = {}
    for i, p in ipairs(none) do missed[i] = p.title end
    Say(("%sLegacy in %s: %d objective%s on the way%s. First: %s.%s%s"):format(again and "more " or "", route.name, #stops,
        #stops == 1 and "" or "s", total < S.PATH_FAR and (", about " .. S.Duration(total) .. " of travel") or "", stops[1].title,
        #missed > 0 and (" No way found to: " .. table.concat(missed, ", ") .. ".") or "", again and "" or Placeless(placeless)))
    MenuAgain()
end

local function Start()
    local api = S.PathAPI()
    if not api then Say("the way through Legacy objectives needs Shortest Path Forever.") return end
    local map, name = Zone()
    if not map then Say(name) return end
    local places, placeless = Objectives(map)
    if not places then Say("Legacy Forever is still loading: try again in a moment.") return end
    if #places == 0 then
        Say(("no Legacy objectives with a place left in %s.%s"):format(name, Placeless(placeless)))
        return
    end
    route = { map = map, name = name }
    Say(("working out the shortest way through %d Legacy objective%s in %s ..."):format(#places, #places == 1 and "" or "s", name))
    job.Start(function() Plan(api, places, placeless) end)
end

local function Stop()
    local was = tour.Cancel()
    route = nil
    Say(was and "Legacy route stopped." or "no Legacy route under way.")
    MenuAgain()
end

-- Legacy Forever says its objectives changed: the ones done off the journey; new ones (the next five) join it
local function Follow()
    if not (route and tour.stops) or job.Busy() then return end
    local places, placeless = Objectives(route.map)
    if not places then return end
    local open, known, fresh = {}, {}, false
    for _, stop in ipairs(tour.stops) do known[stop.key] = true end
    for _, p in ipairs(places) do
        open[p.key] = true
        if not known[p.key] then fresh = true end
    end
    local api = S.PathAPI()
    if fresh and api and tour.Current() then
        job.Start(function() Plan(api, places, placeless, true) end)
        return
    end
    local how = tour.Follow(open)
    if how == "gone" then route = nil MenuAgain() return end -- (yours, or another journey)
    if how ~= "ended" then return end
    if #places > 0 and api then -- (passed by: the next lot, or what was left behind)
        job.Start(function() Plan(api, places, placeless, true) end)
        return
    end
    Say(("Legacy in %s: every objective with a place done.%s"):format(route.name, Placeless(placeless)))
    route = nil
    MenuAgain()
end
local FollowSoon = S.Debounce(function() Check("following the Legacy objectives", pcall(Follow)) end, 1)

---------------------------------------------------------------------------
-- The command, OpenMap's menu, and when to look
---------------------------------------------------------------------------
S.Command("legacy", function(rest)
    local word = (rest or ""):lower():match("^%s*(%S*)")
    if word == "stop" then Check("stopping the Legacy route", pcall(Stop))
    else Check("the way through the Legacy objectives", pcall(Start)) end
end, "legacy [stop] - the shortest way through the Legacy objectives you haven't done in this zone")
S.MenuItem("legacy", { text = "Legacy route through this zone", order = 20,
    on = function() return job.Busy() or tour.Current() ~= nil end,
    run = function() Check("the way through the Legacy objectives", pcall(Start)) end,
    stop = function() Check("stopping the Legacy route", pcall(Stop)) end })

local f = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_REGEN_ENABLED" }) do pcall(f.RegisterEvent, f, e) end
f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" then
        if route and tour.waiting then FollowSoon() end
        return
    end
    local api = API()
    if api and type(api.Subscribe) == "function" then
        Check("following Legacy Forever's objectives", pcall(api.Subscribe, function(changes)
            if route and type(changes) == "table" and (changes.targets or changes.progress) then FollowSoon() end
        end))
    end
    local om = _G.OpenMapAPI
    if not (type(om) == "table" and type(om.RegisterMenuToggle) == "function" and api) then return end
    Check("Legacy route in OpenMap's menu", pcall(om.RegisterMenuToggle, "MasterOptions", {
        id = "legacyRoute", label = "Legacy route through this zone", icon = ICON, tab = "show", section = "Master Options",
        get = function() return job.Busy() or tour.Current() ~= nil end,
        set = function(on) Check("the way through the Legacy objectives", pcall(on and Start or Stop)) end }))
end)

MasterOptions_LegacyRoute = { Start = Start, Stop = Stop, Objectives = Objectives }
end)
