-- Master Options module: runs when Crafter's Journal is loaded.
MasterOptions_Module("CraftersJournal_BankMats", { "CraftersJournal" }, function(ADDON)

-- Crafter's Journal's materials into and out of the bank: two buttons under the bank window (the game's or
-- Baganator's) while the bank is open. Crafter's Journal itself does nothing at the bank (it reads your bags only).
--
-- How many of each item: what the routes you started and your shopping lists there still need, from your skill
-- (CraftersJournal_Keep's reading of them: the whole route, not just the step you're on).
--   Store mats   what they need, of what you carry: into the bank, up to what they need less what's in the bank
--                already (more than that stays in your bags - Crafter's Journal's Inventory offers it for selling)
--   Take mats    what they need and you don't carry, out of the bank
-- Never stored: what the open bank tab can't take (bound items in the account bank). A stack at a time (split when
-- only part of it goes), stopping when the bank or your bags are full, the bank closes or a fight starts.

local numSlots = C_Container.GetContainerNumSlots
local slotInfo = C_Container.GetContainerItemInfo
local numFree = C_Container.GetContainerNumFreeSlots
local useItem = C_Container.UseContainerItem or UseContainerItem
local split = C_Container.SplitContainerItem
local pickup = C_Container.PickupContainerItem

local _, Check = MasterOptions_Shared.ErrorReporters(ADDON) -- (caught errors to /mo > Problems)

---------------------------------------------------------------------------
-- The bank (the tab type open in the bank window, yours or the account's)
---------------------------------------------------------------------------
local function BankWindow()
    if BankFrame and BankFrame:IsVisible() then return BankFrame end
    local skins = _G.Baganator and Baganator.API and Baganator.API.Skins
    local ok, skin = false, nil
    if skins and skins.GetCurrentSkin then ok, skin = pcall(skins.GetCurrentSkin) end
    if ok and type(skin) == "string" then
        for _, view in ipairs({ "Single", "Category" }) do
            local f = _G["Baganator_" .. view .. "ViewBankViewFrame" .. skin]
            if type(f) == "table" and f.IsVisible and f:IsVisible() then return f end
        end
    end
end

local function BankType()
    local win = BankWindow()
    for _, w in ipairs({ win ~= BankFrame and win or nil, BankFrame }) do
        if w and w.GetBankType then
            local ok, t = pcall(w.GetBankType, w)
            if ok and t ~= nil then return t end
        elseif w and w.GetActiveBankType then
            local ok, t = pcall(w.GetActiveBankType, w)
            if ok and t ~= nil then return t end
        end
    end
    return Enum and Enum.BankType and Enum.BankType.Character
end

local function BankBags(bankType)
    if bankType ~= nil and C_Bank and C_Bank.FetchPurchasedBankTabIDs then
        local ok, ids = pcall(C_Bank.FetchPurchasedBankTabIDs, bankType)
        if ok and type(ids) == "table" and #ids > 0 then return ids end
    end
    local bags = { BANK_CONTAINER or -1 }
    local first = (NUM_BAG_SLOTS or 4) + 1
    for b = first, first + (NUM_BANKBAGSLOTS or 7) - 1 do bags[#bags + 1] = b end
    return bags
end

local function Allowed(bankType, bag, slot)
    local allowed = C_Bank and C_Bank.IsItemAllowedInBankType
    if not (allowed and bankType ~= nil and ItemLocation and ItemLocation.CreateFromBagAndSlot) then return true end
    local ok, yes = pcall(allowed, bankType, ItemLocation:CreateFromBagAndSlot(bag, slot))
    return not ok or yes ~= false
end

local function BagIDs()
    local out = {}
    for bag = 0, (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4) do out[#out + 1] = bag end
    return out
end

---------------------------------------------------------------------------
-- How many of each item
---------------------------------------------------------------------------
local function Count(itemID, withBank)
    local count = (C_Item and C_Item.GetItemCount) or GetItemCount
    return count and count(itemID, withBank) or 0
end
local function BagCount(itemID) return Count(itemID, false) end
local function BankCount(itemID) return math.max(0, Count(itemID, true) - Count(itemID, false)) end

local function Keep() return _G.MasterOptions_CraftersJournalKeep end
local function Need(itemID)
    local k = Keep()
    return k and k.Need(itemID) or 0
end

-- into the bank, of `inBags`: up to what's needed, less what's there already
local function HowManyIn(need, inBags, inBank) return math.max(0, math.min(inBags, need - inBank)) end
-- out of the bank, of `inBank`: what's needed and not carried
local function HowManyOut(need, inBank, inBags) return math.max(0, math.min(inBank, need - inBags)) end

-- the items in `bags`: { { itemID, count, slots = { { bag, slot } } } } - `leave(id, bag, slot)` true: not that one
local function Gather(bags, leave)
    local byID, order = {}, {}
    for _, bag in ipairs(bags) do
        for slot = 1, (numSlots(bag) or 0) do
            local info = slotInfo(bag, slot)
            local id = info and info.itemID
            if id and not (leave and leave(id, bag, slot)) then
                local e = byID[id]
                if not e then e = { itemID = id, count = 0, slots = {} }; byID[id] = e; order[#order + 1] = e end
                e.count = e.count + (info.stackCount or 1)
                e.slots[#e.slots + 1] = { bag = bag, slot = slot }
            end
        end
    end
    return order
end

local function Wanted(items, howMany)
    local out = {}
    for _, e in ipairs(items) do
        local need = Need(e.itemID)
        e.want = need > 0 and howMany(need, e.count, e.itemID) or 0
        if e.want > 0 then out[#out + 1] = e end
    end
    return out
end

local function StoreList(bankType)
    return Wanted(Gather(BagIDs(), function(_, bag, slot) return not Allowed(bankType, bag, slot) end),
        function(need, count, id) return HowManyIn(need, count, BankCount(id)) end)
end

local function TakeList(bankType)
    return Wanted(Gather(BankBags(bankType)),
        function(need, count, id) return HowManyOut(need, count, BagCount(id)) end)
end

-- where `n` of an item can go in `bags`: a free slot (in a bag that takes anything), or a stack of it with room
local function Spot(bags, itemID, n)
    for _, bag in ipairs(bags) do
        local free, family = numFree(bag)
        if (free or 0) > 0 and (family or 0) == 0 then
            for slot = 1, (numSlots(bag) or 0) do
                if not slotInfo(bag, slot) then return bag, slot end
            end
        end
    end
    local max = C_Item and C_Item.GetItemMaxStackSizeByID and C_Item.GetItemMaxStackSizeByID(itemID)
    for _, bag in ipairs(bags) do
        for slot = 1, (numSlots(bag) or 0) do
            local info = slotInfo(bag, slot)
            if info and info.itemID == itemID and not info.isLocked and max and (info.stackCount or 0) + n <= max then
                return bag, slot
            end
        end
    end
end

---------------------------------------------------------------------------
-- Moving them: a stack at a time, split when only part of it goes
---------------------------------------------------------------------------
local bankOpen, run = false, 0
local function Say(text) print("|cff4da6ffMaster Options|r: " .. text) end

local function Move(list, toBank, bankType)
    run = run + 1 -- (one move at a time: a running one stops)
    local me, moved, full = run, 0, false
    local into = toBank and BankBags(bankType) or BagIDs()
    local function Done()
        local where = toBank and "into your bank" or "out of your bank"
        if moved > 0 then
            Say(("moved %d item%s your Crafter's Journal plans need %s%s."):format(moved, moved == 1 and "" or "s", where,
                full and (toBank and " - your bank is full" or " - your bags are full") or ""))
        elseif full then
            Say(toBank and "your bank is full - nothing moved." or "your bags are full - nothing moved.")
        else
            Say(("nothing your Crafter's Journal plans need to move %s."):format(where))
        end
    end
    local function Step()
        if me ~= run or not bankOpen or (InCombatLockdown and InCombatLockdown()) then return Done() end
        local e = list[1]
        if not e then return Done() end
        local from = e.slots[1]
        if e.want <= 0 or not from then table.remove(list, 1); return Step() end
        local info = slotInfo(from.bag, from.slot)
        if not info or info.itemID ~= e.itemID or info.isLocked then table.remove(e.slots, 1); return Step() end
        local n = math.min(info.stackCount or 1, e.want)
        local bag, slot = Spot(into, e.itemID, n)
        if not bag then full = true; return Done() end
        if n == (info.stackCount or 1) then
            -- (the whole stack: the game puts it away, stacking it with what's there)
            if toBank then useItem(from.bag, from.slot, nil, bankType, false) else useItem(from.bag, from.slot) end
            table.remove(e.slots, 1)
        else
            split(from.bag, from.slot, n) -- (part of it: split off, put down)
            pickup(bag, slot)
            if CursorHasItem and CursorHasItem() then ClearCursor() end
        end
        e.want, moved = e.want - n, moved + n
        C_Timer.After(0.2, Step)
    end
    Step()
end

-- a button's action: not in a fight, not with something on the cursor (it would be put down somewhere)
local function Ready()
    if not bankOpen then return false end
    if InCombatLockdown and InCombatLockdown() then Say("not in a fight.") return false end
    if CursorHasItem and CursorHasItem() then Say("put down what you're holding first.") return false end
    if not Keep() then Say("turn on the module CraftersJournal_Keep (/mo > Modules) - it reads what your plans need.") return false end
    return true
end

local function Store()
    if not Ready() then return end
    local k = Keep(); if k.Refresh then k.Refresh() end
    local bankType = BankType()
    Move(StoreList(bankType), true, bankType)
end

local function Take()
    if not Ready() then return end
    local k = Keep(); if k.Refresh then k.Refresh() end
    local bankType = BankType()
    Move(TakeList(bankType), false, bankType)
end

---------------------------------------------------------------------------
-- The buttons: under the bank window, while the bank is open
---------------------------------------------------------------------------
-- (Baganator's bank window doesn't set a strata: MEDIUM, as the action bars - under a window near the screen's
-- bottom the buttons were behind the action bar, so they go at least to HIGH)
local STRATA = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
local function Strata(win)
    local s = win.GetFrameStrata and win:GetFrameStrata()
    return (STRATA[s] or 0) >= STRATA.HIGH and s or "HIGH"
end

local buttons
local function Button(name, label, action, lines)
    local b = CreateFrame("Button", name, UIParent, "UIPanelButtonTemplate")
    b:SetSize(100, 22)
    b:SetText(label)
    b:SetScript("OnClick", function()
        GameTooltip:Hide()
        Check(label, pcall(action))
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(label, 1, 0.82, 0)
        for _, l in ipairs(lines) do GameTooltip:AddLine(l, 1, 1, 1, true) end
        GameTooltip:AddLine("Master Options - Crafter's Journal's plans", 0.5, 0.5, 0.5)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

local function ShowButtons(tries)
    local win = BankWindow()
    if not win then
        -- (the bank window not up yet: a bag addon slower to show it) - try again, a few times
        tries = tries or 0
        if bankOpen and tries < 4 then
            C_Timer.After(0.5, function() Check("the bank buttons", pcall(ShowButtons, tries + 1)) end)
        end
        return
    end
    if not buttons then
        local take = Button("MasterOptionsTakeMats", "Take mats", Take, {
            "What the routes you started and your shopping lists in Crafter's Journal still need, out of the bank - only as many as you don't carry already." })
        local store = Button("MasterOptionsStoreMats", "Store mats", Store, {
            "What the routes you started and your shopping lists in Crafter's Journal still need, into the bank - more than they need stays in your bags, to be sold." })
        buttons = { take = take, store = store } -- (only once they're whole)
    end
    local strata = Strata(win)
    buttons.take:ClearAllPoints()
    buttons.take:SetPoint("TOPRIGHT", win, "BOTTOMRIGHT", 0, -2)
    buttons.store:ClearAllPoints()
    buttons.store:SetPoint("TOPRIGHT", buttons.take, "TOPLEFT", -4, 0)
    for _, b in pairs(buttons) do b:SetFrameStrata(strata); b:Show() end
end
local function HideButtons() if buttons then for _, b in pairs(buttons) do b:Hide() end end end

MasterOptions_CraftersJournalBank = { Take = Take, Store = Store, HowManyIn = HowManyIn, HowManyOut = HowManyOut } -- (for the tests)

local f = CreateFrame("Frame")
f:RegisterEvent("BANKFRAME_OPENED")
f:RegisterEvent("BANKFRAME_CLOSED")
f:SetScript("OnEvent", function(_, event)
    if event == "BANKFRAME_OPENED" then
        bankOpen = true
        -- (after the bank window - Baganator's too - is up)
        C_Timer.After(0.8, function() Check("the bank buttons", pcall(ShowButtons)) end)
    else
        bankOpen = false
        run = run + 1
        HideButtons()
    end
end)
end)
