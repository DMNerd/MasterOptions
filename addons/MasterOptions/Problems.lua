-- Master Options: the health check - addons that can't load, leftover copies of our patches, settings pointing at
-- addons that aren't there (the Problems section of /mo, and once at login).

local _, MO = ...
-- from the files before this one
local BAG, GM, GMRefreshBagIcons, Loaded, SPK, SetBagPlugin = MO.BAG, MO.GM, MO.GMRefreshBagIcons, MO.Loaded, MO.SPK, MO.SetBagPlugin

---------------------------------------------------------------------------
-- Health check: addons that can't load, leftover copies of our patches, and settings that point at
-- addons which aren't there. Shown at the top of /mo (with a fix where there is one) and once at login.
---------------------------------------------------------------------------
local AO = C_AddOns or {}
local NumAddOns   = AO.GetNumAddOns or GetNumAddOns
local AddOnInfo   = AO.GetAddOnInfo or GetAddOnInfo
local AddOnDeps   = AO.GetAddOnDependencies or GetAddOnDependencies
local IsLOD       = AO.IsAddOnLoadOnDemand or IsAddOnLoadOnDemand
local function Exists(name)
    if AO.DoesAddOnExist then return AO.DoesAddOnExist(name) end
    local ok, _, _, _, _, reason = pcall(AddOnInfo, name)
    return ok and reason ~= "MISSING"
end
local function AddonEnabled(name)
    local who = UnitName("player")
    local state = AO.GetAddOnEnableState and AO.GetAddOnEnableState(name, who)
    if state == nil and GetAddOnEnableState then state = GetAddOnEnableState(who, name) end
    return (state or 0) > 0
end
local function SetAddonEnabled(name, on)
    local fn = on and (AO.EnableAddOn or EnableAddOn) or (AO.DisableAddOn or DisableAddOn)
    if fn then fn(name) end
end

-- our patches before they got the MasterOptions_ prefix: an old copy left installed loads twice
local RENAMED = { "CheapUpgrades_Baganator", "GearMatic_Baganator" }
-- our patches for Mastercraft (discontinued; retired in 2.22.0), as separate addons from before they became modules
local RETIRED = { "Mastercraft_Baganator", "OpenMapTweaks_Mastercraft", "MasterOptions_OpenMapTweaks_Mastercraft",
    "MasterOptions_Mastercraft_Baganator", "MasterOptions_Mastercraft_Keep", "MasterOptions_Mastercraft_VendorSell",
    "MasterOptions_Mastercraft_BankMats", "MasterOptions_Mastercraft_FishingView", "MasterOptions_Mastercraft_Chattynator",
    "MasterOptions_Mastercraft_Auctionator" }

-- Baganator plugin ids -> the addon(s) that register them
local BAG_JUNK_OWNER = {
    gearmatic = "MasterOptions_GearMatic_Baganator", enhanceqol_vendor = { "EnhanceQoL", "EnhanceQoLVendor" },
    selljunk = "SellJunk", scrap = "Scrap", vendor = "Vendor", dejunk = "Dejunk", peddler = "Peddler",
}
local BAG_UPGRADE_OWNER = { pawn = "Pawn", gearmatic_upgrade = "GearMatic", simple_item_levels = "SimpleItemLevel" }
local function OwnerLoaded(o)
    if type(o) == "table" then
        for _, n in ipairs(o) do if Loaded(n) then return true end end
        return false
    end
    return Loaded(o)
end

-- (MO.ShowErrorText: the copy window, made with the window in Window.lua)

-- Each check: { name, function(add, out) }. add(id, text, fixLabel, fix) adds a problem (unless ignored); out is
-- the list itself, for a row with more to it (the errors row). Run one by one, each on its own: one that fails
-- doesn't keep the others from being looked at.
local CHECKS = {}

