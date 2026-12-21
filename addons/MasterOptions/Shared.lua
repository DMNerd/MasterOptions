-- Master Options: checks used by more than one file (MasterOptions.lua and the modules). Loaded before them.
-- Each reads another addon only, and answers false / nil when that addon isn't there.
local S = {}
MasterOptions_Shared = S

---------------------------------------------------------------------------
-- Errors: a module's caught errors go to Master Options' error log (/mo > Problems)
--   local Report, Check = MasterOptions_Shared.ErrorReporters(ADDON)
--   Report(where, err)             logs err
--   Check(where, pcall(fn, ...))   logs the error when the call failed; passes the call's results through
---------------------------------------------------------------------------
function S.ErrorReporters(addon)
    local function Report(where, ...)
        local r = _G.MasterOptions_ReportError
        if r then r(addon, where, ...) end
    end
    local function Check(where, ok, ...)
        if not ok then Report(where, ...) end
        return ok, ...
    end
    return Report, Check
end

---------------------------------------------------------------------------
-- Small helpers every part uses
---------------------------------------------------------------------------
-- An addon of someone else's, loaded (true / false)
local function AddOnLoaded(name)
    local f = (C_AddOns and C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded
    return f and f(name) and true or false
end
S.AddOnLoaded = AddOnLoaded

-- Items: the C_Item function where the client has it, else the old global
S.GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo
S.GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant

-- GearMatic: its namespace (the global GearMatic), its AceDB profile, its account-wide table (GearMaticDB)
function S.GearMatic() local g = _G.GearMatic; return type(g) == "table" and g or nil end
function S.GearMaticProfile()
    local g = S.GearMatic()
    return g and type(g.db) == "table" and type(g.db.profile) == "table" and g.db.profile or nil
end
-- GearMatic's three "best gold" badges (vendor $, auction price tag, disenchant marker) make way for Crafter's Journal's advice
-- icons: turned off once, what they were kept in MasterOptionsDB.bestGoldWas[GearMatic profile] - one you turn on again
-- stays on, and they come back when the icons go.
local BEST_GOLD = { "bestGoldShowVendor", "bestGoldShowAuction", "bestGoldShowDisenchant" }
local function BestGoldWas()
    MasterOptionsDB = MasterOptionsDB or {}
    local all = type(MasterOptionsDB.bestGoldWas) == "table" and MasterOptionsDB.bestGoldWas or {}
    MasterOptionsDB.bestGoldWas = all
    local db = S.GearMatic().db
    local ok, name = pcall(function() return db:GetCurrentProfile() end)
    return all, ok and type(name) == "string" and name or "Default"
end
local function BestGoldRedraw()
    if type(_G.MasterOptions_GMRefreshBagIcons) == "function" then pcall(_G.MasterOptions_GMRefreshBagIcons) end
end
-- picked: the icons were just turned on (else a login with them on: nothing to do once it was done)
function S.BestGoldOff(picked)
    local p = S.GearMaticProfile()
    if not p then return end
    local all, name = BestGoldWas()
    if all[name] and not picked then return end
    if not all[name] then
        local was, anyOn = {}, false
        for _, k in ipairs(BEST_GOLD) do was[k] = p[k]; anyOn = anyOn or p[k] ~= false end
        -- (all off at a login: Master Options did that before it kept what they were - GearMatic's default, on)
        all[name] = (anyOn or picked) and was or {}
    end
    for _, k in ipairs(BEST_GOLD) do p[k] = false end
    BestGoldRedraw()
end
function S.BestGoldBack()
    local p = S.GearMaticProfile()
    if not p then return end
    local all, name = BestGoldWas()
    local was = all[name]
    if type(was) ~= "table" then return end
    for _, k in ipairs(BEST_GOLD) do if p[k] == false and was[k] ~= false then p[k] = true end end
    all[name] = nil
    BestGoldRedraw()
end
-- a badge you picked on or off yourself: that's what it comes back as
function S.BestGoldPicked(key, on)
    if not S.GearMaticProfile() then return end
    local all, name = BestGoldWas()
    if type(all[name]) == "table" then all[name][key] = on end
end
function S.GearMaticDB() local d = _G.GearMaticDB; return type(d) == "table" and d or nil end

-- Baganator corner icons of ours: a texture in a frame of its own, kept above the item's cooldown sweep (a frame
-- over the button: a texture on the button itself went under it - a lock on a Hearthstone on cooldown didn't show).
-- CornerIcon(button, size) for a widget's onInit; RaiseCornerIcon(icon) in its onUpdate (Baganator hides, shows and
-- re-parents a corner's frame as it lays it out, which can drop it back to the button's level).
function S.CornerIcon(button, size)
    local f = CreateFrame("Frame", nil, button)
    f:SetSize(size, size)
    f.tex = f:CreateTexture(nil, "OVERLAY")
    f.tex:SetAllPoints()
    f.button = button
    return f
end
function S.RaiseCornerIcon(f)
    local b = type(f) == "table" and f.button
    if not (b and b.GetFrameLevel and f.SetFrameLevel) then return end
    local cd = b.Cooldown
    local level = math.max(b:GetFrameLevel() or 0, cd and cd.GetFrameLevel and cd:GetFrameLevel() or 0)
    if (f:GetFrameLevel() or 0) <= level then f:SetFrameLevel(level + 2) end
end

-- Baganator: redraw its item buttons (junk coins, corner icons). One for every caller, a moment after the first
-- ask, so several changes at once redraw once. iconsOnly: just the corner icons - else it also sorts every item into its
-- categories again (the costly part), for what changes junk or a category (the never-sell list, loadouts, a new scan).
local bagRefreshPending, bagRefreshAll = false, false
function S.RefreshBagButtons(iconsOnly)
    if not iconsOnly then bagRefreshAll = true end
    if bagRefreshPending then return end
    bagRefreshPending = true
    C_Timer.After(0.2, function()
        local all = bagRefreshAll
        bagRefreshPending, bagRefreshAll = false, false
        local b = _G.Baganator
        local api = b and b.API
        if not (api and type(api.RequestItemButtonsRefresh) == "function") then return end
        local reasons = type(b.Constants) == "table" and b.Constants.RefreshReason
        local icons = not all and type(reasons) == "table" and reasons.ItemWidgets
        if icons then pcall(api.RequestItemButtonsRefresh, { icons }) else pcall(api.RequestItemButtonsRefresh) end
    end)
end

-- fn(tooltip, itemID) as an item's tooltip is filled (the mouse's and a clicked link's), out of combat
local function TooltipItemID(tooltip, data)
    if type(data) == "table" and type(data.id) == "number" then return data.id end
    local link
    if tooltip.GetItem then link = select(2, tooltip:GetItem()) end
    if not link then return nil end
    local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    return instant and instant(link) or tonumber(link:match("item:(%d+)"))
end

function S.OnItemTooltip(fn)
    local function OnItem(tooltip, data)
        if InCombatLockdown and InCombatLockdown() then return end
        local id = TooltipItemID(tooltip, data)
        if id then fn(tooltip, id) end
    end
    if TooltipDataProcessor and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
            if tooltip == GameTooltip or tooltip == ItemRefTooltip then OnItem(tooltip, data) end
        end)
    else
        for _, tt in ipairs({ GameTooltip, ItemRefTooltip }) do
            if tt and tt.HookScript then tt:HookScript("OnTooltipSetItem", function(self) OnItem(self) end) end
        end
    end
end

