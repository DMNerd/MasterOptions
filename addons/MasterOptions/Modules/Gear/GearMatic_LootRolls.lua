-- Master Options module: runs when GearMatic is loaded.
MasterOptions_Module("GearMatic_LootRolls", { "GearMatic" }, function(ADDON)

-- Group loot rolls -> what the item is to you, under its name.
--
-- A Need / Greed roll shows the item and nothing else; whether it's an upgrade shows only when you hover it, and
-- the roll's timer runs meanwhile. This writes one line under the item's name on the game's roll frame
-- (GroupLootFrame1..N - wherever ForeverLootRollMover put them, at its size):
--   green  "Upgrade +12%, best in slot"   for you, by the same judge as the rest of Master Options (Pawn with Pawn
--                                          Forever, else GearMatic with CheapUpgrades' size); GearMatic's skull
--   blue   "Upgrade for your Holy spec +8%"   not for the spec you play, for another of yours (GearMatic_SpecKeep:
--                                          GearMatic's evaluation per spec scale)
--   yellow "Upgrade for an alt"           GearMatic: for one of your other characters only (grey and "binds to
--                                          you" when the item binds on pickup: no use to them)
--          "Recipe you don't know", "Your Crafter's Journal plans need it"   (Crafter's Journal's data)
--   grey   "For level 43: can't be judged yet"   gear your class will use, above your level or not learned yet
--   grey   "Not an upgrade - sells for 1g 20s"
-- Opt-in (Upgrade markers > Greed on gear none of your characters wants): equippable gear that is no upgrade for you
-- or an alt, not best in slot, doesn't bind on pickup and that you may Greed on is rolled Greed for you. Off by default.
-- Left to you: gear for later (above), and everything while GearMatic's alt checks are off or no alt is set there - then nobody asked your alts.
-- The roll frames are the game's; ForeverLootRollMover's vote counts sit right of the buttons, this under the name.
-- Gamepad loot cards aren't marked.

local _, Check = MasterOptions_Shared.ErrorReporters(ADDON)
local S = MasterOptions_Shared
local GetInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo
local MAX_FRAMES = 8
local GREED = 2

local function Coins(c)
    local f = (C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString) or _G.GetCoinTextureString
    return f and f(c) or S.Money(c)
end

local function AutoGreedOn() return MasterOptionsDB and MasterOptionsDB.lootRollAutoGreed == true end

-- whether GearMatic asks your other characters at all: its alt checks on, and since 7.1.0 at least one set as an alt
-- (Settings > Ignore Characters > Set as alt; none is until you do). No other character, or all of them ignored: nobody to ask
local function AltsAsked()
    local p = S.GearMaticProfile()
    if type(p) == "table" and p.altDetectionEnabled == false then return false end
    local gm, db = S.GearMatic(), _G.GearMaticDB
    local c = type(gm) == "table" and gm.Compat
    if type(c) ~= "table" or type(c.IsAltSet) ~= "function" then return true end -- (before 7.1.0: every one was asked)
    local me = type(c.CurrentCharKey) == "function" and c.CurrentCharKey() or nil
    local others = false
    for key in pairs(type(db) == "table" and type(db.chars) == "table" and db.chars or {}) do
        if key ~= me and not (type(c.IsAltUpgradeIgnored) == "function" and c.IsAltUpgradeIgnored(key)) then
            if c.IsAltSet(key) then return true end
            others = true
        end
    end
    return not others
end

-- what the roll's item is to you: { who = "you" | "alt" | "bop" | nil, pct, skull, recipe = "you" | "alt" | nil,
-- needed, sell, gear, bop, canGreed }, or nil while the item (or the judge) isn't ready yet
local function Verdict(rollID)
    if type(GetLootRollItemLink) ~= "function" then return nil end
    local link = GetLootRollItemLink(rollID)
    if type(link) ~= "string" or link == "" then return nil end
    local _, _, _, _, bop, _, canGreed = GetLootRollItemInfo(rollID)
    local name, _, _, _, _, _, _, _, equipLoc, _, sell = GetInfo(link)
    if not name then return nil end
    local itemID = tonumber(link:match("item:(%d+)"))
    local out = { bop = bop and true or false, canGreed = canGreed and true or false, sell = tonumber(sell) or 0,
        gear = type(equipLoc) == "string" and equipLoc ~= "" and equipLoc ~= "INVTYPE_NON_EQUIP_IGNORE"
            and equipLoc ~= "INVTYPE_BAG" and equipLoc ~= "INVTYPE_QUIVER" }
    local keep = _G.MasterOptions_CraftersJournalKeep
    out.needed = itemID and type(keep) == "table" and type(keep.IsNeeded) == "function" and keep.IsNeeded(itemID) == true or false
    local recipe = itemID and S.CraftersJournalRecipe and S.CraftersJournalRecipe(itemID)
    out.recipe = recipe and (recipe.you and "you" or "alt") or nil
    local v = S.GearVerdict(link) -- (false: GearMatic can't say)
    if v == nil then return nil end
    if v then out.skull = v.skull end
    out.judged = v ~= false
    local pawn = _G.MasterOptions_Pawn -- (Master Options' Pawn.lua: who judges upgrades, and Pawn's word)
    if type(pawn) == "table" and type(pawn.Judge) == "function" and pawn.Judge() == "Pawn" then
        local pct = pawn.UpgradePercent(link)
        if pct == false then return nil end
        if pct then out.who, out.pct = "you", pct * 100 end
    elseif v then
        if v.upgrade then
            local best = S.CheapUpgradesBest(link)
            if best == nil then return nil end -- (CheapUpgrades not ready yet)
            out.who, out.pct = "you", type(best) == "table" and tonumber(best.pct) or nil
        elseif v.alt then
            out.who = out.bop and "bop" or "alt"
        end
    end
    -- no upgrade for the spec you play: one for another spec of yours? (GearMatic_SpecKeep: GearMatic per spec scale)
    if out.gear and not out.who then out.later = S.GearForLater(link, nil, true) end
    out.altsAsked = AltsAsked()
    local specs = _G.MasterOptions_GearMaticSpecKeeps
    if out.who ~= "you" and out.gear and type(specs) == "table" and type(specs.BestFor) == "function" then
        local best = specs.BestFor(link)[1]
        if best then out.offspec = best end
    end
    return out
end

local function Text(v)
    if not v then return "" end
    local parts = {}
    if v.who == "you" then
        parts[1] = "|cff1eff00Upgrade" .. (v.pct and (" +%.0f%%"):format(v.pct) or "") .. (v.skull and ", best in slot" or "") .. "|r"
    elseif v.skull then
        parts[1] = "|cff1eff00Best in slot|r"
    elseif v.offspec then
        parts[1] = ("|cff66ccffUpgrade for your %s spec +%.0f%%|r"):format(v.offspec.spec, v.offspec.pct)
    elseif v.who == "alt" then
        parts[1] = "|cffffd100Upgrade for an alt|r"
    elseif v.who == "bop" then
        parts[1] = "|cff9d9d9dUpgrade for an alt, but it binds to you|r"
    end
    if v.recipe == "you" then parts[#parts + 1] = "|cff66bbffRecipe you don't know|r"
    elseif v.recipe == "alt" then parts[#parts + 1] = "|cff66bbffRecipe an alt doesn't know|r" end
    if v.needed then parts[#parts + 1] = "|cff66bbffYour Crafter's Journal plans need it|r" end
    if #parts == 0 then
        if v.later then
            parts[1] = "|cff9d9d9d" .. (v.later > 0 and ("For level %d: can't be judged yet"):format(v.later) or "You can't use it yet: not judged") .. "|r"
        elseif v.gear then
            parts[1] = "|cff9d9d9dNot an upgrade" .. (v.sell > 0 and (" - sells for " .. Coins(v.sell)) or "") .. "|r"
        elseif v.sell > 0 then
            parts[1] = "|cff9d9d9dSells for " .. Coins(v.sell) .. "|r"
        end
    end
    return table.concat(parts, ", ")
end

-- Greed for you: gear none of your characters wants, which doesn't bind on pickup (opt-in); never when GearMatic
-- couldn't say (its marks turned off)
local function WantsGreed(v)
    return v ~= nil and v.judged and v.altsAsked and not v.later and v.gear and not v.who and not v.skull and not v.offspec and not v.recipe and not v.needed
        and not v.bop and v.canGreed
end

local labels = setmetatable({}, { __mode = "k" }) -- roll frame -> its line
local greeded = {} -- rollIDs rolled Greed for you (once each)
local waiting = false
-- each roll judged once while it's up (GearMatic's evaluation is the costly part; an item arriving anywhere asked for it
-- again): rollID -> its verdict; your gear changing: again
local judged = {}

local function Label(frame)
    local l = labels[frame]
    if not l then
        l = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        l:SetPoint("TOPLEFT", frame, "TOPLEFT", 60, -43) -- (under the name, above the timer bar)
        l:SetWidth(190)
        if l.SetJustifyH then l:SetJustifyH("LEFT") end
        if l.SetWordWrap then l:SetWordWrap(false) end
        labels[frame] = l
    end
    return l
end

local Refresh
local function Later()
    if waiting or not (C_Timer and C_Timer.After) then return end
    waiting = true
    C_Timer.After(1, function() waiting = false; Refresh() end)
end

local function Paint(frame)
    local id = frame.rollID
    local shown = type(frame.IsShown) ~= "function" or frame:IsShown()
    if not id or not shown then
        if labels[frame] then labels[frame]:SetText("") end
        return
    end
    local v = judged[id]
    if not v then
        v = Verdict(id)
        judged[id] = v
        if not v then Later() end
    end
    Label(frame):SetText(Text(v))
    if v and AutoGreedOn() and WantsGreed(v) and not greeded[id] and type(RollOnLoot) == "function" then
        greeded[id] = true
        RollOnLoot(id, GREED)
        local _, link = GetInfo(GetLootRollItemLink(id))
        print("|cff4da6ffMaster Options|r: Greed on " .. (link or "an item") .. " - none of your characters wants it.")
    end
end

local hooked = setmetatable({}, { __mode = "k" })
function Refresh()
    local up = {}
    for i = 1, MAX_FRAMES do
        local frame = _G["GroupLootFrame" .. i]
        if type(frame) == "table" then
            if frame.rollID and (type(frame.IsShown) ~= "function" or frame:IsShown()) then up[frame.rollID] = true end
            if not hooked[frame] and type(frame.HookScript) == "function" then
                hooked[frame] = true
                frame:HookScript("OnShow", function(self) Check("marking a loot roll", pcall(Paint, self)) end)
            end
            Check("marking a loot roll", pcall(Paint, frame))
        end
    end
    for id in pairs(judged) do if not up[id] then judged[id] = nil end end -- (rolls that are over)
end

if type(_G.GroupLootFrame_OpenNewFrame) == "function" then
    hooksecurefunc("GroupLootFrame_OpenNewFrame", function() Refresh() end)
end
local f = CreateFrame("Frame")
for _, e in ipairs({ "START_LOOT_ROLL", "GET_ITEM_INFO_RECEIVED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_ENTERING_WORLD" }) do
    f:RegisterEvent(e)
end
f:SetScript("OnEvent", function(_, event)
    if event == "GET_ITEM_INFO_RECEIVED" and not waiting then return end -- (thousands in a scan: only with a roll waiting)
    if event == "PLAYER_EQUIPMENT_CHANGED" then judged = {} end
    if event == "START_LOOT_ROLL" and C_Timer and C_Timer.After then
        C_Timer.After(0, Refresh) -- (after the game has filled the frame)
    else
        Refresh()
    end
end)

MasterOptions_LootRolls = { -- (for the tests)
    Verdict = Verdict, Text = Text, Refresh = Refresh, WantsGreed = WantsGreed,
    Label = function(frame) return labels[frame] and labels[frame]:GetText() end,
}

end)
