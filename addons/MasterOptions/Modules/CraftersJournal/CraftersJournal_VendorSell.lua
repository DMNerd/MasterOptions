-- Master Options module: runs when Crafter's Journal and GearMatic are loaded.
MasterOptions_Module("CraftersJournal_VendorSell", { "CraftersJournal", "GearMatic" }, function(ADDON)

-- What Crafter's Journal's Inventory tab says to sell to a vendor, sold at the vendor by GearMatic's junk selling -
-- on by default since 2.25.0 (Vendor and bank > Also sell what Crafter's Journal says to vendor: Goods). Crafter's Journal sells
-- only when you click; GearMatic sells at every vendor.
--   * GearMatic sells them: they go on its "always sell" list for this visit only (GearMaticDB.moSell lists them,
--     taken off again when the vendor closes), and its own sell pass sells them.
--   * Only what Crafter's Journal sends to the vendor whole: every one you carry (GearMatic sells all of a marked
--     item) - what gets the vendor icon in the bags: Crafter's Journal's verdict as the bags show it (its auction house
--     prices and market signals already weighed) - unless Auctionator's price clearly beats the vendor's: then the
--     verdict itself is "auction" (Shared.lua: AuctionatorOverrules), icon and tooltip too, so nothing disagrees. Never: what it keeps some of for a route, what it says to put on the auction house (now or
--     later), what's on the never-sell list or GearMatic's, what Master Options keeps (your Crafter's Journal plans,
--     your best food), what a quest needs or starts one (S.QuestKeeps: Crafter's Journal doesn't know your quests, and
--     GearMatic asks itself only for what isn't marked), greys (GearMatic sells those anyway), crafting materials with Never auto-sell crafting
--     materials on (S.KeepsMaterial).
--   * "Goods": no gear. "Goods and gear": gear too, but never Pawn or GearMatic upgrades, set or loadout pieces.
--     A mark is by item ID, and gear with one ID can differ ("of the Bear", "of the Monkey"): sold only when every one
--     of it in your bags may go.
--   * Nothing when GearMatic's Sell junk is off.
-- /mo cjvendor says, item by item, what would be sold and why not.
--
-- MasterOptionsDB.cjVendorSell: nil or "goods" (the default) | "all" | "off"

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON) -- (caught errors to /mo > Problems)
local IsEquippable = (C_Item and C_Item.IsEquippableItem) or IsEquippableItem
local numSlots = C_Container.GetContainerNumSlots
local slotInfo = C_Container.GetContainerItemInfo
local LAST_BAG = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4

local function Mode()
    local m = MasterOptionsDB and MasterOptionsDB.cjVendorSell
    if m == "off" or m == "all" then return m end
    return "goods"
end

-- GearMatic sells junk (Master Options' "Sell junk automatically": GearMatic)
local function Seller()
    local p, gm = S.GearMaticProfile(), S.GearMatic()
    local va = gm and gm.VendorAutomation
    return p and p.autoSellJunk ~= false and type(va) == "table" and type(va.SellJunk) == "function" and va or nil
end

local loadoutCache, loadoutAt = nil, 0
local function Loadouts()
    if not loadoutCache or GetTime() - loadoutAt > 2 then loadoutCache, loadoutAt = S.GearMaticLoadoutIDs(), GetTime() end
    return loadoutCache
end

local function GearStays(link, bag, slot, itemID)
    if Loadouts()[itemID] then return true, "in a GearMatic loadout" end
    local keeps, why = S.KeepsGear(link) -- (Pawn, or GearMatic's best for one of your specs)
    if keeps then return true, why end
    return S.GearMaticKeeps(link, bag, slot, itemID)
end

-- one item of the bags (Crafter's Journal's entry e, a slot of it): sold? - and why not
local function Sells(e, bag, slot, info)
    if not e then return false, "Crafter's Journal doesn't say to sell it" end
    if e.never then return false, "on the never-sell list" end
    if (info.quality or 1) <= 0 or info.hasNoValue then return false, "grey or no vendor price (GearMatic's junk)" end
    if e.aucOverrule then
        return false, ("Auctionator pays more: %s each after the cut, a vendor %s"):format(S.Money(e.ahUnit or 0), S.Money(e.vendorUnit or 0))
    end
    if (e.vendorN or 0) <= 0 then return false, "Crafter's Journal doesn't say vendor" end
    local kept = S.KeptForYou(e.itemID) or S.QuestKeeps(info.hyperlink, bag, slot)
    if kept then return false, kept end
    if S.KeepsMaterial(e.itemID) then return false, "a crafting material (Never auto-sell crafting materials)" end
    if (e.keep or 0) > 0 then return false, "Crafter's Journal keeps some for a route" end
    if (e.ahN or 0) > 0 or (e.ahLater or 0) > 0 then return false, "Crafter's Journal puts some on the auction house" end
    if e.vendorN < (e.count or 0) then return false, "not all of them go to the vendor" end
    local gdb = S.GearMaticDB()
    if gdb and type(gdb.sellIgnore) == "table" and gdb.sellIgnore[e.itemID] then return false, "on GearMatic's never-sell list" end
    local link = info.hyperlink
    if link and IsEquippable and IsEquippable(link) then
        if Mode() ~= "all" then return false, "gear (sell mode is Goods)" end
        local stays, why = GearStays(link, bag, slot, e.itemID)
        if stays then return false, "kept gear - " .. (why or "GearMatic / Pawn keeps it") end
    end
    return true
end


-- an item sold, all of it? - and why not (the first slot that stays)
local function SellsAll(e, slots)
    for _, s in ipairs(slots or {}) do
        local yes, why = Sells(e, s[1], s[2], s[3])
        if not yes then return false, why end
    end
    return slots ~= nil and #slots > 0
end

-- every slot to sell: { bag, slot, itemID, stack }, in the bags' order
local function Candidates()
    local bags = S.CraftersJournalBags()
    if not bags then return {} end
    local out = {}
    for id, slots in pairs(S.BagSlots()) do
        if SellsAll(bags[id], slots) then
            for _, s in ipairs(slots) do
                if not s[3].isLocked then out[#out + 1] = { bag = s[1], slot = s[2], itemID = id, stack = s[3].stackCount or 1 } end
            end
        end
    end
    table.sort(out, function(x, y) if x.bag ~= y.bag then return x.bag < y.bag end return x.slot < y.slot end)
    return out
end
---------------------------------------------------------------------------
-- Selling: GearMatic's "always sell" list for this visit, then its sell pass
---------------------------------------------------------------------------
local merchantOpen = false

local function ClearMarks()
    local gdb = S.GearMaticDB()
    if not gdb or type(gdb.moSell) ~= "table" then return end
    for id in pairs(gdb.moSell) do
        if type(gdb.sellMark) == "table" then gdb.sellMark[id] = nil end
    end
    gdb.moSell = nil
end

local function SellWithGearMatic(va, list)
    local gdb = S.GearMaticDB()
    if not gdb then return end
    gdb.sellMark = gdb.sellMark or {}
    gdb.moSell = gdb.moSell or {}
    for _, c in ipairs(list) do
        if not gdb.sellMark[c.itemID] then -- (one you marked yourself stays yours)
            gdb.sellMark[c.itemID] = true
            gdb.moSell[c.itemID] = true
        end
    end
    -- a new pass picks the marked items up; when GearMatic's own pass is still running it skips the call - then they
    -- join that pass's queue
    Check("GearMatic's sell pass", pcall(va.SellJunk))
    local q = type(va._Queue) == "function" and va._Queue()
    if type(q) ~= "table" then return end
    local queued = {}
    for _, e in ipairs(q) do queued[e.bag .. ":" .. e.slot] = true end
    for _, c in ipairs(list) do
        if not queued[c.bag .. ":" .. c.slot] then
            q[#q + 1] = { bag = c.bag, slot = c.slot, itemID = c.itemID, stack = c.stack, marked = true }
        end
    end
end

local function OnMerchant()
    if not merchantOpen or Mode() == "off" then return end
    local va = Seller()
    if not va then return end
    local ok, list = Check("finding what Crafter's Journal says to sell", pcall(Candidates))
    if ok and #list > 0 then SellWithGearMatic(va, list) end
end

---------------------------------------------------------------------------
-- /mo cjvendor: every bag item Crafter's Journal says to sell to a vendor, and whether it's sold - or why not
---------------------------------------------------------------------------
local function Explain()
    local head = "|cffffd200Master Options:|r "
    local why = Mode() == "off" and "Off (Vendor and bank > Also sell what Crafter's Journal says to vendor)"
        or (not Seller() and "GearMatic's Sell junk is off") or nil
    print(head .. ("selling what Crafter's Journal says to vendor: %s%s."):format(Mode(), why and (" - nothing sold: " .. why) or ""))
    local bags = S.CraftersJournalBags()
    if not bags then print(head .. "Crafter's Journal's Inventory couldn't be read.") return end
    local shown, seen, all = 0, {}, S.BagSlots()
    for bag = 0, LAST_BAG do
        for slot = 1, (numSlots(bag) or 0) do
            local info = slotInfo(bag, slot)
            local id = info and info.itemID
            local e = id and bags[id]
            if e and not seen[id] and ((e.vendorN or 0) > 0 or e.aucOverrule) then
                seen[id] = true
                local okS, sell, reason = pcall(SellsAll, e, all[id])
                if not okS then sell, reason = false, "error: " .. tostring(sell) end
                print(("  %s x%d - %s"):format(info.hyperlink or ("item " .. id), e.count or 0,
                    sell and "|cff40ff40sold at the vendor|r" or ("|cffff6060not sold:|r " .. tostring(reason))))
                shown = shown + 1
            end
        end
    end
    if shown == 0 then print(head .. "nothing in your bags that Crafter's Journal says to sell to a vendor.") end
end
S.Command("cjvendor", Explain, "cjvendor - what Crafter's Journal says to sell to a vendor, and why each is (not) sold")

---------------------------------------------------------------------------
-- Will this bag slot be sold at the next vendor? - for Baganator's junk (GearMatic_Baganator's junk plugin): what
-- goes is greyed out with the junk coin, as GearMatic's own junk is. Kept per item until the bags or Crafter's
-- Journal's verdicts change.
---------------------------------------------------------------------------
local willSell, bagSlots = {}, nil
S.OnCraftersJournalBagsChanged(function() willSell, bagSlots = {}, nil end)
local function WouldSell(bag, slot, itemID)
    if type(bag) ~= "number" or bag < 0 or bag > LAST_BAG or Mode() == "off" or not Seller() then return false end
    local info = slotInfo(bag, slot)
    if not (info and info.itemID == itemID) then return false end
    local key = tostring(itemID) .. ":" .. Mode()
    local known = willSell[key]
    if known ~= nil then return known end
    local bags = S.CraftersJournalBags()
    local e = bags and bags[itemID]
    bagSlots = bagSlots or S.BagSlots()
    local ok, yes = pcall(SellsAll, e, bagSlots[itemID])
    known = ok and e and yes == true or false
    willSell[key] = known
    return known
end

MasterOptions_CraftersJournalVendorSell = { Candidates = Candidates, Explain = Explain, Mode = Mode, WouldSell = WouldSell }

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("MERCHANT_SHOW")
f:RegisterEvent("MERCHANT_CLOSED")
f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        ClearMarks() -- (a visit cut short by a disconnect)
    elseif event == "MERCHANT_SHOW" then
        merchantOpen = true
        -- (in Forever the vendor window can show a moment after MERCHANT_SHOW; GearMatic's pass is running by then)
        C_Timer.After(0.3, function() Check("at the vendor", pcall(OnMerchant)) end)
    else
        merchantOpen = false
        C_Timer.After(0.5, function() if not merchantOpen then ClearMarks() end end)
    end
end)
end)
