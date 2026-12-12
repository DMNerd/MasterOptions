-- Master Options module: needs no other addon to run; GearMatic or CheapUpgrades says which spec you are.
MasterOptions_Module("TrainerSpells", {}, function(ADDON)

-- The spells your spec uses, marked in the class trainer's window: a gold star on the icon of a spell especially for you (your
-- spec's own, or one your talents use), a silver one on what the whole class wants, a blue one for your off-spec only; its tooltip
-- says so too. Every rank of it. Not on what you know already, nor on a spell you told What's Training to ignore.
-- The lists: what the WoW Forever guides of Method (rotation and levelling pages, patch 1.60.1, November and December 2026) have
-- each spec use; Discipline: Warcraft Tavern's levelling guide. And what any of the class wants besides (armour, resurrection, cures,
-- an interrupt). No star doesn't mean useless: just not one of these.
-- A spell is its first rank at the trainer (the names are for reading: the IDs count); the other ranks are found by the name the game
-- gives it, in any language. The game fills every row through ClassTrainerFrame_InitServiceButton: hooked, nothing of it changed.

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON)

local SPELLS = {
    WARRIOR = {
        all = "Battle Shout 6673, Charge 100, Parry 3127, Plate Mail 750, Bloodrage 2687, Demoralizing Shout 1160, Thunder Clap "
            .. "6343, Sunder Armor 7405, Heroic Strike 284, Cleave 845, Hamstring 1715, Victory Rush 402927, Retaliation 20230, "
            .. "Tactical Mastery 1310185",
        ARMS = "Rend 772, Overpower 7384, Mortal Strike 21551, Slam 1240193, Whirlwind 1680, Pummel 6552",
        FURY = "Execute 5308, Overpower 7384, Bloodthirst 23892, Whirlwind 1680, Dual Wield 674, Pummel 6552, Recklessness 1719",
        PROT = "Shield Block 2565, Revenge 6572, Shield Slam 23923, Shield Wall 871, Shield Bash 72",
    },
    PALADIN = {
        all = "Judgement 20271, Plate Mail 750, Holy Light 639, Blessing of Might 19740, Blessing of Wisdom 19742, Blessing of "
            .. "Kings 20217, Greater Blessing of Might 25782, Greater Blessing of Wisdom 25894, Greater Blessing of Kings 25898, "
            .. "Blessing of Protection 1022, Blessing of Freedom 1044, Devotion Aura 465, Retribution Aura 7294, Divine "
            .. "Protection 498, Divine Shield 642, Lay on Hands 633, Hammer of Justice 853, Purify 1152, Cleanse 4987, "
            .. "Redemption 10322",
        HOLY = "Flash of Light 19750, Holy Shock 20473, Light's Vigil 1311590, Seal of Light 20165, Seal of Wisdom 20166, "
            .. "Concentration Aura 19746",
        PROT = "Righteous Fury 25780, Seal of Fury 1311649, Holy Shield 20927, Holy Strike 679, Consecration 26573, Seal of "
            .. "Righteousness 20287, Seal of Wisdom 20166, Parry 3127, Holy Shock 20473",
        RET = "Seal of Command 20915, Seal of Righteousness 20287, Holy Strike 679, Hammer of Wrath 24275, Exorcism 879, "
            .. "Consecration 26573, Parry 3127, Holy Shock 20473",
    },
    HUNTER = {
        all = "Mail 8737, Hunter's Mark 1130, Aspect of the Hawk 13165, Aspect of the Cheetah 5118, Mend Pet 136, Growl 14917, "
            .. "Great Stamina 4187, Natural Armor 24545, Arcane Shot 3044, Multi-Shot 2643, Aimed Shot 19434, Trueshot Aura "
            .. "1299348, Rapid Fire 3045, Feign Death 5384, Freezing Trap 1499, Frost Trap 13809, Explosive Trap 13813, "
            .. "Immolation Trap 13795, Concussive Shot 5116, Wing Clip 2974, Disengage 781",
        BM = "Summon Hawk 1293525",
        MM = "Sniper Shot 1310785",
        SV = "Raptor Strike 14260, Mongoose Bite 1495, Counterattack 1242634, Parry 3127",
        SVMELEE = "Raptor Strike 14260, Mongoose Bite 1495, Counterattack 1242634, Parry 3127, Dual Wield 674",
    },
    ROGUE = {
        all = "Stealth 1784, Dual Wield 674, Parry 3127, Poised 1328825, Evasion 5277, Kick 1766, Gouge 1776, Sprint 2983, "
            .. "Vanish 1856, Feint 1966, Cheap Shot 1833, Sap 6770, Slice and Dice 5171, Eviscerate 6760, Shank 1329283, Garrote "
            .. "703, Instant Poison II 8687, Instant Poison III 8691, Instant Poison IV 11341, Instant Poison V 11342, Instant "
            .. "Poison VI 11343, Deadly Poison 2835, Deadly Poison II 2837, Deadly Poison III 11357, Deadly Poison IV 11358",
        ASSA = "Mutilate 1241582, Sinister Strike 1757, Ambush 8676",
        COMBAT = "Sinister Strike 1757, Rupture 1943",
        ["COMBAT+dagger"] = "Backstab 53, Ambush 8676",
        SUB = "Backstab 53, Rupture 1943, Death Mark 1325756",
    },
    PRIEST = {
        all = "Power Word: Fortitude 1243, Power Word: Shield 17, Divine Spirit 14752, Prayer of Spirit 27681, Shadow "
            .. "Protection 976, Fear Ward 6346, Inner Fire 588, Dispel Magic 527, Fade 586, Psychic Scream 8122, Resurrection "
            .. "2006, Cure Disease 528, Abolish Disease 552",
        DISC = "Lesser Heal 2052, Heal 2054, Greater Heal 2060, Flash Heal 2061, Renew 139, Prayer of Healing 596, Penance "
            .. "1240720, Smite 591, Shadow Word: Pain 589",
        HOLY = "Lesser Heal 2052, Heal 2054, Greater Heal 2060, Flash Heal 2061, Renew 139, Prayer of Healing 596, Prayer of "
            .. "Mending 1240826",
        SHADOW = "Shadow Word: Pain 589, Mind Blast 8092, Mind Flay 17311, Devouring Plague 2944, Shadow Word: Death 1309595",
    },
    SHAMAN = {
        all = "Mail 8737, Earth Shock 8042, Searing Totem 6363, Strength of Earth Totem 8075, Windfury Totem 8512, Earthbind "
            .. "Totem 2484, Tremor Totem 8143, Ghost Wolf 2645, Reincarnation 20608, Ancestral Spirit 2008, Purge 370, Cure "
            .. "Poison 526, Cure Disease 2870, Call of the Elements 66842, Totemic Recall 36936",
        ELE = "Flame Shock 8050, Lightning Bolt 529, Chain Lightning 421, Magma Totem 8190, Fire Nova 408341, Mana Spring Totem "
            .. "5675",
        ENH = "Flame Shock 8050, Lightning Bolt 529, Magma Totem 8190, Fire Nova 408341, Grace of Air Totem 8835, Rockbiter "
            .. "Weapon 8017, Windfury Weapon 8232, Frost Shock 8056",
        RESTO = "Riptide 1239242, Healing Wave 332, Lesser Healing Wave 8004, Chain Heal 1064, Mana Spring Totem 5675, Mana Tide "
            .. "Totem 17354, Fire Resistance Totem 8184",
    },
    MAGE = {
        all = "Arcane Intellect 1459, Conjure Water 5504, Conjure Food 587, Conjure Mana Agate 759, Conjure Mana Jade 3552, "
            .. "Conjure Mana Citrine 10053, Conjure Mana Ruby 10054, Polymorph 118, Frost Nova 122, Blink 1953, Counterspell "
            .. "2139, Evocation 12051, Frost Armor 7300, Ice Armor 7302, Mage Armor 6117, Slow Fall 130, Fire Ward 543, Mana "
            .. "Shield 1463, Arcane Explosion 1449, Fire Blast 2136, Arcane Missiles 5143, Remove Lesser Curse 475, Teleport: "
            .. "Stormwind 3561, Teleport: Ironforge 3562, Teleport: Undercity 3563, Teleport: Orgrimmar 3567, Teleport: "
            .. "Darnassus 3565, Teleport: Thunder Bluff 3566, Portal: Stormwind 10059, Portal: Ironforge 11416, Portal: "
            .. "Orgrimmar 11417, Portal: Undercity 11418, Portal: Darnassus 11419, Portal: Thunder Bluff 11420",
        ARCANE = "Arcane Blast 1239696, Arcane Wrath 1326080, Pyroblast 12505, Flamestrike 2120",
        FIRE = "Fireball 143, Scorch 2948, Pyroblast 12505, Frostfire Bolt 401502, Arcane Blast 1239696, Blast Wave 13018",
        FROST = "Frostbolt 116, Ice Lance 400640, Cone of Cold 120, Ice Barrier 13031, Blizzard 10, Flamestrike 2120",
    },
    WARLOCK = {
        all = "Corruption 172, Immolate 348, Bane of Agony 980, Life Tap 1454, Create Healthstone 6201, Create Soulstone 693, "
            .. "Demon Skin 696, Demon Armor 706, Curse of the Elements 440892, Drain Soul 1120, Fear 5782, Ritual of Summoning "
            .. "698",
        AFFLI = "Shadow Bolt 695, Siphon Life 18879, Drain Life 689, Create Spellstone 2362",
        DEMO = "Shadow Bolt 695, Bane of Doom 603, Soul Fire 6353, Searing Pain 5676, Create Firestone 6366, Create Spellstone "
            .. "2362",
        DESTRO = "Shadow Bolt 695, Incinerate 1293812, Conflagrate 1293818, Shadowburn 18867, Bane of Doom 603, Rain of Fire 5740, "
            .. "Hellfire 1949, Create Firestone 6366",
    },
    DRUID = {
        all = "Mark of the Wild 1126, Thorns 467, Omen of Clarity 16864, Travel Form 783, Faerie Fire 770, Entangling Roots "
            .. "339, Barkskin 22812, Innervate 29166, Rebirth 20484, Revive 437138, Remove Curse 2782, Abolish Poison 2893",
        BALANCE = "Wrath 5177, Moonfire 8921, Insect Swarm 24974, Starfire 2912, Hurricane 16914",
        CAT = "Shred 5221, Rake 1822, Rip 9492, Ferocious Bite 1328618, Claw 3029, Ravage 6785, Prowl 6783, Dash 1850, Poised "
            .. "1328829, Feline Grace 20719, Primal Bite 1238069",
        BEAR = "Enrage 5229, Dire Bear Form 9634, Maul 6808, Lacerate 1328616, Primal Bite 1238069, Demoralizing Roar 99, Swipe "
            .. "779, Frenzied Regeneration 22842, Bash 5211, Challenging Roar 5209",
        RESTO = "Healing Touch 5186, Rejuvenation 774, Regrowth 8936, Tranquility 740, Wild Growth 1238214, Nature's Grasp 16689, "
            .. "Hibernate 2637",
    },
}
local TABS = { WARRIOR = { "ARMS", "FURY", "PROT" }, PALADIN = { "HOLY", "PROT", "RET" }, HUNTER = { "BM", "MM", "SV" }, ROGUE = { "ASSA", "COMBAT", "SUB" },
    PRIEST = { "DISC", "HOLY", "SHADOW" }, SHAMAN = { "ELE", "ENH", "RESTO" }, MAGE = { "ARCANE", "FIRE", "FROST" },
    WARLOCK = { "AFFLI", "DEMO", "DESTRO" }, DRUID = { "BALANCE", "CAT", "RESTO" } }
