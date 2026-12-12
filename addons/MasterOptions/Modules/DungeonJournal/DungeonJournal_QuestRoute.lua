-- Master Options module: runs when Dungeon Journal (ForeverDungeonJournal) and Shortest Path Forever are loaded.
MasterOptions_Module("DungeonJournal_QuestRoute", { "ForeverDungeonJournal", "ShortestPathForever" }, function(ADDON)

-- The shortest way to pick up the quests of every dungeon you track in Dungeon Journal: /mo djquests, or Pick up all beside
-- its Track button. Dungeon Journal knows each dungeon's quests and who gives them, but routes nowhere (its route is still
-- to come); Shortest Path guides you, but doesn't know them.
--   * the quests Dungeon Journal's tracker lists (its own filters: your faction, class, professions, RPG mode), less what's
--     turned in or in your log. A quest an earlier one has to come before: the first step of its chain still to do
--   * left out, and said: picked up inside the dungeon, started by an item, above your level, waiting on a quest in your log,
--     no known place
--   * where: Dungeon Journal's own spot for the quest giver, else QuestieDB's (the giver's first spawn)
--   * givers standing together are one stop; a stop is off the journey once you have all its quests
--   * the order by Shortest Path's travel times (Shared.lua's S.NearestNext, S.ImproveOrder), as one journey of numbered stops

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON)

