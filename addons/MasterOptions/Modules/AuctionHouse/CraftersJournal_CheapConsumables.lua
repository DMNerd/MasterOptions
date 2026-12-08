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
-- For you: one pick of each kind for your class, spec and what you wear, the first in the order lit (Best or Best value) - buff
-- food, an elixir, a flask and a scroll worth something to your spec; a sharpening stone or weightstone for the weapon you
-- hold, or an oil (not where the weapon has something better: a rogue's poisons, a shaman's own imbues; not in a druid's forms
-- or for a hunter who shoots); a rogue's poisons; what's made for your class; ammo, potions, food and drink (a mage conjures
-- them), a bandage. Beside it: how many you have.
-- A rogue's poisons are made, not bought (they bind when picked up): their recipes are here (Crafter's Journal has none), their
-- reagents a vendor's - and free with the Legacy perk Reagent Economy (S.ReagentEconomy).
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
-- Restock (the button, /mo restock, the link in RunningLow's line): what you're short of, up to your "keep" numbers (KeepFood's),
-- as Auctionator's shopping list "Consumables": food, drink, health and mana potions, and the buff food, bandages, cures and class
-- consumables you normally carry - the first of each, in the order picked (Best or Best value). Less what's in the bank; the missing
-- reagents instead where making it is cheaper or the only way. Chat has the rest: bank, vendor, what to make. Not ammo and class
-- reagents: ExtendedVendor_AmmoRestock's.
-- MasterOptionsDB.cheapConsumables = { section = "you" (the first time) | "food" ..., mode = "best" | "value" }

local S = MasterOptions_Shared
local Now = S.AuctionNow
local _, Check = S.ErrorReporters(ADDON)
local FOOD_CLASS, FOOD_SUBCLASS, PROJECTILE_CLASS = 0, 5, 6
local POTION_SUBCLASS = 1 -- (of FOOD_CLASS: Consumable)
local AMMO_KIND = { [2] = "arrow", [3] = "bullet" }
local COOKING = 185
local VALUE_SHARE = 0.5 -- Best value: among what's at least this share as good as the best
local SECTIONS = { "food", "drink", "buff", "health", "mana", "potion", "elixir", "aid", "class", "ammo", "cook" }
local SECTION_NAME = { you = "For you", food = "Food", drink = "Drink", buff = "Buff food", health = "Health potions", mana = "Mana potions",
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
local waiting = 0 -- (how often something wasn't there yet)
local function Load(id) waiting = waiting + 1; S.LoadItem(id, Later) end

---------------------------------------------------------------------------
-- Making it yourself: every profession's recipes, by what they make
---------------------------------------------------------------------------
-- a rogue's poisons (Forever's): [spell] = { what it makes, { reagent, how many } ... }; role: what it's for on your weapons
local POISONS = {
    [8681] = { 6947, { 2928, 1 }, { 3371, 1 }, role = "main" }, [8687] = { 6949, { 2928, 3 }, { 3372, 1 }, role = "main" },     -- Instant
    [8691] = { 6950, { 8924, 1 }, { 3372, 1 }, role = "main" }, [11341] = { 8926, { 8924, 2 }, { 8925, 1 }, role = "main" },
    [11342] = { 8927, { 8924, 3 }, { 8925, 1 }, role = "main" }, [11343] = { 8928, { 8924, 4 }, { 8925, 1 }, role = "main" },
    [2835] = { 2892, { 5173, 1 }, { 3372, 1 }, role = "off" }, [2837] = { 2893, { 5173, 2 }, { 3372, 1 }, role = "off" },       -- Deadly
    [11357] = { 8984, { 5173, 3 }, { 8925, 1 }, role = "off" }, [11358] = { 8985, { 5173, 5 }, { 8925, 1 }, role = "off" },
    [25347] = { 20844, { 5173, 7 }, { 8925, 1 }, role = "off" },
    [3420] = { 3775, { 2930, 1 }, { 3371, 1 } }, [3421] = { 3776, { 8923, 3 }, { 8925, 1 } },                                  -- Crippling
    [5763] = { 5237, { 2928, 1 }, { 2930, 1 }, { 3371, 1 } }, [8694] = { 6951, { 2928, 4 }, { 2930, 4 }, { 3372, 1 } },        -- Mind-numbing
    [11400] = { 9186, { 8924, 2 }, { 8923, 2 }, { 8925, 1 } },
    [13220] = { 10918, { 2930, 1 }, { 5173, 1 }, { 3372, 1 } }, [13228] = { 10920, { 2930, 1 }, { 5173, 2 }, { 3372, 1 } },    -- Wound
    [13229] = { 10921, { 8923, 1 }, { 5173, 2 }, { 8925, 1 } }, [13230] = { 10922, { 8923, 2 }, { 5173, 2 }, { 8925, 1 } },
}
local poisonRole = {} -- [item] = "main" | "off" | false
for _, p in pairs(POISONS) do poisonRole[p[1]] = p.role or false end
local function Class() return UnitClass and select(2, UnitClass("player")) end

local function Known(cj, spellID)
    if POISONS[spellID] then return S.KnowsSpell(spellID) end
    if type(cj.IsRecipeKnown) ~= "function" then return false end
    local ok, known = pcall(cj.IsRecipeKnown, cj, spellID)
    return ok and known == true
end

-- one of what a recipe makes: its reagents' cost, each at the cheaper of a vendor and the auction house; true: a reagent has
-- no price; the reagents
local function Cost(cj, r, items, at)
    local vendor = type(cj.Data.VendorPrices) == "table" and cj.Data.VendorPrices or {}
    local cost, partial, reagents = 0, false, {}
    local free = r.vendor and S.ReagentEconomy() -- (a class ability: no reagents with the perk)
    for _, rg in ipairs(type(r.r) == "table" and r.r or {}) do
        local id, n = rg[1], rg[2] or 1
        local ah = not r.vendor and Now.Price(id, items, at, true) or nil
        local v = free and 0 or vendor[id]
        local unit, from = nil, nil
        if v and (not ah or v <= ah) then unit, from = v, "vendor" elseif ah then unit, from = ah, "auction house" end
        if unit then cost = cost + unit * n else partial = true end
        reagents[#reagents + 1] = { itemID = id, count = n, unit = unit, from = from, vendor = r.vendor }
    end
    return cost / math.max(1, (r.out[2] or 1)), partial, reagents, free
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
    if Class() == "ROGUE" then
        for spellID, p in pairs(POISONS) do
            makers[p[1]] = makers[p[1]] or {}
            table.insert(makers[p[1]], { spellID, { r = { p[2], p[3], p[4] }, out = { p[1], 1 }, vendor = true }, "Poisons" })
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
            local cost, partial, reagents, free = Cost(cj, m[2], items, at)
            if not best or (best.partial and not partial) or (best.partial == partial and cost < best.cost) then
                best = { cost = cost, partial = partial, reagents = reagents, make = not free and m[2] or nil, free = free, spellID = m[1],
                    prof = not m[2].vendor and type(cj.ProfLabel) == "function" and cj:ProfLabel(m[3]) or m[3] }
            end
        end
    end
    return best
end

---------------------------------------------------------------------------
-- Stones and oils: what one is worth on the weapon you hold
---------------------------------------------------------------------------
local WEAPON_CLASS, MAIN_HAND, OFF_HAND = 2, 16, 17
local SHARP = { [0] = true, [1] = true, [6] = true, [7] = true, [8] = true, [15] = true } -- (axes, polearms, swords, daggers)
local BLUNT = { [4] = true, [5] = true } -- (maces)

local function Holds(slot) -- the kind of weapon in that hand, nil: none
    local id = GetInventoryItemID and GetInventoryItemID("player", slot)
    local f = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant
    if not (id and f) then return nil end
    local classID, subclassID = select(6, f(id))
    return classID == WEAPON_CLASS and subclassID or nil
end

-- a stone does nothing for you: your weapon has poisons or your own imbue on it, or you don't fight with it
local function NoStones(w)
    local class = Class()
    if class == "SHAMAN" or class == "DRUID" then return true end
    if class == "HUNTER" then return (tonumber(w.RANGED_ATTACK_POWER) or 0) >= (tonumber(w.ATTACK_POWER) or 0) end
    if class == "ROGUE" then for spellID in pairs(POISONS) do if S.KnowsSpell(spellID) then return true end end end
    return false
end

-- in your stat weights' points, as a buff's (S.BuffWorth); nil: not for a weapon, not for yours, or can't be rated (a chance of a
-- Frostbolt). Damage on each hit: what it adds a second at the weapon's speed, at the weights' weapon damage (without one: as the attack
-- power that adds as much, 14 for 1; half in the off hand)
local function WeaponWorth(use, w)
    local text = (use or ""):lower()
    if text:find("applied to target weapon", 1, true) then return Holds(MAIN_HAND) and S.BuffWorth(use, w) or nil end
    local sharp, blunt = text:match("sharp weapon damage by (%d+)"), text:match("blunt weapon by (%d+)")
    local crit = text:find("critical chance on a melee weapon", 1, true)
    if not (sharp or blunt or crit) or NoStones(w) then return nil end
    if crit then return Holds(MAIN_HAND) and S.BuffWorth(use, w) or nil end
    local fits, best = sharp and SHARP or BLUNT, nil
    local main, off = 2, 2
    if UnitAttackSpeed then main, off = UnitAttackSpeed("player") end
    local dps = tonumber(w.DPS) or 14 * (tonumber(w.ATTACK_POWER) or 0)
    local each = { [MAIN_HAND] = dps, [OFF_HAND] = tonumber(w.OFFHAND_DPS) or dps / 2 }
    for slot, speed in pairs({ [MAIN_HAND] = main, [OFF_HAND] = off }) do
        if fits[Holds(slot) or ""] and speed > 0 then
            local worth = tonumber(sharp or blunt) / speed * each[slot]
            best = math.max(best or 0, math.floor(worth * 100 + 0.5) / 100)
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
    local before = waiting
    local items, at, live = Now.Snapshot()
    local level = Level()
    local mana = not kf or kf.UsesMana()
    local kinds = kf and kf.AmmoKinds() or {}
    local weights, weightsName = S.SpecWeights()
    local out = { food = {}, drink = {}, buff = {}, health = {}, mana = {}, potion = {}, elixir = {}, aid = {}, class = {}, ammo = {},
        weapon = {}, weights = weightsName }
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
            local worth = k == "other" and weights and aid.class == nil and WeaponWorth(aid.use, weights)
            if worth and worth > 0 then out.weapon[#out.weapon + 1] = Entry(worth, { buff = aid.use, score = worth }) end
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
    out.waiting = waiting - before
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
-- For you: one of each kind, for your class and spec
---------------------------------------------------------------------------
local CONJURE = { food = { 587, 597, 990, 6129, 10144, 10145, 28612 }, drink = { 5504, 5505, 5506, 6127, 10138, 10139, 10140 } }
local function Conjures(what)
    if Class() ~= "MAGE" then return false end
    for _, id in ipairs(CONJURE[what]) do if S.KnowsSpell(id) then return true end end
    return false
end
local POISON_PICK = {
    main = { "Main hand poison", "Instant Poison does its damage at once: it's the one for short fights, on both weapons if you like." },
    off = { "Off hand poison", "Deadly Poison adds up over a fight: worth it on what lives longer, an elite or a boss." },
}

local function Picks(from, mode)
    local out = {}
    local weighted = from.weights ~= nil
    local function Add(label, e, section, why)
        if not e then return end
        local copy = {}
        for k, v in pairs(e) do copy[k] = v end
        copy.pick, copy.from, copy.why = label, section, why
        out[#out + 1] = copy
    end
    -- the first of a section's, of those that fit
    local function First(section, fits)
        local list = {}
        for _, e in ipairs(from[section]) do if not fits or fits(e) then list[#list + 1] = e end end
        return Rank(list, mode, section, weighted)[1]
    end
    local function Worth(e) return (e.score or 0) > 0 end
    Add("Buff food", First("buff", Worth), "buff")
    for _, kind in ipairs({ "Elixir", "Flask", "Scroll" }) do
        Add(kind, First("elixir", function(e) return e.brew == kind and Worth(e) end), "elixir")
    end
    Add("Weapon", First("weapon"), "weapon", "For the weapon you hold: damage or stats for 30 minutes.")
    local seen, others = {}, {}
    for _, e in ipairs(Rank(from.class, "best", "class")) do -- (the highest rank, whatever it costs)
        local role = poisonRole[e.itemID]
        if not seen[e.group] then
            seen[e.group] = true
            if role == nil then others[#others + 1] = e
            elseif role then seen[role] = e end -- (Crippling, Wound, Mind-numbing: when you need them, in Class)
        end
    end
    for _, role in ipairs({ "main", "off" }) do Add(POISON_PICK[role][1], seen[role], "class", POISON_PICK[role][2]) end
    for _, e in ipairs(others) do Add("For your class", e, "class") end
    for _, kind in ipairs({ "arrow", "bullet" }) do
        Add(kind == "arrow" and "Arrows" or "Bullets", First("ammo", function(e) return e.kind == kind end), "ammo")
    end
    Add("Health potion", First("health"), "health")
    Add("Mana potion", First("mana"), "mana")
    if not Conjures("food") then Add("Food", First("food"), "food") end
    if not Conjures("drink") then Add("Drink", First("drink"), "drink") end
    Add("Bandage", First("aid", function(e) return e.group == 1 end), "aid")
    return out
end

-- "Combat Rogue", "Rogue" (CheapUpgrades' spec, the one the weights are for)
local function Who()
    local class = UnitClass and UnitClass("player") or ""
    local cu = _G.CheapUpgrades
    local ok, spec = false, nil
    if type(cu) == "table" and type(cu.GetSpec) == "function" then ok, spec = pcall(cu.GetSpec, cu) end
    local name = ok and type(spec) == "table" and type(spec.name) == "string" and spec.name
    return name and (name:find(class, 1, true) and name or (name .. " " .. class)) or class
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
local function Section() local s = DB().section; return SECTION_NAME[s or ""] and s or "you" end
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
    if section == "you" then return Picks(lists, mode) end
    return Rank(lists[section] or {}, mode, section, lists.weights ~= nil)
end

-- What's missing up to your keep numbers: food, drink, health and mana potions always; buff food, each kind of bandage and cure and
-- each of your class's consumables when you normally carry it (RunningLow remembers that). What you carry or have in the bank
-- counts when it's at least half as good as what would be bought (old bread doesn't)
local function Count(id)
    local count = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
    return count and tonumber(count(id, false)) or 0
end
local RESTOCK = { { "food", "keepFood" }, { "drink", "keepDrink", true }, { "health", "keepPotion" }, { "mana", "keepPotion", true } }
-- { { name, option, section (how it's ranked), pool = what could be bought or made, carried, value and ids = what you normally carry } }
local function Kinds(kf)
    local foods, drinks, _, potions, more = kf.Lists()
    local carried = { food = foods, drink = drinks, health = potions.health, mana = potions.mana }
    local out = {}
    for _, r in ipairs(RESTOCK) do
        local section = r[1]
        if (not r[3] or kf.UsesMana()) and not (CONJURE[section] and Conjures(section)) then
            out[#out + 1] = { name = SECTION_NAME[section]:lower(), option = r[2], section = section, pool = lists[section], carried = carried[section] }
        end
    end
    local low = _G.MasterOptions_RunningLow
    local usual = {}
    for kind, h in pairs(type(low) == "table" and low.Habits() or {}) do
        local k = { name = h.name, option = h.option, pool = {}, carried = more and more[kind] or {}, ids = h.ids, value = h.value }
        local group = kind:match("^class:(.+)")
        if h.option == "keepBuff" then
            k.section, k.value = "buff", nil -- (another spec values it otherwise: whatever is the best now)
            for _, e in ipairs(lists.buff) do if not lists.weights or (e.score or 0) > 0 then table.insert(k.pool, e) end end
        elseif h.option == "keepClass" and group then
            k.section = "rank"
            for _, e in ipairs(lists.class) do if e.group == group then table.insert(k.pool, e) end end
        elseif h.option == "keepAid" and kind ~= "healthstones" then
            k.section = "cure"
            for _, e in ipairs(lists.aid) do
                local aid = S.Aid(e.itemID)
                local stat = aid and aid.kinds[kind] -- (one that cures two things: as this one)
                if stat then table.insert(k.pool, setmetatable({ stat = stat }, { __index = e })) end
            end
        end
        if k.section and k.name then usual[#usual + 1] = k end
    end
    table.sort(usual, function(a, b) return a.name < b.name end)
    for _, k in ipairs(usual) do out[#out + 1] = k end
    return out
end

-- the one to get: the first in the order lit (your class's: the highest rank), not much worse than what you normally carry
local function ToGet(k)
    local fits = {}
    for _, e in ipairs(k.pool) do
        if (not e.unsure or poisonRole[e.itemID] ~= nil) and e.stat >= (k.value or 0) * VALUE_SHARE then fits[#fits + 1] = e end
    end
    return Rank(fits, k.section == "rank" and "best" or Mode(), k.section, lists.weights ~= nil)[1]
end

-- how many of these the bank has that are good enough, up to n: each into take
local function FromBank(k, least, n, take)
    local ids, seen = {}, {}
    local function Add(id) if not seen[id] then seen[id] = true; ids[#ids + 1] = id end end
    for _, e in ipairs(k.carried) do if e.value >= least then Add(e.id) end end
    for _, id in ipairs(k.ids or {}) do Add(id) end
    for _, e in ipairs(k.pool) do if e.stat >= least then Add(e.itemID) end end
    local found = 0
    for _, id in ipairs(ids) do
        local some = math.min(S.BankCount(id) or 0, n - found)
        if some > 0 then
            take[id] = math.max(take[id] or 0, some) -- (food that's drink too: once)
            found = found + some
        end
    end
    return found
end

-- The auction house's part: { { itemID, name, quantity } } - the item itself, or the reagents still missing where making it is
-- cheaper or nobody sells it; the kinds with nothing to get; and the rest: { make, vendor, bank = lists like the first, waiting = the
-- game hasn't got every item's data yet }
local function Restock()
    local kf = KF()
    if not (kf and type(kf.Lists) == "function" and type(kf.Amount) == "function") then return nil end
    Shown() -- (the prices and lists as they are now)
    lists = lists or Collect()
    local none, take, order, want = {}, {}, {}, {}
    for _, k in ipairs(Kinds(kf)) do
        local keep = kf.Amount(k.option) or 0
        if keep > 0 then
            local pick = ToGet(k)
            local least = (pick and pick.stat or k.value or 0) * VALUE_SHARE
            local short = keep
            for _, c in ipairs(k.carried) do if c.value >= least then short = short - c.count end end
            if short > 0 then short = short - FromBank(k, least, short, take) end
            if short > 0 and not pick then none[#none + 1] = k.name
            elseif short > 0 then
                local id = pick.itemID
                if not want[id] then order[#order + 1] = id; want[id] = { e = pick, n = 0 } end
                want[id].n = math.max(want[id].n, short)
            end
        end
    end
    local rest = { waiting = lists.waiting > 0 }
    local function Add(list, id, n)
        for _, e in ipairs(list) do if e.itemID == id then e.quantity = e.quantity + n return end end
        local name = Info(id)
        if not name then Load(id); rest.waiting = true end
        list[#list + 1] = { itemID = id, name = name or ("item " .. id), quantity = n }
    end
    local buy, make, vendor, bank, reagents, needed = {}, {}, {}, {}, {}, {}
    for _, id in ipairs(order) do
        local e, n = want[id].e, want[id].n
        if e.reagents and (not e.buy or (not e.partial and e.cost < e.buy)) then
            local each = e.make and tonumber(e.make.out[2]) or 1
            local crafts = math.ceil(n / math.max(1, each))
            Add(make, id, crafts * each)
            for _, rg in ipairs(e.free and {} or e.reagents) do
                if not needed[rg.itemID] then
                    needed[rg.itemID] = 0
                    reagents[#reagents + 1] = rg
                end
                needed[rg.itemID] = needed[rg.itemID] + rg.count * crafts
            end
        else
            Add(buy, id, n)
        end
    end
    for _, rg in ipairs(reagents) do
        local id = rg.itemID
        local n = needed[id] - Count(id)
        local some = math.min(math.max(0, n), S.BankCount(id) or 0)
        if some > 0 then take[id] = (take[id] or 0) + some end
        if n > some then Add((rg.vendor or rg.from == "vendor") and vendor or buy, id, n - some) end
    end
    for id, n in pairs(take) do Add(bank, id, n) end
    table.sort(bank, function(a, b) return a.name < b.name end)
    rest.make, rest.vendor, rest.bank = make, vendor, bank
    return buy, none, rest
end

local RESTOCK_LIST, RESTOCK_LINK = "Consumables", "addon:MasterOptions:restock"
local function Say(text) print("|cff4da6ffMaster Options|r: " .. text) end
local function Names(list)
    local names = {}
    for _, e in ipairs(list) do names[#names + 1] = ("%dx %s"):format(e.quantity, e.name) end
    return table.concat(names, ", ")
end
local TRIES = 4 -- (a second apart, while the game loads items it hasn't seen this session)
local trying = false
local RestockNow
local function RestockToAuctionator(try)
    local list, none, rest = Restock()
    if not list then Say("Restock needs the module KeepFood (/mo > Modules).") return end
    if rest.waiting and try < TRIES then
        trying = true
        C_Timer.After(1, function() trying, dirty = false, true; RestockNow(try + 1) end)
        return
    end
    if #list + #none + #rest.make + #rest.bank == 0 then
        Say("nothing to restock: you carry as many consumables as you keep (/mo > Vendor and bank).")
        return
    end
    if #list > 0 then
        if S.AuctionatorList(RESTOCK_LIST, list) then
            Say(("%s in Auctionator's shopping list \"%s\" - its Shopping tab searches them."):format(Names(list), RESTOCK_LIST))
        else
            Say("to buy on the auction house: " .. Names(list) .. ". (With Auctionator: as a shopping list.)")
        end
    end
    if #rest.bank > 0 then Say("in your bank: " .. Names(rest.bank) .. ".") end
    if #rest.vendor > 0 then Say("from a vendor: " .. Names(rest.vendor) .. ".") end
    if #rest.make > 0 then Say("then make: " .. Names(rest.make) .. ".") end
    if #none > 0 then
        Say(Now.Source() and ("not on the auction house (at the last scan): " .. table.concat(none, ", ") .. ".")
            or ("no auction house prices yet for " .. table.concat(none, ", ") .. ": scan it first."))
    end
end
RestockNow = function(try)
    if not trying then Check("restocking consumables", pcall(RestockToAuctionator, try or 1)) end
end
-- (the link is RunningLow's, at the end of its line. Away from the window the lists may be old: your bags and level have changed)
local function RestockFresh() dirty = true; RestockNow() end
if type(SetItemRef) == "function" then
    hooksecurefunc("SetItemRef", function(link) if link == RESTOCK_LINK then RestockFresh() end end)
end
S.Command("restock", RestockFresh, "restock - what you're short of, up to how many you keep, as Auctionator's shopping list")

---------------------------------------------------------------------------
-- The window: a "Cheap Consumables" tab of the auction house, in its look (as Cheap Disenchants')
---------------------------------------------------------------------------
local host, results, offset = nil, {}, 0
local TITLE_H, TOP_H, FOOT_H, LIST_ROW = 22, 60, 22, 30
local LEFT = 62 -- (the auction house's portrait covers the first row up to here)
local COLS = { { "name", "Item" }, { "stat", "Restores", 190 }, { "price", "Price", 120 }, { "value", "Value", 160 } }
local HEADERS = {
    you = { stat = "What it does", price = "Price each", value = "You have" },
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
            e.free and "|cff4dff4dfree|r" or rg.unit and (Money(rg.unit * rg.count) .. " |cff9d9d9d(" .. rg.from .. ")|r")
            or rg.vendor and "|cff9d9d9da vendor's|r" or "|cffff6666no price|r", 1, 1, 1, 1, 1, 1)
    end
    local makes = type(e.make) == "table" and e.make.out[2] or 1
    if makes > 1 then GameTooltip:AddLine(("  for %d of them"):format(makes), 0.7, 0.7, 0.7) end
    if e.free then
        GameTooltip:AddLine("Your Legacy perk Reagent Economy: no reagents needed. If the game asks for them after you died, log out and in again (a bug of the perk).", 0.3, 1, 0.3, true)
        return
    end
    if poisonRole[e.itemID] ~= nil then
        GameTooltip:AddLine("Make it yourself: poisons can't be bought or traded. Their reagents are a poison vendor's.", 0.7, 0.7, 0.7, true)
        return
    end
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
        if e.why then GameTooltip:AddLine(e.why, 1, 1, 1, true) end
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
    you = "One of each kind for your class, spec and weapon: the buff food, elixir, flask and scroll worth the most to your spec, a stone or oil for your weapon (a rogue: the poisons to make), what's made for your class, ammo, potions, food and a bandage - the first of each in the order lit here (Best or Best value) - and how many you have. What a spec gains is from CheapUpgrades' stat weights.",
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
    h.sections.you = S.AuctionButton(h, 62, SECTION_NAME.you, function() DB().section = "you"; Changed() end, SECTION_HELP.you)
    h.sections.you:SetPoint("TOPLEFT", LEFT, -(TITLE_H + 32))
    h.best:SetPoint("LEFT", h.sections.you, "RIGHT", 12, 0)
    h.value = S.AuctionButton(h, 84, "Best value", function() DB().mode = "value"; Changed() end,
        "What you get per gold, among what's at least half as good as the best (buff food and elixirs: worth to your spec per gold; other potions: the cheapest). Cooking: the most saved against buying.")
    h.value:SetPoint("LEFT", h.best, "RIGHT", 2, 0)
    h.stack = S.AuctionButton(h, 78, "Per stack", function() DB().perStack = not DB().perStack or nil; Changed() end,
        "Prices for a whole stack (20 bread, 200 arrows - however many the item stacks to) instead of one. The order stays the same.")
    h.stack:SetPoint("LEFT", h.value, "RIGHT", 12, 0)
    h.restock = S.AuctionButton(h, 72, "Restock", RestockFresh,
        "What you're short of, up to how many you keep (/mo > Vendor and bank), as Auctionator's shopping list \"Consumables\": food, drink and potions, and the buff food, bandages, cures and class consumables you normally carry. The first of each in the order lit here (Best or Best value). What's in your bank isn't bought again. Where making it yourself is cheaper, or nobody sells it, the list has the reagents you're missing. Chat says what to take from the bank, buy from a vendor and make. Also: /mo restock.")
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
            return table.concat({ e.pick or "", e.buff or "", e.brew or "", e.recipe or "", e.learn or "" }, "\n")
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

-- how many you have: "12", "12 (+40 in the bank)"
local function Have(id)
    local n, bank = Count(id), S.BankCount(id)
    return (n > 0 and tostring(n) or "|cff9d9d9dnone|r") .. (bank > 0 and (" |cff9d9d9d(+%d in the bank)|r"):format(bank) or "")
end

-- what a row says, by section
local function Fill(r, e, section)
    if section == "you" then -- (as in its own section; first what it's for, last how many you have)
        Fill(r, e, e.from)
        local rest = r.sub:GetText() or ""
        r.sub:SetText("|cffffd100" .. e.pick .. "|r" .. (rest ~= "" and ("  -  " .. rest) or ""))
        r.value:SetText(Have(e.itemID))
        return
    end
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
        if poisonRole[e.itemID] ~= nil then notes[1] = "|cff4dff4dyou make it|r" .. (e.free and ", no reagents needed" or "")
        elseif not e.buy then notes[1] = "|cff4dff4dyou make it|r, not listed"
        elseif not e.partial and e.cost < e.buy then notes[1] = "|cff4dff4dyou make it|r, buying: " .. Money(e.buy * n)
        else notes[1] = "making it: " .. cost end
    end
    notes[#notes + 1] = e.brew
    if e.level and e.level > 0 then notes[#notes + 1] = "Requires level " .. e.level end
    notes[#notes + 1] = stackNote
    r.sub:SetText(table.concat(notes, "  -  "))
    r.price:SetText(e.free and "|cff4dff4dfree|r" or (Money(e.price * n) .. (e.unsure and "|cffff6666*|r" or "")))
    if section == "ammo" then
        r.stat:SetText(("%.1f"):format(e.stat))
        r.value:SetText(Money(e.price * 1000))
    elseif section == "potion" or section == "weapon" then
        r.stat:SetText(e.buff or "")
        r.value:SetText(Money(e.price * 5))
    elseif section == "elixir" then
        r.stat:SetText(e.buff or "")
        if e.unrated then r.value:SetText("|cff9d9d9dno stats|r")
        elseif e.score then r.value:SetText(e.score > 0 and ("%.1f"):format(e.score) or "|cff9d9d9dnothing|r")
        else r.value:SetText(Money(e.price * 5)) end
    elseif section == "aid" or section == "class" then
        r.stat:SetText(e.buff or "")
        r.value:SetText(e.free and "|cff4dff4dfree|r" or Money(e.price * 10))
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
    host.headers.name:SetText(section == "you" and ("For you: " .. Who() .. (lists.weights and "" or " (no stat weights: CheapUpgrades has them)")) or "Item")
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
    elseif not empty and section == "you" then
        empty = "The last scan has nothing to recommend."
    end
    local keep = empty ~= nil
    if section == "you" then keep = false end -- (without prices: what to scan with)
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
