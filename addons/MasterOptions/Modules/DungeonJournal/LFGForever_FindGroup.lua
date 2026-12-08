-- Master Options module: runs when LFG Forever (LFGForever) and Dungeon Journal (ForeverDungeonJournal) are loaded.
MasterOptions_Module("LFGForever_FindGroup", { "LFGForever", "ForeverDungeonJournal" }, function(ADDON)

-- Dungeon Journal -> shift-click its eye to find a group in LFG Forever.
--
-- The eye on a Dungeon Journal dungeon page opens Blizzard's group finder on that dungeon. Shift-click it and LFG
-- Forever opens instead, searching that dungeon: its category and the dungeon ticked in its dropdowns, then the
-- Search button's own search. A plain click is Dungeon Journal's, unchanged.
--
-- How: out of combat the eye is covered by Dungeon Journal's secure overlay (ForeverDungeonJournalLFGOverlay), whose
-- left click runs "/click LFDMicroButton"; its PreClick sets that action again on every click. A shift-click here
-- swaps it for one that does nothing (as Dungeon Journal's own "fdjnone"), and the PostClick - still the player's
-- click, which a search needs - opens LFG Forever (LFGForever_ToggleWindow) and searches through its filter panel
-- (LFGForeverFrame.Content.FilterPanel: its selection, menus and RequestSearch). The selection isn't saved as your
-- choice in LFG Forever (its own mark for a pick that isn't yours, autoPicking): what you picked there comes back next
-- session. In combat the overlay is hidden, so a
-- shift-click is Dungeon Journal's (it says not in combat).

local _, Check = MasterOptions_Shared.ErrorReporters(ADDON)
local Key = MasterOptions_Shared.DungeonNameKey

-- the group finder activity and its category for a Dungeon Journal dungeon, or nil
local function Activity(djName)
    if type(djName) ~= "string" or not (C_LFGList and C_LFGList.GetActivityInfoTable) then return nil end
    local function Info(id)
        local ok, info = pcall(C_LFGList.GetActivityInfoTable, id)
        return ok and type(info) == "table" and info or nil
    end
    for id, name in pairs(MasterOptions_Shared.DJ_ACTIVITY_NAMES) do
        if name == djName then
            local info = Info(id)
            if info then return id, info.categoryID or 2 end
        end
    end
    local ok, ids = pcall(C_LFGList.GetAvailableActivities)
    if not ok or type(ids) ~= "table" then return nil end
    local want = Key(djName)
    for _, id in ipairs(ids) do
        local info = Info(id)
        if info and (Key(info.fullName) == want or Key(info.shortName) == want) then return id, info.categoryID or 2 end
    end
    return nil
end

-- LFG Forever's window shown and its filter panel, or nil
local function Panel()
    local w = _G.LFGForeverFrame
    if not (type(w) == "table" and w.IsShown and w:IsShown()) and type(_G.LFGForever_ToggleWindow) == "function" then
        _G.LFGForever_ToggleWindow()
        w = _G.LFGForeverFrame
    end
    local panel = type(w) == "table" and type(w.Content) == "table" and w.Content.FilterPanel
    if type(panel) ~= "table" or type(panel.selectedActivityIDs) ~= "table" or type(panel.RequestSearch) ~= "function" then
        return nil
    end
    return panel
end

local function Say(text) print("|cff33ff99Master Options:|r " .. text) end

-- the dungeon ticked, and nothing else. LFG Forever's menu unticks what it doesn't offer as it's built - a dungeon outside
-- your level, unless you have it show all - and a search with nothing ticked is for every dungeon: ticked after the menu
local function Pick(panel, id, category)
    panel.selectedCategoryID = category
    panel.selectedActivityIDs = {}
    if type(panel.SetupActivityMenu) == "function" then panel:SetupActivityMenu() end
    panel.selectedActivityIDs = { id }
    for _, m in ipairs({ "UpdateActivityHeader", "UpdateSearchState" }) do
        if type(panel[m]) == "function" then panel[m](panel) end
    end
    local dd = panel.CategoryDropdown
    if type(dd) == "table" and type(dd.GenerateMenu) == "function" then dd:GenerateMenu() end
end

-- open LFG Forever on a dungeon and search it. True when the search went out (false: one still running - the
-- dungeon is picked, Search does it - or LFG Forever's panel isn't there)
local function FindGroup(djName)
    local id, category = Activity(djName)
    if not id then Say("the group finder has no " .. tostring(djName) .. "."); return false end
    local panel = Panel()
    if not panel then Say("LFG Forever's window couldn't be opened."); return false end
    -- its saved pick isn't put back over this one later (it is still saved for next session)
    panel.selectionRestored = true
    panel.autoPicking = true -- (or its saved pick, yours, would be this one)
    local ok, err = pcall(Pick, panel, id, category)
    panel.autoPicking = false
    if not ok then error(err, 0) end
    local journal = _G.ForeverDungeonJournalFrame -- (as Dungeon Journal does when it opens the group finder)
    if journal and journal.IsShown and journal:IsShown() then journal:Hide() end
    return panel:RequestSearch() == true
end

local TIP = "|cff66ccffShift-click: find a group in LFG Forever|r"
local hooked = setmetatable({}, { __mode = "k" })
local function Hook(eye)
    local o = type(eye) == "table" and eye.fdjOverlay
    if type(o) ~= "table" or hooked[o] or type(o.HookScript) ~= "function" then return end
    hooked[o] = true
    local shifted, last = false, nil
    o:HookScript("PreClick", function(_, button)
        shifted = button ~= "RightButton" and IsShiftKeyDown() and not InCombatLockdown() and eye.fdjDungeon ~= nil
        if shifted then o:SetAttribute("type", "mofindgroup") end -- (no such action: the click does nothing)
    end)
    o:HookScript("PostClick", function()
        if not shifted then return end
        local now = GetTime() -- (down and up both come: one search)
        if last and now - last < 0.5 then return end
        last = now
        Check("finding a group in LFG Forever", pcall(FindGroup, eye.fdjDungeon))
    end)
    o:HookScript("OnEnter", function()
        if eye.fdjDungeon and GameTooltip then GameTooltip:AddLine(TIP); GameTooltip:Show() end
    end)
end

local FDJ = _G.ForeverDungeonJournal_NS
if type(FDJ) == "table" and type(FDJ.UpdateLFGButton) == "function" then
    hooksecurefunc(FDJ, "UpdateLFGButton", function(frame) Check("Dungeon Journal's eye", pcall(Hook, frame and frame.lfgButton)) end)
end

MasterOptions_LFGForeverFindGroup = { FindGroup = FindGroup, Activity = Activity } -- (for the tests)

end)
