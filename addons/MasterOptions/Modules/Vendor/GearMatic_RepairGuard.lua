-- Master Options module: runs when GearMatic is loaded.
MasterOptions_Module("GearMatic_RepairGuard", { "GearMatic" }, function(ADDON)

-- GearMatic's automatic repair waits while you carry an upgrade for a damaged piece you wear: repairing the piece you
-- are about to replace is money thrown away (Vendor and bank > Repair waits for upgrades in your bags; on by default).
--   * an upgrade: Pawn's word (an upgrade for a scale you show) or GearMatic's own (its bag marker: an upgrade for
--     you - not for an alt)
--   * only when it would go where a worn piece is damaged (that slot's durability below its most): an upgrade for
--     an undamaged slot, or a ring, holds nothing back; nor does one you can't wear yet
--   * never once something you wear is below 30% durability: an upgrade you carry but don't equip (one to sell) would
--     hold repairs back at every vendor until your gear breaks
--   * chat says which, so you can equip it; equip it while the vendor is open and GearMatic repairs then (what's
--     left to repair, without the replaced piece's cost)
-- GearMatic repairs at MERCHANT_SHOW through its VendorAutomation.AutoRepair, called as a field of its table: that
-- call is wrapped (nothing of GearMatic's own is changed); with this off it runs as always.

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON) -- (caught errors to /mo > Problems)
local gm = S.GearMatic()
local va = gm and gm.VendorAutomation
if type(va) ~= "table" or type(va.AutoRepair) ~= "function" then return end

local numSlots = C_Container.GetContainerNumSlots
local slotInfo = C_Container.GetContainerItemInfo
local Instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
local LAST_BAG = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4

local function On() return not (MasterOptionsDB and MasterOptionsDB.repairWaitsForUpgrade == false) end
local function Say(text) print("|cff4da6ffMaster Options|r: " .. text) end

-- where an item of an equip location goes (inventory slots)
local SLOTS = {
    INVTYPE_HEAD = { 1 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 },
    INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_CLOAK = { 15 },
    INVTYPE_WEAPON = { 16, 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
    INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
    INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 },
}

local function Damaged(slot)
    if not GetInventoryItemDurability then return false end
    local cur, max = GetInventoryItemDurability(slot)
    return cur ~= nil and max ~= nil and max > 0 and cur < max
end

-- something you wear is close to breaking
local LOW = 0.3
local function Worn()
    for slot = 1, 18 do
        if Damaged(slot) then
            local cur, max = GetInventoryItemDurability(slot)
            if cur / max < LOW then return true end
        end
    end
    return false
end

-- an upgrade for you (Pawn, or GearMatic's own marker)
local function Upgrade(link, bag, slot)
    if type(_G.PawnGetItemData) == "function" and type(_G.PawnIsItemAnUpgrade) == "function" then
        local ok, item = pcall(_G.PawnGetItemData, link)
        if ok and type(item) == "table" then
            local ok2, up = pcall(_G.PawnIsItemAnUpgrade, item)
            if ok2 and type(up) == "table" and next(up) ~= nil then return true end
        end
    end
    local bo = gm.BagOverlay
    if type(bo) == "table" and type(bo.MarkerVerdict) == "function" then
        local ok, v = pcall(bo.MarkerVerdict, link, bag, slot)
        if ok and type(v) == "table" and v.upgrade then return true end
    end
    return false
end

-- the first upgrade in your bags for a damaged piece you wear: its link, or nil
local function Waiting()
    if Worn() then return nil end
    for bag = 0, LAST_BAG do
        for slot = 1, (numSlots(bag) or 0) do
            local info = slotInfo(bag, slot)
            local link = info and info.hyperlink
            local loc = link and Instant and select(4, Instant(link))
            local goes = loc and SLOTS[loc]
            if goes then
                local damaged = false
                for _, inv in ipairs(goes) do if Damaged(inv) then damaged = true end end
                if damaged and not S.GearForLater(link) and Upgrade(link, bag, slot) then return link end
            end
        end
    end
end

local merchantOpen, held = false, false
local original = va.AutoRepair
va.AutoRepair = function(...)
    if On() then
        local ok, link = pcall(Waiting)
        if not ok then Check("checking your bags for upgrades", false, link)
        elseif link then
            held = true
            Say(("repair held back: %s in your bags replaces a damaged piece you wear - equip it, and GearMatic repairs the rest (Vendor and bank > Repair waits for upgrades)."):format(link))
            return
        end
    end
    held = false
    return original(...)
end

local f = CreateFrame("Frame")
f:RegisterEvent("MERCHANT_SHOW")
f:RegisterEvent("MERCHANT_CLOSED")
f:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
f:SetScript("OnEvent", function(_, event)
    if event == "MERCHANT_SHOW" then merchantOpen = true
    elseif event == "MERCHANT_CLOSED" then merchantOpen, held = false, false
    elseif merchantOpen and held then
        -- (equipped at the vendor: GearMatic's repair again - held once more if another upgrade still waits)
        C_Timer.After(0.5, function()
            if merchantOpen and held then Check("repairing after you equipped", pcall(va.AutoRepair)) end
        end)
    end
end)

MasterOptions_RepairGuard = { Waiting = Waiting } -- (for the tests)
end)
