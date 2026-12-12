-- Master Options module: runs when CheapUpgrades and GearMatic are loaded.
MasterOptions_Module("CheapUpgrades_GearMatic", { "CheapUpgrades", "GearMatic" }, function(ADDON)

-- CheapUpgrades <- GearMatic's stat weights.
--
-- CheapUpgrades values items with its own weights, Pawn's scale, or a weights profile of yours. This gives it a
-- profile named "GearMatic" for every spec of your class, made from the weights GearMatic itself uses for that
-- spec (ScaleImport.GetScalesForClass: its spec lines, the same as its tooltip's rows; a scale imported into GearMatic
-- only while GearMatic scores with imports - on its own weights, its spec logic's line for that spec), and uses it - so
-- CheapUpgrades' "+23%" and the auction house upgrades follow GearMatic. Kept up to date at login, on level-up
-- and on talent changes. GearMatic's weights alone carry no procs, set bonuses or caps, so its own verdicts can
-- still differ a little.
--
-- Converted to CheapUpgrades' units: GearMatic weighs crit, hit, haste, expertise, dodge, parry and block per
-- rating point, CheapUpgrades per 1% (WoW Forever's table, as CheapUpgrades' Scoring.lua uses it: 1% = 14 crit,
-- 10 hit, haste or expertise, 12 dodge, 15 parry, 5 block rating). Spell power and spell damage are one stat
-- there (the larger value, never added). Stats it has no line for (weapon skill, armor penetration) are left
-- out. Shown against the spec's largest main stat (a rogue's Agility). Counted with CheapUpgrades' hit and expertise
-- caps, as its built-in weights are - GearMatic's are below the caps the same way; but not made smaller again while
-- you level (Unlevel, below): GearMatic's weights are for your level already.
--
-- While GearMatic itself scores with Pawn's scale (Master Options' "GearMatic stat weights: Pawn"), this stands
-- aside: CheapUpgrades then follows Pawn too (its "use Pawn's weights"), so both still agree.
-- A profile of your own chosen for a spec in CheapUpgrades stays in use there. With this module off, a spec on
-- "GearMatic" goes back to CheapUpgrades' own weights (MasterOptions.lua, at login).
-- It also answers CheapUpgrades' "Which spec do you play?" box from GearMatic's spec (below).

local PROFILE = "GearMatic"

local Report = MasterOptions_Shared.ErrorReporters(ADDON) -- (caught errors to /mo > Problems)

-- GearMatic stat -> CheapUpgrades stat, and how many rating points make 1% (nil: the same unit)
local STAT = {
    strength = { "STRENGTH" }, agility = { "AGILITY" }, stamina = { "STAMINA" }, intellect = { "INTELLECT" },
    spirit = { "SPIRIT" }, armor = { "ARMOR" },
    attackpower = { "ATTACK_POWER" }, ap = { "ATTACK_POWER" },
    feralattackpower = { "FERAL_ATTACK_POWER" }, feralap = { "FERAL_ATTACK_POWER" },
    rangedattackpower = { "RANGED_ATTACK_POWER" }, rap = { "RANGED_ATTACK_POWER" },
    critrating = { "CRIT", 14 }, hitrating = { "HIT", 10 }, hasterating = { "HASTE", 10 },
    expertiserating = { "EXPERTISE", 10 }, dodgerating = { "DODGE", 12 }, parryrating = { "PARRY", 15 },
    blockrating = { "BLOCK", 5 }, defenserating = { "DEFENSE" }, blockvalue = { "BLOCK_VALUE" },
    spellpower = { "SPELL_POWER" }, spelldamage = { "SPELL_POWER" }, healing = { "HEALING" },
    mp5 = { "MP5" }, hp5 = { "HP5" }, health = { "HEALTH" }, mana = { "MANA" },
    spellpenetration = { "SPELL_PENETRATION" },
    arcanespelldamage = { "ARCANE_DAMAGE_DONE" }, firespelldamage = { "FIRE_DAMAGE_DONE" },
    frostspelldamage = { "FROST_DAMAGE_DONE" }, holyspelldamage = { "HOLY_DAMAGE_DONE" },
    naturespelldamage = { "NATURE_DAMAGE_DONE" }, shadowspelldamage = { "SHADOW_DAMAGE_DONE" },
    dps = { "DPS" }, meleedps = { "DPS" }, offhanddps = { "OFFHAND_DPS" },
    rangeddps = { "RANGED_DPS" }, wanddps = { "RANGED_DPS" },
}
-- the stat a profile is shown against (1.0): the first one the spec weighs
local MAIN = { "STRENGTH", "AGILITY", "SPELL_POWER", "HEALING", "STAMINA", "INTELLECT" }

