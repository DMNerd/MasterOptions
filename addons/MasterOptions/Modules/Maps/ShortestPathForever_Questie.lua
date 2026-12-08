-- Master Options module: runs when ShortestPathForever and Questie are loaded.
MasterOptions_Module("ShortestPathForever_Questie", { "ShortestPathForever", "Questie" }, function(ADDON)

-- Shift-click on a Questie icon -> a journey there, as on the map around it.
--
-- Shift-click on the map is Shortest Path's journey, but on a quest giver's icon Questie asks whether to hide the quest (and
-- takes a mark you put there yourself off the map). Shortest Path leaves Shift to Questie there and has Alt-click instead: one
-- click, two meanings, a few pixels apart. Now Shift-click journeys on both, on the world map and the minimap; Questie's own
-- is Alt-Shift-click (it only asks for Shift, and Shortest Path's Alt-click wants no Shift). With a chat box open it's Questie's
-- link, as before. Alt picked as Shortest Path's journey key, or its journeys off: nothing is changed.
-- Questie's icons are plain buttons made as needed: the one under the mouse gets our click in front of its own as the mouse
-- button goes down (Questie acts as it comes up).

local S = MasterOptions_Shared
local _, Check = S.ErrorReporters(ADDON)
local OWNER = "Master Options: Questie"

local function Ours()
    if not IsShiftKeyDown() or IsAltKeyDown() or IsControlKeyDown() then return false end
    local db = _G.ShortestPathForeverDB
    if type(db) == "table" and (db.journeyKey == "alt" or db.journey == false) then return false end
    local active = (_G.ChatFrameUtil and ChatFrameUtil.GetActiveWindow) or _G.ChatEdit_GetActiveWindow
    return not (active and active()) and S.PathAPI() ~= nil
end

local function IsIcon(frame)
    if type(frame) ~= "table" or (frame.IsForbidden and frame:IsForbidden()) then return false end
    return type(rawget(frame, "frameId")) == "number" and type(rawget(frame, "miniMapIcon")) == "boolean" and type(rawget(frame, "data")) == "table"
        and type(rawget(frame, "UiMapID")) == "number" and type(rawget(frame, "x")) == "number" and type(rawget(frame, "y")) == "number"
end

local function Journey(icon)
    local name = type(icon.data.Name) == "string" and icon.data.Name ~= "" and icon.data.Name or nil
    if InCombatLockdown() then
        print("|cff4da6ffMaster Options|r: not in a fight: Shortest Path starts no journey then.")
    elseif not S.PathAPI().NavigateRoute(OWNER, { { map = icon.UiMapID, x = icon.x / 100, y = icon.y / 100, title = name } }) then
        print("|cff4da6ffMaster Options|r: Shortest Path can't plan a journey there.")
    end
end

local theirs = setmetatable({}, { __mode = "k" }) -- icon -> Questie's click
local function Click(self, button, ...)
    if button == "LeftButton" and IsIcon(self) and Ours() then
        Check("the journey to a Questie icon", pcall(Journey, self))
        return
    end
    local own = theirs[self]
    if own then return own(self, button, ...) end
end

local function Arm()
    for _, frame in ipairs(GetMouseFoci()) do
        if IsIcon(frame) then
            local own = frame:GetScript("OnClick")
            if own and own ~= Click then
                theirs[frame] = own
                frame:SetScript("OnClick", Click)
            end
        end
    end
end

if type(GetMouseFoci) ~= "function" then return end
local f = CreateFrame("Frame")
f:RegisterEvent("GLOBAL_MOUSE_DOWN")
f:SetScript("OnEvent", function(_, _, button)
    if button == "LeftButton" and IsShiftKeyDown() then Check("Shift-click on a Questie icon", pcall(Arm)) end
end)
end)
