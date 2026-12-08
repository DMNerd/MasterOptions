-- Master Options module: runs when ShortestPathForever and STBU_OpenMapFlightmap (OpenMap Flightmap) are loaded.
MasterOptions_Module("ShortestPathForever_OpenMapFlightmap", { "ShortestPathForever", "STBU_OpenMapFlightmap" }, function(ADDON)

-- ShortestPathForever marks the flight its journey wants on the game's flight map (its "taxiRoute" setting): the
-- destination's button lit, the route drawn. OpenMap Flightmap hides that map and draws its own, so nothing was marked.
--
-- Here: while its map is open and the journey's next flight leaves from this flight master, its destination is shown as
-- if you pointed at it (TM.SetExternalHoveredNode, which its dungeon icons use too): ring, name and the route with its
-- stops. Pointing at another flight point shows that one; then the journey's is back. The map opens with both ends in
-- view. Which flight: ShortestPathForever's public API.Journey. Nothing is flown for you.

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON)
local NEAR = 0.005 -- of the world map's width: a flight's end and its flight point (a few hundred yards at most)
local ROOM = 0.2 -- the least of the world map shown when it opens on the flight (about OpenMap Flightmap's own zoom)

local flightmap = _G.STBU_OpenMapFlightmap
local TM = type(flightmap) == "table" and flightmap.TaxiMap
if type(TM) ~= "table" then return end
for _, name in ipairs({ "SetExternalHoveredNode", "FindNearestFlightNode", "RebuildPins", "OnTaxiOpened", "OnTaxiClosed", "ZoomToRect" }) do
    if type(TM[name]) ~= "function" then return end -- (a version made differently: left alone)
end

local open = false
local from, to -- the flight points of the journey's next flight, as OpenMap Flightmap has them
local pointing = false -- you point at a flight point or a dungeon
local ours = false -- our own call of SetExternalHoveredNode
local hooked = {}

-- the flight point at a place ShortestPathForever gives (a map, 0..1)
local function NodeAt(place)
    local api = _G.OpenMapAPI
    if type(place) ~= "table" or type(api) ~= "table" or type(api.WorldFromMap) ~= "function" then return nil end
    local u, v = api.WorldFromMap(place.map, place.x, place.y)
    local node = u and v and TM.FindNearestFlightNode(u, v)
    if node and math.abs(node.u - u) < NEAR and math.abs(node.v - v) < NEAR then return node end
end

-- the journey's flight from here: the step under way, or the one after the walk to the flight master
local function NextFlight()
    local db, api = _G.ShortestPathForeverDB, S.PathAPI()
    if type(db) == "table" and db.taxiRoute == false then return nil end
    local journey = api and type(api.Journey) == "function" and api.Journey()
    local legs = type(journey) == "table" and journey.legs
    local leg = legs and legs[1]
    if leg and leg.mode == "walk" then leg = legs[2] end
    if not leg or leg.mode ~= "flight" then return nil end
    local a, b = NodeAt(leg.from), NodeAt(leg.to)
    if a and b and a.state == "CURRENT" and b.state == "REACHABLE" then return a, b end
end

local function Show(node)
    ours = true
    local ok, err = pcall(TM.SetExternalHoveredNode, node)
    ours = false
    if not ok then error(err, 0) end
end
local function Back() if open and to and not pointing then Show(to) end end

local function Refresh()
    if not open then return end
    local had = to
    from, to = NextFlight()
    if to then Back() elseif had and not pointing then Show(nil) end
end

-- its pins are used again: each is hooked once
local function HookPins()
    local engine = flightmap.MapEngine
    local root = type(engine) == "table" and type(engine.PinRoot) == "function" and engine.PinRoot()
    if not root then return end
    for _, pin in ipairs({ root:GetChildren() }) do
        if pin.node and not hooked[pin] then
            hooked[pin] = true
            pin:HookScript("OnEnter", function() pointing = true end)
            pin:HookScript("OnLeave", function()
                pointing = false
                Check("the journey's flight on the flight map", pcall(Back))
            end)
        end
    end
end

hooksecurefunc(TM, "SetExternalHoveredNode", function(node) -- (its dungeon icons: the nearest flight point, nil on leaving)
    if ours then return end
    pointing = node ~= nil
    Check("the journey's flight on the flight map", pcall(Back))
end)
hooksecurefunc(TM, "RebuildPins", function() -- (the flight points are made anew: ours is looked up again)
    open, pointing = true, false
    Check("the journey's flight on the flight map", pcall(function() HookPins() Refresh() end))
end)
hooksecurefunc(TM, "OnTaxiClosed", function() open, pointing, from, to = false, false, nil, nil end)
hooksecurefunc(TM, "OnTaxiOpened", function()
    if not (open and from and to) then return end
    local config = flightmap.Config
    if type(config) == "table" and type(config.Get) == "function" and config.Get("openOnContinent") then return end -- (all in view)
    Check("both ends of the flight in view", pcall(function()
        local u, v = (from.u + to.u) / 2, (from.v + to.v) / 2
        local w, h = math.max(math.abs(from.u - to.u), ROOM) / 2, math.max(math.abs(from.v - to.v), ROOM) / 2
        TM.ZoomToRect(u - w, u + w, v - h, v + h, 1.25, true)
    end))
end)

local api = S.PathAPI()
if api and type(api.Subscribe) == "function" then
    api.Subscribe(function() Check("the journey's flight on the flight map", pcall(Refresh)) end) -- (changed while it's open)
end
end)
