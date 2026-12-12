-- Master Options modules: what were separate MasterOptions_<Addon>_<Addon> patch addons, now files in
-- Modules\, each run only when the addons it works with are loaded (soft dependencies) and you haven't turned
-- it off (/mo > Modules; MasterOptionsDB.modulesOff[name] = true).
--
-- A module file is MasterOptions_Module(name, { needed addons }, function(ADDON) ... end). The body runs at
-- Master Options' own ADDON_LOADED: after every addon it works with (they're Master Options' OptionalDeps,
-- so they load first) and after the saved variables are in, but before PLAYER_LOGIN - as the patches ran.
-- ADDON is the old patch's name ("MasterOptions_NeverSell"), so error reports still say which one.
--
-- An old patch folder still installed and enabled does the same job: its module stands aside (else every hook
-- ran twice), and /mo > Problems offers to disable the folder.

local Loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
local GetInfo = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
local EnableState = C_AddOns and C_AddOns.GetAddOnEnableState

local list, byName = {}, {}

local M = { state = {}, list = list }
MasterOptions_Modules = M

function MasterOptions_Module(name, needs, body)
    if byName[name] then return end
    local m = { name = name, full = "MasterOptions_" .. name, needs = needs or {}, body = body }
    list[#list + 1] = m
    byName[name] = m
end

-- the old patch folder of a module: installed and enabled for this character
local function OldFolderOn(full)
    if not GetInfo then return false end
    local ok, name, _, _, _, reason = pcall(GetInfo, full)
    if not ok or not name or reason == "MISSING" then return false end
    local state
    if EnableState then
        local okE, s = pcall(EnableState, full, UnitName("player"))
        state = okE and s
    elseif GetAddOnEnableState then
        local okE, s = pcall(GetAddOnEnableState, UnitName("player"), full)
        state = okE and s
    end
    return (state or 0) > 0
end

local function Missing(m)
    local out = {}
    for _, a in ipairs(m.needs) do if not Loaded(a) then out[#out + 1] = a end end
    return out
end

local function Run()
    MasterOptionsDB = MasterOptionsDB or {}
    local off = type(MasterOptionsDB.modulesOff) == "table" and MasterOptionsDB.modulesOff or {}
    for _, m in ipairs(list) do
        local missing = Missing(m)
        if OldFolderOn(m.full) then
            M.state[m.name] = "old folder"
        elseif off[m.name] then
            M.state[m.name] = "off"
        elseif #missing > 0 then
            M.state[m.name] = "needs " .. table.concat(missing, ", ")
        else
            local ok, err = pcall(m.body, m.full)
            M.state[m.name] = ok and "on" or "error"
            if not ok and MasterOptions_ReportError then MasterOptions_ReportError(m.full, "starting", err) end
        end
    end
end

-- name: "NeverSell" or "MasterOptions_NeverSell"
local function Short(name) return (tostring(name):gsub("^MasterOptions_", "")) end
function M.Has(name) return byName[Short(name)] ~= nil end
function M.IsActive(name) return M.state[Short(name)] == "on" end
function M.State(name) return M.state[Short(name)] end
-- on/off for the next load (hooks can't be taken back mid-session)
function M.IsEnabled(name)
    local off = MasterOptionsDB and MasterOptionsDB.modulesOff
    return not (type(off) == "table" and off[Short(name)])
end
function M.SetEnabled(name, on)
    MasterOptionsDB = MasterOptionsDB or {}
    MasterOptionsDB.modulesOff = type(MasterOptionsDB.modulesOff) == "table" and MasterOptionsDB.modulesOff or {}
    MasterOptionsDB.modulesOff[Short(name)] = (not on) or nil
end
-- /mo <word> commands a module brings (MasterOptions_Shared.Command, from its body: there only while it runs).
-- fn(rest of the line); usage: one line for /mo help
local commands = {}
function M.RegisterCommand(word, fn, usage)
    commands[word:lower()] = { fn = fn, usage = usage }
end
function M.Command(word) return commands[(word or ""):lower()] end
-- The minimap button's right-click menu: what a module brings (MasterOptions_Shared.MenuItem, there only while
-- it runs). item = { text, order, run = fn(), on = fn() -> under way? (a check box: ticking it runs, unticking
-- stops), stop = fn(), shown = fn() -> show it now?, items = fn() -> { { text, run }, ... } (a submenu) }
local menuItems = {}
function M.RegisterMenuItem(id, item)
    menuItems[id] = item
end
local function Safe(fn, ...)
    local ok, v = pcall(fn, ...)
    if not ok then print("|cffff5555Master Options:|r " .. tostring(v)) end
    return ok and v
end
-- fills a menu (Blizzard's MenuUtil root) with the modules' items, by order; how many went in
function M.FillMenu(root)
    local out = {}
    for id, item in pairs(menuItems) do
        if type(item) == "table" and (not item.shown or Safe(item.shown)) then out[#out + 1] = { id = id, item = item } end
    end
    table.sort(out, function(a, b)
        local x, y = a.item.order or 100, b.item.order or 100
        if x ~= y then return x < y end
        return a.id < b.id
    end)
    for _, e in ipairs(out) do
        local item = e.item
        if item.items then
            local sub = root:CreateButton(item.text)
            local subs = Safe(item.items) or {}
            for _, s in ipairs(subs) do sub:CreateButton(s.text, function() Safe(s.run) end) end
            if #subs == 0 then sub:CreateButton("|cff808080(none yet)|r", function() end) end
        elseif item.on then
            root:CreateCheckbox(item.text, function() return Safe(item.on) and true or false end, function()
                if Safe(item.on) then Safe(item.stop) else Safe(item.run) end
            end)
        else
            root:CreateButton(item.text, function() Safe(item.run) end)
        end
    end
    return #out
end
function M.Commands()
    local out = {}
    for word, c in pairs(commands) do out[#out + 1] = { word = word, usage = c.usage } end
    table.sort(out, function(a, b) return a.word < b.word end)
    return out
end

function M.Names()
    local out = {}
    for _, m in ipairs(list) do out[#out + 1] = m.name end
    return out
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent", function(_, _, name)
    if name ~= "MasterOptions" then return end
    f:UnregisterEvent("ADDON_LOADED")
    Run()
end)
