-- Master Options module (was the addon MasterOptions_GearMatic_Baganator): runs when GearMatic and Baganator are loaded.
MasterOptions_Module("GearMatic_Baganator", { "GearMatic", "Baganator" }, function(ADDON)

-- GearMatic <-> Baganator compatibility patch.
--
-- GearMatic already gives Baganator its upgrade chevron, BiS skull and upgrade plugin. Two things it has
-- that Baganator can't see:
--
-- 1. Junk: GearMatic's vendor sweep sells more than greys (its junk list, marked items, outgrown gear and
--    low-value items when turned on - and what Crafter's Journal says to vendor, CraftersJournal_VendorSell). Registered
--    as a Baganator junk plugin "GearMatic", so the junk coin
--    (and junk sorting) shows what GearMatic will sell (an item it keeps some of: no coin). Pick it in Baganator > Junk, or in /mo.
-- 2. Loadouts: GearMatic's own gear loadouts registered as a Baganator equipment-set source, so their
--    items get Baganator's equipment-set border and icon like Blizzard set items.
--
-- Only GearMatic's public tables are read (GearMatic = its namespace); nothing in GearMatic is changed.

local gm = _G.GearMatic
local api = _G.Baganator and _G.Baganator.API
if type(gm) ~= "table" or type(api) ~= "table" then return end

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON) -- (caught errors to /mo > Problems)

local function Settings() return gm.db and gm.db.profile end

---------------------------------------------------------------------------
-- 1. Junk: the same rules as GearMatic's VendorAutomation.SellJunk, item by item
---------------------------------------------------------------------------
local GetQuality = (C_Item and C_Item.GetItemQualityByID) or function(id) return select(3, GetItemInfo(id)) end

-- Baganator's sort puts junk at the other end of the bags. GearMatic decides stack by stack, by where they lie (with a keep amount
-- it sells the first ones and keeps the last): the same answer here moved a stack, which changed the answer, and the bags were
-- sorted over and over. So every stack of an item gets one answer: no coin while GearMatic keeps any of it back.

-- Kept back from any sale (its keepBlocks): TSM's vendor ignore list, or a keep amount
local function KeepsBack(bagID, slotID, itemID)
    local link = C_Container.GetContainerItemLink(bagID, slotID)
    local rules, bg = gm.TsmRules, gm.BestGold
    if rules and rules.IsVendorIgnored and rules.IsVendorIgnored(link) then return true end
    return (tonumber(bg and bg.KeepFor and bg.KeepFor(itemID, link)) or 0) > 0
end

-- what it picks by itself: not what a quest needs, starts one or teaches you something (its ruleKept; without a slot: true
-- when any copy is kept)
local function Picked(bagID, slotID, itemID)
    local link = C_Container.GetContainerItemLink(bagID, slotID)
    return not S.QuestKeeps(link, bagID, slotID) and not S.QuestKeeps(link) and not KeepsBack(bagID, slotID, itemID)
end

