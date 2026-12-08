-- Master Options module: runs when Crafter's Journal is loaded.
MasterOptions_Module("CraftersJournal_BankMats", { "CraftersJournal" }, function(ADDON)

-- Crafter's Journal's materials out of the bank: a Take mats button in the bank window while the bank is open -
-- beside Baganator's Deposit Reagents (in its bottom bar), else under the window (the game's). Putting materials away is
-- Deposit Reagents' job. And Crafter's Journal counts your bank (further below): its routes ask you to take from it first.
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
    for _, w in ipairs({ BankWindow() or BankFrame, BankFrame }) do -- (the game's own bank window: asked twice, the same)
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

-- the bank's items with how many to take: { { itemID, count, want, slots = { { bag, slot } } } }. Wanted(itemID, count in
-- the bank): how many
local function TakeList(bankType, Wanted)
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
        e.want = Wanted(e.itemID, e.count)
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

-- elsewhere: how many more were asked for than this bank tab has
local function Move(list, elsewhere)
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
        if (elsewhere or 0) > 0 and not full then
            Say(("%d more should be in your other bank (yours or the account's): open it and click again."):format(elsewhere))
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
local function CanMove()
    if not bankOpen then return false end
    if InCombatLockdown and InCombatLockdown() then Say("not in a fight.") return false end
    if CursorHasItem and CursorHasItem() then Say("put down what you're holding first.") return false end
    return true
end
local function Take()
    if not CanMove() then return end
    local k = Keep()
    if not k then Say("turn on the module CraftersJournal_Keep (/mo > Modules) - it reads what your plans need.") return end
    if k.Refresh then k.Refresh() end
    Move(TakeList(BankType(), function(id, inBank)
        local need = k.Need(id)
        return need > 0 and HowManyOut(need, inBank, BagCount(id)) or 0
    end))
end

