-- Master Options module: runs always (no other addon needed).
MasterOptions_Module("KeepFood", {}, function(ADDON)

-- Your best food - and, for a character that uses mana, your best drink - is kept: not sold at a vendor (GearMatic's
-- selling, with GearMatic_SellGuard; what Crafter's Journal says to vendor, CraftersJournal_VendorSell), not offered for
-- deletion (DeleteCheapestItem_Protect), and kept in Crafter's Journal's verdicts (the tick in the bags).
-- Vendor and bank > Keep your best food / Keep your best drink: how many (Off, 5 ... 60); Keep your best ammo (Off,
-- 200 ... 4000); Keep your best potions, buff food, bandages and cures, class consumables (Off, 5 ... 40).
--
-- Which food (what you carry and can eat at your level; one that restores mana only is a drink, not food):
--   * the best first - the most health it restores (its tooltip's "Restores N health"; where that can't be read, the
--     higher required level) - kept until the number you set is covered: 5 of the best and 15 of the next, for 20
--   * a worse food you carry more of than of every better one is kept too (up to the number): 5 of the best don't
--     leave 40 of a slightly worse one unprotected
-- Drinks the same, by the mana they restore - only when the character uses mana (a warrior or rogue keeps none).
-- One that restores both counts as both: the larger of the two numbers is kept.
-- Ammo the same (Keep your best ammo), by the damage per second it adds (GearMatic's Forever ammo table, else its
-- tooltip's "Adds N damage per second"; else the higher required level) - only the kind your ranged weapon fires (a bow
-- or crossbow: arrows, a gun: bullets) and the kind a better one in your bags will, not worn yet; a hunter with neither
-- keeps both kinds, anyone else none.
-- Potions the same (Keep your best potions: that many health potions, and that many mana potions when the character uses
-- mana), by what they restore at once (the middle of "455 to 585"). Other potions (Swiftness, protection ...) aren't kept.
-- Buff food (Keep your best buff food): what makes you Well Fed, by what its buff is worth to your spec (S.FoodWorth, with
-- CheapUpgrades' weights: Triage Tea for a healer; worth nothing: not kept), without CheapUpgrades by the level it needs.
-- Bandages and cures (Keep your best bandages and cures), each kind on its own (S.Aid): bandages by what they heal,
-- healthstones, and what cures poisons, diseases or bleeds by the level it works up to - only with the First Aid they need.
-- Class consumables (Keep your class's consumables): what's made for your class (Thistle Tea, rage potions, rogue poisons),
-- the highest rank of each first.
-- Selling and deleting go by item, not by stack: a food that's kept is kept whole.
--
-- MasterOptionsDB.keepFood / keepDrink: how many to keep (nil: 20, the default; 0: off); keepAmmo (nil: 1000); keepPotion (nil: 10);
-- keepBuff, keepAid, keepClass (nil: 20)

local _, Check = MasterOptions_Shared.ErrorReporters(ADDON)
local DEFAULT = 20
local DEFAULTS = { keepAmmo = 1000, keepPotion = 10 }
local FOOD_CLASS, FOOD_SUBCLASS, POTION_SUBCLASS, BANDAGE_SUBCLASS = 0, 5, 1, 7 -- (Consumable: Food & Drink, Potion, Bandage)
local PROJECTILE_CLASS, AMMO_KIND = 6, { [2] = "arrow", [3] = "bullet" } -- (Projectile: Arrow, Bullet)
local WEAPON_CLASS, FIRES = 2, { [2] = "arrow", [18] = "arrow", [3] = "bullet" } -- (Bow, Crossbow, Gun)
local RANGED_SLOT = 18
local MANA = 0 -- (Enum.PowerType.Mana)
local MANA_CLASSES = { MAGE = true, PRIEST = true, WARLOCK = true, DRUID = true, PALADIN = true, SHAMAN = true, HUNTER = true }

local function Amount(key)
    local n = MasterOptionsDB and MasterOptionsDB[key or "keepFood"]
    if n == nil then return DEFAULTS[key] or DEFAULT end
    return math.max(0, math.floor(tonumber(n) or 0))
end

-- the character uses mana (its class does, or it has a mana bar - a druid in a form still counts)
local function UsesMana()
    if UnitClass and MANA_CLASSES[select(2, UnitClass("player")) or ""] then return true end
    return UnitPowerMax and (tonumber(UnitPowerMax("player", MANA)) or 0) > 0 or false
end

local function Instant(id)
    local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not f then return nil end
    local _, _, _, _, _, classID, subclassID = f(id)
    return classID, subclassID
end

local function MinLevel(id)
    local f = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    local lvl = f and select(5, f(id))
    return tonumber(lvl) or 0
end

local function Number(s) return s and MasterOptions_Shared.Number(s) end

-- the health and mana it restores (nil, nil: its tooltip couldn't be read)
local restoresCache = {}
local function Restores(id)
    local c = restoresCache[id]
    if c then return c[1], c[2] end
    local ti = _G.C_TooltipInfo
    local tt = ti and ti.GetItemByID
    if not tt then return nil end
    local ok, data = pcall(tt, id)
    if not ok or type(data) ~= "table" or type(data.lines) ~= "table" or #data.lines == 0 then return nil end
    local hp, mana = 0, 0
    for _, line in ipairs(data.lines) do
        local text = type(line) == "table" and line.leftText
        if type(text) == "string" then
            local h = Number(text:match("[Rr]estores ([%d,%.]+) health"))
            local m = Number(text:match("[Rr]estores.-([%d,%.]+) mana"))
            if h and h > hp then hp = h end
            if m and m > mana then mana = m end
        end
    end
    restoresCache[id] = { hp, mana }
    return hp, mana
end

-- an upgrade for you, by whoever judges upgrades (Pawn with Pawn Forever, else GearMatic)
local function IsUpgrade(link)
    local pawn = _G.MasterOptions_Pawn
    if type(pawn) == "table" and type(pawn.Judge) == "function" and pawn.Judge() == "Pawn" then return pawn.UpgradePercent(link) and true or false end
    local v = MasterOptions_Shared.GearVerdictNow(link)
    return v and v.upgrade or false
end

-- the ammo kinds this character keeps: { arrow = true } for the kind the worn ranged weapon fires, and the kind of an
-- upgrade in your bags you don't wear yet (a gun beside your bow: bullets too); without either, both for a hunter
-- (second: true - a guess, not both needed), none for anyone else. bags: BagSlots() read already, else read here
local function AmmoKinds(bags)
    local id = GetInventoryItemID and GetInventoryItemID("player", RANGED_SLOT)
    local classID, subclassID = nil, nil
    if id then classID, subclassID = Instant(id) end
    local fires = classID == WEAPON_CLASS and FIRES[subclassID]
    local kinds = fires and { [fires] = true } or {}
    for item, slots in pairs(bags or MasterOptions_Shared.BagSlots()) do
        local class, subclass = Instant(item)
        local kind = class == WEAPON_CLASS and FIRES[subclass]
        if kind and not kinds[kind] then -- (only a weapon of the other kind is judged)
            for _, s in ipairs(slots) do
                local link = s[3].hyperlink
                if link and IsUpgrade(link) then kinds[kind] = true end
            end
        end
    end
    if next(kinds) then return kinds end
    if UnitClass and select(2, UnitClass("player")) == "HUNTER" then return { arrow = true, bullet = true }, true end
    return kinds
end

-- the damage per second it adds: GearMatic's Forever ammo table, else its tooltip (0: neither says)
local function AmmoDps(id)
    local gm = _G.GearMatic
    local row = type(gm) == "table" and type(gm.AmmoForever) == "table" and type(gm.AmmoForever.ammo) == "table"
        and gm.AmmoForever.ammo[id]
    if type(row) == "table" and tonumber(row.dps) then return tonumber(row.dps) end
    local ti = _G.C_TooltipInfo
    local ok, data = false, nil
    if ti and ti.GetItemByID then ok, data = pcall(ti.GetItemByID, id) end
    if ok and type(data) == "table" and type(data.lines) == "table" then
        for _, line in ipairs(data.lines) do
            local text = type(line) == "table" and line.leftText
            local n = type(text) == "string" and text:match("[Aa]dds ([%d%.,]+) damage per second")
            if n then return tonumber((n:gsub(",", "."))) or 0 end
        end
    end
    return 0
end

-- what you carry: { [itemID] = count }
local function Carried(bags)
    local out = {}
    for id, slots in pairs(bags) do
        out[id] = 0
        for _, s in ipairs(slots) do out[id] = out[id] + (s[3].stackCount or 1) end
    end
    return out
end

-- what a consumable is beside food, drink and health or mana: into more[kind] = { { id, count, value, level } ... }
local function More(more, id, count, subclassID, weights)
    local S = MasterOptions_Shared
    local l = MinLevel(id)
    if l > (UnitLevel and UnitLevel("player") or 0) then return end
    local function Add(group, value, option, kind)
        more[group] = more[group] or { option = option, kind = kind }
        table.insert(more[group], { id = id, count = count, value = value, level = l })
    end
    if subclassID == FOOD_SUBCLASS and type(S.FoodBuff(id)) == "string" then
        local worth = weights and S.FoodWorth(id, weights) or nil
        if worth ~= 0 then Add("buff", worth or l, "keepBuff", "buff food") end
    end
    -- (a bandage whose tooltip can't be read yet: kept, the weakest, rather than sold)
    local aid = S.Aid(id) or { kinds = subclassID == BANDAGE_SUBCLASS and { bandages = 1 } or {} }
    if not S.AidUsable(aid) then return end
    for kind, value in pairs(aid.kinds) do Add(kind, value, "keepAid", kind) end
    if aid.class then
        local name = S.GetItemInfo and S.GetItemInfo(id) or tostring(id)
        Add("class:" .. S.RankGroup(name), l, "keepClass", (UnitClass("player")) .. " consumables")
    end
end

-- every food, drink, ammo and health or mana potion you carry and can use, best first: { id, count, value, level };
-- then the rest by kind: { [kind] = { option, kind = what it's called, entries ... } }
local function Lists()
    local level = UnitLevel and UnitLevel("player") or 0
    local foods, drinks, ammo = {}, {}, { arrow = {}, bullet = {} } -- (ammo: each kind on its own)
    local potions, more = { health = {}, mana = {} }, {}
    local weights = MasterOptions_Shared.SpecWeights()
    local bags = MasterOptions_Shared.BagSlots() -- (read once for both)
    local kinds = Amount("keepAmmo") > 0 and AmmoKinds(bags) or {}
    for id, count in pairs(Carried(bags)) do
        local classID, subclassID = Instant(id)
        local lvl = (classID == FOOD_CLASS and subclassID == FOOD_SUBCLASS) and MinLevel(id)
        local kind = classID == PROJECTILE_CLASS and AMMO_KIND[subclassID]
        if classID == FOOD_CLASS then More(more, id, count, subclassID, weights) end
        if kind and kinds[kind] then
            local l = MinLevel(id)
            if l <= level then table.insert(ammo[kind], { id = id, count = count, value = AmmoDps(id), level = l }) end
        elseif classID == FOOD_CLASS and subclassID == POTION_SUBCLASS then
            local l = MinLevel(id)
            -- (its tooltip not readable yet: counted as a health potion, the weakest, rather than sold)
            local p = MasterOptions_Shared.Potion(id) or { hp = 1, mp = 0 }
            if l <= level and p.hp > 0 then table.insert(potions.health, { id = id, count = count, value = p.hp, level = l }) end
            if l <= level and p.mp > 0 then table.insert(potions.mana, { id = id, count = count, value = p.mp, level = l }) end
        elseif lvl and lvl <= level then
            local hp, mana = Restores(id)
            if hp ~= 0 then -- (0: mana only, a drink; nil: unread - counted as food, ranked by level)
                foods[#foods + 1] = { id = id, count = count, value = hp or 0, level = lvl }
            end
            if mana and mana > 0 then drinks[#drinks + 1] = { id = id, count = count, value = mana, level = lvl } end
        end
    end
    local function Better(a, b)
        if a.value ~= b.value then return a.value > b.value end
        if a.level ~= b.level then return a.level > b.level end
        if a.count ~= b.count then return a.count > b.count end
        return a.id < b.id
    end
    table.sort(foods, Better)
    table.sort(drinks, Better)
    table.sort(ammo.arrow, Better)
    table.sort(ammo.bullet, Better)
    table.sort(potions.health, Better)
    table.sort(potions.mana, Better)
    for _, list in pairs(more) do table.sort(list, Better) end
    return foods, drinks, ammo, potions, more
end

-- how many of each to keep: the best first until n are covered, and one you carry more of than of every better one
local function Pick(list, n, into, kind, kinds)
    if n <= 0 then return end
    local left, most = n, 0 -- (most: the largest count among the better ones)
    for _, f in ipairs(list) do
        local k = 0
        if left > 0 then k = math.min(f.count, left); left = left - k end
        if f.count > most then k = math.max(k, math.min(f.count, n)) end -- (more of it than of any better one)
        most = math.max(most, f.count)
        if k > (into[f.id] or 0) then into[f.id], kinds[f.id] = k, kind end
    end
end

-- the option of what an item is kept as
local KEY = { food = "keepFood", drink = "keepDrink", ammo = "keepAmmo", ["health potions"] = "keepPotion",
    ["mana potions"] = "keepPotion" }

-- { [itemID] = n } and what each is kept as ("food" | "drink" | "ammo" | "health potions" | "bandages" | "buff food" ...)
local need, kindOf, at = {}, {}, nil
local function Refresh()
    need, kindOf, at = {}, {}, GetTime and GetTime() or 0
    local foods, drinks, ammo, potions, more = Lists()
    Pick(foods, Amount("keepFood"), need, "food", kindOf)
    if UsesMana() then Pick(drinks, Amount("keepDrink"), need, "drink", kindOf) end
    Pick(ammo.arrow, Amount("keepAmmo"), need, "ammo", kindOf)
    Pick(ammo.bullet, Amount("keepAmmo"), need, "ammo", kindOf)
    Pick(potions.health, Amount("keepPotion"), need, "health potions", kindOf)
    if UsesMana() then Pick(potions.mana, Amount("keepPotion"), need, "mana potions", kindOf) end
    local groups = {}
    for group in pairs(more) do groups[#groups + 1] = group end
    table.sort(groups) -- (an item in two: always called the same)
    for _, group in ipairs(groups) do
        local list = more[group]
        KEY[list.kind] = list.option
        Pick(list, Amount(list.option), need, list.kind, kindOf)
    end
end

local function Fresh()
    if at == nil then Check("finding your best food and drink", pcall(Refresh)) end
end

local function Need(itemID) Fresh(); return need[tonumber(itemID) or 0] or 0 end
local function Kind(itemID) if Need(itemID) > 0 then return kindOf[tonumber(itemID) or 0] end end

local f = CreateFrame("Frame")
f:RegisterEvent("BAG_UPDATE_DELAYED")
f:RegisterEvent("PLAYER_LEVEL_UP")
f:RegisterEvent("MERCHANT_SHOW")
f:RegisterEvent("PLAYER_EQUIPMENT_CHANGED") -- (a bow for a gun: the other ammo kind)
-- (First Aid, a talent: what you can use, what a buff is worth to your spec)
for _, e in ipairs({ "SKILL_LINES_CHANGED", "CHARACTER_POINTS_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED" }) do pcall(f.RegisterEvent, f, e) end
f:SetScript("OnEvent", function() at = nil end) -- (worked out again when next asked)

MasterOptions_KeepFood = {
    IsNeeded = function(itemID) return Need(itemID) > 0 end,
    Need = Need,
    Kind = Kind,
    Why = function(itemID)
        local kind = Kind(itemID)
        if kind then return ("your best %s (keep %d)"):format(kind, Amount(KEY[kind])) end
    end,
    Amount = Amount,
    UsesMana = UsesMana,
    AmmoKinds = AmmoKinds, -- { arrow = true } ... the kinds this character keeps (ExtendedVendor_AmmoRestock too)
    AmmoDps = AmmoDps,     -- the damage per second an ammo adds
    MinLevel = MinLevel,
    Lists = Lists,         -- what you carry: foods, drinks, ammo, potions ({ id, count, value }; Cheap Consumables' Restock)
    Restores = Restores,   -- the health and mana a food or drink restores (CraftersJournal_CheapConsumables too)
    Refresh = function() at = nil end,
}
end)