-- GearMatic's spec (its token, lower case, no spaces or _) -> CheapUpgrades' spec keys, per class
local SPECS = MasterOptions_Shared.GM_TO_CU_SPECS

-- GearMatic weights -> CheapUpgrades weights (nil when nothing usable)
local function Convert(gw, known)
    local out = {}
    for k, v in pairs(gw) do
        local m = type(k) == "string" and type(v) == "number" and v == v and STAT[k:lower()]
        if m and (not known or known[m[1]]) then
            local value = v * (m[2] or 1)
            if out[m[1]] == nil or value > out[m[1]] then out[m[1]] = value end -- (two names, one stat: the larger)
        end
    end
    local main
    for _, s in ipairs(MAIN) do -- (the largest: a rogue's Agility, not the Strength it also weighs)
        if (out[s] or 0) > (main or 0) and (s ~= "STAMINA" or not main) then main = out[s] end
    end
    if not main then return nil end
    local any = false
    for s, v in pairs(out) do
        v = v / main
        out[s] = math.floor(v * 10000 + 0.5) / 10000
        if out[s] ~= 0 then any = true end
    end
    return any and out or nil
end

-- CheapUpgrades counts a stat for less while you level (Scoring.LevelWeight: hit, crit and the other percent stats x
-- level/60, Agility's crit share too); GearMatic's weights are for your level already. So each weight is set to what,
-- after CheapUpgrades' level rules, comes back to GearMatic's (player report 2026-12-12: at 47 a ring with 0.4% hit
-- was GearMatic's -7% and CheapUpgrades' +4%). The rules are affine in a stat's own weight: two tries solve it.
-- Without CheapUpgrades' Scoring functions: as they are.
local function Unlevel(w, class, specKey)
    local cu = _G.CheapUpgrades
    local sc = cu and cu.Scoring
    local level = UnitLevel and UnitLevel("player") or 60
    if not (sc and type(sc.LevelWeight) == "function" and type(sc.LevelFactor) == "function"
        and type(sc.AddLevelKeys) == "function") or (level or 60) >= 60 then return w end
    local factor = sc.LevelFactor(level)
    local function Eff(stat, v)
        local c = {}
        for k, x in pairs(w) do c[k] = x end
        c[stat] = v
        c = sc.AddLevelKeys(c, class, specKey)
        local ok, e = pcall(sc.LevelWeight, c, stat, factor, level)
        return ok and type(e) == "number" and e or nil
    end
    local out = {}
    for stat, want in pairs(w) do
        out[stat] = want
        if want > 0 then
            local e1, e2 = Eff(stat, want), Eff(stat, want * 2)
            local slope = e1 and e2 and (e2 - e1) / want
            if slope and slope > 1e-6 and math.abs(e1 - want) > 1e-6 then
                out[stat] = math.floor((want + (want - e1) / slope) * 10000 + 0.5) / 10000
            end
        end
    end
    return out
end

local Token = MasterOptions_Shared.GearMaticSpecToken

-- GearMatic's own weights for every spec of the class, as its spec lines build them (SpecLogicWeights.BuildForChar,
-- the tokens ResolveSpecToken gives, your ladder variant) - asked directly: in GetScalesForClass a scale imported
-- into GearMatic for a spec takes that spec's line, and its own weights for the spec aren't listed at all
local function OwnSpecLines(gm, si, key, class)
    local slw = type(gm.SpecLogicWeights) == "table" and gm.SpecLogicWeights
    if not (slw and type(slw.BuildForChar) == "function" and type(gm.ResolveSpecToken) == "function") then return {} end
    local flavor = gm.Compat and gm.Compat.Flavor or "forever"
    local out = {}
    for idx = 1, 5 do
        local tokens = {}
        local tok = gm.ResolveSpecToken(flavor, class, idx)
        if tok then tokens[1] = tok
        else
            for _, role in ipairs({ "dps", "tank" }) do
                local r = gm.ResolveSpecToken(flavor, class, idx, role)
                if r then tokens[#tokens + 1] = r end
            end
        end
        for _, t in ipairs(tokens) do
            local choice = type(si.GetLadderVariant) == "function" and si.GetLadderVariant(key, class .. "_" .. t) or nil
            local ok, w = pcall(slw.BuildForChar, flavor, class, t, nil, choice)
            if ok and type(w) == "table" and next(w) then out[#out + 1] = { specToken = t, weights = w } end
        end
    end
    return out
end

-- CheapUpgrades spec key -> the weights GearMatic scores that spec with: a scale imported into GearMatic for it
-- while GearMatic uses imports (not "built-in" chosen), else GearMatic's own spec line
local function GearMaticWeights(class)
    local gm = _G.GearMatic
    local si, c = gm and gm.ScaleImport, gm and gm.Compat
    if not (si and type(si.GetScalesForClass) == "function" and c and type(c.CurrentCharKey) == "function") then return nil end
    local key = c.CurrentCharKey()
    if not key then return nil end
    local map = SPECS[class]
    if not map then return nil end
    local builtin = type(si.IsBuiltinChosen) == "function" and si.IsBuiltinChosen(key) or false
    local out = {}
    local function Take(scale)
        if type(scale) ~= "table" or type(scale.weights) ~= "table" then return end
        for _, specKey in ipairs(map[Token(scale) or ""] or {}) do
            if not out[specKey] then out[specKey] = scale.weights end
        end
    end
    for _, scale in ipairs(si.GetScalesForClass(key) or {}) do
        if type(scale) == "table" and (scale.speclogic or scale.bundled or not builtin) then Take(scale) end
    end
    for _, scale in ipairs(OwnSpecLines(gm, si, key, class)) do Take(scale) end -- (specs an ignored import hid)
    return out
end

local function Same(a, b)
    for k, v in pairs(a) do if b[k] ~= v then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

-- Brings every spec's "GearMatic" profile up to date and uses it where you haven't picked one of your own.
-- Returns how many profiles changed.
local function Sync()
    local cu = _G.CheapUpgrades
    local P = cu and cu.Profiles
    if not (P and type(P.Get) == "function" and type(P.Create) == "function" and type(P.SetActive) == "function"
        and type(cu.GetClass) == "function" and cu.chardb and cu.db) then return 0 end
    -- GearMatic on Pawn's scale: let go, so CheapUpgrades' Pawn setting applies
    local si = _G.GearMatic and _G.GearMatic.ScaleImport
    local onPawn = si and type(si.PawnLiveScaleName) == "function" and select(2, pcall(si.PawnLiveScaleName)) or nil
    if type(onPawn) == "string" then
        local released = 0
        for specKey, name in pairs(cu.chardb.profile or {}) do
            if name == PROFILE then cu.chardb.profile[specKey] = nil; released = released + 1 end
        end
        if released > 0 and type(cu.Evaluate) == "function" then pcall(cu.Evaluate, cu) end
        return released
    end
    local class = cu:GetClass()
    local known = type(P.Known) == "function" and P.Known() or nil
    local weights = GearMaticWeights(class)
    if not weights then return 0 end
    local changed = 0
    for specKey, gw in pairs(weights) do
        local w = Convert(gw, known)
        if w then
            w = Unlevel(w, class, specKey)
            local p = P:Get(class, specKey, PROFILE)
            if not p then
                P:Create(specKey, PROFILE, w, class)
                changed = changed + 1
            elseif not Same(p.weights or {}, w) then
                p.weights = w
                changed = changed + 1
            end
            local chosen = cu.chardb.profile and cu.chardb.profile[specKey]
            if chosen == nil then
                P:SetActive(specKey, PROFILE)
                changed = changed + 1
            end
        end
    end
    if changed > 0 and type(cu.Evaluate) == "function" then pcall(cu.Evaluate, cu) end
    return changed
end

--------------------------------------------------------------------------------
-- CheapUpgrades' spec <- GearMatic's (Upgrades > "CheapUpgrades follows GearMatic's spec", MasterOptionsDB.cuFollowSpec)
-- CheapUpgrades asks every new character "Which spec do you play?" (its welcome box, Options:MaybeAskSpec, 3 s
-- after login). GearMatic already knows: your Main spec pick, else the talent tree you put points in (its
-- ScaleImport.IsCurrentSpecScale, which tells Feral cat from bear). So CheapUpgrades' spec is set to GearMatic's
-- and its box isn't shown; it follows GearMatic's changes (talents, a new Main spec pick). A spec you then pick in
-- CheapUpgrades yourself stays yours (Master Options only moves the spec it set). Before GearMatic knows (no talent
-- points, no pick) CheapUpgrades uses its own first spec until it does. /cu welcome still asks.
--------------------------------------------------------------------------------
local function FollowOn() return not (MasterOptionsDB and MasterOptionsDB.cuFollowSpec == false) end

-- CheapUpgrades' spec key for the spec GearMatic scores this character as, or nil while GearMatic doesn't know
local function GearMaticSpec(class)
    local gm = _G.GearMatic
    local si, c = gm and gm.ScaleImport, gm and gm.Compat
    if not (si and type(si.GetScalesForClass) == "function" and type(si.IsCurrentSpecScale) == "function"
        and c and type(c.CurrentCharKey) == "function") then return nil end
    local key = c.CurrentCharKey()
    local map = key and SPECS[class]
    if not map then return nil end
    for _, scale in ipairs(si.GetScalesForClass(key) or {}) do
        if type(scale) == "table" and si.IsCurrentSpecScale(scale) then
            local keys = map[Token(scale) or ""]
            if keys then return keys[1] end
        end
    end
    return nil
end

-- the spec Master Options last set in CheapUpgrades, per character (to tell it from one you picked there)
local function SetStore()
    MasterOptionsDB = MasterOptionsDB or {}
    MasterOptionsDB.cuSpecSet = MasterOptionsDB.cuSpecSet or {}
    return MasterOptionsDB.cuSpecSet
end

-- Returns true when CheapUpgrades' spec changed.
local function FollowSpec()
    local cu = _G.CheapUpgrades
    if not (FollowOn() and cu and type(cu.GetClass) == "function" and type(cu.chardb) == "table") then return false end
    local gm = _G.GearMatic
    local charKey = gm and gm.Compat and type(gm.Compat.CurrentCharKey) == "function" and gm.Compat.CurrentCharKey()
    if not charKey then return false end
    local want = GearMaticSpec(cu:GetClass())
    if not want then return false end
    local store, chardb = SetStore(), cu.chardb
    local ours = store[charKey]
    -- yours: a spec picked in CheapUpgrades after Master Options set one
    -- (not the off-spec Master Options ticked beside it: CheapUpgrades goes to its first ticked spec by itself, after
    -- another was looked at in the auction house)
    MasterOptionsDB.cuOffSet = type(MasterOptionsDB.cuOffSet) == "table" and MasterOptionsDB.cuOffSet or {}
    local offSet = MasterOptionsDB.cuOffSet
    if ours and chardb.spec and chardb.spec ~= ours and chardb.spec ~= offSet[charKey] then return false end
    chardb.specAsked = true
    store[charKey] = want
    -- an off-spec (/mo > Upgrades > Your off-spec: picked, or your other talent set's): exactly that and this spec
    -- ticked, a third one not
    MasterOptions_Shared.RecordSetSpec(want)
    local off = MasterOptions_Shared.OffSpec()
    offSet[charKey] = off
    if off and off ~= want then
        local changed = MasterOptions_Shared.WatchMainAndOffSpec(chardb, want)
        if not changed and chardb.spec == want then return false end
    else
        local watch = type(chardb.watchSpecs) == "table" and chardb.watchSpecs or {}
        if chardb.spec == want and watch[want] then return false end
        if ours and ours ~= want then watch[ours] = nil end
        watch[want] = true
        chardb.watchSpecs = watch
    end
    chardb.spec = want
    if type(cu.Evaluate) == "function" then pcall(cu.Evaluate, cu) end
    if cu.Options and type(cu.Options.Load) == "function" then pcall(cu.Options.Load, cu.Options) end
    return true
end

-- CheapUpgrades' welcome box: answered from GearMatic instead (left to ask only when this is off)
local opts = _G.CheapUpgrades and _G.CheapUpgrades.Options
if type(opts) == "table" and type(opts.MaybeAskSpec) == "function" then
    local ask = opts.MaybeAskSpec
    opts.MaybeAskSpec = function(self, ...)
        if FollowOn() and _G.CheapUpgrades and type(_G.CheapUpgrades.chardb) == "table" then
            local ok, err = pcall(FollowSpec)
            if not ok then Report("setting CheapUpgrades' spec from GearMatic", err) end
            _G.CheapUpgrades.chardb.specAsked = true -- (GearMatic not sure yet: its own first spec until it is)
            return
        end
        return ask(self, ...)
    end
end

local SyncSoon = MasterOptions_Shared.Debounce(function()
    local ok, err = pcall(Sync)
    if not ok then Report("giving CheapUpgrades GearMatic's weights", err) end
    ok, err = pcall(FollowSpec)
    if not ok then Report("setting CheapUpgrades' spec from GearMatic", err) end
end, 1)

-- GearMatic's spec or weights changed: a Main spec picked (its question or its settings - those call their own copy of
-- SetMainSpec, so it's InvalidateSpecLogicCache, which every pick ends in), the hit cap met or lost. Before 6.21.0's
-- settings it was SetMainSpec alone. (Sync changes nothing when the weights are the same.)
local si = _G.GearMatic and _G.GearMatic.ScaleImport
if type(si) == "table" and type(si.InvalidateSpecLogicCache) == "function" and hooksecurefunc then
    hooksecurefunc(si, "InvalidateSpecLogicCache", function() SyncSoon(1) end)
elseif type(si) == "table" and type(si.SetMainSpec) == "function" then
    local set = si.SetMainSpec
    si.SetMainSpec = function(...)
        local r = set(...)
        SyncSoon(1)
        return r
    end
end

local f = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_LEVEL_UP", "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED",
    "ACTIVE_TALENT_GROUP_CHANGED" }) do
    pcall(f.RegisterEvent, f, e)
end
f:SetScript("OnEvent", function(_, event)
    SyncSoon(event == "PLAYER_LOGIN" and 4 or 1) -- (login: after GearMatic and CheapUpgrades have set up)
    -- (the other talent set: looked at again, should GearMatic still have had the old one's spec)
    if event == "ACTIVE_TALENT_GROUP_CHANGED" then C_Timer.After(4, function() SyncSoon(0) end) end
end)

MasterOptions_CheapUpgradesGearMatic = { FollowSpec = function() return pcall(FollowSpec) end }

end)