-- fn once, a moment after the first of any number of calls: soon = Debounce(fn, 1); soon() / soon(0.2)
function S.Debounce(fn, defaultDelay)
    local pending = false
    return function(delay)
        if pending then return end
        pending = true
        C_Timer.After(type(delay) == "number" and delay or defaultDelay or 0, function() -- (an event's or a callback's argument isn't one)
            pending = false
            fn()
        end)
    end
end

-- A module's /mo command: /mo <word> ... calls fn(the rest of the line); usage is its line in /mo help
function S.Command(word, fn, usage)
    local m = _G.MasterOptions_Modules
    if m and m.RegisterCommand then m.RegisterCommand(word, fn, usage) end
end

-- A module's own ADDON_LOADED, run now: Master Options starts a module after the saved variables are in, so the
-- setup it did on that event as a separate addon happens here. (frame.OnEvent: the sandbox tests' frames)
function S.ReplayAddonLoaded(frame, addon)
    local h = frame.GetScript and frame:GetScript("OnEvent") or frame.OnEvent
    if h then h(frame, "ADDON_LOADED", addon) end
end

-- A module's line in the minimap button's right-click menu (Modules.lua's RegisterMenuItem says what item holds)
function S.MenuItem(id, item)
    local m = _G.MasterOptions_Modules
    if m and m.RegisterMenuItem then m.RegisterMenuItem(id, item) end
end

-- This character, as Master Options keys it in its saves: "First Last-Realm" (WoW Forever: first and last name,
-- and an empty realm name)
function S.CharacterKey()
    local first, last = UnitName("player")
    return (first or "?") .. ((last and last ~= "") and (" " .. last) or "") .. "-" .. (GetRealmName() or "")
end

-- GearMatic's spec (its token, lower case, no spaces or _) -> CheapUpgrades' spec keys, per class
S.GM_TO_CU_SPECS = {
    WARRIOR = { arms = { "ARMS" }, fury = { "FURY" }, protection = { "PROT" } },
    PALADIN = { holy = { "HOLY" }, protection = { "PROT" }, retribution = { "RET" } },
    HUNTER = { beastmastery = { "BM" }, marksmanship = { "MM" }, survival = { "SV", "SVMELEE" } },
    ROGUE = { assassination = { "ASSA" }, combat = { "COMBAT" }, subtlety = { "SUB" } },
    PRIEST = { discipline = { "DISC" }, holy = { "HOLY" }, shadow = { "SHADOW" } },
    SHAMAN = { elemental = { "ELE" }, enhancement = { "ENH" }, restoration = { "RESTO" } },
    MAGE = { arcane = { "ARCANE" }, fire = { "FIRE" }, frost = { "FROST" } },
    WARLOCK = { affliction = { "AFFLI" }, demonology = { "DEMO" }, destruction = { "DESTRO" } },
    DRUID = { balance = { "BALANCE" }, feraldps = { "CAT" }, feral = { "CAT" }, feraltank = { "BEAR" },
              restoration = { "RESTO" } },
}
-- a GearMatic scale's spec token: its specToken, else spec, else name - no spaces or _, lower case ("Beast Mastery" ->
-- "beastmastery"; a spec key with the class in front, "ROGUE_Subtlety", keeps it: "roguesubtlety")
function S.GearMaticSpecToken(scale)
    local t = type(scale) == "table" and (scale.specToken or scale.spec or scale.name)
    return type(t) == "string" and t:gsub("[%s_]", ""):lower() or nil
end
-- whether a GearMatic scale is CheapUpgrades' spec `cuKey` (for the player's class)
function S.GearMaticScaleIs(scale, cuKey)
    local _, class = UnitClass("player")
    local map = class and S.GM_TO_CU_SPECS[class]
    local tok = S.GearMaticSpecToken(scale)
    if not (map and tok) then return false end
    tok = tok:gsub("^" .. class:lower(), "") -- ("ROGUE_Subtlety": the class in front)
    for _, k in ipairs(map[tok] or {}) do if k == cuKey then return true end end
    return false
end

-- Dual spec: the talent set in use (1 without dual spec), as GearMatic reads it
local function ActiveTalentSet()
    local csi = _G.C_SpecializationInfo
    if type(csi) == "table" and type(csi.GetActiveSpecGroup) == "function" then
        local ok, g = pcall(csi.GetActiveSpecGroup)
        g = ok and tonumber(g)
        if g and g >= 1 then return math.floor(g) end
    end
    return 1
end
-- the spec GearMatic scores you as (CheapUpgrades' key), remembered for the talent set in use - so the other set's
-- spec is known after you have played it once (talents of a set not in use can't be read on WoW Forever)
function S.RecordSetSpec(main)
    if type(main) ~= "string" then return end
    MasterOptionsDB = MasterOptionsDB or {}
    local t = type(MasterOptionsDB.specBySet) == "table" and MasterOptionsDB.specBySet or {}
    MasterOptionsDB.specBySet = t
    local k = S.CharacterKey()
    t[k] = type(t[k]) == "table" and t[k] or {}
    t[k][ActiveTalentSet()] = main
end
-- your other talent set's spec, when it isn't this one's, or nil
function S.OtherSetSpec()
    local t = MasterOptionsDB and MasterOptionsDB.specBySet
    local mine = type(t) == "table" and t[S.CharacterKey()]
    if type(mine) ~= "table" then return nil end
    local active = ActiveTalentSet()
    local cur = mine[active]
    for set, key in pairs(mine) do
        if set ~= active and type(key) == "string" and key ~= cur then return key end
    end
    return nil
end

-- This character's off-spec (/mo > Upgrades > Your off-spec): CheapUpgrades' spec key, or nil for none. Picked
-- there, or (the default) your other talent set's spec.
function S.OffSpecPick() -- (what's saved: nil = your other talent set, "none", or a spec key)
    local t = MasterOptionsDB and MasterOptionsDB.offSpec
    local v = type(t) == "table" and t[S.CharacterKey()]
    return type(v) == "string" and v ~= "" and v or nil
end
function S.OffSpec()
    local v = S.OffSpecPick()
    if v == "none" then return nil end
    return v or S.OtherSetSpec()
end
function S.SetOffSpec(pick)
    MasterOptionsDB = MasterOptionsDB or {}
    MasterOptionsDB.offSpec = type(MasterOptionsDB.offSpec) == "table" and MasterOptionsDB.offSpec or {}
    MasterOptionsDB.offSpec[S.CharacterKey()] = pick or nil
    if S.GearVerdictsChanged then S.GearVerdictsChanged() end
end
-- its name in a word, for a narrow place ("Resto", "Prot", "BM"), or nil without an off-spec
function S.OffSpecShort()
    local key = S.OffSpec()
    if not key then return nil end
    if key == "SVMELEE" then key = "SV" end
    return #key <= 2 and key or (key:sub(1, 1) .. key:sub(2):lower())
end
-- The spec CheapUpgrades' bag slots and new-gear alerts show in this talent set (its Display page, 0.18.21:
-- chardb.bagSpec[set]): the one you play, or "+N%" could be the off-spec's. One you chose there ("Every ticked spec"
-- too) stays: only what Master Options set is moved. True when it changed.
local function BagSpecFollows(chardb, main)
    local cu = _G.CheapUpgrades
    if type(cu) ~= "table" or type(cu.BagSpecKey) ~= "function" then return false end
    local all = type(MasterOptionsDB.cuBagSpec) == "table" and MasterOptionsDB.cuBagSpec or {}
    MasterOptionsDB.cuBagSpec = all
    local k, set = S.CharacterKey(), ActiveTalentSet()
    all[k] = type(all[k]) == "table" and all[k] or {}
    local map = type(chardb.bagSpec) == "table" and chardb.bagSpec or {}
    if map[set] ~= all[k][set] then return false end -- (nil, nil: never set by either)
    if map[set] == main then return false end
    map[set], all[k][set] = main, main
    chardb.bagSpec = map
    return true
end

-- CheapUpgrades' ticked specs set to exactly `main` and your off-spec (a third one unticked), its bag slots to `main`;
-- `main` remembered for this talent set. True when something changed.
function S.WatchMainAndOffSpec(chardb, main)
    S.RecordSetSpec(main)
    local want = { [main] = true }
    local off = S.OffSpec()
    if off then want[off] = true end
    local bags = off ~= nil and off ~= main and BagSpecFollows(chardb, main)
    local cur = type(chardb.watchSpecs) == "table" and chardb.watchSpecs or {}
    local same = true
    for k, v in pairs(cur) do if v and not want[k] then same = false end end
    for k in pairs(want) do if not cur[k] then same = false end end
    if same then return bags end
    chardb.watchSpecs = want
    return true
end

-- Master Options' own version and author, from its .toc (one place: the window title, /mo > Thanks, the game's
-- Options page and the minimap button all show them)
function S.About()
    local meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or _G.GetAddOnMetadata
    local function Get(key)
        local ok, v = pcall(meta, "MasterOptions", key)
        return ok and type(v) == "string" and v ~= "" and v or nil
    end
    local version, author = meta and Get("Version") or "?", meta and Get("Author") or "DMNerd"
    return version, author, ("Master Options %s  |cff9d9d9dby %s|r"):format(version, author)
end

-- How many of an item are in this character's bank and the account bank: Syndicator's record (Baganator's own data, kept
-- between sessions, so it's known away from the bank too); without it, the game's count with the bank
local function CountBank(itemID)
    local api = _G.Syndicator and _G.Syndicator.API
    local count = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
    if type(api) == "table" and type(api.GetInventoryInfoByItemID) == "function" and type(api.GetCurrentCharacter) == "function" then
        local ok, info = pcall(api.GetInventoryInfoByItemID, itemID, true, false)
        local okC, me = pcall(api.GetCurrentCharacter)
        if ok and okC and type(info) == "table" and me then
            local n = 0
            for _, c in ipairs(type(info.characters) == "table" and info.characters or {}) do
                local full = tostring(c.character) .. ((c.realmNormalized or "") ~= "" and ("-" .. c.realmNormalized) or "")
                if full == me then n = n + (tonumber(c.bank) or 0) end
            end
            return n + (type(info.warband) == "table" and tonumber(info.warband[1]) or 0)
        end
    end
    if not count then return 0 end
    local ok, all = pcall(count, itemID, true, false, true, true)
    return ok and math.max(0, (all or 0) - (count(itemID, false) or 0)) or 0
end
-- (a shopping list asks for every row, several times as it's drawn: the counts kept for a second)
local bankCounts, bankCountsAt = {}, 0
function S.BankCount(itemID)
    local now = GetTime and GetTime() or 0
    if now == 0 or now - bankCountsAt >= 1 then bankCounts, bankCountsAt = {}, now end
    local n = bankCounts[itemID]
    if not n then
        n = CountBank(itemID)
        bankCounts[itemID] = n
    end
    return n
end
function S.BankCountsChanged() bankCounts = {} end
-- What your other characters of this faction have of an item (bags, bank, mail), by Syndicator's record: { { name, class
-- = its class in your language, count } }, the most first
local function CountAlts(itemID)
    local out = {}
    local api = _G.Syndicator and _G.Syndicator.API
    if not (type(api) == "table" and type(api.GetInventoryInfoByItemID) == "function" and type(api.GetCurrentCharacter) == "function") then return out end
    local ok, info = pcall(api.GetInventoryInfoByItemID, itemID, true, true)
    local okC, me = pcall(api.GetCurrentCharacter)
    if not (ok and okC and type(info) == "table") then return out end
    local classes = _G.LOCALIZED_CLASS_NAMES_MALE
    for _, c in ipairs(type(info.characters) == "table" and info.characters or {}) do
        local full = tostring(c.character) .. ((c.realmNormalized or "") ~= "" and ("-" .. c.realmNormalized) or "")
        local n = (tonumber(c.bags) or 0) + (tonumber(c.bank) or 0) + (tonumber(c.mail) or 0)
        if full ~= me and n > 0 then
            out[#out + 1] = { name = tostring(c.character), class = type(classes) == "table" and classes[c.className or ""] or nil, count = n }
        end
    end
    table.sort(out, function(a, b) if a.count ~= b.count then return a.count > b.count end return a.name < b.name end)
    return out
end
local altCounts, altCountsAt = {}, 0 -- (they don't change while you play this one, but for what you mail)
function S.AltCounts(itemID)
    local now = GetTime and GetTime() or 0
    if now == 0 or now - altCountsAt >= 30 then altCounts, altCountsAt = {}, now end
    local list = altCounts[itemID]
    if not list then
        list = CountAlts(itemID)
        altCounts[itemID] = list
    end
    return list
end
-- When this character last had the bank open on this computer (Syndicator's record is the computer's: a bank changed on
-- another one isn't known here until you open it): seconds ago, or nil when not seen yet; and in words, "3 days ago"
function S.BankSeen()
    MasterOptionsDB = MasterOptionsDB or {}
    MasterOptionsDB.bankSeen = type(MasterOptionsDB.bankSeen) == "table" and MasterOptionsDB.bankSeen or {}
    MasterOptionsDB.bankSeen[S.CharacterKey()] = time()
end
function S.BankSeenAgo()
    local t = MasterOptionsDB and MasterOptionsDB.bankSeen
    local at = type(t) == "table" and tonumber(t[S.CharacterKey()])
    return at and math.max(0, time() - at) or nil
end
function S.BankSeenText()
    local ago = S.BankSeenAgo()
    if not ago then return nil end
    local n, unit = math.floor(ago / 86400), "day"
    if n < 1 then n, unit = math.floor(ago / 3600), "hour" end
    if n < 1 then return "just now" end
    return ("%d %s%s ago"):format(n, unit, n == 1 and "" or "s")
end
-- Crafter's Journal counts your bank (Vendor and bank; MasterOptionsDB.cjBank ~= false) - with Syndicator's record only
function S.CraftersJournalCountsBank()
    return not (MasterOptionsDB and MasterOptionsDB.cjBank == false) and type(_G.Syndicator) == "table"
        and type(_G.Syndicator.API) == "table"
end

-- One of Questie's modules (QuestieLoader:ImportModule), or nil
function S.QuestieModule(name)
    local ql = _G.QuestieLoader
    if not (type(ql) == "table" and type(ql.ImportModule) == "function") then return nil end
    local ok, m = pcall(ql.ImportModule, ql, name)
    return ok and type(m) == "table" and m or nil
end

---------------------------------------------------------------------------
-- Gear to keep (selling, deleting)
---------------------------------------------------------------------------
-- Gear to keep: Master Options' own check (Pawn.lua: MasterOptions_GearKeeps - the upgrade judges' word, and
-- GearMatic's best for any of your specs with GearMatic_SpecKeep). true, and why - or false.
function S.KeepsGear(link)
    if type(_G.MasterOptions_GearKeeps) == "function" then return _G.MasterOptions_GearKeeps(link) end
    return false
end

local GM = S.GearMatic

-- Bound to you alone (soulbound, not account-bound): it can never go to an alt. nil = can't tell.
function S.Soulbound(bag, slot, link)
    local get = C_Container and C_Container.GetContainerItemInfo
    local ok, info = pcall(get or error, bag, slot)
    if not ok or type(info) ~= "table" or info.isBound == nil then return nil end
    if not info.isBound then return false end
    -- account-bound items (bind types 7-9) travel to alts
    local l = link or info.hyperlink
    local bindType = l and select(14, S.GetItemInfo(l))
    if type(bindType) == "number" and bindType >= 7 then return false end
    return true
end

-- What you carry, by item: { [itemID] = { { bag, slot, info } } } (info: C_Container.GetContainerItemInfo's)
function S.BagSlots()
    local out = {}
    for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4 do
        for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local id = info and info.itemID
            if id then
                out[id] = out[id] or {}
                table.insert(out[id], { bag, slot, info })
            end
        end
    end
    return out
end

-- A quest needs it, it starts one, or it teaches you something: GearMatic's reason to keep a bag slot's item
-- (BestGold.KeptOnPurpose - its own selling asks it, but not for what's marked "always sell"); nil: none, or no GearMatic
function S.QuestKeeps(link, bag, slot)
    local gm = S.GearMatic()
    local bg = gm and gm.BestGold
    if type(bg) ~= "table" or type(bg.KeptOnPurpose) ~= "function" or type(link) ~= "string" then return nil end
    local ok, why = pcall(bg.KeptOnPurpose, link, bag, slot)
    if not ok or not why then return nil end
    return type(why) == "string" and why or "a quest needs it"
end

-- Gear you can't use yet, but will (GearMatic has no verdict on it before): the level it needs, above yours (within: at
-- most so many levels above); with learn, 0 for what you could use now had you learned its armor or weapon type. Greens
-- and better; nil: usable now, never for your class, or GearMatic can't say
function S.GearForLater(link, within, learn)
    local gm = S.GearMatic()
    local c = gm and gm.Compat
    local info = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo
    if type(c) ~= "table" or type(c.CanClassEverWearItem) ~= "function" or not (info and UnitLevel and UnitClass) then return nil end
    local name, _, quality, _, minLevel = info(link)
    local level = UnitLevel("player") or 0
    minLevel = tonumber(minLevel) or 0
    if not name or (tonumber(quality) or 0) < 2 or (within and minLevel > level + within) then return nil end
    if minLevel <= level then
        if not learn or type(c.CanWearItem) ~= "function" then return nil end
        local okW, wear = pcall(c.CanWearItem, link)
        if not okW or wear then return nil end
        minLevel = 0
    end
    local ok, ever = pcall(c.CanClassEverWearItem, select(2, UnitClass("player")), level, link)
    return ok and ever and minLevel or nil
end
local SOON = 5 -- levels: gear for you within these is kept

-- GearMatic's own verdict on a bag slot: an upgrade (for you or an alt), best in slot, or in an equipment set.
-- An upgrade only for an alt doesn't keep a soulbound piece: it can't be sent to them. true, and why (for /mo vendor)
-- (noSets: equipment sets left to the asker's addon - DeleteCheapestItem hides them itself since 1.14.0)
-- Its "no" can be its budget per frame spent (S.GearVerdict - likely right after looting, when it redraws the bags): then
-- the verdict itself is asked, now (S.GearVerdictNow) or, wait = true, in the background - meanwhile it's kept, third
-- return true (asked again: S.OnGearVerdicts).
function S.GearMaticKeeps(link, bag, slot, itemID, noSets, wait)
    local gm = GM()
    if not gm then return false end
    local bo = gm.BagOverlay
    if bo and bo.MarkerVerdict then
        local ok, v = pcall(bo.MarkerVerdict, link, bag, slot)
        if ok and type(v) == "table" and not (v.upgrade or v.skull or v.alt) then
            local real
            if wait then real = S.GearVerdictSoon(link) else real = S.GearVerdictNow(link) end
            if real == nil then return true, "GearMatic: not worked out yet", true end
            v = real or v
        end
        if ok and type(v) == "table" then
            if v.upgrade then return true, "GearMatic: an upgrade for you" end
            if v.skull then return true, "GearMatic: best in slot" end
            if v.alt and S.Soulbound(bag, slot, link) ~= true then
                return true, "GearMatic: an upgrade for one of your alts (not soulbound)"
            end
        end
        local later = S.GearForLater(link, SOON)
        if later then return true, ("for you at level %d"):format(later) end
    end
    local va = gm.VendorAutomation
    if va and va.InEquipmentSet and not noSets then
        local ok, inSet = pcall(va.InEquipmentSet, bag, slot, itemID)
        if ok and inSet then return true, "in an equipment set" end
    end
    return false
end

-- GearMatic loadouts: { [itemID] = true } for every item in them
function S.GearMaticLoadoutIDs()
    local ids = {}
    local gm = GM()
    local store = gm and gm.Loadouts and gm.Loadouts.Store
    if not (store and store.List and store.Get) then return ids end
    local ok, names = pcall(store.List)
    for _, name in ipairs(ok and names or {}) do
        local e = store.Get(name)
        for _, s in pairs(type(e) == "table" and e.slots or {}) do
            if type(s) == "table" and s.itemID then ids[s.itemID] = true end
        end
    end
    return ids
end

---------------------------------------------------------------------------
-- Upgrades
---------------------------------------------------------------------------
-- Same rule as CheapUpgrades' own Bigger(): an empty slot (no %) beats any %.
local function Bigger(a, b)
    if not b then return true end
    if not a.pct then return b.pct ~= nil end
    return b.pct ~= nil and a.pct > b.pct
end

-- CheapUpgrades' badge for an item ("+23%" in its colour, or "NEW" for an empty slot): the text, false when it
-- isn't an upgrade for a spec you watch, nil while CheapUpgrades isn't ready (ask again later)
function S.CheapUpgradesBadge(link)
    local best = S.CheapUpgradesBest(link)
    if not best then return best end
    local textOk, text = pcall(_G.CheapUpgrades.Bags and _G.CheapUpgrades.Bags.BadgeText, best)
    if not textOk or type(text) ~= "string" or text == "" then return false end
    return text
end

-- CheapUpgrades' biggest upgrade for an item over the specs its bag slots show - since 0.18.21 one can be chosen per
-- talent set (CU:BagInfo; with an off-spec Master Options chooses the one you play: S.WatchMainAndOffSpec), else every
-- spec you watch: its info ({ pct = 0.23 } - pct nil for an
-- empty slot), false: no upgrade, nil while CheapUpgrades isn't ready
function S.CheapUpgradesBest(link)
    local cu = _G.CheapUpgrades
    if type(cu) ~= "table" or type(cu.WatchedInfo) ~= "function" then return false end
    if not cu.ctx then return nil end
    if type(link) ~= "string" or link == "" then return false end
    local ok, list = pcall(type(cu.BagInfo) == "function" and cu.BagInfo or cu.WatchedInfo, cu, link)
    if not ok or type(list) ~= "table" then return nil end
    local best
    for _, e in ipairs(list) do
        if e.info and e.info.state == "upgrade" and Bigger(e.info, best) then best = e.info end
    end
    return best or false
end

-- What gear is to you, in a few words, by whoever judges upgrades; v: GearMatic's verdict on it (S.GearVerdictNow, ...Soon).
-- " (upgrade +12%)" green, " (+8% Resto)" blue for your off-spec, "" for neither; nil: Pawn hasn't got the item yet
function S.UpgradeMark(link, v)
    local pawn = _G.MasterOptions_Pawn
    local judge = type(pawn) == "table" and type(pawn.Judge) == "function" and pawn.Judge() or nil
    local up, pct = v and v.upgrade, nil
    if judge == "Pawn" then
        pct = pawn.UpgradePercent(link)
        if pct == false then return nil end
        up, pct = pct ~= nil, pct and pct * 100
    elseif up then
        local best = S.CheapUpgradesBest(link)
        pct = type(best) == "table" and tonumber(best.pct) or nil
    end
    if up then return (" |cff1eff00(upgrade%s)|r"):format(pct and (" +%.0f%%"):format(pct) or "") end
    if v and v.off then return (" |cff66ccff(+%.0f%% %s)|r"):format(v.off.pct, S.OffSpecShort() or v.off.spec) end
    return ""
end

-- GearMatic's verdict on a piece of gear, worked out now: { upgrade = for you, alt = for one of your other characters
-- only, skull = best in slot }; nil: the item's data isn't here yet; false: GearMatic can't say (not there, its marks
-- turned off, an error).
-- Not just BagOverlay.MarkerVerdict: that shares a budget per frame with GearMatic's bags (10 ms), and once it's spent
-- answers "no upgrade" for what it hasn't worked out. DebugFreshColor is the same verdict without budget or cache - so
-- for one item (a loot roll), or a few a frame (S.GearVerdictSoon), never a whole list at once.
local function FreshJudge()
    local gm = _G.GearMatic
    local bo = type(gm) == "table" and gm.BagOverlay
    return type(bo) == "table" and type(bo.DebugFreshColor) == "function" and gm.UPGRADE_COLOR_GREEN ~= nil and bo.DebugFreshColor or nil
end
function S.GearVerdict(link)
    local gm = _G.GearMatic
    local bo = type(gm) == "table" and gm.BagOverlay
    if type(bo) ~= "table" or type(bo.MarkerVerdict) ~= "function" or type(link) ~= "string" then return false end
    local profile = type(gm.db) == "table" and gm.db.profile
    if type(profile) == "table" and (not profile.autoDetect or profile.autoDetectOtherContexts == false) then return false end
    local fresh = FreshJudge()
    if not fresh then
        local ok, v = pcall(bo.MarkerVerdict, link)
        if not ok or type(v) ~= "table" then return false end
        return { upgrade = v.upgrade == true, alt = v.alt == true, skull = v.skull == true }
    end
    local ok, color, notReady = pcall(fresh, link)
    if not ok then return false end
    if notReady then return nil end
    local out = { upgrade = color == gm.UPGRADE_COLOR_GREEN, alt = color ~= nil and color == gm.UPGRADE_COLOR_YELLOW, skull = false }
    local rank = gm.BiSRank
    local okB, bis = false, nil
    if type(rank) == "table" and type(rank.IsPlayerBiS) == "function" then okB, bis = pcall(rank.IsPlayerBiS, link) end
    if okB and bis then
        local okV, v = pcall(bo.MarkerVerdict, link)
        out.skull = okV and type(v) == "table" and v.skull == true
    end
    return out
end

-- The same for lists (Dungeon Journal's loot, Pattern Market), with .off = { spec, pct } when it's no upgrade for the
-- spec you play but is for your off-spec (S.OffSpec; GearMatic_SpecKeep's BestFor). Worked out a few items a frame and
-- kept until your gear, level or talents change: nil while it isn't (asked again when S.OnGearVerdicts' functions are
-- called: fn(cleared), cleared = every verdict is out of date), false when GearMatic can't say.
do
    local STEP_MS, STEP_ITEMS, TELL_EVERY = 4, 20, 0.5
    local known, queued, queue, head = {}, {}, {}, 1
    local listeners, running, told, watching = {}, false, 0, false
    local function Judge(link)
        local v = S.GearVerdict(link)
        local specs = _G.MasterOptions_GearMaticSpecKeeps
        if v and not v.upgrade and S.OffSpec() and type(specs) == "table" and type(specs.BestFor) == "function" then
            v.off = specs.BestFor(link)[1]
        end
        return v
    end
    local function Tell(cleared)
        told = GetTime and GetTime() or 0
        for _, fn in ipairs(listeners) do pcall(fn, cleared) end -- (each reports its own errors)
    end
    local function Step()
        if InCombatLockdown and InCombatLockdown() then C_Timer.After(1, Step); return end -- (not in a fight)
        local clock = _G.debugprofilestop
        local from, n = clock and clock() or 0, 0
        while queue[head] do
            local link = queue[head]
            queue[head], head = nil, head + 1
            queued[link] = nil
            local v = Judge(link)
            if v ~= nil then known[link] = v end -- (nil: its data isn't here - asked again by whoever shows it)
            n = n + 1
            if n >= STEP_ITEMS or (clock and clock() - from >= STEP_MS) then break end
        end
        if queue[head] then
            if (GetTime and GetTime() or 0) - told >= TELL_EVERY then Tell(false) end
            C_Timer.After(0, Step)
        else
            queue, head, running = {}, 1, false
            Tell(false)
        end
    end
    function S.GearVerdictsChanged()
        known, queued, queue, head = {}, {}, {}, 1
        Tell(true)
    end
    local function Watch()
        if watching then return end
        watching = true
        local f = CreateFrame("Frame")
        for _, e in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED",
            "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_LEVEL_UP" }) do pcall(f.RegisterEvent, f, e) end
        -- (a moment later, once for several: GearMatic reads your new gear or talents first)
        local soon = S.Debounce(function() S.GearVerdictsChanged() end, 1)
        f:SetScript("OnEvent", function() soon() end)
    end
    function S.OnGearVerdicts(fn) listeners[#listeners + 1] = fn end
    -- one item's, at once (kept too): nil only while its data isn't here
    function S.GearVerdictNow(link)
        if not FreshJudge() then return S.GearVerdict(link) end
        Watch()
        local v = known[link]
        if v == nil then
            v = Judge(link)
            if v ~= nil then known[link] = v end
        end
        return v
    end
    function S.GearVerdictSoon(link)
        if not FreshJudge() then return Judge(link) end -- (a GearMatic without it: its budgeted answer, at once)
        Watch()
        local v = known[link]
        if v ~= nil then return v end
        if not queued[link] then
            queued[link] = true
            queue[#queue + 1] = link
            if not running then
                running, told = true, GetTime and GetTime() or 0
                C_Timer.After(0, Step)
            end
        end
        return nil
    end
end

---------------------------------------------------------------------------
-- OpenMap_MiniMap: the profile in use - the named one its Profiles page has picked (2.x: db.use, in db.profiles; the same
-- for every character), before that this character's own (OpenMap keyed it on the first name), or the shared one (Default)
---------------------------------------------------------------------------
function S.OpenMapMiniMapProfile()
    local db = _G.OpenMapMiniMapDB
    if type(db) ~= "table" then return nil end
    local named = db.use and type(db.profiles) == "table" and db.profiles[db.use]
    if type(named) == "table" then return named end
    local first = UnitName("player")
    local c = first and type(db.char) == "table" and db.char[first .. "-" .. (GetRealmName() or "")]
    if type(c) == "table" and c.own and type(c.profile) == "table" then return c.profile end
    return type(db.profile) == "table" and db.profile or nil
end

-- Its map frame (Frame.body: the rectangle the minimap has at full size, a child of the minimap's parent) and its border
-- frame. It keeps both to itself: found as the child there holding a frame with .texture and four .lines. nil until made.
function S.OpenMapMiniMapFrames()
    local parent = Minimap and Minimap:GetParent()
    if not parent then return nil end
    for _, c in ipairs({ parent:GetChildren() }) do
        for _, e in ipairs({ c:GetChildren() }) do
            if type(e.lines) == "table" and #e.lines == 4 and e.texture then return c, e end
        end
    end
end

---------------------------------------------------------------------------
-- OpenMap: the spot it was last told to follow (its TrackPoint: a pin followed, Dungeon Journal's Show on Map),
-- until its ClearPin. OpenMap itself defines "followed" by where the game's waypoint is, but ShortestPathForever's
-- journey moves that waypoint along the way - so a pin's clearing was missed when matched by the waypoint
-- (Dungeon Journal's mark removed, the journey cleared). Watched from login (S.WatchOpenMapFollow).
---------------------------------------------------------------------------
local followed, followHooked
local NEAR = 5e-4

local function OpenMapWorldMap()
    local om = _G.OpenMap
    local mod = type(om) == "table" and type(om.GetModule) == "function" and om:GetModule("worldmap")
    return type(mod) == "table" and mod or nil
end
S.OpenMapWorldMap = OpenMapWorldMap

function S.WatchOpenMapFollow()
    if followHooked then return true end
    local mod = OpenMapWorldMap()
    if not (mod and type(mod.TrackPoint) == "function") then return false end
    followHooked = true
    hooksecurefunc(mod, "TrackPoint", function(mapID, x, y) followed = { mapID, x, y } end)
    if type(mod.ClearPin) == "function" then hooksecurefunc(mod, "ClearPin", function() followed = nil end) end
    return true
end

local function Same(mapID, x, y, m2, x2, y2)
    return mapID ~= nil and mapID == m2 and x and x2 and y and y2
        and math.abs(x - x2) < NEAR and math.abs(y - y2) < NEAR or false
end

-- whether OpenMap follows the spot now: the one it was told to follow, and either the game's waypoint still on it
-- or ShortestPathForever's journey for it (owner "OpenMap:Pin") still under way. Not followed any more (another
-- journey took over, OpenMap stopped it itself): false, so clearing it can't clear someone else's waypoint
function S.OpenMapFollows(mapID, x, y)
    local mod = OpenMapWorldMap()
    if not mod then return false end
    local wm, wx, wy = nil, nil, nil
    if type(mod.WaypointPoint) == "function" then wm, wx, wy = mod.WaypointPoint() end
    if Same(mapID, x, y, wm, wx, wy) then return true end
    if not (followed and Same(mapID, x, y, followed[1], followed[2], followed[3])) then return false end
    local spf = _G.ShortestPathForever
    local api = type(spf) == "table" and spf.API
    if not (type(api) == "table" and type(api.CurrentStop) == "function") then return false end
    local ok, stop = pcall(api.CurrentStop, "OpenMap:Pin")
    return ok and stop ~= nil
end

-- the spot OpenMap was last told to follow (map, x, y), else where the game's waypoint is
function S.OpenMapFollowed()
    if followed then return followed[1], followed[2], followed[3] end
    local mod = OpenMapWorldMap()
    if mod and type(mod.WaypointPoint) == "function" then return mod.WaypointPoint() end
end

---------------------------------------------------------------------------
-- OpenMap's pins, as our modules place and clear them (DungeonJournal_ShowOnMap, ShortestPathForever_OpenMapPins):
-- straight into OpenMap's pin list (OpenMapDB: worldmap -> pins), in its own format - one way for all of them.
-- Each module keeps its own record of the pins it placed; a pin removed by any of them is forgotten by all
-- (OpenMapPins.OnRemove).
---------------------------------------------------------------------------
local Pins = {}
S.OpenMapPins = Pins
local NOTE_MAX = 160

-- OpenMap's world map module with its pin list, or nil
function Pins.Module()
    local mod = OpenMapWorldMap()
    if mod and type(mod.db) == "table" and type(mod.db.pins) == "table" and type(mod.db.pins.list) == "table" then return mod end
end

function Pins.Near(a, b) return type(a) == "number" and type(b) == "number" and math.abs(a - b) < NEAR end
local function Round(v) return math.floor(v * 1e4 + 0.5) / 1e4 end

-- a pin's note: one line, no "|" (OpenMap's escapes), long dashes as " - ", at most 160 bytes (cut whole characters)
function Pins.Note(text)
    text = tostring(text or ""):gsub("%c", " "):gsub("|", "/")
    text = text:gsub("%s*\226\128\148%s*", " - "):gsub("%s*\226\128\147%s*", " - ")
    if #text > NOTE_MAX then text = text:sub(1, NOTE_MAX):gsub("[\192-\255][\128-\191]*$", "") end
    return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- the pin at a spot: OpenMap's own lookup, else one within a hair of it
function Pins.Find(mod, map, x, y)
    if mod.PinAt then
        local p = mod.PinAt(map, x, y)
        if p then return p end
    end
    for _, p in ipairs(mod.db.pins.list) do
        if p.map == map and Pins.Near(p.x, x) and Pins.Near(p.y, y) then return p end
    end
end

-- a new pin (colour: OpenMap's 1 gold, 2 red, 3 green, 4 blue, 5 purple; from: where it came from, OpenMap shows it)
function Pins.Add(mod, map, x, y, note, color, from)
    local pins = mod.db.pins
    pins.nextId = pins.nextId or 1
    local p = { id = pins.nextId, map = map, x = Round(x), y = Round(y), note = note, color = color, from = from,
                at = time and time() or nil }
    pins.nextId = pins.nextId + 1
    table.insert(pins.list, p)
    if mod.db.pinsHidden and mod.SetPinsHidden then pcall(mod.SetPinsHidden, false) end -- (else it would be out of sight)
    if mod.RefreshPins then pcall(mod.RefreshPins) end
    return p
end

-- fn(pinID): a pin was removed - forget it
local removedCallbacks = {}
function Pins.OnRemove(fn) removedCallbacks[#removedCallbacks + 1] = fn end

-- the pin out of OpenMap's list, its sketches with it, and out of every module's record (the caller refreshes)
function Pins.Remove(mod, p)
    local list = mod.db.pins.list
    for i = #list, 1, -1 do if list[i] == p then table.remove(list, i) end end
    if mod.DropSketches and p.id then pcall(mod.DropSketches, p.id) end
    if p.id then
        for _, fn in ipairs(removedCallbacks) do pcall(fn, p.id) end
    end
end

---------------------------------------------------------------------------
-- Master Options' look for its own frames on others' maps (the minimap's zone bar and coordinates tab; the dungeon
-- chooser is the game's BasicFrameTemplate itself): the /mo window's header (the game's BasicFrameTemplate title bar - Details' title bar matches it),
-- else a grey gradient like it, darker at the top
---------------------------------------------------------------------------
local HEAD_TOP, HEAD_BOTTOM = { 0.06, 0.06, 0.06 }, { 0.18, 0.18, 0.175 }
-- a texture filled as the /mo window's header: its texture copied (atlas, or file and coords), else a gradient
local function TitleLike(tex)
    local src = _G.MasterOptionsFrame and _G.MasterOptionsFrame.TitleBg
    if not src then return false end
    local atlas = src.GetAtlas and src:GetAtlas()
    if atlas and tex.SetAtlas then
        tex:SetAtlas(atlas, false)
        if tex.SetHorizTile and src.GetHorizTile then tex:SetHorizTile(src:GetHorizTile() and true or false) end
        return true
    end
    local file = src.GetTexture and src:GetTexture()
    if not file then return false end
    tex:SetTexture(file)
    if src.GetTexCoord then tex:SetTexCoord(src:GetTexCoord()) end
    if src.GetVertexColor then tex:SetVertexColor(src:GetVertexColor()) end
    return true
end

function S.HeaderFill(tex)
    if TitleLike(tex) then return end
    tex:SetColorTexture(1, 1, 1, 1)
    local t, b = HEAD_TOP, HEAD_BOTTOM
    if _G.CreateColor and tex.SetGradient
        and pcall(tex.SetGradient, tex, "VERTICAL", _G.CreateColor(b[1], b[2], b[3], 1), _G.CreateColor(t[1], t[2], t[3], 1)) then
        return
    end
    if tex.SetGradientAlpha and pcall(tex.SetGradientAlpha, tex, "VERTICAL", b[1], b[2], b[3], 1, t[1], t[2], t[3], 1) then
        return
    end
    tex:SetColorTexture((t[1] + b[1]) / 2, (t[2] + b[2]) / 2, (t[3] + b[3]) / 2, 1)
end


-- a map marker's tooltip, as OpenMap's and Questie's: the name in gold, its lines in white, a hint in grey, and
-- whose marker it is last, small and grey
function S.MarkerTooltip(owner, title, lines, hint, source)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(title or "", 1, 0.82, 0)
    for _, l in ipairs(lines or {}) do GameTooltip:AddLine(l, 1, 1, 1, true) end
    if hint then GameTooltip:AddLine(hint, 0.6, 0.6, 0.6, true) end
    GameTooltip:AddLine(source and ("Master Options - " .. source) or "Master Options", 0.5, 0.5, 0.5)
    GameTooltip:Show()
end

-- copper as the game writes money (coin icons), "1g 20s 5c" where it can't
function S.Money(c)
    if GetMoneyString then return GetMoneyString(math.floor(c + 0.5), true) end
    return ("%dg %ds %dc"):format(math.floor(c / 10000), math.floor(c / 100) % 100, math.floor(c) % 100)
end

---------------------------------------------------------------------------
-- The auction house's scans, read once for every Master Options tab that lists from them (Cheap Disenchants, Cheap
-- consumables). Nobody here scans for himself what another addon has scanned already:
--   * Auctionator's quick and full scans as they complete (its EventBus): hooked once, handed to each subscriber
--   * Crafter's Journal's scan as it's saved (its OnScanComplete) - it reads every full read of the auction house,
--     whoever asked for it (its own, Auctionator's, Cheap Disenchants', another addon's) and keeps each item's lowest
--     price (db.scans[realm].items[id].minUnit): a tab reading that saved scan needs no scan of its own
-- S.AuctionFeed.Subscribe(fn): fn(kind, data) - kind "quick" / "full": Auctionator's rows; "cj": Crafter's Journal's
-- scan ({ items = { [itemID] = { minUnit, ... } } }). Returns true when Auctionator is hooked (Hook(): again later -
-- its scan frames come with the auction house)
---------------------------------------------------------------------------
do
    local Feed, subs, busHooked, cjHooked = {}, {}, false, false
    function Feed.Publish(kind, data)
        for _, fn in ipairs(subs) do pcall(fn, kind, data) end -- (each reports its own errors)
    end
    function Feed.Hook()
        local cj = _G.CraftersJournal
        if not cjHooked and type(cj) == "table" and type(cj.OnScanComplete) == "function" and hooksecurefunc then
            cjHooked = true
            hooksecurefunc(cj, "OnScanComplete", function(_, scan) Feed.Publish("cj", scan) end)
        end
        if busHooked then return true end
        local A = _G.Auctionator
        local bus = type(A) == "table" and A.EventBus
        local quick = A and A.IncrementalScan and A.IncrementalScan.Events
        local full = A and A.FullScan and A.FullScan.Events
        if not (bus and bus.Register and ((quick and quick.ScanComplete) or (full and full.ScanComplete))) then return false end
        busHooked = true
        local wanted = {}
        if quick and quick.ScanComplete then wanted[#wanted + 1] = quick.ScanComplete end
        if full and full.ScanComplete then wanted[#wanted + 1] = full.ScanComplete end
        bus:Register({
            ReceiveEvent = function(_, eventName, rows)
                if full and eventName == full.ScanComplete then Feed.Publish("full", rows)
                elseif quick and eventName == quick.ScanComplete then Feed.Publish("quick", rows) end
            end,
        }, wanted)
        return true
    end
    function Feed.Subscribe(fn) subs[#subs + 1] = fn; return Feed.Hook() end
    S.AuctionFeed = Feed
end

-- The scan of this realm's auction house Crafter's Journal works with: yours, or (since 0.77.0, its members' app) the
-- community's when that's an hour newer - ES:CurrentScan decides; before 0.77.0 your saved one. nil: none
function S.CraftersJournalScan()
    local cj = _G.CraftersJournal
    if type(cj) ~= "table" then return nil end
    local ok, s = pcall(function()
        if type(cj.CurrentScan) == "function" then return cj:CurrentScan() end
        return type(cj.RealmKey) == "function" and type(cj.db) == "table" and type(cj.db.scans) == "table"
            and cj.db.scans[cj:RealmKey()]
    end)
    return ok and type(s) == "table" and type(s.items) == "table" and s or nil
end
-- ...its items ({ [itemID] = { minUnit, ... } }), when it was taken (time()) and what to call it; or nil
function S.AuctionScan()
    local s = S.CraftersJournalScan()
    if not s then return nil end
    return s.items, tonumber(s.time), s.community and "Crafter's Journal's community prices" or "Crafter's Journal's scan"
end

-- after how many seconds auction prices are old: Crafter's Journal's option (Auction house > when prices are old, since
-- 0.78.0), else an hour (its default)
function S.AuctionStaleSeconds()
    local cj = _G.CraftersJournal
    local cp = type(cj) == "table" and cj.CommunityPrices
    if type(cp) == "table" and type(cp.StaleSeconds) == "function" then
        local ok, s = pcall(cp.StaleSeconds)
        if ok and type(s) == "number" and s > 0 then return s end
    end
    return 3600
end

-- an item's lowest auction price per item (copper): Crafter's Journal's last scan, else Auctionator's price; nil: neither
-- has one. (`addon`: the caller's name, as Auctionator's API wants it)
function S.AuctionPrice(itemID, addon, items)
    items = items or S.AuctionScan()
    local own = items and items[itemID]
    if type(own) == "table" and type(own.minUnit) == "number" then return own.minUnit end
    local auc = _G.Auctionator
    local price = type(auc) == "table" and type(auc.API) == "table" and type(auc.API.v1) == "table" and auc.API.v1.GetAuctionPriceByItemID
    if not price then return nil end
    local ok, p = pcall(price, addon or "MasterOptions", itemID)
    if ok and type(p) == "number" and p > 0 then return p end
end

-- The auction house as last seen, for the tabs that list from saved prices (Cheap Consumables, Pattern Market):
-- Crafter's Journal's last scan, and Auctionator's latest quick scan (or its full scan, when Crafter's Journal doesn't
-- read that itself) over it while it's newer - its rows taken in once here, for every tab.
--   S.AuctionNow.Snapshot() -> items (Crafter's Journal's scan, or {}), at, live ({ [itemID] = price each }: Auctionator's)
--   S.AuctionNow.Price(id, items, at, anyPrice) -> price each, where from ("Crafter's Journal's scan" ...); anyPrice:
--     Auctionator's stored price too (a reagent), else nil when it isn't on the auction house
--   S.AuctionNow.Source() -> the newest prices' name and time(); S.AuctionNow.OnChange(fn): new prices came in
do
    local live, liveAt, liveName = {}, nil, nil
    local whole = false -- (the rows are the whole auction house: what isn't among them is sold out)
    local listeners = {}
    local Now = {}
    -- (Crafter's Journal reads Auctionator's full scan itself when it scans with Auctionator: its scan follows)
    local function CJReadsAuctionator()
        local cj = _G.CraftersJournal
        local sc = type(cj) == "table" and cj.Scanner
        if type(sc) ~= "table" or type(sc.UsesAuctionator) ~= "function" then return false end
        local ok, uses = pcall(sc.UsesAuctionator)
        return ok and uses == true
    end
    local function TakeRows(kind, rows)
        local me = UnitName and UnitName("player")
        local out = {}
        local function Offer(id, each)
            if type(id) == "number" and type(each) == "number" and each > 0 and (not out[id] or each < out[id]) then
                out[id] = math.floor(each + 0.5)
            end
        end
        for _, r in ipairs(rows) do
            if kind == "full" then
                local info = type(r) == "table" and type(r.replicateInfo) == "table" and r.replicateInfo
                if info and info[14] ~= me then Offer(info[17], (info[10] or 0) / math.max(1, info[3] or 1)) end -- (not yours)
            elseif type(r) == "table" and type(r.itemKey) == "table" and (r.totalQuantity or 1) > 0
                and not (r.containsOwnerItem == true and (r.totalQuantity or 0) <= 1) then -- (only your own: not offered)
                Offer(r.itemKey.itemID, r.minPrice)
            end
        end
        live, liveAt = out, time()
        -- (a search during Auctionator's quick scan ends it early, with that search's rows: then Crafter's Journal's prices
        -- still count. Told by the number of items)
        local n, known = 0, 0
        for _ in pairs(out) do n = n + 1 end
        for _ in pairs((S.AuctionScan()) or {}) do known = known + 1 end
        whole = n >= known / 2
        liveName = kind == "full" and "Auctionator's full scan" or "Auctionator's quick scan"
    end
    S.AuctionFeed.Subscribe(function(kind, data)
        if kind == "cj" then
            local _, at = S.AuctionScan()
            if liveAt and at and at >= liveAt then live, liveAt = {}, nil end -- (Auctionator's rows: older now)
        elseif type(data) == "table" and (kind == "quick" or not CJReadsAuctionator()) then
            TakeRows(kind, data)
        else
            return
        end
        for _, fn in ipairs(listeners) do pcall(fn) end -- (each reports its own errors)
    end)
    function Now.Snapshot()
        local items, at = S.AuctionScan()
        return items or {}, at, live
    end
    function Now.Price(id, items, at, anyPrice)
        if liveAt and live[id] and liveAt >= (at or 0) then return live[id], liveName end
        if liveAt and whole and not anyPrice and liveAt >= (at or 0) then return nil end
        local own = items and items[id]
        if type(own) == "table" and type(own.minUnit) == "number" then
            return own.minUnit, select(3, S.AuctionScan()) or "Crafter's Journal's scan"
        end
        if liveAt and live[id] then return live[id], liveName end
        if anyPrice then
            local p = S.AuctionPrice(id, nil, items)
            if p then return p, "Auctionator's price" end
        end
    end
    function Now.Source()
        local _, at, name = S.AuctionScan()
        if liveAt and liveAt >= (at or 0) then return liveName, liveAt end
        if at then return name, at end
    end
    -- "Prices: Auctionator's quick scan, 5 min ago" ("" without any): green while fresh, yellow with "old: scan again" once
    -- older than Crafter's Journal says prices go old (its option, 0.78.0; an hour without it)
    function Now.Text()
        local name, when = Now.Source()
        if not name then return "" end
        local age = time() - when
        local ago = math.floor(age / 60)
        local text = ("Prices: %s, %s"):format(name, ago < 1 and "just now" or ago < 120 and (ago .. " min ago") or (math.floor(ago / 60) .. " h ago"))
        if age >= S.AuctionStaleSeconds() then return "|cffffd200" .. text .. " - old: scan again|r" end
        return "|cff40ff40" .. text .. "|r"
    end
    function Now.OnChange(fn) listeners[#listeners + 1] = fn end
    S.AuctionNow = Now
end

-- a tooltip's number: "1,344" and "1.344" are 1344, "1679.4" is 1679.4 (0: none)
function S.Number(s)
    return tonumber(((s or ""):gsub("[,%.](%d%d%d)%f[%D]", "%1"):gsub(",", "."))) or 0
end

-- a potion: { hp, mp, use = its Use: line }. "Restores 70 to 90 health" counts as 80; what restores bit by bit ("every 5
-- sec") or otherwise helps is told by its Use: line (hp and mp 0). nil: its tooltip can't be read yet
local potionCache = {}
local function PotionAmount(text, what)
    local from, to = text:match("([%d,%.]+) to ([%d,%.]+) " .. what)
    if not from then from = text:match("([%d,%.]+) " .. what) end
    return from and (S.Number(from) + S.Number(to or from)) / 2 or 0
end
function S.Potion(id)
    local c = potionCache[id]
    if c then return c end
    local ti = _G.C_TooltipInfo
    if not (ti and ti.GetItemByID) then return nil end
    local ok, data = pcall(ti.GetItemByID, id)
    if not ok or type(data) ~= "table" or type(data.lines) ~= "table" then return nil end
    for _, line in ipairs(data.lines) do
        local text = type(line) == "table" and line.leftText
        local use = type(text) == "string" and text:match("^Use: (.+)")
        if use then
            c = { hp = 0, mp = 0, use = (use:gsub("%s*%([^%)]*[Cc]ooldown%)", "")) }
            local restores = use:lower():match("restores (.+)")
            if restores and not restores:find("every %d") and not restores:find("per %d") then
                c.hp, c.mp = PotionAmount(restores, "health"), PotionAmount(restores, "mana")
                if restores:find("mana and health") then c.hp = c.mp -- ("90 to 150 mana and health")
                elseif restores:find("health and mana") then c.mp = c.hp end
            end
            potionCache[id] = c
            return c
        end
    end
    return nil
end

-- Your skill in a profession (its skill line: First Aid 129), 0 without it; nil: the game can't say
function S.SkillRank(line)
    if not (GetProfessions and GetProfessionInfo) then
        local cj = S.CraftersJournal()
        if not (cj and type(cj.GetProfessionSkill) == "function") then return nil end
        local ok, rank = pcall(cj.GetProfessionSkill, cj, line)
        return ok and (tonumber(rank) or 0) or nil
    end
    local slots = { GetProfessions() }
    for i = 1, select("#", GetProfessions()) do -- (with gaps: no second profession)
        if slots[i] then
            local _, _, rank, _, _, _, its = GetProfessionInfo(slots[i])
            if its == line then return tonumber(rank) or 0 end
        end
    end
    return 0
end

-- you know a spell (a passive, a recipe too)
function S.KnowsSpell(id)
    local book = _G.C_SpellBook
    for _, f in pairs({ a = IsPlayerSpell, b = IsSpellKnown, c = type(book) == "table" and book.IsSpellKnown or nil }) do
        local ok, known = pcall(f, id)
        if ok and known == true then return true end
    end
    return false
end
-- The Legacy perk Reagent Economy: "Your class abilities no longer require reagents purchaseable from vendors" - a rogue's
-- poisons too. The perk's spell, and the one it gives each class that has such reagents; or what you said yourself
-- (Vendor and bank > Legacy perk Reagent Economy: MasterOptionsDB.reagentEconomy[character] = true | false, nil: found out)
local REAGENT_ECONOMY = { 1225503, 1262636, 1262638, 1262643, 1262647, 1262650, 1262654, 1262662 }
function S.ReagentEconomy()
    local t = MasterOptionsDB and MasterOptionsDB.reagentEconomy
    local said = nil
    if type(t) == "table" then said = t[S.CharacterKey()] end
    if said ~= nil then return said == true end
    for _, id in ipairs(REAGENT_ECONOMY) do if S.KnowsSpell(id) then return true end end
    return false
end

-- What a consumable does beside feeding you, from its tooltip: { use = its Use: line, kinds = { [kind] = how good }, skill =
-- the First Aid it needs, class = it's made for certain classes: yours (true) or not (false) }. Kinds: "bandages" (the damage
-- healed), "healthstones" (the health), "poison cures", "disease cures", "bleed cures" (up to which level). Nothing that works
-- in battlegrounds only. nil: its tooltip can't be read yet
S.AID_KINDS = { "bandages", "healthstones", "poison cures", "disease cures", "bleed cures" }
local aidCache = {}
function S.Aid(id)
    local c = aidCache[id]
    if c then return c end -- (what's in it never changes: the item's, and your class)
    local ti = _G.C_TooltipInfo
    if not (ti and ti.GetItemByID) then return nil end
    local ok, data = pcall(ti.GetItemByID, id)
    if not ok or type(data) ~= "table" or type(data.lines) ~= "table" then return nil end
    c = { kinds = {} }
    for _, line in ipairs(data.lines) do
        local text = type(line) == "table" and line.leftText
        if type(text) == "string" then
            text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:]*:", ""):gsub("|r", "") -- (class names in their colours)
            local classes = text:match("^Classes: (.+)")
            if classes then
                local mine = UnitClass and UnitClass("player")
                c.class = false
                for name in classes:gmatch("[^,]+") do if name:match("^%s*(.-)%s*$") == mine then c.class = true end end
            end
            c.skill = c.skill or tonumber(text:match("^Requires First Aid %((%d+)%)"))
            c.use = c.use or text:match("^Use: (.+)")
        end
    end
    if not c.use then return nil end
    c.use = c.use:gsub("%s*%([^%)]*[Cc]ooldown%)", "")
    local use = c.use:lower()
    if not use:find("only") then
        local heals, life = use:match("^heals ([%d,%.]+) damage over"), use:match("restores ([%d,%.]+) life")
        if heals then c.kinds.bandages = S.Number(heals) end
        if life then c.kinds.healthstones = S.Number(life) end
        local level = use:find("cure") and tonumber(use:match("up to level (%d+)"))
        if level then
            for _, what in ipairs({ "poison", "disease", "bleed" }) do
                if use:find(what) then c.kinds[what .. " cures"] = level end
            end
        end
    end
    aidCache[id] = c
    return c
end
-- you can use it (its level aside): your class, enough First Aid
function S.AidUsable(aid)
    return aid.class ~= false and (not aid.skill or (S.SkillRank(129) or math.huge) >= aid.skill)
end
-- the ranks of one thing by its name: "Instant Poison II" and "Instant Poison", "Great Rage Potion" and "Rage Potion"
function S.RankGroup(name)
    name = name:gsub("%s+[IVX]+$", "")
    return name:match("(%S+%s+%S+)$") or name
end

-- the buff it gives: "8 Stamina and Spirit" (Well Fed), the Use: line of food that doesn't restore; false: none.
-- nil: its tooltip can't be read yet
local fedCache, fedLine = {}, {}
function S.FoodBuff(id)
    local c = fedCache[id]
    if c ~= nil then return c end
    local ti = _G.C_TooltipInfo
    if not (ti and ti.GetItemByID) then return nil end
    local ok, data = pcall(ti.GetItemByID, id)
    if not ok or type(data) ~= "table" or type(data.lines) ~= "table" or #data.lines == 0 then return nil end
    local fed, use = false, nil
    for _, line in ipairs(data.lines) do
        local text = type(line) == "table" and line.leftText
        if type(text) == "string" then
            if text:lower():find("well fed") then fed = text:match("gain (.-) for") or "Well Fed"; fedLine[id] = text end
            local u = text:match("^Use: (.+)")
            if u and not u:find("[Rr]estores") then use = use or u; fedLine[id] = fedLine[id] or u end
        end
    end
    fedCache[id] = fed or false
    if not fed and use then fedCache[id] = { use = use } end
    return fedCache[id]
end

-- The stats a buff gives, from its tooltip line: { [CheapUpgrades' stat] = amount } - ratings in CheapUpgrades' unit,
-- 1% (as CheapUpgrades_GearMatic converts them). "gain 8 Stamina and Spirit", "gain 20 Agility and 20 Spirit",
-- "increases your attack power by 40 and your Spirit by 20", "restores 8 mana every 5 seconds". Longest name first,
-- each taken out of the phrase once matched. AP: attack power (melee or ranged, whichever your spec weighs more);
-- SPELL_HEALING: spell damage and healing (the larger of the two weights, not both). Elixirs too: "spell fire damage by up
-- to 10", "chance to get a critical hit by 2%" (ANY_CRIT: melee or spell, whichever your spec weighs more), "maximum health by
-- 120" and "maximum mana" (HEALTH, MANA: as the Stamina and Intellect that give as much).
local BUFF_STATS = {
    { "spell fire damage", "FIRE_DAMAGE_DONE" }, { "fire spell damage", "FIRE_DAMAGE_DONE" },
    { "spell frost damage", "FROST_DAMAGE_DONE" }, { "frost spell damage", "FROST_DAMAGE_DONE" },
    { "spell shadow damage", "SHADOW_DAMAGE_DONE" }, { "shadow spell damage", "SHADOW_DAMAGE_DONE" },
    { "spell nature damage", "NATURE_DAMAGE_DONE" }, { "nature spell damage", "NATURE_DAMAGE_DONE" },
    { "spell arcane damage", "ARCANE_DAMAGE_DONE" }, { "arcane spell damage", "ARCANE_DAMAGE_DONE" },
    { "spell holy damage", "HOLY_DAMAGE_DONE" }, { "holy spell damage", "HOLY_DAMAGE_DONE" },
    { "damage done by magical spells", "SPELL_POWER" }, { "critical hit", "ANY_CRIT" }, { "critically hit", "ANY_CRIT" },
    { "critical chance on a melee weapon", "CRIT" }, { "spell critical chance", "SPELL_CRIT" },
    { "maximum health", "HEALTH" }, { "maximum mana", "MANA" },
    { "ranged attack power", "RANGED_ATTACK_POWER" }, { "attack power", "AP" },
    { "spell damage and healing", "SPELL_HEALING" }, { "damage and healing", "SPELL_HEALING" },
    { "spell power", "SPELL_HEALING" }, { "spell damage", "SPELL_POWER" }, { "healing", "HEALING" },
    { "critical strike rating", "CRIT", 14 }, { "crit rating", "CRIT", 14 }, { "hit rating", "HIT", 10 },
    { "haste rating", "HASTE", 10 }, { "expertise rating", "EXPERTISE", 10 }, { "dodge rating", "DODGE", 12 },
    { "defense rating", "DEFENSE" }, { "mana every", "MP5" }, { "mana per", "MP5" }, { "health every", "HP5" },
    { "health per", "HP5" }, { "strength", "STRENGTH" }, { "agility", "AGILITY" }, { "stamina", "STAMINA" },
    { "intellect", "INTELLECT" }, { "spirit", "SPIRIT" }, { "armor", "ARMOR" },
}
local function BuffStats(text)
    local out = {}
    local function Found(phrase, n)
        phrase = " " .. phrase .. " "
        for _, s in ipairs(BUFF_STATS) do
            local a, b = phrase:find(s[1], 1, true)
            if a then
                out[s[2]] = (out[s[2]] or 0) + n / (s[3] or 1)
                phrase = phrase:sub(1, a - 1) .. "|" .. phrase:sub(b + 1)
            end
        end
    end
    text = (text or ""):lower():gsub("by up to", "by"):gsub("up to ", "")
    for sentence in (text .. "."):gmatch("([^%.]+)%.") do
        if sentence:find(" by %d") then
            for phrase, n in sentence:gmatch("([%a%s]+) by (%d+)") do Found(phrase, tonumber(n)) end
            local mana = sentence:match("restores (%d+) mana [%a%s]*every") -- (a mana oil: "restores 10 mana to the caster every 5 ...")
            if mana then Found("mana every", tonumber(mana)) end
        else
            for n, phrase in sentence:gmatch("(%d+)([^%d]*)") do Found((phrase:gsub(" for .*", "")), tonumber(n)) end
        end
    end
    return out
end

-- your spec's stat weights, as CheapUpgrades scores gear with them (GearMatic's, with CheapUpgrades_GearMatic): the
-- weights and their name; nil without CheapUpgrades
function S.SpecWeights()
    local cu = _G.CheapUpgrades
    if type(cu) ~= "table" or type(cu.GetWeights) ~= "function" then return nil end
    local ok, w, name = pcall(cu.GetWeights, cu)
    if ok and type(w) == "table" and next(w) then return w, type(name) == "string" and name or "CheapUpgrades' weights" end
end

-- what a buff is worth to your spec: the stats at your weights (Stamina at least STAMINA_FLOOR: staying alive is worth
-- something to every spec, even one whose weights leave it out)
local STAMINA_FLOOR = 0.1
local function BuffWeight(w, k)
    local function N(x) return tonumber(w[x]) or 0 end
    if k == "AP" then return math.max(N("ATTACK_POWER"), N("RANGED_ATTACK_POWER")) end
    if k == "SPELL_HEALING" then return math.max(N("SPELL_POWER"), N("HEALING")) end
    if k == "STAMINA" then return math.max(N(k), STAMINA_FLOOR) end
    if k == "ANY_CRIT" then return math.max(N("CRIT"), N("SPELL_CRIT")) end
    if k == "HEALTH" then return math.max(N("STAMINA"), STAMINA_FLOOR) / 10 end
    if k == "MANA" then return N("INTELLECT") / 15 end
    return N(k)
end
local function BuffScore(stats, w)
    local total = 0
    for k, n in pairs(stats) do total = total + BuffWeight(w, k) * n end
    return math.floor(total * 100 + 0.5) / 100
end
-- a food's buff at these weights (after S.FoodBuff has read it)
function S.FoodWorth(id, w) return BuffScore(BuffStats(fedLine[id]), w) end
-- an elixir's, flask's or scroll's, by its Use: line; nil: it gives no stat that has a weight (water breathing, resistance)
function S.BuffWorth(use, w)
    local stats = BuffStats(use)
    return next(stats) and BuffScore(stats, w) or nil
end

-- a recipe's materials on Crafter's Journal's shopping list, for one craft - one more than its list is for, when it has
-- one already (found by its key). What a vendor sells is bought there. True when it's on it
function S.HasMaterials(recipe) return type(recipe) == "table" and type(recipe.r) == "table" and #recipe.r > 0 end
local function AddMaterials(recipe, spell, name)
    local cj = S.CraftersJournal()
    if not (cj and type(cj.AddToShopping) == "function" and type(cj.Shopping) == "table" and S.HasMaterials(recipe)) then return false end
    local key = "masteroptions:" .. tostring(spell)
    local crafts = 1
    for _, l in ipairs(type(cj.Shopping.Lists) == "function" and cj.Shopping.Lists() or {}) do
        if l.kind == "calc" and l.key == key then crafts = (tonumber(l.moCrafts) or 1) + 1 end
    end
    local vendor = type(cj.Data) == "table" and type(cj.Data.VendorPrices) == "table" and cj.Data.VendorPrices or {}
    local scan, at = S.AuctionNow.Snapshot()
    local items = {}
    for _, rg in ipairs(recipe.r) do
        local sold = tonumber(vendor[rg[1]])
        items[#items + 1] = { itemID = rg[1], quantity = (tonumber(rg[2]) or 1) * crafts, source = (sold or recipe.vendor) and "vendor" or "ah",
            unit = sold or (not recipe.vendor and S.AuctionNow.Price(rg[1], scan, at, true)) or 0 }
    end
    local title = (recipe.name or name) .. (crafts > 1 and (" x" .. crafts) or "")
    local added = cj:AddToShopping("calc", title, items, { key = key })
    if type(added) ~= "table" then return false end
    added.moCrafts = crafts
    local keep = _G.MasterOptions_CraftersJournalKeep
    if keep and type(keep.Refresh) == "function" then keep.Refresh() end -- (kept from selling from now on)
    return true
end
-- a row's Ctrl-click does that: true when it was one
function S.MaterialsClick(Check, recipe, spell, name)
    if not (IsControlKeyDown and IsControlKeyDown()) or not S.HasMaterials(recipe) then return false end
    Check("a recipe's materials on Crafter's Journal's shopping list", pcall(AddMaterials, recipe, spell, name))
    return true
end

-- an item's name, link, quality, required level, icon, how many make a stack (nil: the client hasn't its data yet -
-- S.LoadItem)
function S.ItemInfo(id)
    local f = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo
    if not f then return nil end
    local name, link, quality, _, minLevel, _, _, stack, _, texture = f(id)
    return name, link, quality, tonumber(minLevel) or 0, texture, math.max(1, tonumber(stack) or 1)
end
-- an item's data asked for (once per item and caller), then(): when it's in
local loadAsked = {} -- [item] = { [thenFn] = true }
function S.LoadItem(id, thenFn)
    local asked = loadAsked[id] or {}
    loadAsked[id] = asked
    if asked[thenFn] then return end
    asked[thenFn] = true
    local Item = _G.Item
    if Item and Item.CreateFromItemID then Item:CreateFromItemID(id):ContinueOnItemLoad(function() thenFn() end) end
end

-- Auctionator's quick scan, when it can be started (its frame comes with the auction house): its frame, else nil
function S.AuctionatorQuick()
    local A = _G.Auctionator
    local ref = A and A.State and A.State.IncrementalScanFrameRef
    return S.AuctionFeed.Hook() and type(ref) == "table" and type(ref.InitiateScan) == "function" and ref or nil
end

-- An Auctionator shopping list (its API v1), replaced if it's there: items { { name, quantity, max = price each or nil } },
-- exact names. True when it's made
function S.AuctionatorList(listName, items)
    local a = _G.Auctionator
    local v1 = type(a) == "table" and type(a.API) == "table" and a.API.v1
    if not (type(v1) == "table" and type(v1.CreateShoppingList) == "function" and type(v1.ConvertToSearchString) == "function") then return false end
    local strings = {}
    for _, e in ipairs(items) do
        strings[#strings + 1] = v1.ConvertToSearchString("Master Options", { searchString = e.name, isExact = true, quantity = e.quantity, maxPrice = e.max })
    end
    v1.CreateShoppingList("Master Options", listName, strings)
    return true
end

-- where a recipe's scroll comes from besides the auction house (Crafter's Journal's Data.ItemSources): "Recipe from
-- Shandrina (+2 more), 40s" (a vendor of your faction), "Recipe from a quest", "Recipe: a drop", ... - nil when it
-- doesn't say; and the vendor's price
function S.CraftersJournalScrollSource(r)
    local cj = _G.CraftersJournal
    local data = type(cj) == "table" and type(cj.Data) == "table" and cj.Data or {}
    local src = type(r) == "table" and type(data.ItemSources) == "table" and data.ItemSources[r.scroll]
    if type(src) ~= "table" then return nil end
    local npcs = type(data.NPCs) == "table" and data.NPCs or {}
    if type(src.v) == "table" then
        local f = UnitFactionGroup and UnitFactionGroup("player")
        local mine, names = type(f) == "string" and f:sub(1, 1) or "", {}
        for _, npc in ipairs(src.v) do
            local n = npcs[npc]
            if type(n) == "table" and n[1] and (n[2] == "" or n[2] == nil or n[2] == mine) then names[#names + 1] = n[1] end
        end
        if names[1] then
            return "Recipe from " .. names[1] .. (#names > 1 and (" (+%d more)"):format(#names - 1) or "")
                .. (r.scrollPrice and (", " .. S.Money(r.scrollPrice)) or ""), r.scrollPrice
        end
    end
    return (src.q and "Recipe from a quest") or ((src.d or src.w) and "Recipe: a drop") or (src.o and "Recipe: in chests") or nil
end

-- a tab's button: the game's red button, its tooltip (title, help)
function S.AuctionButton(parent, width, text, onClick, help)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 22)
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(text)
        GameTooltip:AddLine(help, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end
-- a button shown as the one chosen (lit, its name gold) or not (grey)
function S.AuctionLight(b, on)
    if on then b:LockHighlight() else b:UnlockHighlight() end
    local fs = b.GetFontString and b:GetFontString()
    if fs then fs:SetTextColor(on and 1 or 0.6, on and 0.82 or 0.6, on and 0 or 0.6) end
end

-- column headers over a list: cols = { { key, title, width } ... }, the one without a width takes what's left (laid
-- out from the right). Returns { [key] = header }
function S.AuctionHeaders(inset, cols)
    local headers, prev = {}, nil
    for i = #cols, 1, -1 do
        local c = cols[i]
        local b = S.AuctionColumnHeader(inset, c[2])
        if c[3] then
            b:SetWidth(c[3])
            if prev then b:SetPoint("TOPRIGHT", prev, "TOPLEFT", 0, 0) else b:SetPoint("TOPRIGHT", inset, "TOPRIGHT", -4, -2) end
        else
            b:SetPoint("TOPLEFT", inset, "TOPLEFT", 4, -2)
            b:SetPoint("TOPRIGHT", prev, "TOPLEFT", 0, 0)
        end
        headers[c[1]] = b
        prev = b
    end
    return headers
end

-- the rows (S.AuctionRows) showing results from offset on: icon, quality border, name; fill(row, entry) the rest.
-- Returns the offset (kept inside the list) and how many are shown
local QUALITY_BORDER = { [0] = { 0.6, 0.6, 0.6 }, [1] = { 1, 1, 1 }, [2] = { 0.12, 1, 0 }, [3] = { 0, 0.44, 0.87 }, [4] = { 0.64, 0.21, 0.93 } }
function S.AuctionShowRows(rows, inset, rowH, results, offset, fill)
    local fit = math.max(1, math.floor(((inset:GetHeight() or 0) - 26) / rowH))
    offset = math.max(0, math.min(offset, math.max(0, #results - fit)))
    local shown = 0
    for i, r in ipairs(rows) do
        local e = i <= fit and results[offset + i] or nil
        r.entry = e
        if e then
            local c = QUALITY_BORDER[e.quality or 1] or QUALITY_BORDER[1]
            r.border:SetColorTexture(c[1], c[2], c[3], 0.9)
            r.icon:SetTexture(e.texture)
            r.name:SetText(e.link or e.name or "?")
            fill(r, e)
            r:Show()
            shown = shown + 1
        else
            r:Hide()
        end
    end
    return offset, shown
end

-- A list tab's whole window (Cheap Consumables, Pattern Market): S.AuctionTabFrame; the tab's own buttons (o.controls(h)
-- makes them, returns the last one of the top row), Auctionator's Quick scan after them and where the prices are from
-- (h.quick, h.status); the list in an inset under o.topH (h.inset, h.empty, h.headers from o.cols, h.rows with
-- o.tooltip, a click opening the item in Buy, Shift-click linking it, o.click(entry) first: true when it did it); a search box in the footer (h.search; typing:
-- o.changed(), what a row matches beside its name: o.searchText(entry)); the mouse wheel scrolls (o.scroll(delta));
-- shown: the auction house titled o.title, o.show(). S.AuctionListShow fills it.
function S.AuctionListWindow(o)
    local titleH, rowH = o.titleH or 22, o.rowH or 30
    local h = S.AuctionTabFrame(o.name, titleH)
    if not h then return nil end
    local last = o.controls(h)
    h.quick = S.AuctionButton(h, 104, "Quick scan", function()
        local q = S.AuctionatorQuick()
        if q then pcall(q.InitiateScan, q) end
    end, "Auctionator's quick scan: one search for everything, each item's lowest price. Listed here when it's complete - the other Master Options tabs read the same scan.")
    h.quick:SetPoint("LEFT", last, "RIGHT", 16, 0)
    h.status = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    h.status:SetPoint("LEFT", h.quick, "RIGHT", 12, 0)
    h.status:SetPoint("RIGHT", h, "RIGHT", -10, 0)
    h.status:SetJustifyH("RIGHT")
    h.status:SetWordWrap(false)
    local inset = S.AuctionInset(h)
    inset:SetPoint("TOPLEFT", 4, -(titleH + o.topH))
    inset:SetPoint("BOTTOMRIGHT", -4, o.footH or 22)
    h.inset, h.rowH = inset, rowH
    h.empty = inset:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    h.empty:SetWidth(560)
    h.empty:SetJustifyH("CENTER")
    h.empty:SetPoint("CENTER", inset, "CENTER", 0, 10)
    h.headers = S.AuctionHeaders(inset, o.cols)
    h.rows = S.AuctionRows(inset, h.headers.name, 24, rowH, o.tooltip, function(self)
        local e = self.entry
        if not e or (o.click and o.click(e)) then return end
        if not S.AuctionRowLink(e.link) then S.AuctionSearch(e.name) end
    end)
    -- the search box, in the footer (the hint after it): the list shown again (o.changed) as you type; what a row
    -- matches: its name, and o.searchText(entry) (who's missing it, its buff ...)
    local ok, box = pcall(CreateFrame, "EditBox", o.name and (o.name .. "Search") or nil, h, "SearchBoxTemplate")
    if not ok or not box then box = CreateFrame("EditBox", nil, h, "InputBoxTemplate") end
    box:SetSize(180, 20)
    box:SetAutoFocus(false)
    box:SetPoint("BOTTOMLEFT", 14, 1)
    box:HookScript("OnTextChanged", function(self)
        local t = ((self:GetText() or ""):lower():gsub("^%s+", ""):gsub("%s+$", ""))
        if t ~= (h.filter or "") then
            h.filter = t ~= "" and t or nil
            o.changed()
        end
    end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    h.search, h.searchText = box, o.searchText
    h.hint:ClearAllPoints()
    h.hint:SetPoint("LEFT", box, "RIGHT", 12, 0)
    h:EnableMouseWheel(true)
    h:SetScript("OnMouseWheel", function(_, delta) o.scroll(delta) end)
    h:SetScript("OnShow", function()
        local a = _G.AuctionHouseFrame
        if a and a.SetTitle then pcall(a.SetTitle, a, o.title) end
        o.show()
    end)
    h:Hide()
    return h
end
-- the list shown from offset on (fill(row, entry) the module's cells), the empty list's text (empty: when the list is
-- empty and there are prices - with none, what to scan with, unless keep), Quick scan when Auctionator has it, where
-- the prices are from, "1-24 of 80". Only what the search box's text is in (plain text, any case). Returns the offset
-- kept inside the list, and the list shown
function S.AuctionListShow(h, results, offset, fill, empty, keep)
    if S.AuctionatorQuick() then h.quick:Show() else h.quick:Hide() end
    local filter, all = h.filter, results
    if filter then
        results = {}
        for _, e in ipairs(all) do
            local extra = h.searchText and h.searchText(e) or ""
            if ((e.name or "") .. "\n" .. extra):lower():find(filter, 1, true) then results[#results + 1] = e end
        end
    end
    local shown
    offset, shown = S.AuctionShowRows(h.rows, h.inset, h.rowH, results, offset, fill)
    if filter and #all > 0 and #results == 0 then empty, keep = ('Nothing here matches "%s".'):format(filter), true end
    if #results > 0 then empty = nil
    elseif not keep and not S.AuctionNow.Source() then
        empty = "No auction house scan yet: press Quick scan (Auctionator), or scan with Crafter's Journal or Cheap Disenchants - the prices are read from those scans."
    end
    h.empty:SetText(empty or "")
    if empty then h.empty:Show() else h.empty:Hide() end
    h.status:SetText(S.AuctionNow.Text())
    h.count:SetText(#results > 0 and ("%d-%d of %d"):format(offset + 1, offset + shown, #results) or "")
    return offset, results
end

-- The auction house's look for a Master Options tab: its background in an inset, its column header buttons; and its
-- own Buy view searching for an item by its exact name (bought there with Buy Now - nothing is bought by us)
function S.AuctionInset(parent)
    local ok, f = pcall(CreateFrame, "Frame", nil, parent, "InsetFrameTemplate")
    if not ok or not f then f = CreateFrame("Frame", nil, parent) end
    local bg = f.Bg or f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    if not (bg.SetAtlas and pcall(bg.SetAtlas, bg, "auctionhouse-background-index")) then bg:SetColorTexture(0, 0, 0, 0.45) end
    return f
end
function S.AuctionColumnHeader(parent, text)
    local ok, b = pcall(CreateFrame, "Button", nil, parent, "ColumnDisplayButtonShortTemplate")
    if not ok or not b then b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate") end
    b:SetHeight(19)
    b:SetText(text)
    return b
end
-- a tab's window over the auction house's own view (its title bar left free: it still moves the window), dark behind
function S.AuctionTabFrame(name, titleH)
    local ah = _G.AuctionHouseFrame
    if not ah then return nil end
    local h = CreateFrame("Frame", name, ah)
    h:SetPoint("TOPLEFT", ah, "TOPLEFT", 4, 0)
    h:SetPoint("BOTTOMRIGHT", ah, "BOTTOMRIGHT", -4, 27)
    h:SetFrameLevel((ah:GetFrameLevel() or 1) + 10)
    h:EnableMouse(true) -- (clicks don't fall through to the game's view underneath)
    if h.SetHitRectInsets then h:SetHitRectInsets(0, 0, titleH, 0) end
    local bg = h:CreateTexture(nil, "BACKGROUND", nil, -8)
    bg:SetPoint("TOPLEFT", 0, -titleH)
    bg:SetPoint("BOTTOMRIGHT")
    bg:SetColorTexture(0.05, 0.05, 0.05, 1)
    -- the footer: how to buy (h.hint), and how many shown (h.count)
    h.hint = h:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    h.hint:SetPoint("BOTTOMLEFT", 10, 6)
    h.hint:SetText("|cffffd100Click|r an item to open it in Buy, where you buy it.  |cffffd100Shift-click|r: link in chat.")
    h.count = h:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    h.count:SetPoint("BOTTOMRIGHT", -10, 6)
    return h
end

-- a row's tooltip begun: the item, a gap under it; its entry (nil: an empty row, no tooltip)
function S.AuctionRowTooltip(row)
    local e = row.entry
    if not e then return nil end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    if e.link then pcall(GameTooltip.SetHyperlink, GameTooltip, e.link) end
    GameTooltip:AddLine(" ")
    return e
end

-- the list's rows, like the auction house's: a quality border and icon, the name with a line under it (r.border,
-- r.icon, r.name, r.sub), every other row a shade lighter; `nameHead`: the item column's header. S.AuctionCell: a
-- value under a column header
function S.AuctionRows(inset, nameHead, count, rowH, onEnter, onClick)
    local rows = {}
    for i = 1, count do
        local r = CreateFrame("Button", nil, inset)
        r:SetHeight(rowH - 2)
        r:SetPoint("TOPLEFT", 4, -24 - (i - 1) * rowH)
        r:SetPoint("RIGHT", inset, "RIGHT", -4, 0)
        local hl = r:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.14)
        if i % 2 == 0 then -- (a long list reads across)
            local stripe = r:CreateTexture(nil, "BACKGROUND")
            stripe:SetAllPoints()
            stripe:SetColorTexture(1, 1, 1, 0.035)
        end
        r.border = r:CreateTexture(nil, "BORDER")
        r.border:SetSize(28, 28)
        r.border:SetPoint("LEFT", 2, 0)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(26, 26)
        r.icon:SetPoint("CENTER", r.border, "CENTER")
        r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.name:SetPoint("TOPLEFT", r.border, "TOPRIGHT", 8, -2)
        r.name:SetPoint("RIGHT", nameHead, "RIGHT", -6, 0)
        r.name:SetJustifyH("LEFT")
        r.name:SetWordWrap(false)
        r.sub = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        r.sub:SetPoint("BOTTOMLEFT", r.border, "BOTTOMRIGHT", 8, 2)
        r.sub:SetJustifyH("LEFT")
        r:SetScript("OnEnter", onEnter)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        r:SetScript("OnClick", onClick)
        rows[i] = r
    end
    return rows
end
function S.AuctionCell(row, head, justify)
    local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetJustifyH(justify)
    fs:SetWordWrap(false)
    fs:SetPoint("LEFT", head, "LEFT", 6, 0)
    fs:SetPoint("RIGHT", head, "RIGHT", -6, 0)
    fs:SetPoint("TOP", row, "TOP")
    fs:SetPoint("BOTTOM", row, "BOTTOM")
    return fs
end

-- a row's click: Shift - its link in chat; else `search` (the item opened in Buy). True when it was linked
function S.AuctionRowLink(link)
    if not (IsShiftKeyDown and IsShiftKeyDown() and link) then return false end
    local insert = (ChatFrameUtil and ChatFrameUtil.InsertLink) or ChatEdit_InsertLink
    if insert then insert(link) end
    return true
end

-- a tab through LibAHTab (Master Options ships it, Libs\LibAHTab.lua - Auctionator's, if newer, is the one in use): one
-- tab row shared with Auctionator, CheapUpgrades and the other Master Options tabs, and no taint (a tab made with the
-- game's own tab functions spreads it to your bags). Returns AddTab() and Open() (the tab, chosen); build() -> its frame
function S.AuctionTab(id, title, build)
    local function Lib() return LibStub and LibStub("LibAHTab-1-0", true) end
    local tabbed = false
    local function AddTab()
        local lib = Lib()
        if tabbed or not (lib and _G.AuctionHouseFrame) then return end
        local h = build()
        if not h then return end
        tabbed = true
        if not lib:DoesIDExist(id) then lib:CreateTab(id, h, title, title) end
    end
    local function Open()
        AddTab()
        local lib = Lib()
        if lib and lib:DoesIDExist(id) then lib:SetSelected(id) end
    end
    return AddTab, Open
end

function S.AuctionSearch(name)
    local ah = _G.AuctionHouseFrame
    if not (name and ah) then return end
    if ah.SetDisplayMode and _G.AuctionHouseFrameDisplayMode then
        pcall(ah.SetDisplayMode, ah, _G.AuctionHouseFrameDisplayMode.Buy)
    end
    local bar = ah.SearchBar
    if bar and bar.SearchBox then
        bar.SearchBox:SetText('"' .. name .. '"')
        if bar.StartSearch then pcall(bar.StartSearch, bar) end
    end
end

---------------------------------------------------------------------------
-- Crafter's Journal: what it says to do with each item in your bags (its Inventory tab's list)
---------------------------------------------------------------------------
-- Crafter's Journal has no API for other addons: its addon table (the global CraftersJournal) is read, every call
-- guarded. Its Inventory:List() weighs every item you carry (auction house price, market signals, disenchanting), so
-- the answer is kept until your bags change or it finishes a scan; used by the bag icons and the tooltip lines.
-- S.CraftersJournalBags() -> { [itemID] = entry } or nil; entry: { count, keep, never, ahN, ahUnit, vendorN,
-- vendorUnit, de = { value }, ... } as Crafter's Journal has it. S.CraftersJournalVerdict(entry) -> "keep" |
-- "never" | "disenchant" | "auction" | "vendor" | nil
function S.CraftersJournal() local cj = _G.CraftersJournal; return type(cj) == "table" and cj or nil end

local cjBags, cjWatch
local cjListeners = {}
local function CJStale(bagsOnly) -- (bagsOnly: your bags changed - Baganator takes those in itself)
    cjBags = nil
    for _, fn in ipairs(cjListeners) do pcall(fn, bagsOnly == true) end
end
local function CJWatch(cj)
    if cjWatch then return end
    cjWatch = CreateFrame("Frame")
    cjWatch:RegisterEvent("BAG_UPDATE_DELAYED")
    -- (not PLAYER_MONEY: its list doesn't weigh your gold, and a sale changes the bags too - every coin looted had the
    -- whole list worked out again and the open bags redrawn)
    cjWatch:SetScript("OnEvent", function() CJStale(true) end)
    -- (its scan done: new prices, new verdicts)
    if hooksecurefunc and type(cj.OnScanComplete) == "function" then pcall(hooksecurefunc, cj, "OnScanComplete", function() CJStale() end) end
end
-- fn(bagsOnly) when the verdicts change (your bags; else a scan or a setting)
function S.OnCraftersJournalBagsChanged(fn) cjListeners[#cjListeners + 1] = fn end
S.CraftersJournalBagsChanged = function() CJStale() end -- (a keep setting changed: worked out again, the bag icons too)

-- Auctionator overrules Crafter's Journal's "vendor" (Vendor and bank > Auctionator's price beats the vendor's:
-- MasterOptionsDB.aucBeatsVendor ~= false): an item it sends to a vendor whole goes to the auction house instead when
-- Auctionator's price, after the 5% cut, is clearly more - half as much again as the vendor pays - and no older than
-- a week (Crafter's Journal said vendor mostly for want of a price of its own: no scan, or an old one). Done here, in
-- the entry everything reads, so its bag icon, tooltip, grey junk look and our selling all say the same.
local AH_CUT, CLEARLY, MAX_AGE_DAYS = 0.95, 1.5, 7
local function AuctionatorNet(itemID)
    local auc = _G.Auctionator
    local api = type(auc) == "table" and type(auc.API) == "table" and auc.API.v1
    if type(api) ~= "table" or type(api.GetAuctionPriceByItemID) ~= "function" then return nil end
    local ok, p = pcall(api.GetAuctionPriceByItemID, "MasterOptions", itemID)
    if not ok or type(p) ~= "number" or p <= 0 then return nil end
    if type(api.GetAuctionAgeByItemID) == "function" then
        local okA, age = pcall(api.GetAuctionAgeByItemID, "MasterOptions", itemID)
        if okA and type(age) == "number" and age > MAX_AGE_DAYS then return nil end
    end
    return math.floor(p * AH_CUT)
end
local function AuctionatorOverrules(e)
    if MasterOptionsDB and MasterOptionsDB.aucBeatsVendor == false then return end
    local n = tonumber(e.vendorN) or 0
    if n <= 0 or (tonumber(e.ahN) or 0) > 0 or (tonumber(e.ahLater) or 0) > 0 or e.never then return end
    if S.GetItemInfo and select(3, S.GetItemInfo(e.itemID)) == 0 then return end -- (greys: junk, as ever)
    local vendor = tonumber(e.vendorUnit)
    if not vendor or vendor <= 0 then
        vendor = S.GetItemInfo and select(11, S.GetItemInfo(e.itemID))
        vendor = tonumber(vendor)
    end
    if not vendor or vendor <= 0 then return end
    local net = AuctionatorNet(e.itemID)
    if net and net >= vendor * CLEARLY then
        e.ahN, e.vendorN, e.ahUnit, e.vendorUnit = n, 0, net, vendor
        e.aucOverrule = true
    end
end

function S.CraftersJournalBags()
    local cj = S.CraftersJournal()
    local inv = cj and cj.Inventory
    if type(inv) ~= "table" or type(inv.List) ~= "function" or type(cj.db) ~= "table" then return nil end
    CJWatch(cj)
    if cjBags then return cjBags end
    local ok, list = pcall(inv.List, inv)
    if not ok or type(list) ~= "table" then return nil end
    local by = {}
    local keep = _G.MasterOptions_CraftersJournalKeep
    local food = _G.MasterOptions_KeepFood
    local recipes = _G.MasterOptions_KeepRecipes
    local cooking = _G.MasterOptions_KeepCooking
    for _, e in ipairs(list) do
        if type(e) == "table" and e.itemID then
            by[e.itemID] = e
            -- Crafter's Journal keeps only what its started routes need; CraftersJournal_Keep also counts the route you
            -- have open and your shopping lists, and KeepFood your best food: what they need beyond Crafter's Journal's
            -- own keep is kept too, taken from what was to be sold (the later auction listings first, then the vendor's,
            -- then the auction's)
            local plans = keep and type(keep.Need) == "function" and keep.Need(e.itemID) or 0
            local eat = food and type(food.Need) == "function" and food.Need(e.itemID) or 0
            if eat > 0 then e.keptFood = eat end
            local learn = recipes and type(recipes.Need) == "function" and recipes.Need(e.itemID) or 0
            if learn > 0 then e.keptRecipe = learn end
            local fishing = S.FishingKeep(e.itemID) -- (all of it: your fishing gear and lures)
            if fishing then e.keptFishing = fishing end
            local cook = cooking and type(cooking.Need) == "function" and cooking.Need(e.itemID) or 0
            if cook > 0 then e.keptCooking = cook end
            local need = plans + eat + learn + cook + (fishing and (tonumber(e.count) or 0) or 0)
            local count, kept = tonumber(e.count) or 0, tonumber(e.keep) or 0
            local more = math.min(count, need) - kept
            if more > 0 then
                e.keep, e.keptForPlans = kept + more, plans > 0 or nil
                for _, k in ipairs({ "ahLater", "vendorN", "ahN" }) do
                    local n = tonumber(e[k]) or 0
                    local cut = math.min(n, more)
                    if cut > 0 then e[k], more = n - cut, more - cut end
                end
                if (e.ahN or 0) <= 0 and (e.ahLater or 0) <= 0 then e.ahLater = nil end
                if (e.count or 0) <= (e.keep or 0) then e.de = nil end
            end
            AuctionatorOverrules(e)
        end
    end
    cjBags = by
    return by
end

-- Forever Fishing's gear and lures (Vendor and bank > Keep your fishing gear and lures: MasterOptionsDB.keepFishing ~=
-- false): the pole, hat and the rest you picked as fishing gear in it (ForeverFishing.db.gearItems[slot].id, this
-- character's), and the lures it knows (ForeverFishing:IsKnownFishingLure). Between casts they wait in your bags, where
-- selling and DeleteCheapestItem would take them like any other item. Why, or nil.
function S.FishingKeep(itemID)
    if MasterOptionsDB and MasterOptionsDB.keepFishing == false then return nil end
    local ff = _G.ForeverFishing
    itemID = tonumber(itemID)
    if type(ff) ~= "table" or not itemID then return nil end
    local gear = type(ff.db) == "table" and ff.db.gearItems
    if type(gear) == "table" then
        for _, e in pairs(gear) do
            if type(e) == "table" and e.id == itemID then return "your fishing gear (Forever Fishing)" end
        end
    end
    if type(ff.IsKnownFishingLure) == "function" then
        local ok, lure = pcall(ff.IsKnownFishingLure, ff, itemID)
        if ok and lure then return "a fishing lure (Forever Fishing)" end
    end
    return nil
end

-- kept by Master Options' own keep lists (Crafter's Journal plans, your best food, your fishing gear and lures, what
-- your Cooking still levels from, a recipe one of your characters doesn't know - noRecipes: not that one, for a check slot by slot): why, or nil
function S.KeptForYou(itemID, noRecipes)
    local keep = _G.MasterOptions_CraftersJournalKeep
    if keep and type(keep.IsNeeded) == "function" and keep.IsNeeded(itemID) then return "your Crafter's Journal plans need it" end
    local food = _G.MasterOptions_KeepFood
    if food and type(food.IsNeeded) == "function" and food.IsNeeded(itemID) then return food.Why(itemID) or "your best food" end
    local fishing = S.FishingKeep(itemID)
    if fishing then return fishing end
    local cooking = _G.MasterOptions_KeepCooking
    if cooking and type(cooking.IsNeeded) == "function" and cooking.IsNeeded(itemID) then return cooking.Why(itemID) end
    local recipes = _G.MasterOptions_KeepRecipes
    if not noRecipes and recipes and type(recipes.Why) == "function" then return recipes.Why(itemID) end
    return nil
end

-- A crafting material kept from automatic selling (Vendor and bank > Never auto-sell crafting materials:
-- MasterOptionsDB.keepMats ~= false): trade goods and reagents (item classes 7 and 5) or what the game marks as a
-- crafting reagent - as Extended Vendor Forever tells them, which keeps them itself. Greys aren't counted.
function S.KeepsMaterial(itemID)
    if MasterOptionsDB and MasterOptionsDB.keepMats == false then return false end
    itemID = tonumber(itemID)
    if not itemID then return false end
    local classID = S.GetItemInfoInstant and select(6, S.GetItemInfoInstant(itemID))
    if classID == 7 or classID == 5 then return true end
    return S.GetItemInfo and select(17, S.GetItemInfo(itemID)) == true or false
end

-- A recipe item (scroll, pattern, plans...) as Crafter's Journal knows it: nil when it isn't one of its recipes or no
-- character of yours is missing it; else { name, prof (its label), recipe, spell, you = you have the profession and don't know it
-- yet, learnNow = your skill is high enough, alts = { names of your other characters with the profession who don't
-- know it } }. Read from Crafter's Journal's recipe data (ES.Data[prof].recipes[spell].scroll) and what each of your
-- characters knows (ES.db.known, saved when their profession window opens); faction or specialization recipes are
-- checked for you only (an alt's faction and specialization aren't known).
local scrollIndex, altSets
local function ScrollIndex(cj)
    if scrollIndex then return scrollIndex end
    scrollIndex = {}
    for _, p in ipairs(type(cj.PROFESSIONS) == "table" and cj.PROFESSIONS or {}) do
        local data = type(cj.Data) == "table" and cj.Data[p.key]
        if type(data) == "table" and type(data.recipes) == "table" then
            for spell, r in pairs(data.recipes) do
                if type(r) == "table" and tonumber(r.scroll) then scrollIndex[tonumber(r.scroll)] = { p.key, spell, r, data } end
            end
        end
    end
    return scrollIndex
end

local function AltsMissing(cj, profKey, spell)
    if not altSets then
        altSets = {}
        local me = type(cj.CharKey) == "function" and cj:CharKey()
        for char, profs in pairs(type(cj.db) == "table" and type(cj.db.known) == "table" and cj.db.known or {}) do
            if char ~= me and type(profs) == "table" then
                for key, list in pairs(profs) do
                    local set = {}
                    for _, id in ipairs(type(list) == "table" and list or {}) do set[id] = true end
                    altSets[key] = altSets[key] or {}
                    altSets[key][(tostring(char):match("^[^-]+")) or tostring(char)] = set
                end
            end
        end
    end
    local out = {}
    for name, set in pairs(altSets[profKey] or {}) do if not set[spell] then out[#out + 1] = name end end
    table.sort(out)
    return out
end

function S.CraftersJournalRecipe(itemID)
    local cj = S.CraftersJournal()
    if not cj or type(cj.Data) ~= "table" or type(cj.IsRecipeKnown) ~= "function" or type(cj.HasSpecialization) ~= "function" then
        return nil
    end
    local hit = ScrollIndex(cj)[tonumber(itemID) or 0]
    if not hit then return nil end
    local profKey, spell, r, data = hit[1], hit[2], hit[3], hit[4]
    local out = { name = r.name, prof = type(cj.ProfLabel) == "function" and cj:ProfLabel(profKey) or profKey, alts = {},
        recipe = r, spell = spell } -- (its recipe data: scrollPrice, where the scroll comes from - Cheap Consumables' Patterns)
    local rank = type(cj.GetProfessionSkill) == "function" and data.skillLine and cj:GetProfessionSkill(data.skillLine)
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    if rank and not cj:IsRecipeKnown(spell) and not (r.faction and faction and r.faction ~= faction)
        and not (r.spec and not cj:HasSpecialization(r.spec)) then
        out.you = true
        out.learnNow = rank >= (tonumber(r.train) or (type(r.t) == "table" and tonumber(r.t[1])) or 1)
    end
    if not r.faction and not r.spec then out.alts = AltsMissing(cj, profKey, spell) end
    if not out.you and #out.alts == 0 then return nil end
    return out
end

-- your characters' known recipes saved again (Crafter's Journal saves them when a profession window opens)
function S.CraftersJournalRecipesChanged() altSets = nil end

-- the group finder's dungeons, by activity ID (language-independent; LFG Forever's activitynames.lua lists them), to
-- Dungeon Journal's names (LFGForever_Upgrades, LFGForever_FindGroup)
S.DJ_ACTIVITY_NAMES = {
    [796] = "Wailing Caverns", [797] = "Scholomance", [798] = "Ragefire Chasm", [799] = "The Deadmines",
    [800] = "Shadowfang Keep", [801] = "Blackfathom Deeps", [802] = "The Stockade", [803] = "Gnomeregan",
    [804] = "Razorfen Kraul", [805] = "Scarlet Monastery: Graveyard", [806] = "Razorfen Downs", [807] = "Uldaman",
    [808] = "Zul'Farrak", [809] = "Maraudon", [810] = "Sunken Temple", [811] = "Blackrock Depths",
    [812] = "Lower Blackrock Spire", [813] = "Dire Maul: East", [814] = "Dire Maul: West", [815] = "Dire Maul: North",
    [816] = "Stratholme: Living", [827] = "Scarlet Monastery: Armory", [828] = "Scarlet Monastery: Cathedral",
    [829] = "Scarlet Monastery: Library", [837] = "Upper Blackrock Spire", [1603] = "Stratholme: Undead",
    [1978] = "Shaper's Terrace", [1979] = "Blackmaw Hold", [1980] = "Alcaz Prison", [1981] = "Excavation Site: Wetlands",
    [1982] = "Ruins of Lordaeron", [1983] = "City of Dalaran", [1984] = "Hall of Thanes", [1985] = "The Drowned City",
    [1986] = "Krol'dok Stronghold",
}
-- a name compared loosely: lower case, no leading "the", letters and digits only
function S.DungeonNameKey(s) return type(s) == "string" and (s:lower():gsub("^the ", ""):gsub("[^%w]", "")) or "" end

function S.CraftersJournalVerdict(e)
    if type(e) ~= "table" then return nil end
    if e.never then return "never" end
    if (e.keep or 0) > 0 then return "keep" end
    if e.de and e.deCan ~= false then return "disenchant" end
    if (e.ahN or 0) > 0 or (e.ahLater or 0) > 0 then return "auction" end
    if (e.vendorN or 0) > 0 then return "vendor" end
    return nil
end

---------------------------------------------------------------------------
-- The shortest way through many places, by Shortest Path's travel times (OpenMap_LibraryBooks, OpenMap_ExploreRoute); its own
-- stop ordering isn't in its API. A place: { map, x, y, title }. Worked out in a coroutine (S.PathJob), a bit a frame.
-- Times: Shortest Path's Estimate, one a frame (its advice: an uncached one can take a millisecond or more). Going to
-- the nearest next asks, at each place, for the time to every place left: each pair once. Taken as the same both ways,
-- that is every time there is, so the order is then improved (stretches turned round, up to three places moved
-- elsewhere) without asking for more.
---------------------------------------------------------------------------
function S.PathAPI()
    local spf = _G.ShortestPathForever
    local api = type(spf) == "table" and spf.API
    if type(api) == "table" and type(api.Estimate) == "function" and type(api.NavigateRoute) == "function" then return api end
end

local FAR = 1e7 -- seconds: no way there
S.PATH_FAR = FAR

function S.Duration(seconds)
    local m = math.floor(seconds / 60 + 0.5)
    if m < 60 then return ("%d min"):format(m) end
    return ("%d h %02d min"):format(math.floor(m / 60), m % 60)
end

-- order: stops' numbers; cost(a, b), 0 being you and `last` (or nil) where it ends. Improved in place. pause(), if
-- given, after each bit of work: all of it in one frame is a stutter (40 books: 20 ms and more)
function S.ImproveOrder(order, cost, last, pause)
    local n = #order
    local function At(t, i)
        if i == 0 then return 0 end
        return t[i] or last
    end
    local function Leg(a, b) return b and cost(a, b) or 0 end -- (no fixed end: the last leg costs nothing)
    local function Turn()
        for i = 1, n - 1 do
            for j = i + 1, n do
                local a, b, c, d = At(order, i - 1), order[i], order[j], At(order, j + 1)
                if Leg(a, c) + Leg(b, d) < Leg(a, b) + Leg(c, d) - 0.5 then
                    for k = 0, (j - i - 1) / 2 do
                        order[i + k], order[j - k] = order[j - k], order[i + k]
                    end
                    return true
                end
            end
        end
    end
    local function Move()
        for len = 1, math.min(3, n - 1) do
            for i = 1, n - len + 1 do
                local first, final = order[i], order[i + len - 1]
                local before, after = At(order, i - 1), At(order, i + len)
                local saved = Leg(before, first) + Leg(final, after) - Leg(before, after)
                local rest = {}
                for k = 1, n do if k < i or k >= i + len then rest[#rest + 1] = order[k] end end
                if pause and i % 10 == 0 then pause() end
                for k = 0, #rest do
                    local a, b = At(rest, k), At(rest, k + 1)
                    if Leg(a, first) + Leg(final, b) - Leg(a, b) < saved - 0.5 then
                        local moved = {}
                        for m = i, i + len - 1 do moved[#moved + 1] = order[m] end
                        for m = len, 1, -1 do table.insert(rest, k + 1, moved[m]) end
                        for m = 1, n do order[m] = rest[m] end
                        return true
                    end
                end
            end
        end
    end
    for _ = 1, 500 do -- (each pass shortens the trip: it ends by itself long before)
        if not (Turn() or Move()) then break end
        if pause then pause() end
    end
end

-- in the job: the time from one spot to another (nil from: you), FAR when there's no way; waits for a fight to end
function S.PathTime(api, from, to)
    local tries = 0
    while true do
        local seconds, why
        if from then seconds, why = api.Estimate(from.map, from.x, from.y, to.map, to.x, to.y)
        else seconds, why = api.Estimate("player", nil, nil, to.map, to.x, to.y) end
        if seconds then coroutine.yield(0) return seconds end
        if why ~= "combat" and why ~= "loading" then
            coroutine.yield(0)
            return FAR, why
        end
        if why == "loading" then tries = tries + 1 end
        if tries > 30 then return FAR, why end
        coroutine.yield(1)
    end
end

-- in the job: from you to the nearest place, from there to the nearest left ... -> order (the places' numbers), left (those
-- there's no way to), Cost(a, b) for S.ImproveOrder (0: you), Ask(a, b, to) for one more time, why the first had no way.
-- Places with the same .quest are one to go to: the nearest is taken, the others are in neither list
function S.NearestNext(api, stops)
    local times = {}
    local function Cost(a, b) return times[a] and times[a][b] or times[b] and times[b][a] or FAR end
    local function Ask(a, b, to)
        times[a] = times[a] or {}
        local why
        times[a][b], why = S.PathTime(api, stops[a], to)
        return times[a][b], why
    end
    local order, left, at, reason = {}, {}, 0, nil
    for i = 1, #stops do left[i] = i end
    while #left > 0 do
        local best, bestTime = nil, FAR
        for k, i in ipairs(left) do
            local t, why = Ask(at, i, stops[i])
            if #order == 0 then reason = reason or why end
            if t < bestTime then best, bestTime = k, t end
        end
        if not best then break end -- (no way to the ones left)
        at = table.remove(left, best)
        order[#order + 1] = at
        local quest = stops[at].quest
        for k = quest and #left or 0, 1, -1 do
            if stops[left[k]].quest == quest then table.remove(left, k) end
        end
    end
    return order, left, Cost, Ask, reason
end

-- one job at a time: Start(fn) (in the place of one under way; fn yields the seconds to wait), Stop() (true: there was
-- one), Busy(). An error ends it and goes to report
function S.PathJob(report)
    local job
    local function Step(co)
        if job ~= co then return end -- (stopped, or a newer one)
        local ok, wait = coroutine.resume(co)
        if not ok then
            job = nil
            report(wait)
        elseif coroutine.status(co) == "dead" then job = nil
        else C_Timer.After(wait or 0, function() Step(co) end) end
    end
    return {
        Start = function(fn) job = coroutine.create(fn); Step(job) end,
        Stop = function() local was = job ~= nil; job = nil; return was end,
        Busy = function() return job ~= nil end,
    }
end

-- A journey of numbered stops, started and followed (OpenMap_ExploreRoute, DungeonJournal_QuestRoute); each stop has a .key.
--   tour.Plan(api, places, noWay(reason), refused()), in tour.job: the shortest order, handed to Shortest Path -> the stops,
--     the travel time, the places there's no way to; nil when there was nothing to start (noWay or refused said why)
--   tour.Follow(open): open[key] = still to do. nil: goes on (the stops done ahead left out; in a fight: after it,
--     tour.waiting); "ended": nothing left ahead, the journey is over; "gone": you or another journey ended it
--   tour.Cancel() -> one was under way; tour.stops: those under way (nil: none); tour.Current(): Shortest Path's stop number
function S.Tour(owner, report)
    local t = { job = S.PathJob(report) }
    function t.Current()
        local api = S.PathAPI()
        return t.stops and api and type(api.CurrentStop) == "function" and api.CurrentStop(owner) or nil
    end
    function t.Plan(api, places, noWay, refused)
        local order, none, Cost, _, reason = S.NearestNext(api, places)
        if #order == 0 then noWay(reason) return nil end
        S.ImproveOrder(order, Cost, nil, function() coroutine.yield(0) end)
        local stops, total, from = {}, 0, 0
        for k, i in ipairs(order) do
            stops[k] = places[i]
            total, from = total + Cost(from, i), i
        end
        while InCombatLockdown() do coroutine.yield(1) end
        if not api.NavigateRoute(owner, stops) then refused() return nil end
        t.stops, t.waiting = stops, nil
        local missed = {}
        for k, i in ipairs(none) do missed[k] = places[i] end
        return stops, total, missed
    end
    function t.Cancel()
        local was = t.job.Stop()
        t.stops = nil
        local api = S.PathAPI()
        if api and type(api.Cancel) == "function" and api.Cancel(owner) then was = true end
        return was
    end
    -- (a stop Shortest Path has passed isn't gone back to)
    function t.Follow(open)
        local api, at = S.PathAPI(), t.Current()
        if at then
            local ahead = {}
            for i, stop in ipairs(t.stops) do
                if open[stop.key] and i >= at then ahead[#ahead + 1] = stop end
            end
            if #ahead == #t.stops - at + 1 then return nil end -- (none of those ahead done)
            if InCombatLockdown() then t.waiting = true return nil end
            t.waiting = nil
            if #ahead > 0 then
                if api.NavigateRoute(owner, ahead) then t.stops = ahead end
                return nil
            end
            api.Cancel(owner)
        else
            local why = type(api.Ended) == "function" and api.Ended(owner)
            if why == "replaced" or why == "cancelled" or why == "cleared" then t.stops = nil return "gone" end
        end
        t.stops = nil
        return "ended"
    end
    return t
end
