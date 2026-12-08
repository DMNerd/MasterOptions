-- Master Options module: runs when ShortestPathForever and OpenMap_MiniMap are loaded.
MasterOptions_Module("ShortestPathForever_OpenMapMiniMap", { "ShortestPathForever", "OpenMap_MiniMap" }, function(ADDON)

-- ShortestPathForever <-> OpenMap_MiniMap compatibility patch.
--
-- Problem: OpenMap_MiniMap paints its own map under the minimap and fades the game's terrain with
-- Minimap:SetAlpha (down to 0 at far zoom). It keeps other addons' minimap frames visible (Frame.ScanOthers:
-- SetIgnoreParentAlpha on each child frame of Minimap) - but ShortestPathForever's journey goal on the minimap
-- is a texture made on Minimap itself (UI\Route.lua: ShortestPathForeverMinimapRoute.Goal =
-- Minimap:CreateTexture), not a child frame, so it fades with the terrain and is gone at far zoom. Its route
-- line and transport pins are child frames and stay visible already.
--
-- Fix: the goal texture ignores its parent's alpha too, as OpenMap_MiniMap does for child frames - and follows the
-- route frame when OpenMap_MiniMap hides it again (while you drag the map to look round it sets the route frame
-- back to the terrain's alpha; the goal stayed, collapsed onto your arrow). Nothing in either addon is changed.
-- ShortestPathForever makes the frame when its route first draws: looked for at login and whenever a journey changes
-- (its API's Subscribe), until it's there - once a second only where that API is missing.

local Report, Check = MasterOptions_Shared.ErrorReporters(ADDON) -- (caught errors to /mo > Problems)

---------------------------------------------------------------------------
-- The route at OpenMap's far zoom
--
-- Problem: past the game's widest zoom (about 233 yards) OpenMap_MiniMap shrinks the game's minimap to a disc in the
-- middle, at its painted map's scale (Frame.SetWidget). ShortestPathForever's route frame covers the game's minimap, so
-- the line stopped at the disc's edge, a few pixels long at the furthest zoom, and the goal sat there too.
--
-- Fix: while it's a disc, the route frame covers OpenMap's whole map, and ShortestPathForever is told the yards that
-- shows. It asks for them already: ForeverMinimap.routeView() (UI\MinimapView.lua), made for another minimap addon with
-- a far zoom. That addon here: left alone. While you drag the map the game's minimap is a dot and OpenMap hides the
-- route: the frame is back on it, as ShortestPathForever had it.
---------------------------------------------------------------------------
local DOT = 1.5 -- (UI units: OpenMap's dot is 1 across, its smallest disc about 4)
local body, wide -- OpenMap's map frame; whether the route covers it now

-- how many times wider OpenMap's map is than the game's minimap on it; nil unless that's a far zoom's disc
local function FarRatio()
    if not (body and body:IsShown()) then return nil end
    local whole, disc = body:GetWidth() or 0, Minimap:GetWidth() or 0
    if disc <= DOT or disc >= whole - 0.01 then return nil end
    return whole / disc
end

local function RouteView()
    local ratio = wide and FarRatio()
    if not ratio then return nil end -- (nil: ShortestPathForever uses the game's own view)
    local radius = C_Minimap.GetViewRadius()
    local facing = GetCVar("rotateMinimap") == "1" and _G.GetPlayerFacing() or 0
    return radius * ratio, facing
end

local function FitRoute()
    local route = _G.ShortestPathForeverMinimapRoute
    -- (its own mark that the line is drawn through routeView: a version without it would draw at the wrong scale)
    if type(route) ~= "table" or not route.usesForeverMinimapView then return end
    body = body or MasterOptions_Shared.OpenMapMiniMapFrames()
    local far = FarRatio() ~= nil
    if far ~= (wide or false) then
        wide = far
        route:ClearAllPoints()
        route:SetAllPoints(far and body or Minimap)
    end
    -- (a far step sends no zoom event: ShortestPathForever's own handler wakes its redraw, else up to 1/4 s late)
    local wake = route:IsShown() and route:GetScript("OnEvent")
    if wake then wake(route, "MINIMAP_UPDATE_ZOOM") end
end

if _G.ForeverMinimap == nil then
    _G.ForeverMinimap = { routeView = RouteView }
    local function Fit() Check("the route at far zoom", pcall(FitRoute)) end
    Minimap:HookScript("OnSizeChanged", Fit)
    local login = CreateFrame("Frame")
    login:RegisterEvent("PLAYER_LOGIN")
    login:SetScript("OnEvent", function() C_Timer.After(1, Fit) end)
end

---------------------------------------------------------------------------
-- The goal kept visible
--
-- OpenMap_MiniMap 1.4.0 looks for textures on Minimap too, but takes only one that's anchored already (IsMarker), and
-- looks again only when the number of things on the minimap changes. The goal is anchored when a journey is first drawn,
-- so it could be passed over for good. Both doing it is harmless.
---------------------------------------------------------------------------
local done = false
local function Apply()
    local route = _G.ShortestPathForeverMinimapRoute
    local goal = type(route) == "table" and route.Goal
    if type(goal) ~= "table" or type(goal.SetIgnoreParentAlpha) ~= "function" then return false end
    local ok, err = pcall(goal.SetIgnoreParentAlpha, goal, true)
    if not ok then Report("keeping the goal visible", err) end
    -- (the route frame's own setting, as OpenMap_MiniMap sets it: visible over the faded terrain, or hidden while
    -- the map is dragged)
    if type(route.SetIgnoreParentAlpha) == "function" and hooksecurefunc then
        hooksecurefunc(route, "SetIgnoreParentAlpha", function(_, on)
            pcall(goal.SetIgnoreParentAlpha, goal, on and true or false)
        end)
    end
    return true
end

local function Try() if not done then done = Apply() end end

local f = CreateFrame("Frame")
local function Poll()
    local wait = 0
    f:SetScript("OnUpdate", function(self, dt)
        wait = wait + dt
        if wait < 1 then return end
        wait = 0
        Try()
        if done then self:SetScript("OnUpdate", nil) end
    end)
end

local spf = _G.ShortestPathForever
local api = type(spf) == "table" and spf.API
if type(api) == "table" and type(api.Subscribe) == "function" then
    api.Subscribe(function() pcall(Try) end) -- (a journey starts: its route draws, the goal is made)
    f:RegisterEvent("PLAYER_LOGIN")
    f:SetScript("OnEvent", function() C_Timer.After(1, Try) end)
else
    Poll()
end
end)
