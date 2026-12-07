-- Master Options module: runs when GearMatic is loaded.
MasterOptions_Module("GearMatic_SpecKeep", { "GearMatic" }, function(ADDON)

-- GearMatic -> off-spec gear kept (selling, deleting), with or without Pawn.
--
-- GearMatic's bag verdict (upgrade chevron, best-in-slot skull) and its sell pass look at the spec you play
-- now only, so a piece that is your best for another spec - an off-spec weapon, a tank set in the bags - is
-- nothing to it. Pawn covered that (best / second-best per scale, MasterOptions_PawnKeeps), but only with Pawn
-- installed. This asks GearMatic itself: for every spec scale of your class (ScaleImport.GetScalesForClass),
-- is the item your best or second-best in its slot among what you own (Scoring2.BestItems, the same pools
-- behind its tooltip's "best" / "2nd best" lines)? Then it stays.
--
-- Leftovers from levelling: at max level an item that doesn't need max level never counts (GearMatic's own
-- band for those lines, BestItems.BadgeLevelBandPasses), or a level 40 mace would be kept forever.
--
-- Used through Master Options' MasterOptions_GearKeeps (DeleteCheapestItem_Protect and
-- GearMatic_SellGuard, which GearMatic's own sell pass asks through its sell guard). GearMatic is only read.

local Report = MasterOptions_Shared.ErrorReporters(ADDON) -- (caught errors to /mo > Problems)

local InstantInfo = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant

-- what's needed from GearMatic, or nil
local function Parts()
    local gm = _G.GearMatic
    if type(gm) ~= "table" then return nil end
    local si, bi, c = gm.ScaleImport, gm.Scoring2 and gm.Scoring2.BestItems, gm.Compat
    if not (si and type(si.GetScalesForClass) == "function" and bi and type(bi.IsItemBestOrSecondBest) == "function"
        and c and type(c.CurrentCharKey) == "function") then return nil end
    return si, bi, c
end

-- this character's spec scales (one per spec), or nil
local function Scales(si, c)
    local okK, key = pcall(c.CurrentCharKey)
    if not (okK and key) then return nil end
    local okS, list = pcall(si.GetScalesForClass, key)
    if not okS or type(list) ~= "table" or #list == 0 then return nil end
    return list
end

local function KeepsOne(bi, scales, link)
    if type(link) ~= "string" then return false end
    local equipLoc = InstantInfo and select(4, InstantInfo(link))
    if type(equipLoc) ~= "string" or equipLoc == "" or equipLoc == "INVTYPE_NON_EQUIP_IGNORE" then return false end
    if type(bi.BadgeLevelBandPasses) == "function" then
        local okB, passes = pcall(bi.BadgeLevelBandPasses, link)
        if okB and passes == false then return false end
    end
    -- best for a spec: kept. Second best isn't: GearMatic ranks only what you own, so a spare pair of gloves 45%
    -- worse than the ones you wear is "second best" just for being the only other pair. (A bag piece that beats
    -- something you wear is an upgrade - kept by that rule.)
    for _, scale in ipairs(scales) do
        if type(bi.GetRank) == "function" then
            local ok, rank = pcall(bi.GetRank, scale, equipLoc, link, true)
            if ok and rank == "best" then return true end
        else
            local ok, best = pcall(bi.IsItemBestOrSecondBest, scale, equipLoc, link, true)
            if ok and best then return true end
        end
    end
    return false
end

-- links: a list of item links -> { [link] = true } for each one GearMatic rates best or 2nd best for a spec
local function KeepsMany(links)
    local out = {}
    local si, bi, c = Parts()
    if not si then return out end
    local scales = Scales(si, c)
    if not scales then return out end
    for _, link in ipairs(links) do
        local ok, keep = pcall(KeepsOne, bi, scales, link)
        if not ok then Report("GearMatic's best items per spec", keep)
        elseif keep then out[link] = true end
    end
    return out
end

-- a scale's spec as a name to show: "Holy", "Beast Mastery" (its spec key without the class, else its name)
local function SpecLabel(scale)
    local s = type(scale.spec) == "string" and scale.spec:gsub("^%u+_", "") or nil
    if s and s ~= "" then return (s:gsub("(%l)(%u)", "%1 %2"):gsub("_", " ")) end
    return type(scale.name) == "string" and scale.name or "another spec"
end

-- the specs other than the one you play that an item (one you don't own yet too: a loot roll's) is an upgrade for,
-- biggest first: { { spec = "Holy", pct = 12 }, ... } (empty: none). GearMatic's own evaluation per spec scale
-- (Scoring2.EvaluateAgainstScale against what you own, as its alt rows ask it), counted as they count: at least +1%,
-- not an armor-only difference, gear you can wear now. With an off-spec picked (/mo > Upgrades > Your off-spec) only that spec is asked.
local function BestFor(link)
    local out = {}
    local gm = _G.GearMatic
    local si, _, c = Parts()
    local s2 = si and gm.Scoring2
    if not (s2 and type(s2.EvaluateAgainstScale) == "function" and type(gm.DisplayUpgradePct) == "function")
        or type(link) ~= "string" then return out end
    -- (EvaluateAgainstScale scores whatever it's given: plate for a rogue, a weapon type not learned, too high a level)
    if type(c.CanWearItem) == "function" then
        local okW, wear = pcall(c.CanWearItem, link)
        if not (okW and wear) then return out end
    end
    local scales = Scales(si, c)
    local equipLoc = InstantInfo and select(4, InstantInfo(link))
    if not scales or type(equipLoc) ~= "string" or equipLoc == "" or equipLoc == "INVTYPE_NON_EQUIP_IGNORE" then return out end
    local okK, key = pcall(c.CurrentCharKey)
    local db = _G.GearMaticDB
    local data = okK and key and type(db) == "table" and type(db.chars) == "table" and db.chars[key]
    if type(data) ~= "table" then return out end
    local okA, active = pcall(si.GetActiveSpecIndex)
    active = okA and tonumber(active) or nil
    local off = MasterOptions_Shared.OffSpec() -- (an off-spec picked: only it, not a third spec)
    for _, scale in ipairs(scales) do
        if not (active and tonumber(scale.specID) == active)
            and (not off or MasterOptions_Shared.GearMaticScaleIs(scale, off)) then
            local ok, eval = pcall(s2.EvaluateAgainstScale, key, data, link, equipLoc, scale, true)
            if ok and type(eval) == "table" and not eval.armorOnly then
                local okP, pct = pcall(gm.DisplayUpgradePct, eval)
                if okP and tonumber(pct) and pct >= 1 then out[#out + 1] = { spec = SpecLabel(scale), pct = pct } end
            end
        end
    end
    table.sort(out, function(a, b) return a.pct > b.pct end)
    return out
end

MasterOptions_GearMaticSpecKeeps = {
    Keeps = function(link) return KeepsMany({ link })[link] == true end,
    KeepsMany = KeepsMany,
    BestFor = function(link)
        local ok, list = pcall(BestFor, link)
        if not ok then Report("GearMatic's best items per spec", list); return {} end
        return list
    end,
}
end)
