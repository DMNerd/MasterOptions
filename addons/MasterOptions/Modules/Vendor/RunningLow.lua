-- Master Options module: runs always; what it counts is KeepFood's (without it: nothing).
MasterOptions_Module("RunningLow", {}, function(ADDON)

-- A chat line when you come into a city or open the auction house and something you normally carry is nearly used up:
-- "running low - Thistle Tea: 3 left (you keep 20, 40 in your bank)". Vendor and bank > Tell me when I'm running low.
--
--   * What: KeepFood's kinds (food, drink, buff food, potions, ammo, bandages, cures, your class's consumables) with their
--     keep numbers; Off there: not here either. Not what's conjured: healthstones, a mage's food and drink.
--   * Normally carried: you had at least half your keep number of it once. How good it was is remembered: old bread doesn't
--     count as the food you use now (at least half as good does, as in Cheap Consumables' Restock).
--   * Low: less than a quarter of your keep number in your bags.
--   * Said once: the same things not again for half an hour (also after a /reload), and after three times without
--     restocking it's taken as something you don't use any more - until you carry half your number again.
--   * [Restock list] at its end (with Cheap Consumables): what's missing as Auctionator's shopping list, as /mo restock. It goes
--     by what's remembered here, also with the line switched off.
--
-- MasterOptionsDB.runningLow: false = off. MasterOptionsDB.usuallyCarried[character] = { habits = { [kind] = { name, option,
-- value, ids, told } }, said = what was said last, at = time() }

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON)
local PLENTY, LOW, AS_GOOD = 1 / 2, 1 / 4, 1 / 2
local QUIET = 30 * 60 -- seconds
local TIMES = 3
local LINK = "addon:MasterOptions:restock" -- (CraftersJournal_CheapConsumables')
local CITIES = { [1453] = true, [1454] = true, [1455] = true, [1456] = true, [1457] = true, [1458] = true }

local function On() return not (MasterOptionsDB and MasterOptionsDB.runningLow == false) end
local function KF() local kf = _G.MasterOptions_KeepFood; return type(kf) == "table" and type(kf.Lists) == "function" and kf or nil end
local function Mine()
    MasterOptionsDB = MasterOptionsDB or {}
    local all = type(MasterOptionsDB.usuallyCarried) == "table" and MasterOptionsDB.usuallyCarried or {}
    MasterOptionsDB.usuallyCarried = all
    local key = S.CharacterKey()
    all[key] = type(all[key]) == "table" and all[key] or {}
    all[key].habits = type(all[key].habits) == "table" and all[key].habits or {}
    return all[key]
end

-- what you carry by kind: { [kind] = { name, option, list = KeepFood's entries, the best first } }
local function Carried(kf)
    local foods, drinks, ammo, potions, more = kf.Lists()
    local mana, mage = kf.UsesMana(), UnitClass and select(2, UnitClass("player")) == "MAGE"
    local out = {}
    local function Add(kind, name, option, list) out[kind] = { name = name, option = option, list = list } end
    if not mage then
        Add("food", "food", "keepFood", foods)
        if mana then Add("drink", "drinks", "keepDrink", drinks) end
    end
    Add("health", "health potions", "keepPotion", potions.health)
    if mana then Add("mana", "mana potions", "keepPotion", potions.mana) end
    local kinds, guess = kf.AmmoKinds()
    for kind in pairs(guess and {} or kinds) do Add(kind, kind .. "s", "keepAmmo", ammo[kind]) end -- (what your weapon fires)
    for kind, list in pairs(more or {}) do
        if kind ~= "healthstones" then Add(kind, kind:match("^class:(.+)") or list.kind, list.option, list) end
    end
    return out
end

-- how many are at least half as good as that
local function Count(list, value)
    local n = 0
    for _, e in ipairs(list) do if e.value >= value * AS_GOOD then n = n + e.count end end
    return n
end

-- what you carry plenty of now: remembered as what you normally carry
local function Learn(kf, mine, carried)
    for kind, c in pairs(carried) do
        local enough = kf.Amount(c.option) * PLENTY
        local h = mine.habits[kind]
        for _, e in ipairs(enough > 0 and c.list or {}) do -- (the best first: the best you have plenty of)
            if h and e.value < h.value then break end
            if Count(c.list, e.value) >= enough then
                h = { value = e.value }
                mine.habits[kind] = h
                break
            end
        end
        if h and enough > 0 and Count(c.list, h.value) >= enough then
            h.name, h.option, h.told, h.ids = c.name, c.option, nil, {}
            for _, e in ipairs(c.list) do if e.value >= h.value * AS_GOOD then h.ids[#h.ids + 1] = e.id end end
        end
    end
end

-- what's nearly used up: { { kind, text } }, by name
local ALWAYS = { keepBuff = true, keepAid = true, keepClass = true } -- (nothing of it carried: KeepFood has no list then)
local function Low(kf, mine, carried)
    local out = {}
    for kind, h in pairs(mine.habits) do
        local c = carried[kind]
        local keep = h.option and kf.Amount(h.option) or 0
        local have = c and Count(c.list, h.value) or (ALWAYS[h.option] and 0) or keep
        if keep > 0 and have < keep * LOW and (h.told or 0) < TIMES then
            local bank = 0
            for _, id in ipairs(h.ids or {}) do bank = bank + (S.BankCount(id) or 0) end
            out[#out + 1] = { kind = kind, text = ("%s: %s left (you keep %d%s)"):format(h.name, have > 0 and have or "none", keep,
                bank > 0 and (", %d in your bank"):format(bank) or "") }
        end
    end
    table.sort(out, function(a, b) return a.text < b.text end)
    return out
end

local function Look(say)
    local kf = KF()
    if not kf then return end
    local mine, carried = Mine(), Carried(kf)
    Learn(kf, mine, carried)
    if not (say and On()) then return end
    local low = Low(kf, mine, carried)
    local kinds, texts = {}, {}
    local before = (time() - (tonumber(mine.at) or 0) < QUIET) and type(mine.said) == "table" and mine.said or {}
    local new = false
    for _, l in ipairs(low) do
        kinds[l.kind], texts[#texts + 1] = true, l.text
        if not before[l.kind] then new = true end
    end
    if not new then return end
    for kind in pairs(kinds) do mine.habits[kind].told = (mine.habits[kind].told or 0) + 1 end
    mine.said, mine.at = kinds, time()
    print("|cff4da6ffMaster Options|r: running low - " .. table.concat(texts, "; ") .. "."
        .. (_G.MasterOptions_CheapConsumables and (" |cff71d5ff|H" .. LINK .. "|h[Restock list]|h|r") or ""))
end
local function SafeLook(say) Check("looking what you're running low on", pcall(Look, say)) end

local inCity = false
local function Arrive()
    if UnitOnTaxi and UnitOnTaxi("player") then return end -- (flying over it: looked at again when you land)
    local city = CITIES[C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or 0] == true
    local came = city and not inCity
    inCity = city
    if came then SafeLook(true) end
end
local ArriveSoon = S.Debounce(Arrive, 2)
local LearnSoon = S.Debounce(function() SafeLook(false) end, 1)

local f = CreateFrame("Frame")
local ready = false -- (logging in: your bags' items and your skills are in a few seconds later)
f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        C_Timer.After(10, function() ready = true; LearnSoon(); ArriveSoon() end)
    elseif not ready then return
    elseif event == "AUCTION_HOUSE_SHOW" then SafeLook(true)
    elseif event == "ZONE_CHANGED_NEW_AREA" or event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_CONTROL_GAINED" then ArriveSoon()
    else LearnSoon() end -- (you may have stocked up)
end)
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_CONTROL_GAINED", "AUCTION_HOUSE_SHOW",
    "AUCTION_HOUSE_CLOSED", "MERCHANT_CLOSED", "MAIL_CLOSED", "BANKFRAME_CLOSED", "TRADE_SKILL_CLOSE", "PLAYER_UPDATE_RESTING" }) do
    pcall(f.RegisterEvent, f, e)
end

MasterOptions_RunningLow = { Habits = function() return Mine().habits end } -- what you normally carry (Cheap Consumables' Restock)
end)
