-- Master Options module: runs when Extended Vendor Forever is loaded.
MasterOptions_Module("ExtendedVendor_SellGuard", { "ExtendedVendorForever" }, function(ADDON)

-- Extended Vendor Forever's sell buttons (Sell Poor / Common / Uncommon / Rare / Epic+, and its auto-sell of greys)
-- keep only crafting materials, profession tools and its own blacklist. They keep what Master Options keeps too -
-- the same as GearMatic's selling does with GearMatic_SellGuard:
--   * the never-sell list (Modules\Vendor\NeverSell.lua; Extended Vendor's blacklist is one of the synced lists)
--   * what your Crafter's Journal plans need, your best food and drink, one copy of a recipe one of your characters
--     doesn't know (KeepFood, KeepRecipes, CraftersJournal_Keep: MasterOptions_Shared.KeptForYou)
--   * gear Pawn or GearMatic says to keep (an upgrade, your best or second best for a spec), GearMatic's set and
--     loadout pieces
-- Extended Vendor has no hook for other addons: its rule check (EVF:ShouldSellItem(item, mode), asked for its
-- previews, before every sale and again just before each item goes) is wrapped. What it would sell and Master Options
-- keeps is skipped with the reason ("kept by Master Options: ..."), shown in its sell preview's skipped counts and in
-- chat when a sale skips it. A right-click sale of one item (its Bags tab) isn't asked: that's your own click.
-- One sale total: GearMatic (6.15.3) says one grand total of everything sold at a vendor when you leave - its sales,
-- yours, Extended Vendor's - as an emote, or a chat line with its vendor emote off. Extended Vendor's own "sold N stacks
-- / N items for X" after each sell button repeated part of it, so while GearMatic is loaded that one line is left out
-- of chat (its panel's status line keeps it). GearMatic 6.15.4 says the visit's gain (repairs and purchases off), and
-- nothing when there was none: then Extended Vendor's held lines come after all, as the vendor closes.
-- Vendor and bank > One sale total (MasterOptionsDB.oneSaleTotal ~= false).

local EVF = _G.EVF
if type(EVF) ~= "table" or type(EVF.ShouldSellItem) ~= "function" then return end

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON) -- (caught errors to /mo > Problems)
local IsEquippable = (C_Item and C_Item.IsEquippableItem) or IsEquippableItem

local loadoutCache, loadoutAt = nil, 0
local function Loadouts()
    if not loadoutCache or GetTime() - loadoutAt > 2 then loadoutCache, loadoutAt = S.GearMaticLoadoutIDs(), GetTime() end
    return loadoutCache
end

-- why Master Options keeps this bag item (Extended Vendor's item: bag, slot, itemID, link), or nil
local function Kept(item)
    local id, link = tonumber(item.itemID), item.link
    if not id then return nil end
    local ns = _G.MasterOptions_NeverSell
    if ns and ns.Has and ns.Has(id) then return "on the never-sell list" end
    local recipes = _G.MasterOptions_KeepRecipes
    if recipes and recipes.KeepsSlot(id, item.bag, item.slot) then return recipes.Why(id) end
    local why = S.KeptForYou(id, true) or S.QuestKeeps(link, item.bag, item.slot)
    if why then return why end
    if type(link) == "string" and IsEquippable and IsEquippable(link) then
        if Loadouts()[id] then return "in a GearMatic loadout" end
        local keeps, reason = S.KeepsGear(link)
        if keeps then return reason or "Pawn or GearMatic keeps it" end
        local stays, reason2 = S.GearMaticKeeps(link, item.bag, item.slot, id)
        if stays then return reason2 or "GearMatic keeps it" end
    end
    return nil
end

local original = EVF.ShouldSellItem
EVF.ShouldSellItem = function(self, item, modeName)
    local ok, reason = original(self, item, modeName)
    if not ok or type(item) ~= "table" then return ok, reason end
    local fine, kept = pcall(Kept, item)
    if not fine then
        Check("Extended Vendor's sell check", false, kept)
        return false, "kept by Master Options (it couldn't check)" -- (an error keeps the item: never sold by a guess)
    end
    if kept then return false, "kept by Master Options: " .. kept end
    return ok, reason
end

-- Master Options' keeps changed (bags, Crafter's Journal's verdicts): its sell previews worked out again
S.OnCraftersJournalBagsChanged(function()
    if type(EVF.InvalidateSellPreviews) == "function" then pcall(EVF.InvalidateSellPreviews, EVF) end
end)

-- its sale summary held back while GearMatic says the visit's total. Since GearMatic 6.15.4 that total is the money
-- gained over the visit (repairs and purchases taken off) and nothing is said when it's zero or less - then the held
-- lines are shown after all, as the vendor closes, so a sale is never left unsaid.
local visitStart, held = nil, {}
local function QuietSaleLine(msg)
    return visitStart ~= nil and not (MasterOptionsDB and MasterOptionsDB.oneSaleTotal == false) and S.AddOnLoaded("GearMatic")
        and type(msg) == "string" and msg:find("^sold %d+ stacks / %d+ items for ") ~= nil
end
if type(EVF.Print) == "function" then
    local print = EVF.Print
    EVF.Print = function(self, msg, ...)
        local ok, quiet = pcall(QuietSaleLine, msg)
        if ok and quiet then held[#held + 1] = msg return end
        return print(self, msg, ...)
    end
    local function Money() return (GetMoney and GetMoney()) or 0 end
    local visit = CreateFrame("Frame")
    visit:RegisterEvent("MERCHANT_SHOW")
    visit:RegisterEvent("MERCHANT_CLOSED")
    visit:SetScript("OnEvent", function(_, event)
        if event == "MERCHANT_SHOW" then
            visitStart, held = Money(), {}
            return
        end
        if not visitStart then return end
        local start, lines = visitStart, held
        visitStart, held = nil, {}
        if #lines == 0 then return end
        -- (GearMatic weighs the visit a second after closing: the same measure, a moment later)
        C_Timer.After(1.5, function()
            if Money() - start > 0 then return end -- (GearMatic says the total)
            for _, msg in ipairs(lines) do Check("Extended Vendor's sale line", pcall(print, EVF, msg)) end
        end)
    end)
end

MasterOptions_ExtendedVendorSellGuard = { Kept = Kept } -- (for the tests)
end)
