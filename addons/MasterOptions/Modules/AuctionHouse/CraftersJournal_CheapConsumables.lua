-- Master Options module: runs when Crafter's Journal is loaded.
MasterOptions_Module("CraftersJournal_CheapConsumables", { "CraftersJournal" }, function(ADDON)

-- Cheap Consumables: the food, drink and ammo on the auction house worth buying for this character - and, with Cooking,
-- what you can cook instead.
--
-- A "Cheap Consumables" tab of the auction house (LibAHTab, beside Cheap Disenchants, Auctionator's and CheapUpgrades'),
-- in the auction house's own look. Sections: Food (by the health it restores), Drink (by the mana - a character without
-- mana has none), Buff food (what makes you Well Fed, or does something else than restore: by the level it needs), Ammo
-- (the kinds your ranged weapon fires, by the damage per second it adds - KeepFood's), Cooking. Only what you can use at
-- your level. Two lists: Best - the strongest first, the cheapest listing of each; Best value - what you get per gold,
-- among what's at least half as good as the best (the 1-copper bread doesn't win).
-- Cooking: the recipes you know or can learn now (your Cooking skill, your faction and class) whose food you can eat -
-- where to learn it (trainer and fee, recipe vendor, quest, drop, auction house), what its reagents cost (each at the
-- cheaper of a vendor - Crafter's Journal's vendor prices - and the auction house) against buying the food itself.
-- Patterns: recipe items on the auction house that you, or another of your characters with the profession, don't know
-- yet - Crafter's Journal's word (S.CraftersJournalRecipe: the same as its tooltip line and KeepRecipes); yours to learn
-- now first, where else the scroll comes from, and when a vendor sells it for less.
--
-- No scan of its own: the prices are Crafter's Journal's last scan (it reads every full read of the auction house,
-- whoever asks for it) and Auctionator's quick scan as it completes - Master Options' one feed of the auction house's
-- scans (Shared.lua, S.AuctionFeed: the same hooks Cheap Disenchants listens on). A reagent neither has priced: at
-- Auctionator's price. A row's click searches for the item in the auction house's own Buy view (nothing is bought here).
-- Crafter's Journal has no API for other addons: its addon table is read, every call guarded; nothing of it is changed.
-- MasterOptionsDB.cheapConsumables = { section = "food" ..., mode = "best" | "value" }

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON)
local FOOD_CLASS, FOOD_SUBCLASS, PROJECTILE_CLASS = 0, 5, 6
local AMMO_KIND = { [2] = "arrow", [3] = "bullet" }
local COOKING = 185
local VALUE_SHARE = 0.5 -- Best value: among what's at least this share as good as the best
local SECTIONS = { "food", "drink", "buff", "ammo", "cook", "patterns" }
local SECTION_NAME = { food = "Food", drink = "Drink", buff = "Buff food", ammo = "Ammo", cook = "Cooking", patterns = "Patterns" }

local function DB()
    if type(MasterOptionsDB) ~= "table" then return {} end
    if type(MasterOptionsDB.cheapConsumables) ~= "table" then MasterOptionsDB.cheapConsumables = {} end
    return MasterOptionsDB.cheapConsumables
end
local function KF() return type(_G.MasterOptions_KeepFood) == "table" and _G.MasterOptions_KeepFood or nil end
local function CJ() return S.CraftersJournal() end
local function Level() return (UnitLevel and tonumber(UnitLevel("player"))) or 60 end

