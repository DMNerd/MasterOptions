-- Master Options module: runs when GearMatic is loaded; Forever Fishing, if there, says what is fishing gear.
MasterOptions_Module("GearMatic_FishingQuiet", { "GearMatic" }, function(ADDON)

-- GearMatic announces every piece you put on: a banner with a percent, a chat line, a sound, its post to your guild. Each
-- time Forever Fishing puts your pole on and your weapons back, that's a downgrade and an "upgrade" that are neither.
-- Those swaps are quiet now:
--   * a fishing pole going on, however it gets there, and the fishing gear Forever Fishing swaps in (hat, boots ...)
--   * what you wore before going back on, the off-hand the pole took off too
-- Another piece put on instead (a new weapon) is announced as always.
-- GearMatic's own way of keeping quiet is used (it does this while a profession window is open): what you wear is read
-- again (SeedFromCurrentEquipment) instead of compared (Alert.OnEquipSwap, Social.OnEquipChange).

local _, Check = MasterOptions_Shared.ErrorReporters(ADDON)
local gm = _G.GearMatic
local MAIN, OFF = 16, 17
local TOGETHER = 3 -- seconds: a slot emptied that long ago was emptied by this swap

local worn = {} -- [slot] = the item last seen in it
local emptied = {} -- [slot] = GetTime() since when it's empty
local before = {} -- [slot] = what fishing gear took the place of; false: nothing; UNKNOWN: on already when you logged in
local quiet = {} -- [slot] = the answer for what's in it now (GearMatic asks twice a swap)
local UNKNOWN = 0

local function IsPole(id)
    local f = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant
    if not (f and id) then return false end
    local _, _, _, _, _, class, sub = f(id)
    return class == 2 and sub == 20
end

local function Names(list, slot, id)
    local e = type(list) == "table" and list[slot]
    return type(e) == "table" and e.id == id
end
local function Fishing()
    local ff = _G.ForeverFishing
    if type(ff) == "table" and type(ff.db) == "table" then return ff, ff.db end
end
local function IsFishingGear(slot, id)
    if IsPole(id) then return true end
    local ff, db = Fishing()
    -- (only during its swap: boots picked as fishing gear may be your everyday ones)
    return ff ~= nil and db.gearSwapActive == true and Names(db.gearItems, slot, id)
end
local function GoingBack(slot, id)
    local ff, db = Fishing()
    return ff ~= nil and (Names(ff.pendingGearRestore, slot, id) or (db.gearSwapActive == true and Names(db.gearRestore, slot, id)))
end

-- what was in the slot until this swap; false: nothing
local function Was(slot)
    local gone = emptied[slot]
    return worn[slot] and (not gone or GetTime() - gone < TOGETHER) and worn[slot] or false
end

local function Judge(slot, id)
    if IsFishingGear(slot, id) then
        if before[slot] == nil then before[slot] = Was(slot) end
        if slot == MAIN and before[OFF] == nil then before[OFF] = Was(OFF) or nil end -- (a pole takes both hands)
        return true
    end
    local had = before[slot]
    before[slot] = nil
    return had == id or had == UNKNOWN or GoingBack(slot, id)
end

local function IsQuiet(slot)
    local id = GetInventoryItemID("player", slot)
    if not id then
        if worn[slot] and not emptied[slot] then emptied[slot] = GetTime() end
        return false -- (GearMatic says nothing about an empty slot)
    end
    if id ~= worn[slot] or emptied[slot] then
        quiet[slot] = Judge(slot, id)
        worn[slot], emptied[slot] = id, nil
    end
    return quiet[slot] == true
end

local function Wrap(part, name)
    local t = gm[part]
    if type(t) ~= "table" or type(t[name]) ~= "function" or type(t.SeedFromCurrentEquipment) ~= "function" then return end
    local own = t[name]
    t[name] = function(slot, ...)
        local ok, hush = Check("fishing gear going on or off", pcall(IsQuiet, slot))
        if ok and hush then return t.SeedFromCurrentEquipment() end
        return own(slot, ...)
    end
end
Wrap("Alert", "OnEquipSwap")
Wrap("Social", "OnEquipChange")

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
    for slot = 1, 19 do worn[slot] = GetInventoryItemID("player", slot) end
    for slot, id in pairs(worn) do
        if IsFishingGear(slot, id) then before[slot] = UNKNOWN end
    end
    if before[MAIN] and not worn[OFF] then before[OFF] = UNKNOWN end
end)
end)
