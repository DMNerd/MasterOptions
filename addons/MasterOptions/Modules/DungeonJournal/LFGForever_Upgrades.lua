-- Master Options module: runs when LFG Forever (LFGForever) and Dungeon Journal (ForeverDungeonJournal) are loaded.
MasterOptions_Module("LFGForever_Upgrades", { "LFGForever", "ForeverDungeonJournal" }, function(ADDON)

-- LFG Forever -> how many upgrades for you each group's dungeon drops.
--
-- LFG Forever lists the groups looking for players, each with its dungeon. This adds "3 upgrades" (", best in
-- slot" when one is) at the end of the dungeon's line - after LFG Forever's own zone and playstyle - counted as on
-- Dungeon Journal's dungeon cards (DungeonJournal_Upgrades: an upgrade for you, by the same judge as the rest of
-- Master Options; a dungeon Dungeon Journal's RPG mode still locks isn't counted). A group for several dungeons
-- counts them together. Nothing when there's no upgrade, or for raids (Dungeon Journal has their dungeon loot, not
-- the raid versions').
-- The group finder's dungeons, by activity ID (language-independent; LFG Forever's activitynames.lua lists them),
-- to Dungeon Journal's names; one it doesn't know is matched by name. Each row's dungeon line is LFG Forever's
-- (row.ActivityName, set after its zone and playstyle): the count is redrawn whenever it is. LFG Forever is only read.

local _, Check = MasterOptions_Shared.ErrorReporters(ADDON)

local DJ_NAMES = {
    [796] = "Wailing Caverns", [797] = "Scholomance", [798] = "Ragefire Chasm", [799] = "The Deadmines",
    [800] = "Shadowfang Keep", [801] = "Blackfathom Deeps", [802] = "The Stockade", [803] = "Gnomeregan",
    [804] = "Razorfen Kraul", [805] = "Scarlet Monastery: Graveyard", [806] = "Razorfen Downs", [807] = "Uldaman",
    [808] = "Zul'Farrak", [809] = "Maraudon", [810] = "Sunken Temple", [811] = "Blackrock Depths",
    [812] = "Lower Blackrock Spire", [813] = "Dire Maul: East", [814] = "Dire Maul: West", [815] = "Dire Maul: North",
    [816] = "Stratholme: Living", [827] = "Scarlet Monastery: Armory", [828] = "Scarlet Monastery: Cathedral",
    [829] = "Scarlet Monastery: Library", [837] = "Upper Blackrock Spire", [1603] = "Stratholme: Undead",
    [1978] = "Shaper's Terrace", [1979] = "Blackmaw Hold", [1980] = "Alcaz Prison", [1981] = "Excavation Site: Wetlands",
    [1982] = "Ruins of Lordaeron", [1983] = "City of Dalaran", [1984] = "Hall of Thanes", [1985] = "The Drowned City",
    [1986] = "Krol'dok Stronghold",
}
local RAIDS = { [114] = true } -- (the group finder's raid category: not counted)

local function Norm(s) return type(s) == "string" and (s:lower():gsub("^the ", ""):gsub("[^%w]", "")) or "" end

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
    local n, skull, pending = api.Count(names)
    if not n or n == 0 then return "", pending end
    return ("|cff1eff00%d upgrade%s%s|r"):format(n, n == 1 and "" or "s", skull and ", best in slot" or ""), pending
end

local labels = setmetatable({}, { __mode = "k" }) -- row -> its count
local retries = 0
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
    if pending and retries < 10 and C_Timer and C_Timer.After then
        retries = retries + 1
        C_Timer.After(1, function() Refresh() end)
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

local soon = false -- (results update in bursts: one look per frame)
local function RefreshSoon()
    retries = 0
    if not (C_Timer and C_Timer.After) then return Refresh() end
    if soon then return end
    soon = true
    C_Timer.After(0, function() soon = false; Refresh() end)
end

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
