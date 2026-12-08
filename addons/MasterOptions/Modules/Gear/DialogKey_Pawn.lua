-- Master Options module (was the addon MasterOptions_DialogKey_Pawn): runs when DialogKey_Numy is loaded.
MasterOptions_Module("DialogKey_Pawn", { "DialogKey_Numy" }, function(ADDON)

-- DialogKey <-> Pawn / GearMatic quest reward patch.
--
-- Pawn and GearMatic both mark the best quest reward with an arrow, but DialogKey makes you pick the reward
-- with a number key first. On the reward screen this patch selects the best choice itself - the same as
-- clicking it - so DialogKey's key (or the Complete Quest button) takes it straight away. Click or press a
-- number to take something else.
--
-- Whose pick (set in /mo, saved in MasterOptions_DialogKeyPawnDB.mode):
--   "pawn"      the choice Pawn rates the biggest upgrade with the scales this character shows in Pawn
--   "gearmatic" the choice GearMatic marks as an upgrade for this character; of several, the one its arrow is on
--   "off"       nothing is pre-selected
-- When no choice is an upgrade, the biggest one for your off-spec (Upgrades > Your off-spec; GearMatic's evaluation) is
-- selected, and chat says so; with none of those either, the one that sells to a vendor for the most (as both mark it).
-- Nothing is selected before every choice is judged: a reward taken can't be changed.

local Loaded = MasterOptions_Shared.AddOnLoaded
local GetInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo

local function Mode()
    local d = _G.MasterOptions_DialogKeyPawnDB
    local m = type(d) == "table" and d.mode or "pawn"
    if m == "pawn" and not Loaded("Pawn") then m = Loaded("GearMatic") and "gearmatic" or "off" end
    if m == "gearmatic" and not Loaded("GearMatic") then m = Loaded("Pawn") and "pawn" or "off" end
    return m
end

local function DialogKey()
    local AceAddon = LibStub and LibStub("AceAddon-3.0", true)
    return AceAddon and AceAddon:GetAddon("DialogKey_Numy", true)
end

-- Pawn: the biggest upgrade % across the scales Pawn shows for this character (nil = not an upgrade,
-- false = Pawn hasn't got the item yet) - Master Options' Pawn.lua
local function PawnUpgrade(link)
    local p = _G.MasterOptions_Pawn
    if not p then return nil end
    return p.UpgradePercent(link)
end

-- GearMatic: is it an upgrade for this character (not only for an alt)? nil: its data isn't here yet
local function GearMaticUpgrade(link)
    local v = MasterOptions_Shared.GearVerdict(link)
    if v == nil then return nil end
    return v and v.upgrade and not v.alt or false
end

-- GearMatic's own pick of several upgrades { { idx, link } }: the ones its arrow is on - by the score each adds, not its
-- percent (QuestRewardHook: _gainOf, _pickBest). nil: a GearMatic without it
local function ArrowOn(ups)
    local gm = _G.GearMatic
    local hook, scoring, compat = gm.QuestRewardHook, gm.Scoring2, gm.Compat
    local me = compat.CurrentCharKey()
    local records, out = {}, {}
    for i, c in ipairs(ups) do
        local eval = scoring.EvaluateForChar(me, _G.GearMaticDB.chars[me], c.link, (select(9, GetInfo(c.link))))
        c.delta = eval and eval.delta or 0
        records[i] = { idx = c.idx, kind = "current", delta = c.delta, gain = hook._gainOf(eval, c.link) }
    end
    local marks = hook._pickBest(records, true, 0.5) -- (0.5: its own margin for a tie)
    for _, c in ipairs(ups) do if marks[c.idx] then out[#out + 1] = c end end
    return out[1] and out or nil
end
-- the biggest of several upgrades by GearMatic: the one its arrow is on (a tie: Pawn's percent, then GearMatic's); without
-- its pick CheapUpgrades' percent (none: an empty slot, the biggest)
local function Biggest(ups)
    if #ups < 2 then return ups[1] and ups[1].idx end
    local ok, marked = pcall(ArrowOn, ups)
    marked = ok and marked or nil
    local best, bestPawn, bestPct
    for _, c in ipairs(marked or ups) do
        local pawn, pct = PawnUpgrade(c.link) or 0, c.delta or 0
        if not marked then
            local info = MasterOptions_Shared.CheapUpgradesBest(c.link)
            pct = info and (info.pct or math.huge) or 0
        end
        if not best or pawn > bestPawn or (pawn == bestPawn and pct > bestPct) then best, bestPawn, bestPct = c.idx, pawn, pct end
    end
    return best
end

local function MostValuable(choices)
    local gm = _G.GearMatic
    local qrh = type(gm) == "table" and gm.QuestRewardHook
    if qrh and qrh._mostValuable then
        local ok, idx = pcall(qrh._mostValuable, choices)
        if ok and idx then return idx end
    end
    local bestIdx, bestValue = nil, 0
    for _, c in ipairs(choices) do
        local v = (c.price or 0) * (c.count or 1)
        if v > bestValue then bestIdx, bestValue = c.idx, v end
    end
    return bestIdx
end

-- the choice that's the biggest upgrade for your off-spec: its index, link and { spec, pct }; nil without one
local function OffSpecPick(choices)
    local specs = _G.MasterOptions_GearMaticSpecKeeps
    if not (MasterOptions_Shared.OffSpec() and type(specs) == "table" and type(specs.BestFor) == "function") then return nil end
    local best, up
    for _, c in ipairs(choices) do
        local u = specs.BestFor(c.link)[1]
        if u and (not up or u.pct > up.pct) then best, up = c, u end
    end
    if best then return best.idx, best.link, up end
end

-- the index to select, or nil (or "wait" while item data is still loading); for your off-spec: what to say too
local function Pick(mode)
    local n = GetNumQuestChoices and GetNumQuestChoices() or 0
    if n < 2 then return nil end
    local choices, ups, bestIdx, bestScore, waiting = {}, {}, nil, nil, false
    for i = 1, n do
        local link = GetQuestItemLink and GetQuestItemLink("choice", i)
        if not link or not GetInfo(link) then
            waiting = true
        else
            local _, _, count = GetQuestItemInfo("choice", i)
            choices[#choices + 1] = { idx = i, link = link, price = select(11, GetInfo(link)), count = count }
            if mode == "pawn" then
                local pct = PawnUpgrade(link)
                if pct == false then waiting = true
                elseif pct and (not bestScore or pct > bestScore) then bestIdx, bestScore = i, pct end
            else
                local up = GearMaticUpgrade(link)
                if up == nil then waiting = true elseif up then ups[#ups + 1] = { idx = i, link = link } end
            end
        end
    end
    if waiting then return "wait" end -- (one still to come may be the better one)
    bestIdx = bestIdx or Biggest(ups)
    if bestIdx then return bestIdx end
    local idx, link, up = OffSpecPick(choices)
    if idx then
        return idx, ("%s picked: an upgrade for your %s spec (+%.0f%%), none is for the one you play."):format(link, up.spec, up.pct)
    end
    return MostValuable(choices)
end

local function ButtonFor(i)
    if QuestInfo_GetRewardButton and QuestInfoFrame and QuestInfoFrame.rewardsFrame then
        local b = QuestInfo_GetRewardButton(QuestInfoFrame.rewardsFrame, i)
        if b then return b end
    end
    return _G["QuestInfoRewardsFrameQuestInfoItem" .. i]
end

local function Select(idx) -- (true: selected)
    local dk = DialogKey()
    -- the player already chose (number key or click): leave it
    if dk and dk.itemChoice and dk.itemChoice > 0 then return end
    if QuestInfoFrame and QuestInfoFrame.itemChoice and QuestInfoFrame.itemChoice > 0 then return end
    local button = ButtonFor(idx)
    if button and QuestInfoItem_OnClick and not IsModifierKeyDown() then
        pcall(QuestInfoItem_OnClick, button) -- the same as clicking it: highlight + Blizzard's own choice
    end
    if QuestInfoFrame then QuestInfoFrame.itemChoice = idx end
    if dk then dk.itemChoice = idx end
    return true
end

local tries = 0
local function Try()
    if not (QuestFrameRewardPanel and QuestFrameRewardPanel:IsVisible()) then return end
    local mode = Mode()
    if mode == "off" then return end
    local idx, why = Pick(mode)
    if idx == "wait" then
        tries = tries + 1
        if tries <= 10 then C_Timer.After(0.2, Try) end -- up to 2 s for the server to send item data
        return
    end
    if idx and Select(idx) and why then print("|cff4da6ffMaster Options|r: " .. why) end
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("QUEST_COMPLETE")
f:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" then
        if name == ADDON then
            MasterOptions_DialogKeyPawnDB = MasterOptions_DialogKeyPawnDB or {}
            MasterOptions_DialogKeyPawnDB.mode = MasterOptions_DialogKeyPawnDB.mode or "pawn"
        end
    else
        -- after DialogKey resets its choice and the reward buttons are drawn
        tries = 0
        C_Timer.After(0.1, Try)
    end
end)

MasterOptions_Shared.ReplayAddonLoaded(f, ADDON) -- (its ADDON_LOADED setup, now: the saved variables are in)
end)
