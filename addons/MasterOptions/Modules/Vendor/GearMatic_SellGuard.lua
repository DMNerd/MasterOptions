-- Master Options module: runs when GearMatic is loaded.
MasterOptions_Module("GearMatic_SellGuard", { "GearMatic" }, function(ADDON)

-- GearMatic's official way for another addon to keep an item its gear and low-value selling rules would sell:
-- VendorAutomation.RegisterSellGuard(name, fn(link, bag, slot)) -> true keeps it (any guard keeping it wins).
-- Master Options' guard keeps:
--   * anything on the never-sell list (Modules\Vendor\NeverSell.lua; also in GearMatic's sellIgnore - this is the
--     second lock)
--   * materials your Crafter's Journal routes and shopping lists still need (Modules\CraftersJournal\CraftersJournal_Keep.lua),
--     your best food and drink (Modules\Vendor\KeepFood.lua), and one copy of a recipe one of your characters doesn't
--     know (Modules\Vendor\KeepRecipes.lua)
--   * crafting materials, with Vendor and bank > Never auto-sell crafting materials (MasterOptions_Shared.KeepsMaterial)
--   * gear Pawn says is an upgrade, or already your best or second-best item, for a scale you show - an
--     off-spec piece in your bags, which GearMatic's own scoring (one spec) can call outgrown
--   * gear that is an upgrade for you or an alt, best in slot, or for you within a few levels (S.GearMaticKeeps): its gear
--     rule goes by item level alone, and its low-value rule's own check can be answered "no" while GearMatic is busy
-- GearMatic asks guards only in those two rules: its junk list and items you marked "always sell" stay yours.

local function ItemID(link) return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil end

local PawnKeeps = MasterOptions_Shared.KeepsGear -- (Pawn or GearMatic: Master Options' shared check)

local function Keeps(link, bag, slot)
    local id = ItemID(link)
    if id then
        local ns = _G.MasterOptions_NeverSell
        if ns and ns.Has and ns.Has(id) then return true end
        -- (a recipe one of your characters doesn't know: one copy kept, the first in the bags - the rest sell)
        local recipes = _G.MasterOptions_KeepRecipes
        if recipes and recipes.KeepsSlot(id, bag, slot) then return true end
        if MasterOptions_Shared.KeptForYou(id, true) then return true end
        if MasterOptions_Shared.KeepsMaterial(id) then return true end -- (Never auto-sell crafting materials)
    end
    if PawnKeeps(link) then return true end
    local equippable = (C_Item and C_Item.IsEquippableItem) or _G.IsEquippableItem
    if id and equippable and equippable(link) then return (MasterOptions_Shared.GearMaticKeeps(link, bag, slot, id, true)) end
    return false
end

local gm = _G.GearMatic
local va = type(gm) == "table" and gm.VendorAutomation
if type(va) == "table" and type(va.RegisterSellGuard) == "function" then
    va.RegisterSellGuard("MasterOptions", function(link, bag, slot)
        local ok, keep = pcall(Keeps, link, bag, slot)
        if not ok then
            if _G.MasterOptions_ReportError then MasterOptions_ReportError(ADDON, "GearMatic's sell guard", keep) end
            return true -- (an error keeps the item: never sold by a guess)
        end
        return keep
    end)
end
end)
