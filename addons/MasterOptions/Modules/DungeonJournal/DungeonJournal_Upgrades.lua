-- Master Options module: runs when Dungeon Journal (ForeverDungeonJournal) is loaded.
MasterOptions_Module("DungeonJournal_Upgrades", { "ForeverDungeonJournal" }, function(ADDON)

-- Dungeon Journal -> upgrade marks on its loot.
--
-- Dungeon Journal lists every boss's loot (and recipes' items, quest rewards, PvP rewards), but whether a piece
-- is an upgrade for you only shows when you hover it. This marks each item row, by the same judge as the rest
-- of Master Options (MasterOptions_Pawn.Judge: Pawn with Pawn Forever installed, else GearMatic):
--   arrow, top left of the icon   an upgrade: Pawn's arrow, or GearMatic's chevron (its alt colour when it's an
--                                 upgrade for one of your other characters only)
--   "+23%", left of the star      how big: Pawn's percent, or CheapUpgrades' badge (which follows GearMatic's
--                                 weights with CheapUpgrades_GearMatic); blue "+8% Resto": not for the spec you play,
--                                 for your off-spec (Upgrades > Your off-spec)
--   skull, top right of the icon  GearMatic: best in slot for you
--   cog, bottom left of the icon  Crafter's Journal: a route you started or a shopping list needs it
--                                 (CraftersJournal_Keep's MasterOptions_CraftersJournalKeep.IsNeeded)
--   scroll, bottom right          a recipe you don't know yet (Crafter's Journal's recipe data; greyed when only one
--                                 of your other characters with the profession is missing it - its tooltip names who)
-- Every row Dungeon Journal draws for an item goes through its FDJ.UpdateFavouriteIndicator(row, itemID) (the
-- favourite star at the row's right): hooked there. An item the game hasn't sent yet is marked when it arrives;
-- your gear or talents changing marks the rows again. Dungeon Journal itself is only read.
-- Its dungeon cards and boss list also say how many upgrades for you their loot holds (below).
-- GearMatic's verdicts are worked out a few items a frame (Shared.GearVerdictSoon): the arrows and counts fill in.

local FDJ = _G.ForeverDungeonJournal_NS
if type(FDJ) ~= "table" or type(FDJ.UpdateFavouriteIndicator) ~= "function" then return end

local _, Check = MasterOptions_Shared.ErrorReporters(ADDON)
local Shared = MasterOptions_Shared
local GetInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo
local PAWN_ARROW = "Interface\\AddOns\\Pawn\\Textures\\UpgradeArrow"
local NEEDED_ICON = "Interface\\Icons\\INV_Misc_Gear_01" -- (the crafting mark)
local RECIPE_ICON = "Interface\\Icons\\INV_Scroll_03" -- (a recipe you're missing)

local OFF = "|cff66ccff" -- (your off-spec's blue, as on loot rolls)

local rows = setmetatable({}, { __mode = "k" }) -- rows marked (weak: they go with Dungeon Journal's frames)

-- what to show for an item: { arrow = "pawn" | "up" | "alt" | nil, text = "+23%" | nil, skull = bool,
-- needed = bool, recipe = "you" | "alt" | nil, off = an upgrade for your off-spec, pending = GearMatic's verdict still to
-- come (Shared.OnGearVerdicts) }, or nil while the item (or CheapUpgrades) isn't ready. count: only what's counted
local function Marks(itemID, count)
    local _, link = GetInfo(itemID)
    if not link then return nil end
    local keep = _G.MasterOptions_CraftersJournalKeep
    local out = { skull = false, needed = not count and type(keep) == "table" and type(keep.IsNeeded) == "function"
        and keep.IsNeeded(itemID) == true or false }
    local recipe = not count and Shared.CraftersJournalRecipe(itemID)
    out.recipe = recipe and (recipe.you and "you" or "alt") or nil
    local verdict = Shared.GearVerdictSoon(link)
    out.pending = verdict == nil
    if verdict then out.skull = verdict.skull end
    local pawn = _G.MasterOptions_Pawn -- (Master Options' Pawn.lua: who judges, and Pawn's word)
    if pawn and pawn.Judge() == "Pawn" then
        local pct = pawn.UpgradePercent(link)
        if pct == false then return nil end
        if pct then
            out.arrow = "pawn"
            out.text = ("|cff00ff00+%.0f%%|r"):format(pct * 100)
        end
    else
        if verdict then out.arrow = verdict.upgrade and "up" or (verdict.alt and "alt") or nil end
        if not count then
            local badge = Shared.CheapUpgradesBadge(link)
            if badge == nil then return nil end
            if badge then out.text = badge end
        end
    end
    local off = verdict and verdict.off
    if off and out.arrow ~= "up" and out.arrow ~= "pawn" then
        out.off = true
        out.text = out.text or ("%s+%.0f%% %s|r"):format(OFF, off.pct, Shared.OffSpecShort() or off.spec)
    end
    return out
end

local function Parts(row)
    if row.moUpgrade then return row.moUpgrade end
    local icon = row.icon or row.Icon
    local anchor = (type(icon) == "table" and icon.GetObjectType) and icon or row
    local p = { anchor = anchor }
    p.arrow = row:CreateTexture(nil, "OVERLAY", nil, 7)
    p.arrow:SetPoint("TOPLEFT", anchor, "TOPLEFT", -2, 2)
    p.skull = row:CreateTexture(nil, "OVERLAY", nil, 7)
    p.skull:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", 3, 3)
    p.needed = row:CreateTexture(nil, "OVERLAY", nil, 7)
    p.needed:SetPoint("BOTTOMLEFT", anchor, "BOTTOMLEFT", -2, -2)
    p.needed:SetTexture(NEEDED_ICON)
    p.needed:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    p.recipe = row:CreateTexture(nil, "OVERLAY", nil, 7)
    p.recipe:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", 2, -2)
    p.recipe:SetTexture(RECIPE_ICON)
    p.recipe:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    p.text = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    p.text:SetPoint("RIGHT", row, "RIGHT", -27, 0) -- (left of Dungeon Journal's star, 15 wide at -8)
    row.moUpgrade = p
    return p
end

local function Paint(row, itemID)
    local p = Parts(row)
    local m = itemID and Marks(itemID)
    p.arrow:Hide(); p.skull:Hide(); p.text:Hide(); p.needed:Hide(); p.recipe:Hide()
    if not m then return m == nil and itemID ~= nil end -- (true: ask again when the item arrives)
    local size = math.max(10, math.floor((p.anchor:GetHeight() or 38) * 0.42 + 0.5))
    local gm = _G.GearMatic
    if m.arrow == "pawn" then
        p.arrow:SetTexture(PAWN_ARROW); p.arrow:SetTexCoord(0, 1, 0, 1)
        p.arrow:SetSize(size * 0.9, size); p.arrow:Show()
    elseif m.arrow and type(gm) == "table" and type(gm.ApplyUpgradeArrow) == "function" then
        gm.ApplyUpgradeArrow(p.arrow, m.arrow)
        p.arrow:SetSize(size, size); p.arrow:Show()
    end
    if m.skull and type(gm) == "table" and type(gm.ApplyBiSSkull) == "function" then
        gm.ApplyBiSSkull(p.skull)
        p.skull:SetSize(size * 1.3, size * 1.3); p.skull:Show()
    end
    if m.text then p.text:SetText(m.text); p.text:Show() end
    if m.needed then p.needed:SetSize(size, size); p.needed:Show() end
    if m.recipe then
        p.recipe:SetSize(size, size)
        p.recipe:SetDesaturated(m.recipe == "alt")
        p.recipe:SetAlpha(m.recipe == "alt" and 0.7 or 1)
        p.recipe:Show()
    end
    return false, m.pending
end

-- The rows on screen marked again, a moment later (several events in a row: once). Only what's on screen: a row
-- of a closed journal stays IsShown (its window is hidden, not the row), so IsVisible. GET_ITEM_INFO_RECEIVED
-- comes for every item the game sends anywhere (bags, auction scans, tooltips): it marks again only the rows
-- still waiting for their item (row.moWaiting), and nothing while the journal is closed. Your gear, talents or
-- level changing: every row on screen. CheapUpgrades still starting up is asked again by a timer, a few times.
-- GearMatic's verdicts coming in (Shared.OnGearVerdicts): the rows waiting for one, at once - not at the next retry.
local waiting, retries, everyRow = false, 0, false
local turn, waitingRetry = 0, false
local MAX_RETRIES = 5
local RepaintHolders -- (the dungeon cards and boss buttons, below: true while one still waits for an item)
local function Visible(row) return type(row.IsVisible) == "function" and row:IsVisible() end

local function PaintRow(row, itemID)
    local ok, again, pending = Check("marking Dungeon Journal's loot", pcall(Paint, row, itemID))
    row.moWaiting = ok and (again or pending) or nil
    return ok and again or nil
end

local function MarkLater(retry, all)
    if all then everyRow = true end
    if waiting and (retry or not waitingRetry) then return end
    if retry then
        if retries >= MAX_RETRIES then return end
        retries = retries + 1
    end
    waiting, waitingRetry, turn = true, retry == true, turn + 1
    local mine = turn
    C_Timer.After(retry and 2 or 0.3, function()
        if mine ~= turn then return end -- (an earlier look came in between)
        waiting = false
        local whole = everyRow
        everyRow = false
        local pending = false
        for row in pairs(rows) do
            if Visible(row) and (whole or row.moWaiting) and PaintRow(row, row.fdjFavouriteItemID) then pending = true end
        end
        if RepaintHolders and RepaintHolders(whole) then pending = true end
        if pending then MarkLater(true) else retries = 0 end
    end)
end

--------------------------------------------------------------------------------
-- Dungeons and bosses: how many upgrades for you their loot holds (worth the run, worth the roll?)
--   home cards (its dungeon list)   the arrow and "3" top left of the card's picture, the skull when one is best in
--                                   slot for you - FDJ.StyleHomeCard(card, ...), the last call for each card
--   boss list                       the same on the boss's portrait - FDJ.ApplyResultQuestMark(button, boss)
-- Counted with Marks above (so the loot rows' arrows and these agree): an upgrade for you (not an alt only). A
-- dungeon Dungeon Journal's RPG mode still locks isn't counted (no spoilers). Upgrades for your off-spec only are a
-- second number, blue ("3  2 Resto"; the boss list: the number alone). Each item judged once, until your
-- gear, talents or level change; an item the game hasn't sent yet is counted when it arrives.
--------------------------------------------------------------------------------
local verdicts = {} -- itemID -> { up = bool, skull = bool, off = bool } (nil: not judged yet)
local function Verdict(itemID)
    local v = verdicts[itemID]
    if v then return v end
    local m = Marks(itemID, true)
    if not m or m.pending then return nil end
    v = { up = m.arrow == "up" or m.arrow == "pawn", skull = m.skull == true, off = m.off == true }
    verdicts[itemID] = v
    return v
end

-- upgrades in some bosses' loot: count, any best in slot, any item not judged yet, how many for your off-spec only
local function CountBosses(bosses)
    local n, skull, pending, off, seen = 0, false, false, 0, {}
    for _, boss in ipairs(bosses or {}) do
        for _, e in ipairs(type(boss) == "table" and boss.loot or {}) do
            local id = tonumber(type(e) == "table" and (e[1] or e.itemID))
            if id and not seen[id] then
                seen[id] = true
                local v = Verdict(id)
                if not v then pending = true
                elseif v.up then
                    n = n + 1
                    skull = skull or v.skull
                elseif v.off then
                    off = off + 1
                end
            end
        end
    end
    return n, skull, pending, off
end

local holders = setmetatable({}, { __mode = "k" }) -- cards and boss buttons marked: frame -> function painting it

local function Badge(frame, anchor)
    local b = frame.moUpgradeCount
    if not b then
        b = {}
        b.arrow = frame:CreateTexture(nil, "OVERLAY", nil, 7)
        b.skull = frame:CreateTexture(nil, "OVERLAY", nil, 7)
        b.text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        b.text:SetTextColor(0.25, 1, 0.25)
        b.text:SetShadowColor(0, 0, 0, 1)
        b.text:SetShadowOffset(1, -1)
        frame.moUpgradeCount = b
    end
    b.arrow:ClearAllPoints()
    b.arrow:SetPoint("TOPLEFT", anchor, "TOPLEFT", 2, -2)
    b.text:ClearAllPoints()
    b.text:SetPoint("LEFT", b.arrow, "RIGHT", 1, 0)
    b.skull:ClearAllPoints()
    b.skull:SetPoint("LEFT", b.text, "RIGHT", 2, 0)
    return b
end

-- returns true while some of the loot isn't judged yet (asked again when it arrives). named: the off-spec's name too
local function PaintCount(frame, anchor, bosses, named)
    local b = Badge(frame, anchor)
    b.arrow:Hide(); b.text:Hide(); b.skull:Hide()
    if not bosses then return false end
    local n, skull, pending, off = CountBosses(bosses)
    local offText = off > 0 and (OFF .. off .. (named and (" " .. (Shared.OffSpecShort() or "off-spec")) or "") .. "|r") or nil
    if n == 0 then
        if offText then -- (only for your off-spec: its number where the arrow would be)
            b.text:ClearAllPoints()
            b.text:SetPoint("TOPLEFT", anchor, "TOPLEFT", 3, -3)
            b.text:SetText(offText); b.text:Show()
        end
        return pending
    end
    local gm = _G.GearMatic
    local pawn = _G.MasterOptions_Pawn
    local size = 16
    if pawn and pawn.Judge() == "Pawn" then
        b.arrow:SetTexture(PAWN_ARROW); b.arrow:SetTexCoord(0, 1, 0, 1)
        b.arrow:SetSize(size * 0.9, size); b.arrow:Show()
    elseif type(gm) == "table" and type(gm.ApplyUpgradeArrow) == "function" then
        gm.ApplyUpgradeArrow(b.arrow, "up")
        b.arrow:SetSize(size, size); b.arrow:Show()
    end
    b.text:SetText(offText and (n .. "  " .. offText) or n); b.text:Show()
    if skull and type(gm) == "table" and type(gm.ApplyBiSSkull) == "function" then
        gm.ApplyBiSSkull(b.skull)
        b.skull:SetSize(size * 1.2, size * 1.2); b.skull:Show()
    end
    return pending
end

local function Locked(name) return type(FDJ.IsDungeonLocked) == "function" and FDJ.IsDungeonLocked(name) == true end

local counts = {} -- the dungeons' names -> { count, skull, off }, once all their loot is judged (LFG Forever asks for every row)

-- for LFGForever_Upgrades: upgrades for you in some dungeons' loot (Dungeon Journal's names), counted as on its
-- cards: count, any best in slot, any item not judged yet, how many for your off-spec only; nil when none of them has loot to count (or is locked)
MasterOptions_DungeonJournalUpgrades = {
    Count = function(names)
        local bosses, open = {}, {}
        for _, name in ipairs(names or {}) do if not Locked(name) then open[#open + 1] = name end end
        local key = table.concat(open, "|")
        local known = counts[key]
        if known then return known[1], known[2], false, known[3] end
        for _, name in ipairs(open) do
            local d = type(FDJ.DB) == "table" and FDJ.DB[name]
            if type(d) == "table" and not d.previewOnly then
                for _, b in ipairs(d.bosses or {}) do bosses[#bosses + 1] = b end
            end
        end
        if #bosses == 0 then return nil end
        local n, skull, pending, off = CountBosses(bosses)
        if not pending then counts[key] = { n, skull, off } end
        return n, skull, pending, off
    end,
}

local function PaintCard(card)
    local name = card.dungeonName
    local d = type(FDJ.DB) == "table" and name and FDJ.DB[name]
    local bosses = type(d) == "table" and not d.previewOnly and not Locked(name) and d.bosses or nil
    return PaintCount(card, card.art or card, bosses, true)
end

local function PaintBoss(button)
    local boss = button.moBoss
    local shown = button.portrait and button.portrait:IsShown() and button.portrait:GetTexture() and button.portrait
    return PaintCount(button, shown or button, boss and { boss } or nil)
end

local function PaintHolder(frame)
    local paint = holders[frame]
    local ok, again = Check("marking Dungeon Journal's dungeons", pcall(paint, frame))
    frame.moWaiting = ok and again or nil
    return frame.moWaiting
end

RepaintHolders = function(whole)
    local pending = false
    for frame in pairs(holders) do
        if Visible(frame) and (whole or frame.moWaiting) and PaintHolder(frame) then pending = true end
    end
    return pending
end

if type(FDJ.StyleHomeCard) == "function" then
    hooksecurefunc(FDJ, "StyleHomeCard", function(card)
        if type(card) ~= "table" or type(card.CreateTexture) ~= "function" then return end
        holders[card] = PaintCard
        if PaintHolder(card) then MarkLater(true) end
    end)
end
if type(FDJ.ApplyResultQuestMark) == "function" then
    hooksecurefunc(FDJ, "ApplyResultQuestMark", function(button, boss)
        if type(button) ~= "table" or type(button.CreateTexture) ~= "function" then return end
        button.moBoss = type(boss) == "table" and boss or nil
        holders[button] = PaintBoss
        if PaintHolder(button) then MarkLater(true) end
    end)
end

-- GearMatic's verdicts coming in (or all out of date): what's on screen again
Shared.OnGearVerdicts(function(cleared)
    if cleared then verdicts, counts = {}, {} end
    if next(rows) or next(holders) then MarkLater(false, cleared) end
end)

local function AnyWaitingOnScreen()
    for row in pairs(rows) do if row.moWaiting and Visible(row) then return true end end
    for frame in pairs(holders) do if frame.moWaiting and Visible(frame) then return true end end
    return false
end

hooksecurefunc(FDJ, "UpdateFavouriteIndicator", function(row, itemID)
    if type(row) ~= "table" or type(row.CreateTexture) ~= "function" then return end
    rows[row] = true
    if PaintRow(row, tonumber(itemID)) then MarkLater(true) end
end)

local f = CreateFrame("Frame")
for _, e in ipairs({ "GET_ITEM_INFO_RECEIVED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_TALENT_UPDATE", "PLAYER_LEVEL_UP",
    "LEARNED_SPELL_IN_TAB", "SKILL_LINES_CHANGED", "TRADE_SKILL_SHOW" }) do -- (the last three: a recipe learned)
    pcall(f.RegisterEvent, f, e)
end
f:SetScript("OnEvent", function(_, event)
    if event:find("^PLAYER_") then verdicts, counts = {}, {} end -- (gear, talents, level: judged again; a recipe or skill isn't in them)
    if not next(rows) and not next(holders) then return end
    if event == "GET_ITEM_INFO_RECEIVED" then
        -- (thousands of these in an auction house scan: nothing to look at while Dungeon Journal's window is closed)
        local journal = _G.ForeverDungeonJournalFrame
        if journal and journal.IsVisible and not journal:IsVisible() then return end
        if AnyWaitingOnScreen() then retries = 0; MarkLater() end
    else
        if event == "TRADE_SKILL_SHOW" or event == "LEARNED_SPELL_IN_TAB" then Shared.CraftersJournalRecipesChanged() end
        retries = 0; MarkLater(false, true)
    end
end)
end)
