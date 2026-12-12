-- Master Options: the settings themselves, apart from the window that shows them - the recommended setup (applied
-- once per character, again for rows added since: DEFAULTS_VERSION and each row's since), the per-character choices
-- kept the same on every character, and which rows and choices are available with the addons loaded.
-- (The window's RefreshAll, from Window.lua after this file, is looked up when it's called: MO.RefreshAll.)

local _, MO = ...
local Loaded, OPTIONS = MO.Loaded, MO.OPTIONS
local SeedShared -- (below: copies this character's per-character choices to the account)

local Available, ChoiceWorks -- (below)

-- Recommended setup, applied once per character on first load (and by the button).
-- Skips anything whose addon isn't loaded; returns how many rows it set.
-- An option's recommended value: a value, or a function (a choice that depends on what's installed, such as
-- Pawn when it is there and GearMatic when it isn't)
local function RecOf(opt)
    if type(opt.rec) == "function" then return opt.rec() end
    return opt.rec
end

local DEFAULTS_VERSION = 77
local Remember -- set below
-- after: only options added after this defaults version. accountAfter: the same for the rows that aren't this character's
-- own (scope "character") - the newest version any character had them at, so a new character, or one not played for a
-- while, doesn't set back what you chose for all of them. A row's conflictSince: from that version on it sees a doubling it
-- missed before - set once more, but only where it's doubled up (a choice you made stays)
local function ApplyRecommended(after, manual, accountAfter)
    local n = 0
    for _, opt in ipairs(OPTIONS) do
        local from = opt.scope ~= "character" and accountAfter or after or 0
        if opt.rec ~= nil and Available(opt) and ((opt.since or 1) > from
            or ((opt.conflictSince or 0) > from and opt.get() == "Both (conflict)")) then
            local want = RecOf(opt)
            if opt.kind == "choice" and not opt.needs and want ~= "Off" and want ~= opt.off and not Loaded(want) then want = nil end
            if want ~= nil and not ChoiceWorks(opt, want) then want = nil end
            if want ~= nil and opt.get() ~= want then
                local ok = pcall(opt.set, want, not manual) -- (2nd: at a login, not your pick)
                if ok then
                    n = n + 1
                    if opt.reload then MO.needsReload = true end
                    if manual and Remember then Remember(opt) end
                end
            end
        end
    end
    MO.RefreshAll()
    return n
end

-- Per-character rows kept the same on every character (MasterOptionsDB.shared[label] = value)
local function SharedStore()
    MasterOptionsDB.shared = MasterOptionsDB.shared or {}
    return MasterOptionsDB.shared
end
-- the account's choice this character last had: "Mixed" after that is your own doing (one addon's skin changed in that
-- addon), and isn't set back at every login
local function Had(label, value)
    local all = type(MasterOptionsDB.sharedHad) == "table" and MasterOptionsDB.sharedHad or {}
    MasterOptionsDB.sharedHad = all
    local k = MasterOptions_Shared.CharacterKey()
    all[k] = type(all[k]) == "table" and all[k] or {}
    if value ~= nil then all[k][label] = value end
    return all[k][label]
end
Remember = function(opt) -- after the player changed a row: keep it for the account
    if MasterOptionsDB and MasterOptionsDB.seedPending then
        MasterOptionsDB.seedPending = nil
        SeedShared()
    end
    if not (MasterOptionsDB and MasterOptionsDB.syncChars) then return end
    -- (a preset and its rows - opt.preset, the preset's label - move each other: kept together, so an older choice of one
    -- doesn't undo the other at the next login)
    local preset = opt.preset or opt.label
    for _, o in ipairs(OPTIONS) do
        if o.scope and (o == opt or o.label == preset or o.preset == preset) and Available(o) then
            local ok, v = pcall(o.get)
            if ok and v ~= nil and v ~= "Both (conflict)" and v ~= "Mixed" then SharedStore()[o.label] = v; Had(o.label, v) end
        end
    end
end
SeedShared = function(onlyMissing)
    local store = SharedStore()
    for _, opt in ipairs(OPTIONS) do
        -- (a preset's rows aren't started from a character the kept preset may not have reached yet: from your first pick)
        if opt.scope and Available(opt) and not (onlyMissing and (store[opt.label] ~= nil or opt.preset)) then
            local ok, v = pcall(opt.get)
            if ok and v ~= nil and v ~= "Both (conflict)" and v ~= "Mixed" then store[opt.label] = v end
        end
    end
end
-- at login: make this character match the account's choices; returns how many rows changed
local function ApplyShared()
    if not (MasterOptionsDB and MasterOptionsDB.syncChars) then return 0 end
    if MasterOptionsDB.seedPending then
        MasterOptionsDB.seedPending = nil
        SeedShared() -- just turned on: this character (after its recommended setup) is the template
        return 0
    end
    local store, n = SharedStore(), 0
    for _, opt in ipairs(OPTIONS) do -- (a choice kept under its old name)
        local new = opt.renamed and opt.renamed[store[opt.label]]
        if new then
            if Had(opt.label) == store[opt.label] then Had(opt.label, new) end
            store[opt.label] = new
        end
    end
    SeedShared(true) -- rows added since: start from this character
    for _, opt in ipairs(OPTIONS) do
        local want = opt.scope and store[opt.label]
        if want ~= nil and Available(opt) and ChoiceWorks(opt, want) then
            local ok, cur = pcall(opt.get)
            if ok and cur ~= want and not (cur == "Mixed" and Had(opt.label) == want) and pcall(opt.set, want, true) then
                local okNow, now = pcall(opt.get)
                if okNow and now ~= cur then
                    n = n + 1
                    if opt.reload then MO.needsReload = true end
                end
            end
            Had(opt.label, want)
        end
    end
    if n > 0 then MO.RefreshAll() end
    return n
end

function Available(opt)
    if type(opt.needs_any) == "table" then -- (any one of these addons is enough)
        local any = false
        for _, n in ipairs(opt.needs_any) do if Loaded(n) then any = true break end end
        if not any then return false end
    end
    if type(opt.needs) == "table" then
        for _, n in ipairs(opt.needs) do if not Loaded(n) then return false end end
    elseif opt.needs and not Loaded(opt.needs) then
        return false
    end
    -- (a choice row that names the addons it needs: those decide, not whether its choices are addons' names)
    if opt.kind == "choice" and (opt.needs or opt.needs_any) then return true end
    if opt.kind == "choice" then
        for _, c in ipairs(opt.choices) do
            if c ~= "Off" and Loaded(c) then return true end
        end
        return false
    end
    return true
end

-- can this choice do anything here? A row's choiceNeeds[choice]: the addon (or module) it needs, a list of them, or a function
function ChoiceWorks(opt, c)
    local need = opt.choiceNeeds and opt.choiceNeeds[c]
    if need == nil then return true end
    if type(need) == "function" then return need() and true or false end
    for _, n in ipairs(type(need) == "table" and need or { need }) do if not Loaded(n) then return false end end
    return true
end

-- a choice offered in the row's menu: "Off", or not an addon's name, or an addon that's loaded (a needs_any row's
-- own addons: only those loaded; its other choices - "All", "Dungeon Journal" - always)
local function ChoiceShown(opt, c)
    if not ChoiceWorks(opt, c) then return false end
    if c == "Off" or c == opt.off or opt.needs or Loaded(c) then return true end
    if type(opt.needs_any) == "table" then
        for _, n in ipairs(opt.needs_any) do if n == c then return false end end
        return true
    end
    return false
end


-- for the files after this one
MO.ApplyRecommended = ApplyRecommended
MO.ApplyShared = ApplyShared
MO.Available = Available
MO.ChoiceShown = ChoiceShown
MO.ChoiceWorks = ChoiceWorks
MO.DEFAULTS_VERSION = DEFAULTS_VERSION
MO.RecOf = RecOf
MO.Remember = Remember
