-- Master Options module: runs when LFG Forever (LFGForever) and Dungeon Journal (ForeverDungeonJournal) are loaded.
MasterOptions_Module("LFGForever_Upgrades", { "LFGForever", "ForeverDungeonJournal" }, function(ADDON)

-- LFG Forever -> how many upgrades for you each group's dungeon drops.
--
-- LFG Forever lists the groups looking for players, each with its dungeon. This adds "3 upgrades" (", best in
-- slot" when one is) at the end of the dungeon's line - after LFG Forever's own zone and playstyle - counted as on
-- Dungeon Journal's dungeon cards (DungeonJournal_Upgrades: an upgrade for you, by the same judge as the rest of
-- Master Options; a dungeon Dungeon Journal's RPG mode still locks isn't counted). A group for several dungeons
-- counts them together. With an off-spec (Upgrades > Your off-spec), "2 for Resto" in blue: what's an upgrade for that
-- spec only. Nothing when there's no upgrade, or for raids (Dungeon Journal has their dungeon loot, not
-- the raid versions').
-- The group finder's dungeons, by activity ID (MasterOptions_Shared.DJ_ACTIVITY_NAMES), to Dungeon Journal's names;
-- one it doesn't know is matched by name. Each row's dungeon line is LFG Forever's
-- (row.ActivityName, set after its zone and playstyle): the count is redrawn whenever it is. LFG Forever is only read.

local _, Check = MasterOptions_Shared.ErrorReporters(ADDON)

local DJ_NAMES = MasterOptions_Shared.DJ_ACTIVITY_NAMES
local RAIDS = { [114] = true } -- (the group finder's raid category: not counted)

local Norm = MasterOptions_Shared.DungeonNameKey

-- Dungeon Journal's name for a group finder activity, or nil
local byName -- Norm(Dungeon Journal name) -> name
local function DJName(activityID)
    if DJ_NAMES[activityID] then return DJ_NAMES[activityID] end
    local ok, info = pcall(C_LFGList.GetActivityInfoTable, activityID)
    if not ok or type(info) ~= "table" or RAIDS[info.categoryID] then return nil end
    local db = _G.ForeverDungeonJournal_NS and _G.ForeverDungeonJournal_NS.DB
    if type(db) ~= "table" then return nil end
    if not byName then
        byName = {}
        for name in pairs(db) do if type(name) == "string" then byName[Norm(name)] = name end end
    end
    return byName[Norm(info.fullName)] or byName[Norm(info.shortName)]
end

-- the count's text for a group (search result), "" for none; second: some loot not judged yet
local function Text(resultID)
    local api = _G.MasterOptions_DungeonJournalUpgrades
    if not (api and resultID and C_LFGList and C_LFGList.GetSearchResultInfo) then return "" end
    local ok, info = pcall(C_LFGList.GetSearchResultInfo, resultID)
    if not ok or type(info) ~= "table" then return "" end
    local ids = info.activityIDs
    if type(ids) ~= "table" then return "" end -- (unreadable in lockdown: nothing said)
    local names, seen = {}, {}
    for _, id in ipairs(ids) do
        local n = type(id) == "number" and DJName(id)
        if n and not seen[n] then seen[n] = true; names[#names + 1] = n end
    end
    if #names == 0 then return "" end
    local n, skull, pending, off = api.Count(names)
    local parts = {}
    if n and n > 0 then parts[1] = ("|cff1eff00%d upgrade%s%s|r"):format(n, n == 1 and "" or "s", skull and ", best in slot" or "") end
    if n and (off or 0) > 0 then
        parts[#parts + 1] = ("|cff66ccff%d for %s|r"):format(off, MasterOptions_Shared.OffSpecShort() or "your off-spec")
    end
    return table.concat(parts, ", "), pending
end

local labels = setmetatable({}, { __mode = "k" }) -- row -> its count
local retries, waiting = 0, false -- (one look a second for all rows, ten at most)
local Refresh

local function Paint(row)
    local l = labels[row]
    if not l then
        l = row:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        if l.SetWordWrap then l:SetWordWrap(false) end
        labels[row] = l
    end
    local text, pending = Text(row.resultID)
    -- at the end of the dungeon's line: after LFG Forever's playstyle, else its zone, else the dungeon
    local after = row.ActivityName
    for _, k in ipairs({ "LFGFZone", "LFGFPlaystyle" }) do
        local r = row[k]
        if type(r) == "table" and r.IsShown and r:IsShown() and r.GetText and (r:GetText() or "") ~= "" then after = r end
    end
    l:ClearAllPoints()
    l:SetPoint("BOTTOMLEFT", after, "BOTTOMRIGHT", 6, 0)
    l:SetText(text)
    if pending and not waiting and retries < 10 and C_Timer and C_Timer.After then
        retries, waiting = retries + 1, true
        C_Timer.After(1, function() waiting = false; Refresh() end)
    end
end

-- LFG Forever's rows: frames in its window with a dungeon line and a search result (pooled: found again each time)
local hooked = setmetatable({}, { __mode = "k" })
local function Rows(frame, out, depth)
    if depth > 8 or type(frame) ~= "table" or type(frame.GetChildren) ~= "function" then return out end
    for _, child in ipairs({ frame:GetChildren() }) do
        if type(child) == "table" and type(child.ActivityName) == "table" then
            out[#out + 1] = child
        else
            Rows(child, out, depth + 1)
        end
    end
    return out
end

function Refresh()
    local window = _G.LFGForeverFrame
    if type(window) ~= "table" or (window.IsShown and not window:IsShown()) then return end
    for _, row in ipairs(Rows(window, {}, 0)) do
        local fs = row.ActivityName
        if not hooked[fs] and type(fs.SetText) == "function" then
            hooked[fs] = true
            local function Again() Check("counting a group's upgrades", pcall(Paint, row)) end
            hooksecurefunc(fs, "SetText", Again)
            if type(fs.SetFormattedText) == "function" then hooksecurefunc(fs, "SetFormattedText", Again) end
        end
        if row.IsShown and row:IsShown() then Check("counting a group's upgrades", pcall(Paint, row)) end
    end
end

local soon = false -- (results update in bursts: one look for each; a row drawn anew is marked as it is, above)
local function RefreshSoon()
    retries = 0
    if not (C_Timer and C_Timer.After) then return Refresh() end
    if soon then return end
    soon = true
    C_Timer.After(0.2, function() soon = false; Refresh() end)
end

MasterOptions_Shared.OnGearVerdicts(RefreshSoon) -- (GearMatic's verdicts come in a few items a frame)

local windowHooked = false
local function HookWindow()
    local window = _G.LFGForeverFrame
    if windowHooked or type(window) ~= "table" or type(window.HookScript) ~= "function" then return end
    windowHooked = true
    window:HookScript("OnShow", RefreshSoon)
end

local f = CreateFrame("Frame")
for _, e in ipairs({ "LFG_LIST_SEARCH_RESULTS_RECEIVED", "LFG_LIST_SEARCH_RESULT_UPDATED", "PLAYER_EQUIPMENT_CHANGED",
    "PLAYER_ENTERING_WORLD" }) do
    pcall(f.RegisterEvent, f, e)
end
f:SetScript("OnEvent", function() HookWindow(); RefreshSoon() end)
HookWindow()

MasterOptions_LFGForeverUpgrades = { -- (for the tests)
    Text = Text, DJName = DJName, Refresh = Refresh,
    Label = function(row) return labels[row] and labels[row]:GetText() end, Region = function(row) return labels[row] end,
}

end)
