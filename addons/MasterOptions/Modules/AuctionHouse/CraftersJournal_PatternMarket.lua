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
-- marked. Upgrades: what the recipe makes is an upgrade for you first (GearMatic's verdict on the item it makes; how big:
-- CheapUpgrades' percent, on GearMatic's weights), then for your off-spec (Upgrades > Your off-spec), then for your alts, then Best's order. Each row: who's missing it,
-- its price, where else it comes from (a vendor of your faction and its price, a quest, a drop), an upgrade note.
-- "Alts too" off: only yours.
-- No scan of its own: the auction house as Master Options last saw it (S.AuctionNow - Crafter's Journal's last scan,
-- Auctionator's quick scan over it). A row's click searches for it in the auction house's own Buy view.
-- Ctrl-click: the recipe's materials on Crafter's Journal's shopping list (its own ES:AddToShopping), so they're kept from
-- selling, counted in the bank and sent To Auctionator as its other lists are. Again: for one more.
-- MasterOptionsDB.patternMarket = { mode = "best" | "value" | "upgrades", noAlts = bool }

local S = MasterOptions_Shared
local Now = S.AuctionNow
local _, Check = S.ErrorReporters(ADDON)

local function DB()
    if type(MasterOptionsDB) ~= "table" then return {} end
    if type(MasterOptionsDB.patternMarket) ~= "table" then MasterOptionsDB.patternMarket = {} end
    return MasterOptionsDB.patternMarket
end
local MODES = { value = true, upgrades = true }
local function Mode() local m = DB().mode; return MODES[m or ""] and m or "best" end

local dirty, list = true, nil
local Refresh
local function Stale() dirty = true; if Refresh then Check("listing patterns", pcall(Refresh)) end end
Now.OnChange(Stale)
S.AuctionFeed.Hook() -- (Auctionator and Crafter's Journal, if they weren't there yet when Shared.lua was read)
local Later = S.Debounce(Stale, 0.5)

-- what the recipe makes, as gear: GearMatic's verdict on it ("you": an upgrade for you, "off": for your off-spec only -
-- its name fourth, GearMatic's percent - "alt": for one of your other characters only), how big for you (CheapUpgrades' percent, which follows GearMatic's weights with
-- CheapUpgrades_GearMatic; nil: an empty slot, or unknown) and GearMatic's best in slot. nil: not an upgrade (or not
-- known yet - asked again when the item arrives). Bound when made: an upgrade for you only counts if you're the one
-- missing the recipe.
local function Upgrade(rec)
    local r = rec.recipe
    local made = type(r) == "table" and type(r.out) == "table" and tonumber(r.out[1])
    if not made then return nil end
    local _, link = S.ItemInfo(made)
    if not link then S.LoadItem(made, Later); return nil end
    local v = S.GearVerdictSoon(link)
    if not v then return nil end
    local mine = rec.you or not r.bop
    if v.off and not v.upgrade and mine then return "off", v.off.pct, v.skull, v.off.spec end
    local who = v.upgrade and "you" or (v.alt and "alt") or nil
    if who == "you" and not mine then who = nil end
    if not who then return nil end
    local best = who == "you" and S.CheapUpgradesBest(link) or nil
    return who, type(best) == "table" and tonumber(best.pct) or nil, v.skull == true
end

-- every recipe item on the auction house one of your characters is missing:
-- { itemID, link, name, quality, texture, price, src, prof, you, learnNow, alts, where, vendorPrice, cheaperAtVendor,
--   upgrade = "you" | "off" | "alt" | nil, pct, bis, spec }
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
        local upgrade, pct, bis, spec = Upgrade(rec)
        out[#out + 1] = {
            itemID = id, link = link, name = name or rec.name or ("item " .. id), quality = quality, texture = texture,
            price = price, src = src, prof = rec.prof, you = rec.you == true, learnNow = rec.learnNow == true,
            alts = rec.alts or {}, where = where, vendorPrice = vendorPrice,
            cheaperAtVendor = vendorPrice and vendorPrice <= price or nil,
            upgrade = upgrade, pct = pct, bis = bis, spec = spec, recipe = rec.recipe, spell = rec.spell, rec = rec,
        }
    end
    for id in pairs(items) do if type(id) == "number" then Consider(id) end end
    for id in pairs(live) do Consider(id) end
    return out
end

