-- Master Options module: runs when Crafter's Journal is loaded.
MasterOptions_Module("CraftersJournal_CheapConsumables", { "CraftersJournal" }, function(ADDON)

-- Cheap Consumables: the food, drink, potions and ammo on the auction house worth buying for this character - and, with Cooking,
-- what you can cook instead.
--
-- A "Cheap Consumables" tab of the auction house (LibAHTab, beside Cheap Disenchants, Pattern Market, Auctionator's and
-- CheapUpgrades'), in the auction house's own look. Sections: Food (by the health it restores), Drink (by the mana - a
-- character without mana has none), Buff food (what makes you Well Fed, or does something else than restore: by what
-- its buff is worth to your spec - its stats at CheapUpgrades' weights, GearMatic's with CheapUpgrades_GearMatic; without
-- CheapUpgrades by the level it needs), Health potions and Mana potions (by what they restore, the middle of its range;
-- one that restores both is in both), Other potions (Swiftness, Free Action, protection ...: by the level they need),
-- Ammo (the kinds your ranged weapon fires, by the damage per second it adds - KeepFood's), First aid (bandages by what they
-- heal, then what cures poisons, diseases and bleeds by the level it works up to: what your First Aid can use), Your class
-- (what's made for your class: Thistle Tea, rage potions), Elixirs (flasks and scrolls too: by what they're worth to your
-- spec, as buff food; what gives no stats last), Cooking.
-- A recipe you know for any of them, whatever the profession: what its reagents cost is beside the auction house's price,
-- the cheaper of the two counts, and what isn't on the auction house is listed too. Ctrl-click: the reagents on Crafter's
-- Journal's shopping list.
-- Only what you can use at your level. Two lists: Best - the strongest first, the cheapest listing of each; Best value -
-- what you get per gold, among what's at least half as good as the best (the 1-copper bread doesn't win).
-- Cooking: the recipes you know or can learn now (your Cooking skill, your faction and class) whose food you can eat -
-- where to learn it (trainer and fee, recipe vendor, quest, drop, auction house), what its reagents cost (each at the
-- cheaper of a vendor - Crafter's Journal's vendor prices - and the auction house) against buying the food itself.
--
-- No scan of its own: the prices are the auction house as Master Options last saw it (Shared.lua, S.AuctionNow) -
-- Crafter's Journal's last scan (it reads every full read of the auction house, whoever asks for it) and Auctionator's
-- quick scan as it completes, taken in once for every tab. A reagent neither has priced: at Auctionator's price. A
-- row's click searches for the item in the auction house's own Buy view (nothing is bought here).
-- Crafter's Journal has no API for other addons: its addon table is read, every call guarded; nothing of it is changed.
-- Restock: what you're short of - food, drink, health and mana potions, up to your "keep" numbers (KeepFood's) - as
-- Auctionator's shopping list "Consumables": the first item of each section, in the order picked (Best or Best value).
-- MasterOptionsDB.cheapConsumables = { section = "food" ..., mode = "best" | "value" }

local S = MasterOptions_Shared
local Now = S.AuctionNow
local _, Check = S.ErrorReporters(ADDON)
local FOOD_CLASS, FOOD_SUBCLASS, PROJECTILE_CLASS = 0, 5, 6
local POTION_SUBCLASS = 1 -- (of FOOD_CLASS: Consumable)
local AMMO_KIND = { [2] = "arrow", [3] = "bullet" }
local COOKING = 185
local VALUE_SHARE = 0.5 -- Best value: among what's at least this share as good as the best
local SECTIONS = { "food", "drink", "buff", "health", "mana", "potion", "elixir", "aid", "class", "ammo", "cook" }
local SECTION_NAME = { food = "Food", drink = "Drink", buff = "Buff food", health = "Health potions", mana = "Mana potions",
    potion = "Other potions", elixir = "Elixirs, flasks and scrolls", aid = "Bandages and cures", class = "Consumables for your class", ammo = "Ammo", cook = "Cooking" }
-- (the buttons: eleven in one row)
local SECTION_BUTTON = { health = "Health", mana = "Mana", potion = "Potions", elixir = "Elixirs", aid = "First aid", class = "Class" }
local SECTION_WIDTH = { food = 50, drink = 52, buff = 76, health = 60, mana = 52, potion = 64, elixir = 60, aid = 70, class = 52, ammo = 54,
    cook = 66 }

local function DB()
    if type(MasterOptionsDB) ~= "table" then return {} end
    if type(MasterOptionsDB.cheapConsumables) ~= "table" then MasterOptionsDB.cheapConsumables = {} end
    return MasterOptionsDB.cheapConsumables
end
local function KF() return type(_G.MasterOptions_KeepFood) == "table" and _G.MasterOptions_KeepFood or nil end
local function CJ() return S.CraftersJournal() end
local function Level() return (UnitLevel and tonumber(UnitLevel("player"))) or 60 end
local Info = S.ItemInfo

