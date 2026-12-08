-- Master Options module: runs when Extended Vendor Forever is loaded.
MasterOptions_Module("ExtendedVendor_AmmoRestock", { "ExtendedVendorForever" }, function(ADDON)

-- Your best ammo on Extended Vendor's Restock list (Vendor and bank > Restock your best ammo:
-- MasterOptionsDB.ammoRestock ~= false).
--
-- Extended Vendor restocks what its Restock list names (an item and how many to have in your bags; its window's
-- Restock button buys the difference at a vendor that sells it - nothing is bought without that click). This keeps
-- one entry on that list for each kind of ammo you need, from Keep your best ammo (KeepFood): the kind your ranged weapon
-- fires, and the kind a better one waiting in your bags will (KeepFood's AmmoKinds):
--   * as a vendor opens: the best ammo it sells that you can use - of that kind, your level,
--     the most damage per second (GearMatic's Forever ammo table, else the tooltip)
--   * how many: Keep your best ammo's number, less what you carry of ammo at least as good (a stack of better arrows
--     from a drop counts); covered already: no entry
--   * a vendor with none of that kind leaves its entry as it is; a kind you no longer need (a bow swapped for a gun)
--     loses its entry; a better ammo replaces it; Keep your best ammo Off, or
--     this row off: the entry goes
-- Only the entry Master Options made is touched (MasterOptionsDB.ammoRestockItem[character] = { arrow = its item, bullet = its item }): an entry
-- of your own on the list, for any ammo, stays yours.
--
-- Your class reagents too (Vendor and bank > Restock your class reagents: MasterOptionsDB.reagentRestock ~= false):
-- an entry for each reagent a spell you know uses - Flash Powder for Vanish, Blinding Powder for Blind, Arcane Powder,
-- runes, candles, symbols, seeds, an Ankh... (REAGENTS below; of a spell's ranks, the reagent of the highest you know:
-- Ironwood Seed, not the Maple Seed of Rebirth's first rank). How many: REAGENTS' number, the total to carry (Extended
-- Vendor counts what you have). Extended Vendor buys it where a vendor sells it, at its Restock button.
--   * MasterOptionsDB.reagentRestockItems[character][item] = the number Master Options set; false = you took the entry
--     off the list (not put back, until this row is turned off and on)
--   * change an entry's number in Extended Vendor and it's yours; an entry of your own stays yours
--   * a spell no longer known, or this row off: its entry goes
--   * with the Legacy perk Reagent Economy (S.ReagentEconomy) what a vendor sells isn't needed any more: 2 to carry, as the perk
--     can stop after you die, until you log in again. All of it still: Blinding Powder (made, no vendor has it: the perk leaves
--     it out) and an Ankh (Reincarnation is cast right after dying)

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON) -- (caught errors to /mo > Problems)
local PROJECTILE_CLASS, AMMO_KIND = 6, { [2] = "arrow", [3] = "bullet" }
local MAX = 9999 -- (Extended Vendor's largest quantity)
local LAST_BAG = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4

local function On() return not (MasterOptionsDB and MasterOptionsDB.ammoRestock == false) end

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

-- the entries Master Options made: { arrow = item, bullet = item } (before 2.32.2: one item)
local function Mine()
    MasterOptionsDB = MasterOptionsDB or {}
    local all = type(MasterOptionsDB.ammoRestockItem) == "table" and MasterOptionsDB.ammoRestockItem or {}
    MasterOptionsDB.ammoRestockItem = all
    local key = S.CharacterKey()
    local was = all[key]
    if type(was) ~= "table" then
        all[key] = {}
        local kind = type(was) == "number" and Kind(was)
        if kind then all[key][kind] = was end
    end
    return all[key]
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

local function DropMine(entries, kind)
    local mine = Mine()
    local id = mine[kind]
    if not id then return false end
    local _, i = Find(entries, id)
    if i then table.remove(entries, i) end
    mine[kind] = nil
    return i ~= nil
end

-- One kind's entry, at an open vendor. True when the list changed.
local function UpdateKind(entries, kind, keep, level, dpsOf)
    local best, dps = BestOnSale({ [kind] = true }, level, dpsOf)
    if not best then return false end -- (none of it here: the entry stays as it is)
    local mine, changed = Mine(), false
    local want = math.min(MAX, keep - Carried(kind, best, dps, level, dpsOf))
    if mine[kind] and mine[kind] ~= best then changed = DropMine(entries, kind) end
    if want <= 0 then return DropMine(entries, kind) or changed end
    local entry = Find(entries, best)
    if entry and mine[kind] ~= best then return changed end -- (an entry of your own for it: yours)
    if entry then
        if entry.quantity == want then return changed end
        entry.quantity = want
    else
        entries[#entries + 1] = { itemID = best, quantity = want }
        mine[kind] = best
    end
    return true
end

-- The ammo entries, at an open vendor (or taken away). True when the list changed.
local function UpdateAmmo(entries)
    local kf = _G.MasterOptions_KeepFood
    local keep = kf and type(kf.Amount) == "function" and kf.Amount("keepAmmo") or 0
    local on = On() and keep > 0 and kf and type(kf.AmmoKinds) == "function" and type(kf.AmmoDps) == "function"
    local kinds, guess = {}, false
    if on then kinds, guess = kf.AmmoKinds() end
    local level = UnitLevel and UnitLevel("player") or 0
    if guess then -- (a hunter with no ranged weapon: the best of either kind here, not both)
        local best = BestOnSale(kinds, level, kf.AmmoDps)
        if not best then return false end
        kinds = { [Kind(best)] = true }
    end
    local changed = false
    for _, kind in ipairs({ "arrow", "bullet" }) do
        local now
        if kinds[kind] then now = UpdateKind(entries, kind, keep, level, kf.AmmoDps) else now = DropMine(entries, kind) end
        changed = now or changed
    end
    return changed
end

local SPARE = 2 -- (with Reagent Economy)
-- always: as many with Reagent Economy. [class] = { { how many to carry, { { spell IDs (its ranks) }, reagent }, { { a higher spell's IDs }, its reagent } } }
local REAGENTS = {
    ROGUE = {
        { 20, { { 1856, 1857, 26889 }, 5140 } },                                   -- Vanish: Flash Powder
        { 10, { { 2094 }, 5530 }, always = true },                                 -- Blind: Blinding Powder
    },
    MAGE = {
        { 40, { { 23028, 27127 }, 17020 } },                                       -- Arcane Brilliance: Arcane Powder
        { 10, { { 3561, 3562, 3563, 3565, 3566, 3567, 32271, 32272, 33690, 35715 }, 17031 } }, -- Teleport: Rune of Teleportation
        { 10, { { 10059, 11416, 11417, 11418, 11419, 11420, 32266, 32267, 33691, 35717 }, 17032 } }, -- Portal: Rune of Portals
        { 20, { { 130 }, 17056 } },                                                -- Slow Fall: Light Feather
    },
    PRIEST = {
        { 20, { { 1706 }, 17056 } },                                               -- Levitate: Light Feather
        { 40, { { 21562 }, 17028 }, { { 21564, 25392, 27681, 32999, 27683, 39374 }, 17029 } }, -- Prayer of ...: Holy, Sacred Candle
    },
    PALADIN = {
        { 5, { { 19752 }, 17033 } },                                               -- Divine Intervention: Symbol of Divinity
        { 40, { { 25782, 25916, 27141, 25894, 25918, 27143, 25898, 25895, 25890, 27145, 25899, 27169 }, 21177 } }, -- Greater Blessings: Symbol of Kings
    },
    DRUID = {
        { 20, { { 21849 }, 17021 }, { { 21850 }, 17026 }, { { 26991 }, 22148 } }, -- Gift of the Wild: Wild Berries, Thornroot, Quillvine
        { 5, { { 20484 }, 17034 }, { { 20739 }, 17035 }, { { 20742 }, 17036 }, { { 20747 }, 17037 }, { { 20748 }, 17038 },
            { { 26994 }, 22147 } },                                                -- Rebirth: Maple ... Ironwood, Flintweed Seed
    },
    SHAMAN = {
        { 5, { { 20608 }, 17030 }, always = true },                                -- Reincarnation: Ankh
        { 10, { { 131 }, 17057 } },                                                -- Water Breathing: Shiny Fish Scales
        { 10, { { 546 }, 17058 } },                                                -- Water Walking: Fish Oil
    },
    WARLOCK = {
        { 5, { { 1122 }, 5565 } },                                                 -- Inferno: Infernal Stone
        { 3, { { 18540 }, 16583 } },                                               -- Ritual of Doom: Demonic Figurine
    },
}

local function ReagentsOn() return not (MasterOptionsDB and MasterOptionsDB.reagentRestock == false) end

local function Known(spells)
    local f = IsPlayerSpell or IsSpellKnown
    if not f then return false end
    for _, id in ipairs(spells) do if f(id) then return true end end
    return false
end

-- the reagents you want to carry: { [item] = how many }
local function ReagentsWanted()
    local want = {}
    if not ReagentsOn() then return want end
    local class = UnitClass and select(2, UnitClass("player"))
    local perk = S.ReagentEconomy()
    for _, group in ipairs(REAGENTS[class] or {}) do
        local item
        for i = 2, #group do if Known(group[i][1]) then item = group[i][2] end end -- (the highest rank you know)
        if item then want[item] = math.max(want[item] or 0, perk and not group.always and math.min(SPARE, group[1]) or group[1]) end
    end
    return want
end

local function MyReagents()
    MasterOptionsDB = MasterOptionsDB or {}
    local all = type(MasterOptionsDB.reagentRestockItems) == "table" and MasterOptionsDB.reagentRestockItems or {}
    MasterOptionsDB.reagentRestockItems = all
    local key = S.CharacterKey()
    all[key] = type(all[key]) == "table" and all[key] or {}
    return all[key]
end

-- The reagent entries. True when the list changed.
local function UpdateReagents(entries)
    local mine, want, changed = MyReagents(), ReagentsWanted(), false
    for item, set in pairs(mine) do
        local entry, i = Find(entries, item)
        if set and entry and entry.quantity ~= set then
            mine[item] = nil                                 -- (its number changed in Extended Vendor: yours now)
        elseif not want[item] then
            if set and i then table.remove(entries, i); changed = true end
            mine[item] = nil
        elseif set and not entry then
            mine[item] = false                               -- (you took it off the list: not put back)
        end
    end
    for item, n in pairs(want) do
        local entry = Find(entries, item)
        if mine[item] == nil and not entry then
            entries[#entries + 1] = { itemID = item, quantity = n }
            mine[item] = n
            changed = true
        elseif mine[item] and entry and entry.quantity ~= n then -- (ours, a new number)
            entry.quantity, mine[item] = n, n
            changed = true
        end
    end
    if not ReagentsOn() then MasterOptionsDB.reagentRestockItems[S.CharacterKey()] = nil end -- (off: forget what you took off)
    return changed
end

-- Brings Master Options' entries up to date (ammo: at an open vendor). True when the list changed.
local function Update()
    local e = EVF()
    if not e or e.restockRun then return false end -- (never while Extended Vendor is buying)
    local entries = e:GetRestockEntries()
    local ammo = UpdateAmmo(entries)
    local reagents = UpdateReagents(entries)
    return ammo or reagents
end

local function UpdateNow()
    local ok, changed = pcall(Update)
    Check("keeping your ammo and reagents on Extended Vendor's Restock list", ok, changed)
    local e = EVF()
    if ok and changed and e and type(e.QueueRestockRefresh) == "function" then pcall(e.QueueRestockRefresh, e) end
end
local UpdateSoon = S.Debounce(UpdateNow, 0.3)

local f = CreateFrame("Frame")
f:RegisterEvent("MERCHANT_SHOW")
f:RegisterEvent("MERCHANT_UPDATE")           -- (its items' details arriving)
f:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")  -- (a bow for a gun at the vendor)
f:RegisterEvent("GET_ITEM_INFO_RECEIVED")
f:RegisterEvent("BAG_UPDATE_DELAYED")        -- (a better gun bought here)
local open = false
f:SetScript("OnEvent", function(_, event)
    if event == "MERCHANT_SHOW" then open = true
    elseif event == "MERCHANT_CLOSED" then open = false return end
    if open then UpdateSoon() end
end)
f:RegisterEvent("MERCHANT_CLOSED")

MasterOptions_AmmoRestock = {
    Update = function() return Update() end, -- (for the tests)
    Changed = UpdateNow, -- (the rows: Off takes the entries away, On puts the reagents in)
}
end)
