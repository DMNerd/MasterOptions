-- Master Options module: runs when What's Training (WhatsTraining) is loaded.
MasterOptions_Module("WhatsTraining_TotalCost", { "WhatsTraining" }, function(ADDON)

-- What's Training -> what everything left to train costs.
--
-- What's Training's "What can I train?" page (its spellbook tab) says "Available total: X" - what the spells you can
-- train now cost. This puts "Everything left: Y" beside it: every spell still to learn, now and at the levels to come,
-- at the same price (What's Training's own price for each, at its reputation discount choice - WT_API.GetSpells).
-- Hovering it splits it up: now, the next level, later levels; and what isn't counted - ranks of talents you don't
-- have (MISSINGTALENT). Spells you ignored in What's Training, weapon skills and what you know aren't counted.
-- Read through What's Training's public API (WT_API: GetSpells, Status, its callbacks); the label sits on its page,
-- beside its total (WhatsTrainingFrame.total), shown and hidden with it, redrawn whenever What's Training redraws
-- its total. Nothing of What's Training is changed.
-- Also a chat line at a level up (and at login, once per level) when there's something to train now, with a link to
-- your nearest class trainer (ShortestPathForever): below.

local _, Check = MasterOptions_Shared.ErrorReporters(ADDON) -- (caught errors to /mo > Problems)

local function API()
    local a = _G.WT_API
    if type(a) == "table" and type(a.GetSpells) == "function" and type(a.Status) == "table" then return a end
end

-- what's left to train, in copper: { total, now, next, later, count, talent } (nil while What's Training isn't ready)
local function Sums()
    local api = API()
    if not api or (type(api.IsReady) == "function" and not api.IsReady()) then return nil end
    local st = api.Status
    local out = { total = 0, now = 0, next = 0, later = 0, count = 0, talent = 0, nowCount = 0 }
    for _, s in ipairs(api.GetSpells() or {}) do
        local cost = tonumber(s.cost) or 0
        local part = (s.status == st.AVAILABLE or s.status == st.MISSINGREQS) and "now" -- (missing reqs: an earlier rank first)
            or (s.status == st.NEXTLEVEL and "next") or (s.status == st.NOTLEVEL and "later") or nil
        if part then
            out[part] = out[part] + cost
            out.total = out.total + cost
            out.count = out.count + 1
            if part == "now" then out.nowCount = out.nowCount + 1 end
        elseif s.status == st.MISSINGTALENT then
            out.talent = out.talent + cost
        end
    end
    return out
end

local function Coins(c)
    local f = (C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString) or _G.GetCoinTextureString
    return f and f(c) or MasterOptions_Shared.Money(c)
end

local label, hover
local labels = 0 -- (how many made: one, however often the page is shown)

local function Update()
    if not label then return end
    local s = Sums()
    label:SetText(s and s.total > 0 and ("Everything left: " .. Coins(s.total)) or "")
end

local function Tooltip(self)
    local s = Sums()
    if not s then return end
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddDoubleLine("Everything left to train", Coins(s.total), 1, 0.82, 0, 1, 1, 1)
    GameTooltip:AddDoubleLine(("%d spells"):format(s.count), "", 0.7, 0.7, 0.7)
    GameTooltip:AddDoubleLine("Now", Coins(s.now), 1, 1, 1, 1, 1, 1)
    GameTooltip:AddDoubleLine("Next level", Coins(s.next), 1, 1, 1, 1, 1, 1)
    GameTooltip:AddDoubleLine("Later levels", Coins(s.later), 1, 1, 1, 1, 1, 1)
    if s.talent > 0 then
        GameTooltip:AddDoubleLine("Not counted: ranks of talents you don't have", Coins(s.talent), 0.7, 0.7, 0.7, 0.7, 0.7, 0.7)
    end
    GameTooltip:AddLine("What's Training's prices, at its reputation discount choice, as Available total. Ignored spells and weapon skills aren't counted.", 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
end

local function UpdateNow() Check("totalling What's Training", pcall(Update)) end

-- beside What's Training's Available total, once its page is built (its total appears with the spellbook)
local function Attach()
    local f = _G.WhatsTrainingFrame
    local total = type(f) == "table" and f.total
    if label or type(total) ~= "table" or type(total.GetParent) ~= "function" then return end
    hover = CreateFrame("Button", nil, total:GetParent())
    label = hover:CreateFontString(nil, "OVERLAY")
    labels = labels + 1
    label:SetFontObject((total.GetFontObject and total:GetFontObject()) or "GameFontNormal")
    if total.GetTextColor then label:SetTextColor(total:GetTextColor()) end
    label:SetPoint("RIGHT", total, "LEFT", -16, 0)
    hover:SetAllPoints(label)
    hover:SetScript("OnEnter", Tooltip)
    hover:SetScript("OnLeave", function() GameTooltip:Hide() end)
    hooksecurefunc(total, "SetText", UpdateNow) -- (What's Training redrew its total: prices, level, spells changed)
    UpdateNow()
end
local hooked = false
local function AttachNow()
    local frame = _G.WhatsTrainingFrame
    if not hooked and type(frame) == "table" and type(frame.HookScript) == "function" then
        hooked = true
        frame:HookScript("OnShow", AttachNow)
    end
    Check("adding the total to What's Training", pcall(Attach))
end

--------------------------------------------------------------------------------
-- A chat line when there's something new to train (Vendor and bank > Tell me when there's something to train):
-- at a level up, and at login once per level - "3 spells to train (1g 20s), you have enough" - with a link that
-- takes you to your nearest class trainer through ShortestPathForever's Nearby services (/spfnear class).
--------------------------------------------------------------------------------
local LINK = "addon:MasterOptions:trainer"
local function ReminderOn() return not (MasterOptionsDB and MasterOptionsDB.trainReminder == false) end
local function CanRoute() return type(SlashCmdList) == "table" and type(SlashCmdList.SPFNEAR) == "function" end

local function ReminderText()
    local s = Sums()
    if not s or s.nowCount == 0 then return nil end
    local money = (GetMoney and GetMoney()) or 0
    local text = ("%d spell%s to train (%s)"):format(s.nowCount, s.nowCount == 1 and "" or "s", Coins(s.now))
    text = text .. (money >= s.now and ", you have enough." or (", you need " .. Coins(s.now - money) .. " more."))
    if CanRoute() then text = text .. " |cff71d5ff|H" .. LINK .. "|h[Take me to my trainer]|h|r" end
    return text
end

local function Remind(atLogin)
    if not ReminderOn() then return end
    local text = ReminderText()
    if not text then return end
    MasterOptionsDB = MasterOptionsDB or {}
    MasterOptionsDB.trainReminded = MasterOptionsDB.trainReminded or {}
    local key, level = MasterOptions_Shared.CharacterKey(), UnitLevel("player")
    if atLogin and MasterOptionsDB.trainReminded[key] == level then return end -- (said at this level already)
    MasterOptionsDB.trainReminded[key] = level
    print("|cff4da6ffMaster Options|r: " .. text)
end
local function RemindNow(atLogin) Check("saying what there is to train", pcall(Remind, atLogin)) end

if type(SetItemRef) == "function" then
    hooksecurefunc("SetItemRef", function(link)
        if link == LINK and CanRoute() then pcall(SlashCmdList.SPFNEAR, "class") end
    end)
end

-- What's Training's news (ready, spells or level changed, a spell ignored) - and its page, once there is one
local api = API()
if api and type(api.RegisterCallback) == "function" and type(api.Event) == "table" then
    for _, e in ipairs({ "READY", "SPELLS_CHANGED", "LEVEL_CHANGED", "IGNORED_CHANGED" }) do
        if api.Event[e] then
            pcall(api.RegisterCallback, ADDON, api.Event[e], function()
                AttachNow(); UpdateNow()
                if e == "LEVEL_CHANGED" then RemindNow(false) elseif e == "READY" then RemindNow(true) end
            end)
        end
    end
end
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:SetScript("OnEvent", AttachNow)
AttachNow()
if api and type(api.IsReady) == "function" and api.IsReady() then RemindNow(true) end -- (ready before we were)

MasterOptions_WhatsTrainingTotal = { -- (for the tests)
    Sums = Sums, Label = function() return label and label:GetText() end, Tooltip = function() Tooltip(hover) end,
    Count = function() return labels end, ReminderText = ReminderText,
}

end)
