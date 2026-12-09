-- Master Options module: runs always (needs no other addon).
MasterOptions_Module("GameWindows", {}, function(ADDON)

-- The game's own windows without the bronze (Style > Game windows; MasterOptionsDB.gameWindows = "classic").
--
-- Problem: WoW Forever draws its windows' metal border in bronze, and has no setting for it. Addons that use the game's
-- frame (OpenMap, Baganator's Blizzard skin, Shortest Path ...) are bronze with it, so a classic grey look stopped there.
--
-- Fix: the border's eight pieces without their colour (SetDesaturated): those there now, and each one the game lays out
-- later (NineSliceUtil.ApplyLayout, hooked after it ran). Only the metal border: tooltips, dialogs and insets have
-- pieces of the same names with other art. Nothing is replaced, moved or written on the game's frames, and Bronze gives
-- the colour back at once. While it's on Bronze nothing is hooked or looked at.

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON)

local PIECES = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge" }
-- the layouts with the metal border: their art's names are read from the game, whatever this client calls them
local LAYOUTS = { "PortraitFrameTemplate", "PortraitFrameTemplateMinimizable", "ButtonFrameTemplateNoPortrait",
    "ButtonFrameTemplateNoPortraitMinimizable" }

local grey = setmetatable({}, { __mode = "k" }) -- the textures we took the colour from
local keep = setmetatable({}, { __mode = "k" }) -- borders with a setting of their own (Master Options' windows)
local metal, hooked

local function On() return MasterOptionsDB ~= nil and MasterOptionsDB.gameWindows == "classic" end

local function MetalArt()
    local set, util = {}, _G.NineSliceUtil
    for _, name in ipairs(LAYOUTS) do
        local layout = util and util.GetLayout and util.GetLayout(name)
        for _, piece in ipairs(PIECES) do
            local p = type(layout) == "table" and layout[piece]
            if type(p) == "table" and type(p.atlas) == "string" then set[p.atlas:lower()] = true end
        end
    end
    return set
end
local function IsMetal(atlas)
    if type(atlas) ~= "string" then return false end
    atlas = atlas:lower()
    return metal[atlas] or atlas:find("frame-metal", 1, true) ~= nil or atlas:find("frame-portraitmetal", 1, true) ~= nil
end

local function Grey(border)
    if type(border) ~= "table" or not border.IsForbidden or border:IsForbidden() or keep[border] then return end
    for _, name in ipairs(PIECES) do
        local t = border[name]
        if type(t) == "table" and t.GetAtlas and not t:IsForbidden() and IsMetal(t:GetAtlas()) and not t:IsDesaturated() then
            t:SetDesaturated(true)
            grey[t] = true
        end
    end
end
local function Colour(t)
    if grey[t] then grey[t] = nil; t:SetDesaturated(false) end
end

local function Apply()
    if not On() then
        local list = {}
        for t in pairs(grey) do list[#list + 1] = t end
        for _, t in ipairs(list) do Colour(t) end
        return
    end
    metal = metal or MetalArt()
    if not hooked and _G.NineSliceUtil and _G.NineSliceUtil.ApplyLayout then
        hooked = true
        hooksecurefunc(_G.NineSliceUtil, "ApplyLayout", function(border) if On() then Check("a window's border", pcall(Grey, border)) end end)
    end
    local f = EnumerateFrames and EnumerateFrames()
    while f do
        if not f:IsForbidden() and type(f.TopLeftCorner) == "table" then Grey(f) end
        f = EnumerateFrames(f)
    end
end

-- a window that has a row of its own: its border keeps its colour
local function Keep(border)
    if type(border) ~= "table" or keep[border] then return end
    keep[border] = true
    for _, name in ipairs(PIECES) do
        if type(border[name]) == "table" then Colour(border[name]) end
    end
end

MasterOptions_GameWindows = { Apply = function() Check("the game's windows", pcall(Apply)) end, Keep = Keep }

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() if On() then MasterOptions_GameWindows.Apply() end end)

end)