---------------------------------------------------------------------------
-- Crafter's Journal counts your bank (Vendor and bank > Crafter's Journal counts your bank)
-- It has the step itself - "Take 20x Linen Cloth from the bank", before what's left to buy (ES.Assistant: BankCount,
-- BankOpen, TakeFromBank) - but switched off (A.BANK = false): its own record of the bank, a snapshot of your last visit,
-- could be out of date. Syndicator's (Baganator's) follows every change, so it's switched on with that one; the click at
-- the bank takes them as Take mats does, and away from it leads to the nearest banker (Questie's list: it ships none).
-- What you can craft now still counts your bags only. Once Crafter's Journal switches its own on, this stands aside.
---------------------------------------------------------------------------
local S = MasterOptions_Shared
local assistant -- (ES.Assistant, once its functions are ours)

local function TakeItems(items)
    if not CanMove() then return end
    local asked, total = {}, 0
    for _, it in ipairs(items or {}) do
        local n = tonumber(it.quantity) or 0
        if it.itemID and n > 0 then asked[it.itemID] = (asked[it.itemID] or 0) + n; total = total + n end
    end
    local list = TakeList(BankType(), function(id, inBank) return math.min(asked[id] or 0, inBank) end)
    for _, e in ipairs(list) do total = total - e.want end
    Move(list, total)
end

-- the bankers Crafter's Journal finds the nearest of (NPC IDs), when it has none
local function FillBankers(cj)
    if type(cj.Data) ~= "table" or (type(cj.Data.Bankers) == "table" and #cj.Data.Bankers > 0) then return end
    local m = S.QuestieModule("Townsfolk")
    local ids = m and type(m.townsfolk) == "table" and m.townsfolk["Banker"]
    if type(ids) == "table" and #ids > 0 then cj.Data.Bankers = ids end
end

-- Its Shopping list (the tab, and the small panel at the auction house) the same: Shopping.Status - what's left of each
-- material, which its rows, Buy next and its button at the auction house all read - less what's in the bank (a material
-- on two lists: the first takes it), row.moBank = how many. They aren't "ready" until you carry them. Then each row says
-- "20 in your bank": its lines are made in private, so they're matched in order as they're drawn. And, for what's still
-- to buy, "40 on your Warrior": your other characters' (S.AltCounts) - a note only, not taken off; its tooltip names them.
local lastStatus, lastCounted -- (the list as last asked for, and whether the bank is counted in it)
local function BankOffStatus(st)
    local pool = {}
    for _, s in ipairs(type(st) == "table" and type(st.lists) == "table" and st.lists or {}) do
        for _, row in ipairs(type(s.items) == "table" and s.items or {}) do
            local it, left = row.it, tonumber(row.left) or 0
            if type(it) == "table" and it.itemID and left > 0 then
                if pool[it.itemID] == nil then pool[it.itemID] = S.BankCount(it.itemID) end
                local n = math.min(pool[it.itemID], left)
                if n > 0 then
                    pool[it.itemID] = pool[it.itemID] - n
                    row.moBank, row.left = n, left - n
                    local cost = n * (tonumber(it.unit) or 0)
                    local src = type(st.bySource) == "table" and st.bySource[it.source == "vendor" and "vendor" or "ah"]
                    for _, t in ipairs({ s, st, src or nil }) do t.cost = math.max(0, (tonumber(t.cost) or 0) - cost) end
                    if src and row.left == 0 then src.total = math.max(0, (tonumber(src.total) or 0) - 1) end -- (nothing to buy there)
                end
            end
        end
    end
    return st
end

local function MarkLines(cj, lines, noVendor)
    local rows = {}
    for _, s in ipairs(lastStatus and lastStatus.lists or {}) do
        for _, row in ipairs(s.items or {}) do
            if not (noVendor and row.it.source == "vendor") then rows[#rows + 1] = row end
        end
    end
    local i = 0
    for _, line in ipairs(lines) do
        if line.item and not line.total then
            i = i + 1
            local row = rows[i]
            if not row or row.it.itemID ~= line.item then return end -- (not the list these lines are from)
            if not line.moNoted and row.left > 0 and lastCounted then -- (only for what's drawn: the list's status is asked for closed too)
                local alts = S.AltCounts(line.item)
                row.moAlts = alts[1] and alts or nil
            end
            if (row.moBank or row.moAlts) and not line.moNoted then
                line.moNoted = true
                local notes = {}
                if row.moBank then notes[1] = ("|cff66ccff%d in your bank|r"):format(row.moBank) end
                if row.moAlts then
                    local a = row.moAlts[1]
                    notes[#notes + 1] = ("|cffffd100%d on %s%s|r"):format(a.count, a.class and ("your " .. a.class) or a.name,
                        #row.moAlts > 1 and (" (+%d)"):format(#row.moAlts - 1) or "")
                end
                if row.left == 0 then -- (not its green tick: you don't carry them yet)
                    line.sub, line.value = notes[1], ""
                else
                    notes[#notes + 1] = line.sub
                    line.sub = table.concat(notes, type(cj.SEP) == "string" and cj.SEP or " - ")
                end
                local tip = line.tooltip
                if row.moAlts and type(tip) == "function" then
                    line.tooltip = function(...)
                        tip(...)
                        GameTooltip:AddLine("Your other characters have:", 1, 0.82, 0)
                        for _, c in ipairs(row.moAlts) do
                            GameTooltip:AddDoubleLine("  " .. c.name .. (c.class and (" (" .. c.class .. ")") or ""), c.count, 1, 1, 1, 1, 1, 1)
                        end
                        GameTooltip:Show()
                    end
                end
            end
        end
    end
end

local function HookShopping(cj)
    local shopping, ui = cj.Shopping, cj.UI
    if type(shopping) ~= "table" or type(shopping.Status) ~= "function" then return end
    local status = shopping.Status
    shopping.Status = function(...)
        local st = status(...)
        lastCounted = S.CraftersJournalCountsBank()
        if lastCounted then Check("the bank in Crafter's Journal's shopping list", pcall(BankOffStatus, st)) end
        lastStatus = st
        return st
    end
    if type(ui) == "table" and type(ui.RenderLines) == "function" then
        local render = ui.RenderLines
        ui.RenderLines = function(page, lines, ...)
            if page ~= nil and page == cj.shoppingPage then pcall(MarkLines, cj, lines) end
            return render(page, lines, ...)
        end
    end
    if type(cj.RenderShopping) == "function" and type(cj.ShoppingMini) == "function" then
        hooksecurefunc(cj, "RenderShopping", function()
            local ok, mini = pcall(cj.ShoppingMini)
            if not (ok and type(mini) == "table" and type(mini.rows) == "table" and mini:IsShown()) then return end
            local lines, shown = {}, {}
            for _, r in ipairs(mini.rows) do
                if r:IsShown() and r.line then lines[#lines + 1] = r.line; shown[#shown + 1] = r end
            end
            pcall(MarkLines, cj, lines, true)
            for _, r in ipairs(shown) do
                if r.line.moNoted then r.sub:SetText(r.line.sub or ""); r.value:SetText(r.line.value or "") end
            end
        end)
    end
end

local function RefreshCJ()
    local cj = S.CraftersJournal()
    if not (assistant and cj) then return end
    S.BankCountsChanged()
    if type(cj.RefreshAfterBags) == "function" then pcall(cj.RefreshAfterBags, cj) -- (its assistant too)
    elseif type(assistant.Refresh) == "function" then pcall(assistant.Refresh) end
    if type(cj.RenderShopping) == "function" then pcall(cj.RenderShopping, cj) end
end
local RefreshSoon = S.Debounce(RefreshCJ, 1) -- (after Syndicator has taken the change in)

local function CountBank()
    local cj = S.CraftersJournal()
    local a = cj and cj.Assistant
    if not assistant then
        if type(a) ~= "table" or a.BANK ~= false or type(a.BankCount) ~= "function" or type(a.BankOpen) ~= "function"
            or type(a.TakeFromBank) ~= "function" then return end -- (its own is on, or it has none)
        assistant = a
        local count, open, take = a.BankCount, a.BankOpen, a.TakeFromBank
        a.BankCount = function(itemID)
            if not S.CraftersJournalCountsBank() then return count(itemID) end
            FillBankers(cj)
            local ok, n = pcall(S.BankCount, itemID)
            return ok and n or 0
        end
        a.BankOpen = function() if S.CraftersJournalCountsBank() then return bankOpen end return open() end
        a.TakeFromBank = function(items)
            if not S.CraftersJournalCountsBank() then return take(items) end
            Check("taking materials out of the bank", pcall(TakeItems, items))
        end
        HookShopping(cj)
    end
    assistant.BANK = S.CraftersJournalCountsBank()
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

MasterOptions_CraftersJournalBank = { Take = Take, HowManyOut = HowManyOut, -- (for the tests)
    Refresh = function() Check("Crafter's Journal's bank count", pcall(CountBank)); RefreshCJ() end } -- (the row changed)
Check("Crafter's Journal's bank count", pcall(CountBank))

local f = CreateFrame("Frame")
f:RegisterEvent("BANKFRAME_OPENED")
f:RegisterEvent("BANKFRAME_CLOSED")
f:RegisterEvent("BAG_UPDATE_DELAYED")
pcall(f.RegisterEvent, f, "PLAYERBANKSLOTS_CHANGED")
f:SetScript("OnEvent", function(_, event)
    if bankOpen or event == "BANKFRAME_OPENED" then
        if S.CraftersJournalCountsBank() then RefreshSoon() end
    end
    if event == "BAG_UPDATE_DELAYED" or event == "PLAYERBANKSLOTS_CHANGED" then return end
    Check("when the bank was open", pcall(S.BankSeen))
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
