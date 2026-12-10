-- Master Options module: runs with ForeverFishing.
MasterOptions_Module("ForeverFishing_Icons", { "ForeverFishing" }, function(ADDON)

-- The game's own icons on Forever Fishing's fishing bar and its row of tools, and the bar in the game's own art, like
-- a loot roll: the dark dialog background inside its gold border, the icon in a slot, the key in a red game button.
--
-- Problem: Forever Fishing draws those buttons with pictures of its own (a tackle bag, a pile of gems, a sack, a chef's
-- hat, a book, a cog, a gold fish), which don't look like anything else in the game.
--
-- Fix: each of its pictures shown as the game's icon for the same thing, cut like an action button's icon. It changes
-- them as you fish (a rod or none, lures or none), so the swap is made every time it sets one (hooked on those icons).
-- An item's own icon it shows (the lure you have) is left. Nothing of Forever Fishing's is changed but what's drawn.
-- The bar: its navy surface and teal stripe faded out (it repaints them as it goes: their colour stays theirs, we only
-- hide them) and the game's dialog background laid under them; its gold dialog border is the loot roll's already, and
-- stays (Style > Addon windows greys it). The key button: the game's red button art, its teal writing gold - its red
-- warning writing when no key is set stays.

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON)

local ICONS = "Interface\\Icons\\"
-- a piece of its picture's path (lower case) -> the game's icon
local SWAP = {
    ["media\\buttons\\fishinggear"] = ICONS .. "INV_Fishingpole_02",
    ["media\\buttons\\fishingrodpurchase"] = ICONS .. "INV_Fishingpole_01",
    ["media\\buttons\\purchaselure"] = ICONS .. "INV_Misc_Orb_03",
    ["media\\lurenoboarder"] = ICONS .. "INV_Misc_Orb_03",
    ["media\\buttons\\journal"] = ICONS .. "INV_Misc_Book_09",
    ["media\\buttons\\settings"] = ICONS .. "INV_Misc_Gear_01",
    ["media\\cooking1"] = ICONS .. "INV_Misc_Food_15",
    ["media\\tc01_toys_and_consumables"] = ICONS .. "INV_Misc_Bag_10",
    ["media\\castbar"] = ICONS .. "Trade_Fishing",
}
local CROP = 0.07 -- (the game's icons have a border of their own: cut off, as the action bar does)

local function Swap(file)
    if type(file) ~= "string" then return nil end
    file = file:lower():gsub("/", "\\")
    if not file:find("foreverfishing", 1, true) then return nil end
    for piece, icon in pairs(SWAP) do
        if file:find(piece, 1, true) then return icon end
    end
    return nil
end

local theirCoords = setmetatable({}, { __mode = "k" }) -- texture -> its own crop, while ours is on it
local busy
local function Follow(t, file)
    if busy then return end
    local icon = Swap(file)
    busy = true
    if icon then
        if not theirCoords[t] then theirCoords[t] = { t:GetTexCoord() } end
        t:SetTexture(icon)
        t:SetTexCoord(CROP, 1 - CROP, CROP, 1 - CROP)
    elseif theirCoords[t] then
        -- (an item's icon now: their crop back)
        t:SetTexCoord(unpack(theirCoords[t]))
        theirCoords[t] = nil
    end
    busy = false
end

local hooked = setmetatable({}, { __mode = "k" })
local function Hook(t)
    if type(t) ~= "table" or not t.SetTexture or hooked[t] then return end
    hooked[t] = true
    hooksecurefunc(t, "SetTexture", function(self, file) Check("Forever Fishing's icons", pcall(Follow, self, file)) end)
    Follow(t, t:GetTexture())
end

local Skin -- (below: the bar in the game's art)

-- its buttons' icons: the tools (named, or kept on Forever Fishing) and the bar's own picture
local function Apply()
    local FF = _G.ForeverFishing
    if type(FF) ~= "table" then return end
    for _, b in ipairs({ FF.gearButton, FF.lureButton, FF.utilityButton, FF.chefButton, FF.journalButton, FF.settingsButton,
        _G.ForeverFishingGearActionButton, _G.ForeverFishingLureActionButton, _G.ForeverFishingUtilityActionButton }) do
        if type(b) == "table" then Hook(b.icon) end
    end
    -- (the row's buttons without a name: each child of the tool row with an icon)
    local tools = _G.ForeverFishingTools
    if type(tools) == "table" and tools.GetChildren then
        for _, b in ipairs({ tools:GetChildren() }) do
            if type(b) == "table" then Hook(rawget(b, "icon")) end
        end
    end
    -- the bar's picture: a texture of its status button showing its own art
    local cast = _G.ForeverFishingStatusButton
    if type(cast) == "table" and cast.GetRegions then
        for _, r in ipairs({ cast:GetRegions() }) do
            if type(r) == "table" and r.GetTexture and Swap(r:GetTexture()) then Hook(r) end
        end
    end
    Skin()
end

-- the bar in the game's art
local DIALOG_BG = "Interface\\DialogFrame\\UI-DialogBox-Background"
local SLOT = "Interface\\Buttons\\UI-Quickslot2"
local BUTTON_UP, BUTTON_DOWN = "Interface\\Buttons\\UI-Panel-Button-Up", "Interface\\Buttons\\UI-Panel-Button-Down"
local ACCENT = { 0.18, 0.78, 0.82 } -- (Forever Fishing's teal, as its key's writing has it)
local GOLD = { 1, 0.82, 0 }

local skinned = setmetatable({}, { __mode = "k" })
local function Fade(t) if type(t) == "table" and t.SetAlpha then t:SetAlpha(0) end end

-- a red game button's three pieces on a button of theirs (its pressed look while held)
local function RedButton(b)
    local parts = {}
    for i, c in ipairs({ { 0, 0.09375 }, { 0.09375, 0.53125 }, { 0.53125, 0.625 } }) do
        local t = b:CreateTexture(nil, "BACKGROUND", nil, 1)
        t:SetTexture(BUTTON_UP)
        t:SetTexCoord(c[1], c[2], 0, 0.6875)
        parts[i] = t
    end
    local l, m, r = parts[1], parts[2], parts[3]
    l:SetPoint("TOPLEFT"); l:SetPoint("BOTTOMLEFT"); l:SetWidth(12)
    r:SetPoint("TOPRIGHT"); r:SetPoint("BOTTOMRIGHT"); r:SetWidth(12)
    m:SetPoint("TOPLEFT", l, "TOPRIGHT"); m:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT")
    local function Look(file) for _, t in ipairs(parts) do t:SetTexture(file) end end
    b:HookScript("OnMouseDown", function() Look(BUTTON_DOWN) end)
    b:HookScript("OnMouseUp", function() Look(BUTTON_UP) end)
end
-- their teal writing as the game's gold (each time they set it)
local function Close(a, b) return type(a) == "number" and math.abs(a - b) < 0.01 end
local function GoldWriting(fs)
    if type(fs) ~= "table" or not fs.SetTextColor then return end
    local function Gold(self, r, g, b)
        if Close(r, ACCENT[1]) and Close(g, ACCENT[2]) and Close(b, ACCENT[3]) then
            busy = true
            self:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
            busy = false
        end
    end
    hooksecurefunc(fs, "SetTextColor", function(self, r, g, b) if not busy then Gold(self, r, g, b) end end)
    if fs.GetTextColor then Gold(fs, fs:GetTextColor()) end
end

function Skin()
    local cast, bind = _G.ForeverFishingStatusButton, _G.ForeverFishingBindButton
    if type(cast) == "table" and cast.CreateTexture and not skinned[cast] then
        skinned[cast] = true
        Fade(rawget(cast, "surface")); Fade(rawget(cast, "stripe"))
        local bg = cast:CreateTexture(nil, "BACKGROUND", nil, -1)
        bg:SetTexture(DIALOG_BG, "REPEAT", "REPEAT")
        if bg.SetHorizTile then bg:SetHorizTile(true); bg:SetVertTile(true) end
        bg:SetAllPoints(cast)
        -- the icon in a slot, as the tools have theirs
        for _, r in ipairs({ cast:GetRegions() }) do
            if type(r) == "table" and hooked[r] and r.GetWidth then
                local slot = cast:CreateTexture(nil, "OVERLAY")
                slot:SetTexture(SLOT)
                local w = r:GetWidth() or 64
                slot:SetSize(w * 83 / 48, w * 83 / 48)
                slot:SetPoint("CENTER", r, "CENTER", 0, -1)
            end
        end
    end
    if type(bind) == "table" and bind.CreateTexture and not skinned[bind] then
        skinned[bind] = true
        Fade(rawget(bind, "surface"))
        -- (its teal border: the frame with a backdrop on it)
        for _, c in ipairs({ bind:GetChildren() }) do
            if type(c) == "table" and c.SetBackdropBorderColor then Fade(c) end
        end
        RedButton(bind)
        GoldWriting(bind.GetFontString and bind:GetFontString())
    end
end

-- (Forever Fishing builds its bar and tools at login, before ours; the tools once more a moment later, should it be late)
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
    Check("Forever Fishing's icons", pcall(Apply))
    C_Timer.After(2, function() Check("Forever Fishing's icons", pcall(Apply)) end)
end)

MasterOptions_ForeverFishing_Icons = { Apply = function() Check("Forever Fishing's icons", pcall(Apply)) end }

end)
