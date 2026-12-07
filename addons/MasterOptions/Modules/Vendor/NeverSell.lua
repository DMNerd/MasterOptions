-- Master Options module: runs always (it syncs whichever of the lists below are installed).
MasterOptions_Module("NeverSell", {}, function(ADDON)

-- One "never sell" list for every addon that keeps one, kept in sync both ways:
--   GearMatic           GearMaticDB.sellIgnore[itemID] = true        never auto-sold (account)
--   Crafter's Journal   CraftersJournalDB.neverSell[itemID] = true    never offered for selling in its Inventory and
--                                                                    vendor list (account; false there = a tool you
--                                                                    do sell: not an entry, left alone)
--   DeleteCheapestItem  DCI_CharDB.IgnoredItems = { itemID, ... }    never offered for deletion (per character)
--   Extended Vendor     its character's blacklist[itemID] = true      never sold by its sell buttons (per character:
--     Forever           ExtendedVendorForeverDB.characters[key])
-- Master Options' own copy: MasterOptionsDB.neverSell[itemID] = true (account).
--
-- How: each list's state at the last sync is remembered (MasterOptionsDB.neverSellSeen[source]). What a list has
-- now and didn't then was added there - it goes on every list; what it had then and hasn't now was taken off
-- there - it comes off every list. The first sync is the union of all of them. DeleteCheapestItem's list is per
-- character, so its "then" is per character too: another character catches up when it logs in.
-- An addon's settings reset (Extended Vendor's Reset, its saved file deleted) empties its list too - not your removals:
-- each list's addon has a mark of ours beside it (moNeverSell), gone with the reset; then the list is joined as a new
-- one, and gets everything back.
--
-- Entries our own modules put there automatically aren't yours and aren't synced: DeleteCheapestItem_Protect's
-- (DCI_CharDB.moProtected), and in GearMatic those of the retired Mastercraft_Keep (GearMaticDB.moKeep, until
-- /mo > Problems removes them). An item you put on
-- the list yourself is yours: those modules let go of it (they never take off what isn't theirs).
--
-- /mo never <item link or ID>       add          /mo never remove <item link or ID>   remove
-- /mo never                          list

local Report = MasterOptions_Shared.ErrorReporters(ADDON) -- (caught errors to /mo > Problems)

local Loaded = MasterOptions_Shared.AddOnLoaded

local function DB()
    MasterOptionsDB = MasterOptionsDB or {}
    MasterOptionsDB.neverSell = type(MasterOptionsDB.neverSell) == "table" and MasterOptionsDB.neverSell or {}
    MasterOptionsDB.neverSellSeen = type(MasterOptionsDB.neverSellSeen) == "table" and MasterOptionsDB.neverSellSeen or {}
    return MasterOptionsDB.neverSell, MasterOptionsDB.neverSellSeen
end

local function CharKey()
    local first, last = UnitName("player")
    return (first or "?") .. ((last and last ~= "") and (" " .. last) or "")
end

---------------------------------------------------------------------------
-- The lists: read() -> { [itemID] = true } of your entries; add(id), remove(id)
---------------------------------------------------------------------------
local SOURCES = {}

SOURCES[#SOURCES + 1] = {
    key = "gearmatic", name = "GearMatic",
    get = function()
        local g = _G.GearMaticDB
        if not (Loaded("GearMatic") and type(g) == "table") then return nil end
        g.sellIgnore = type(g.sellIgnore) == "table" and g.sellIgnore or {}
        return g
    end,
    read = function(g)
        local auto = type(g.moKeep) == "table" and g.moKeep or {}
        local out = {}
        for key, on in pairs(g.sellIgnore) do
            local id = tonumber(key)
            if id and on and not auto[id] then out[id] = true end
        end
        return out
    end,
    add = function(g, id)
        g.sellIgnore[id] = true
        if type(g.moKeep) == "table" then g.moKeep[id] = nil end -- (yours now, not a leftover of Mastercraft_Keep)
    end,
    remove = function(g, id) g.sellIgnore[id] = nil end,
    after = function()
        local gm = _G.GearMatic
        if type(gm) == "table" and type(gm.RefreshSellIgnoreSurfaces) == "function" then pcall(gm.RefreshSellIgnoreSurfaces) end
    end,
}

SOURCES[#SOURCES + 1] = {
    key = "craftersjournal", name = "Crafter's Journal",
    get = function()
        local db = _G.CraftersJournalDB
        if not (Loaded("CraftersJournal") and type(db) == "table") then return nil end
        db.neverSell = type(db.neverSell) == "table" and db.neverSell or {}
        return db
    end,
    read = function(db)
        local out = {}
        for key, on in pairs(db.neverSell) do
            local id = tonumber(key)
            if id and on == true then out[id] = true end
        end
        return out
    end,
    add = function(db, id) db.neverSell[id] = true end,
    remove = function(db, id) if db.neverSell[id] == true then db.neverSell[id] = nil end end,
    after = function()
        local cj = _G.CraftersJournal
        if type(cj) == "table" and type(cj.RenderInventory) == "function" then pcall(cj.RenderInventory, cj) end
    end,
}

SOURCES[#SOURCES + 1] = {
    key = "dci", name = "DeleteCheapestItem", perChar = true,
    -- (its list's format: DeleteCheapestItem 1.9 replaced each character's list once with a copy of the old
    -- one, setting schemaVersion. A list whose version changed since the last sync is read as new - joined,
    -- never taken as your removals.)
    version = function(c) return c.schemaVersion end,
    get = function()
        local c = _G.DCI_CharDB
        if not (Loaded("DeleteCheapestItem") and type(c) == "table") then return nil end
        c.IgnoredItems = type(c.IgnoredItems) == "table" and c.IgnoredItems or {}
        return c
    end,
    read = function(c)
        local auto = type(c.moProtected) == "table" and c.moProtected or {}
        local out = {}
        for _, v in ipairs(c.IgnoredItems) do
            local id = tonumber(v)
            if id and not auto[id] then out[id] = true end
        end
        return out
    end,
    add = function(c, id)
        local there = false
        for _, v in ipairs(c.IgnoredItems) do if tonumber(v) == id then there = true break end end
        if not there then table.insert(c.IgnoredItems, id) end
        if type(c.moProtected) == "table" then c.moProtected[id] = nil end -- (yours now: the Protect module lets go)
    end,
    remove = function(c, id)
        for i = #c.IgnoredItems, 1, -1 do
            if tonumber(c.IgnoredItems[i]) == id then table.remove(c.IgnoredItems, i) end
        end
    end,
}

SOURCES[#SOURCES + 1] = {
    key = "evf", name = "Extended Vendor", perChar = true,
    -- (its blacklist for this character: EVF.charBlacklist, set up when it loads; keyed by number, or by string as
    -- its Bags tab may also write)
    get = function()
        local evf = _G.EVF
        if not (Loaded("ExtendedVendorForever") and type(evf) == "table" and type(evf.charBlacklist) == "table") then return nil end
        return evf.charBlacklist
    end,
    home = function() return _G.EVF.charDB end, -- (the list itself holds item IDs only: the mark goes beside it)
    read = function(b)
        local out = {}
        for key, on in pairs(b) do
            local id = tonumber(key)
            if id and on then out[id] = true end
        end
        return out
    end,
    add = function(b, id) b[id] = true end,
    remove = function(b, id) b[id] = nil; b[tostring(id)] = nil end,
    after = function()
        local evf = _G.EVF
        if type(evf) == "table" and type(evf.InvalidateSellPreviews) == "function" then pcall(evf.InvalidateSellPreviews, evf) end
    end,
}

local function SeenKey(src) return src.perChar and (src.key .. ":" .. CharKey()) or src.key end

---------------------------------------------------------------------------
-- Sync
---------------------------------------------------------------------------
local function Copy(t) local o = {} for k in pairs(t) do o[k] = true end return o end

-- An item put on (or taken off) in one addon's list, gone to the others too: said in chat, so you know it's the same
-- everywhere. (Not for a list seen for the first time - a new character's - nor for /mo never, which says it itself.)
local function And(names)
    if #names == 1 then return names[1] end
    return table.concat(names, ", ", 1, #names - 1) .. " and " .. names[#names]
end
local function Tell(changes)
    local ids = {}
    for id in pairs(changes) do ids[#ids + 1] = id end
    if #ids == 0 then return end
    table.sort(ids)
    local head = "|cffffd200Master Options:|r "
    if #ids > 3 then
        print(head .. ("%d items changed on the never-sell list - %s have the same list now."):format(#ids,
            And(changes[ids[1]].to)))
        return
    end
    for _, id in ipairs(ids) do
        local c = changes[id]
        local info = MasterOptions_Shared.GetItemInfo
        local link = info and select(2, info(id)) -- (an item not seen this session yet: its ID)
        print(head .. ("%s %s the never-sell list in %s - also %s %s."):format(link or ("item " .. id),
            c.on and "put on" or "taken off", c.from, c.on and "in" or "from", And(c.to)))
    end
end

local function Sync()
    local master, seen = DB()
    local live = {}
    -- 1. what changed in each list since the last sync -> into the master list
    local added, removed = {}, {}
    local changedIn = {} -- [id] = the addon whose list it changed in (lists seen before only: a real change of yours)
    for _, src in ipairs(SOURCES) do
        local h = src.get()
        if h then
            local now = src.read(h)
            local was = seen[SeenKey(src)]
            if src.version then
                MasterOptionsDB.neverSellVersion = type(MasterOptionsDB.neverSellVersion) == "table" and MasterOptionsDB.neverSellVersion or {}
                local v = tostring(src.version(h))
                if was and MasterOptionsDB.neverSellVersion[SeenKey(src)] ~= v then was = nil end
                MasterOptionsDB.neverSellVersion[SeenKey(src)] = v
            end
            -- (marked before, the mark gone: the addon was reset)
            local home = h
            if src.home then home = src.home() end
            if type(home) == "table" then
                MasterOptionsDB.neverSellMarked = type(MasterOptionsDB.neverSellMarked) == "table" and MasterOptionsDB.neverSellMarked or {}
                if MasterOptionsDB.neverSellMarked[SeenKey(src)] and not home.moNeverSell then was = nil end
                MasterOptionsDB.neverSellMarked[SeenKey(src)], home.moNeverSell = true, true
            end
            live[#live + 1] = { src = src, h = h, now = now }
            for id in pairs(now) do
                if not (was and was[id]) then
                    added[id] = true
                    if was and not master[id] then changedIn[id] = src.name end
                end
            end
            if was then
                for id in pairs(was) do
                    if not now[id] then
                        removed[id] = true
                        if master[id] then changedIn[id] = src.name end
                    end
                end
            end
        end
    end
    for id in pairs(removed) do if not added[id] then master[id] = nil end end -- (added somewhere and removed elsewhere at once: kept)
    for id in pairs(added) do master[id] = true end
    -- 2. the master list -> every list
    local changes = {} -- [id] = { on, from, to = { the addons it went to } }
    local function Went(id, name)
        local from = changedIn[id]
        if not from or from == name then return end
        changes[id] = changes[id] or { on = master[id] == true, from = from, to = {} }
        table.insert(changes[id].to, name)
    end
    for _, l in ipairs(live) do
        local changed = false
        for id in pairs(master) do
            if not l.now[id] then l.src.add(l.h, id); changed = true; Went(id, l.src.name) end
        end
        for id in pairs(l.now) do
            if not master[id] then l.src.remove(l.h, id); changed = true; Went(id, l.src.name) end
        end
        seen[SeenKey(l.src)] = Copy(master)
        if changed and l.src.after then pcall(l.src.after) end
    end
    Tell(changes)
end

local API = {}
local function Signature()
    local master = DB()
    local ids = {}
    for id in pairs(master) do ids[#ids + 1] = id end
    table.sort(ids)
    return table.concat(ids, ",")
end
local function SafeSync()
    local before = Signature()
    local ok, err = pcall(Sync)
    if not ok then Report("syncing the never-sell lists", err) end
    -- (the list changed - in another addon, or here: Master Options' window shows it again)
    if Signature() ~= before then
        if API.OnChange then pcall(API.OnChange) end
        MasterOptions_Shared.RefreshBagButtons() -- (Baganator's lock icons follow)
    end
end

---------------------------------------------------------------------------
-- The list from Master Options (window, slash command)
---------------------------------------------------------------------------
function API.Sync() SafeSync() end
function API.List()
    local master = DB()
    local out = {}
    for id in pairs(master) do out[#out + 1] = id end
    table.sort(out)
    return out
end
function API.Has(id) local master = DB(); return master[tonumber(id) or -1] == true end
-- adding or removing here counts as a change made in Master Options: synced at once
function API.Set(id, on)
    id = tonumber(id)
    if not id then return false end
    local master = DB()
    master[id] = on and true or nil
    SafeSync()
    return true
end
function API.Sources()
    local out = {}
    for _, src in ipairs(SOURCES) do if src.get() then out[#out + 1] = src.name end end
    return out
end
MasterOptions_NeverSell = API

-- /mo never [remove] <item link or ID>, /mo never: the list
MasterOptions_Shared.Command("never", function(rest)
    local head = "|cffffd200Master Options:|r "
    local function Name(id)
        local name, link = MasterOptions_Shared.GetItemInfo(id)
        return link or name or ("item " .. id)
    end
    local remove, item = rest:match("^(remove)%s+(.+)$")
    item = item or rest
    local id = tonumber(item:match("item:(%d+)") or item:match("^(%d+)$"))
    if id then
        API.Set(id, not remove)
        local where = API.Sources()
        print(head .. Name(id) .. (remove and " taken off" or " put on") .. " the never-sell list"
            .. (#where > 0 and (" (" .. table.concat(where, ", ") .. ")") or "") .. ".")
        return
    end
    if item ~= "" then print(head .. "/mo never <item link or ID> adds, /mo never remove <item> takes off, /mo never lists.") return end
    API.Sync()
    local list = API.List()
    local where = API.Sources()
    print(head .. #list .. " item" .. (#list == 1 and "" or "s") .. " on the never-sell list, kept in sync with "
        .. (#where > 0 and table.concat(where, ", ") or "no installed addon") .. ":")
    for i, itemID in ipairs(list) do
        if i > 40 then print(("  ... and %d more"):format(#list - 40)) break end
        print("  " .. Name(itemID))
    end
end, "never [remove] <item> - the never-sell list (no item: list it)")

-- Baganator: a lock in the corner of every bag slot whose item is on the list (Baganator > Icons, or /mo >
-- Bags: "Never-sell lock in bags"). First in the top-right corner, before GearMatic's skull.
local LOCK_TEXTURE = "Interface\\Buttons\\LockButton-Locked-Up"
local bagAPI = _G.Baganator and _G.Baganator.API
if bagAPI and bagAPI.RegisterCornerWidget then
    local ok, err = pcall(bagAPI.RegisterCornerWidget, "Never sell (Master Options)", "masteroptions_never_sell",
        function(icon, details)
            local id = type(details) == "table" and details.itemID
            if not (id ~= nil and API.Has(id)) then return false end
            MasterOptions_Shared.RaiseCornerIcon(icon) -- (above the item's cooldown sweep)
            return true
        end,
        function(button)
            local icon = MasterOptions_Shared.CornerIcon(button, 16)
            icon.tex:SetTexture(LOCK_TEXTURE)
            return icon
        end, { corner = "top_right", priority = 1 })
    if not ok then Report("adding the lock icon to Baganator", err) end
end

---------------------------------------------------------------------------
-- When: after login (every addon's saved variables in, Protect / Keep done), then every few seconds out of
-- combat (catches changes made in each addon's own window), and right away when a vendor or the bank opens
---------------------------------------------------------------------------
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("MERCHANT_SHOW")
f:RegisterEvent("BANKFRAME_OPENED")
local ready, wait = false, 0
-- The few-seconds look is cheap: each list's table, size and sum of its IDs (plus which addons are loaded and
-- DeleteCheapestItem's list version), compared with how they were after the last sync. Only a difference runs
-- the full sync. (Nothing is built for the look itself: no garbage every few seconds.)
local fp = {}
local function Put(i, v)
    if fp[i] ~= v then fp[i] = v; return true end
    return false
end
local function SumKeys(t, i)
    local n, sum = 0, 0
    if type(t) == "table" then
        for k in pairs(t) do n = n + 1; sum = sum + (tonumber(k) or 0) end
    end
    local a = Put(i, t); local b = Put(i + 1, n); local c = Put(i + 2, sum)
    return a or b or c
end
local function SumValues(t, i)
    local n, sum = 0, 0
    if type(t) == "table" then
        for _, v in ipairs(t) do n = n + 1; sum = sum + (tonumber(v) or 0) end
    end
    local a = Put(i, t); local b = Put(i + 1, n); local c = Put(i + 2, sum)
    return a or b or c
end
-- true when anything differs from the last look (and remembers this one)
local function Moved()
    local g, c, cj = _G.GearMaticDB, _G.DCI_CharDB, _G.CraftersJournalDB
    local evf = _G.EVF
    local changed = false
    if Put(1, Loaded("GearMatic")) then changed = true end
    if Put(2, Loaded("CraftersJournal")) then changed = true end
    if Put(3, Loaded("DeleteCheapestItem")) then changed = true end
    if Put(4, c) then changed = true end
    if Put(5, type(c) == "table" and c.schemaVersion or nil) then changed = true end
    if SumKeys(type(g) == "table" and g.sellIgnore or nil, 6) then changed = true end
    if SumKeys(type(cj) == "table" and cj.neverSell or nil, 9) then changed = true end
    if SumValues(type(c) == "table" and c.IgnoredItems or nil, 12) then changed = true end
    if SumKeys(MasterOptionsDB and MasterOptionsDB.neverSell or nil, 15) then changed = true end
    if Put(18, Loaded("ExtendedVendorForever")) then changed = true end
    if SumKeys(type(evf) == "table" and evf.charBlacklist or nil, 19) then changed = true end
    return changed
end

-- (from Master Options' window and slash command too: the look after it then finds nothing new)
local function SyncAndRemember()
    SafeSync()
    Moved() -- (the lists as the sync left them: the next look compares with these)
end
API.Sync = SyncAndRemember
local set = API.Set
API.Set = function(id, on) local r = set(id, on); Moved(); return r end

f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        C_Timer.After(5, function() ready = true; SyncAndRemember() end)
    elseif ready then
        SyncAndRemember()
    end
end)
f:SetScript("OnUpdate", function(_, dt)
    if not ready then return end
    wait = wait + dt
    if wait < 3 then return end
    wait = 0
    if InCombatLockdown and InCombatLockdown() then return end
    if Moved() then SyncAndRemember() end
end)
end)