local OWNER = "Master Options: dungeon quests" -- (Shortest Path's name for whose journey it is)

local function Say(text) print("|cffffd200Master Options:|r " .. text) end

local function FDJ()
    local ns = _G.ForeverDungeonJournal_NS
    if type(ns) == "table" and type(ns.DB) == "table" then return ns end
end

-- the dungeons you track, as Dungeon Journal keeps them (and its older single one)
local function Tracked(fdj)
    local db, out, seen = _G.ForeverDungeonJournalCharacterDB, {}, {}
    if type(db) ~= "table" then return out end
    local list = type(db.trackedDungeons) == "table" and db.trackedDungeons or {}
    local all = { unpack(list) }
    if type(db.trackedDungeon) == "string" then all[#all + 1] = db.trackedDungeon end
    for _, name in ipairs(all) do
        if type(name) == "string" and not seen[name] and type(fdj.DB[name]) == "table" then
            seen[name] = true
            out[#out + 1] = name
        end
    end
    return out
end

local function Call(fdj, fn, ...)
    if type(fdj[fn]) ~= "function" then return nil end
    local ok, v = pcall(fdj[fn], ...)
    return ok and v or nil
end

local function Done(fdj, id)
    if type(fdj.QuestTurnedIn) == "function" then return Call(fdj, "QuestTurnedIn", id) == true end
    local ok, v = pcall(C_QuestLog.IsQuestFlaggedCompleted, id)
    return ok and v == true
end

local function InLog(fdj, id)
    if Call(fdj, "IsQuestInLog", id) then return true end
    local get = C_QuestLog and C_QuestLog.GetLogIndexForQuestID
    if type(get) ~= "function" then return false end
    local ok, index = pcall(get, id)
    return ok and type(index) == "number" and index > 0
end

-- the quests Dungeon Journal's tracker lists for a dungeon (its QuestsOf: the same filters)
local function Quests(fdj, name)
    local out, d = {}, fdj.DB[name]
    if d.previewOnly then return out end
    local faction = UnitFactionGroup("player")
    for _, q in ipairs(type(d.quests) == "table" and d.quests or {}) do
        if type(q) == "table" and type(q.id) == "number" and q.name and not q.repeatable and not q.hideFromMainList then
            local ours
            if type(fdj.QuestMatchesFaction) == "function" then ours = Call(fdj, "QuestMatchesFaction", q, faction)
            else ours = q.faction == "Both" or q.faction == "Neutral" or q.faction == faction end
            if ours and (type(fdj.QuestCountsForCharacter) ~= "function" or Call(fdj, "QuestCountsForCharacter", q))
                and not Call(fdj, "IsQuestUnavailable", q) and not Call(fdj, "RPGQuestHidden", name, q) then
                out[#out + 1] = q
            end
        end
    end
    return out
end

-- what to pick up for a quest: itself, or the first step of its chain still to do; nil and why when there's nothing yet
local function Next(fdj, q)
    local chain = Call(fdj, "PrereqChainOf", q.id)
    for i, step in ipairs(type(chain) == "table" and chain or {}) do
        if type(step) == "table" and step.id and not Done(fdj, step.id)
            and not (step.itemStep and Call(fdj, "ItemStepDone", chain, i, q.id)) then
            if InLog(fdj, step.id) then return nil, "busy" end
            local d = fdj.QUEST_PREREQ_DETAILS and fdj.QUEST_PREREQ_DETAILS[step.id]
            d = type(d) == "table" and d or {}
            return { id = step.id, name = step.name or q.name, requires = d.requires, startMap = d.startMap,
                     startItem = step.itemStep or d.startItem, startsInDungeon = d.startsInDungeon, chain = true }
        end
    end
    return q
end

local function Spot(fdj, q)
    local loc = q.startMap or (not q.chain and fdj.QUEST_START_MAPS and fdj.QUEST_START_MAPS[q.id]) or nil
    if type(loc) == "table" and type(loc.mapID) == "number" and type(loc.x) == "number" and type(loc.y) == "number" then
        return { map = loc.mapID, x = loc.x, y = loc.y, who = loc.targetName or loc.label }
    end
    local db, zones = S.QuestieModule("QuestieDB"), S.QuestieModule("ZoneDB")
    if not (db and zones and type(db.QueryQuestSingle) == "function" and type(zones.GetUiMapIdByAreaId) == "function") then return nil end
    local ok, by = pcall(db.QueryQuestSingle, q.id, "startedBy")
    if not (ok and type(by) == "table") then return nil end
    for kind, query in pairs({ db.QueryNPCSingle, db.QueryObjectSingle }) do -- (startedBy: NPCs, objects, items)
        for _, id in ipairs(type(by[kind]) == "table" and by[kind] or {}) do
            local okS, spawns = pcall(query, id, "spawns")
            local okN, who = pcall(query, id, "name")
            for area, spots in pairs(okS and type(spawns) == "table" and spawns or {}) do
                local p = type(spots) == "table" and spots[1]
                local okM, map = pcall(zones.GetUiMapIdByAreaId, zones, area)
                if okM and type(map) == "number" and type(p) == "table" and (p[1] or -1) > 0 and (p[2] or -1) > 0 then
                    return { map = map, x = p[1] / 100, y = p[2] / 100, who = okN and type(who) == "string" and who or nil,
                             npc = kind == 1 and id or nil }
                end
            end
        end
    end
    return nil
end

local WHY = { inside = "picked up inside the dungeon", item = "started by an item", high = "above your level",
              busy = "waiting on a quest in your log", nowhere = "with no known place" }
local WHY_ORDER = { "inside", "item", "high", "busy", "nowhere" }

-- the stops (givers standing together are one), and how many quests were left out for each reason
local function Collect()
    local fdj = FDJ()
    local stops, left, seen, byKey = {}, {}, {}, {}
    if not fdj then return stops, left, 0 end
    local tracked, level = Tracked(fdj), UnitLevel("player") or 0
    for _, name in ipairs(tracked) do
        for _, q in ipairs(Quests(fdj, name)) do
            if not Done(fdj, q.id) and not InLog(fdj, q.id) then
                local want, why = Next(fdj, q)
                local spot
                if want and not seen[want.id] then
                    if want.startsInDungeon then why = "inside"
                    elseif (want.requires or 0) > level then why = "high"
                    else
                        spot = Spot(fdj, want)
                        if not spot then why = want.startItem and "item" or "nowhere" end
                    end
                end
                if want and seen[want.id] then
                    why = nil -- (another dungeon's quest has it on the journey already)
                elseif spot then
                    seen[want.id] = true
                    local key = ("%d:%d:%d"):format(spot.map, math.floor(spot.x * 200 + 0.5), math.floor(spot.y * 200 + 0.5))
                    local stop = byKey[key]
                    if not stop then
                        stop = { key = key, map = spot.map, x = spot.x, y = spot.y, who = spot.who, npc = spot.npc, quests = {}, names = {} }
                        byKey[key] = stop
                        stops[#stops + 1] = stop
                    end
                    stop.quests[#stop.quests + 1] = want.id
                    stop.names[#stop.names + 1] = want.name .. (want.chain and (" (for " .. q.name .. ")") or "") .. " - " .. name
                end
                if why then left[why] = (left[why] or 0) + 1 end
            end
        end
    end
    for _, stop in ipairs(stops) do
        stop.title = (stop.who or stop.names[1]:match("^(.-) %- ")) .. (#stop.quests > 1 and (" (" .. #stop.quests .. " quests)") or "")
        stop.tooltip = "Pick up: " .. table.concat(stop.names, "; ")
    end
    return stops, left, #tracked
end

local function LeftOut(left)
    local parts = {}
    for _, why in ipairs(WHY_ORDER) do
        if (left[why] or 0) > 0 then parts[#parts + 1] = ("%d %s"):format(left[why], WHY[why]) end
    end
    return #parts > 0 and (" Left out: " .. table.concat(parts, ", ") .. ".") or ""
end

---------------------------------------------------------------------------
-- The journey (Shared.lua's S.Tour, as OpenMap_ExploreRoute's)
---------------------------------------------------------------------------
local tour = S.Tour(OWNER, function(err) Check("working out the way to the dungeon quests", false, err) end)

local function Count(stops)
    local n = 0
    for _, s in ipairs(stops) do n = n + #s.quests end
    return n
end

local function Plan(api, places, left)
    local stops, total, none = tour.Plan(api, places, function(reason)
        Say(reason == "unreachable" and "Shortest Path finds no way to the quest givers left."
            or ("no way to the quest givers from here (Shortest Path: " .. tostring(reason) .. "). Try again outside, on foot."))
    end, function() Say("Shortest Path didn't take the way to the dungeon quests (are its journeys turned off?).") end)
    if not stops then return end
    left.nowhere = (left.nowhere or 0) + Count(none)
    local n = Count(stops)
    Say(("dungeon quests: %d to pick up from %d quest giver%s%s. First: %s.%s"):format(n, #stops, #stops == 1 and "" or "s",
        total < S.PATH_FAR and (", about " .. S.Duration(total) .. " of travel") or "", stops[1].title, LeftOut(left)))
end

local function Start()
    local api = S.PathAPI()
    if not api then Say("the way to the dungeon quests needs Shortest Path Forever.") return end
    local places, left, tracked = Collect()
    if tracked == 0 then
        Say("track a dungeon in Dungeon Journal first: the Track button on its Quests page. Then /mo djquests.")
        return
    end
    if #places == 0 then Say("no quest to pick up for the dungeons you track." .. LeftOut(left)) return end
    Say(("working out the shortest way to %d quest giver%s ..."):format(#places, #places == 1 and "" or "s"))
    tour.job.Start(function() Plan(api, places, left) end)
end

local function Stop()
    Say(tour.Cancel() and "the way to the dungeon quests stopped." or "no way to the dungeon quests under way.")
end

-- a quest picked up: the stops whose quests you all have now are off the journey; what's still to pick up (a chain's
-- next step too) is named at the end
local function Follow()
    if not tour.stops or tour.job.Busy() then return end
    local places, left = Collect()
    local open = {}
    for _, p in ipairs(places) do open[p.key] = true end
    if tour.Follow(open) ~= "ended" then return end
    Say(#places == 0 and ("dungeon quests: all picked up." .. LeftOut(left))
        or ("dungeon quests: %d more to pick up now (/mo djquests again).%s"):format(Count(places), LeftOut(left)))
end
local FollowSoon = S.Debounce(function() Check("following the dungeon quests picked up", pcall(Follow)) end, 1)

---------------------------------------------------------------------------
-- Pick up all, beside Dungeon Journal's Track button
---------------------------------------------------------------------------
local button
local TIP = "One Shortest Path journey through the quest givers of every dungeon you track, in the shortest order. A quest an "
    .. "earlier one has to come before: that one first. Givers off the journey as you take their quests. /mo djquests does the same."
local function Button(fdj)
    local journal = _G.ForeverDungeonJournalFrame
    local track = journal and journal.questTrackButton
    if not track then return end
    if not button then
        button = CreateFrame("Button", nil, track:GetParent(), "UIPanelButtonTemplate")
        button:SetSize(86, 22)
        button:SetText("Pick up all")
        button:SetScript("OnClick", function() Check("the way to the dungeon quests", pcall(Start)) end)
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText("Pick up all", 1, 0.82, 0)
            GameTooltip:AddLine(TIP, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    button:ClearAllPoints()
    button:SetPoint("LEFT", track, "RIGHT", 4, 0)
    button:SetShown(track:IsShown() and #Tracked(fdj) > 0)
end

---------------------------------------------------------------------------
-- The command, and when to look
---------------------------------------------------------------------------
S.Command("djquests", function(rest)
    local word = (rest or ""):lower():match("^%s*(%S*)")
    if word == "stop" then Check("stopping the way to the dungeon quests", pcall(Stop))
    else Check("the way to the dungeon quests", pcall(Start)) end
end, "djquests [stop] - the shortest way to pick up the quests of the dungeons you track in Dungeon Journal")
S.MenuItem("djquests", { text = "Quests of the dungeons you track", order = 30,
    on = function() return tour.job.Busy() or tour.stops ~= nil end,
    run = function() Check("the way to the dungeon quests", pcall(Start)) end,
    stop = function() Check("stopping the way to the dungeon quests", pcall(Stop)) end })

local fdj = FDJ()
if fdj and type(fdj.UpdateQuestTrackButton) == "function" then
    hooksecurefunc(fdj, "UpdateQuestTrackButton", function() Check("Pick up all in Dungeon Journal", pcall(Button, fdj)) end)
end

local f = CreateFrame("Frame")
for _, e in ipairs({ "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "QUEST_LOG_UPDATE", "PLAYER_REGEN_ENABLED" }) do
    pcall(f.RegisterEvent, f, e)
end
f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" then
        if tour.stops and tour.waiting then FollowSoon() end
    elseif tour.stops then
        FollowSoon()
    end
end)

MasterOptions_DungeonJournalQuestRoute = { Collect = Collect, Start = Start, Stop = Stop } -- (for the tests)
end)
