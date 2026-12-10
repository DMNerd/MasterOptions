-- Master Options module: runs always (needs no other addon).
MasterOptions_Module("MinimapButtons", {}, function(ADDON)

-- One frame for every addon's minimap button (Style > Minimap button style).
--
-- Problem: most addons' buttons come from LibDBIcon (an 18 px icon in a 50 px ring), but some are hand-made (17 or 24 px
-- in a 53 px ring), square icons sit in the round hole with gaps at the sides, and BetterBlizzFrames tints the rings
-- that exist when it looks, not the ones made later.
--
-- Fix: the same ring, the icon on the ring's middle and cut round. The picture stays each addon's own, and so do its
-- clicks, tooltip, dragging and place (OpenMap_MiniMap's layout). Nothing is replaced: sizes, anchors and colours are
-- kept as they were, and put back with "Each addon's own". Changes at once.

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON)

local MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local RING_FILE, BACK_FILE = 136430, 136467 -- (MiniMap-TrackingBorder, UI-Minimap-Background)
local RING = 50              -- LibDBIcon's ring
local X, Y = 15.8, -15.4     -- the middle of its hole, from the button's top left (the art isn't centred in its file)
local HOLE = 22              -- a little over the hole: the icon's edge lies under the ring
local FILL, CUTOUT = 22, 18  -- an icon that fills the hole; a figure with nothing round it, whole inside the ring

-- art that is a figure on nothing, or has a ring of its own: by LibDBIcon name
local CUTOUTS = { MasterOptions = true, GearMatic = true, Questie = true, Details = true }
-- buttons not made by LibDBIcon: by frame name; crop: the part of the file the art covers, where it has an empty margin
local HAND_MADE = {
    CheapUpgradesMinimapButton = {},
    OpenMapMinimapButton = {},
    SparklesMinimapButton = { crop = { 0.11, 0.89, 0.11, 0.89 } },
}

local styled = {} -- button -> its parts, and how they were

local function On() return not (MasterOptionsDB and MasterOptionsDB.buttonStyle == "own") end

local function Lib()
    local stub = _G.LibStub
    local ok, lib = false, nil
    if stub then ok, lib = pcall(stub, "LibDBIcon-1.0", true) end
    return ok and type(lib) == "table" and lib or nil
end

local function IsFile(texture, id, path)
    return texture == id or (type(texture) == "string" and (texture == tostring(id) or texture:lower():find(path, 1, true) ~= nil))
end

-- the button's ring, dark background and icon
local function Parts(button)
    local ring, back, other
    local light = button.GetHighlightTexture and button:GetHighlightTexture()
    for _, r in ipairs({ button:GetRegions() }) do
        if r ~= light and r:IsObjectType("Texture") then
            local file = r:GetTexture()
            if IsFile(file, RING_FILE, "minimap-trackingborder") then ring = ring or r
            elseif IsFile(file, BACK_FILE, "ui-minimap-background") then back = back or r
            else other = other or r end
        end
    end
    return ring, back, button.icon or other
end

local function Keep(region)
    local was = { region = region, w = region:GetWidth(), h = region:GetHeight(), points = {} }
    for i = 1, region:GetNumPoints() do was.points[i] = { region:GetPoint(i) } end
    return was
end

local function PutBack(was)
    local region = was.region
    region:ClearAllPoints()
    -- (no frame given: the button - an empty one would mean the screen)
    for _, p in ipairs(was.points) do region:SetPoint(p[1], p[2] or region:GetParent(), p[3], p[4], p[5]) end
    region:SetSize(was.w, was.h)
end

local function Centre(region, button, size)
    region:ClearAllPoints()
    region:SetPoint("CENTER", button, "TOPLEFT", X, Y)
    region:SetSize(size, size)
end

-- The rings' own gold on OpenMap_MiniMap's map. Without it, or with BetterBlizzFrames' dark mode on the minimap, their
-- colour is BetterBlizzFrames' to say
local function OwnGold()
    local b = _G.BetterBlizzFramesDB
    if type(b) == "table" and b.darkModeUi and b.darkModeMinimap then return false end
    return S.OpenMapMiniMapProfile() ~= nil
end

local function Gold(s)
    if not OwnGold() then return end
    if not s.colour then s.colour = { s.ring.region:GetVertexColor() }; s.grey = s.ring.region:IsDesaturated() end
    s.ring.region:SetDesaturated(false)
    s.ring.region:SetVertexColor(1, 1, 1)