local SPEC_NAMES = { ARMS = "Arms", FURY = "Fury", PROT = "Protection", HOLY = "Holy", RET = "Retribution", BM = "Beast Mastery", MM = "Marksmanship",
    SV = "Survival", SVMELEE = "Survival (melee)", ASSA = "Assassination", COMBAT = "Combat", SUB = "Subtlety", DISC = "Discipline", SHADOW = "Shadow",
    ELE = "Elemental", ENH = "Enhancement", RESTO = "Restoration", ARCANE = "Arcane", FIRE = "Fire", FROST = "Frost", AFFLI = "Affliction",
    DEMO = "Demonology", DESTRO = "Destruction", BALANCE = "Balance", CAT = "Feral (cat)", BEAR = "Feral (bear)" }

-- your spec, as CheapUpgrades' key: GearMatic's talent tree; which Feral or Survival it is, or the spec without GearMatic: CheapUpgrades
local function Spec(class)
    local cu = _G.CheapUpgrades
    local ok, spec = false, nil
    if type(cu) == "table" and type(cu.GetSpec) == "function" then ok, spec = pcall(cu.GetSpec, cu) end
    local picked = ok and type(spec) == "table" and SPELLS[class][spec.key] and spec.key or nil
    local gm = S.GearMatic()
    local si = gm and gm.ScaleImport
    local tab = nil
    if type(si) == "table" and type(si.GetActiveSpecIndex) == "function" then ok, tab = pcall(si.GetActiveSpecIndex) end
    local key = ok and type(tab) == "number" and TABS[class][tab] or nil
    if not key or (key == "CAT" and picked == "BEAR") or (key == "SV" and picked == "SVMELEE") then return picked end
    return key
