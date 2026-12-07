-- Master Options module: runs when What's Training (WhatsTraining) and GearMatic are loaded.
MasterOptions_Module("WhatsTraining_SpecIgnore", { "WhatsTraining", "GearMatic" }, function(ADDON)

-- What's Training -> an ignore list for each of your specs.
--
-- What's Training's ignore list (right-click a spell: Ignore) takes a spell off its lists, its Available total,
-- Master Options' "Everything left" and the "something to train" chat line - the spells your spec doesn't need.
-- But it's one list per character, and a Combat rogue and a Subtlety rogue skip different spells. This keeps one
-- for each spec: when your spec changes (GearMatic's spec, from your talents - the one Pawn and CheapUpgrades
-- follow), the class spells you ignored are saved for the spec you left, and the list you kept for the new spec
-- comes back. The first time in a spec it starts from what you have. Only this class's spells are switched
-- (What's Training's class catalog, WT_API.GetCatalog); ignored recipes stay as they are.
-- Written through What's Training's own ignore store (FusionIgnoreStore-1.0, the library it reads and redraws
-- from), so its pages, its total and its callbacks follow at once.
-- Saved: MasterOptionsDB.wtSpecIgnores[character] = { spec = tab, lists = { [tab] = { [spellID] = true } } }

local _, Check = MasterOptions_Shared.ErrorReporters(ADDON)

local SPEC_NAMES = {
    WARRIOR = { "Arms", "Fury", "Protection" }, PALADIN = { "Holy", "Protection", "Retribution" },
    HUNTER = { "Beast Mastery", "Marksmanship", "Survival" }, ROGUE = { "Assassination", "Combat", "Subtlety" },
    PRIEST = { "Discipline", "Holy", "Shadow" }, SHAMAN = { "Elemental", "Enhancement", "Restoration" },
    MAGE = { "Arcane", "Fire", "Frost" }, WARLOCK = { "Affliction", "Demonology", "Destruction" },
    DRUID = { "Balance", "Feral", "Restoration" },
}

local function Store()
    local lib = LibStub and LibStub("FusionIgnoreStore-1.0", true)
    if type(lib) == "table" and type(lib.ignored) == "table" and type(lib.UpdateMany) == "function" then return lib end
end

-- GearMatic's spec: the talent tab (1-3), or nil while it can't tell yet
local function Spec()
    local gm = _G.GearMatic
    local si = type(gm) == "table" and gm.ScaleImport
    if not (si and type(si.GetActiveSpecIndex) == "function") then return nil end
    local ok, tab = pcall(si.GetActiveSpecIndex)
    return ok and type(tab) == "number" and tab or nil
end

local function SpecName(tab)
    local _, class = UnitClass("player")
    return (SPEC_NAMES[class] and SPEC_NAMES[class][tab]) or ("spec " .. tab)
end

-- this class's spells and tomes (What's Training's catalog): id -> true
local function ClassIDs()
    local api = _G.WT_API
    if type(api) ~= "table" or type(api.GetCatalog) ~= "function" then return nil end
    local _, class = UnitClass("player")
    local ok, list = pcall(api.GetCatalog, class)
    if not ok or type(list) ~= "table" then return nil end
    local ids = {}
    for _, e in ipairs(list) do if e.id ~= nil then ids[e.id] = true end end
    return ids
end

local function Saved()
    MasterOptionsDB = MasterOptionsDB or {}
    MasterOptionsDB.wtSpecIgnores = MasterOptionsDB.wtSpecIgnores or {}
    local key = MasterOptions_Shared.CharacterKey()
    local mine = MasterOptionsDB.wtSpecIgnores[key] or { lists = {} }
    mine.lists = mine.lists or {}
    MasterOptionsDB.wtSpecIgnores[key] = mine
    return mine
end

-- the class spells ignored now: id -> true
local function IgnoredNow(lib, ids)
    local out = {}
    for id, on in pairs(lib.ignored) do if on == true and ids[id] then out[id] = true end end
    return out
end

local function Count(set) local n = 0; for _ in pairs(set) do n = n + 1 end; return n end

-- your spec changed (or the first look): keep the old spec's list, bring back the new one's
local busy = false
local function Switch()
    if busy then return end
    local lib, ids, tab = Store(), ClassIDs(), Spec()
    local api = _G.WT_API
    if not (lib and ids and tab) or (type(api.IsReady) == "function" and not api.IsReady()) then return end
    local mine = Saved()
    local now = IgnoredNow(lib, ids)
    if mine.spec == tab then mine.lists[tab] = now; return end -- (same spec: just keep its list current)
    if mine.spec then mine.lists[mine.spec] = now end
    local first = mine.spec == nil
    mine.spec = tab
    local want = mine.lists[tab]
    if not want then mine.lists[tab] = now; return end -- (first time in this spec: it starts from what you have)
    local add, remove = {}, {}
    for id in pairs(want) do if not now[id] and ids[id] then add[#add + 1] = id end end
    for id in pairs(now) do if not want[id] then remove[#remove + 1] = id end end
    busy = true -- (What's Training's IgnoredChanged comes back mid-way: not taken for your own change)
    local ok, err = pcall(function()
        if #add > 0 then lib:UpdateMany(add, true) end
        if #remove > 0 then lib:UpdateMany(remove, false) end
    end)
    busy = false
    if not ok then error(err, 0) end
    if not first and (#add > 0 or #remove > 0) then
        print(("|cff4da6ffMaster Options|r: What's Training now ignores your %s spells (%d)."):format(SpecName(tab), Count(want)))
    end
end
local function SwitchNow() Check("switching What's Training's ignore list", pcall(Switch)) end

local waiting = false
local function SwitchSoon() -- (after GearMatic has read the new talents)
    if waiting then return end
    waiting = true
    C_Timer.After(1, function() waiting = false; SwitchNow() end)
end

local api = _G.WT_API
if type(api) == "table" and type(api.RegisterCallback) == "function" and type(api.Event) == "table" then
    for _, e in ipairs({ "READY", "IGNORED_CHANGED" }) do
        if api.Event[e] then pcall(api.RegisterCallback, ADDON .. "SpecIgnore", api.Event[e], SwitchNow) end
    end
end
local f = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE", "TRAIT_CONFIG_UPDATED",
    "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_LOGOUT" }) do
    pcall(f.RegisterEvent, f, e)
end
f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGOUT" then SwitchNow() else SwitchSoon() end
    if event == "ACTIVE_TALENT_GROUP_CHANGED" then C_Timer.After(4, SwitchNow) end -- (should GearMatic still have had the old spec)
end)

MasterOptions_WhatsTrainingSpecIgnore = { Switch = Switch, Spec = Spec, SpecName = SpecName } -- (for the tests)

end)