-- In an equipment set (GearMatic reads every set for each question: not asked about what can't be worn)
local IsEquippable = (C_Item and C_Item.IsEquippableItem) or IsEquippableItem
local function InSet(VA, bagID, slotID, itemID)
    if not VA.InEquipmentSet or (IsEquippable and not IsEquippable(itemID)) then return false end
    return VA.InEquipmentSet(bagID, slotID, itemID)
end

-- (asked for every slot at every redraw of the bags: the item's link is fetched only where something would sell it)
local function Sells(bagID, slotID, itemID)
    local VA, s = gm.VendorAutomation, Settings()
    if not (VA and s and itemID) then return false end
    if VA.IsSellIgnored and VA.IsSellIgnored(itemID) then return false end
    -- greys and the junk list (kept when the item is in an equipment set)
    local listed = VA.IsJunk and VA.IsJunk(itemID)
    if listed or GetQuality(itemID) == 0 then
        if InSet(VA, bagID, slotID, itemID) then return false end
        if listed or (VA.IsSellMarked and VA.IsSellMarked(itemID)) then return not KeepsBack(bagID, slotID, itemID) end
        return Picked(bagID, slotID, itemID)
    end
    -- items you marked to sell
    if VA.MarkSellCheck and VA.MarkSellCheck(bagID, slotID, itemID) then return not KeepsBack(bagID, slotID, itemID) end
    -- what Crafter's Journal says to vendor and Master Options has GearMatic sell (CraftersJournal_VendorSell; marked
    -- only at the vendor, so asked here)
    local cjv = _G.MasterOptions_CraftersJournalVendorSell
    if cjv and cjv.WouldSell and cjv.WouldSell(bagID, slotID, itemID) then
        return not KeepsBack(bagID, slotID, itemID)
    end
    if VA.IsSellMarked and VA.IsSellMarked(itemID) then return false end
    -- outgrown gear (only with GearMatic's "sell gear" on) and the low-value rule (has its own threshold); never a
    -- profession tool you need
    if (s.autoSellGear == true and VA.GearSellCheck and VA.GearSellCheck(bagID, slotID))
        or (VA.ValueSellCheck and VA.ValueSellCheck(bagID, slotID)) then
        local bg = gm.BestGold
        return not (bg and bg.ToolKept and bg.ToolKept(itemID)) and Picked(bagID, slotID, itemID)
    end
    return false
end

-- Never an error out of here: Baganator's bag icons take only a true as junk, but its sort (OrderBags.lua) takes the error's text for
-- a yes too and puts the item with the junk. An item that can't be judged is no junk; each error goes to /mo > Problems once a session
-- (this runs for every slot).
local told = {}
local function IsJunk(bagID, slotID, itemID)
    local ok, sells = pcall(Sells, bagID, slotID, itemID)
    if ok then return sells == true end
    local err = tostring(sells)
    if not told[err] then
        told[err] = true
        Check("judging whether GearMatic sells an item", false, err)
    end
    return false
end
if api.RegisterJunkPlugin then api.RegisterJunkPlugin("GearMatic", "gearmatic", IsJunk) end

---------------------------------------------------------------------------
-- 2. Loadouts as an equipment-set source
---------------------------------------------------------------------------
local byItem, names -- built on first use, dropped when a loadout changes

local function Build()
    byItem, names = {}, {}
    local store = gm.Loadouts and gm.Loadouts.Store
    if not (store and store.List and store.Get) then return end
    for _, name in ipairs(store.List()) do
        local e = store.Get(name)
        if type(e) == "table" then
            names[#names + 1] = name
            for slotID, s in pairs(e.slots or {}) do
                if type(s) == "table" and s.itemID and not (e.ignore and e.ignore[slotID]) then
                    local list = byItem[s.itemID] or {}
                    byItem[s.itemID] = list
                    local seen = false
                    for _, r in ipairs(list) do if r.name == name then seen = true end end
                    if not seen then list[#list + 1] = { name = name, iconTexture = e.icon } end
                end
            end
        end
    end
end

local function Changed()
    byItem, names = nil, nil
    S.RefreshBagButtons()
end

if api.RegisterItemSetSource then
    api.RegisterItemSetSource("GearMatic loadouts", "gearmatic_loadouts", function(_, _, itemLink)
        if not itemLink then return end
        local itemID = C_Item and C_Item.GetItemInfoInstant and C_Item.GetItemInfoInstant(itemLink)
        if not itemID then return end
        if not byItem then Check("reading GearMatic loadouts", pcall(Build)) end
        return byItem and byItem[itemID]
    end, function()
        if not names then Check("reading GearMatic loadouts", pcall(Build)) end
        return names or {}
    end)

    local store = gm.Loadouts and gm.Loadouts.Store
    if store then
        for _, fn in ipairs({ "Save", "Delete", "Rename", "SetIgnore", "SetIcon", "Import" }) do
            if type(store[fn]) == "function" then hooksecurefunc(store, fn, Changed) end
        end
    end
end
end)
