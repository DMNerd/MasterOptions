-- Master Options module: runs always (needs no other addon).
MasterOptions_Module("GearSlots", {}, function(ADDON)

-- Item level and durability on the gear slots of the character window, and item level on an inspected player's
-- (Upgrade markers > Gear slots show; MasterOptionsDB.gearSlots: nil = both, "ilvl", "durability", "off").
--
-- Item level: the number at the bottom of the slot, in the item's quality colour. Durability: a bar up the slot's left
-- edge once the item is worn below full - green, yellow below half, red below a quarter (the game reddens a broken one
-- itself). GearMatic's best-in-slot skull keeps the top right corner. Nothing on the slot is changed: ours lies over it.
-- With the item levels: your average item level after your level in the window's header ("Level 34 Human Warrior  iLvl
-- 31"), the game's own number where it has one (GetAverageItemLevel), else the average of what you wear, a two-hander
-- counted twice with nothing in the off hand. Only while it's your header: GearMatic's view of an alt has its own.

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON)

local SLOTS = { Head = 1, Neck = 2, Shoulder = 3, Chest = 5, Waist = 6, Legs = 7, Feet = 8, Wrist = 9, Hands = 10,
    Finger0 = 11, Finger1 = 12, Trinket0 = 13, Trinket1 = 14, Back = 15, MainHand = 16, SecondaryHand = 17, Ranged = 18 }
local BAR_W = 3

local function Mode() return MasterOptionsDB and MasterOptionsDB.gearSlots end
local function ShowLevel() local m = Mode(); return m == nil or m == "ilvl" end
local function ShowWear() local m = Mode(); return m == nil or m == "durability" end

local function GetItemInfo(link) local fn = S.GetItemInfo or _G.GetItemInfo; if fn then return fn(link) end end
local function ItemLevel(link)
    local detailed = (C_Item and C_Item.GetDetailedItemLevelInfo) or _G.GetDetailedItemLevelInfo
    local level = detailed and detailed(link)
    if not level or level <= 0 then level = select(4, GetItemInfo(link)) end
    return level and level > 0 and level or nil
end
local function QualityColour(link)
    local q = select(3, GetItemInfo(link))
    local c = q and _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[q]
    if c then return c.r, c.g, c.b end
    return 1, 1, 1
end

local marks = {} -- slot button -> { text, bar, back }
local function Mark(button)
    local m = marks[button]
    if m then return m end
    local f = CreateFrame("Frame", nil, button)
    f:SetAllPoints()
    f:SetFrameLevel((button:GetFrameLevel() or 1) + 2)
    local text = f:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    text:SetPoint("BOTTOM", 0, 2)
    local back = f:CreateTexture(nil, "OVERLAY")
    back:SetColorTexture(0, 0, 0, 0.75)
    back:SetPoint("TOPLEFT", 1, -1)
    back:SetPoint("BOTTOMLEFT", 1, 1)
    back:SetWidth(BAR_W)
    local bar = f:CreateTexture(nil, "OVERLAY", nil, 1)
    bar:SetPoint("BOTTOMLEFT", 1, 1)
    bar:SetWidth(BAR_W)
    m = { text = text, bar = bar, back = back }
    marks[button] = m
    return m
end

local function Show(button, unit, slot)
    local link = GetInventoryItemLink(unit, slot)
    local m = (link or marks[button]) and Mark(button)
    if not m then return end
    local level = link and ShowLevel() and ItemLevel(link)
    m.text:SetText(level and tostring(level) or "")
    if level then m.text:SetTextColor(QualityColour(link)) end
    local cur, max
    if link and unit == "player" and ShowWear() then cur, max = GetInventoryItemDurability(slot) end
    local worn = cur and max and max > 0 and cur < max
    m.back:SetShown(worn and true or false)
    m.bar:SetShown(worn and true or false)
    if worn then
        local part = cur / max
        local h = (button:GetHeight() or 37) - 2
        m.bar:SetHeight(math.max(1, h * part))
        if part < 0.25 then m.bar:SetColorTexture(0.9, 0.15, 0.1, 1)
        elseif part < 0.5 then m.bar:SetColorTexture(0.95, 0.8, 0.1, 1)
        else m.bar:SetColorTexture(0.2, 0.85, 0.2, 1) end
    end
