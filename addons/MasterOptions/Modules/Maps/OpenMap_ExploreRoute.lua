-- Master Options module: runs when OpenMap and Shortest Path Forever are loaded.
MasterOptions_Module("OpenMap_ExploreRoute", { "OpenMap", "ShortestPathForever" }, function(ADDON)

-- The shortest way through what you haven't explored in the zone you're in: /mo explore, or Explore this zone in OpenMap's
-- menu. OpenMap knows the places each "Explore <zone>" achievement wants and where to go for each (ns.MapExplore; its
-- "Show places to explore" draws them), but plans no way through them; Shortest Path guides you, but doesn't know them.
--   * the order by Shortest Path's travel times (Shared.lua's S.NearestNext, S.ImproveOrder), as one journey of numbered stops
--   * a place counts as soon as the game says it's explored - often at its edge: the journey goes on to the next from there
--   * what's explored: as OpenMap tells it (Map/Explore.lua), and the achievement's own list

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON)

local OWNER = "Master Options: exploring" -- (Shortest Path's name for whose journey it is)
local ICON = "Interface\\Icons\\INV_Misc_Spyglass_02"
local NEAR = 8 -- px: how far a piece's corner may be from its place in the zone's other art (OpenMap's number)

local function Say(text) print("|cffffd200Master Options:|r " .. text) end

local function Data()
    local om = _G.OpenMap
    local d = type(om) == "table" and om.MapExplore
    if type(d) == "table" and type(d.achievements) == "table" and type(d.pieces) == "table" then return d end
end

-- the zone you're in, or the one around the city or cave you're in: map, achievement, its pieces
local function Zone()
    local d = Data()
    local map = C_Map.GetBestMapForUnit("player")
    for _ = 1, 5 do
        if not (d and map) or map == 0 then return nil end
        for ach, a in pairs(d.achievements) do
            if a[1] == map and d.pieces[a[2]] then return map, ach, d.pieces[a[2]] end
        end
        local info = C_Map.GetMapInfo(map)
        map = info and info.parentMapID
    end
end

local function AreaName(area) return C_Map.GetAreaInfo(area) or "?" end

-- this character's own? (achievements are the account's: another character's says nothing of this one's map)
local function Achievement(ach)
    if not GetAchievementInfo then return nil, nil, "" end
    local ok, _, name, _, completed, _, _, _, _, _, _, _, _, mine = pcall(GetAchievementInfo, ach)
    if not ok then return nil, nil, "" end
    return completed == true, mine ~= false, name
end

-- the places of the achievement's list that are done, by name; none when another character earned it
local function Listed(ach, completed)
    local out = {}
    if completed or not (GetAchievementNumCriteria and GetAchievementCriteriaInfo) then return out end
    for i = 1, GetAchievementNumCriteria(ach) or 0 do
        local ok, name, _, done = pcall(GetAchievementCriteriaInfo, ach, i)
        if ok and name and done then out[name] = true end
    end
    return out
end

-- the zone's places you haven't explored, as stops; and how many places it has
local function Unexplored(map, ach, pieces)
    local out, all = {}, 0
    for _ in pairs(pieces) do all = all + 1 end
    local completed, mine = Achievement(ach)
    if completed and mine then return out, all end
    local listed, exact, corners = Listed(ach, completed), {}, {}
    for _, t in ipairs(C_MapExplorationInfo.GetExploredMapTextures(map) or {}) do
        exact[t.textureWidth .. ":" .. t.textureHeight .. ":" .. t.offsetX .. ":" .. t.offsetY] = true
        corners[#corners + 1] = t
    end
    local function Explored(key, p)
        if exact[key] then return true end
        local x, y = key:match("^%d+:%d+:(%d+):(%d+)$")
        x, y = tonumber(x), tonumber(y)
        for _, t in ipairs(x and corners or {}) do
            if math.abs(t.offsetX - x) <= NEAR and math.abs(t.offsetY - y) <= NEAR then return true end
        end
        for _, area in ipairs(p[2]) do if listed[AreaName(area)] then return true end end
        local at = C_MapExplorationInfo.GetExploredAreaIDsAtPosition
        local ok, areas = false, nil
        if at and CreateVector2D then ok, areas = pcall(at, map, CreateVector2D(p[3], p[4])) end
        for _, area in ipairs(ok and areas or {}) do
            for _, own in ipairs(p[2]) do if area == own then return true end end
        end
        return false
    end
    local keys = {}
    for key in pairs(pieces) do keys[#keys + 1] = key end
    table.sort(keys)
    for _, key in ipairs(keys) do
        local p = pieces[key]
        if not Explored(key, p) then
            out[#out + 1] = { key = key, map = map, x = p[3], y = p[4], title = AreaName(p[2][1]),
                              tooltip = p.indoor and "Not explored yet (inside)" or "Not explored yet" }
        end
    end
    return out, all
end

---------------------------------------------------------------------------
-- The journey
---------------------------------------------------------------------------
local job = S.PathJob(function(err) Check("working out the way to explore the zone", false, err) end)
local route -- under way: { map, ach, pieces, name, stops = as Shortest Path has them }

local function MenuAgain()
    local api = _G.OpenMapAPI
    if type(api) == "table" and type(api.RefreshMenuToggles) == "function" then pcall(api.RefreshMenuToggles) end
end

local function Current()
    local api = S.PathAPI()
    return route and api and type(api.CurrentStop) == "function" and api.CurrentStop(OWNER) or nil
end

local function ZoneName(map, ach)
    local info = C_Map.GetMapInfo(map)
    local _, _, name = Achievement(ach)
    return info and info.name or name or "?"
end

local function Names(places)
    local names = {}
    for i, p in ipairs(places) do
        if i > 5 then names[#names + 1] = ("%d more"):format(#places - 5) break end
        names[i] = p.title
    end
    return table.concat(names, ", ")
end

local function Plan(api, map, ach, pieces, places)
    local order, left, Cost, _, reason = S.NearestNext(api, places)
    if #order == 0 then
        Say(reason == "unreachable" and "Shortest Path finds no way to the places left to explore here."
            or ("no way to explore from here (Shortest Path: " .. tostring(reason) .. "). Try again outside, on foot."))
        return
    end
    S.ImproveOrder(order, Cost, nil, function() coroutine.yield(0) end)
    local stops, total, from = {}, 0, 0
    for k, i in ipairs(order) do
        stops[k] = places[i]
        total, from = total + Cost(from, i), i
    end
    while InCombatLockdown() do coroutine.yield(1) end
    if not api.NavigateRoute(OWNER, stops) then
        Say("Shortest Path didn't take the way to explore the zone (are its journeys turned off?).")
        return
    end
    route = { map = map, ach = ach, pieces = pieces, name = ZoneName(map, ach), stops = stops }
    local none = {}
    for k, i in ipairs(left) do none[k] = places[i] end
    Say(("exploring %s: %d place%s left%s. First: %s.%s"):format(route.name, #stops, #stops == 1 and "" or "s",
        total < S.PATH_FAR and (", about " .. S.Duration(total) .. " of travel") or "", stops[1].title,
        #none > 0 and (" No way found to: " .. Names(none) .. ".") or ""))
    MenuAgain()
end

local function Start()
    local api = S.PathAPI()
    if not api then Say("exploring a zone needs Shortest Path Forever.") return end
    if not Data() then Say("this OpenMap has no list of places to explore.") return end
    local map, ach, pieces = Zone()
    if not map then Say("there's nothing to explore for an achievement here: go to a zone outside.") return end
    local places, all = Unexplored(map, ach, pieces)
    if #places == 0 then Say(("%s is explored: all %d places."):format(ZoneName(map, ach), all)) return end
    Say(("working out the shortest way through %d unexplored place%s in %s ..."):format(#places, #places == 1 and "" or "s", ZoneName(map, ach)))
    job.Start(function() Plan(api, map, ach, pieces, places) end)
end

local function Stop()
    local was = job.Stop()
    route = nil
    local api = S.PathAPI()
    if api and type(api.Cancel) == "function" and api.Cancel(OWNER) then was = true end
    Say(was and "exploring stopped." or "no exploring under way.")
    MenuAgain()
end

-- something explored: the places done taken off the journey. A place Shortest Path has passed isn't gone back to; one
-- that's still unexplored then is named at the end
local function Follow()
    if not route or job.Busy() then return end
    local api, at = S.PathAPI(), Current()
    local open, ahead, passed = {}, {}, {}
    local places, all = Unexplored(route.map, route.ach, route.pieces)
    for _, p in ipairs(places) do open[p.key] = true end
    if at then
        for i, stop in ipairs(route.stops) do
            if open[stop.key] and i >= at then ahead[#ahead + 1] = stop end
        end
        if #ahead == #route.stops - at + 1 then return end -- (none of those ahead)
        if #ahead > 0 then
            if InCombatLockdown() then route.waiting = true return end -- (after the fight)
            route.waiting = nil
            if api.NavigateRoute(OWNER, ahead) then route.stops = ahead end
            return
        end
        if InCombatLockdown() then route.waiting = true return end
        api.Cancel(OWNER)
    else
        local why = type(api.Ended) == "function" and api.Ended(OWNER)
        if why == "replaced" or why == "cancelled" or why == "cleared" then route = nil MenuAgain() return end -- (yours, or another journey)
    end
    for _, p in ipairs(places) do passed[#passed + 1] = p end
    Say(#passed == 0 and ("%s is explored: all %d places."):format(route.name, all)
        or ("%s: %d of %d places explored. Still to go: %s (/mo explore again)."):format(route.name, all - #passed, all, Names(passed)))
    route = nil
    MenuAgain()
end
local FollowSoon = S.Debounce(function() Check("following what's explored", pcall(Follow)) end, 1)

---------------------------------------------------------------------------
-- The command, OpenMap's menu, and when to look
---------------------------------------------------------------------------
S.Command("explore", function(rest)
    local word = (rest or ""):lower():match("^%s*(%S*)")
    if word == "stop" then Check("stopping the exploring", pcall(Stop))
    else Check("exploring the zone", pcall(Start)) end
end, "explore [stop] - the shortest way through what you haven't explored in this zone")

local f = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "MAP_EXPLORATION_UPDATED", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA",
                     "PLAYER_REGEN_ENABLED" }) do pcall(f.RegisterEvent, f, e) end
f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" then
        if route and route.waiting then FollowSoon() end
    elseif event ~= "PLAYER_LOGIN" then
        if route then FollowSoon() end
    else
        local api = _G.OpenMapAPI
        if not (type(api) == "table" and type(api.RegisterMenuToggle) == "function" and Data()) then return end
        Check("Explore this zone in OpenMap's menu", pcall(api.RegisterMenuToggle, "MasterOptions", {
            id = "exploreRoute", label = "Explore this zone", icon = ICON, tab = "show", section = "Master Options",
            get = function() return job.Busy() or Current() ~= nil end,
            set = function(on) Check("exploring the zone", pcall(on and Start or Stop)) end }))
    end
end)

MasterOptions_ExploreRoute = { Start = Start, Stop = Stop, Unexplored = Unexplored, Zone = Zone }
end)
