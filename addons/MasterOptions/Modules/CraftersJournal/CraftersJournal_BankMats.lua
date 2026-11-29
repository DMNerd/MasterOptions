-- Master Options module: runs when Crafter's Journal is loaded.
MasterOptions_Module("CraftersJournal_BankMats", { "CraftersJournal" }, function(ADDON)

-- Crafter's Journal's materials out of the bank: a Take mats button in the bank window while the bank is open -
-- beside Baganator's Deposit Reagents (in its bottom bar), else under the window (the game's). Crafter's Journal itself
-- does nothing at the bank (it reads your bags only). Putting materials away is Deposit Reagents' job.
--
-- How many of each item: what your Crafter's Journal plans still need (CraftersJournal_Keep's reading: the routes you
-- started or have open, the shopping lists, the whole route from your skill) less what you carry. A stack at a time
-- (split when only part of it goes), stopping when your bags are full, the bank closes or a fight starts.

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

-- Baganator's Deposit Reagents button, shown in the bank window's bottom bar (on the view open in it)
local function DepositButton(win)
    if not (win and win.GetChildren) then return nil end
    for _, child in ipairs({ win:GetChildren() }) do
        local b = type(child) == "table" and child.DepositReagentsButton
        if type(b) == "table" and b.IsVisible and b:IsVisible() then return b end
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

local function BagIDs()
    local out = {}
    for bag = 0, (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4) do out[#out + 1] = bag end
    return out
end

---------------------------------------------------------------------------
-- How many of each item
---------------------------------------------------------------------------
local function BagCount(itemID)
    local count = (C_Item and C_Item.GetItemCount) or GetItemCount
    return count and count(itemID, false) or 0
end

local function Keep() return _G.MasterOptions_CraftersJournalKeep end

-- out of the bank, of `inBank`: what's needed and not carried
local function HowManyOut(need, inBank, inBags) return math.max(0, math.min(inBank, need - inBags)) end

-- the bank's items with how many to take: { { itemID, count, want, slots = { { bag, slot } } } }
local function TakeList(bankType)
    local k = Keep()
    local byID, order = {}, {}
    for _, bag in ipairs(BankBags(bankType)) do
        for slot = 1, (numSlots(bag) or 0) do
            local info = slotInfo(bag, slot)
            local id = info and info.itemID
            if id then
                local e = byID[id]
                if not e then e = { itemID = id, count = 0, slots = {} }; byID[id] = e; order[#order + 1] = e end
                e.count = e.count + (info.stackCount or 1)
                e.slots[#e.slots + 1] = { bag = bag, slot = slot }
            end
        end
    end
    local out = {}
    for _, e in ipairs(order) do
        local need = k.Need(e.itemID)
        e.want = need > 0 and HowManyOut(need, e.count, BagCount(e.itemID)) or 0
        if e.want > 0 then out[#out + 1] = e end
    end
    return out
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

local function Move(list)
    run = run + 1 -- (one move at a time: a running one stops)
    local me, moved, full = run, 0, false
    local into = BagIDs()
    local function Done()
        if moved > 0 then
            Say(("took %d item%s your Crafter's Journal plans need out of your bank%s."):format(moved, moved == 1 and "" or "s",
                full and " - your bags are full" or ""))
        elseif full then
            Say("your bags are full - nothing taken.")
        else
            Say("nothing your Crafter's Journal plans need is in your bank (or you carry it already).")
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
            useItem(from.bag, from.slot) -- (the whole stack: the game puts it in your bags)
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

-- not in a fight, not with something on the cursor (it would be put down somewhere)
local function Take()
    if not bankOpen then return end
    if InCombatLockdown and InCombatLockdown() then Say("not in a fight.") return end
    if CursorHasItem and CursorHasItem() then Say("put down what you're holding first.") return end
    local k = Keep()
    if not k then Say("turn on the module CraftersJournal_Keep (/mo > Modules) - it reads what your plans need.") return end
    if k.Refresh then k.Refresh() end
    Move(TakeList(BankType()))
end

---------------------------------------------------------------------------
-- The button: beside Deposit Reagents (Baganator), else under the bank window
---------------------------------------------------------------------------
-- (under a window - the game's - it goes at least to HIGH: a bank window near the screen's bottom had it behind the
-- action bar)
local STRATA = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
local function Strata(win)
    local s = win.GetFrameStrata and win:GetFrameStrata()
    return (STRATA[s] or 0) >= STRATA.HIGH and s or "HIGH"
end

local button
local function MakeButton()
    local b = CreateFrame("Button", "MasterOptionsTakeMats", UIParent, "UIPanelButtonTemplate")
    b:SetSize(100, 22)
    b:SetText("Take mats")
    b:SetScript("OnClick", function()
        GameTooltip:Hide()
        Check("Take mats", pcall(Take))
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Take mats", 1, 0.82, 0)
        GameTooltip:AddLine("What your Crafter's Journal plans still need - the routes you started or have open, and your shopping lists - out of the bank: only as many as you don't carry already.", 1, 1, 1, true)
        GameTooltip:AddLine("Master Options - Crafter's Journal's plans", 0.5, 0.5, 0.5)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

local function ShowButton(tries)
    local win = BankWindow()
    if not win then
        -- (the bank window not up yet: a bag addon slower to show it) - try again, a few times
        tries = tries or 0
        if bankOpen and tries < 4 then
            C_Timer.After(0.5, function() Check("the Take mats button", pcall(ShowButton, tries + 1)) end)
        end
        return
    end
    button = button or MakeButton()
    button:ClearAllPoints()
    local dep = DepositButton(win)
    if dep then
        -- (in the bank window's bottom bar, right of Deposit Reagents, over the window)
        button:SetParent(dep:GetParent() or win)
        button:SetPoint("LEFT", dep, "RIGHT", 4, 0)
        button:SetFrameStrata(dep.GetFrameStrata and dep:GetFrameStrata() or Strata(win))
        if dep.GetFrameLevel and button.SetFrameLevel then button:SetFrameLevel((dep:GetFrameLevel() or 0) + 1) end
    else
        button:SetParent(UIParent)
        button:SetPoint("TOPRIGHT", win, "BOTTOMRIGHT", 0, -2)
        button:SetFrameStrata(Strata(win))
    end
    button:Show()
end

MasterOptions_CraftersJournalBank = { Take = Take, HowManyOut = HowManyOut } -- (for the tests)

local f = CreateFrame("Frame")
f:RegisterEvent("BANKFRAME_OPENED")
f:RegisterEvent("BANKFRAME_CLOSED")
f:SetScript("OnEvent", function(_, event)
    if event == "BANKFRAME_OPENED" then
        bankOpen = true
        -- (after the bank window - Baganator's too - is up)
        C_Timer.After(0.8, function() Check("the Take mats button", pcall(ShowButton)) end)
    else
        bankOpen = false
        run = run + 1
        if button then button:Hide() end
    end
end)
end)
