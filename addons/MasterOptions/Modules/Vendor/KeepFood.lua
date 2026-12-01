-- Master Options module: runs always (no other addon needed).
MasterOptions_Module("KeepFood", {}, function(ADDON)

-- Your best food is kept: not sold at a vendor (GearMatic's selling, with GearMatic_SellGuard; what Crafter's Journal
-- says to vendor, CraftersJournal_VendorSell), not offered for deletion (DeleteCheapestItem_Protect), and kept in
-- Crafter's Journal's verdicts (the tick in the bags). Vendor and bank > Keep your best food: how many (Off, 5 ... 60).
--
-- Which food (what you carry and can eat at your level - drinks that restore no health aren't food):
--   * the best first - the most health it restores (its tooltip's "Restores N health"; where that can't be read, the
--     higher required level) - kept until the number you set is covered: 5 of the best and 15 of the next, for 20
--   * a worse food you carry more of than of every better one is kept too (up to the number): 5 of the best don't
--     leave 40 of a slightly worse one unprotected
-- Selling and deleting go by item, not by stack: a food that's kept is kept whole.
--
-- MasterOptionsDB.keepFood: how many to keep (nil: 20, the default; 0: off)

local _, Check = MasterOptions_Shared.ErrorReporters(ADDON)
local DEFAULT = 20
local FOOD_CLASS, FOOD_SUBCLASS = 0, 5 -- (Consumable, Food & Drink)
local numSlots = C_Container.GetContainerNumSlots
local slotInfo = C_Container.GetContainerItemInfo
local LAST_BAG = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4

local function Amount()
    local n = MasterOptionsDB and MasterOptionsDB.keepFood
    if n == nil then return DEFAULT end
    return math.max(0, math.floor(tonumber(n) or 0))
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

-- the health it restores (nil: its tooltip couldn't be read; 0: it restores none - a drink)
local healthCache = {}
local function Health(id)
    if healthCache[id] ~= nil then return healthCache[id] or nil end
    local ti = _G.C_TooltipInfo
    local tt = ti and ti.GetItemByID
    if not tt then return nil end
    local ok, data = pcall(tt, id)
    if not ok or type(data) ~= "table" or type(data.lines) ~= "table" or #data.lines == 0 then return nil end
    local best = 0
    for _, line in ipairs(data.lines) do
        local text = type(line) == "table" and line.leftText
        if type(text) == "string" then
            local n = text:match("[Rr]estores ([%d,%.]+) health")
            n = n and tonumber((n:gsub("[,%.]", "")))
            if n and n > best then best = n end
        end
    end
    healthCache[id] = best
    return best
end

-- what you carry: { [itemID] = count }
local function Carried()
    local out = {}
    for bag = 0, LAST_BAG do
        for slot = 1, (numSlots(bag) or 0) do
            local info = slotInfo(bag, slot)
            local id = info and info.itemID
            if id then out[id] = (out[id] or 0) + (info.stackCount or 1) end
        end
    end
    return out
end

-- every food you carry and can eat, best first: { id, count, health, level }
local function Foods()
    local level = UnitLevel and UnitLevel("player") or 0
    local list = {}
    for id, count in pairs(Carried()) do
        local classID, subclassID = Instant(id)
        if classID == FOOD_CLASS and subclassID == FOOD_SUBCLASS then
            local lvl = MinLevel(id)
            local hp = Health(id)
            if lvl <= level and hp ~= 0 then -- (0: a drink; nil: unread - counted as food, ranked by level)
                list[#list + 1] = { id = id, count = count, health = hp or 0, level = lvl }
            end
        end
    end
    table.sort(list, function(a, b)
        if a.health ~= b.health then return a.health > b.health end
        if a.level ~= b.level then return a.level > b.level end
        if a.count ~= b.count then return a.count > b.count end
        return a.id < b.id
    end)
    return list
end

-- how many of each food to keep: { [itemID] = n }
local need, at = {}, nil
local function Refresh()
    need, at = {}, GetTime and GetTime() or 0
    local n = Amount()
    if n <= 0 then return end
    local left, most = n, 0 -- (most: the largest count among the better foods)
    for _, f in ipairs(Foods()) do
        local k = 0
        if left > 0 then k = math.min(f.count, left); left = left - k end
        if f.count > most then k = math.max(k, math.min(f.count, n)) end -- (more of it than of any better food)
        most = math.max(most, f.count)
        if k > 0 then need[f.id] = k end
    end
end

local function Fresh()
    if at == nil then Check("finding your best food", pcall(Refresh)) end
end

local function Need(itemID) Fresh(); return need[tonumber(itemID) or 0] or 0 end

local f = CreateFrame("Frame")
f:RegisterEvent("BAG_UPDATE_DELAYED")
f:RegisterEvent("PLAYER_LEVEL_UP")
f:RegisterEvent("MERCHANT_SHOW")
f:SetScript("OnEvent", function() at = nil end) -- (worked out again when next asked)

MasterOptions_KeepFood = {
    IsNeeded = function(itemID) return Need(itemID) > 0 end,
    Need = Need,
    Why = function(itemID) if Need(itemID) > 0 then return ("your best food (keep %d)"):format(Amount()) end end,
    Amount = Amount,
    Refresh = function() at = nil end,
}
end)
