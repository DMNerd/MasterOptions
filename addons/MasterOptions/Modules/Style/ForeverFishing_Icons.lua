-- Master Options module: runs with ForeverFishing.
MasterOptions_Module("ForeverFishing_Icons", { "ForeverFishing" }, function(ADDON)

-- The game's own icons on Forever Fishing's fishing bar and its row of tools.
--
-- Problem: Forever Fishing draws those buttons with pictures of its own (a tackle bag, a pile of gems, a sack, a chef's
-- hat, a book, a cog, a gold fish), which don't look like anything else in the game.
--
-- Fix: each of its pictures shown as the game's icon for the same thing, cut like an action button's icon. It changes
-- them as you fish (a rod or none, lures or none), so the swap is made every time it sets one (hooked on those icons).
-- An item's own icon it shows (the lure you have) is left. Nothing of Forever Fishing's is changed but what's drawn.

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
