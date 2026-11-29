-- Master Options module: runs when Crafter's Journal is loaded.
MasterOptions_Module("CraftersJournal_Keep", { "CraftersJournal" }, function(ADDON)

-- Materials your Crafter's Journal plans still need are never sold or deleted.
--
-- What's needed (this character's):
--   * the routes you started (a profession's route locked in: ES:RouteLock / ES:LockedPlan) - the whole route from
--     your skill, as Crafter's Journal's own inventory counts it (Planner.RouteNeed with keep = true)
--   * your shopping lists (ES.Shopping.Lists(): what you added from a route, Earn money or the calculator)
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

local function FromRoutes(cj)
    local planner = cj.Planner
    if type(cj.PROFESSIONS) ~= "table" or type(cj.RouteLock) ~= "function" or type(cj.LockedPlan) ~= "function"
        or type(planner) ~= "table" or type(planner.RouteNeed) ~= "function" then return end
    for _, prof in ipairs(cj.PROFESSIONS) do
        local key = prof.key
        local data = type(cj.Data) == "table" and cj.Data[key]
        local okP, plan = pcall(function() return cj:RouteLock(key) and cj:LockedPlan(key) end)
        if okP and plan and type(data) == "table" then
            local okR, rank = pcall(cj.GetProfessionSkill, cj, data.skillLine)
            local okN, list = pcall(planner.RouteNeed, key, plan, okR and rank or nil, { keep = true })
            if okN and type(list) == "table" then
                for id, n in pairs(list) do
                    Add(id, type(n) == "table" and n.need, ("your %s route in Crafter's Journal"):format(key))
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
        for _, it in ipairs(type(list) == "table" and type(list.items) == "table" and list.items or {}) do
            Add(it.itemID, it.need, title and ("your shopping list \"" .. title .. "\"") or "your shopping list")
        end
    end
end

local function Refresh()
    need, why = {}, {}
    at = GetTime and GetTime() or 0
    local cj = _G.CraftersJournal
    if type(cj) ~= "table" then return end
    Check("reading Crafter's Journal's routes", pcall(FromRoutes, cj))
    Check("reading Crafter's Journal's shopping lists", pcall(FromShopping, cj))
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
