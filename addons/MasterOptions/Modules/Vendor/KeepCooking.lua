-- Master Options module: runs when Crafter's Journal is loaded.
MasterOptions_Module("KeepCooking", { "CraftersJournal" }, function(ADDON)

-- What your Cooking still levels from is kept: the raw fish, meat, eggs and the rest that the Cooking recipes you know
-- use while they still give a skill-up - not sold at a vendor (GearMatic's selling with GearMatic_SellGuard, Extended
-- Vendor's with ExtendedVendor_SellGuard, Crafter's Journal's vendor selling), not offered for deletion
-- (DeleteCheapestItem_Protect), and kept in Crafter's Journal's verdicts (the tick in the bags, its tooltip line).
-- Vendor and bank > Keep what your Cooking still levels from.
--   * which recipes: the Cooking recipes you know (Crafter's Journal's recipe data, ES.Data.Cooking) that are still
--     orange or yellow for you (your skill below their green level: t = { orange, yellow, green, grey })
--   * how many: enough for one craft per point up to its green level (at most 20 crafts), the largest of what the
--     recipes using it ask
-- Never auto-sell crafting materials keeps trade goods (raw meat) already; raw fish are food in the game's eyes, not a
-- material - this keeps them too, but only while a recipe of yours still levels from them. Like KeepFood, an item
-- that's kept is kept whole (selling and deleting go by item).
--
-- MasterOptionsDB.keepCooking: false = off (nil: on, the default)

local _, Check = MasterOptions_Shared.ErrorReporters(ADDON)
local MAX_CRAFTS = 20

local function Enabled() return not (MasterOptionsDB and MasterOptionsDB.keepCooking == false) end

local function CJ()
    local cj = MasterOptions_Shared.CraftersJournal and MasterOptions_Shared.CraftersJournal() or _G.CraftersJournal
    return type(cj) == "table" and type(cj.Data) == "table" and cj or nil
end

-- { [itemID] = { n = how many, recipe = the name of the recipe asking most } }
local need, at = {}, nil
local function Refresh()
    need, at = {}, true
    if not Enabled() then return end
    local cj = CJ()
    local data = cj and cj.Data.Cooking
    if type(data) ~= "table" or type(data.recipes) ~= "table" or type(cj.GetProfessionSkill) ~= "function" then return end
    local ok, skill = pcall(cj.GetProfessionSkill, cj, data.skillLine)
    skill = ok and tonumber(skill) or nil
    if not skill then return end -- (no Cooking)
    for spell, r in pairs(data.recipes) do
        local green = type(r) == "table" and type(r.t) == "table" and tonumber(r.t[3])
        if green and skill < green and type(r.r) == "table" then
            local okK, known = pcall(cj.IsRecipeKnown, cj, spell)
            if okK and known then
                local crafts = math.min(MAX_CRAFTS, green - skill)
                for _, reagent in ipairs(r.r) do
                    local id, qty = tonumber(reagent[1]), tonumber(reagent[2]) or 1
                    if id then
                        local n = qty * crafts
                        if n > ((need[id] and need[id].n) or 0) then need[id] = { n = n, recipe = r.name } end
                    end
                end
            end
        end
    end
end

local function Fresh() if at == nil then Check("finding what your Cooking levels from", pcall(Refresh)) end end
local function Need(itemID) Fresh(); local e = need[tonumber(itemID) or 0]; return e and e.n or 0 end

local f = CreateFrame("Frame")
for _, e in ipairs({ "SKILL_LINES_CHANGED", "LEARNED_SPELL_IN_TAB", "TRADE_SKILL_SHOW", "PLAYER_ENTERING_WORLD" }) do
    pcall(f.RegisterEvent, f, e)
end
f:SetScript("OnEvent", function() at = nil end) -- (worked out again when next asked)

MasterOptions_KeepCooking = {
    Enabled = Enabled,
    Need = Need,
    IsNeeded = function(itemID) return Need(itemID) > 0 end,
    Why = function(itemID)
        Fresh()
        local e = need[tonumber(itemID) or 0]
        if e then return ("your Cooking still levels from it (%s)"):format(e.recipe or "a recipe you know") end
    end,
    Refresh = function() at = nil end,
}

end)
