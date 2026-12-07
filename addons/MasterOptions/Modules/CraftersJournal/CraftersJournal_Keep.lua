-- Master Options module: runs when Crafter's Journal is loaded.
MasterOptions_Module("CraftersJournal_Keep", { "CraftersJournal" }, function(ADDON)

-- Materials your Crafter's Journal plans still need are never sold or deleted.
--
-- What's needed (this character's):
--   * the routes you started (a profession's route locked in: ES:RouteLock / ES:LockedPlan) - the whole route from
--     your skill, as Crafter's Journal's own inventory counts it (Planner.RouteNeed with keep = true)
--   * not started, the route you have open in a profession you have (its route view: prof[key].lastRoute), as
--     Crafter's Journal has it worked out (ES:CachedPlan) - what you're levelling by without pressing Start
--   * your shopping lists (ES.Shopping.Lists(): what you added from a route, Earn money or the calculator)
--   * the Earn money batch you started (0.77.0, Earn.ActiveBatch): what its crafts still to do take, what you had
--     already too - its list is worked out live, not among the shopping lists, and Crafter's Journal's own Inventory
--     doesn't count it
-- Crafter's Journal has no API for other addons: its addon table (the global CraftersJournal) is read, every call
-- guarded, nothing of it changed. Working a route out is costly, so the answer is kept for a while and worked out
-- again at a vendor or the bank.
--
-- Used through MasterOptions_CraftersJournalKeep.IsNeeded(itemID) by GearMatic_SellGuard (GearMatic's selling),
-- DeleteCheapestItem_Protect (never offered for deletion) and DungeonJournal_Upgrades (the cog on its loot).

local _, Check = MasterOptions_Shared.ErrorReporters(ADDON)

local KEEP_FOR = 30 -- seconds an answer is good for

local need, why, at = {}, {}, nil

local function Add(id, n, reason)
    id, n = tonumber(id), tonumber(n) or 0
    if not id or n <= 0 then return end
    need[id] = (need[id] or 0) + n
    why[id] = why[id] or reason
end

-- the route you're following in a profession: the one you started; else the one you have open in Crafter's Journal
-- (its route view: prof[key].lastRoute) when you have the profession - not started, but what you're levelling by.
-- Only a route it has worked out already (ES:CachedPlan: none is worked out here)
local function Route(cj, key, data)
    local okL, locked = pcall(function() return cj:RouteLock(key) and cj:LockedPlan(key) end)
    if okL and locked then return locked, true end
    local profs = type(cj.db) == "table" and type(cj.db.prof) == "table" and cj.db.prof
    local p = profs and profs[key]
    if not (type(p) == "table" and type(p.lastRoute) == "table") then return nil end
    if type(cj.CachedPlan) ~= "function" or type(cj.ProfessionTarget) ~= "function" then return nil end
    local okR, rank, maxRank = pcall(cj.GetProfessionSkill, cj, data.skillLine)
    if not (okR and rank) then return nil end -- (a profession you haven't got)
    local okT, to = pcall(cj.ProfessionTarget, cj, key)
    if not (okT and type(to) == "number") or rank >= to then return nil end
    local okC, plan = pcall(cj.CachedPlan, cj, key, rank, to, maxRank)
    return okC and type(plan) == "table" and plan or nil, false
end

local routed = {} -- the professions whose route is counted
local function FromRoutes(cj)
    local planner = cj.Planner
    if type(cj.PROFESSIONS) ~= "table" or type(cj.RouteLock) ~= "function" or type(cj.LockedPlan) ~= "function"
        or type(planner) ~= "table" or type(planner.RouteNeed) ~= "function" then return end
    for _, prof in ipairs(cj.PROFESSIONS) do
        local key = prof.key
        local data = type(cj.Data) == "table" and cj.Data[key]
        local plan, started = nil, false
        if type(data) == "table" then plan, started = Route(cj, key, data) end
        if plan then
            routed[key] = true
            local okR, rank = pcall(cj.GetProfessionSkill, cj, data.skillLine)
            local okN, list = pcall(planner.RouteNeed, key, plan, okR and rank or nil, { keep = true })
            if okN and type(list) == "table" then
                for id, n in pairs(list) do
                    Add(id, type(n) == "table" and n.need, started and ("your %s route in Crafter's Journal"):format(key)
                        or ("your %s route in Crafter's Journal (not started)"):format(key))
                end
            end
        end
    end
end

local function FromShopping(cj)
    local shopping = cj.Shopping
    if type(shopping) ~= "table" or type(shopping.Lists) ~= "function" then return end
    local ok, lists = pcall(shopping.Lists)
    if not ok or type(lists) ~= "table" then return end
    for _, list in ipairs(lists) do
        local title = type(list) == "table" and type(list.title) == "string" and list.title or nil
        -- (a route's saved list is the route's own materials: not counted twice, nor once the route is done - as Crafter's
        -- Journal's Shopping list has it)
        local over = false
        if type(list) == "table" and list.kind == "route" then
            over = routed[list.key or ""] == true
            if not over and type(shopping.RouteDone) == "function" then
                local okD, done = pcall(shopping.RouteDone, list.key)
                over = okD and done == true
            end
        end
        for _, it in ipairs(not over and type(list) == "table" and type(list.items) == "table" and list.items or {}) do
            Add(it.itemID, it.need, title and ("your shopping list \"" .. title .. "\"") or "your shopping list")
        end
    end
end

-- The started batch: each line's recipe for the crafts it has left; what it makes on the way (line.made: bolts) that
-- you don't carry yet, with its own materials; and whatever else it buys (line.buy).
local function FromBatch(cj)
    local earn = cj.Earn
    if type(earn) ~= "table" or type(earn.ActiveBatch) ~= "function" then return end
    local ok, batch = pcall(earn.ActiveBatch)
    if not ok or type(batch) ~= "table" or type(batch.lines) ~= "table" then return end
    local wants, made, bought = {}, {}, {}
    local function Recipe(id)
        if type(cj.RecipeByID) ~= "function" then return nil end
        local okR, r = pcall(cj.RecipeByID, cj, id)
        return okR and type(r) == "table" and type(r.r) == "table" and r or nil
    end
    local function Take(r, crafts)
        for _, rg in ipairs(r and r.r or {}) do wants[rg[1]] = (wants[rg[1]] or 0) + (tonumber(rg[2]) or 1) * crafts end
    end
    for _, line in ipairs(batch.lines) do
        local left = math.max(0, (tonumber(line.crafts) or 0) - (tonumber(line.done) or 0))
        if left > 0 then
            Take(Recipe(line.recipeID), left)
            for _, m in ipairs(type(line.made) == "table" and line.made or {}) do
                local e = made[m.itemID] or { recipeID = m.recipeID, n = 0 }
                made[m.itemID], e.n = e, e.n + (tonumber(m.per) or 0) * left
            end
            for _, b in ipairs(type(line.buy) == "table" and line.buy or {}) do
                bought[b.itemID] = (bought[b.itemID] or 0) + (tonumber(b.per) or 0) * left
            end
        end
    end
    local count = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
    for id, e in pairs(made) do
        local short = math.min(e.n, math.max(0, (wants[id] or e.n) - (count and count(id, false) or 0)))
        local r = short > 0 and Recipe(e.recipeID)
        if r then Take(r, math.ceil(short / math.max(1, type(r.out) == "table" and tonumber(r.out[2]) or 1) - 0.001)) end
        wants[id] = wants[id] or e.n
    end
    for id, n in pairs(bought) do wants[id] = wants[id] or n end
    for id, n in pairs(wants) do Add(id, math.ceil(n - 0.001), "your Earn money batch in Crafter's Journal") end
end

local function Refresh()
    need, why, routed = {}, {}, {}
    at = GetTime and GetTime() or 0
    local cj = _G.CraftersJournal
    if type(cj) ~= "table" then return end
    Check("reading Crafter's Journal's routes", pcall(FromRoutes, cj))
    Check("reading Crafter's Journal's shopping lists", pcall(FromShopping, cj))
    Check("reading Crafter's Journal's started batch", pcall(FromBatch, cj))
end

local function Fresh()
    local now = GetTime and GetTime() or 0
    if not at or now - at > KEEP_FOR or now < at then Refresh() end
end

-- how many of an item your plans need (0: none)
local function Need(itemID) Fresh(); return need[tonumber(itemID) or 0] or 0 end

local f = CreateFrame("Frame")
f:RegisterEvent("MERCHANT_SHOW")
f:RegisterEvent("BANKFRAME_OPENED")
f:SetScript("OnEvent", function() at = nil end) -- (worked out again before anything is sold or moved)

MasterOptions_CraftersJournalKeep = {
    IsNeeded = function(itemID) return Need(itemID) > 0 end,
    Need = Need,
    Why = function(itemID) Fresh(); return why[tonumber(itemID) or 0] end,
    Refresh = Refresh,
}
end)