end

local function HoldsDagger()
    local id = GetInventoryItemID and GetInventoryItemID("player", 16)
    if not id then return false end
    local _, _, _, _, _, kind, sub = S.GetItemInfoInstant(id)
    return kind == 2 and sub == 15
end

local function SpellName(id)
    if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
end

-- [spell ID or name] = true for a spec; false as the second value: the game didn't have every name yet
local function Read(list, into)
    local whole = true
    for digits in (list or ""):gmatch("%d+") do
        local id = tonumber(digits)
        into[id] = true
        local name = SpellName(id)
        if name then into[name] = true else whole = false end
    end
    return whole
end
local kept = {} -- [class's list key: "all", a spec, a spec with a dagger] = its set
local function Set(class, key)
    if kept[class .. key] then return kept[class .. key] end
    local set = {}
    if Read(SPELLS[class][key], set) then kept[class .. key] = set end
    return set
end

---------------------------------------------------------------------------
-- Your talents: a spell a talent you've put points in is (its higher ranks) or names in its own name (Improved Eviscerate),
-- or one of at most two this trainer's spells its text names (Dirty Deeds: Cheap Shot and Garrote). A talent naming more
-- (Lethality: every builder) says too little about which you use.
---------------------------------------------------------------------------
local function Has(text, name)
    return type(text) == "string" and text:find("%f[%w]" .. name:gsub("%p", "%%%0") .. "%f[%W]") ~= nil
end
local scan
local function Describe(tab, i)
    local info = C_TooltipInfo
    if info and type(info.GetTalent) == "function" then
        local ok, data = pcall(info.GetTalent, tab, i)
        if ok and type(data) == "table" and type(data.lines) == "table" then
            local t = {}
            for _, l in ipairs(data.lines) do t[#t + 1] = l.leftText or "" end
            return table.concat(t, "\n")
        end
    end
    if not scan then
        local ok, tip = pcall(CreateFrame, "GameTooltip", "MasterOptionsTalentScan", nil, "GameTooltipTemplate")
        if not (ok and type(tip) == "table" and tip.SetTalent and tip.NumLines) then return nil end
        scan = tip
    end
    scan:SetOwner(WorldFrame, "ANCHOR_NONE")
    scan:SetTalent(tab, i)
    local t = {}
    for n = 1, scan:NumLines() do
        local fs = _G["MasterOptionsTalentScanTextLeft" .. n]
        t[#t + 1] = fs and fs:GetText() or ""
    end
    scan:Hide()
    return table.concat(t, "\n")
end
local talented -- [a trainer's spell name] = the talent of yours that uses it (worked out again after a change)
local function Talented()
    if talented then return talented end
    local out, services = {}, {}
    for i = 1, (GetNumTrainerServices and GetNumTrainerServices() or 0) do
        local name = GetTrainerServiceInfo(i)
        if type(name) == "string" and name ~= "" then services[#services + 1] = name end
    end
    for tab = 1, (GetNumTalentTabs and GetNumTalentTabs() or 0) do
        for i = 1, (GetNumTalents and GetNumTalents(tab) or 0) do
            local talent, _, _, _, rank = GetTalentInfo(tab, i)
            if type(talent) == "string" and (tonumber(rank) or 0) > 0 then
                local text, named = Describe(tab, i), {}
                for _, s in ipairs(services) do
                    if Has(talent, s) then out[s] = out[s] or talent
                    elseif Has(text, s) then named[#named + 1] = s end
                end
                if #named <= 2 then for _, s in ipairs(named) do out[s] = out[s] or talent end end
            end
        end
    end
    talented = out
    return out
end

-- what a row of the trainer's is to you: "spec" (your spec's own), "talent" (a talent of yours uses it), "class" (every one of
-- your class wants it), "off" (your off-spec's) or nil; then the spec's or talent's name, and the spec's if both
local function Mark(index)
    local _, class = UnitClass("player")
    if not SPELLS[class] or (IsTradeskillTrainer and IsTradeskillTrainer()) then return nil end
    local _, state = GetTrainerServiceInfo(index)
    if state ~= "available" and state ~= "unavailable" then return nil end
    local data = C_TooltipInfo and C_TooltipInfo.GetTrainerService and C_TooltipInfo.GetTrainerService(index)
    local id = data and data.type == Enum.TooltipDataType.Spell and data.id
    if not id then return nil end
    local wt = _G.WT_API
    if type(wt) == "table" and type(wt.IsIgnored) == "function" then
        local ok, ignored = pcall(wt.IsIgnored, id)
        if ok and ignored == true then return nil end
    end
    local name, dagger = SpellName(id), HoldsDagger()
    local function InList(key)
        local set = key and SPELLS[class][key] and Set(class, key)
        return set and (set[id] or (name and set[name])) and true or false
    end
    local function In(spec) return spec and (InList(spec) or (dagger and InList(spec .. "+dagger"))) or false end
    local main, off = Spec(class), S.OffSpec()
    local talent = name and Talented()[name] or nil
    if In(main) then return "spec", SPEC_NAMES[main], talent end
    if talent then return "talent", talent end
    if InList("all") then return "class" end
    if main and off ~= main and In(off) then return "off", SPEC_NAMES[off] end
end

local stars = setmetatable({}, { __mode = "k" }) -- row -> its star
local function Draw(row, element)
    element = type(element) == "table" and (element.data or element)
    local index = element and element.skillIndex
    if not index or not row.icon then return end
    local mark = Mark(index)
    local star = stars[row]
    if not mark then
        if star then star:Hide() end
        return
    end
    if not star then
        star = row:CreateTexture(nil, "OVERLAY", nil, 7)
        star:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1") -- (the star raid mark)
        star:SetSize(18, 18)
        star:SetPoint("CENTER", row.icon, "TOPLEFT", 4, -4)
        stars[row] = star
    end
    -- gold: especially for you (your spec's own, or your talents'); silver: what the whole class wants; blue: the off-spec's
    star:SetDesaturated(mark == "off" or mark == "class")
    if mark == "off" then star:SetVertexColor(0.3, 0.65, 1)
    elseif mark == "class" then star:SetVertexColor(0.85, 0.85, 0.9)
    else star:SetVertexColor(1, 1, 1) end
    star:Show()
end

local function Tip(tip, index)
    local mark, what, talent = Mark(index)
    if not mark then return end
    if mark == "spec" then
        tip:AddLine("Recommended for " .. what .. (talent and (", and your talent " .. talent .. " uses it") or ""), 1, 0.82, 0)
    elseif mark == "talent" then tip:AddLine("Recommended: your talent " .. what .. " uses it", 1, 0.82, 0)
    elseif mark == "class" then tip:AddLine("Good for every " .. (UnitClass("player") or "one of your class"), 0.85, 0.85, 0.9)
    else tip:AddLine("Recommended for your off-spec, " .. what, 0.3, 0.65, 1) end
    tip:Show()
end

-- talents or the trainer changed: your talents' spells worked out again
local changed = CreateFrame("Frame")
for _, e in ipairs({ "TRAINER_SHOW", "TRAINER_UPDATE", "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE", "SPELLS_CHANGED" }) do
    pcall(changed.RegisterEvent, changed, e)
end
changed:SetScript("OnEvent", function() talented = nil end)

local hooked = false
local function Hook()
    if hooked or type(_G.ClassTrainerFrame_InitServiceButton) ~= "function" then return hooked end
    hooked = true
    hooksecurefunc("ClassTrainerFrame_InitServiceButton", function(row, element) Check("marking a trainer's spell", pcall(Draw, row, element)) end)
    if GameTooltip.SetTrainerService then
        hooksecurefunc(GameTooltip, "SetTrainerService", function(tip, index) Check("a trainer's spell's tooltip", pcall(Tip, tip, index)) end)
    end
    return true
end
if not Hook() then -- (the game loads its trainer window with the first trainer)
    local f = CreateFrame("Frame")
    f:RegisterEvent("ADDON_LOADED")
    f:SetScript("OnEvent", function(_, _, name)
        if name == "Blizzard_TrainerUI" and Hook() and f.UnregisterEvent then f:UnregisterEvent("ADDON_LOADED") end
    end)
end

MasterOptions_TrainerSpells = { SPELLS = SPELLS, TABS = TABS, NAMES = SPEC_NAMES } -- (for the tests)
end)
