-- Master Options module: runs when Crafter's Journal is loaded.
MasterOptions_Module("CraftersJournal_PatternMarket", { "CraftersJournal" }, function(ADDON)

-- Pattern Market: the recipes, patterns and plans on the auction house that you - or another of your characters with
-- the profession - don't know yet, at a glance.
--
-- A "Pattern Market" tab of the auction house (LibAHTab, beside Cheap Disenchants, Cheap Consumables, Auctionator's and
-- CheapUpgrades'), in the auction house's own look. Which recipe items are missing is Crafter's Journal's word
-- (S.CraftersJournalRecipe: its recipe data, and what each character knows - saved when its profession window opens;
-- the same answer as its tooltip line and KeepRecipes). Two lists: Best - yours to learn now first, then yours that
-- need more skill, then your alts'; Best value - the cheapest first. Either way what a vendor sells for less goes last,
-- marked. Each row: who's missing it, its price, where else it comes from (a vendor of your faction and its price, a
-- quest, a drop). "Alts too" off: only yours.
-- No scan of its own: the auction house as Master Options last saw it (S.AuctionNow - Crafter's Journal's last scan,
-- Auctionator's quick scan over it). A row's click searches for it in the auction house's own Buy view.
-- MasterOptionsDB.patternMarket = { mode = "best" | "value", noAlts = bool }

local S = MasterOptions_Shared
local Now = S.AuctionNow
local _, Check = S.ErrorReporters(ADDON)

local function DB()
    if type(MasterOptionsDB) ~= "table" then return {} end
    if type(MasterOptionsDB.patternMarket) ~= "table" then MasterOptionsDB.patternMarket = {} end
    return MasterOptionsDB.patternMarket
end
local function Mode() return DB().mode == "value" and "value" or "best" end

local dirty, list = true, nil
local Refresh
local function Stale() dirty = true; if Refresh then Check("listing patterns", pcall(Refresh)) end end
Now.OnChange(Stale)
S.AuctionFeed.Hook() -- (Auctionator and Crafter's Journal, if they weren't there yet when Shared.lua was read)
local Later = S.Debounce(Stale, 0.5)

-- every recipe item on the auction house one of your characters is missing:
-- { itemID, link, name, quality, texture, price, src, prof, you, learnNow, alts, where, vendorPrice, cheaperAtVendor }
local function Collect()
    local items, at, live = Now.Snapshot()
    local out, seen = {}, {}
    local function Consider(id)
        if seen[id] then return end
        seen[id] = true
        local rec = S.CraftersJournalRecipe(id)
        if not rec then return end
        local price, src = Now.Price(id, items, at)
        if not price then return end
        local name, link, quality, _, texture = S.ItemInfo(id)
        if not name then S.LoadItem(id, Later) end
        local where, vendorPrice = S.CraftersJournalScrollSource(rec.recipe)
        out[#out + 1] = {
            itemID = id, link = link, name = name or rec.name or ("item " .. id), quality = quality, texture = texture,
            price = price, src = src, prof = rec.prof, you = rec.you == true, learnNow = rec.learnNow == true,
            alts = rec.alts or {}, where = where, vendorPrice = vendorPrice,
            cheaperAtVendor = vendorPrice and vendorPrice <= price or nil,
        }
    end
    for id in pairs(items) do if type(id) == "number" then Consider(id) end end
    for id in pairs(live) do Consider(id) end
    return out
end

-- Best: yours to learn now, yours at more skill, your alts'; Best value: the cheapest first. What a vendor sells for
-- less last either way. Alts too off: only yours
local function Ranked()
    if dirty or not list then list, dirty = Collect(), false end
    local mode, alts = Mode(), not DB().noAlts
    local out = {}
    for _, e in ipairs(list) do if e.you or alts then out[#out + 1] = e end end
    local function Group(e) return e.learnNow and 0 or (e.you and 1 or 2) end
    table.sort(out, function(a, b)
        if (a.cheaperAtVendor or false) ~= (b.cheaperAtVendor or false) then return not a.cheaperAtVendor end
        if mode ~= "value" and Group(a) ~= Group(b) then return Group(a) < Group(b) end
        if a.price ~= b.price then return a.price < b.price end
        return a.name < b.name
    end)
    return out
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------
local host, results, offset = nil, {}, 0
local TITLE_H, TOP_H, FOOT_H, LIST_ROW = 22, 34, 22, 30
local LEFT = 62 -- (the auction house's portrait covers the first row up to here)
local COLS = { { "name", "Recipe" }, { "who", "Missing for", 200 }, { "price", "Price", 110 }, { "where", "Elsewhere", 210 } }
local Money = S.Money

local function RowTooltip(self)
    local e = S.AuctionRowTooltip(self)
    if not e then return end
    GameTooltip:AddDoubleLine("Price", Money(e.price), 1, 0.82, 0, 1, 1, 1)
    if e.you then
        GameTooltip:AddLine(e.learnNow and "You don't know it - your skill is high enough to learn it now."
            or "You don't know it - your skill isn't high enough yet.", 0.3, 1, 0.3, true)
    end
    if #e.alts > 0 then GameTooltip:AddLine((e.you and "Also missing for: " or "Missing for: ") .. table.concat(e.alts, ", "), 1, 1, 1, true) end
    if e.where then GameTooltip:AddLine("Elsewhere: " .. e.where, 0.7, 0.7, 0.7, true) end
    if e.cheaperAtVendor then GameTooltip:AddLine("A vendor sells it for less.", 1, 0.4, 0.4, true) end
    GameTooltip:AddLine("From " .. (e.src or "the last scan") .. ". Who knows what: Crafter's Journal, saved when a character opens its profession window.", 0.5, 0.5, 0.5, true)
    GameTooltip:AddLine("Click: open it in Buy, where you buy it.  Shift-click: link in chat.", 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
end

local function Changed() offset = 0; if Refresh then Refresh() end end

-- the top row: the lists and Alts too, then Quick scan and where the prices are from (S.AuctionListWindow)
local function Controls(h)
    h.best = S.AuctionButton(h, 96, "Best", function() DB().mode = nil; Changed() end,
        "Yours to learn now first, then yours that need more skill, then your other characters'. What a vendor sells for less last.")
    h.best:SetPoint("TOPLEFT", LEFT, -(TITLE_H + 6))
    h.value = S.AuctionButton(h, 96, "Best value", function() DB().mode = "value"; Changed() end,
        "The cheapest first. What a vendor sells for less last.")
    h.value:SetPoint("LEFT", h.best, "RIGHT", 2, 0)
    h.alts = S.AuctionButton(h, 96, "Alts too", function() DB().noAlts = not DB().noAlts or nil; Changed() end,
        "Also what your other characters with the profession are missing (Crafter's Journal knows a character's recipes once it has opened its profession window). Off: only yours.")
    h.alts:SetPoint("LEFT", h.value, "RIGHT", 12, 0)
    return h.alts
end

local function Build()
    if host then return host end
    local h = S.AuctionListWindow({
        name = "MasterOptionsPatternMarket", title = "Pattern Market", titleH = TITLE_H, topH = TOP_H, footH = FOOT_H,
        rowH = LIST_ROW, cols = COLS, tooltip = RowTooltip, controls = Controls,
        scroll = function(delta) offset = offset - delta * 3; if Refresh then Refresh() end end,
        show = function() Stale() end, -- (a recipe learned, another character's known recipes saved since)
    })
    if not h then return nil end
    for _, r in ipairs(h.rows) do
        r.who = S.AuctionCell(r, h.headers.who, "LEFT")
        r.price = S.AuctionCell(r, h.headers.price, "RIGHT")
        r.where = S.AuctionCell(r, h.headers.where, "LEFT")
    end
    host = h
    return h
end

local function Fill(r, e)
    r.sub:SetText(e.prof or "")
    local who = {}
    if e.you then who[1] = e.learnNow and "|cff4dff4dyou - learn now|r" or "|cffffd100you - more skill first|r" end
    if #e.alts > 0 then who[#who + 1] = table.concat(e.alts, ", ") end
    r.who:SetText(table.concat(who, "; "))
    r.price:SetText(Money(e.price))
    r.where:SetText(e.cheaperAtVendor and ("|cffff6666vendor " .. Money(e.vendorPrice) .. "|r") or ("|cff9d9d9d" .. (e.where or "") .. "|r"))
end

Refresh = function()
    if not (host and host:IsShown()) then return end
    local mode = Mode()
    results = Ranked()
    S.AuctionLight(host.best, mode == "best")
    S.AuctionLight(host.value, mode == "value")
    S.AuctionLight(host.alts, not DB().noAlts)
    offset = S.AuctionListShow(host, results, offset, Fill,
        "No recipe on the auction house that one of your characters is missing (at the last scan). Crafter's Journal learns what a character knows when its profession window opens.")
end

local AddTab, Open = S.AuctionTab("MasterOptions_PatternMarket", "Pattern Market", Build)

local f = CreateFrame("Frame")
pcall(f.RegisterEvent, f, "AUCTION_HOUSE_SHOW")
pcall(f.RegisterEvent, f, "LEARNED_SPELL_IN_TAB") -- (a recipe learned: off the list)
pcall(f.RegisterEvent, f, "SKILL_LINES_CHANGED") -- (more skill: learnable now)
f:SetScript("OnEvent", function(_, event)
    if event == "AUCTION_HOUSE_SHOW" then
        Check("the Pattern Market tab", pcall(AddTab))
        S.AuctionFeed.Hook()
    else
        Stale()
    end
end)

MasterOptions_PatternMarket = { -- (for the tests)
    Open = Open, List = function(mode, noAlts) DB().mode, DB().noAlts = mode, noAlts; dirty = true; return Ranked() end,
}

end)