---------------------------------------------------------------------------
-- Prices: Crafter's Journal's last scan, Auctionator's latest quick scan over it when that's newer
---------------------------------------------------------------------------
local live, liveAt, liveName = {}, nil, nil -- (Auctionator's rows: { [itemID] = lowest price each })
local dirty = true
local Refresh

local function TakeRows(kind, rows)
    if type(rows) ~= "table" then return end
    local me = UnitName and UnitName("player")
    local out = {}
    local function Offer(id, each)
        if type(id) == "number" and type(each) == "number" and each > 0 and (not out[id] or each < out[id]) then
            out[id] = math.floor(each + 0.5)
        end
    end
    for _, r in ipairs(rows) do
        if kind == "full" then
            local info = type(r) == "table" and type(r.replicateInfo) == "table" and r.replicateInfo
            if info and info[14] ~= me then Offer(info[17], (info[10] or 0) / math.max(1, info[3] or 1)) end
        elseif type(r) == "table" and type(r.itemKey) == "table" and (r.totalQuantity or 1) > 0
            and not (r.containsOwnerItem == true and (r.totalQuantity or 0) <= 1) then -- (only your own: not offered)
            Offer(r.itemKey.itemID, r.minPrice)
        end
    end
    live, liveAt = out, time()
    liveName = kind == "full" and "Auctionator's full scan" or "Auctionator's quick scan"
    dirty = true
    if Refresh then Refresh() end
end

-- Crafter's Journal reads Auctionator's full scan itself when it scans with Auctionator: its scan follows, the same rows
local function CJReadsAuctionator()
    local sc = CJ() and CJ().Scanner
    if type(sc) ~= "table" or type(sc.UsesAuctionator) ~= "function" then return false end
    local ok, uses = pcall(sc.UsesAuctionator)
    return ok and uses == true
end

S.AuctionFeed.Subscribe(function(kind, data)
    if kind == "cj" then
        if liveAt then -- (a newer scan than Auctionator's rows: those are older now)
            local _, at = S.AuctionScan()
            if at and at >= liveAt then live, liveAt = {}, nil end
        end
        dirty = true
        if Refresh then Refresh() end
    elseif kind == "quick" or not CJReadsAuctionator() then
        Check("reading Auctionator's scan", pcall(TakeRows, kind, data))
    end
end)

-- an item's price each (copper), where it came from; nil: not on the auction house
local function Price(id, items, at, anyPrice)
    if liveAt and live[id] and liveAt >= (at or 0) then return live[id], liveName end
    local own = items and items[id]
    if type(own) == "table" and type(own.minUnit) == "number" then return own.minUnit, "Crafter's Journal's scan" end
    if liveAt and live[id] then return live[id], liveName end
    if anyPrice then -- (a reagent: Auctionator's price too)
        local p = S.AuctionPrice(id, ADDON, items)
        if p then return p, "Auctionator's price" end
    end
end

---------------------------------------------------------------------------
-- What an item is: food and drink, arrows, bullets; what it restores, whether it makes you Well Fed
---------------------------------------------------------------------------
local kindCache, fedCache = {}, {}
local function Kind(id) -- "food" | "arrow" | "bullet" | false
    local k = kindCache[id]
    if k ~= nil then return k end
    local f = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant
    local classID, subclassID
    if f then classID, subclassID = select(6, f(id)) end
    k = (classID == FOOD_CLASS and subclassID == FOOD_SUBCLASS and "food") or (classID == PROJECTILE_CLASS and AMMO_KIND[subclassID]) or false
    if classID then kindCache[id] = k end
    return k
end

local function Info(id)
    local f = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo
    if not f then return nil end
    local name, link, quality, _, minLevel, _, _, _, _, texture = f(id)
    return name, link, quality, tonumber(minLevel) or 0, texture
end

-- the buff it gives: "8 Stamina and Spirit" (Well Fed), the Use: line of food that doesn't restore; false: none.
-- nil: its tooltip can't be read yet
local function Buff(id)
    local c = fedCache[id]
    if c ~= nil then return c end
    local ti = _G.C_TooltipInfo
    if not (ti and ti.GetItemByID) then return nil end
    local ok, data = pcall(ti.GetItemByID, id)
    if not ok or type(data) ~= "table" or type(data.lines) ~= "table" or #data.lines == 0 then return nil end
    local fed, use = false, nil
    for _, line in ipairs(data.lines) do
        local text = type(line) == "table" and line.leftText
        if type(text) == "string" then
            if text:lower():find("well fed") then fed = text:match("gain (.-) for") or "Well Fed" end
            local u = text:match("^Use: (.+)")
            if u and not u:find("[Rr]estores") then use = use or u end
        end
    end
    fedCache[id] = fed or false
    if not fed and use then fedCache[id] = { use = use } end
    return fedCache[id]
end

-- items whose data the client hasn't got yet: loaded, then the lists worked out again (once, a moment later)
local requested = {}
local Later = S.Debounce(function() dirty = true; if Refresh then Refresh() end end, 0.5)
local function Load(id)
    if requested[id] then return end
    requested[id] = true
    local Item = _G.Item
    if Item and Item.CreateFromItemID then
        Item:CreateFromItemID(id):ContinueOnItemLoad(function() Later() end)
    end
end

---------------------------------------------------------------------------
-- The lists
---------------------------------------------------------------------------
local lists -- { food = {...}, drink, buff, ammo }: entries { itemID, link, name, quality, texture, level, price, src, stat, buff }

local function Collect()
    local kf = KF()
    local items, at = S.AuctionScan()
    local level = Level()
    local mana = not kf or kf.UsesMana()
    local kinds = kf and kf.AmmoKinds() or {}
    local out = { food = {}, drink = {}, buff = {}, ammo = {} }
    local seen = {}
    local function Consider(id)
        if seen[id] then return end
        seen[id] = true
        local k = Kind(id)
        if not k or (k ~= "food" and not kinds[k]) then return end
        local price, src = Price(id, items, at)
        if not price then return end
        local name, link, quality, minLevel, texture = Info(id)
        if not name then return Load(id) end
        if minLevel > level then return end
        local function Entry(stat, extra)
            local e = { itemID = id, link = link, name = name, quality = quality, texture = texture, level = minLevel,
                price = price, src = src, stat = stat }
            for key, v in pairs(extra or {}) do e[key] = v end
            return e
        end
        if k ~= "food" then
            local dps = kf and kf.AmmoDps(id) or 0
            out.ammo[#out.ammo + 1] = Entry(dps, { kind = k })
            return
        end
        local hp, mp = 0, 0
        if kf and kf.Restores then hp, mp = kf.Restores(id) end
        local buff = Buff(id)
        if hp == nil or buff == nil then return Load(id) end
        if buff or (hp == 0 and mp == 0) then
            out.buff[#out.buff + 1] = Entry(minLevel, { buff = type(buff) == "table" and buff.use or buff or nil, hp = hp, mp = mp })
            return
        end
        if hp > 0 then out.food[#out.food + 1] = Entry(hp) end
        if mp > 0 and mana then out.drink[#out.drink + 1] = Entry(mp) end
    end
    for id in pairs(items or {}) do if type(id) == "number" then Consider(id) end end
    for id in pairs(live) do Consider(id) end
    return out
end

-- Best: the strongest first (the same: the cheapest). Best value: what you get per gold, among what's at least half as
-- good as the best listed (buff food: the cheapest of what needs a level within ten of the best)
local function Rank(list, mode, section)
    local out = {}
    if mode == "value" then
        local top = 0
        for _, e in ipairs(list) do if e.stat > top then top = e.stat end end
        for _, e in ipairs(list) do
            local good = section == "buff" and e.stat >= top - 10 or e.stat >= top * VALUE_SHARE
            if good then out[#out + 1] = e end
        end
        if section == "buff" then
            table.sort(out, function(a, b) if a.price ~= b.price then return a.price < b.price end return a.stat > b.stat end)
        else
            table.sort(out, function(a, b)
                local x, y = a.stat / math.max(1, a.price), b.stat / math.max(1, b.price)
                if x ~= y then return x > y end
                return a.name < b.name
            end)
        end
    else
        for _, e in ipairs(list) do out[#out + 1] = e end
        table.sort(out, function(a, b)
            if a.stat ~= b.stat then return a.stat > b.stat end
            if a.price ~= b.price then return a.price < b.price end
            return a.name < b.name
        end)
    end
    return out
end

---------------------------------------------------------------------------
-- Cooking: what you know or can learn now, where to learn it, its reagents' cost against buying the food
---------------------------------------------------------------------------
local function Faction() local f = UnitFactionGroup and UnitFactionGroup("player"); return type(f) == "string" and f:sub(1, 1) or "" end

local function CookingSkill(cj)
    if type(cj.GetProfessionSkill) ~= "function" then return nil end
    local ok, rank = pcall(cj.GetProfessionSkill, cj, COOKING)
    return ok and tonumber(rank) or nil
end

local function Known(cj, spellID)
    if type(cj.IsRecipeKnown) ~= "function" then return false end
    local ok, known = pcall(cj.IsRecipeKnown, cj, spellID)
    return ok and known == true
end

-- where a recipe's scroll comes from besides the auction house: "Recipe from Shandrina (+2 more), 40s" (a vendor of your
-- faction), "Recipe from a quest", "Recipe: a drop", ... - nil when Crafter's Journal doesn't say; the vendor's price
local function ScrollSource(cj, r)
    local data = type(cj.Data) == "table" and cj.Data or {}
    local src = type(data.ItemSources) == "table" and data.ItemSources[r.scroll]
    if type(src) ~= "table" then return nil end
    local npcs = type(data.NPCs) == "table" and data.NPCs or {}
    if type(src.v) == "table" then
        local mine, names = Faction(), {}
        for _, npc in ipairs(src.v) do
            local n = npcs[npc]
            if type(n) == "table" and n[1] and (n[2] == "" or n[2] == nil or n[2] == mine) then names[#names + 1] = n[1] end
        end
        if names[1] then
            return "Recipe from " .. names[1] .. (#names > 1 and (" (+%d more)"):format(#names - 1) or "")
                .. (r.scrollPrice and (", " .. S.Money(r.scrollPrice)) or ""), r.scrollPrice
        end
    end
    return (src.q and "Recipe from a quest") or ((src.d or src.w) and "Recipe: a drop") or (src.o and "Recipe: in chests") or nil
end

-- where to learn it: "Cooking trainer, 1g" / "Recipe from Shandrina, 40s" / "Recipe from a quest" / ...
local function Learn(cj, r, items, at)
    if r.basic then return "learned with Cooking" end
    if r.fee then return "Cooking trainer, " .. S.Money(r.fee) .. (r.unlock and " (after a quest)" or "") end
    if r.favor then return ("Merchant's Favor x%d (your faction's camp)"):format(r.favor) end
    if r.scroll then
        local text = ScrollSource(cj, r)
        local ah = Price(r.scroll, items, at)
        if ah then text = (text and (text .. "; ") or "Recipe: ") .. "auction house " .. S.Money(ah) end
        return text or "Recipe (where from: unknown)"
    end
    if r.trainer then return "Cooking trainer" end
    return "?"
end

---------------------------------------------------------------------------
-- Patterns: recipe items on the auction house that you or one of your characters with the profession don't know yet -
-- Crafter's Journal's word (S.CraftersJournalRecipe, as its tooltip line and KeepRecipes: its recipe data, and what each
-- character knows, saved when its profession window opens)
---------------------------------------------------------------------------
local function Patterns()
    local cj = CJ()
    if not cj then return {} end
    local items, at = S.AuctionScan()
    local out, seen = {}, {}
    local function Consider(id)
        if seen[id] then return end
        seen[id] = true
        local rec = S.CraftersJournalRecipe(id)
        if not rec then return end
        local price, src = Price(id, items, at)
        if not price then return end
        local name, link, quality, _, texture = Info(id)
        if not name then Load(id) end
        local where, vendorPrice = ScrollSource(cj, rec.recipe or {})
        out[#out + 1] = {
            itemID = id, link = link, name = name or rec.name or ("item " .. id), quality = quality, texture = texture,
            price = price, src = src, prof = rec.prof, recipe = rec.name, you = rec.you == true, learnNow = rec.learnNow == true,
            alts = rec.alts or {}, where = where, vendorPrice = vendorPrice,
            cheaperAtVendor = vendorPrice and vendorPrice <= price or nil, patterns = true,
        }
    end
    for id in pairs(items or {}) do if type(id) == "number" then Consider(id) end end
    for id in pairs(live) do Consider(id) end
    return out
end

-- Best: yours to learn now first, then yours at more skill, then your other characters'; what a vendor sells for
-- less last; the cheapest first. Best value: the cheapest first (a vendor's cheaper ones last)
local function RankPatterns(list, mode)
    local out = {}
    for _, e in ipairs(list) do out[#out + 1] = e end
    local function Group(e) return e.learnNow and 0 or (e.you and 1 or 2) end
    table.sort(out, function(a, b)
        if (a.cheaperAtVendor or false) ~= (b.cheaperAtVendor or false) then return not a.cheaperAtVendor end
        if mode ~= "value" and Group(a) ~= Group(b) then return Group(a) < Group(b) end
        if a.price ~= b.price then return a.price < b.price end
        return a.name < b.name
    end)
    return out
end

local function Recipes()
    local cj = CJ()
    local data = cj and type(cj.Data) == "table" and type(cj.Data.Cooking) == "table" and cj.Data.Cooking
    if not (data and type(data.recipes) == "table") then return nil, "Crafter's Journal has no Cooking recipes." end
    local skill = CookingSkill(cj)
    if not skill or skill <= 0 then return nil, "You don't have Cooking - learn it at a Cooking trainer to cook your own food." end
    local kf = KF()
    local items, at = S.AuctionScan()
    local level, mine = Level(), Faction()
    local class = UnitClass and select(2, UnitClass("player"))
    local mana = not kf or kf.UsesMana()
    local vendor = type(cj.Data.VendorPrices) == "table" and cj.Data.VendorPrices or {}
    local out = {}
    for spellID, r in pairs(data.recipes) do
        local made = type(r) == "table" and type(r.out) == "table" and r.out[1]
        local ok = made and Kind(made) == "food" and not r.bop
            and (not r.faction or r.faction:sub(1, 1) == mine) and (not r.class or r.class == class)
        local known = ok and Known(cj, spellID)
        if ok and (known or (tonumber(r.train) or 0) <= skill) then
            local name, link, quality, minLevel, texture = Info(made)
            local hp, mp = 0, 0
            if name and kf and kf.Restores then hp, mp = kf.Restores(made) end
            local buff = name and Buff(made)
            if not name or hp == nil or buff == nil then Load(made)
            elseif minLevel <= level and (hp > 0 or mana or buff) then
                local cost, partial, reagents = 0, false, {}
                for _, rg in ipairs(type(r.r) == "table" and r.r or {}) do
                    local id, n = rg[1], rg[2] or 1
                    local ah = Price(id, items, at, true)
                    local v = vendor[id]
                    local unit, from = nil, nil
                    if v and (not ah or v <= ah) then unit, from = v, "vendor" elseif ah then unit, from = ah, "auction house" end
                    if unit then cost = cost + unit * n else partial = true end
                    reagents[#reagents + 1] = { itemID = id, count = n, unit = unit, from = from }
                end
                local each = cost / math.max(1, (r.out[2] or 1))
                local section = (buff or (hp == 0 and mp == 0)) and "buff" or (hp > 0 and "food" or "drink")
                out[#out + 1] = {
                    spellID = spellID, itemID = made, link = link, name = name, quality = quality, texture = texture,
                    level = minLevel, known = known, learn = not known and Learn(cj, r, items, at) or nil,
                    cost = each, partial = partial, reagents = reagents, buy = (Price(made, items, at)),
                    section = section, stat = section == "buff" and minLevel or (hp > 0 and hp or mp), hp = hp, mp = mp,
                    buff = type(buff) == "table" and buff.use or buff or nil, recipe = r.name,
                }
            end
        end
    end
    return out
end

-- Best: the strongest food first (food, then drink, then buff food). Best value: the most saved against buying
-- (what isn't on the auction house: the cheapest to cook)
local SECTION_ORDER = { food = 1, drink = 2, buff = 3 }
local function RankRecipes(list, mode)
    local out = {}
    for _, e in ipairs(list) do out[#out + 1] = e end
    if mode == "value" then
        table.sort(out, function(a, b)
            local x, y = a.buy and (a.buy - a.cost), b.buy and (b.buy - b.cost)
            if x and y and x ~= y then return x > y end
            if (x ~= nil) ~= (y ~= nil) then return x ~= nil end
            if a.cost ~= b.cost then return a.cost < b.cost end
            return a.name < b.name
        end)
    else
        table.sort(out, function(a, b)
            if a.section ~= b.section then return SECTION_ORDER[a.section] < SECTION_ORDER[b.section] end
            if a.stat ~= b.stat then return a.stat > b.stat end
            return a.name < b.name
        end)
    end
    return out
end

local recipes, noCooking, patterns
local function Section() local s = DB().section; return SECTION_NAME[s or ""] and s or "food" end
local function Mode() return DB().mode == "value" and "value" or "best" end

-- the list shown: the section's, in the mode's order (worked out again when the prices, your level, gear or recipes
-- changed)
local function Shown()
    if dirty then
        lists, recipes, noCooking, patterns = nil, nil, nil, nil
        dirty = false
    end
    local section, mode = Section(), Mode()
    if section == "patterns" then
        patterns = patterns or Patterns()
        return RankPatterns(patterns, mode)
    end
    if section == "cook" then
        if not recipes and not noCooking then recipes, noCooking = Recipes() end
        return recipes and RankRecipes(recipes, mode) or {}, noCooking
    end
    lists = lists or Collect()
    return Rank(lists[section] or {}, mode, section)
end

---------------------------------------------------------------------------
-- The window: a "Cheap Consumables" tab of the auction house, in its look (as Cheap Disenchants')
---------------------------------------------------------------------------
local host, results, offset = nil, {}, 0
local TITLE_H, TOP_H, FOOT_H, LIST_ROW = 22, 60, 22, 30
local LEFT = 62 -- (the auction house's portrait covers the first row up to here)
local COLS = { { "name", "Item" }, { "stat", "Restores", 190 }, { "price", "Price", 120 }, { "value", "Value", 160 } }
local HEADERS = {
    food = { stat = "Restores", price = "Price each", value = "Health per 1g" },
    drink = { stat = "Restores", price = "Price each", value = "Mana per 1g" },
    buff = { stat = "Buff", price = "Price each", value = "Restores" },
    ammo = { stat = "Damage per second", price = "Price each", value = "1000 of them" },
    cook = { stat = "Recipe", price = "Cook (each)", value = "Buy (each)" },
    patterns = { stat = "Missing for", price = "Price", value = "Elsewhere" },
}
local QUALITY_BORDER = { [0] = { 0.6, 0.6, 0.6 }, [1] = { 1, 1, 1 }, [2] = { 0.12, 1, 0 }, [3] = { 0, 0.44, 0.87 } }
local Money = S.Money
local function Short(n) return n >= 10000 and ("%.0fk"):format(n / 1000) or tostring(math.floor(n + 0.5)) end

local function RowTooltip(self)
    local e = S.AuctionRowTooltip(self)
    if not e then return end
    if e.patterns then
        GameTooltip:AddDoubleLine("Price", Money(e.price), 1, 0.82, 0, 1, 1, 1)
        if e.you then
            GameTooltip:AddLine(e.learnNow and "You don't know it - your skill is high enough to learn it now."
                or "You don't know it - your skill isn't high enough yet.", 0.3, 1, 0.3, true)
        end
        if #e.alts > 0 then GameTooltip:AddLine("Also missing for: " .. table.concat(e.alts, ", "), 1, 1, 1, true) end
        if e.where then GameTooltip:AddLine("Elsewhere: " .. e.where, 0.7, 0.7, 0.7, true) end
        if e.cheaperAtVendor then GameTooltip:AddLine("A vendor sells it for less.", 1, 0.4, 0.4, true) end
        GameTooltip:AddLine("Crafter's Journal's word: what each character knows is saved when its profession window opens.", 0.5, 0.5, 0.5, true)
    elseif e.reagents then
        GameTooltip:AddLine(e.known and "You know this recipe." or ("Learn it: " .. (e.learn or "?")), e.known and 0.3 or 1, 1, e.known and 0.3 or 0.4, true)
        GameTooltip:AddLine("Reagents:", 1, 0.82, 0)
        for _, rg in ipairs(e.reagents) do
            local name = Info(rg.itemID) or ("item " .. rg.itemID)
            GameTooltip:AddDoubleLine(("  %dx %s"):format(rg.count, name),
                rg.unit and (Money(rg.unit * rg.count) .. " |cff9d9d9d(" .. rg.from .. ")|r") or "|cffff6666no price|r", 1, 1, 1, 1, 1, 1)
        end
        GameTooltip:AddDoubleLine("Cooking one costs" .. (e.partial and " (some prices missing)" or ""), Money(e.cost), 1, 0.82, 0, 1, 1, 1)
        if e.buy then
            GameTooltip:AddDoubleLine("Buying one costs", Money(e.buy), 1, 0.82, 0, 1, 1, 1)
            local saved = e.buy - e.cost
            if saved >= 0 then GameTooltip:AddDoubleLine("Cooking saves", Money(saved), 1, 0.82, 0, 0.3, 1, 0.3)
            else GameTooltip:AddDoubleLine("Buying saves", Money(-saved), 1, 0.82, 0, 1, 0.4, 0.4) end
        else
            GameTooltip:AddLine("Not on the auction house (at the last scan): cook it.", 0.7, 0.7, 0.7, true)
        end
    else
        GameTooltip:AddDoubleLine("Price each", Money(e.price), 1, 0.82, 0, 1, 1, 1)
        GameTooltip:AddLine("From " .. (e.src or "the last scan") .. ".", 0.7, 0.7, 0.7, true)
    end
    GameTooltip:AddLine("Click: open it in Buy, where you buy it.  Shift-click: link in chat.", 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
end

local function RowClick(self)
    local e = self.entry
    if e and not S.AuctionRowLink(e.link) then S.AuctionSearch(e.name) end
end

local function AuctionatorQuick()
    local A = _G.Auctionator
    local ref = A and A.State and A.State.IncrementalScanFrameRef
    return S.AuctionFeed.Hook() and type(ref) == "table" and type(ref.InitiateScan) == "function" and ref or nil
end

local function Build()
    if host then return host end
    local h = S.AuctionTabFrame("MasterOptionsCheapConsumables", TITLE_H)
    if not h then return nil end

    local function Button(width, text, onClick, help)
        local b = CreateFrame("Button", nil, h, "UIPanelButtonTemplate")
        b:SetSize(width, 22)
        b:SetText(text)
        b:SetScript("OnClick", onClick)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:AddLine(text)
            GameTooltip:AddLine(help, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        return b
    end
    -- row one: the sections; row two: the lists, Quick scan, where the prices are from
    h.sections = {}
    local prev
    local SECTION_HELP = {
        food = "Food you can eat at your level, by the health it restores.",
        drink = "Drinks you can use at your level, by the mana they restore.",
        buff = "Food that makes you Well Fed (or does something else than restore), by the level it needs.",
        ammo = "The ammo your ranged weapon fires, by the damage per second it adds.",
        cook = "The Cooking recipes you know or can learn now: where to learn them, what the reagents cost against buying the food.",
        patterns = "Recipes, patterns and plans on the auction house that you - or another of your characters with the profession - don't know yet (Crafter's Journal's word). Yours to learn now first.",
    }
    for _, s in ipairs(SECTIONS) do
        local b = Button(96, SECTION_NAME[s], function()
            DB().section = s
            offset = 0
            if Refresh then Refresh() end
        end, SECTION_HELP[s])
        if prev then b:SetPoint("LEFT", prev, "RIGHT", 2, 0) else b:SetPoint("TOPLEFT", LEFT, -(TITLE_H + 6)) end
        h.sections[s] = b
        prev = b
    end
    h.best = Button(96, "Best", function() DB().mode = nil; offset = 0; if Refresh then Refresh() end end,
        "The strongest first - the cheapest listing of each. Cooking: the strongest food first.")
    h.best:SetPoint("TOPLEFT", LEFT, -(TITLE_H + 32))
    h.value = Button(96, "Best value", function() DB().mode = "value"; offset = 0; if Refresh then Refresh() end end,
        "What you get per gold, among what's at least half as good as the best (buff food: the cheapest). Cooking: the most saved against buying.")
    h.value:SetPoint("LEFT", h.best, "RIGHT", 2, 0)
    h.quick = Button(104, "Quick scan", function()
        local q = AuctionatorQuick()
        if q then pcall(q.InitiateScan, q) end
    end, "Auctionator's quick scan: one search for everything, each item's lowest price. Listed here when it's complete - Cheap Disenchants reads the same scan.")
    h.quick:SetPoint("LEFT", h.value, "RIGHT", 16, 0)
    h.status = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    h.status:SetPoint("LEFT", h.quick, "RIGHT", 12, 0)
    h.status:SetPoint("RIGHT", h, "RIGHT", -10, 0)
    h.status:SetJustifyH("RIGHT")
    h.status:SetWordWrap(false)

    local inset = S.AuctionInset(h)
    inset:SetPoint("TOPLEFT", 4, -(TITLE_H + TOP_H))
    inset:SetPoint("BOTTOMRIGHT", -4, FOOT_H)
    h.inset = inset
    h.empty = inset:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    h.empty:SetWidth(560)
    h.empty:SetJustifyH("CENTER")
    h.empty:SetPoint("CENTER", inset, "CENTER", 0, 10)
    h.headers = {}
    prev = nil
    for i = #COLS, 1, -1 do
        local c = COLS[i]
        local b = S.AuctionColumnHeader(inset, c[2])
        if c[3] then
            b:SetWidth(c[3])
            if prev then b:SetPoint("TOPRIGHT", prev, "TOPLEFT", 0, 0) else b:SetPoint("TOPRIGHT", inset, "TOPRIGHT", -4, -2) end
        else
            b:SetPoint("TOPLEFT", inset, "TOPLEFT", 4, -2)
            b:SetPoint("TOPRIGHT", prev, "TOPLEFT", 0, 0)
        end
        h.headers[c[1]] = b
        prev = b
    end
    h.rows = S.AuctionRows(inset, h.headers.name, 24, LIST_ROW, RowTooltip, RowClick)
    for _, r in ipairs(h.rows) do
        r.sub:SetPoint("RIGHT", h.headers.name, "RIGHT", -6, 0)
        r.sub:SetWordWrap(false)
        r.stat = S.AuctionCell(r, h.headers.stat, "LEFT")
        r.price, r.value = S.AuctionCell(r, h.headers.price, "RIGHT"), S.AuctionCell(r, h.headers.value, "RIGHT")
    end
    h:EnableMouseWheel(true)
    h:SetScript("OnMouseWheel", function(_, delta) offset = offset - delta * 3; if Refresh then Refresh() end end)
    h:SetScript("OnShow", function()
        local a = _G.AuctionHouseFrame
        if a and a.SetTitle then pcall(a.SetTitle, a, "Cheap Consumables") end
        dirty = true -- (your level, bags or ranged weapon may have changed since)
        if Refresh then Refresh() end
    end)
    h:Hide()
    host = h
    return h
end

-- what a row says, by section
local function Fill(r, e, section)
    if section == "patterns" then
        r.sub:SetText(e.prof or "")
        local who = {}
        if e.you then who[1] = e.learnNow and "|cff4dff4dyou - learn now|r" or "|cffffd100you - more skill first|r" end
        if #e.alts > 0 then who[#who + 1] = table.concat(e.alts, ", ") end
        r.stat:SetText(table.concat(who, "; "))
        r.price:SetText(Money(e.price))
        r.value:SetText(e.cheaperAtVendor and ("|cffff6666vendor " .. Money(e.vendorPrice) .. "|r") or ("|cff9d9d9d" .. (e.where or "") .. "|r"))
        return
    end
    if section == "cook" then
        local notes = { e.known and "|cff4dff4dknown|r" or "|cffffd100learnable|r" }
        if e.section ~= "food" then notes[#notes + 1] = SECTION_NAME[e.section]:lower() end
        if e.stat and e.section ~= "buff" then notes[#notes + 1] = ("restores %s %s"):format(Short(e.stat), e.section == "drink" and "mana" or "health") end
        r.sub:SetText(table.concat(notes, "  -  "))
        r.stat:SetText(e.known and (e.recipe or "") or ("|cffffd100" .. (e.learn or "?") .. "|r"))
        r.price:SetText(Money(e.cost) .. (e.partial and "|cffff6666*|r" or ""))
        if e.buy then
            local saved = e.buy - e.cost
            r.value:SetText(("%s |cff%s(%s%s)|r"):format(Money(e.buy), saved >= 0 and "4dff4d" or "ff6666",
                saved >= 0 and "-" or "+", Money(math.abs(saved))))
        else
            r.value:SetText("|cff9d9d9dnot listed|r")
        end
        return
    end
    r.sub:SetText((e.level and e.level > 0) and ("Requires level " .. e.level) or "")
    r.price:SetText(Money(e.price))
    if section == "ammo" then
        r.stat:SetText(("%.1f"):format(e.stat))
        r.value:SetText(Money(e.price * 1000))
    elseif section == "buff" then
        r.stat:SetText(e.buff or "")
        r.value:SetText((e.hp or 0) > 0 and (Short(e.hp) .. " health") or ((e.mp or 0) > 0 and (Short(e.mp) .. " mana") or ""))
    else
        r.stat:SetText(Short(e.stat) .. (section == "drink" and " mana" or " health"))
        r.value:SetText(Short(e.stat / math.max(1, e.price) * 10000))
    end
end

Refresh = function()
    if not (host and host:IsShown()) then return end
    local section, mode = Section(), Mode()
    local why
    results, why = Shown()
    for key, text in pairs(HEADERS[section]) do host.headers[key]:SetText(text) end
    for s, b in pairs(host.sections) do
        local on = s == section
        if on then b:LockHighlight() else b:UnlockHighlight() end
        local fs = b.GetFontString and b:GetFontString()
        if fs then fs:SetTextColor(on and 1 or 0.6, on and 0.82 or 0.6, on and 0 or 0.6) end
    end
    for b, on in pairs({ [host.best] = mode == "best", [host.value] = mode == "value" }) do
        if on then b:LockHighlight() else b:UnlockHighlight() end
    end
    if AuctionatorQuick() then host.quick:Show() else host.quick:Hide() end
    local fit = math.max(1, math.floor(((host.inset:GetHeight() or 0) - 26) / LIST_ROW))
    offset = math.max(0, math.min(offset, math.max(0, #results - fit)))
    local shown = 0
    for i, r in ipairs(host.rows) do
        local e = i <= fit and results[offset + i] or nil
        r.entry = e
        if e then
            local c = QUALITY_BORDER[e.quality or 1] or { 1, 1, 1 }
            r.border:SetColorTexture(c[1], c[2], c[3], 0.9)
            r.icon:SetTexture(e.texture)
            r.name:SetText(e.link or e.name or "?")
            Fill(r, e, section)
            r:Show()
            shown = shown + 1
        else
            r:Hide()
        end
    end
    local _, at = S.AuctionScan()
    local empty
    if #results == 0 then
        if why then empty = why
        elseif not at and not liveAt then
            empty = "No auction house scan yet: press Quick scan (Auctionator), or scan with Crafter's Journal or Cheap Disenchants - the prices are read from those scans."
        elseif section == "ammo" and not next(KF() and KF().AmmoKinds() or {}) then
            empty = "No ranged weapon that fires ammo - wear a bow, crossbow or gun."
        elseif section == "patterns" then
            empty = "No recipe on the auction house that one of your characters is missing (at the last scan). Crafter's Journal learns what a character knows when its profession window opens."
        elseif section == "drink" and KF() and not KF().UsesMana() then
            empty = "You don't use mana: no drinks needed."
        else
            empty = ("The last scan has no %s you can use."):format(SECTION_NAME[section]:lower())
        end
    end
    host.empty:SetText(empty or "")
    if empty then host.empty:Show() else host.empty:Hide() end
    -- where the prices are from, and how old
    local name, when = nil, nil
    if liveAt and liveAt >= (at or 0) then name, when = liveName, liveAt elseif at then name, when = "Crafter's Journal's scan", at end
    if name then
        local ago = math.floor((time() - when) / 60)
        host.status:SetText(("Prices: %s, %s"):format(name, ago < 1 and "just now" or ago < 120 and (ago .. " min ago") or (math.floor(ago / 60) .. " h ago")))
    else
        host.status:SetText("")
    end
    host.count:SetText(#results > 0 and ("%d-%d of %d"):format(offset + 1, offset + shown, #results) or "")
end

-- the tab: LibAHTab's (Master Options ships it), one tab row with the others, no taint
local AddTab, Open = S.AuctionTab("MasterOptions_CheapConsumables", "Cheap Consumables", Build)

local f = CreateFrame("Frame")
pcall(f.RegisterEvent, f, "AUCTION_HOUSE_SHOW")
f:RegisterEvent("PLAYER_LEVEL_UP")
f:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
pcall(f.RegisterEvent, f, "SKILL_LINES_CHANGED")
pcall(f.RegisterEvent, f, "LEARNED_SPELL_IN_TAB") -- (a recipe learned: off Patterns, and known in Cooking)
f:SetScript("OnEvent", function(_, event)
    if event == "AUCTION_HOUSE_SHOW" then
        Check("the Cheap Consumables tab", pcall(AddTab))
        S.AuctionFeed.Hook()
    else
        dirty = true
        Check("listing consumables", pcall(Refresh))
    end
end)

MasterOptions_CheapConsumables = { -- (for the tests)
    Open = Open, Lists = function(section, mode) DB().section, DB().mode = section, mode; return (Shown()) end,
    Recipes = function() dirty = true; return Recipes() end, Stale = function() dirty = true end,
}

end)