end

-- your average item level, rounded down as the game shows it; nil when nothing worn has one
local function AverageLevel()
    local avg = _G.GetAverageItemLevel
    if type(avg) == "function" then
        local ok, overall, equipped = pcall(avg)
        local v = ok and (equipped or overall)
        if type(v) == "number" and v > 0 then return math.floor(v) end
    end
    local sum, n = 0, 0
    for _, slot in pairs(SLOTS) do
        local link = GetInventoryItemLink("player", slot)
        local level = link and ItemLevel(link)
        if level then
            sum, n = sum + level, n + 1
            if slot == 16 and not GetInventoryItemLink("player", 17) and select(9, GetItemInfo(link)) == "INVTYPE_2HWEAPON" then
                sum, n = sum + level, n + 1
            end
        end
    end
    return n > 0 and math.floor(sum / n) or nil
end
local AVG = "  |cffc8c8c8iLvl " -- (what starts ours: found again and replaced)
local function Header()
    local text = _G.CharacterLevelText
    if not text or not text.GetText then return end
    local line = text:GetText()
    if type(line) ~= "string" then return end
    local at = line:find(AVG, 1, true)
    local base = at and line:sub(1, at - 1) or line
    -- (your header: your name in the name line - GearMatic's view of an alt puts the alt's there)
    local nameText = _G.CharacterNameText
    local name = nameText and nameText.GetText and nameText:GetText()
    local me = UnitName and UnitName("player")
    local mine = type(name) == "string" and type(me) == "string" and name:find(me, 1, true) ~= nil
    local level = mine and ShowLevel() and AverageLevel()
    local want = level and (base .. AVG .. level .. "|r") or base
    if want ~= line then text:SetText(want) end
end

local function Refresh(prefix, unit)
    local parent = prefix == "Character" and _G.PaperDollFrame or _G.InspectFrame
    if not (parent and parent:IsVisible()) or not unit then return end
    for name, slot in pairs(SLOTS) do
        local button = _G[prefix .. name .. "Slot"]
        if button then Show(button, unit, slot) end
    end
end
local function InspectUnit() local f = _G.InspectFrame; return f and f.unit or "target" end
local function RefreshAll()
    Check("the character window's slots", pcall(Refresh, "Character", "player"))
    if _G.PaperDollFrame and _G.PaperDollFrame:IsVisible() then Check("the character window's header", pcall(Header)) end
    Check("the inspect window's slots", pcall(Refresh, "Inspect", InspectUnit()))
end

local hookedInspect
local function HookInspect()
    if hookedInspect or not _G.InspectFrame then return end
    hookedInspect = true
    _G.InspectFrame:HookScript("OnShow", RefreshAll)
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_EQUIPMENT_CHANGED", "UPDATE_INVENTORY_DURABILITY", "GET_ITEM_INFO_RECEIVED",
    "INSPECT_READY", "ADDON_LOADED" }) do ev:RegisterEvent(e) end
ev:SetScript("OnEvent", function(_, event, arg)
    if event == "PLAYER_LOGIN" then
        if _G.PaperDollFrame then _G.PaperDollFrame:HookScript("OnShow", RefreshAll) end
        -- (the game writes the level line again on a level up, and as the window opens)
        if type(_G.PaperDollFrame_SetLevel) == "function" then
            hooksecurefunc("PaperDollFrame_SetLevel", function() Check("the character window's header", pcall(Header)) end)
        end
        HookInspect()
    elseif event == "ADDON_LOADED" then
        if arg == "Blizzard_InspectUI" then HookInspect() end
    elseif event == "INSPECT_READY" then
        RefreshAll()
        -- (the inspected gear's item data can come a moment later)
        C_Timer.After(0.5, RefreshAll)
    else
        RefreshAll()
    end
end)

MasterOptions_GearSlots = { Refresh = RefreshAll }

end)