local dirty = true
local Refresh
Now.OnChange(function() dirty = true; if Refresh then Check("listing consumables", pcall(Refresh)) end end)
S.AuctionFeed.Hook() -- (Auctionator and Crafter's Journal, if they weren't there yet when Shared.lua was read)

---------------------------------------------------------------------------
-- What an item is: food and drink, potions, arrows, bullets; what it restores, whether it makes you Well Fed
---------------------------------------------------------------------------
local BREW = { [2] = "Elixir", [3] = "Flask", [4] = "Scroll" } -- (of FOOD_CLASS)
local kindCache, brew = {}, {} -- brew[id]: which of these
local function Kind(id) -- "food" | "potion" | "elixir" | "other" (consumables) | "arrow" | "bullet" | false
    local k = kindCache[id]
    if k ~= nil then return k end
    local f = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant
    local classID, subclassID
    if f then classID, subclassID = select(6, f(id)) end
    k = (classID == FOOD_CLASS and (subclassID == FOOD_SUBCLASS and "food" or subclassID == POTION_SUBCLASS and "potion"
        or BREW[subclassID] and "elixir" or "other"))
        or (classID == PROJECTILE_CLASS and AMMO_KIND[subclassID]) or false
    if classID then kindCache[id], brew[id] = k, k == "elixir" and BREW[subclassID] or nil end
    return k
end

-- items whose data the client hasn't got yet: loaded, then the lists worked out again (once, a moment later)
local Later = S.Debounce(function() dirty = true; if Refresh then Refresh() end end, 0.5)
local function Load(id) S.LoadItem(id, Later) end

---------------------------------------------------------------------------
-- Making it yourself: every profession's recipes, by what they make
---------------------------------------------------------------------------
local function Known(cj, spellID)
    if type(cj.IsRecipeKnown) ~= "function" then return false end
    local ok, known = pcall(cj.IsRecipeKnown, cj, spellID)
    return ok and known == true
end