-- GearMatic's verdicts come in a few items a frame: the upgrades looked at again, not the whole auction house
S.OnGearVerdicts(S.Debounce(function()
    if not list or dirty then return end -- (worked out whole when it's next shown)
    for _, e in ipairs(list) do e.upgrade, e.pct, e.bis, e.spec = Upgrade(e.rec) end
    if Refresh then Check("listing patterns", pcall(Refresh)) end
end, 0.5))

-- Best: yours to learn now, yours at more skill, your alts'; Best value: the cheapest first; Upgrades: what makes an
-- upgrade for you (the biggest first - an empty slot before any percent), then for your off-spec, then for your alts, then Best's order. What
-- a vendor sells for less last (in Upgrades, within each). Alts too off: only yours
local function Ranked()
    if dirty or not list then list, dirty = Collect(), false end
    local mode, alts = Mode(), not DB().noAlts
    local out = {}
    for _, e in ipairs(list) do if e.you or alts then out[#out + 1] = e end end
    local function Group(e) return e.learnNow and 0 or (e.you and 1 or 2) end
    local UP = { you = 0, off = 1, alt = 2 }
    local function Up(e) return UP[e.upgrade or ""] or 3 end
    table.sort(out, function(a, b)
        if mode == "upgrades" then
            if Up(a) ~= Up(b) then return Up(a) < Up(b) end
            if Up(a) < UP.alt and a.pct ~= b.pct then
                if not a.pct or not b.pct then return not a.pct end
                return a.pct > b.pct
            end
        end
        if (a.cheaperAtVendor or false) ~= (b.cheaperAtVendor or false) then return not a.cheaperAtVendor end
        if mode ~= "value" and Group(a) ~= Group(b) then return Group(a) < Group(b) end
        if a.price ~= b.price then return a.price < b.price end
        return a.name < b.name
    end)
    return out
end

-- a recipe's materials on Crafter's Journal's shopping list, for one craft - one more than its list is for, when it has
-- one already (found by its key). What a vendor sells is bought there. True when it's on it
local function HasMaterials(e) return type(e.recipe) == "table" and type(e.recipe.r) == "table" and #e.recipe.r > 0 end
local function AddMaterials(e)
    local cj = S.CraftersJournal()
    if not (cj and type(cj.AddToShopping) == "function" and type(cj.Shopping) == "table" and HasMaterials(e)) then return false end
    local key = "masteroptions:" .. tostring(e.spell or e.itemID)
    local crafts = 1
    for _, l in ipairs(type(cj.Shopping.Lists) == "function" and cj.Shopping.Lists() or {}) do
        if l.kind == "calc" and l.key == key then crafts = (tonumber(l.moCrafts) or 1) + 1 end
    end
    local vendor = type(cj.Data) == "table" and type(cj.Data.VendorPrices) == "table" and cj.Data.VendorPrices or {}
    local scan, at = Now.Snapshot()
    local items = {}
    for _, rg in ipairs(e.recipe.r) do
        local sold = tonumber(vendor[rg[1]])
        items[#items + 1] = { itemID = rg[1], quantity = (tonumber(rg[2]) or 1) * crafts, source = sold and "vendor" or "ah",
            unit = sold or Now.Price(rg[1], scan, at, true) or 0 }
    end
    local title = (e.recipe.name or e.name) .. (crafts > 1 and (" x" .. crafts) or "")
    local added = cj:AddToShopping("calc", title, items, { key = key })
    if type(added) ~= "table" then return false end
    added.moCrafts = crafts
    local keep = _G.MasterOptions_CraftersJournalKeep
    if keep and type(keep.Refresh) == "function" then keep.Refresh() end -- (kept from selling from now on)
    return true
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------
local host, results, offset = nil, {}, 0
local TITLE_H, TOP_H, FOOT_H, LIST_ROW = 22, 34, 22, 30
local LEFT = 62 -- (the auction house's portrait covers the first row up to here)
local COLS = { { "name", "Recipe" }, { "who", "Missing for", 200 }, { "price", "Price", 110 }, { "where", "Elsewhere", 210 } }
local Money = S.Money

-- "upgrade +12%" (green; no percent: an empty slot), "upgrade for an alt" (yellow, GearMatic's colours), "" when it isn't
local function UpgradeText(e)
    if e.upgrade == "you" then
        return "|cff1eff00upgrade" .. (e.pct and (" +%.0f%%"):format(e.pct) or "") .. (e.bis and ", best in slot" or "") .. "|r"
    elseif e.upgrade == "off" then
        return ("|cff66ccffupgrade for your %s spec +%.0f%%|r"):format(e.spec, e.pct)
    elseif e.upgrade == "alt" then
        return "|cffffd100upgrade for an alt|r"
    end
    return ""
end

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
    if e.upgrade then
        GameTooltip:AddLine("What it makes: " .. UpgradeText(e) .. " |cffb3b3b3(GearMatic" .. (e.pct and e.upgrade == "you" and "; how big: CheapUpgrades" or "") .. ")|r", 1, 1, 1, true)
    end
    GameTooltip:AddLine("From " .. (e.src or "the last scan") .. ". Who knows what: Crafter's Journal, saved when a character opens its profession window.", 0.5, 0.5, 0.5, true)
    GameTooltip:AddLine("Click: open it in Buy, where you buy it.  Shift-click: link in chat.", 0.7, 0.7, 0.7, true)
    if HasMaterials(e) then GameTooltip:AddLine("Ctrl-click: its materials on Crafter's Journal's shopping list (again: for one more).", 0.7, 0.7, 0.7, true) end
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
    h.upgrades = S.AuctionButton(h, 96, "Upgrades", function() DB().mode = "upgrades"; Changed() end,
        "What the recipe makes is an upgrade for you first - GearMatic's word, the biggest first (CheapUpgrades' percent, on GearMatic's weights) - then for your off-spec, then for your other characters, then the rest as in Best.")
    h.upgrades:SetPoint("LEFT", h.value, "RIGHT", 2, 0)
    h.alts = S.AuctionButton(h, 96, "Alts too", function() DB().noAlts = not DB().noAlts or nil; Changed() end,
        "Also what your other characters with the profession are missing (Crafter's Journal knows a character's recipes once it has opened its profession window). Off: only yours.")
    h.alts:SetPoint("LEFT", h.upgrades, "RIGHT", 12, 0)
    return h.alts
end

local function Build()
    if host then return host end
    local h = S.AuctionListWindow({
        name = "MasterOptionsPatternMarket", title = "Pattern Market", titleH = TITLE_H, topH = TOP_H, footH = FOOT_H,
        rowH = LIST_ROW, cols = COLS, tooltip = RowTooltip, controls = Controls,
        scroll = function(delta) offset = offset - delta * 3; if Refresh then Refresh() end end,
        show = function() Stale() end, -- (a recipe learned, another character's known recipes saved since)
        changed = Changed,
        click = function(e)
            if not (IsControlKeyDown and IsControlKeyDown()) or not HasMaterials(e) then return false end
            Check("a recipe's materials on Crafter's Journal's shopping list", pcall(AddMaterials, e))
            return true
        end,
        searchText = function(e) -- (a profession, an alt's name, "you", "upgrade", where else it comes from)
            return table.concat({ e.prof or "", e.you and "you" or "", table.concat(e.alts, " "), e.where or "",
                e.upgrade and ("upgrade " .. e.upgrade .. " " .. (e.spec or "")) or "" }, "\n")
        end,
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
    local up = UpgradeText(e)
    r.sub:SetText((e.prof or "") .. (up ~= "" and ("  -  " .. up) or ""))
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
    S.AuctionLight(host.upgrades, mode == "upgrades")
    S.AuctionLight(host.alts, not DB().noAlts)
    offset = S.AuctionListShow(host, results, offset, Fill,
        "No recipe on the auction house that one of your characters is missing (at the last scan). Crafter's Journal learns what a character knows when its profession window opens.")
end

local AddTab, Open = S.AuctionTab("MasterOptions_PatternMarket", "Pattern Market", Build)

local f = CreateFrame("Frame")
pcall(f.RegisterEvent, f, "AUCTION_HOUSE_SHOW")
pcall(f.RegisterEvent, f, "LEARNED_SPELL_IN_TAB") -- (a recipe learned: off the list)
pcall(f.RegisterEvent, f, "SKILL_LINES_CHANGED") -- (more skill: learnable now)
pcall(f.RegisterEvent, f, "PLAYER_EQUIPMENT_CHANGED") -- (other gear: other upgrades)
pcall(f.RegisterEvent, f, "PLAYER_LEVEL_UP")
pcall(f.RegisterEvent, f, "CHARACTER_POINTS_CHANGED")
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
