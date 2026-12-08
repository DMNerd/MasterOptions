-- Master Options module: runs when Crafter's Journal is loaded.
MasterOptions_Module("CraftersJournal_Keep", { "CraftersJournal" }, function(ADDON)

-- Materials your Crafter's Journal plans still need are never sold or deleted.
--
-- What's needed (this character's):
--   * the routes you started (a profession's route locked in: ES:RouteLock / ES:LockedPlan) - the whole route from
--     your skill, as Crafter's Journal's own inventory counts it (Planner.RouteNeed with keep = true)
--   * not started, the route you have open in a profession you have (its route view: prof[key].lastRoute), as
--     Crafter's Journal has it worked out (ES:CachedPlan) - what you're levelling by without pressing Start. That one is
--     only good until your skill, its scan or your bags change and it works it out again in its window; until then the
--     recipes it chose (lastRoute.choice) are followed from your skill, in one pass as it does for a started route
--   * your shopping lists (ES.Shopping.Lists(): what you added from a route, Earn money or the calculator)
--   * the Earn money batch you started (0.77.0, Earn.ActiveBatch): what its crafts still to do take, what you had
--     already too - its list is worked out live, not among the shopping lists, and Crafter's Journal's own Inventory
--     doesn't count it
-- Crafter's Journal has no API for other addons: its addon table (the global CraftersJournal) is read, every call
-- guarded, nothing of it changed. Working a route out is costly, so the answer is kept for a while and worked out
-- again at a vendor or the bank. Where it fails, its last good answer stays: what isn't needed may be sold or deleted.
--
-- Used through MasterOptions_CraftersJournalKeep.IsNeeded(itemID) by GearMatic_SellGuard (GearMatic's selling),
-- DeleteCheapestItem_Protect (never offered for deletion) and DungeonJournal_Upgrades (the cog on its loot).

local _, Check = MasterOptions_Shared.ErrorReporters(ADDON)

local KEEP_FOR = 30 -- seconds an answer is good for

local need, why, at = {}, {}, nil
local parts = {} -- the last good answer of each: a profession's route, the shopping lists, the batch
local part       -- the one being read: { { id, n, reason } ..., route = it has one, failed = Crafter's Journal erred }

local function Add(id, n, reason)
    id, n = tonumber(id), tonumber(n) or 0
    if id and n > 0 then part[#part + 1] = { id, n, reason } end
end
-- something asked of Crafter's Journal: its answers, nothing when it errs (its own error, not ours to report)
local function Answers(ok, ...)
    if ok then return ... end
    part.failed = true
end
local function Ask(fn, ...) return Answers(pcall(fn, ...)) end

local function Read(name, what, fn, ...)
    part = {}
    local ok, err = pcall(fn, ...)
    Check(what, ok, err)
    if ok and not part.failed then parts[name] = part else part = parts[name] or part end
    for _, e in ipairs(part) do
        need[e[1]] = (need[e[1]] or 0) + e[2]
        why[e[1]] = why[e[1]] or e[3]
    end
    return part
end

-- the route you're following in a profession: the one you started; else the one you have open in Crafter's Journal
-- (its route view: prof[key].lastRoute) when you have the profession - not started, but what you're levelling by.
-- Only a route it has worked out already: none is searched for here
local again = {} -- [profession] = { choice, rank, to, plan }: an open route followed from your skill
local function FromHere(cj, key, data, saved, rank, to, maxRank)
    to = math.min(to, tonumber(saved.reached) or 0)
    if type(saved.choice) ~= "table" or rank >= to or type(cj.ForcedPlanOptions) ~= "function" or type(cj.Planner.Plan) ~= "function" then return nil end
    local was = again[key]
    if was and was.choice == saved.choice and was.rank == rank and was.to == to then return was.plan end
    local plan = Ask(function()
        local opts = cj:ForcedPlanOptions(key, rank, to, maxRank, saved.choice, saved.via)
        opts.excluded = nil -- (a recipe on cooldown is still one of the route's)
        return cj.Planner:Plan(data, opts)
    end)
    if type(plan) ~= "table" then return nil end
    again[key] = { choice = saved.choice, rank = rank, to = to, plan = plan }
    return plan
end

local function Route(cj, key, data)
    local locked = Ask(function() return cj:RouteLock(key) and cj:LockedPlan(key) end)
    if locked then return locked, true end
    local profs = type(cj.db) == "table" and type(cj.db.prof) == "table" and cj.db.prof
    local p = profs and profs[key]
    if not (type(p) == "table" and type(p.lastRoute) == "table") then return nil end
    if type(cj.CachedPlan) ~= "function" or type(cj.ProfessionTarget) ~= "function" then return nil end
    local rank, maxRank = Ask(cj.GetProfessionSkill, cj, data.skillLine)
    if not rank then return nil end -- (a profession you haven't got)
    local to = Ask(cj.ProfessionTarget, cj, key)
    if type(to) ~= "number" or rank >= to then return nil end
    local plan = Ask(cj.CachedPlan, cj, key, rank, to, maxRank)
    if type(plan) == "table" then return plan, false end
    if type(p.lastRoute) ~= "table" then return nil end -- (Crafter's Journal dropped it just now)
    return FromHere(cj, key, data, p.lastRoute, rank, to, maxRank), false
end

local routed = {} -- the professions whose route is counted
local function FromRoutes(cj)
    local planner = cj.Planner
    if type(cj.PROFESSIONS) ~= "table" or type(cj.RouteLock) ~= "function" or type(cj.LockedPlan) ~= "function"
        or type(planner) ~= "table" or type(planner.RouteNeed) ~= "function" then return end
    local function One(key, data)
        local plan, started = Route(cj, key, data)
        if not plan then return end
        part.route = true
        local rank = Ask(cj.GetProfessionSkill, cj, data.skillLine)
        local list = Ask(planner.RouteNeed, key, plan, rank, { keep = true })
        for id, n in pairs(type(list) == "table" and list or {}) do
            Add(id, type(n) == "table" and n.need, started and ("your %s route in Crafter's Journal"):format(key)
                or ("your %s route in Crafter's Journal (not started)"):format(key))
        end
    end
    for _, prof in ipairs(cj.PROFESSIONS) do
        local data = type(cj.Data) == "table" and cj.Data[prof.key]
        if type(data) == "table" then
            routed[prof.key] = Read("route " .. prof.key, "reading a Crafter's Journal route", One, prof.key, data).route
        end
    end
end

local function FromShopping(cj)
    local shopping = cj.Shopping
    if type(shopping) ~= "table" or type(shopping.Lists) ~= "function" then return end
    local lists = Ask(shopping.Lists)
    if type(lists) ~= "table" then return end
    for _, list in ipairs(lists) do
        local title = type(list) == "table" and type(list.title) == "string" and list.title or nil
        -- (a route's saved list is the route's own materials: not counted twice, nor once the route is done - as Crafter's
        -- Journal's Shopping list has it)
        local over = false
        if type(list) == "table" and list.kind == "route" then
            over = routed[list.key or ""] == true
            if not over and type(shopping.RouteDone) == "function" then
                over = Ask(shopping.RouteDone, list.key) == true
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
    local batch = Ask(earn.ActiveBatch)
    if type(batch) ~= "table" or type(batch.lines) ~= "table" then return end
    local wants, made, bought = {}, {}, {}
    local function Recipe(id)
        if type(cj.RecipeByID) ~= "function" then return nil end
        local r = Ask(cj.RecipeByID, cj, id)
        return type(r) == "table" and type(r.r) == "table" and r or nil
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
    Read("lists", "reading Crafter's Journal's shopping lists", FromShopping, cj)
    Read("batch", "reading Crafter's Journal's started batch", FromBatch, cj)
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
