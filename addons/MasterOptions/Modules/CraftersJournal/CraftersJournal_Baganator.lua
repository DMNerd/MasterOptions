-- Master Options module: runs when Baganator and Crafter's Journal are loaded.
MasterOptions_Module("CraftersJournal_Baganator", { "Baganator", "CraftersJournal" }, function(ADDON)

-- Crafter's Journal in Baganator's bags: an icon in the top-right corner of each slot saying what its Inventory tab
-- says to do with the item - a green tick: kept for a route you started; the disenchant icon: disenchanting it is
-- worth more than selling it (and you can); the auctioneer: sell it on the auction house; the vendor's bag: sell it to
-- a vendor. Crafter's Journal itself marks nothing in the bags.
--   * not on what's on the never-sell list (the lock says it) nor where the junk coin already shows it goes
--   * one verdict per slot: while these icons show, GearMatic's three "best gold" badges (vendor $, auction price tag,
--     disenchant marker - the same verdicts, often disagreeing) are turned off, once: one you turn on again stays on
-- Its answer is worked out for what you carry (Crafter's Journal reads the bags only): the bank's slots show the
-- same item's verdict when you carry some too, else the tick when your plans need it (CraftersJournal_Keep).

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON) -- (caught errors to /mo > Problems)
local api = _G.Baganator and _G.Baganator.API
if type(api) ~= "table" then return end

local ICONS = {
    keep = "Interface\\RaidFrame\\ReadyCheck-Ready",
    vendor = "Interface\\GossipFrame\\VendorGossipIcon",
    auction = "Interface\\Minimap\\Tracking\\Auctioneer",
    disenchant = "Interface\\Icons\\INV_Enchant_Disenchant",
}
local WIDGET = "masteroptions_cj_advice"

-- what you carry: its Inventory's verdict; what you don't (the bank's slots): the tick when your Crafter's Journal
-- plans need it (CraftersJournal_Keep: routes, shopping lists) - its Inventory reads the bags only
local function Verdict(itemID)
    local bags = S.CraftersJournalBags()
    local v = bags and S.CraftersJournalVerdict(bags[itemID]) or nil
    if v then return v end
    local keep = _G.MasterOptions_CraftersJournalKeep
    if keep and keep.IsNeeded(itemID) then return "keep" end
    return nil
end

if api.RegisterCornerWidget then
    local ok, err = pcall(api.RegisterCornerWidget, "Crafter's Journal (Master Options)", WIDGET,
        function(icon, details)
            local id = type(details) == "table" and details.itemID
            local verdict = id and Verdict(id)
            local path = verdict and ICONS[verdict]
            if not path then return false end
            -- (the junk coin already says it goes at the next vendor)
            if details.isJunk == true and verdict == "vendor" then return false end
            icon.tex:SetTexture(path)
            S.RaiseCornerIcon(icon) -- (above the item's cooldown sweep)
            return true
        end,
        function(button) return S.CornerIcon(button, 14) end, { corner = "top_right", priority = 3 })
    if not ok then Check("adding Crafter's Journal's icons to Baganator", false, err) end
end

-- A recipe you don't know yet: a scroll in the bottom-right corner (after Baganator's stack count: a stack shows its
-- count); greyed when only one of your other characters with the profession is missing it - as in Dungeon Journal's
-- loot (DungeonJournal_Upgrades). Bank slots too. Bags > Missing-recipe scroll in bags.
local RECIPE_WIDGET, RECIPE_ICON = "masteroptions_cj_recipe", "Interface\\Icons\\INV_Scroll_03"
if api.RegisterCornerWidget then
    local ok, err = pcall(api.RegisterCornerWidget, "Recipe you don't know (Master Options)", RECIPE_WIDGET,
        function(icon, details)
            local id = type(details) == "table" and details.itemID
            local r = id and S.CraftersJournalRecipe(id)
            if not r then return false end
            icon.tex:SetTexture(RECIPE_ICON)
            icon.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            icon.tex:SetDesaturated(not r.you)
            icon.tex:SetAlpha(r.you and 1 or 0.7)
            S.RaiseCornerIcon(icon)
            return true
        end,
        function(button) return S.CornerIcon(button, 14) end, { corner = "bottom_right", priority = 3 })
    if not ok then Check("adding the recipe scroll to Baganator", false, err) end
end

-- a recipe learned (here, or an alt's known recipes saved again): the scrolls again
local learned = CreateFrame("Frame")
for _, e in ipairs({ "LEARNED_SPELL_IN_TAB", "TRADE_SKILL_SHOW", "SKILL_LINES_CHANGED" }) do pcall(learned.RegisterEvent, learned, e) end
learned:SetScript("OnEvent", function(_, event)
    if event ~= "SKILL_LINES_CHANGED" then S.CraftersJournalRecipesChanged() end
    S.RefreshBagButtons(true)
end)

-- the verdicts changed (your bags, a sale, Crafter's Journal's scan): the icons again
S.OnCraftersJournalBagsChanged(function(bagsOnly) S.RefreshBagButtons(bagsOnly) end)

---------------------------------------------------------------------------
-- One verdict per slot
---------------------------------------------------------------------------
-- (the /mo row turns them off and on again itself: S.BestGoldOff, S.BestGoldBack)
local function OneVerdictPerSlot()
    if api.IsCornerWidgetActive and api.IsCornerWidgetActive(WIDGET) then S.BestGoldOff() end
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
    -- (after Baganator has put its corner settings in: it does at its own login)
    C_Timer.After(1, function() Check("turning GearMatic's badges off", pcall(OneVerdictPerSlot)) end)
end)

MasterOptions_CraftersJournalBaganator = { ICONS = ICONS, Verdict = Verdict }
end)
