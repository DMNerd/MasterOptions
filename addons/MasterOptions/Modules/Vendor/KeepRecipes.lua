-- Master Options module: runs when Crafter's Journal is loaded.
MasterOptions_Module("KeepRecipes", { "CraftersJournal" }, function(ADDON)

-- One copy of a recipe that you or one of your other characters doesn't know yet is kept: not sold at a vendor
-- (GearMatic's selling, with GearMatic_SellGuard; Crafter's Journal's vendor selling), not offered for deletion
-- (DeleteCheapestItem_Protect), and kept in Crafter's Journal's verdicts (the tick in the bags). Vendor and bank > Keep
-- recipes your characters don't know.
--   * which recipes: Crafter's Journal's (MasterOptions_Shared.CraftersJournalRecipe: its recipe data, what you know,
--     and what your other characters knew when their profession window was last opened)
--   * one copy: a copy in your bank is the one kept (nothing kept in the bags then); else the first one in your bags
--     (bag 0 up, slot 1 up). Extra copies sell as before. GearMatic 6.13 keeps one copy of a recipe for your own
--     profession itself - this adds the ones your other characters need.
--
-- MasterOptionsDB.keepRecipes: false = off (nil: on, the default)

local S = MasterOptions_Shared
local numSlots = C_Container.GetContainerNumSlots
local slotInfo = C_Container.GetContainerItemInfo
local LAST_BAG = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4

local function Enabled() return not (MasterOptionsDB and MasterOptionsDB.keepRecipes == false) end

local function Count(itemID, bank)
    local f = (C_Item and C_Item.GetItemCount) or GetItemCount
    if not f then return 0 end
    local ok, n = pcall(f, itemID, bank, false, bank, bank)
    return ok and tonumber(n) or 0
end

-- who doesn't know it: "you", "Alt", "you and Alt" (nil: nobody, or not a recipe)
local function Who(itemID)
    if not Enabled() then return nil end
    local r = S.CraftersJournalRecipe(itemID)
    if not r then return nil end
    local names = {}
    if r.you then names[1] = "you" end
    for _, a in ipairs(r.alts) do names[#names + 1] = a end
    if #names == 0 then return nil end
    if #names == 1 then return names[1] end
    return table.concat(names, ", ", 1, #names - 1) .. " and " .. names[#names]
end

-- how many to keep in the bags: 1, or 0 (nobody needs it, or a copy is in the bank)
local function Need(itemID)
    itemID = tonumber(itemID)
    if not itemID or not Who(itemID) then return 0 end
    if Count(itemID, true) - Count(itemID, false) > 0 then return 0 end
    return 1
end

local function Why(itemID)
    local who = Need(itemID) > 0 and Who(itemID)
    if not who then return nil end
    return ("a recipe %s %s know yet"):format(who, who == "you" and "don't" or (who:find(" and ") and "don't" or "doesn't"))
end

-- this bag slot holds the copy that's kept: the first in the bags
local function KeepsSlot(itemID, bag, slot)
    if Need(itemID) <= 0 then return false end
    for b = 0, LAST_BAG do
        for s = 1, (numSlots(b) or 0) do
            local info = slotInfo(b, s)
            if info and info.itemID == itemID then return b == bag and s == slot end
        end
    end
    return false
end

MasterOptions_KeepRecipes = { Enabled = Enabled, Need = Need, Why = Why, KeepsSlot = KeepsSlot, Who = Who }
end)
