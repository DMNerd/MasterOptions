-- Master Options module: runs when Crafter's Journal and Auctionator are loaded.
MasterOptions_Module("CraftersJournal_Auctionator", { "CraftersJournal", "Auctionator" }, function(ADDON)

-- Crafter's Journal's shopping list as an Auctionator shopping list: a "To Auctionator" button over the auction
-- house (left of Crafter's Journal's own "Shopping list" button), and /mo cjlist. What's still to buy on the auction
-- house of every list Crafter's Journal shows (its started routes' and the ones you saved), how many each, and its
-- max price where it has one (its bulk deals), go into Auctionator's list "Crafter's Journal" - replaced each time -
-- so its Shopping tab searches them all at once and you buy there. What's bought at a vendor isn't in it.
-- Crafter's Journal has no API for other addons: its addon table is read (its Shopping.Status, as its own Shopping
-- list tab counts what's left), every call guarded; Auctionator's own API v1 makes the list.

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON) -- (caught errors to /mo > Problems)

local LIST = "Crafter's Journal"
local CALLER = "Master Options"
local function Say(text) print("|cff4da6ffMaster Options|r: " .. text) end

local function API()
    local a = _G.Auctionator
    local v1 = type(a) == "table" and type(a.API) == "table" and a.API.v1
    if type(v1) == "table" and type(v1.CreateShoppingList) == "function" and type(v1.ConvertToSearchString) == "function" then
        return v1
    end
end

local function ItemName(cj, id)
    local name = (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id))
        or (GetItemInfo and (GetItemInfo(id)))
    if not name and type(cj.DataItemName) == "function" then
        local ok, n = pcall(cj.DataItemName, cj, id)
        if ok then name = n end
    end
    return type(name) == "string" and name ~= "" and name or nil
end

-- what's left to buy on the auction house: { { itemID, name, quantity, max } } (one per item, in Crafter's Journal's
-- order), and how many items were left out because the game hasn't their name yet
local function Wanted()
    local cj = S.CraftersJournal()
    local shopping = cj and cj.Shopping
    if type(shopping) ~= "table" or type(shopping.Status) ~= "function" then return nil end
    local ok, status = pcall(shopping.Status)
    if not ok or type(status) ~= "table" then return nil end
    local by, order = {}, {}
    for _, l in ipairs(type(status.lists) == "table" and status.lists or {}) do
        for _, row in ipairs(type(l.items) == "table" and l.items or {}) do
            local it = type(row.it) == "table" and row.it
            local left = tonumber(row.left) or 0
            if it and it.itemID and left > 0 and it.source ~= "vendor" then
                local e = by[it.itemID]
                if not e then e = { itemID = it.itemID, quantity = 0 }; by[it.itemID] = e; order[#order + 1] = e end
                e.quantity = e.quantity + left
                if type(it.max) == "number" and it.max > 0 then e.max = math.min(e.max or it.max, it.max) end
            end
        end
    end
    local out, unnamed = {}, 0
    for _, e in ipairs(order) do
        e.name = ItemName(cj, e.itemID)
        if e.name then out[#out + 1] = e else unnamed = unnamed + 1 end
    end
    return out, unnamed
end

local function ToAuctionator()
    local api = API()
    if not api then Say("Auctionator's shopping lists aren't there.") return end
    local list, unnamed = Wanted()
    if not list then Say("Crafter's Journal's shopping list couldn't be read.") return end
    if #list == 0 then Say("nothing left to buy on the auction house in Crafter's Journal's shopping list.") return end
    local strings = {}
    for _, e in ipairs(list) do
        strings[#strings + 1] = api.ConvertToSearchString(CALLER, {
            searchString = e.name, isExact = true, quantity = e.quantity, maxPrice = e.max,
        })
    end
    api.CreateShoppingList(CALLER, LIST, strings)
    Say(("%d item%s from Crafter's Journal in Auctionator's shopping list \"%s\"%s - its Shopping tab searches them."):format(
        #list, #list == 1 and "" or "s", LIST,
        (unnamed or 0) > 0 and (" (%d not yet: the game hasn't sent their names - again in a moment)"):format(unnamed) or ""))
end

---------------------------------------------------------------------------
-- The button, over the auction house: left of Crafter's Journal's "Shopping list" button
---------------------------------------------------------------------------
local button
local function Place()
    local ah = _G.AuctionHouseFrame
    if not ah then return end
    if not button then
        button = CreateFrame("Button", "MasterOptionsCJToAuctionator", ah, "UIPanelButtonTemplate")
        button:SetSize(120, 24)
        button:SetText("To Auctionator")
        button:SetScript("OnClick", function() GameTooltip:Hide(); Check("the shopping list to Auctionator", pcall(ToAuctionator)) end)
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine("To Auctionator", 1, 0.82, 0)
            GameTooltip:AddLine(("What's still to buy on the auction house in Crafter's Journal's shopping list (its routes' and the ones you saved), how many each, into Auctionator's shopping list \"%s\" - replaced each time. Its Shopping tab then searches them all."):format(LIST), 1, 1, 1, true)
            GameTooltip:AddLine("Master Options", 0.5, 0.5, 0.5)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    local cj = S.CraftersJournal()
    local beside = (cj and type(cj.ahListButton) == "table" and cj.ahListButton) or _G.CraftersJournalAHButton
    button:ClearAllPoints()
    if beside and beside.IsShown and beside:IsShown() then
        button:SetPoint("RIGHT", beside, "LEFT", -4, 0)
    else
        button:SetPoint("BOTTOMRIGHT", ah, "TOPRIGHT", 0, 2)
    end
    button:Show()
end

local f = CreateFrame("Frame")
f:RegisterEvent("AUCTION_HOUSE_SHOW")
f:SetScript("OnEvent", function()
    -- (after Crafter's Journal has put its buttons up)
    C_Timer.After(0.3, function() Check("the To Auctionator button", pcall(Place)) end)
end)

S.Command("cjlist", function() Check("the shopping list to Auctionator", pcall(ToAuctionator)) end,
    "/mo cjlist - Crafter's Journal's shopping list (what's left to buy on the auction house) as Auctionator's shopping list")

MasterOptions_CraftersJournalAuctionator = { Wanted = Wanted, ToAuctionator = ToAuctionator, Place = Place } -- (for the tests)
end)
