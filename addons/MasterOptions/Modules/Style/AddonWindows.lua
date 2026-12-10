-- Master Options module: runs always (needs no other addon; does something only for those below).
MasterOptions_Module("AddonWindows", {}, function(ADDON)

-- Classic grey for addons that draw their own windows and have no skin setting (Style > Addon windows;
-- MasterOptionsDB.addonWindows = "classic").
--
-- Problem: Dungeon Journal, Crafter's Journal, the flight map (STBU_OpenMapFlightmap), Forever Fishing and Sparkles paint their
-- windows' borders gold and bronze and their backgrounds brown themselves, so WoW classic stopped at them.
--
-- Fix: every colour they give a border (and, where it's set below, a background) turned into the grey of the same
-- brightness, as they set it - a selected or pointed-at row stays brighter than the rest. Forever Fishing's bronze edge
-- and parchment are its own pictures: those lose their colour, as do its fishing bar's gold border and its dark colour
-- fills (bright ones, such as the status stripe, say something by their colour and keep it). GearMatic's windows have
-- LibMatic's copy of WoW Forever's bronze bag frame: its pieces lose their colour. Their windows are found by their names (the frame or one
-- it lies in). The colours they asked for are kept, and go back at once with "Their own". While that's picked nothing
-- is hooked or looked at.

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON)

-- windows by the start of their name. background: their backgrounds grey too (Dungeon Journal's are each dungeon's own
-- colour: only its borders). art: their own pictures that lose their colour, by a piece of the file's path
local WINDOWS = {
    { prefix = "ForeverDungeonJournal" },
    { prefix = "CraftersJournal", background = true },
    { prefix = "STBU_OpenMapFlight", background = true },
    { prefix = "ForeverFishing", background = true, art = { "foreverfishing\\media\\journal\\layout\\" }, atlas = { "questbg-parchment" },
      edges = true, colours = true },
    { prefix = "Sparkles", background = true },
}
-- the windows that exist before anything in them is coloured (looked for at a pick and at login)
local ROOTS = { "ForeverDungeonJournalFrame", "CraftersJournalMainFrame", "CraftersJournalOptionsFrame", "STBU_OpenMapFlightContainer",
    "ForeverFishingJournal", "ForeverFishingSettings", "ForeverFishingBar", "SparklesOptionsFrame" }
-- edges: the pieces of a backdrop's border, coloured art of their own (Forever Fishing's bar: the gold dialog border)
local EDGES = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge" }
-- colours: their flat colour fills (SetColorTexture) as grey, only the dark ones - backgrounds and surfaces; the bright
-- ones (a status stripe, a bar's fill, a highlight) say something by their colour and keep it
local DARK = 0.3

local function On() return MasterOptionsDB ~= nil and MasterOptionsDB.addonWindows == "classic" end

local function Grey(r, g, b, a)
    local l = 0.3 * (r or 0) + 0.59 * (g or 0) + 0.11 * (b or 0)
    return l, l, l, a
end

-- the window a frame lies in: its WINDOWS entry, or false (kept: a frame doesn't move to another window)
local windowOf = setmetatable({}, { __mode = "k" })
local function WindowOf(frame)
    local w = windowOf[frame]
    if w ~= nil then return w end
    w = false
    local f, n = frame, 0
    while f and n < 30 and not w do
        local name = f.GetName and f:GetName()
        if type(name) == "string" then
            for _, e in ipairs(WINDOWS) do
                if name:sub(1, #e.prefix) == e.prefix then w = e break end
            end
        end
        f, n = f.GetParent and f:GetParent(), n + 1
    end
    windowOf[frame] = w
    return w
end

local asked = { border = setmetatable({}, { __mode = "k" }), back = setmetatable({}, { __mode = "k" }) } -- frame -> the colour they set
local SETTER = { border = "SetBackdropBorderColor", back = "SetBackdropColor" }
local GETTER = { border = "GetBackdropBorderColor", back = "GetBackdropColor" }
local busy
local greyArt = setmetatable({}, { __mode = "k" }) -- textures we took the colour from
local function GreyArt(t)
    if type(t) == "table" and t.SetDesaturated and not greyArt[t] then t:SetDesaturated(true); greyArt[t] = true end
end
local function GreyEdges(frame)
    for _, k in ipairs(EDGES) do GreyArt(rawget(frame, k)) end
end

local function Paint(frame, kind, r, g, b, a)
    busy = true
    pcall(frame[SETTER[kind]], frame, r, g, b, a)
    busy = false
end
-- after their own call: what they asked for kept, the grey of it shown
local function Follow(kind)
    return function(frame, r, g, b, a)
        if busy or not On() or type(r) ~= "number" then return end
        local w = WindowOf(frame)
        if not w or (kind == "back" and not w.background) then return end
        asked[kind][frame] = { r, g, b, a }
        Paint(frame, kind, Grey(r, g, b, a))
        if kind == "border" and w.edges then GreyEdges(frame) end
    end
end
local followBorder, followBack = Follow("border"), Follow("back")

-- a frame made before the hook on the backdrop template: hooked on its own
local plain = {}
local hookedFrame = setmetatable({}, { __mode = "k" })
local function HookFrame(f)
    if hookedFrame[f] then return end
    hookedFrame[f] = true
    if plain.border and rawget(f, SETTER.border) == plain.border then hooksecurefunc(f, SETTER.border, followBorder) end
    if plain.back and rawget(f, SETTER.back) == plain.back then hooksecurefunc(f, SETTER.back, followBack) end
end

local function IsArt(w, t)
    local file = t.GetTexture and t:GetTexture()
    if type(file) == "string" then
        file = file:lower()
        for _, p in ipairs(w.art or {}) do if file:find(p, 1, true) then return true end end
    end
    local atlas = t.GetAtlas and t:GetAtlas()
    if type(atlas) == "string" then
        atlas = atlas:lower()
        for _, p in ipairs(w.atlas or {}) do if atlas == p then return true end end
    end
    return false
end

-- a frame's colour as it is now: grey unless it's the grey we painted (changed some other way - SetBackdrop: theirs again)
local function Take(f, kind)
    local r, g, b, a = f[GETTER[kind]](f)
    if type(r) ~= "number" then return end
    local was = asked[kind][f]
    if was then
        local gr = Grey(was[1], was[2], was[3])
        if math.abs(r - gr) < 0.002 and math.abs(g - gr) < 0.002 and math.abs(b - gr) < 0.002 then return end
    end
    asked[kind][f] = { r, g, b, a }
    Paint(f, kind, Grey(r, g, b, a))
end

-- a window and everything in it, as it is now
local function Sweep(f, w, depth)
    if depth > 40 or (f.IsForbidden and f:IsForbidden()) then return end
    if f[GETTER.border] then
        HookFrame(f)
        Take(f, "border")
        if w.edges then GreyEdges(f) end
        if w.background then Take(f, "back") end
    end
    if w.art or w.atlas then
        for _, t in ipairs({ f:GetRegions() }) do
            if type(t) == "table" and t.SetDesaturated and not greyArt[t] and IsArt(w, t) then GreyArt(t) end
        end
    end
    for _, c in ipairs({ f:GetChildren() }) do Sweep(c, w, depth + 1) end
end

local shownHooked = setmetatable({}, { __mode = "k" })
local function SweepRoot(root)
    local w = WindowOf(root)
    if not w then return end
    if not shownHooked[root] and root.HookScript then
        shownHooked[root] = true
        -- (pages built as it's opened)
        root:HookScript("OnShow", function(self) if On() then Check("an addon's window", pcall(Sweep, self, w, 0)) end end)
    end
    Sweep(root, w, 0)
end

-- flat colour fills: hooked on every texture (their metatable), so the fills a window is made with are seen too - put
-- in place as Master Options' saved settings are read, before the addons build their windows at login
local fills = setmetatable({}, { __mode = "k" }) -- texture -> the colour they set
local fillsHooked
local function Fill(t, r, g, b, a)
    if busy or not On() or type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then return end
    local parent = t.GetParent and t:GetParent()
    local w = parent and WindowOf(parent)
    if not w or not w.colours then return end
    fills[t] = { r, g, b, a }
    if 0.3 * r + 0.59 * g + 0.11 * b >= DARK then return end
    busy = true
    pcall(t.SetColorTexture, t, Grey(r, g, b, a))
    busy = false
end
local function HookFills()
    if fillsHooked or not UIParent or not UIParent.CreateTexture then return end
    local mt = getmetatable(UIParent:CreateTexture())
    local api = type(mt) == "table" and mt.__index
    if type(api) ~= "table" or type(api.SetColorTexture) ~= "function" then return end
    fillsHooked = true
    hooksecurefunc(api, "SetColorTexture", Fill)
end

-- LibMatic's bag window border (GearMatic's windows, WoW Forever's bronze backpack frame drawn by the library): its
-- eight pieces without their colour, on every window it borders
local function GreyBag(frame)
    local border = type(frame) == "table" and rawget(frame, "bagBorder")
    if type(border) ~= "table" or type(border.pieces) ~= "table" then return end
    for _, t in pairs(border.pieces) do GreyArt(t) end
end
-- FarmLog's folded bar (no name: known by its own fields), in the gold dialog border: its border pieces without colour.
-- (Its windows are the game's portrait frames: Style > Game windows.)
local function IsFarmBar(f)
    return rawget(f, "clock") ~= nil and rawget(f, "perHour") ~= nil and rawget(f, "expandButton") ~= nil
        and rawget(f, "TopLeftCorner") ~= nil
end
local farmBar
local function GreyFarmBar(f)
    farmBar = f
    GreyEdges(f)
end
local bagHooked, farmHooked
local function HookBags()
    local stub = _G.LibStub
    local lib = stub and stub.GetLibrary and stub:GetLibrary("LibMatic-UI-1.0", true)
    if not bagHooked and type(lib) == "table" and type(lib.BagBorder) == "function" then
        bagHooked = true
        hooksecurefunc(lib, "BagBorder", function(_, frame) if On() then Check("a bag window's border", pcall(GreyBag, frame)) end end)
    end
    local farm = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("FarmLog")
    if farmBar then GreyEdges(farmBar) end -- (found before: grey again after "Their own")
    local f = EnumerateFrames and EnumerateFrames()
    while f do
        if not (f.IsForbidden and f:IsForbidden()) then
            if rawget(f, "bagBorder") then GreyBag(f)
            elseif farm and not farmBar and IsFarmBar(f) then GreyFarmBar(f) end
        end
        f = EnumerateFrames(f)
    end
    -- (the bar is made the first time it's folded: its OnShow, set as it's made, looked for once after)
    local mixin = _G.BackdropTemplateMixin
    if farm and not farmBar and not farmHooked and type(mixin) == "table" and type(mixin.SetBackdrop) == "function" then
        farmHooked = true
        hooksecurefunc(mixin, "SetBackdrop", function(frame, backdrop)
            if farmBar or not On() or type(backdrop) ~= "table" or backdrop.edgeFile ~= "Interface\\DialogFrame\\UI-DialogBox-Border" then return end
            C_Timer.After(0, function()
                if not farmBar and On() and IsFarmBar(frame) then Check("FarmLog's bar", pcall(GreyFarmBar, frame)) end
            end)
        end)
    end
end

local hooked
local function Apply()
    if not On() then
        for kind, list in pairs(asked) do
            local frames = {}
            for f, c in pairs(list) do frames[#frames + 1] = { f, c } end
            for _, fc in ipairs(frames) do list[fc[1]] = nil; Paint(fc[1], kind, fc[2][1], fc[2][2], fc[2][3], fc[2][4]) end
        end
        local art = {}
        for t in pairs(greyArt) do art[#art + 1] = t end
        for _, t in ipairs(art) do greyArt[t] = nil; t:SetDesaturated(false) end
        local list = {}
        for t, c in pairs(fills) do list[#list + 1] = { t, c } end
        busy = true
        for _, tc in ipairs(list) do fills[tc[1]] = nil; pcall(tc[1].SetColorTexture, tc[1], unpack(tc[2])) end
        busy = false
        return
    end
    HookFills()
    HookBags()
    local mixin = _G.BackdropTemplateMixin
    if not hooked and type(mixin) == "table" then
        hooked = true
        plain.border, plain.back = mixin[SETTER.border], mixin[SETTER.back]
        -- (frames made from now on get these; a frame of one of the windows found this way: its window looked over)
        hooksecurefunc(mixin, SETTER.border, function(frame, ...)
            local fresh = windowOf[frame] == nil
            followBorder(frame, ...)
            if fresh and WindowOf(frame) then
                local f = frame
                while f:GetParent() and WindowOf(f:GetParent()) do f = f:GetParent() end
                if not shownHooked[f] then Check("an addon's window", pcall(SweepRoot, f)) end
            end
        end)
        hooksecurefunc(mixin, SETTER.back, followBack)
    end
    for _, name in ipairs(ROOTS) do
        local root = _G[name]
        if type(root) == "table" and root.GetChildren then SweepRoot(root) end
    end
end

MasterOptions_AddonWindows = { Apply = function() Check("addons' windows", pcall(Apply)) end }

-- (modules start as our saved settings are read: the fills hooked now, before the addons build their windows at login)
if On() then Check("addons' windows", pcall(HookFills)) end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() if On() then MasterOptions_AddonWindows.Apply() end end)

end)
