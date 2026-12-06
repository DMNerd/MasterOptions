-- Master Options module: runs when Extended Vendor Forever is loaded.
MasterOptions_Module("ExtendedVendor_AmmoRestock", { "ExtendedVendorForever" }, function(ADDON)

-- Your best ammo on Extended Vendor's Restock list (Vendor and bank > Restock your best ammo:
-- MasterOptionsDB.ammoRestock ~= false).
--
-- Extended Vendor restocks what its Restock list names (an item and how many to have in your bags; its window's
-- Restock button buys the difference at a vendor that sells it - nothing is bought without that click). This keeps
-- one entry on that list for ammo, from Keep your best ammo (KeepFood):
--   * as a vendor opens: the best ammo it sells that you can use - the kind your ranged weapon fires, your level,
--     the most damage per second (GearMatic's Forever ammo table, else the tooltip)
--   * how many: Keep your best ammo's number, less what you carry of ammo at least as good (a stack of better arrows
--     from a drop counts); covered already: no entry
--   * a vendor with no ammo for you leaves the entry as it is; a better ammo replaces it; Keep your best ammo Off, or
--     this row off: the entry goes
-- Only the entry Master Options made is touched (MasterOptionsDB.ammoRestockItem[character] = its item): an entry
-- of your own on the list, for any ammo, stays yours.

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON) -- (caught errors to /mo > Problems)
local PROJECTILE_CLASS, AMMO_KIND = 6, { [2] = "arrow", [3] = "bullet" }
local MAX = 9999 -- (Extended Vendor's largest quantity)
local LAST_BAG = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4

local function On() return not (MasterOptionsDB and MasterOptionsDB.ammoRestock == false) end

local function Mine(value)
    MasterOptionsDB = MasterOptionsDB or {}
    MasterOptionsDB.ammoRestockItem = type(MasterOptionsDB.ammoRestockItem) == "table" and MasterOptionsDB.ammoRestockItem or {}
    local key = S.CharacterKey()
    if value ~= nil then MasterOptionsDB.ammoRestockItem[key] = value or nil end
    return MasterOptionsDB.ammoRestockItem[key]
end

local function EVF()
    local e = _G.EVF
    if type(e) == "table" and type(e.GetRestockEntries) == "function" and type(e.charDB) == "table" then return e end
end

local function Kind(id)
    local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not f then return nil end
    local _, _, _, _, _, classID, subclassID = f(id)
    return classID == PROJECTILE_CLASS and AMMO_KIND[subclassID] or nil
end

-- the level an item needs (nil: the game hasn't got it yet - not chosen until it has)
local function Level(id)
    local f = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    local name, _, _, _, lvl = nil, nil, nil, nil, nil
    if f then name, _, _, _, lvl = f(id) end
    if not name then return nil end
    return tonumber(lvl) or 0
end

-- the best ammo this vendor sells for you: id, dps (nil: none)
local function BestOnSale(kinds, level, dpsOf)
    local best, bestDps, bestLvl
    for i = 1, (GetMerchantNumItems and GetMerchantNumItems() or 0) do
        local id = GetMerchantItemID and GetMerchantItemID(i)
        if not id and GetMerchantItemLink then
            local link = GetMerchantItemLink(i)
            id = link and tonumber(link:match("item:(%d+)"))
        end
        local kind = id and Kind(id)
        local lvl = kind and kinds[kind] and Level(id)
        if lvl and lvl <= level then
            local dps = dpsOf(id) or 0
            if not best or dps > bestDps or (dps == bestDps and lvl > bestLvl) then best, bestDps, bestLvl = id, dps, lvl end
        end
    end
    return best, bestDps
end

-- what you carry of ammo of that kind, other than `id`, at least as good as `dps`
local function Carried(kind, id, dps, level, dpsOf)
    local have = 0
    for bag = 0, LAST_BAG do
        for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local item = info and info.itemID
            local lvl = item and Kind(item) == kind and Level(item)
            if lvl and lvl <= level and item ~= id and (dpsOf(item) or 0) >= dps then
                have = have + (info.stackCount or 1)
            end
        end
    end
    return have
end

local function Find(entries, id)
    for i, e in ipairs(entries) do if e.itemID == id then return e, i end end
end

local function DropMine(entries)
    local id = Mine()
    if not id then return false end
    local _, i = Find(entries, id)
    if i then table.remove(entries, i) end
    Mine(false)
    return i ~= nil
end

-- Brings the entry up to date at an open vendor (or takes it away). True when the list changed.
local function Update()
    local e = EVF()
    if not e or e.restockRun then return false end -- (never while Extended Vendor is buying)
    local entries = e:GetRestockEntries()
    local kf = _G.MasterOptions_KeepFood
    local keep = kf and type(kf.Amount) == "function" and kf.Amount("keepAmmo") or 0
    if not On() or keep <= 0 or not (kf and type(kf.AmmoKinds) == "function" and type(kf.AmmoDps) == "function") then
        return DropMine(entries)
    end
    local level = UnitLevel and UnitLevel("player") or 0
    local best, dps = BestOnSale(kf.AmmoKinds(), level, kf.AmmoDps)
    if not best then return false end -- (no ammo for you here: the entry stays as it is)
    local have = Carried(Kind(best), best, dps, level, kf.AmmoDps)
    local want = math.min(MAX, keep - have)
    local changed = false
    if Mine() and Mine() ~= best then changed = DropMine(entries) end
    if want <= 0 then return DropMine(entries) or changed end
    local entry = Find(entries, best)
    if entry and Mine() ~= best then return changed end -- (an entry of your own for it: yours)
    if entry then
        if entry.quantity == want then return changed end
        entry.quantity = want
    else
        entries[#entries + 1] = { itemID = best, quantity = want }
        Mine(best)
    end
    return true
end

local UpdateSoon = S.Debounce(function()
    local ok, changed = pcall(Update)
    Check("keeping your ammo on Extended Vendor's Restock list", ok, changed)
    local e = EVF()
    if ok and changed and e and type(e.QueueRestockRefresh) == "function" then pcall(e.QueueRestockRefresh, e) end
end, 0.3)

local f = CreateFrame("Frame")
f:RegisterEvent("MERCHANT_SHOW")
f:RegisterEvent("MERCHANT_UPDATE")           -- (its items' details arriving)
f:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")  -- (a bow for a gun at the vendor)
f:RegisterEvent("GET_ITEM_INFO_RECEIVED")
local open = false
f:SetScript("OnEvent", function(_, event)
    if event == "MERCHANT_SHOW" then open = true
    elseif event == "MERCHANT_CLOSED" then open = false return end
    if open then UpdateSoon() end
end)
f:RegisterEvent("MERCHANT_CLOSED")

MasterOptions_AmmoRestock = {
    Update = function() return Update() end, -- (for the tests, and the row: Off takes the entry away)
    Changed = function() local e = EVF(); if e then pcall(DropMine, e:GetRestockEntries()) end end,
}
end)