-- one of what a recipe makes: its reagents' cost, each at the cheaper of a vendor and the auction house; true: a reagent has
-- no price; the reagents
local function Cost(cj, r, items, at)
    local vendor = type(cj.Data.VendorPrices) == "table" and cj.Data.VendorPrices or {}
    local cost, partial, reagents = 0, false, {}
    for _, rg in ipairs(type(r.r) == "table" and r.r or {}) do
        local id, n = rg[1], rg[2] or 1
        local ah = Now.Price(id, items, at, true)
        local v = vendor[id]
        local unit, from = nil, nil
        if v and (not ah or v <= ah) then unit, from = v, "vendor" elseif ah then unit, from = ah, "auction house" end
        if unit then cost = cost + unit * n else partial = true end
        reagents[#reagents + 1] = { itemID = id, count = n, unit = unit, from = from }
    end
    return cost / math.max(1, (r.out[2] or 1)), partial, reagents
end

local makers -- [item] = { { spell, recipe, profession } ... }
local function Makers(cj)
    if makers then return makers end
    makers = {}
    for prof, data in pairs(type(cj.Data) == "table" and cj.Data or {}) do
        for spellID, r in pairs(type(data) == "table" and type(data.recipes) == "table" and data.recipes or {}) do
            local made = type(r) == "table" and type(r.out) == "table" and r.out[1]
            if made then
                makers[made] = makers[made] or {}
                table.insert(makers[made], { spellID, r, prof })
            end
        end
    end
    return makers
end

-- the cheapest recipe you know for it: { cost, partial, reagents, make = recipe, spellID, prof }, or nil
local function Make(id, items, at)
    local cj = CJ()
    local best
    for _, m in ipairs(cj and Makers(cj)[id] or {}) do
        if Known(cj, m[1]) then
            local cost, partial, reagents = Cost(cj, m[2], items, at)
            if not best or (best.partial and not partial) or (best.partial == partial and cost < best.cost) then
                best = { cost = cost, partial = partial, reagents = reagents, make = m[2], spellID = m[1],
                    prof = type(cj.ProfLabel) == "function" and cj:ProfLabel(m[3]) or m[3] }
            end
        end
    end
    return best
end

---------------------------------------------------------------------------
-- The lists
---------------------------------------------------------------------------
-- { food = {...}, drink, buff, health, mana, potion, elixir, aid, class, ammo }: entries { itemID, link, name, quality, texture, level,
-- price, src, stat, buff }. price: the cheaper of buy (the auction house's; nil: not listed) and cost (making it: Make's
-- fields); unsure: not listed, and a reagent has no price
local lists

local function Collect()
    local kf = KF()
    local items, at, live = Now.Snapshot()
    local level = Level()
    local mana = not kf or kf.UsesMana()
    local kinds = kf and kf.AmmoKinds() or {}
    local weights, weightsName = S.SpecWeights()
    local out = { food = {}, drink = {}, buff = {}, health = {}, mana = {}, potion = {}, elixir = {}, aid = {}, class = {}, ammo = {},
        weights = weightsName }
    local seen = {}
    local function Consider(id)
        if seen[id] then return end
        seen[id] = true
        local k = Kind(id)
        if not k or (k ~= "food" and k ~= "potion" and k ~= "elixir" and k ~= "other" and not kinds[k]) then return end
        local price, src = Now.Price(id, items, at)
        local make = Make(id, items, at)
        if not (price or make) then return end
        local name, link, quality, minLevel, texture, stack = Info(id)
        if not name then return Load(id) end
        if minLevel > level then return end
        local function Entry(stat, extra)
            local e = { itemID = id, link = link, name = name, quality = quality, texture = texture, level = minLevel,
                buy = price, price = price, src = src, stat = stat, stack = stack }
            for key, v in pairs(make or {}) do e[key] = v end
            if make and (not price or (not make.partial and make.cost < price)) then e.price = make.cost end
            e.unsure = not price and make.partial or nil
            for key, v in pairs(extra or {}) do e[key] = v end
            return e
        end
        if k == "food" or k == "potion" or k == "elixir" or k == "other" then
            local aid = S.Aid(id)
            if not aid and (k == "other" or k == "elixir") then return Load(id) end
            aid = aid or { kinds = {} }
            if S.AidUsable(aid) then
                for i, kind in ipairs(S.AID_KINDS) do
                    if aid.kinds[kind] then -- (one that cures two things: once)
                        out.aid[#out.aid + 1] = Entry(aid.kinds[kind], { buff = aid.use, group = i })
                        break
                    end
                end
                if aid.class then out.class[#out.class + 1] = Entry(minLevel, { buff = aid.use, group = S.RankGroup(name) }) end
            end
            if k == "elixir" and aid.class ~= false then
                local score = weights and S.BuffWorth(aid.use, weights)
                out.elixir[#out.elixir + 1] = Entry(weights and (score or 0) or minLevel,
                    { buff = aid.use, score = score, unrated = weights and not score, brew = brew[id] })
            end
            if k == "elixir" or k == "other" or (k == "food" and aid.class ~= nil) then return end
        end
        if k == "potion" then
            local p = S.Potion(id)
            if not p then return Load(id) end
            if p.hp > 0 then out.health[#out.health + 1] = Entry(p.hp) end
            if p.mp > 0 and mana then out.mana[#out.mana + 1] = Entry(p.mp) end
            if p.hp == 0 and p.mp == 0 then out.potion[#out.potion + 1] = Entry(minLevel, { buff = p.use }) end
            return
        end
        if k ~= "food" then
            local dps = kf and kf.AmmoDps(id) or 0
            out.ammo[#out.ammo + 1] = Entry(dps, { kind = k })
            return
        end
        local hp, mp = 0, 0
        if kf and kf.Restores then hp, mp = kf.Restores(id) end
        local buff = S.FoodBuff(id)
        if hp == nil or buff == nil then return Load(id) end
        if buff or (hp == 0 and mp == 0) then
            -- by what it's worth to your spec (CheapUpgrades' weights), else by the level it needs
            local score = weights and S.FoodWorth(id, weights) or nil
            out.buff[#out.buff + 1] = Entry(score or minLevel,
                { buff = type(buff) == "table" and buff.use or buff or nil, hp = hp, mp = mp, score = score })
            return
        end
        if hp > 0 then out.food[#out.food + 1] = Entry(hp) end
        if mp > 0 and mana then out.drink[#out.drink + 1] = Entry(mp) end
    end
    for id in pairs(items) do if type(id) == "number" then Consider(id) end end
    for id in pairs(live) do Consider(id) end
    for id in pairs(CJ() and Makers(CJ()) or {}) do Consider(id) end -- (not listed, but you can make it)
    return out
end

-- Best: the strongest first (the same: the cheapest). Best value: what you get per gold, among what's at least half as
-- good as the best listed. Buff food: worth to your spec (its score) the same way; without CheapUpgrades' weights,
-- Best by the level it needs, Best value the cheapest of what needs a level within ten of the best. Other potions: by
-- level, Best value the cheapest - each does something else. Elixirs: as buff food, Best value against the best of its kind (a
-- flask doesn't push every scroll out) and only what's worth something. First aid and Your class: bandages, poison cures ... (Thistle
-- Tea, rage potions ...) one after the other, each in that order - a class consumable by its level
local function Rank(list, mode, section, weighted)
    local out = {}
    if section == "aid" or section == "class" then
        local groups, names = {}, {}
        for _, e in ipairs(list) do
            if not groups[e.group] then groups[e.group] = {}; names[#names + 1] = e.group end
            table.insert(groups[e.group], e)
        end
        table.sort(names)
        for _, g in ipairs(names) do
            for _, e in ipairs(Rank(groups[g], mode, section == "class" and "rank" or "cure")) do out[#out + 1] = e end
        end
        return out
    end
    local byLevel = section == "rank" or ((section == "buff" or section == "elixir") and not weighted)
    local function Unsure(a, b) return (a.unsure or false) ~= (b.unsure or false) end -- (what it costs isn't known: last)
    if mode == "value" then
        local tops = {} -- (by kind: elixirs, flasks and scrolls; anything else is one kind)
        for _, e in ipairs(list) do tops[e.brew or ""] = math.max(tops[e.brew or ""] or 0, e.stat) end
        for _, e in ipairs(list) do
            local good
            local top = tops[e.brew or ""]
            if section == "potion" then good = true
            elseif byLevel then good = e.stat >= top - 10
            else good = e.stat >= top * VALUE_SHARE and (section ~= "elixir" or e.stat > 0) end
            if good then out[#out + 1] = e end
        end
        if byLevel or section == "potion" then
            table.sort(out, function(a, b)
                if Unsure(a, b) then return not a.unsure end
                if a.price ~= b.price then return a.price < b.price end
                return a.stat > b.stat
            end)
        else
            table.sort(out, function(a, b)
                if Unsure(a, b) then return not a.unsure end
                local x, y = a.stat / math.max(1, a.price), b.stat / math.max(1, b.price)
                if x ~= y then return x > y end
                return a.name < b.name
            end)
        end
    else
        for _, e in ipairs(list) do out[#out + 1] = e end
        table.sort(out, function(a, b)
            if a.stat ~= b.stat then return a.stat > b.stat end
            if Unsure(a, b) then return not a.unsure end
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

-- where to learn it: "Cooking trainer, 1g" / "Recipe from Shandrina, 40s; auction house 30s" / "Recipe from a quest" / ...
local function Learn(r, items, at)
    if r.basic then return "learned with Cooking" end
    if r.fee then return "Cooking trainer, " .. S.Money(r.fee) .. (r.unlock and " (after a quest)" or "") end
    if r.favor then return ("Merchant's Favor x%d (your faction's camp)"):format(r.favor) end
    if r.scroll then
        local text = S.CraftersJournalScrollSource(r)
        local ah = Now.Price(r.scroll, items, at)
        if ah then text = (text and (text .. "; ") or "Recipe: ") .. "auction house " .. S.Money(ah) end
        return text or "Recipe (where from: unknown)"
    end
    if r.trainer then return "Cooking trainer" end
    return "?"
end

local function Recipes()
    local cj = CJ()
    local data = cj and type(cj.Data) == "table" and type(cj.Data.Cooking) == "table" and cj.Data.Cooking
    if not (data and type(data.recipes) == "table") then return nil, "Crafter's Journal has no Cooking recipes." end
    local skill = CookingSkill(cj)
    if not skill or skill <= 0 then return nil, "You don't have Cooking - learn it at a Cooking trainer to cook your own food." end
    local kf = KF()
    local items, at = Now.Snapshot()
    local level, mine = Level(), Faction()
    local class = UnitClass and select(2, UnitClass("player"))
    local mana = not kf or kf.UsesMana()
    local out = {}
    for spellID, r in pairs(data.recipes) do
        local made = type(r) == "table" and type(r.out) == "table" and r.out[1]
        local ok = made and Kind(made) == "food" and not r.bop
            and (not r.faction or r.faction:sub(1, 1) == mine) and (not r.class or r.class == class)
        local known = ok and Known(cj, spellID)
        if ok and (known or (tonumber(r.train) or 0) <= skill) then
            local name, link, quality, minLevel, texture, stack = Info(made)
            local hp, mp = 0, 0
            if name and kf and kf.Restores then hp, mp = kf.Restores(made) end
            local buff = name and S.FoodBuff(made)
            if not name or hp == nil or buff == nil then Load(made)
            elseif minLevel <= level and (hp > 0 or mana or buff) then
                local each, partial, reagents = Cost(cj, r, items, at)
                local section = (buff or (hp == 0 and mp == 0)) and "buff" or (hp > 0 and "food" or "drink")
                out[#out + 1] = {
                    spellID = spellID, itemID = made, link = link, name = name, quality = quality, texture = texture,
                    level = minLevel, known = known, learn = not known and Learn(r, items, at) or nil,
                    cost = each, partial = partial, reagents = reagents, buy = (Now.Price(made, items, at)),
                    section = section, stat = section == "buff" and minLevel or (hp > 0 and hp or mp), hp = hp, mp = mp,
                    buff = type(buff) == "table" and buff.use or buff or nil, recipe = r.name, make = r, stack = stack,
                }
            end
        end
    end
    return out
end

-- Best: the strongest food first (food, then drink, then buff food). Best value: the most saved against buying
-- (what isn't on the auction house: the cheapest to cook; with a reagent nobody has a price for, what it costs isn't known: last)
local SECTION_ORDER = { food = 1, drink = 2, buff = 3 }
local function RankRecipes(list, mode)
    local out = {}
    for _, e in ipairs(list) do out[#out + 1] = e end
    if mode == "value" then
        table.sort(out, function(a, b)
            if a.partial ~= b.partial then return b.partial end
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

local recipes, noCooking
local function Section() local s = DB().section; return SECTION_NAME[s or ""] and s or "food" end
local function Mode() return DB().mode == "value" and "value" or "best" end

-- the list shown: the section's, in the mode's order (worked out again when the prices, your level or gear changed)
local function Shown()
    if dirty then
        lists, recipes, noCooking = nil, nil, nil
        dirty = false
    end
    local section, mode = Section(), Mode()
    if section == "cook" then
        if not recipes and not noCooking then recipes, noCooking = Recipes() end
        return recipes and RankRecipes(recipes, mode) or {}, noCooking
    end
    lists = lists or Collect()
    return Rank(lists[section] or {}, mode, section, lists.weights ~= nil)
end

-- What to buy to be back at your keep numbers: { { itemID, name, quantity, section } }, and the sections with nothing
-- listed. What you carry counts when it's at least half as good as what would be bought (old bread doesn't)
local RESTOCK = { { "food", "keepFood" }, { "drink", "keepDrink", true }, { "health", "keepPotion" }, { "mana", "keepPotion", true } }
local function Listed(list) -- (Restock buys: only what's on the auction house, at its price)
    local out = {}
    for _, e in ipairs(list or {}) do
        if e.buy then out[#out + 1] = { itemID = e.itemID, name = e.name, stat = e.stat, price = e.buy } end
    end
    return out
end
local function Restock()
    local kf = KF()
    if not (kf and type(kf.Lists) == "function" and type(kf.Amount) == "function") then return nil end
    Shown() -- (the prices and lists as they are now)
    lists = lists or Collect()
    local foods, drinks, _, potions = kf.Lists()
    local carried = { food = foods, drink = drinks, health = potions.health, mana = potions.mana }
    local out, none = {}, {}
    for _, r in ipairs(RESTOCK) do
        local section, keep = r[1], kf.Amount(r[2])
        if keep > 0 and (not r[3] or kf.UsesMana()) then
            local pick = Rank(Listed(lists[section]), Mode(), section, false)[1]
            local have = 0
            for _, c in ipairs(carried[section]) do
                if not pick or c.value >= pick.stat * VALUE_SHARE then have = have + c.count end
            end
            if have < keep then
                if pick then out[#out + 1] = { itemID = pick.itemID, name = pick.name, quantity = keep - have, section = section }
                else none[#none + 1] = SECTION_NAME[section]:lower() end
            end
        end
    end
    return out, none
end

local RESTOCK_LIST = "Consumables"
local function Say(text) print("|cff4da6ffMaster Options|r: " .. text) end
local function RestockToAuctionator()
    local list, none = Restock()
    if not list then Say("Restock needs the module KeepFood (/mo > Modules).") return end
    local missing = #none > 0 and (" Not on the auction house (at the last scan): " .. table.concat(none, ", ") .. ".") or ""
    if #list == 0 then
        Say((#none > 0 and "nothing to put on the list." or "you carry as much food, drink and potions as you keep (/mo > Vendor and bank).") .. missing)
        return
    end
    if not S.AuctionatorList(RESTOCK_LIST, list) then Say("Restock needs Auctionator, for its shopping lists.") return end
    local names = {}
    for _, e in ipairs(list) do names[#names + 1] = ("%dx %s"):format(e.quantity, e.name) end
    Say(("%s in Auctionator's shopping list \"%s\" - its Shopping tab searches them.%s"):format(table.concat(names, ", "), RESTOCK_LIST, missing))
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
    health = { stat = "Restores", price = "Price each", value = "Health per 1g" },
    mana = { stat = "Restores", price = "Price each", value = "Mana per 1g" },
    potion = { stat = "Effect", price = "Price each", value = "5 of them" },
    elixir = { stat = "Effect", price = "Price each", value = "5 of them" },
    aid = { stat = "Does", price = "Price each", value = "10 of them" },
    class = { stat = "Effect", price = "Price each", value = "10 of them" },
    ammo = { stat = "Damage per second", price = "Price each", value = "1000 of them" },
    cook = { stat = "Recipe", price = "Cook (each)", value = "Buy (each)" },
}
local Money = S.Money
local function Short(n) return n >= 10000 and ("%.0fk"):format(n / 1000) or tostring(math.floor(n + 0.5)) end

-- a recipe's reagents and what one costs to make, against buying it
local function MakeLines(e, verb)
    local doing = verb == "cook" and "cooking" or "making"
    local Doing = verb == "cook" and "Cooking" or "Making"
    GameTooltip:AddLine("Reagents:", 1, 0.82, 0)
    for _, rg in ipairs(e.reagents) do
        local name = Info(rg.itemID) or ("item " .. rg.itemID)
        GameTooltip:AddDoubleLine(("  %dx %s"):format(rg.count, name),
            rg.unit and (Money(rg.unit * rg.count) .. " |cff9d9d9d(" .. rg.from .. ")|r") or "|cffff6666no price|r", 1, 1, 1, 1, 1, 1)
    end
    local makes = type(e.make) == "table" and e.make.out[2] or 1
    if makes > 1 then GameTooltip:AddLine(("  for %d of them"):format(makes), 0.7, 0.7, 0.7) end
    GameTooltip:AddDoubleLine(Doing .. " one costs" .. (e.partial and " (some prices missing)" or ""), Money(e.cost), 1, 0.82, 0, 1, 1, 1)
    if e.buy then
        GameTooltip:AddDoubleLine("Buying one costs", Money(e.buy), 1, 0.82, 0, 1, 1, 1)
        local saved = e.buy - e.cost
        if e.partial and saved >= 0 then GameTooltip:AddLine("Whether " .. doing .. " saves anything isn't known: a reagent has no price.", 0.7, 0.7, 0.7, true)
        elseif saved >= 0 then GameTooltip:AddDoubleLine(Doing .. " saves", Money(saved), 1, 0.82, 0, 0.3, 1, 0.3)
        else GameTooltip:AddDoubleLine("Buying saves", Money(-saved), 1, 0.82, 0, 1, 0.4, 0.4) end
    else
        GameTooltip:AddLine("Not on the auction house (at the last scan): " .. verb .. " it.", 0.7, 0.7, 0.7, true)
    end
end

local function RowTooltip(self)
    local e = S.AuctionRowTooltip(self)
    if not e then return end
    if e.section then -- (a row of Cooking)
        GameTooltip:AddLine(e.known and "You know this recipe." or ("Learn it: " .. (e.learn or "?")), e.known and 0.3 or 1, 1, e.known and 0.3 or 0.4, true)
        MakeLines(e, "cook")
    else
        if e.buy then
            GameTooltip:AddDoubleLine("Price each", Money(e.buy), 1, 0.82, 0, 1, 1, 1)
            if (e.stack or 1) > 1 then GameTooltip:AddDoubleLine(("A stack (%d)"):format(e.stack), Money(e.buy * e.stack), 1, 0.82, 0, 1, 1, 1) end
        end
        if e.reagents then
            GameTooltip:AddLine(("You can make it (%s)."):format(e.prof), 0.3, 1, 0.3)
            MakeLines(e, "make")
        end
        if e.score then
            GameTooltip:AddDoubleLine("Worth to your spec", e.score > 0 and ("%.1f"):format(e.score) or "nothing", 1, 0.82, 0, 1, 1, 1)
            GameTooltip:AddLine("Its buff's stats at your stat weights (" .. (lists and lists.weights or "CheapUpgrades'")
                .. ") - the same weights CheapUpgrades rates gear with.", 0.7, 0.7, 0.7, true)
        end
        if e.buy then GameTooltip:AddLine("From " .. (e.src or "the last scan") .. ".", 0.7, 0.7, 0.7, true) end
    end
    if S.HasMaterials(e.make) then GameTooltip:AddLine("Ctrl-click: its reagents on Crafter's Journal's shopping list (again: for one more).", 0.7, 0.7, 0.7, true) end
    GameTooltip:AddLine("Click: open it in Buy, where you buy it.  Shift-click: link in chat.", 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
end

local function Changed() offset = 0; if Refresh then Refresh() end end
local SECTION_HELP = {
    food = "Food you can eat at your level, by the health it restores.",
    drink = "Drinks you can use at your level, by the mana they restore.",
    buff = "Food that makes you Well Fed (or does something else than restore), by what its buff is worth to your spec - CheapUpgrades' stat weights (GearMatic's, with Master Options). Without CheapUpgrades: by the level it needs.",
    health = "Potions you can use at your level, by the health they restore (the middle of their range).",
    mana = "Potions you can use at your level, by the mana they restore (the middle of their range).",
    potion = "Every other potion you can use at your level (Swiftness, Free Action, protection ...), by the level it needs. Hover one for all it does.",
    elixir = "Elixirs, flasks and scrolls you can use at your level, by what they're worth to your spec - CheapUpgrades' stat weights (GearMatic's, with Master Options). What gives no stats (water breathing, resistance) comes last. Without CheapUpgrades: by the level they need.",
    aid = "Bandages you have the First Aid for, by what they heal; then what cures poisons, diseases and bleeds, by the level it works up to.",
    class = "What's made for your class (a rogue's Thistle Tea, a warrior's rage potions), the highest rank of each first.",
    ammo = "The ammo your ranged weapon fires, by the damage per second it adds.",
    cook = "The Cooking recipes you know or can learn now: where to learn them, what the reagents cost against buying the food.",
}

-- row one: the sections; row two: the lists, then Quick scan and where the prices are from (S.AuctionListWindow)
local function Controls(h)
    h.sections = {}
    local prev
    for _, s in ipairs(SECTIONS) do
        local b = S.AuctionButton(h, SECTION_WIDTH[s], SECTION_BUTTON[s] or SECTION_NAME[s], function() DB().section = s; Changed() end, SECTION_HELP[s])
        if prev then b:SetPoint("LEFT", prev, "RIGHT", 2, 0) else b:SetPoint("TOPLEFT", LEFT, -(TITLE_H + 6)) end
        h.sections[s] = b
        prev = b
    end
    h.best = S.AuctionButton(h, 60, "Best", function() DB().mode = nil; Changed() end,
        "The strongest first - the cheapest listing of each. Cooking: the strongest food first.")
    h.best:SetPoint("TOPLEFT", LEFT, -(TITLE_H + 32))
    h.value = S.AuctionButton(h, 84, "Best value", function() DB().mode = "value"; Changed() end,
        "What you get per gold, among what's at least half as good as the best (buff food and elixirs: worth to your spec per gold; other potions: the cheapest). Cooking: the most saved against buying.")
    h.value:SetPoint("LEFT", h.best, "RIGHT", 2, 0)
    h.stack = S.AuctionButton(h, 78, "Per stack", function() DB().perStack = not DB().perStack or nil; Changed() end,
        "Prices for a whole stack (20 bread, 200 arrows - however many the item stacks to) instead of one. The order stays the same.")
    h.stack:SetPoint("LEFT", h.value, "RIGHT", 12, 0)
    h.restock = S.AuctionButton(h, 72, "Restock", function() Check("restocking consumables", pcall(RestockToAuctionator)) end,
        "What you're short of - food, drink, health and mana potions, up to how many you keep (/mo > Vendor and bank) - as Auctionator's shopping list \"Consumables\": the first of each section, in the order lit here (Best or Best value). You buy it in Auctionator's Shopping tab.")
    h.restock:SetPoint("LEFT", h.stack, "RIGHT", 2, 0)
    return h.restock
end

local function Build()
    if host then return host end
    local h = S.AuctionListWindow({
        name = "MasterOptionsCheapConsumables", title = "Cheap Consumables", titleH = TITLE_H, topH = TOP_H, footH = FOOT_H,
        rowH = LIST_ROW, cols = COLS, tooltip = RowTooltip, controls = Controls,
        scroll = function(delta) offset = offset - delta * 3; if Refresh then Refresh() end end,
        show = function() dirty = true; if Refresh then Refresh() end end, -- (your level, bags or ranged weapon may have changed)
        changed = Changed,
        click = function(e) return S.MaterialsClick(Check, e.make, e.spellID or e.itemID, e.name) end,
        searchText = function(e) -- (a buff's stat, a recipe's name, where to learn it)
            return table.concat({ e.buff or "", e.brew or "", e.recipe or "", e.learn or "" }, "\n")
        end,
    })
    if not h then return nil end
    for _, r in ipairs(h.rows) do
        r.sub:SetPoint("RIGHT", h.headers.name, "RIGHT", -6, 0)
        r.sub:SetWordWrap(false)
        r.stat = S.AuctionCell(r, h.headers.stat, "LEFT")
        r.price, r.value = S.AuctionCell(r, h.headers.price, "RIGHT"), S.AuctionCell(r, h.headers.value, "RIGHT")
    end
    host = h
    return h
end

-- prices for one, or for a stack (Per stack): how many
local function PerStack() return DB().perStack == true end
local function Many(e) return PerStack() and (e.stack or 1) or 1 end

-- what a row says, by section
local function Fill(r, e, section)
    local n = Many(e)
    local stackNote = PerStack() and ("stack of " .. (e.stack or 1)) or nil
    if section == "cook" then
        local notes = { e.known and "|cff4dff4dknown|r" or "|cffffd100learnable|r" }
        if e.section ~= "food" then notes[#notes + 1] = SECTION_NAME[e.section]:lower() end
        if e.stat and e.section ~= "buff" then notes[#notes + 1] = ("restores %s %s"):format(Short(e.stat), e.section == "drink" and "mana" or "health") end
        notes[#notes + 1] = stackNote
        r.sub:SetText(table.concat(notes, "  -  "))
        r.stat:SetText(e.known and (e.recipe or "") or ("|cffffd100" .. (e.learn or "?") .. "|r"))
        r.price:SetText(Money(e.cost * n) .. (e.partial and "|cffff6666*|r" or ""))
        if e.buy and e.partial and e.buy >= e.cost then -- (a reagent without a price: no saving to claim)
            r.value:SetText(Money(e.buy * n))
        elseif e.buy then
            local saved = (e.buy - e.cost) * n
            r.value:SetText(("%s |cff%s(%s%s)|r"):format(Money(e.buy * n), saved >= 0 and "4dff4d" or "ff6666",
                saved >= 0 and "-" or "+", Money(math.abs(saved))))
        else
            r.value:SetText("|cff9d9d9dnot listed|r")
        end
        return
    end
    local notes = {}
    if e.cost then -- (the price shown is the cheaper: the other one, if there is one)
        local cost = Money(e.cost * n) .. (e.partial and "|cffff6666*|r" or "")
        if not e.buy then notes[1] = "|cff4dff4dyou make it|r, not listed"
        elseif not e.partial and e.cost < e.buy then notes[1] = "|cff4dff4dyou make it|r, buying: " .. Money(e.buy * n)
        else notes[1] = "making it: " .. cost end
    end
    notes[#notes + 1] = e.brew
    if e.level and e.level > 0 then notes[#notes + 1] = "Requires level " .. e.level end
    notes[#notes + 1] = stackNote
    r.sub:SetText(table.concat(notes, "  -  "))
    r.price:SetText(Money(e.price * n) .. (e.unsure and "|cffff6666*|r" or ""))
    if section == "ammo" then
        r.stat:SetText(("%.1f"):format(e.stat))
        r.value:SetText(Money(e.price * 1000))
    elseif section == "potion" then
        r.stat:SetText(e.buff or "")
        r.value:SetText(Money(e.price * 5))
    elseif section == "elixir" then
        r.stat:SetText(e.buff or "")
        if e.unrated then r.value:SetText("|cff9d9d9dno stats|r")
        elseif e.score then r.value:SetText(e.score > 0 and ("%.1f"):format(e.score) or "|cff9d9d9dnothing|r")
        else r.value:SetText(Money(e.price * 5)) end
    elseif section == "aid" or section == "class" then
        r.stat:SetText(e.buff or "")
        r.value:SetText(Money(e.price * 10))
    elseif section == "buff" then
        r.stat:SetText(e.buff or "")
        local restores = (e.hp or 0) > 0 and (Short(e.hp) .. " health") or ((e.mp or 0) > 0 and (Short(e.mp) .. " mana") or "")
        if e.score then -- (worth to your spec in the last column, what it restores beside the level it needs)
            if restores ~= "" then r.sub:SetText(r.sub:GetText() .. "  -  restores " .. restores) end
            r.value:SetText(e.score > 0 and ("%.1f"):format(e.score) or "|cff9d9d9dnothing|r")
        else
            r.value:SetText(restores)
        end
    else
        r.stat:SetText(Short(e.stat) .. ((section == "drink" or section == "mana") and " mana" or " health"))
        r.value:SetText(Short(e.stat / math.max(1, e.price) * 10000))
    end
end

Refresh = function()
    if not (host and host:IsShown()) then return end
    local section, mode = Section(), Mode()
    local why
    results, why = Shown()
    for key, text in pairs(HEADERS[section]) do host.headers[key]:SetText(text) end
    if (section == "buff" or section == "elixir") and lists and lists.weights then host.headers.value:SetText("Worth to your spec") end
    if PerStack() then
        host.headers.price:SetText(section == "cook" and "Cook (stack)" or "Price per stack")
        if section == "cook" then host.headers.value:SetText("Buy (stack)") end
    end
    S.AuctionLight(host.stack, PerStack())
    for s, b in pairs(host.sections) do S.AuctionLight(b, s == section) end
    S.AuctionLight(host.best, mode == "best")
    S.AuctionLight(host.value, mode == "value")
    local empty = why
    if not empty and section == "ammo" and not next(KF() and KF().AmmoKinds() or {}) then
        empty = "No ranged weapon that fires ammo - wear a bow, crossbow or gun."
    elseif not empty and (section == "drink" or section == "mana") and KF() and not KF().UsesMana() then
        empty = ("You don't use mana: no %s needed."):format(section == "drink" and "drinks" or "mana potions")
    end
    local keep = empty ~= nil
    empty = empty or ("The last scan has no %s you can use."):format(SECTION_NAME[section]:lower())
    offset = S.AuctionListShow(host, results, offset, function(r, e) Fill(r, e, section) end, empty, keep)
end

-- the tab: LibAHTab's (Master Options ships it), one tab row with the others, no taint
local AddTab, Open = S.AuctionTab("MasterOptions_CheapConsumables", "Cheap Consumables", Build)

local f = CreateFrame("Frame")
pcall(f.RegisterEvent, f, "AUCTION_HOUSE_SHOW")
f:RegisterEvent("PLAYER_LEVEL_UP")
f:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
pcall(f.RegisterEvent, f, "SKILL_LINES_CHANGED")
pcall(f.RegisterEvent, f, "LEARNED_SPELL_IN_TAB") -- (a recipe learned: known now)
pcall(f.RegisterEvent, f, "CHARACTER_POINTS_CHANGED") -- (talents: other stat weights for buff food)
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
    Restock = Restock, Recipes = function() dirty = true; return Recipes() end, Stale = function() dirty, makers = true, nil end,
}

end)
