-- Master Options module: runs when Forever Fishing is loaded; ShortestPathForever takes you there.
MasterOptions_Module("ForeverFishing_Training", { "ForeverFishing" }, function(ADDON)

-- Forever Fishing shows your skill on its button (* : the next rank can be trained, ! : you're at your cap) and lists the
-- trainers in its Field Guide. This says it in chat when the next rank can be learned, again at your cap, and takes you there:
--   * Journeyman: the Fishing trainer you reach soonest (Forever Fishing's trainers, Shortest Path's travel times)
--   * Expert: a book, from Old Man Heming in Booty Bay
--   * Artisan: Nat Pagle's quest in Dustwallow Marsh; with the quest, the fish still to catch
-- Each is said once for a rank (MasterOptionsDB.fishingTold[character]). /mo fishing says where you are any time, /mo fishing go
-- starts the journey. Without Shortest Path: Forever Fishing's own map mark. Skill, ranks and trainers are read from Forever
-- Fishing as it runs; nothing in it is changed.

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON)
local OWNER = "Master Options: fishing"
local LINK = "addon:MasterOptions:fishing"
local BOOK, QUEST = 16083, 6607
local HEMING = { mapID = 1434, x = 0.274, y = 0.77, name = "Old Man Heming", label = "Old Man Heming, Booty Bay" }
local PAGLE = { mapID = 1445, x = 0.59, y = 0.60, name = "Nat Pagle", label = "Nat Pagle, Dustwallow Marsh" }
local FISH = { { 16967, "Feralas Ahi (Feralas)" }, { 16968, "Sar'theris Striker (Desolace)" },
    { 16969, "Savage Coast Blue Sailfin (Stranglethorn Vale)" }, { 16970, "Misty Reed Mahi Mahi (Swamp of Sorrows)" } }

local function Say(text) print("|cff4da6ffMaster Options|r: " .. text) end
local function Count(id) return C_Item and C_Item.GetItemCount and C_Item.GetItemCount(id) or 0 end
local function OnQuest() return C_QuestLog and C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(QUEST) and true or false end

-- { skill, cap, rank = the next one's name, upTo, needSkill, needLevel, ready }; rank nil: nothing left; nil: no Fishing
local function Where()
    local ff = _G.ForeverFishing
    local ranks = type(ff) == "table" and ff.fishingRankInfo
    if type(ranks) ~= "table" or type(ff.GetJournalSkills) ~= "function" then return nil end
    local skills = ff:GetJournalSkills()
    local mine = type(skills) == "table" and skills.Fishing
    local skill, cap = mine and tonumber(mine.base), mine and tonumber(mine.trainedCap)
    local now = skill and cap and ranks[cap]
    if not now then return nil end
    local w = { skill = skill, cap = cap }
    local to = now.nextCap and ranks[now.nextCap]
    if to then
        w.rank, w.upTo = to.name, now.nextCap
        w.needSkill = skill < (to.minSkill or 0) and to.minSkill or nil
        w.needLevel = (UnitLevel("player") or 0) < (to.minLevel or 0) and to.minLevel or nil
        w.ready = not (w.needSkill or w.needLevel)
    end
    return w
end

-- the fish Nat Pagle still wants, with his quest
local function Missing()
    local out = {}
    for _, f in ipairs(FISH) do if Count(f[1]) == 0 then out[#out + 1] = f[2] end end
    return out
end

-- what to do for the next rank; and whether there's somewhere to go for it
local function How(w)
    if w.rank == "Expert" then
        if Count(BOOK) > 0 then return "read the book in your bags, Expert Fishing - The Bass and You", false end
        return "buy the book Expert Fishing - The Bass and You from Old Man Heming in Booty Bay", true
    elseif w.rank == "Artisan" then
        if not OnQuest() then return "do Nat Pagle's quest in Dustwallow Marsh, Nat Pagle, Angler Extreme", true end
        local fish = Missing()
        if #fish == 0 then return "you have the fish for Nat Pagle in Dustwallow Marsh", true end
        return "still to catch for Nat Pagle: " .. table.concat(fish, ", "), false
    end
    return "at a Fishing trainer", true
end

local function Text(w)
    local at = ("Fishing %d/%d"):format(w.skill, w.cap)
    if not w.rank then return at .. ": no rank left to learn." end
    if not w.ready then
        local need = {}
        if w.needSkill then need[#need + 1] = "skill " .. w.needSkill end
        if w.needLevel then need[#need + 1] = "level " .. w.needLevel end
        return ("%s: %s (up to %d) needs %s."):format(at, w.rank, w.upTo, table.concat(need, " and "))
    end
    local how, go = How(w)
    return ("%s: you can learn %s now (up to %d): %s.%s"):format(at, w.rank, w.upTo, how,
        go and (" |cff71d5ff|H" .. LINK .. "|h[" .. (S.PathAPI() and "Take me there" or "Show me where") .. "]|h|r") or "")
end

---------------------------------------------------------------------------
-- Said by itself
---------------------------------------------------------------------------
local function Tell()
    local w = Where()
    if not (w and w.rank) then return end
    -- "ready": it can be learned; "cap": and you gain nothing until then (or the level is missing); "fish": Nat Pagle's are caught
    local news = w.ready and "ready" or nil
    if w.skill >= w.cap then news = w.ready and "cap" or "level" end
    if w.ready and w.rank == "Artisan" and OnQuest() and #Missing() == 0 then news = "fish" end
    if not news then return end
    MasterOptionsDB = MasterOptionsDB or {}
    MasterOptionsDB.fishingTold = MasterOptionsDB.fishingTold or {}
    local me = S.CharacterKey()
    local told = MasterOptionsDB.fishingTold[me]
    if not told or told.rank ~= w.rank then
        told = { rank = w.rank }
        MasterOptionsDB.fishingTold[me] = told
    end
    if told[news] then return end
    told[news] = true
    if news == "cap" or news == "fish" then told.ready = true end
    if news == "fish" then told.cap = true end
    Say(Text(w))
end
local TellSoon = S.Debounce(function() Check("saying what Fishing rank is next", pcall(Tell)) end, 3)

---------------------------------------------------------------------------
-- Going there
---------------------------------------------------------------------------
local job = S.PathJob(function(err) Check("the way to the Fishing trainer", false, err) end)

local function Places(w)
    if w.rank == "Expert" then return { HEMING } end
    if w.rank == "Artisan" then return { PAGLE } end
    local ff, out = _G.ForeverFishing, {}
    local all = type(ff.GetFishingTrainingSources) == "function" and ff:GetFishingTrainingSources(w.rank, (UnitFactionGroup("player")))
    for _, p in ipairs(type(all) == "table" and all or {}) do
        if type(p.mapID) == "number" and type(p.x) == "number" and type(p.y) == "number" then out[#out + 1] = p end
    end
    return out
end

local function Go()
    local w = Where()
    if not w then Say("you haven't learned Fishing.") return end
    if not w.ready then Say(Text(w)) return end
    local _, go = How(w)
    if not go then Say(Text(w)) return end
    local places, api, ff = Places(w), S.PathAPI(), _G.ForeverFishing
    if #places == 0 then Say("Forever Fishing knows no trainer for " .. w.rank .. " Fishing.") return end
    if not api then
        if type(ff.OpenGuideMapPoint) == "function" then ff:OpenGuideMapPoint(places[1]) end -- (the nearest first)
        Say(places[1].label .. ".")
        return
    end
    if InCombatLockdown() then Say("not in a fight: Shortest Path starts no journey then.") return end
    job.Start(function()
        local best, least = nil, S.PATH_FAR
        for _, p in ipairs(places) do
            local t = S.PathTime(api, nil, { map = p.mapID, x = p.x, y = p.y })
            if t < least then best, least = p, t end
        end
        if best and api.NavigateRoute(OWNER, { { map = best.mapID, x = best.x, y = best.y, title = best.name } }) then
            Say(("to %s (%s)."):format(best.label, S.Duration(least)))
        else
            Say("Shortest Path found no way to " .. (best or places[1]).label .. ".")
        end
    end)
end

if type(SetItemRef) == "function" then
    hooksecurefunc("SetItemRef", function(link)
        if link == LINK then Check("the way to the Fishing trainer", pcall(Go)) end
    end)
end
S.Command("fishing", function(rest)
    if type(rest) == "string" and rest:lower():find("^%s*go") then Check("the way to the Fishing trainer", pcall(Go)) return end
    Check("where your Fishing is", pcall(function()
        local w = Where()
        Say(w and Text(w) or "you haven't learned Fishing.")
    end))
end, "fishing [go] - your Fishing skill and what the next rank needs; go: the journey there")
S.MenuItem("fishing", { text = "Way to the Fishing trainer", order = 60,
    run = function() Check("the way to the Fishing trainer", pcall(Go)) end })

local f = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "SKILL_LINES_CHANGED", "PLAYER_LEVEL_UP", "BAG_UPDATE_DELAYED" }) do f:RegisterEvent(e) end
f:SetScript("OnEvent", function(_, event)
    if event ~= "BAG_UPDATE_DELAYED" or OnQuest() then TellSoon() end -- (the bags: only for Nat Pagle's fish)
end)
end)
