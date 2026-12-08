-- Master Options module: needs no other addon to run; GearMatic or Pawn (with Pawn Forever) says what's an upgrade.
MasterOptions_Module("LevelUpGear", {}, function(ADDON)

-- A level up -> the gear in your bags you can wear from now on that's an upgrade (or one for your off-spec), in a chat line.
-- It was kept from selling until now (Shared.lua's GearForLater), but nothing said when its level had come. Looked at a few
-- seconds after the level (GearMatic reads your new level first) and after a fight. Switch: MasterOptionsDB.levelUpGear.

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON)
local GetInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo
local WAIT, TRIES, MOST = 3, 5, 6

local from -- your level before the one (or ones) not looked at yet
local tries = 0

-- the upgrades whose level came after `old`: their links with what they are to you; true when one isn't judged yet
local function Unlocked(old)
    local out, seen, pending = {}, {}, false
    local level = UnitLevel("player") or 0
    for _, slots in pairs(S.BagSlots()) do
        for _, s in ipairs(slots) do
            local link = s[3].hyperlink
            if link and not seen[link] then
                seen[link] = true
                local name, _, _, _, need, _, _, _, equip = GetInfo(link)
                need = tonumber(need) or 0
                if not name then pending = true
                elseif type(equip) == "string" and equip ~= "" and need > old and need <= level then
                    local v = S.GearVerdictNow(link)
                    local mark = S.UpgradeMark(link, v)
                    if v == nil or mark == nil then pending = true end
                    if mark and mark ~= "" then out[#out + 1] = { at = s[1] * 1000 + s[2], text = link .. mark } end
                end
            end
        end
    end
    table.sort(out, function(a, b) return a.at < b.at end) -- (as they lie in your bags)
    return out, pending
end

local function Look()
    if not from then return end
    if InCombatLockdown() then return end -- (PLAYER_REGEN_ENABLED looks again)
    if MasterOptionsDB and MasterOptionsDB.levelUpGear == false then from = nil return end
    local found, pending = Unlocked(from)
    if pending and tries < TRIES then
        tries = tries + 1
        return true
    end
    from = nil
    if #found == 0 then return end
    local names = {}
    for i, f in ipairs(found) do
        if i > MOST then names[#names + 1] = ("%d more"):format(#found - MOST) break end
        names[i] = f.text
    end
    print("|cffffd200Master Options:|r in your bags, yours to wear from this level: " .. table.concat(names, ", ") .. ".")
end
local LookSoon
LookSoon = S.Debounce(function()
    local _, again = Check("saying which gear a level unlocked", pcall(Look))
    if again == true then LookSoon() end
end, WAIT)

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LEVEL_UP")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:SetScript("OnEvent", function(_, event, level)
    if event == "PLAYER_LEVEL_UP" then
        local old = (tonumber(level) or UnitLevel("player") or 1) - 1
        from, tries = from and math.min(from, old) or old, 0
        LookSoon()
    elseif from then
        LookSoon()
    end
end)
end)
