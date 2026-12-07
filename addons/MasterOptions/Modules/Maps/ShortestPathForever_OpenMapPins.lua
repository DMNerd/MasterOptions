-- Master Options module: runs when ShortestPathForever and OpenMap are loaded.
MasterOptions_Module("ShortestPathForever_OpenMapPins", { "ShortestPathForever", "OpenMap" }, function(ADDON)

-- One trip, one pin: the same way to place and clear a destination, however a trip started.
--
-- A trip is ShortestPathForever's journey (Shift-click on the map, OpenMap's Ctrl-click pin it follows, Dungeon
-- Journal's Show on Map, a waypoint from Questie / WhatsTraining ...):
--   * it has an OpenMap pin at its destination: OpenMap's own pin there if there is one (Ctrl-click, Dungeon
--     Journal), else one placed for it - gold, its note the journey's title. Every destination shows the same
--     way on the world map and the minimap, in OpenMap's pin list, cleared the same way.
--   * ShortestPathForever's own goal marker is hidden meanwhile (world map, and the minimap while the goal is on
--     it - at the rim it stays: it points the way), so one pin marks the spot. A route's numbered stops stay.
--   * any end clears it - arrived, cleared in ShortestPathForever, stopped in OpenMap, replaced by another
--     journey: the pin goes, and OpenMap stops following it if it still did. A pin you wrote a note on, or one a
--     player shared with you, stays (no longer followed): that's a pin you keep.
-- Nothing in either addon is changed: their own settings and functions are used (OpenMap's pin list as Dungeon
-- Journal's pins use it; ShortestPathForever.API Journey / Ended / Subscribe).

local Shared = MasterOptions_Shared
local _, Check = Shared.ErrorReporters(ADDON)
local GOLD = 1                       -- (OpenMap's pin colours: 1 gold, 2 red, 3 green, 4 blue, 5 purple)
local FROM = "Master Options"        -- (a trip pin's `from`: OpenMap shows where a pin came from)
local Pins = Shared.OpenMapPins      -- (OpenMap's pin list, as every module of ours uses it)
local WorldMap, Near = Pins.Module, Pins.Near

local function API()
    local spf = _G.ShortestPathForever
    local api = type(spf) == "table" and spf.API
    if type(api) == "table" and type(api.Subscribe) == "function" and type(api.Journey) == "function"
        and type(api.Ended) == "function" then return api end
end

-- the pins placed for trips (saved: after a reload a trip still has its pin, and a leftover one is cleaned up)
local function Ours()
    MasterOptionsDB = MasterOptionsDB or {}
    MasterOptionsDB.tripPins = type(MasterOptionsDB.tripPins) == "table" and MasterOptionsDB.tripPins or {}
    return MasterOptionsDB.tripPins
end
Pins.OnRemove(function(id) Ours()[id] = nil end) -- (removed by any module of ours: no longer a trip pin)

-- a pin you keep: with a note you wrote (not empty, and not the one an addon - or we - gave it), or shared with you by a
-- player (OpenMap's `from`: their name; ours and Dungeon Journal's pins have the addon's)
local function YourNote(p)
    local note = type(p.note) == "string" and p.note or ""
    local ours = Ours()[p.id]
    if ours ~= nil then return note ~= "" and note ~= ours end
    if p.from == FROM then return false end
    if p.from == "Dungeon Journal" then return note ~= "" and not note:find("^Dungeon Journal: ") end
    return p.from ~= nil or note ~= ""
end

---------------------------------------------------------------------------
-- The trip under way: { key, owner, map, x, y, pin, multi }
---------------------------------------------------------------------------
local trip
local dismissed -- the key of a journey whose pin you deleted and that couldn't be ended (PinGone): no pin again

local RemovePin = Pins.Remove -- (out of OpenMap's list and every module's record - Dungeon Journal's too)

local function Followed(p)
    local m, x, y = Shared.OpenMapFollowed()
    return p and m == p.map and Near(x, p.x) and Near(y, p.y)
end

local function EndTrip(t)
    local mod = WorldMap()
    if not mod then return end
    local p = t.pin
    -- OpenMap stops following it - only if it still follows this spot (a new pin it follows now stays followed)
    if Followed(p) and type(mod.ClearPin) == "function" then mod.ClearPin() end
    if p and not YourNote(p) then RemovePin(mod, p) end
    if mod.RefreshPins then pcall(mod.RefreshPins) end
end

local function StartTrip(t, title)
    local mod = WorldMap()
    if not mod then return end
    local p = Pins.Find(mod, t.map, t.x, t.y)
    if not p then
        local note = Pins.Note(title or "Journey")
        if note == "" then note = "Journey" end
        p = Pins.Add(mod, t.map, t.x, t.y, note, GOLD, FROM)
        Ours()[p.id] = p.note
    end
    t.pin = p
end

local HideGoals -- (below)

local function Changed()
    local api = API()
    if not api then return end
    local j, why = api.Journey()
    if j == nil and why ~= "none" then return end -- (loading, or no answer yet: nothing has changed)
    local goal = j and type(j.goal) == "table" and j.goal
    local now
    if goal and j.owner and type(goal.map) == "number" and type(goal.x) == "number" and type(goal.y) == "number" then
        now = { key = ("%s|%d|%.4f|%.4f"):format(j.owner, goal.map, goal.x, goal.y), owner = j.owner,
                map = goal.map, x = goal.x, y = goal.y }
    end
    -- (a corpse run has no owner: not a trip of yours - the one waiting behind it keeps its pin)
    if j and not j.owner and trip then return end
    -- the same spot, another owner (you clicked the trip's pin in OpenMap and it follows it now; a guide handing over):
    -- the same trip, its pin kept - ending it would stop OpenMap following the spot it just took
    if now and trip and now.key ~= trip.key and now.map == trip.map and Near(now.x, trip.x) and Near(now.y, trip.y) then
        trip.key, trip.owner = now.key, now.owner
        HideGoals()
        return
    end
    if trip and (not now or now.key ~= trip.key) then
        local t = trip
        trip = nil
        EndTrip(t)
    end
    if dismissed and (not now or now.key ~= dismissed) then dismissed = nil end
    if now and not trip and now.key ~= dismissed then
        trip = now
        StartTrip(trip, goal.title)
    end
    HideGoals()
end

-- After a reload: a trip pin of ours that no journey leads to any more (it ended while we weren't looking) goes
local function Tidy()
    local mod = WorldMap()
    if not mod then return end
    local changed = false
    for i = #mod.db.pins.list, 1, -1 do
        local p = mod.db.pins.list[i]
        if Ours()[p.id] ~= nil and p ~= (trip and trip.pin) and not YourNote(p) then
            RemovePin(mod, p)
            changed = true
        end
    end
    for id in pairs(Ours()) do
        local there = false
        for _, p in ipairs(mod.db.pins.list) do if p.id == id then there = true break end end
        if not there then Ours()[id] = nil end
    end
    if changed and mod.RefreshPins then pcall(mod.RefreshPins) end
end

---------------------------------------------------------------------------
-- ShortestPathForever's goal marker hidden while the trip's OpenMap pin marks the spot
---------------------------------------------------------------------------
-- asked every frame the minimap goal is shown: the answer kept for half a second (and worked out again whenever the
-- trip changes - HideGoals)
local marks, marksAt = false, -1
local function PinMarks()
    local now = GetTime and GetTime() or 0
    if now ~= 0 and marksAt >= 0 and now - marksAt < 0.5 then return marks end
    marksAt = now
    marks = false
    if trip and trip.pin then
        local mod = WorldMap()
        if mod then
            for _, p in ipairs(mod.db.pins.list) do if p == trip.pin then marks = true break end end
        end
    end
    return marks
end

-- the minimap: its goal texture (UI\Route.lua: ShortestPathForeverMinimapRoute.Goal), shown every frame it's on
-- the map; at the rim it only points the way, and stays. Which is which: route.goalEdge until 1.49; since 1.49.1 that
-- is a local of its drawing, which shows the goal at the rim faded (EDGE_ALPHA 0.6) and on the map at full alpha
local goalHooked
local function AtRim(goal, route)
    if route.goalEdge ~= nil then return route.goalEdge == true end
    return type(goal.GetAlpha) == "function" and goal:GetAlpha() < 0.99
end
local function MinimapGoal()
    local route = _G.ShortestPathForeverMinimapRoute
    local goal = type(route) == "table" and route.Goal
    if type(goal) ~= "table" or type(goal.Hide) ~= "function" then return nil end
    if not goalHooked and hooksecurefunc then
        goalHooked = true
        hooksecurefunc(goal, "Show", function(self)
            if PinMarks() and not AtRim(self, route) then self:Hide() end
        end)
    end
    return goal, route
end

-- the world map: its goal pins (UI\StopPin.lua's GoalPin: pressRegions, SetStopAlpha), on the map's canvas; a lone
-- destination's (no stop numbers) - a route's numbered stops stay
local hookedPins = setmetatable({}, { __mode = "k" })
local function IsGoalPin(f)
    return type(f) == "table" and type(f.pressRegions) == "table" and type(f.SetStopAlpha) == "function"
end
local function HideIfMarked(f)
    if PinMarks() and not f.stopNumbers then f:Hide() end
end
local function WorldGoals()
    local map = _G.WorldMapFrame
    local canvas = map and map.GetCanvas and map:GetCanvas()
    if not (canvas and canvas.GetChildren) then return end
    for _, f in ipairs({ canvas:GetChildren() }) do
        if IsGoalPin(f) then
            if not hookedPins[f] and hooksecurefunc then
                hookedPins[f] = true
                hooksecurefunc(f, "Show", HideIfMarked)
                if f.SetShown then hooksecurefunc(f, "SetShown", function(self, on) if on then HideIfMarked(self) end end) end
            end
            if f:IsShown() then HideIfMarked(f) end
        end
    end
end

HideGoals = function()
    marksAt = -1 -- (the trip changed)
    local goal, route = MinimapGoal()
    if goal and PinMarks() and not AtRim(goal, route) then goal:Hide() end
    if _G.WorldMapFrame and WorldMapFrame:IsShown() then WorldGoals() end
end

---------------------------------------------------------------------------
-- Shift-click on an OpenMap pin: a journey there
---------------------------------------------------------------------------
-- On the map Shift-click is Shortest Path's journey, but on one of OpenMap's pins (yours, Dungeon Journal's,
-- shared ones) OpenMap takes it to share the pin in chat, and Alt-click deletes it: no click on a pin journeyed
-- there. Now Shift-click journeys there, as on the map around it - with a chat box open it still shares the pin
-- (the game's Shift-click into chat; OpenMap's own map click does the same, WorldMap.lua's PathTo).
-- OpenMap's pin buttons (Stitch.lua's S.AddPin: pin.data = the pin, pin.OnClick its click, given again by every
-- RefreshPins) are found once - their set's frame - and their click wrapped after each RefreshPins.
local function ChatOpen()
    local active = (_G.ChatFrameUtil and ChatFrameUtil.GetActiveWindow) or _G.ChatEdit_GetActiveWindow
    return active and active() and true or false
end

-- Shortest Path's journey key (its Guidance setting, ShortestPathForeverDB.journeyKey: Shift, or Alt). On OpenMap's
-- own pins and in its pin list Alt-click is OpenMap's delete, so there it stays Shift whatever the setting;
-- elsewhere (flight masters) the key you chose, as on the map around them.
local function JourneyKeyDown(onPin)
    local db = _G.ShortestPathForeverDB
    local alt = not onPin and type(db) == "table" and db.journeyKey == "alt"
    local shift, altDown = IsShiftKeyDown and IsShiftKeyDown(), IsAltKeyDown and IsAltKeyDown()
    if IsControlKeyDown and IsControlKeyDown() then return false end
    if alt then return altDown and not shift end
    return shift and not altDown
end

local function Journey(p, anyKey)
    if not JourneyKeyDown(not anyKey) then return false end
    if ChatOpen() then return false end
    local spf = _G.ShortestPathForever
    local api = type(spf) == "table" and spf.API
    if type(api) ~= "table" or type(api.Navigate) ~= "function" then return false end
    if type(p) ~= "table" or type(p.map) ~= "number" or type(p.x) ~= "number" or type(p.y) ~= "number" then return false end
    local title = type(p.note) == "string" and p.note ~= "" and p.note or nil
    local ok, started = pcall(api.Navigate, "OpenMap", p.map, p.x, p.y, title)
    if ok and started then
        if GameTooltip_Hide then GameTooltip_Hide() end
        return true
    end
    return false -- (refused - in a fight: OpenMap's own click)
end

local theirs = setmetatable({}, { __mode = "k" }) -- pin button -> OpenMap's click
local function Click(self, ...)
    if Journey(self.data) then return end
    local own = theirs[self]
    if own then return own(self, ...) end
end

local SHIFT_LINE = " journey there (Shortest Path) - chat box open: share in chat"
local function TooltipLine(self)
    if not (GameTooltip and GameTooltip.NumLines) or GameTooltip:GetOwner() ~= self then return end
    for i = 1, GameTooltip:NumLines() do
        local line = _G["GameTooltipTextLeft" .. i]
        local text = line and line:GetText()
        if type(text) == "string" and text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):find("^Shift%-click:") then
            local head = text:match("^(.-:|r)") or text:match("^(.-:)")
            line:SetText(head .. SHIFT_LINE)
            GameTooltip:Show()
            return
        end
    end
end

local roots = {} -- the frames OpenMap's pin buttons are in (their set's frame: cells, then pins)
local function IsOurPin(f, list)
    if type(f) ~= "table" or type(f.data) ~= "table" or type(f.OnClick) ~= "function" then return false end
    for _, p in ipairs(list) do if p == f.data then return true end end
    return false
end
local function FindRoots(list)
    if not EnumerateFrames or #list == 0 then return end
    local f = EnumerateFrames()
    while f do
        if IsOurPin(f, list) then
            local cell = f.GetParent and f:GetParent()
            local root = cell and cell.GetParent and cell:GetParent()
            if root then roots[root] = true end
        end
        f = EnumerateFrames(f)
    end
end
local function WrapPins()
    local mod = WorldMap()
    if not mod then return end
    local list = mod.db.pins.list
    if next(roots) == nil then
        -- (every frame of the game looked through: only with the map open, where the pins are made and clicked -
        -- not on every pin added or removed before that; found once, never again)
        local map = _G.WorldMapFrame
        if map and map.IsShown and not map:IsShown() then return end
        FindRoots(list)
    end
    for root in pairs(roots) do
        for _, cell in ipairs({ root:GetChildren() }) do
            for _, pin in ipairs({ cell:GetChildren() }) do
                if pin.OnClick ~= Click and IsOurPin(pin, list) then
                    theirs[pin] = pin.OnClick
                    pin.OnClick = Click
                    if pin.HookScript then pin:HookScript("OnEnter", TooltipLine) end -- (its OnEnter set again with it)
                end
            end
        end
    end
end

-- OpenMap's flight masters (Map\Flights.lua: pin.node, pin.u / pin.v on the stitched world, pin.OnClick its route
-- planner's pick - given once, as the map is built): Shift-click there picked the flight master for a route, its gold
-- ring left on (a click again picks it again; only a right-click on the map clears it) - and no journey. Now
-- Shift-click journeys to the flight master, as on the map around it; a plain click still picks it for a route.
-- Where it is: OpenMapAPI.MapAt / MapFromWorld (the zone under the stitched point, and the point on it).
local function FlightSpot(pin)
    local api = _G.OpenMapAPI
    local u, v = rawget(pin, "u"), rawget(pin, "v")
    if type(api) ~= "table" or type(api.MapAt) ~= "function" or type(api.MapFromWorld) ~= "function"
        or type(u) ~= "number" or type(v) ~= "number" then return nil end
    local map = api.MapAt(u, v)
    local x, y = nil, nil
    if map then x, y = api.MapFromWorld(map, u, v) end
    if type(x) ~= "number" or type(y) ~= "number" or x < 0 or x > 1 or y < 0 or y > 1 then return nil end
    local om = _G.OpenMap
    local flights = type(om) == "table" and type(om.MapFlights) == "table" and om.MapFlights.nodes
    local node = type(flights) == "table" and flights[pin.node]
    local name = type(node) == "table" and type(node[1]) == "string" and node[1] or "Flight master"
    return { map = map, x = x, y = y, note = name }
end

local flightTheirs = setmetatable({}, { __mode = "k" }) -- flight pin -> OpenMap's click
local function FlightClick(self, ...)
    local spot = JourneyKeyDown(false) and FlightSpot(self)
    if spot and Journey(spot, true) then return end
    local own = flightTheirs[self]
    if own then return own(self, ...) end
end
local function FlightTip(self)
    if not (GameTooltip and GameTooltip.GetOwner) or GameTooltip:GetOwner() ~= self then return end
    local db = _G.ShortestPathForeverDB
    local key = type(db) == "table" and db.journeyKey == "alt" and "Alt" or "Shift"
    GameTooltip:AddLine("|cffffd100" .. key .. "-click:|r journey there (Shortest Path)", 0.6, 0.6, 0.6)
    GameTooltip:Show()
end
local function IsFlightPin(f)
    return type(f) == "table" and type(rawget(f, "node")) == "number" and type(rawget(f, "u")) == "number"
        and type(f.OnClick) == "function" and rawget(f, "ring") ~= nil
end
local flightRoot
local function WrapFlights()
    if not flightRoot then
        -- (looked for once, with the map open: OpenMap builds its flight masters with the map)
        local map = _G.WorldMapFrame
        if not EnumerateFrames or (map and map.IsShown and not map:IsShown()) then return end
        local f = EnumerateFrames()
        while f do
            if IsFlightPin(f) then
                local cell = f.GetParent and f:GetParent()
                flightRoot = cell and cell.GetParent and cell:GetParent()
                break
            end
            f = EnumerateFrames(f)
        end
        if not flightRoot then return end
    end
    for _, cell in ipairs({ flightRoot:GetChildren() }) do
        for _, pin in ipairs({ cell:GetChildren() }) do
            if pin.OnClick ~= FlightClick and IsFlightPin(pin) then
                flightTheirs[pin] = pin.OnClick
                pin.OnClick = FlightClick
                if pin.HookScript then pin:HookScript("OnEnter", FlightTip) end
            end
        end
    end
end

-- OpenMap's Pins list window (OpenMapPins: its rows made once, each row.pin the pin it shows) - Shift-click on a row
-- journeys there too, as on the pin itself; its own click otherwise (go there, Alt delete, right-click its card, and
-- with a chat box open still share it)
local listWrapped = setmetatable({}, { __mode = "k" })
local function WrapList()
    local list = _G.OpenMapPins
    if type(list) ~= "table" or type(list.rows) ~= "table" then return false end
    for _, row in ipairs(list.rows) do
        if not listWrapped[row] and row.GetScript and row.SetScript then
            local own = row:GetScript("OnClick")
            listWrapped[row] = true
            row:SetScript("OnClick", function(self, button, ...)
                if button == "LeftButton" and Journey(self.pin) then return end
                if own then return own(self, button, ...) end
            end)
            if row.HookScript then row:HookScript("OnEnter", TooltipLine) end
        end
    end
    return true
end

-- The trip's pin deleted in OpenMap (Alt-click, its pin list): the journey ends with it (ShortestPathForever.API
-- Cancel, for the journey's owner) - one trip, one pin, either way round. Before, the journey went on and Shortest
-- Path's own goal marker came back in the pin's place. (Looked for by id: a pin list OpenMap rebuilds keeps its ids.)
local function PinGone()
    local t = trip
    if not (t and t.pin and t.owner) then return end
    local mod = WorldMap()
    if not mod then return end
    for _, p in ipairs(mod.db.pins.list) do
        if p == t.pin or (p.id ~= nil and p.id == t.pin.id) then return end
    end
    trip = nil -- (gone already: nothing for EndTrip to take away)
    local spf = _G.ShortestPathForever
    local api = type(spf) == "table" and spf.API
    local ok, cancelled = false, false
    if type(api) == "table" and type(api.Cancel) == "function" then ok, cancelled = pcall(api.Cancel, t.owner) end
    -- (not cancelled - not that owner's any more, or Shortest Path said no: that journey gets no new pin, so the
    -- one you deleted doesn't come back)
    if not (ok and cancelled) then dismissed = t.key end
    HideGoals()
end

local function WatchPinClicks()
    local mod = WorldMap()
    if not mod or type(mod.RefreshPins) ~= "function" or not hooksecurefunc then return false end
    hooksecurefunc(mod, "RefreshPins", function() Check("ending the journey with its pin", pcall(PinGone)) end)
    hooksecurefunc(mod, "RefreshPins", function() Check("Shift-click on OpenMap's pins", pcall(WrapPins)) end)
    Check("Shift-click on OpenMap's pins", pcall(WrapPins))
    -- (the map opened: its pins there now - found then if they weren't yet)
    local map = _G.WorldMapFrame
    if map and map.HookScript then
        map:HookScript("OnShow", function()
            if next(roots) == nil and C_Timer then
                C_Timer.After(0, function() Check("Shift-click on OpenMap's pins", pcall(WrapPins)) end)
            end
            if C_Timer then -- (OpenMap builds its flight masters as the map opens: after it)
                C_Timer.After(0, function() Check("Shift-click on OpenMap's flight masters", pcall(WrapFlights)) end)
            end
            Check("Shift-click in OpenMap's pin list", pcall(WrapList)) -- (its rows made with the map)
        end)
    end
    Check("Shift-click in OpenMap's pin list", pcall(WrapList))
    return true
end

---------------------------------------------------------------------------
-- Watching
---------------------------------------------------------------------------
local subscribed = false
local function Subscribe()
    if subscribed then return true end
    local api = API()
    if not api then return false end
    subscribed = true
    api.Subscribe(function() Check("keeping the trip's pin", pcall(Changed)) end)
    Check("keeping the trip's pin", pcall(Changed))
    Check("tidying trip pins", pcall(Tidy))
    return true
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
    Shared.WatchOpenMapFollow()
    if not Subscribe() then C_Timer.After(3, Subscribe) end
    if not WatchPinClicks() then C_Timer.After(3, WatchPinClicks) end
    -- the world map: its goal pins are made as it opens and as you zoom - looked at while it's open. A pin found once
    -- hides itself (its Show is hooked): later, only when the canvas has new frames (every map pin is one, Questie's
    -- too - no list of them all built twice a second)
    local map = _G.WorldMapFrame
    if map and map.HookScript then
        local wait, seen = 0, -1
        map:HookScript("OnShow", function() seen = -1; Check("hiding the journey's goal pin", pcall(WorldGoals)) end)
        map:HookScript("OnUpdate", function(_, dt)
            wait = wait + dt
            if wait < 0.5 then return end
            wait = 0
            if not PinMarks() then return end
            local canvas = map.GetCanvas and map:GetCanvas()
            local n = canvas and canvas.GetNumChildren and canvas:GetNumChildren() or 0
            if n ~= seen then
                seen = n
                Check("hiding the journey's goal pin", pcall(WorldGoals))
            end
        end)
    end
end)

end)