end

-- (Dungeon Journal's RPG mode lays a paler copy over its icon, made when that's first on: cut round too)
local function MaskPale(button, s)
    local pale = button.fdjWhite
    if s.on and s.mask and pale and not s.pale then
        pale:AddMaskTexture(s.mask)
        s.pale = pale
    end
end

local function Style(button, size, crop)
    local s = styled[button]
    if not s then
        local ring, back, icon = Parts(button)
        if not (ring and icon) then return end -- (no ring: a look of its own, left alone)
        s = { ring = Keep(ring), back = back and Keep(back), icon = Keep(icon) }
        if crop then s.coords = { icon:GetTexCoord() } end
        if button.CreateMaskTexture and icon.AddMaskTexture then
            s.mask = button:CreateMaskTexture()
            s.mask:SetTexture(MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            Centre(s.mask, button, HOLE)
        end
        styled[button] = s
        if button == _G.LibDBIcon10_ForeverDungeonJournal and icon.SetDesaturated then
            hooksecurefunc(icon, "SetDesaturated", function()
                C_Timer.After(0, function() Check("Dungeon Journal's minimap icon", pcall(MaskPale, button, s)) end)
            end)
        end
    end
    local ring, icon = s.ring.region, s.icon.region
    ring:ClearAllPoints()
    ring:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
    ring:SetSize(RING, RING)
    if s.back then Centre(s.back.region, button, HOLE) end
    Centre(icon, button, size)
    if crop then icon:SetTexCoord(crop[1], crop[2], crop[3], crop[4]) end
    if s.mask and not s.on then icon:AddMaskTexture(s.mask) end
    s.on = true
    MaskPale(button, s)
    Gold(s)
end

local function Restore(s)
    if not s.on then return end
    s.on = false
    PutBack(s.ring)
    PutBack(s.icon)
    if s.back then PutBack(s.back) end
    if s.coords then s.icon.region:SetTexCoord(unpack(s.coords)) end
    if s.mask then s.icon.region:RemoveMaskTexture(s.mask) end
    if s.pale then s.pale:RemoveMaskTexture(s.mask); s.pale = nil end
    if s.colour then
        s.ring.region:SetDesaturated(s.grey and true or false)
        s.ring.region:SetVertexColor(unpack(s.colour))
        s.colour, s.grey = nil, nil
    end
end

local function Apply()
    if not On() then
        for _, s in pairs(styled) do Restore(s) end
        return
    end
    local lib = Lib()
    if lib and lib.GetButtonList and lib.GetMinimapButton then
        for _, name in ipairs(lib:GetButtonList()) do
            local button = lib:GetMinimapButton(name)
            -- (one button that can't be styled doesn't stop the rest)
            if button then Check("the minimap button of " .. tostring(name), pcall(Style, button, CUTOUTS[name] and CUTOUT or FILL)) end
        end
    end
    for name, art in pairs(HAND_MADE) do
        local button = _G[name]
        if type(button) == "table" then Check("the minimap button " .. name, pcall(Style, button, FILL, art.crop)) end
    end
end
local function ApplyNow() Check("the minimap buttons", pcall(Apply)) end
local ApplySoon = S.Debounce(ApplyNow, 0.1)

-- a hand-made button switched on in its addon's options later: nothing tells, so looked for as the mouse comes to the map
local function LookForNew()
    if not On() then return end
    for name in pairs(HAND_MADE) do
        if type(_G[name]) == "table" and not styled[_G[name]] then return ApplyNow() end
    end
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
    local lib = Lib()
    if lib and type(lib.RegisterCallback) == "function" then
        lib.RegisterCallback(ADDON, "LibDBIcon_IconCreated", function() ApplySoon() end)
    end
    -- BetterBlizzFrames tints the rings again after some of its settings
    local bbf = _G.BBF
    if type(bbf) == "table" and type(bbf.TintForeverMinimap) == "function" then
        hooksecurefunc(bbf, "TintForeverMinimap", function() ApplySoon() end)
    end
    if Minimap and Minimap.HookScript then Minimap:HookScript("OnEnter", LookForNew) end
    -- (after the addons that make their button at login too)
    C_Timer.After(1, ApplyNow)
end)

MasterOptions_MinimapButtons = { Apply = ApplyNow }
end)
