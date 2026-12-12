-- Master Options module: runs always (no other addon needed; the best of each from KeepFood).
MasterOptions_Module("BestMacros", {}, function(ADDON)

-- Macros that always use your best: MO Potion (your best health potion), MO Mana (mana potion), MO Food, MO Drink,
-- MO Bandage (on yourself) and, for a rogue, MO Lockbox (Pick Lock on a locked box in your bags).
--
-- Problem: a macro names one item. A better potion bought, or the last of a food eaten, and the macro on your bar uses
-- nothing (or the worse one) until you write it again.
--
-- Fix: this character's own macros, written again with what's best in your bags after every bag change - as KeepFood
-- ranks it (MasterOptions_KeepFood.Lists: by what it restores or heals, only what you can use at your level). With none
-- left, the macro keeps the last one: its icon on your bar shows 0, so you see you're out. The lockbox macro takes the
-- first box in your bags that's still locked and that your Lockpicking opens. Only the ones your character can use are
-- made (drink and mana potion with a mana bar, lockbox with Pick Lock), each once there's something to put in it (no
-- bandage yet: no MO Bandage); a macro you deleted isn't made again until /mo macros. Without KeepFood (its module off)
-- only the lockbox one. The game doesn't let macros be changed in a fight: a change then waits till it's over.
-- MasterOptionsDB.bestMacros[character] = { [name] = true }: the ones made for this character.

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON)

local ICON = "INV_Misc_QuestionMark" -- (#showtooltip shows the item's own)
local PICK_LOCK = 1804

local function Say(msg) print("|cffffd200Master Options|r: " .. msg) end
local function KF() local kf = _G.MasterOptions_KeepFood; return type(kf) == "table" and type(kf.Lists) == "function" and kf or nil end

-- your Lockpicking, nil where the game doesn't say
local function Lockpicking()
    if not (GetNumSkillLines and GetSkillLineInfo) then return nil end
    for i = 1, GetNumSkillLines() do
        local name, header, _, rank = GetSkillLineInfo(i)
        if not header and name == "Lockpicking" then return tonumber(rank) end
    end
    return nil
end

-- the first box in your bags that's locked and that you can open: "/use bag slot" (a box you picked stays in your bags,
-- unlocked: not it)
local LOCKED = _G.LOCKED or "Locked"
local function Lockbox()
    local ti, c = _G.C_TooltipInfo, _G.C_Container
    if not (ti and ti.GetBagItem and c and c.GetContainerNumSlots and c.GetContainerItemInfo) then return nil end
    local skill = Lockpicking()
    for bag = 0, 4 do
        for slot = 1, c.GetContainerNumSlots(bag) or 0 do
            local info = c.GetContainerItemInfo(bag, slot)
            local ok, data = false, nil
            if type(info) == "table" and info.hasLoot then ok, data = pcall(ti.GetBagItem, bag, slot) end
            if ok and type(data) == "table" and type(data.lines) == "table" then
                local locked, need = false, nil
                for _, line in ipairs(data.lines) do
                    local text = type(line) == "table" and line.leftText
                    if text == LOCKED then locked = true end
                    need = need or (type(text) == "string" and tonumber(text:match("^Requires Lockpicking %((%d+)%)")))
                end
                if locked and not (need and skill and need > skill) then return bag .. " " .. slot end
            end
        end
    end
    return nil
end

-- What each macro holds now: { name, body (nil: keep what it has), mine = this character can use it }
local function Wanted()
    local kf, list = KF(), {}
    local foods, drinks, potions, more = {}, {}, { health = {}, mana = {} }, {}
    if kf then
        local ok, f, d, _, p, m = pcall(kf.Lists)
        if ok then foods, drinks, potions, more = f or {}, d or {}, p or potions, m or {} end
    end
    local mana = kf and type(kf.UsesMana) == "function" and kf.UsesMana() or false
    local function Use(name, entry, mine, target)
        list[#list + 1] = { name = name, mine = mine,
            body = entry and ("#showtooltip\n/use " .. (target or "") .. "item:" .. entry.id) or nil }
    end
    if kf then -- (KeepFood off: what's best isn't known, so none of these)
        Use("MO Potion", potions.health[1], true)
        Use("MO Mana", potions.mana[1], mana)
        Use("MO Food", foods[1], true)
        Use("MO Drink", drinks[1], mana)
        Use("MO Bandage", more.bandages and more.bandages[1], true, "[@player] ")
    end
    if S.KnowsSpell(PICK_LOCK) then
        local box = Lockbox()
        list[#list + 1] = { name = "MO Lockbox", mine = true,
            body = box and ("#showtooltip Pick Lock\n/cast Pick Lock\n/use " .. box) or "#showtooltip Pick Lock\n/cast Pick Lock" }
    end
    return list
end

local function Made()
    MasterOptionsDB = MasterOptionsDB or {}
    MasterOptionsDB.bestMacros = MasterOptionsDB.bestMacros or {}
    local key = S.CharacterKey()
    MasterOptionsDB.bestMacros[key] = MasterOptionsDB.bestMacros[key] or {}
    return MasterOptionsDB.bestMacros[key]
end

local function Room()
    local _, mine = GetNumMacros()
    return (mine or 0) < (_G.MAX_CHARACTER_MACROS or 18)
end

local pending, full
-- again: the ones you deleted made again (/mo macros)
local function Update(again)
    if InCombatLockdown() then pending = true return end
    pending = false
    local made, list = Made(), Wanted()
    for _, m in ipairs(list) do
        local index = GetMacroIndexByName(m.name) or 0
        if index > 0 then
            made[m.name] = true
            local _, _, body = GetMacroInfo(index)
            if m.body and body ~= m.body then EditMacro(index, m.name, ICON, m.body) end
        elseif m.mine and m.body and (again or not made[m.name]) then -- (made once there's something to put in it)
            if Room() then
                CreateMacro(m.name, ICON, m.body, true)
                made[m.name] = true
            elseif not full then
                full = true
                Say("no room for " .. m.name .. " among this character's macros (/macro: delete one, then /mo macros).")
            end
        end
    end
    return list
end

local UpdateSoon = S.Debounce(function() Check("writing your best into the macros", pcall(Update)) end, 1)

local f = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "BAG_UPDATE_DELAYED", "PLAYER_LEVEL_UP", "PLAYER_REGEN_ENABLED", "LEARNED_SPELL_IN_TAB",
    "SKILL_LINES_CHANGED" }) do pcall(f.RegisterEvent, f, e) end
f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" and not pending then return end
    UpdateSoon()
end)

-- /mo macros: made again where you deleted one, and what each uses now
S.Command("macros", function()
    full = false
    local ok, list = pcall(Update, true)
    if not ok then Check("writing your best into the macros", false, list) return end
    if pending then Say("in a fight: the macros are written once it's over.") return end
    for _, m in ipairs(list) do
        if GetMacroIndexByName(m.name) > 0 then
            local what = m.body and (m.body:match("item:(%d+)") or m.body:match("/use (%d+ %d+)")) or nil
            local name = what and what:find(" ") and "a locked box (bag " .. what .. ")"
                or what and (S.GetItemInfo and S.GetItemInfo(tonumber(what)) or ("item " .. what))
            Say(m.name .. ": " .. (name or "none in your bags"))
        end
    end
    Say("drag them onto your bars from /macro (this character's tab).")
end, "macros - make the MO macros again and say what each uses (your best potion, food, drink, bandage; lockbox)")

MasterOptions_BestMacros = { Update = function(again) return Update(again) end, Wanted = Wanted }

end)