-- 0. errors in Master Options or our patches (ErrorLog.lua): Copy for a bug report, Clear when done
CHECKS[#CHECKS + 1] = { "errors", function(_, out)
    local log = _G.MasterOptions_ErrorLog
    local errs = log and log.List() or {}
    if #errs > 0 then
        local lines = {}
        for i = 1, math.min(3, #errs) do
            local e = errs[i]
            local msg = (e.msg or "?"):gsub("^.-AddOns[/\\][^/\\]+[/\\]", ""):gsub("\n.*", "")
            if #msg > 110 then msg = msg:sub(1, 107) .. "..." end
            lines[#lines + 1] = ("|cffffd200%s|r%s: %s%s"):format(e.addon or "?", e.where and (" (" .. e.where .. ")") or "",
                msg, (e.count or 1) > 1 and ("  |cff9d9d9dx" .. e.count .. "|r") or "")
        end
        if #errs > 3 then lines[#lines + 1] = ("|cff9d9d9d+%d more|r"):format(#errs - 3) end
        out[#out + 1] = {
            id = "errors", fixLabel = "Copy", noReload = true, ignoreLabel = "Clear",
            text = ("%d error%s in Master Options' patches (Copy gives the full text for a bug report):\n%s"):format(
                #errs, #errs > 1 and "s" or "", table.concat(lines, "\n")),
            fix = function() if MO.ShowErrorText then MO.ShowErrorText() end end,
            onIgnore = function() log.Clear() end,
        }
    end
end }

-- 1. enabled addons that didn't load
CHECKS[#CHECKS + 1] = { "addons that didn't load", function(add)
    for i = 1, (NumAddOns and NumAddOns() or 0) do
        local name, _, _, _, reason = AddOnInfo(i)
        if name and not name:find("^Blizzard_") and AddonEnabled(name) and not Loaded(name)
            and not (IsLOD and IsLOD(i)) then
            local missing, off = {}, {}
            if AddOnDeps then
                for _, dep in ipairs({ AddOnDeps(i) }) do
                    if not Exists(dep) then missing[#missing + 1] = dep
                    elseif not AddonEnabled(dep) then off[#off + 1] = dep end
                end
            end
            local disable = function() SetAddonEnabled(name, false) end
            if #missing > 0 then
                add("missing:" .. name, ("%s needs %s, which isn't installed."):format(name, table.concat(missing, ", ")), "Disable", disable)
            elseif #off > 0 then
                add("depoff:" .. name, ("%s needs %s, which is disabled."):format(name, table.concat(off, ", ")), "Enable",
                    function() for _, d in ipairs(off) do SetAddonEnabled(d, true) end end)
            elseif reason == "INTERFACE_VERSION" then
                add("outdated:" .. name, ("%s is out of date for this game version and doesn't load."):format(name), "Disable", disable)
            elseif reason and reason ~= "DEMAND_LOADED" and reason ~= "DISABLED" then
                add("noload:" .. name, ("%s didn't load (%s)."):format(name, _G["ADDON_" .. reason] or reason), "Disable", disable)
            end
        end
    end
end }

-- 1b. a module that didn't start although every addon it needs is installed, enabled and loaded now: that addon
-- loaded after Master Options (not one of its optional dependencies), so it wasn't there when the modules started -
-- Master Options' own mistake (Spoken_Bosses until 2.14.1: Spoken's stories on Dungeon Journal's map never showed)
CHECKS[#CHECKS + 1] = { "modules that didn't start", function(add)
    local mods = _G.MasterOptions_Modules
    for _, m in ipairs(mods and mods.list or {}) do
        local state = mods.State(m.name)
        if type(state) == "string" and state:find("^needs ") and #m.needs > 0 then
            local late = true
            for _, n in ipairs(m.needs) do
                if not (Exists(n) and AddonEnabled(n) and Loaded(n)) then late = false break end
            end
            if late then
                add("latemodule:" .. m.name, ("The module %s didn't start: %s loaded after Master Options. That's Master Options' to fix - please report it (Problems > Copy has the details)."):format(
                    m.name, table.concat(m.needs, ", ")))
            end
        end
    end
end }

-- 2. old copies of our patches
CHECKS[#CHECKS + 1] = { "old copies", function(add)
    for _, old in ipairs(RENAMED) do
        if Exists(old) then
            add("old:" .. old, ("Old copy %s is still installed (now built into Master Options). Delete its folder from Interface\\AddOns."):format(old),
                AddonEnabled(old) and "Disable" or nil, function() SetAddonEnabled(old, false) end)
        end
    end
    for _, old in ipairs(RETIRED) do
        if Exists(old) then
            add("retired:" .. old, ("%s is no longer supported (Mastercraft is discontinued). Delete its folder from Interface\\AddOns."):format(old),
                AddonEnabled(old) and "Disable" or nil, function() SetAddonEnabled(old, false) end)
        end
    end
end }

-- 2b. our patch addons from before they became modules of Master Options: while one is installed and
-- enabled its module stands aside (else every hook ran twice)
CHECKS[#CHECKS + 1] = { "old patch addons", function(add)
    local mods = _G.MasterOptions_Modules
    for _, short in ipairs(mods and mods.Names() or {}) do
        local old = "MasterOptions_" .. short
        if Exists(old) then
            add("oldmodule:" .. old, ("%s is now built into Master Options. Disable the old addon (then delete its folder from Interface\\AddOns) so its module can take over after a reload."):format(old),
                AddonEnabled(old) and "Disable" or nil, function() SetAddonEnabled(old, false) end)
        end
    end
end }

-- 3. entries a protection patch added, left behind after the patch was turned off or removed
CHECKS[#CHECKS + 1] = { "leftover entries", function(add)
    local dci = _G.DCI_CharDB
    if Loaded("DeleteCheapestItem") and not Loaded("MasterOptions_DeleteCheapestItem_Protect")
        and type(dci) == "table" and type(dci.moProtected) == "table" and next(dci.moProtected) then
        add("leftover:dci", "DeleteCheapestItem still ignores items the Protect patch added (it's off now).", "Remove", function()
            local list = dci.IgnoredItems or {}
            for id in pairs(dci.moProtected) do
                for i = #list, 1, -1 do if list[i] == id then table.remove(list, i) end end
            end
            dci.moProtected = nil
        end)
    end
    local gdb = _G.GearMaticDB
    if Loaded("GearMatic") and type(gdb) == "table" and type(gdb.moKeep) == "table" and next(gdb.moKeep) then
        add("leftover:gmkeep", "GearMatic's never-sell list still has materials Master Options' Mastercraft Keep module added (retired now).", "Remove", function()
            for id in pairs(gdb.moKeep) do if gdb.sellIgnore then gdb.sellIgnore[id] = nil end end
            gdb.moKeep = nil
        end)
    end
    -- (moSell: a vendor visit's marks - CraftersJournal_VendorSell's now, Mastercraft_VendorSell's before 2.22.0; taken
    -- off when the vendor closes, so left only by a visit cut short, or by the retired module)
    local mf = _G.MerchantFrame
    local merchant = mf and mf.IsShown and mf:IsShown()
    if Loaded("GearMatic") and not merchant and type(gdb) == "table" and type(gdb.moSell) == "table" and next(gdb.moSell) then
        add("leftover:gmsell", "GearMatic's \"always sell\" list still has items Master Options added for one vendor visit (what Crafter's Journal - or before, Mastercraft - said to vendor).", "Remove", function()
            for id in pairs(gdb.moSell) do if gdb.sellMark then gdb.sellMark[id] = nil end end
            gdb.moSell = nil
        end)
    end
end }

-- Crafter's Journal's own error log (CraftersJournalDB.errorLog: what the game blocked or forbade it, always; its Lua
-- errors with /cj errors record): the last week's, here with ours - a blocked action can be another addon's taint
-- (ours too) blamed on it. Clear empties its log (as /cj errors clear); Ignore hides it until a newer one.
local CJ_ERRORS_DAYS = 7
CHECKS[#CHECKS + 1] = { "Crafter's Journal errors", function(add)
    local db = _G.CraftersJournalDB
    if not (Loaded("CraftersJournal") and type(db) == "table" and type(db.errorLog) == "table") then return end
    local since, recent, newest = time() - CJ_ERRORS_DAYS * 86400, {}, 0
    for _, e in ipairs(db.errorLog) do
        if type(e) == "table" and (tonumber(e.last) or 0) >= since then
            recent[#recent + 1] = e
            newest = math.max(newest, tonumber(e.last) or 0)
        end
    end
    if #recent == 0 then return end
    table.sort(recent, function(a, b) return (a.last or 0) > (b.last or 0) end)
    local lines = {}
    for i = 1, math.min(3, #recent) do
        local e = recent[i]
        local msg = tostring(e.msg or "?"):gsub("\n.*", "")
        if #msg > 110 then msg = msg:sub(1, 107) .. "..." end
        lines[#lines + 1] = ("|cffffd200%s|r: %s%s"):format(tostring(e.kind or "?"), msg,
            (e.count or 1) > 1 and ("  |cff9d9d9dx" .. e.count .. "|r") or "")
    end
    if #recent > 3 then lines[#lines + 1] = ("|cff9d9d9d+%d more|r"):format(#recent - 3) end
    add("cjerrors:" .. newest, ("Crafter's Journal logged %d error%s this week (/cj errors lists them all; a blocked action can be another addon's doing):\n%s"):format(
        #recent, #recent == 1 and "" or "s", table.concat(lines, "\n")),
        "Clear", function() db.errorLog = nil end)
end }

-- Details in a chat tab: it hooks the game's chat tabs (FCF_SetWindowName, FCF_Close), which Chattynator
-- replaces with its own - the two can't work together
CHECKS[#CHECKS + 1] = { "Details in a chat tab", function(add)
    local det = _G.Details
    if Loaded("Details") and Loaded("Chattynator") and type(det) == "table" and type(det.chat_tab_embed) == "table"
        and det.chat_tab_embed.enabled then
        add("details:chatembed", "Details is set to sit in a chat tab, but Chattynator replaces the game's chat tabs. Turn Details' chat tab off.", "Turn off", function()
            if det.chat_embed and det.chat_embed.SetTabSettings then
                pcall(det.chat_embed.SetTabSettings, det.chat_embed, det.chat_tab_embed.tab_name or "", false)
            end
            det.chat_tab_embed.enabled = false
        end)
    end
end }

-- BetterBlizzFrames options that move the same minimap / chat pieces as OpenMap_MiniMap / Chattynator
CHECKS[#CHECKS + 1] = { "BetterBlizzFrames", function(add)
    local bbf = _G.BetterBlizzFramesDB
    if Loaded("BetterBlizzFrames") and type(bbf) == "table" then
        local clashes = {
            { "classicMinimap", "OpenMap_MiniMap", "its classic minimap re-skin" },
            { "foreverMinimapTweaks", "OpenMap_MiniMap", "its minimap tweaks (scale, position, title, mail)" },
            { "hideMinimapButtons", "OpenMap_MiniMap", "hiding minimap buttons (OpenMap_MiniMap's tray holds them)" },
            { "hideMinimap", "OpenMap_MiniMap", "hiding the minimap" },
            { "hideChatButtons", "Chattynator", "hiding the chat buttons (Chattynator moves them into its own bar)" },
        }
        for _, c in ipairs(clashes) do
            local key, other, what = c[1], c[2], c[3]
            if bbf[key] == true and Loaded(other) then
                add("bbf:" .. key, ("BetterBlizzFrames' %s works on the same frames as %s - the two will fight. Turn it off in BetterBlizzFrames."):format(what, other),
                    "Turn off", function() bbf[key] = false end)
            end
        end
    end
end }

-- addons a newer patch of ours now does the job of
-- (the ones without the MasterOptions_ prefix are older "local patch" addons: the loader doesn't
-- see them, so their module would run as well)
CHECKS[#CHECKS + 1] = { "replaced addons", function(add)
    local mods = _G.MasterOptions_Modules
    for old, new in pairs({ OpenMap_NoDungeonMap = "MasterOptions_DungeonJournal_OpenMap",
                            CheapUpgrades_Baganator = "MasterOptions_CheapUpgrades_Baganator" }) do
        if Exists(old) and (Exists(new) or (mods and mods.Has(new))) then
            add("replaced:" .. old, ("%s is no longer needed: %s does the same. Disable it, then delete its folder."):format(old, new),
                AddonEnabled(old) and "Disable" or nil,
                function() SetAddonEnabled(old, false); if Exists(new) then SetAddonEnabled(new, true) end end)
        end
    end
end }

-- Pawn without Pawn Forever: GearMatic's weights, CheapUpgrades' badges, the quest reward pick and Baganator's
-- upgrade arrow all follow the scales Pawn shows, and Pawn's stock Classic scales aren't made for WoW Forever
-- (enabled but not loaded yet is left to the "didn't load" check above, or to the reload after Enable)
CHECKS[#CHECKS + 1] = { "Pawn Forever", function(add)
    if Loaded("Pawn") and not Exists("Pawn_Forever") then
        add("pawnforever:missing", "Pawn is installed without Pawn Forever, so stat weights (GearMatic, CheapUpgrades, quest rewards, bag upgrade arrows) come from Pawn's stock Classic scales. Install Pawn Forever for weights made for WoW Forever.")
    elseif Loaded("Pawn") and not AddonEnabled("Pawn_Forever") then
        add("pawnforever:off", "Pawn Forever is disabled, so stat weights (GearMatic, CheapUpgrades, quest rewards, bag upgrade arrows) come from Pawn's stock Classic scales.",
            "Enable", function() SetAddonEnabled("Pawn_Forever", true) end)
    end
end }

-- Companion addons made for one version of the addon they extend
CHECKS[#CHECKS + 1] = { "companion versions", function(add)
    local Meta = AO.GetAddOnMetadata or _G.GetAddOnMetadata
    local function Field(name, key)
        local ok, v = pcall(Meta, name, key)
        return ok and type(v) == "string" and v:match("^%s*(.-)%s*$") or nil
    end
    -- BetterBetterBlizzPlates opens its window only for the BetterBlizzPlates version it names
    -- (X-BetterBlizzPlates-Version; BetterBlizzPlates' own Version carries a leading "v")
    if Meta and Loaded("BetterBetterBlizzPlates") and Loaded("BetterBlizzPlates") then
        local want, have = Field("BetterBetterBlizzPlates", "X-BetterBlizzPlates-Version"), Field("BetterBlizzPlates", "Version")
        have = have and have:gsub("^[vV]", "")
        if want and have and want ~= have then
            add("bbbp:version", ("BetterBetterBlizzPlates is made for BetterBlizzPlates %s, and you have %s - its options window stays closed until BetterBetterBlizzPlates is updated for it (BetterBlizzPlates' own options still work)."):format(want, have))
        end
    end
    -- Questie needs QuestieDB, at the contract its .toc names (X-QuestieDB-Contract): the same check Questie
    -- makes at login (Modules/VersionCheckDB.lua), here with the rest
    if Loaded("Questie") then
        local need = tonumber(Field("Questie", "X-QuestieDB-Contract") or "")
        if not Loaded("QuestieDB") then
            if Exists("QuestieDB") and not AddonEnabled("QuestieDB") then
                add("questiedb:off", "QuestieDB is turned off, so Questie has no quest data. Turn it on and reload.",
                    "Enable", function() SetAddonEnabled("QuestieDB", true) end)
            elseif not Exists("QuestieDB") then
                add("questiedb:missing", "QuestieDB isn't installed, so Questie has no quest data. Reinstall Questie (QuestieDB comes with it).")
            end
        elseif need then
            local lib = _G.LibQuestieDB
            local ok, supported = false, nil
            if type(lib) == "table" and type(lib.RequireContract) == "function" then ok, supported = pcall(lib.RequireContract, need) end
            local have = Field("QuestieDB", "Version") or "?"
            if not (ok and supported == true) then
                add("questiedb:contract", ("This Questie needs QuestieDB's data contract %d, which QuestieDB %s doesn't give - Questie may show no quests. Update Questie and QuestieDB together."):format(need, have))
            end
        end
    end
end }

-- Sparkles_Forever
CHECKS[#CHECKS + 1] = { "Sparkles", function(add)
    local spk = SPK()
    -- Sparkles' "Enemy plates at corpses" (corpseEnemyPlates) lends enemy nameplates for 2 s at a corpse while they're
    -- off - and BetterBlizzPlates writes every change to them into its nameplate toggles as your choice
    -- (BBP.SaveNameplateToggleCVar): a logout or reload in a fight in those 2 s, or BBP changing toggle sets meanwhile,
    -- leaves enemy plates on for good. Only when BBP keeps enemy plates off somewhere and picks such changes up.
    local bbp = _G.BetterBlizzPlatesDB
    if spk and spk.corpseEnemyPlates == true and Loaded("BetterBlizzPlates") and type(bbp) == "table"
        and bbp.avoidCVarPickup ~= true then
        local off = false
        for k, set in pairs(bbp) do
            if type(k) == "string" and k:find("^nameplateToggles_") and type(set) == "table"
                and set.nameplateShowEnemies == false then off = true break end
        end
        if off then
            add("sparkles:corpseplates", "Sparkles lends enemy nameplates for a moment at corpses (\"Enemy plates at corpses\"), and BetterBlizzPlates saves every change to them as your choice - a logout or reload in a fight at a corpse leaves enemy plates on for good. Turn Sparkles' corpse plates off (BetterBlizzPlates keeps your enemy plate choice).",
                "Turn off", function() spk.corpseEnemyPlates = false end)
        end
    end
end }

-- ShortestPathForever's arrow off with nothing in its place: since its 1.49.4 the arrow off also takes the game's
-- waypoint marker away, so Master Options' old "Navigation arrow: Game's marker only" left nothing on screen to follow
-- (TomTom's arrow, when TomTom is there, still points the way)
CHECKS[#CHECKS + 1] = { "ShortestPathForever", function(add)
    local d = _G.ShortestPathForeverDB
    if Loaded("ShortestPathForever") and type(d) == "table" and d.arrow == false and d.destinationPin ~= true
        and not Loaded("TomTom") then
        add("spf:nopointer", "Shortest Path's arrow is off, and since ShortestPathForever 1.49.4 that also hides the game's waypoint marker - nothing on screen points the way on a journey. Turn on its pin over the destination (Navigation arrow: Destination pin only).",
            "Turn on the pin", function() MO.ArrowSet("Destination pin only") end)
    end
end }

-- 4. Baganator settings pointing at addons that aren't loaded
CHECKS[#CHECKS + 1] = { "Baganator", function(add)
    local p = BAG()
    if p then
        local j = p.junk_plugin
        if BAG_JUNK_OWNER[j] and not OwnerLoaded(BAG_JUNK_OWNER[j]) then
            add("bagjunk:" .. j, ("Baganator's junk coin is set to \"%s\", whose addon isn't loaded (so only greys are marked)."):format(j), "Reset",
                function() SetBagPlugin(p, "junk", Loaded("MasterOptions_GearMatic_Baganator") and "gearmatic" or "poor_quality") end)
        end
        local u = p.upgrade_plugin
        if BAG_UPGRADE_OWNER[u] and not OwnerLoaded(BAG_UPGRADE_OWNER[u]) then
            add("bagupgrade:" .. u, ("Baganator's upgrade plugin is set to \"%s\", whose addon isn't loaded."):format(u), "Reset",
                function() SetBagPlugin(p, "upgrade", (Loaded("Pawn") and "pawn") or (Loaded("GearMatic") and "gearmatic_upgrade") or "none") end)
        end
        -- GearMatic 6.10's "Gold coin" vendor badge is the same icon as Baganator's junk coin ("will be sold")
        local gs = GM()
        if gs and gs.vendorMarkerStyle == "coin" and gs.bestGoldShowVendor ~= false and p.junk_plugin ~= "none" then
            add("bagcoin:gearmatic", "GearMatic's vendor badge is the gold coin, the same icon as Baganator's junk coin - so a coin in your bags may mean \"sold\" or only \"worth most at a vendor\". Switch GearMatic's badge to the gold $.",
                "Use Gold $", function() gs.vendorMarkerStyle = "dollar"; GMRefreshBagIcons() end)
        end
    end
end }

-- keys bound to an addon that's gone: the game keeps the binding, and the key does nothing (not even what it did before).
-- Such a command isn't among the game's bindings and has no name; bound to a button, spell, macro or item: not looked at
local KEYS = { "SPACE", "TAB", "INSERT", "DELETE", "HOME", "END", "PAGEUP", "PAGEDOWN", "BUTTON3", "BUTTON4", "BUTTON5", "MOUSEWHEELUP",
    "MOUSEWHEELDOWN" }
for c in ("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-=[];',./\\`"):gmatch(".") do KEYS[#KEYS + 1] = c end
for i = 1, 12 do KEYS[#KEYS + 1] = "F" .. i end
for i = 0, 9 do KEYS[#KEYS + 1] = "NUMPAD" .. i end
local MODIFIERS = { "", "SHIFT-", "CTRL-", "ALT-", "CTRL-SHIFT-", "ALT-SHIFT-", "ALT-CTRL-" }
local SUCCESSOR = { LFGHOWITSHOULDBE_TOGGLE = { "LFGForever", "LFGFOREVER_TOGGLE", "LFG Forever" } }
CHECKS[#CHECKS + 1] = { "keys of addons that are gone", function(add, out)
    if not (GetBindingAction and GetNumBindings and GetBinding and SetBinding and SaveBindings and GetCurrentBindingSet) then return end
    local known = {}
    for i = 1, GetNumBindings() do known[GetBinding(i) or ""] = true end
    if not next(known, next(known)) then return end -- (not read yet)
    local keys, commands = {}, {}
    for _, modifier in ipairs(MODIFIERS) do
        for _, key in ipairs(KEYS) do
            local command = GetBindingAction(modifier .. key)
            if type(command) == "string" and command:find("^[%u%d_]+$") and command ~= "NONE" and not known[command]
                and not _G["BINDING_NAME_" .. command] then
                if not keys[command] then keys[command] = {}; commands[#commands + 1] = command end
                table.insert(keys[command], modifier .. key)
            end
        end
    end
    table.sort(commands)
    for _, command in ipairs(commands) do
        local mine, new = keys[command], SUCCESSOR[command]
        if new and not (Loaded(new[1]) and known[new[2]]) then new = nil end
        local before = #out
        add("deadkey:" .. command, ("%s %s nothing: bound to %s, from an addon that's gone or turned off.%s"):format(table.concat(mine, ", "),
            #mine > 1 and "do" or "does", command, new and (" Rebind: it opens " .. new[3] .. ".") or " Free it, then give it something else in the game's Keybindings."),
            new and "Rebind" or "Free it", function()
                if InCombatLockdown() then print("|cffffd200Master Options:|r not in a fight: the game changes no keys then.") return end
                for _, key in ipairs(mine) do SetBinding(key, new and new[2] or nil) end
                SaveBindings(GetCurrentBindingSet())
            end)
        if out[before + 1] then out[before + 1].noReload = true end
    end
end }

local function Problems()
    local ignored = (MasterOptionsDB and MasterOptionsDB.ignoredProblems) or {}
    local out = {}
    local function add(id, text, fixLabel, fix)
        if not ignored[id] then out[#out + 1] = { id = id, text = text, fixLabel = fixLabel, fix = fix } end
    end
    for _, check in ipairs(CHECKS) do
        local ok, err = pcall(check[2], add, out)
        -- (a row here, not the error log: a new error there refreshes this list - and would fail again)
        if not ok then add("check:" .. check[1], ("Master Options couldn't check %s: %s"):format(check[1], tostring(err))) end
    end
    return out
end

-- for the files after this one
MO.Problems = Problems
