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
-- and parchment are its own pictures: those lose their colour. Their windows are found by their names (the frame or one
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
    { prefix = "ForeverFishing", background = true, art = { "foreverfishing\\media\\journal\\layout\\" }, atlas = { "questbg-parchment" } },
    { prefix = "Sparkles", background = true },
}
-- the windows that exist before anything in them is coloured (looked for at a pick and at login)
local ROOTS = { "ForeverDungeonJournalFrame", "CraftersJournalMainFrame", "CraftersJournalOptionsFrame", "STBU_OpenMapFlightContainer",
    "ForeverFishingJournal", "ForeverFishingSettings", "SparklesOptionsFrame" }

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

local greyArt = setmetatable({}, { __mode = "k" })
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
        if w.background then Take(f, "back") end
    end
    if w.art or w.atlas then
        for _, t in ipairs({ f:GetRegions() }) do
            if type(t) == "table" and t.SetDesaturated and not greyArt[t] and IsArt(w, t) then
                t:SetDesaturated(true)
                greyArt[t] = true
            end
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
        return
    end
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

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() if On() then MasterOptions_AddonWindows.Apply() end end)

end)
