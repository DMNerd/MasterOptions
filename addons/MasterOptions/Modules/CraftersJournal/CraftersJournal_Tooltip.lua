-- Master Options module: runs when Crafter's Journal is loaded.
MasterOptions_Module("CraftersJournal_Tooltip", { "CraftersJournal" }, function(ADDON)

-- Crafter's Journal's word on an item, in its tooltip (bags, the auction house, links): it shows these only in its
-- own window. Under a "Crafter's Journal" heading, only the lines that have something to say:
--   * "Your Tailoring route needs 12 (you carry 5, 20 in the bank)" - what the routes you started and your shopping
--     lists need (CraftersJournal_Keep's reading of them), and what you have of it: in your bags, and in your bank
--     and the account bank as Syndicator (Baganator's) last saw them - known away from the bank too
--   * for what you carry, what its Inventory tab says to do with it: sell on the auction house (how many, net each),
--     sell to a vendor, disenchant (worth more than selling), kept, or never sold
--   * "A Tailoring recipe you don't know yet" (and whether your skill is high enough), "Not known by <alts>" - a
--     recipe scroll, pattern or plans one of your characters with that profession is missing
--   * "Disenchants into about 1g 20s" - its disenchant value at its last scan's prices, and the Enchanting skill
--     it takes when you haven't got it
-- Nothing is said in a fight.

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON) -- (caught errors to /mo > Problems)

local HEAD = "|cffd9a066Crafter's Journal|r"
local function Money(c) return S.Money(c or 0) end

local function Scan(cj)
    local scans = type(cj.db) == "table" and cj.db.scans
    if type(scans) ~= "table" or type(cj.RealmKey) ~= "function" then return nil end
    local ok, key = pcall(cj.RealmKey, cj)
    return ok and scans[key] or nil
end

local function Carried(itemID)
    local count = (C_Item and C_Item.GetItemCount) or GetItemCount
    return count and count(itemID, false) or 0
end

-- how many are in this character's bank (and the account bank): Syndicator's record (Baganator's own data, kept
-- between sessions, so it's known away from the bank too); without it, the game's count with the bank
local function InBank(itemID)
    local api = _G.Syndicator and _G.Syndicator.API
    if type(api) == "table" and type(api.GetInventoryInfoByItemID) == "function" and type(api.GetCurrentCharacter) == "function" then
        local ok, info = pcall(api.GetInventoryInfoByItemID, itemID, true, false)
        local okC, me = pcall(api.GetCurrentCharacter)
        if ok and okC and type(info) == "table" and me then
            local n = 0
            for _, c in ipairs(type(info.characters) == "table" and info.characters or {}) do
                local full = tostring(c.character) .. ((c.realmNormalized or "") ~= "" and ("-" .. c.realmNormalized) or "")
                if full == me then n = n + (tonumber(c.bank) or 0) end
            end
            return n + (type(info.warband) == "table" and tonumber(info.warband[1]) or 0)
        end
    end
    local count = (C_Item and C_Item.GetItemCount) or GetItemCount
    if not count then return 0 end
    local ok, all = pcall(count, itemID, true, false, true, true)
    return ok and math.max(0, (all or 0) - Carried(itemID)) or 0
end

-- "(you carry 5)", "(you carry 5, 20 in the bank)"
local function Have(itemID)
    local bank = InBank(itemID)
    if bank > 0 then return ("(you carry %d, %d in the bank)"):format(Carried(itemID), bank) end
    return ("(you carry %d)"):format(Carried(itemID))
end

-- the lines for an item (for the tests too)
local function Lines(itemID)
    local cj = S.CraftersJournal()
    if not cj or not itemID then return {} end
    local out = {}
    -- what your plans need
    local keep = _G.MasterOptions_CraftersJournalKeep
    local need = keep and keep.Need(itemID) or 0
    if need > 0 then
        local why = keep.Why(itemID) or "your plans"
        why = why:gsub("^your (%a+) route in Crafter's Journal", "your %1 route")
        out[#out + 1] = { ("%s%s needs %d %s"):format(why:sub(1, 1):upper(), why:sub(2), need, Have(itemID)), 1, 1, 1 }
    end
    -- a recipe one of your characters doesn't know yet
    local recipe = S.CraftersJournalRecipe(itemID)
    if recipe then
        if recipe.you then
            out[#out + 1] = recipe.learnNow and { ("A %s recipe you don't know yet"):format(recipe.prof), 0.25, 1, 0.25 }
                or { ("A %s recipe you don't know yet - your skill is too low for it"):format(recipe.prof), 1, 0.5, 0.25 }
        end
        if #recipe.alts > 0 then
            out[#out + 1] = { ("Not known by %s (%s)"):format(table.concat(recipe.alts, ", "), recipe.prof), 0.6, 0.8, 1 }
        end
    end
    -- what to do with what you carry
    local bags = S.CraftersJournalBags()
    local e = bags and bags[itemID]
    local verdict = S.CraftersJournalVerdict(e)
    local shownDE = false
    if verdict == "never" then
        out[#out + 1] = { "Never sold (your mark)", 0.6, 0.6, 0.6 }
    elseif verdict == "keep" and e.keptFishing and not e.keptForPlans then
        out[#out + 1] = { "Kept - " .. e.keptFishing, 0.25, 1, 0.25 }
    elseif verdict == "keep" and e.keptFood and not e.keptForPlans then
        local kf = _G.MasterOptions_KeepFood
        local what = "your best " .. (kf and kf.Kind and kf.Kind(itemID) or "food")
        out[#out + 1] = { ((e.count or 0) > (e.keep or 0)) and ("Keep %d - %s; the other %d can go"):format(e.keep, what, e.count - e.keep)
            or ("Kept - " .. what), 0.25, 1, 0.25 }
    elseif verdict == "keep" and e.keptRecipe and not e.keptForPlans and not e.keptFood then
        local kr = _G.MasterOptions_KeepRecipes
        local what = kr and kr.Why(itemID) or "a recipe one of your characters doesn't know yet"
        out[#out + 1] = { ((e.count or 0) > (e.keep or 0)) and ("Keep %d - %s; the other %d can go"):format(e.keep, what, e.count - e.keep)
            or ("Kept - " .. what), 0.25, 1, 0.25 }
    elseif verdict == "keep" and (e.count or 0) > (e.keep or 0) then
        out[#out + 1] = { ("Keep %d for your routes - the other %d can go"):format(e.keep, e.count - e.keep), 0.25, 1, 0.25 }
    elseif verdict == "keep" then
        out[#out + 1] = { "Kept for your routes", 0.25, 1, 0.25 }
    elseif verdict == "disenchant" then
        out[#out + 1] = { ("Disenchant it: about %s, more than selling it"):format(Money(e.de.value)), 0.6, 0.6, 1 }
        shownDE = true
    elseif verdict == "auction" then
        local n = (e.ahN or 0) + (e.ahLater or 0)
        out[#out + 1] = { ("Sell on the auction house: %d at %s each after the cut"):format(n, Money(e.ahUnit)), 1, 0.82, 0 }
        if e.aucOverrule then -- (Auctionator's price overruled Crafter's Journal's "vendor": Shared.lua)
            out[#out + 1] = { ("Auctionator's price - a vendor pays only %s each"):format(Money(e.vendorUnit or 0)), 0.7, 0.7, 0.7 }
        end
    elseif verdict == "vendor" then
        out[#out + 1] = { ("Sell to a vendor: %d for %s"):format(e.vendorN, Money((e.vendorUnit or 0) * e.vendorN)), 1, 1, 1 }
    end
    -- what it disenchants into
    local de = cj.Disenchant
    if not shownDE and type(de) == "table" and type(de.Value) == "function" then
        local ok, v = pcall(de.Value, de, itemID, Scan(cj))
        if ok and type(v) == "table" and (v.value or 0) > 0 then
            local line = ("Disenchants into about %s"):format(Money(v.value))
            if v.partial then line = line .. " (some materials unpriced)" end
            local okC, can = false, true
            if type(de.CanDisenchant) == "function" and v.skill then okC, can = pcall(de.CanDisenchant, de, v.skill) end
            if okC and can == false then line = line .. (" - needs Enchanting %d"):format(v.skill) end
            out[#out + 1] = { line, 0.7, 0.7, 0.7 }
        end
    end
    return out
end

local function ItemID(tooltip, data)
    if type(data) == "table" and type(data.id) == "number" then return data.id end
    local link
    if tooltip.GetItem then link = select(2, tooltip:GetItem()) end
    if not link then return nil end
    local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    return instant and instant(link) or tonumber(link:match("item:(%d+)"))
end

-- the game fills a hovered bag item's tooltip again five times a second: the same item's lines kept for a second
-- (your bags or a scan changing: worked out at once)
local KEEP_FOR = 1
local lastID, lastLines, lastAt
S.OnCraftersJournalBagsChanged(function() lastID = nil end)
local function LinesKept(id)
    local now = GetTime and GetTime() or 0
    if id == lastID and now > 0 and now - lastAt < KEEP_FOR then return lastLines end
    lastID = nil -- (an error below: nothing kept)
    local lines = Lines(id)
    lastID, lastLines, lastAt = id, lines, now
    return lines
end

local function OnItem(tooltip, data)
    if InCombatLockdown and InCombatLockdown() then return end
    local id = ItemID(tooltip, data)
    if not id then return end
    local ok, lines = pcall(LinesKept, id)
    if not ok then return Check("Crafter's Journal's tooltip lines", false, lines) end
    if #lines == 0 then return end
    tooltip:AddLine(HEAD)
    for _, l in ipairs(lines) do tooltip:AddLine(l[1], l[2], l[3], l[4], true) end
    tooltip:Show()
end

if TooltipDataProcessor and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
        if tooltip == GameTooltip or tooltip == ItemRefTooltip then OnItem(tooltip, data) end
    end)
else
    for _, tt in ipairs({ GameTooltip, ItemRefTooltip }) do
        if tt and tt.HookScript then tt:HookScript("OnTooltipSetItem", function(self) OnItem(self) end) end
    end
end

MasterOptions_CraftersJournalTooltip = { Lines = Lines } -- (for the tests)
end)
