-- Master Options: the options - every row of the window (and of the game's Options page), with its get / set.

local _, MO = ...
-- from the files before this one
local AUC, AnnoyingOn, ApplyBagIconSize, ApplyJunk, ApplyUpgradeArrow, ArrowState, BAG, BagIconSize = MO.AUC, MO.AnnoyingOn, MO.ApplyBagIconSize, MO.ApplyJunk, MO.ApplyUpgradeArrow, MO.ArrowState, MO.BAG, MO.BagIconSize
local CORNERS, CU, ChatLinesOn, CornerAdd, CornerHas, CornerRemove, FollowSpec, FollowSpecOn = MO.CORNERS, MO.CU, MO.ChatLinesOn, MO.CornerAdd, MO.CornerHas, MO.CornerRemove, MO.FollowSpec, MO.FollowSpecOn
local GM, GMBuiltinChosen, GMRefreshBagIcons, ICON_SCALE, IconsMatch, Judge, JunkState, Loaded = MO.GM, MO.GMBuiltinChosen, MO.GMRefreshBagIcons, MO.ICON_SCALE, MO.IconsMatch, MO.Judge, MO.JunkState, MO.Loaded
local MATCH_ARROW, MATCH_JUNK, MatchedArrow, MatchedJunk, OMT, PAWN, PawnElseGearMatic = MO.MATCH_ARROW, MO.MATCH_JUNK, MO.MatchedArrow, MO.MatchedJunk, MO.OMT, MO.PAWN, MO.PawnElseGearMatic
local PawnShows, QuestieProfile, RefreshGearMatic, SYN, SetAnnoying, SetChatLines, SetOMT = MO.PawnShows, MO.QuestieProfile, MO.RefreshGearMatic, MO.SYN, MO.SetAnnoying, MO.SetChatLines, MO.SetOMT
local SetPawnScales, SyncPawnHidden, TownGet, TownSet, UIStyleGet, UIStyleSet, UIStyleTip, gmOn = MO.SetPawnScales, MO.SyncPawnHidden, MO.TownGet, MO.TownSet, MO.UIStyleGet, MO.UIStyleSet, MO.UIStyleTip, MO.gmOn
local OMM = MO.OMM
local GATHER_PX = { Small = { 12, 10 }, Medium = { 14, 12 }, Large = { 16, 14 } } -- (world map, minimap: pixels)

---------------------------------------------------------------------------
-- The options. "choice" rows: who handles it. "toggle" rows: on/off.
---------------------------------------------------------------------------
-- A "who shows this" row over any number of addons. sources: { name, get(), set(on) }.
-- Choosing one turns the others off; two or more on shows as a conflict.
-- Where an item comes from, in tooltips (the row "Where an item drops"): each addon's own line
local function DJDB()
    local db = Loaded("ForeverDungeonJournal") and _G.ForeverDungeonJournalDB
    return type(db) == "table" and db or nil
end
local DROP_SOURCES = {
    { name = "GearMatic", loaded = function() return GM() ~= nil end,
      get = function() return gmOn("dropRateTooltip") end,
      set = function(on) local g = GM(); if g then g.dropRateTooltip = on end end },
    { name = "Dungeon Journal", loaded = function() return Loaded("ForeverDungeonJournal") end,
      get = function() local db = DJDB(); return not (db and db.itemSourceStrip == false) end,
      set = function(on)
          local db = DJDB()
          if db then if on then db.itemSourceStrip = nil else db.itemSourceStrip = false end end
      end },
}

-- Extended Vendor Forever's profile (account-wide; the same table as EVF.profile once it has loaded)
local function EVFProfile()
    local db = Loaded("ExtendedVendorForever") and _G.ExtendedVendorForeverDB
    return type(db) == "table" and type(db.profile) == "table" and db.profile or nil
end

-- One part of an addon's tooltip or markers, under the addon's main switch for them: on only while both are. Turning it on
-- with the main switch off turns that on too - and the other part that has a row here off, so it stays as that row says
local function PartOn(t, main, part) return t ~= nil and t[main] ~= false and t[part] ~= false end
local function SetPart(t, main, part, other, on)
    if not t then return end
    if on and t[main] == false then t[main], t[other] = true, false end
    t[part] = on
end

local function Multi(label, rec, since, tip, sources, offLabel)
    local choices = {}
    for _, src in ipairs(sources) do choices[#choices + 1] = src[1] end
    choices[#choices + 1] = offLabel
    return {
        kind = "choice", label = label, rec = rec, since = since, tip = tip, choices = choices, off = offLabel,
        get = function()
            local on = {}
            for _, src in ipairs(sources) do
                if Loaded(src[1]) and src[2]() then on[#on + 1] = src[1] end
            end
            if #on > 1 then return "Both (conflict)" end
            return on[1] or offLabel
        end,
        set = function(v)
            for _, src in ipairs(sources) do
                if Loaded(src[1]) then pcall(src[3], v == src[1]) end
            end
        end,
    }
end

-- A row for a job GearMatic does with one on/off setting (gmKey in its profile, on unless false)
local function GearMaticRow(opt, gmKey)
    opt.needs, opt.choices = "GearMatic", { "GearMatic", "Off" }
    opt.get = function() return gmOn(gmKey) and GM() and "GearMatic" or "Off" end
    opt.set = function(v) local g = GM(); if g then g[gmKey] = (v == "GearMatic") end end
    return opt
end

-- A Baganator icon row with a "Match ..." choice that follows another setting (MasterOptionsDB.iconsMatch[key]):
-- shows the match choice while it's on, else what Baganator has (state(profile)); picking writes Baganator's
-- profile through apply(profile, choice), the matched choice worked out by matched().
local function MatchedIconRow(opt, key, matchLabel, none, state, apply, matched)
    opt.get = function()
        local p = BAG(); if not p then return none end
        if IconsMatch()[key] then return matchLabel end
        return state(p)
    end
    opt.set = function(v)
        local p = BAG(); if not p then return end
        MasterOptionsDB.iconsMatch = MasterOptionsDB.iconsMatch or {}
        MasterOptionsDB.iconsMatch[key] = (v == matchLabel) or nil
        apply(p, v == matchLabel and matched() or v)
    end
    return opt
end

-- A row for one of Baganator's own on/off settings (key in its profile, off unless true)
local function BaganatorToggle(opt, key)
    opt.kind, opt.needs, opt.scope = "toggle", "Baganator", "Baganator profile"
    opt.get = function() local p = BAG(); return p ~= nil and p[key] == true end
    opt.set = function(v)
        local p = BAG(); if not p then return end
        p[key] = v and true or false
        if _G.Baganator and Baganator.API and Baganator.API.RequestItemButtonsRefresh then
            pcall(Baganator.API.RequestItemButtonsRefresh)
        end
    end
    return opt
end

-- how many of something are kept (KeepFood): MasterOptionsDB[key], nil = the recommended number, 0 = off
local function KeepRow(key, label, rec, since, tip)
    return {
        kind = "choice", label = label, rec = tostring(rec), since = since, tip = tip,
        needs = "MasterOptions_KeepFood", choices = { "Off", "5", "10", "20", "40" },
        get = function()
            local n = MasterOptionsDB and tonumber(MasterOptionsDB[key]) or rec
            return n <= 0 and "Off" or tostring(n)
        end,
        set = function(v)
            MasterOptionsDB = MasterOptionsDB or {}
            MasterOptionsDB[key] = tonumber(v) or 0 -- ("Off": 0)
            if _G.MasterOptions_KeepFood then MasterOptions_KeepFood.Refresh() end
        end,
    }
end

-- OpenMap_MiniMap's borders that are one of the game's own round minimaps -> their name in Minimap look
local GAME_LOOKS = { wow = "WoW classic", forever = "WoW Forever" }

local OPTIONS = {
    { header = "This account" },
    {
        kind = "toggle", label = "Same choices on every character", rec = true, since = 8,
        tip = "Most settings here are saved for your whole account already. The ones marked (per char) are saved per character (or per profile) by their addon. With this on, Master Options keeps your choice for those once, for the account, and applies it on every character at login - so a new character starts with your choices, not the recommended ones. Turning it on takes this character's current choices.",
        get = function() return MasterOptionsDB and MasterOptionsDB.syncChars and true or false end,
        set = function(v)
            MasterOptionsDB.syncChars = v or nil
            -- take this character's choices - after the rest of a login's setup, or at once from a click
            MasterOptionsDB.seedPending = v or nil
        end,
    },

    { header = "Vendor and bank" },
    -- (GearMatic's autoSellJunk, or Extended Vendor Forever's "Auto-sell Poor at vendors" - its profile.autoSellJunk,
    -- off by its own default: two sellers at the same vendor raced for the same bag slots)
    Multi("Sell junk automatically", "GearMatic", nil,
        "Who sells your junk at every vendor. GearMatic: greys, your GearMatic junk and marked items (and what Crafter's Journal says to vendor, Also sell ... below). Extended Vendor Forever: its \"Auto-sell Poor at vendors\" - greys only. One of them: both at once raced for the same items.", {
        { "GearMatic", function() return gmOn("autoSellJunk") and GM() ~= nil end,
          function(on) local g = GM(); if g then g.autoSellJunk = on end end },
        { "ExtendedVendorForever", function() local p = EVFProfile(); return p ~= nil and p.autoSellJunk == true end,
          function(on) local p = EVFProfile(); if p then p.autoSellJunk = on end end },
    }, "Off"),
    {
        -- (Extended Vendor Forever's profile.autoOpenBagsOnVendor: off - its default - closes every bag when a vendor
        -- opens, Baganator's too)
        kind = "toggle", label = "Extended Vendor keeps your bags open", rec = true, since = 52,
        needs = "ExtendedVendorForever",
        tip = "Extended Vendor Forever closes your bags when a vendor opens unless its \"open bags at vendor\" is on. On: your bags stay open (or open) at the vendor, so you see what's about to be sold - the greyed items with the junk coin.",
        get = function() local p = EVFProfile(); return p ~= nil and p.autoOpenBagsOnVendor == true end,
        set = function(v) local p = EVFProfile(); if p then p.autoOpenBagsOnVendor = v and true or false end end,
    },
    {
        -- (MasterOptionsDB.oneSaleTotal: false = off; Modules\Vendor\ExtendedVendor_SellGuard.lua)
        kind = "toggle", label = "One sale total", rec = true, since = 53,
        needs = { "GearMatic", "MasterOptions_ExtendedVendor_SellGuard" },
        tip = "GearMatic says one grand total of everything you sold at a vendor when you leave it - its sales, yours and Extended Vendor's - as an emote (or a line in your chat with its vendor emote off: Chat > Annoying mode). On: Extended Vendor Forever's own \"sold N stacks / N items for X\" after each of its sell buttons, which repeated part of it, is left out of your chat; its window's status line still shows it.",
        get = function() return not (MasterOptionsDB and MasterOptionsDB.oneSaleTotal == false) end,
        set = function(v) MasterOptionsDB = MasterOptionsDB or {}; MasterOptionsDB.oneSaleTotal = v and true or false end,
    },
    GearMaticRow({
        kind = "choice", label = "Repair automatically", rec = "GearMatic",
        tip = "GearMatic repairs your gear at every vendor that can, with your own gold.",
    }, "autoRepair"),
    {
        -- (MasterOptionsDB.repairWaitsForUpgrade; Modules\Vendor\GearMatic_RepairGuard.lua)
        kind = "toggle", label = "Repair waits for upgrades in your bags", rec = true, since = 46,
        needs = "MasterOptions_GearMatic_RepairGuard",
        tip = "GearMatic's automatic repair is held back while you carry an upgrade (Pawn's or GearMatic's) for a damaged piece you wear - repairing the piece you're about to replace is money thrown away. Chat names the upgrade; equip it at the vendor and GearMatic repairs the rest. An upgrade for an undamaged slot holds nothing back, and nothing is held back once something you wear is below 30% durability.",
        get = function() return not (MasterOptionsDB and MasterOptionsDB.repairWaitsForUpgrade == false) end,
        set = function(v) MasterOptionsDB = MasterOptionsDB or {}; MasterOptionsDB.repairWaitsForUpgrade = v and true or false end,
    },
    {
        -- (DeleteCheapestItem 1.14.0's "Hide equipment set items": its profile's HideEquipmentSetItems - the exact copies
        -- saved in an equipment set are never offered for deletion. DeleteCheapestItem_Protect kept them itself before.)
        kind = "toggle", label = "DeleteCheapestItem hides equipment set items", rec = true, since = 47, scope = "character",
        needs = "DeleteCheapestItem",
        tip = "DeleteCheapestItem's own \"Hide equipment set items\": the pieces saved in an equipment set are never offered for deletion. Master Options protected set pieces itself until DeleteCheapestItem could; it still keeps out what DeleteCheapestItem doesn't know of - upgrades, GearMatic's best in slot and loadouts, profession tools, Crafter's Journal materials.",
        get = function() local p = MO.DCIProfile and MO.DCIProfile(); if p then return p.HideEquipmentSetItems == true end end,
        set = function(v) local p = MO.DCIProfile and MO.DCIProfile(); if p then p.HideEquipmentSetItems = v and true or false end end,
    },
    {
        -- (DeleteCheapestItem 1.12.0's "Auction price source": its AceDB profile's AuctionPriceSource, "auto" or a
        -- provider's key; it resolves the source once and keeps the prices, so a change takes a reload)
        kind = "choice", label = "DeleteCheapestItem's auction prices", rec = "Auctionator", since = 46, reload = true, scope = "character",
        needs = { "DeleteCheapestItem", "Auctionator" }, choices = { "Auctionator", "Automatic" },
        tip = "Where DeleteCheapestItem gets the auction prices it weighs what's cheapest to delete by. Auctionator: Auctionator's prices, always (as Cheap Disenchants and CheapUpgrades read them). Automatic: the first auction addon DeleteCheapestItem finds installed - Auctionator first too, unless you add another. The same as its own Auction price source.",
        get = function()
            local p = MO.DCIProfile and MO.DCIProfile()
            if not p then return nil end
            local v = p.AuctionPriceSource
            if v == nil or v == "auto" then return "Automatic" end
            return v
        end,
        set = function(v)
            local p = MO.DCIProfile and MO.DCIProfile()
            if p then p.AuctionPriceSource = (v == "Auctionator") and "Auctionator" or "auto" end
        end,
    },
    {
        -- (MasterOptionsDB.keepFood: how many; nil = 20; Modules\Vendor\KeepFood.lua)
        kind = "choice", label = "Keep your best food", rec = "20", since = 48,
        needs = "MasterOptions_KeepFood", choices = { "Off", "5", "10", "20", "40", "60" },
        tip = "How much food is kept from selling and deleting: GearMatic doesn't sell it at a vendor, Crafter's Journal's \"sell to a vendor\" doesn't take it, DeleteCheapestItem doesn't offer it, and it shows as kept in Crafter's Journal's bag icons and tooltips. Your best food first (the most health it restores, food you can eat at your level) until this many are covered; a worse food you carry more of than of every better one is kept too. A food that's kept is kept whole: selling and deleting go by item. Drinks that restore only mana aren't counted here (Keep your best drink).",
        get = function()
            local n = MasterOptionsDB and MasterOptionsDB.keepFood
            if n == nil then return "20" end
            return (tonumber(n) or 0) <= 0 and "Off" or tostring(n)
        end,
        set = function(v)
            MasterOptionsDB = MasterOptionsDB or {}
            MasterOptionsDB.keepFood = (v == "Off") and 0 or (tonumber(v) or 20)
            if _G.MasterOptions_KeepFood then MasterOptions_KeepFood.Refresh() end
        end,
    },
    {
        -- (MasterOptionsDB.keepDrink: how many; nil = 20; Modules\Vendor\KeepFood.lua)
        kind = "choice", label = "Keep your best drink", rec = "20", since = 49,
        needs = "MasterOptions_KeepFood", choices = { "Off", "5", "10", "20", "40", "60" },
        tip = "For a character that uses mana (a warrior or rogue keeps none): how many drinks are kept from selling and deleting, as for your best food. Your best drink first (the most mana it restores, drinks you can use at your level) until this many are covered; a worse drink you carry more of than of every better one is kept too.",
        get = function()
            local n = MasterOptionsDB and MasterOptionsDB.keepDrink
            if n == nil then return "20" end
            return (tonumber(n) or 0) <= 0 and "Off" or tostring(n)
        end,
        set = function(v)
            MasterOptionsDB = MasterOptionsDB or {}
            MasterOptionsDB.keepDrink = (v == "Off") and 0 or (tonumber(v) or 20)
            if _G.MasterOptions_KeepFood then MasterOptions_KeepFood.Refresh() end
        end,
    },
    KeepRow("keepPotion", "Keep your best potions", 10, 64,
        "How many health potions - and, for a character that uses mana, how many mana potions - are kept from selling and deleting, as for your best food. The strongest you can use at your level first (what it restores at once) until this many are covered; a weaker one you carry more of than of every stronger one is kept too. Other potions (Swiftness, Free Action, protection ...) aren't counted."),
    KeepRow("keepBuff", "Keep your best buff food", 20, 69,
        "How much food that makes you Well Fed is kept from selling and deleting, as for your best food: what its buff is worth to your spec first (CheapUpgrades' stat weights, GearMatic's with Master Options) - Triage Tea's Healing Power for a healer. One whose buff gives your spec nothing isn't kept for it. Without CheapUpgrades: the highest level first."),
    KeepRow("keepAid", "Keep your best bandages and cures", 20, 69,
        "How many bandages are kept from selling and deleting, and how many of each cure: anti-venoms (poisons), poultices (diseases) and tourniquets (bleeds). A healthstone too. The strongest you have the First Aid for come first, until this many are covered; a weaker one you carry more of than of every stronger one is kept too."),
    KeepRow("keepClass", "Keep your class's consumables", 20, 69,
        "How many of each consumable made for your class are kept from selling and deleting: Thistle Tea for a rogue or druid, rage potions for a warrior or druid, a rogue's poisons. The highest rank you can use first, until this many are covered."),
    {
        -- (MasterOptionsDB.keepAmmo: how many; nil = 1000; Modules\Vendor\KeepFood.lua)
        kind = "choice", label = "Keep your best ammo", rec = "1000", since = 57,
        needs = "MasterOptions_KeepFood", choices = { "Off", "200", "500", "1000", "2000", "4000" },
        tip = "How many arrows or bullets are kept from selling and deleting, as for your best food: only the kind your ranged weapon fires (a bow or crossbow: arrows, a gun: bullets), and the kind a better one in your bags will, not worn yet; a hunter with neither keeps both. Your best ammo first (the most damage per second it adds - GearMatic's Forever ammo table, else its tooltip - and ammo you can use at your level) until this many are covered; a worse ammo you carry more of than of every better one is kept too.",
        get = function()
            local n = MasterOptionsDB and MasterOptionsDB.keepAmmo
            if n == nil then return "1000" end
            return (tonumber(n) or 0) <= 0 and "Off" or tostring(n)
        end,
        set = function(v)
            MasterOptionsDB = MasterOptionsDB or {}
            MasterOptionsDB.keepAmmo = (v == "Off") and 0 or (tonumber(v) or 1000)
            if _G.MasterOptions_KeepFood then MasterOptions_KeepFood.Refresh() end
            if v == "Off" and _G.MasterOptions_AmmoRestock then pcall(MasterOptions_AmmoRestock.Changed) end
            if MasterOptions_Shared.CraftersJournalBagsChanged then MasterOptions_Shared.CraftersJournalBagsChanged() end
        end,
    },
    {
        -- (MasterOptionsDB.runningLow: false = off; Modules\Vendor\RunningLow.lua)
        kind = "toggle", label = "Tell me when I'm running low", rec = true, since = 70,
        needs = { "MasterOptions_RunningLow", "MasterOptions_KeepFood" },
        tip = "A chat line when you come into a city or open the auction house and something you normally carry is nearly used up: \"Thistle Tea: 3 left (you keep 20, 40 in your bank)\". It goes by the numbers above (food, drink, potions, buff food, bandages and cures, your class's consumables, ammo): you once carried at least half of one, and less than a quarter is left. The same things aren't said again for half an hour, and after three times without restocking no more, until you stock up again. With Cheap Consumables, click [Restock list] at its end (or type /mo restock): what's missing becomes Auctionator's shopping list.",
        get = function() return not (MasterOptionsDB and MasterOptionsDB.runningLow == false) end,
        set = function(v) MasterOptionsDB = MasterOptionsDB or {}; MasterOptionsDB.runningLow = v and true or false end,
    },
    {
        -- (MasterOptionsDB.ammoRestock: false = off; Modules\Vendor\ExtendedVendor_AmmoRestock.lua)
        kind = "toggle", label = "Restock your best ammo (Extended Vendor)", rec = true, since = 58,
        needs = { "MasterOptions_ExtendedVendor_AmmoRestock", "MasterOptions_KeepFood" },
        tip = "Keeps your ammo on Extended Vendor's Restock list, so its Restock button at a vendor tops you up to Keep your best ammo's number. As a vendor opens: the best ammo it sells for your ranged weapon and level, and how many - the number, less what you carry of ammo as good (better arrows from a drop count). With a better ranged weapon of the other kind in your bags, not worn yet, its ammo too, as many. A vendor with no ammo for you leaves the entry alone. Nothing is bought until you click Restock. An entry of your own on the list stays yours.",
        get = function() return not (MasterOptionsDB and MasterOptionsDB.ammoRestock == false) end,
        set = function(v)
            MasterOptionsDB = MasterOptionsDB or {}
            MasterOptionsDB.ammoRestock = v and true or false
            if not v and _G.MasterOptions_AmmoRestock then pcall(MasterOptions_AmmoRestock.Changed) end
        end,
    },
    {
        -- (MasterOptionsDB.reagentRestock: false = off; Modules\Vendor\ExtendedVendor_AmmoRestock.lua)
        kind = "toggle", label = "Restock your class reagents (Extended Vendor)", rec = true, since = 60,
        needs = { "MasterOptions_ExtendedVendor_AmmoRestock" },
        tip = "Puts the reagents your spells use on Extended Vendor's Restock list, so its Restock button at a vendor that sells them tops you up: Flash Powder for Vanish and Blinding Powder for Blind, Arcane Powder and runes, candles, symbols, Gift of the Wild's and Rebirth's reagent for the highest rank you know, an Ankh, Infernal Stones... (20 Flash Powder, 10 Blinding Powder, 40 Arcane Powder; 5 of the rarely used ones). With the Legacy perk Reagent Economy only 2 of what your spells no longer need, for when the perk stops after a death (next row). Nothing is bought until you click Restock. Change an entry's number in Extended Vendor and it's yours; take one off the list and it stays off; an entry of your own stays yours.",
        get = function() return not (MasterOptionsDB and MasterOptionsDB.reagentRestock == false) end,
        set = function(v)
            MasterOptionsDB = MasterOptionsDB or {}
            MasterOptionsDB.reagentRestock = v and true or false
            if _G.MasterOptions_AmmoRestock then pcall(MasterOptions_AmmoRestock.Changed) end
        end,
    },
    {
        -- (MasterOptionsDB.reagentEconomy[character]: true / false, nil = found out; Shared.lua, S.ReagentEconomy)
        kind = "choice", label = "Legacy perk Reagent Economy (per char)", choices = { "Detect", "I have it", "I don't" },
        needs = { "MasterOptions_ExtendedVendor_AmmoRestock" },
        tip = "With this Legacy perk, class abilities need no reagents a vendor sells: a druid's, mage's, paladin's, priest's, rogue's, shaman's and warlock's - a rogue's poisons too. Master Options then restocks only 2 of each, for when the perk stops after a death (log out and in to get it back), but still all your Ankhs and Blinding Powder, and Cheap Consumables shows poisons as free to make. Detect asks the game whether you have it. If that's wrong for this character, say so here.",
        get = function()
            local t = MasterOptionsDB and MasterOptionsDB.reagentEconomy
            local v = nil
            if type(t) == "table" then v = t[MasterOptions_Shared.CharacterKey()] end
            if v == nil then return "Detect" end
            return v and "I have it" or "I don't"
        end,
        set = function(v)
            MasterOptionsDB = MasterOptionsDB or {}
            local t = type(MasterOptionsDB.reagentEconomy) == "table" and MasterOptionsDB.reagentEconomy or {}
            MasterOptionsDB.reagentEconomy = t
            local said = nil
            if v ~= "Detect" then said = v == "I have it" end
            t[MasterOptions_Shared.CharacterKey()] = said
            if _G.MasterOptions_AmmoRestock then pcall(MasterOptions_AmmoRestock.Changed) end
        end,
    },
    {
        -- (MasterOptionsDB.trainReminder: false = off; Modules\Vendor\WhatsTraining_TotalCost.lua)
        kind = "toggle", label = "Tell me when there's something to train", rec = true, since = 62,
        needs = "MasterOptions_WhatsTraining_TotalCost",
        tip = "A chat line when you level up (and at login, once per level) if What's Training has spells you can train now: how many, what they cost, and whether you have enough gold. With ShortestPathForever, its [Take me to my trainer] link starts a journey to your nearest class trainer (its Nearby services, /spfnear class).",
        get = function() return not (MasterOptionsDB and MasterOptionsDB.trainReminder == false) end,
        set = function(v) MasterOptionsDB = MasterOptionsDB or {}; MasterOptionsDB.trainReminder = v and true or false end,
    },
    {
        -- (MasterOptionsDB.cjBank: false = off; Modules\CraftersJournal\CraftersJournal_BankMats.lua)
        kind = "toggle", label = "Crafter's Journal counts your bank", rec = true, since = 64,
        needs = { "CraftersJournal", "Syndicator", "MasterOptions_CraftersJournal_BankMats" },
        tip = "Crafter's Journal counts your bags only, so it has you buy what's in your bank. With this its routes, batches and assistant say \"Take 20x Linen Cloth from the bank\" first and have you buy the rest, its Shopping list has only the rest left to buy (\"20 in your bank\" on the row; \"40 on your Warrior\" is a note about your other characters), and To Auctionator leaves out what's in the bank. Your bank and the account bank, as Syndicator (Baganator's) recorded them. A click on the step takes them out at the bank, and leads you to the nearest banker elsewhere (with Questie). What you can craft now still counts your bags only.\n\nThe record is this computer's: if you play on two, open the bank after changing it on the other one.",
        get = function() return not (MasterOptionsDB and MasterOptionsDB.cjBank == false) end,
        set = function(v)
            MasterOptionsDB = MasterOptionsDB or {}; MasterOptionsDB.cjBank = v and true or false
            local m = _G.MasterOptions_CraftersJournalBank
            if m and m.Refresh then m.Refresh() end
        end,
    },
    {
        -- (MasterOptionsDB.keepCooking: false = off; Modules\Vendor\KeepCooking.lua)
        kind = "toggle", label = "Keep what your Cooking still levels from", rec = true, since = 62,
        needs = "MasterOptions_KeepCooking",
        tip = "Raw fish, meat, eggs and the rest that the Cooking recipes you know use while they're still orange or yellow for you (Crafter's Journal's recipe data): enough for a craft per point up to green, at most 20 crafts. Not sold by GearMatic, Extended Vendor or Crafter's Journal's vendor selling, not offered for deletion by DeleteCheapestItem, and kept in Crafter's Journal's bag ticks and tooltips. Raw fish count as food in the game, so Never auto-sell crafting materials doesn't keep them; this does, until the recipes go green.",
        get = function() return not (MasterOptionsDB and MasterOptionsDB.keepCooking == false) end,
        set = function(v)
            MasterOptionsDB = MasterOptionsDB or {}; MasterOptionsDB.keepCooking = v and true or false
            if _G.MasterOptions_KeepCooking then MasterOptions_KeepCooking.Refresh() end
        end,
    },
    {
        -- (MasterOptionsDB.keepRecipes: false = off; Modules\Vendor\KeepRecipes.lua)
        kind = "toggle", label = "Keep recipes your characters don't know", rec = true, since = 50,
        needs = "MasterOptions_KeepRecipes",
        tip = "One copy of a recipe you or one of your other characters with that profession doesn't know yet is kept from selling and deleting: GearMatic doesn't sell it, Crafter's Journal's \"sell to a vendor\" doesn't take it, DeleteCheapestItem doesn't offer it, and it shows as kept in Crafter's Journal's bag icons and tooltips. A copy in your bank is the one kept; extra copies sell as before. Your other characters count once their profession window has been opened (Crafter's Journal saves what they know then). GearMatic already keeps one copy of a recipe for your own profession; this adds the ones your other characters need.",
        get = function() return not (MasterOptionsDB and MasterOptionsDB.keepRecipes == false) end,
        set = function(v)
            MasterOptionsDB = MasterOptionsDB or {}
            MasterOptionsDB.keepRecipes = v and true or false
            if MasterOptions_Shared.CraftersJournalBagsChanged then pcall(MasterOptions_Shared.CraftersJournalBagsChanged) end
        end,
    },
    {
        -- (MasterOptionsDB.keepMats: false = off; MasterOptions_Shared.KeepsMaterial, asked by GearMatic_SellGuard and
        -- CraftersJournal_VendorSell; Extended Vendor Forever keeps them itself)
        kind = "toggle", label = "Never auto-sell crafting materials", rec = true, since = 54,
        needs_any = { "MasterOptions_GearMatic_SellGuard", "MasterOptions_CraftersJournal_VendorSell" },
        tip = "Trade goods and reagents (cloth, ore, herbs, leather, elemental and the rest - what the game marks as a crafting material) are never sold by automatic selling: GearMatic's low-value selling, or what Crafter's Journal says to sell to a vendor (Also sell ... below: with this on, its Goods are the rest). Extended Vendor Forever keeps them already. Greys still sell with your junk; selling one yourself (right-click) is up to you.",
        get = function() return not (MasterOptionsDB and MasterOptionsDB.keepMats == false) end,
        set = function(v)
            MasterOptionsDB = MasterOptionsDB or {}
            MasterOptionsDB.keepMats = v and true or false
            if MasterOptions_Shared.CraftersJournalBagsChanged then pcall(MasterOptions_Shared.CraftersJournalBagsChanged) end
        end,
    },
    {
        -- (MasterOptionsDB.keepFishing: false = off; MasterOptions_Shared.FishingKeep, through KeptForYou)
        kind = "toggle", label = "Keep your fishing gear and lures", rec = true, since = 57, needs = "ForeverFishing",
        tip = "What you picked as fishing gear in Forever Fishing (its pole, hat and the rest - this character's) and the fishing lures it knows wait in your bags between casts. They're never sold - Extended Vendor's sell buttons, GearMatic's selling, what Crafter's Journal says to vendor - nor offered by DeleteCheapestItem, and Crafter's Journal's bag icon and tooltip say \"Kept - your fishing gear\". Selling one yourself (right-click) is up to you.",
        get = function() return not (MasterOptionsDB and MasterOptionsDB.keepFishing == false) end,
        set = function(v)
            MasterOptionsDB = MasterOptionsDB or {}
            MasterOptionsDB.keepFishing = v and true or false
            if MasterOptions_Shared.CraftersJournalBagsChanged then pcall(MasterOptions_Shared.CraftersJournalBagsChanged) end
        end,
    },
    {
        -- (MasterOptionsDB.aucBeatsVendor: false = off; Shared.lua: AuctionatorOverrules, in Crafter's Journal's entries)
        kind = "toggle", label = "Auctionator's price beats Crafter's Journal's vendor", rec = true, since = 55,
        needs = { "CraftersJournal", "Auctionator" },
        tip = "When Crafter's Journal says to sell something to a vendor but Auctionator's price for it, after the auction house's 5% cut, is clearly more - at least half as much again as the vendor pays, and seen in the last week - it's counted as an auction house item instead: its bag icon, the tooltip (\"Auctionator's price - a vendor pays only ...\"), the grey junk look and Master Options' vendor selling all follow. Crafter's Journal says vendor mostly when its own scan has no price for an item. Greys still go to the vendor.",
        get = function() return not (MasterOptionsDB and MasterOptionsDB.aucBeatsVendor == false) end,
        set = function(v)
            MasterOptionsDB = MasterOptionsDB or {}
            MasterOptionsDB.aucBeatsVendor = v and true or false
            if MasterOptions_Shared.CraftersJournalBagsChanged then pcall(MasterOptions_Shared.CraftersJournalBagsChanged) end
        end,
    },
    {
        -- (MasterOptionsDB.cjVendorSell; Modules\CraftersJournal\CraftersJournal_VendorSell.lua)
        kind = "choice", label = "Also sell what Crafter's Journal says to vendor", rec = "Goods", since = 46,
        needs = "MasterOptions_CraftersJournal_VendorSell", choices = { "Goods", "Goods and gear", "Off" },
        tip = "At a vendor, what Crafter's Journal's Inventory tab says to sell to a vendor is sold by GearMatic with your junk (on its \"always sell\" list for that visit only). What gets the vendor icon in your bags, as Crafter's Journal says it (its own prices weighed), when it sends all of an item to the vendor: never what it keeps some of for a route or puts on the auction house (now or later); never the never-sell list, GearMatic's, what your Crafter's Journal plans need, or your best food. Goods: materials, potions, food and other non-gear. Goods and gear: gear too, but never Pawn or GearMatic upgrades, set or loadout pieces. Nothing is sold while GearMatic's Sell junk is off. /mo cjvendor says what would be sold, and why not.",
        get = function()
            local m = MasterOptionsDB and MasterOptionsDB.cjVendorSell
            return (m == "all" and "Goods and gear") or (m == "off" and "Off") or "Goods" -- (nothing chosen: Goods)
        end,
        set = function(v)
            MasterOptionsDB = MasterOptionsDB or {}
            MasterOptionsDB.cjVendorSell = (v == "Goods and gear" and "all") or (v == "Off" and "off") or "goods"
        end,
    },

    { header = "Gathering nodes (ore and herbs)" },
    {
        kind = "choice", label = "World map pins from", rec = "OpenMap_Tweaks",
        needs = "OpenMap_Tweaks", choices = { "OpenMap_Tweaks", "Off" },
        tip = "OpenMap_Tweaks draws herb and ore spawn points on the world map.",
        get = function() return OMT() and OMT().gather and "OpenMap_Tweaks" or "Off" end,
        set = function(v) SetOMT("gather", "gather", v == "OpenMap_Tweaks") end,
    },
    -- (OpenMap_MiniMap records the spots you gather from too, and draws them: a third pin on the same herb)
    Multi("Minimap pins from", "OpenMap_Tweaks", 32,
        "OpenMap_Tweaks and OpenMap_MiniMap (its gathered spots: where you've looted a herb, ore or chest) can each put a pin on the minimap for the same node. Pick one. OpenMap_Tweaks can only show minimap pins while its world map pins are on.", {
        { "OpenMap_Tweaks", function() return OMT() and OMT().gather and OMT().gatherMinimap end,
          function(on)
              if on then SetOMT("gather", "gather", true) end
              SetOMT("gatherMinimap", "gather minimap", on)
          end },
        { "OpenMap_MiniMap", function() local p = OMM(); return p and p.gatherPins ~= false end,
          function(on) local p = OMM(); if p then p.gatherPins = on end end },
    }, "Off"),

    {
        kind = "choice", label = "Gathering pin size", rec = "Medium",
        needs = "OpenMap_Tweaks", choices = { "Small", "Medium", "Large" },
        tip = "One size for OpenMap_Tweaks' herb and ore pins on the world map and the minimap (by default 12 / 8 pixels). Small: 12 / 10. Medium: 14 / 12. Large: 16 / 14.",
        get = function()
            local o = OMT(); if not o then return "Medium" end
            for name, px in pairs(GATHER_PX) do if math.abs(px[1] - (o.gatherIconSize or 12)) < 0.6 then return name end end
            return "Mixed"
        end,
        set = function(v)
            local px, o = GATHER_PX[v], OMT()
            -- (written straight in: its /omt gather size prints its whole status each time; its minimap pins read
            -- the size as they draw, its world map pins at the map's next redraw)
            if px and o then o.gatherIconSize, o.gatherMinimapSize = px[1], px[2] end
        end,
    },

    { header = "Maps" },
    {
        -- OpenMap and Dungeon Journal both show a map inside a dungeon; MasterOptions_DungeonJournal_OpenMap
        -- (which replaces OpenMap_NoDungeonMap) turns OpenMap's off and opens Dungeon Journal's from OpenMap's
        -- entrance icons instead. Read as that patch loads, so a change needs a reload.
        kind = "choice", label = "Map inside dungeons", rec = "Dungeon Journal", since = 11, reload = true,
        needs = { "OpenMap", "ForeverDungeonJournal", "MasterOptions_DungeonJournal_OpenMap" },
        choices = { "Dungeon Journal", "OpenMap" },
        tip = "OpenMap and Dungeon Journal both put a map of the dungeon on the world map when you're inside one. Dungeon Journal: OpenMap's own \"Dungeon maps inside dungeons\" is off (the rest of OpenMap's dungeon features stay). OpenMap: its own dungeon map. What an entrance click opens: the next row.",
        get = function() return (MasterOptionsDB and MasterOptionsDB.dungeonMap == "openmap") and "OpenMap" or "Dungeon Journal" end,
        set = function(v) MasterOptionsDB.dungeonMap = (v == "OpenMap") and "openmap" or nil end,
    },
    {
        -- OpenMap has its own "Clicking a dungeon entrance opens" (its map / Dungeon Journal's page:
        -- worldmap.entranceClick); MasterOptions_DungeonJournal_OpenMap adds Dungeon Journal's map of the dungeon.
        -- One choice for the three, written to OpenMap's option too. (No `since`: recommended for a new
        -- character only - an update keeps what your entrances open now.)
        kind = "choice", label = "Dungeon entrance click", rec = "Dungeon Journal map", reload = true,
        needs = { "OpenMap", "ForeverDungeonJournal", "MasterOptions_DungeonJournal_OpenMap" },
        choices = { "Dungeon Journal map", "Dungeon Journal page", "OpenMap's map" },
        tip = "What clicking a dungeon entrance on OpenMap's world map opens. Dungeon Journal map: Dungeon Journal's map of that dungeon on the world map (a list when several share the entrance; right-click or Esc back). Dungeon Journal page: its journal page (OpenMap's own option). OpenMap's map: OpenMap's map of the dungeon.",
        get = function()
            local v = MasterOptionsDB and MasterOptionsDB.entranceClick
            if v == nil then v = (MasterOptionsDB and MasterOptionsDB.dungeonMap == "openmap") and "openmap" or "djmap" end
            return (v == "djpage" and "Dungeon Journal page") or (v == "openmap" and "OpenMap's map") or "Dungeon Journal map"
        end,
        set = function(v)
            MasterOptionsDB.entranceClick = (v == "Dungeon Journal page" and "djpage") or (v == "OpenMap's map" and "openmap") or "djmap"
        end,
    },
    -- OpenMap and Legacy Forever both mark dungeon entrances and the places left to explore (AddonSettings.lua:
    -- ENTRANCE_SOURCES, EXPLORE_SOURCES). Recommended only where both show (conflictSince): one alone is left as it is.
    (function()
        local row = Multi("Dungeon entrance icons", "OpenMap", nil,
            "OpenMap (each dungeon's and raid's entrance with its levels; clicking one: Dungeon entrance click above) and Legacy Forever (a pin per entrance for its challenges, cleared ones faded) put an icon on the same entrances. Pick one. Legacy Forever's map menu still lists its dungeons either way.",
            MO.ENTRANCE_SOURCES, "Off")
        row.needs, row.conflictSince = { "OpenMap", "LegacyForever" }, 75
        return row
    end)(),
    (function()
        local row = Multi("Places left to explore", "OpenMap", nil,
            "OpenMap (Show places to explore: an outline and a pin for each place an Explore achievement still needs; and its \"Darken\" unexplored areas) and Legacy Forever (its shading of undiscovered areas, and \"Show where to discover areas\") mark the same places. Pick one. OpenMap's \"Hide unexplored areas\" is left as it is. Explore this zone (/mo explore) works with either.",
            MO.EXPLORE_SOURCES, "Off")
        row.needs, row.conflictSince = { "OpenMap", "LegacyForever" }, 75
        return row
    end)(),
    {
        kind = "choice", label = "Town NPC icons", rec = "Questie", since = 21, scope = "character",
        needs = "Questie", choices = { "Questie", "Game's tracking", "OpenMap + game's tracking" },
        choiceNeeds = { ["OpenMap + game's tracking"] = "OpenMap" },
        tip = "Auctioneer, banker, battlemaster, innkeeper, mailbox, repair and stable master icons (flight masters: their own row with OpenMap): the game's minimap tracking, Questie's townsfolk menu and OpenMap's Townsfolk menu can all draw them, so a kind ticked in two shows twice. Questie: on the world map and the minimap (pick the kinds in Questie's menu). Game's tracking: on the minimap only. OpenMap + game's tracking: OpenMap's on the world map, the game's on the minimap (battlemasters: the game's only). Switching moves the kinds you have on to the one you pick; trainers and the rest stay as they are. With OpenMap, the kinds Questie has too are taken out of OpenMap's Townsfolk menu (they're picked in Questie's) - unless you pick OpenMap + game's tracking.",
        get = TownGet, set = TownSet,
    },
    {
        kind = "choice", label = "Flight masters", rec = "OpenMap", since = 32, scope = "character",
        needs = { "OpenMap", "Questie" }, choices = { "OpenMap", "Questie" },
        choiceNeeds = { Questie = function() return not Loaded("OpenMap_Tweaks") end },
        tip = "OpenMap (its flight masters, with the routes you know; OpenMap_MiniMap's on the minimap) and Questie (its townsfolk Flight Master) both draw flight masters, so each showed twice. OpenMap: Questie's off. Questie: OpenMap's off - but OpenMap_Tweaks turns OpenMap's back on whenever the map opens, so with OpenMap_Tweaks installed only OpenMap is offered. The game's minimap tracking of flight masters goes off either way.",
        get = MO.FlightGet, set = MO.FlightSet,
    },
    {
        kind = "choice", label = "World map coordinates", rec = "OpenMap", since = 32, reload = true,
        needs = { "OpenMap", "Questie" }, choices = { "OpenMap", "Questie", "Off" }, off = "Off",
        tip = "OpenMap's coordinates bar and Questie's (in the map's title) both show your and the cursor's coordinates. Questie's cursor figure is for the zone the map shows underneath, which on OpenMap's stitched map can differ from where the cursor is. OpenMap: its bar. Questie: Questie's. Takes a reload.",
        get = MO.MapCoordsGet, set = MO.MapCoordsSet,
    },

    {
        -- (MasterOptionsDB.booksZone: false = off; Modules\Maps\OpenMap_LibraryBooks.lua)
        kind = "toggle", label = "Tell me about library books in a zone", rec = true, since = 66,
        needs = "MasterOptions_OpenMap_LibraryBooks",
        tip = "A chat line when you come into a zone with library books you're missing: how many and which, once a session for each zone. With Shortest Path, its [Take me there] link starts a journey through them, the shortest way. Nothing is said on a flight, in a dungeon, in a zone above your level, while a book route is under way, or with the books hidden on OpenMap's map.",
        get = function() return not (MasterOptionsDB and MasterOptionsDB.booksZone == false) end,
        set = function(v) MasterOptionsDB = MasterOptionsDB or {}; MasterOptionsDB.booksZone = v and true or false end,
    },

    { header = "Routes and waypoints" },
    {
        kind = "choice", label = "Navigation arrow", rec = "Shortest Path's arrow", since = 32,
        needs = "ShortestPathForever", choices = { "Shortest Path's arrow", "Destination pin only" },
        tip = "While ShortestPathForever leads you somewhere, it shows its own arrow on screen and the game's waypoint marker. Shortest Path's arrow: both. Destination pin only: its arrow hidden, and its pin over the destination (its Show a pin over the destination) leads instead - one marker on screen. (Since ShortestPathForever 1.49.4 its arrow off also takes the game's marker away, so the pin is turned on with it; TomTom's arrow, if you use it, stays.)",
        get = MO.ArrowGet, set = MO.ArrowSet,
    },
    {
        kind = "choice", label = "Arrow text", rec = "Both", since = 32,
        needs = "ShortestPathForever", choices = { "Distance", "Time", "Both" },
        tip = "What ShortestPathForever's arrow says under it: the distance left, the time left, or both.",
        get = MO.ArrowTextGet, set = MO.ArrowTextSet,
    },
    {
        -- ShortestPathForever's own "Move the arrow" (its Settings > Interface > Direction arrow): registered with the
        -- game's Settings as ShortestPathForever_arrowMove - read and switched through it, nothing of ours saved. No
        -- recommendation: a switch you flip while placing it, not a setting.
        kind = "toggle", label = "Move Shortest Path's arrow",
        needs = "ShortestPathForever",
        tip = "On: Shortest Path's direction arrow shows over a dark box (with or without a journey) to drag anywhere; Shift-drag or the arrow keys nudge it, right-click puts it back in its own place. Off: locked again and click-through, where you left it. The same switch as Shortest Path's own \"Move the arrow\".",
        get = function()
            local s = Settings and Settings.GetSetting and Settings.GetSetting("ShortestPathForever_arrowMove")
            return s and s.GetValue and s:GetValue() == true or false
        end,
        set = function(v)
            local s = Settings and Settings.GetSetting and Settings.GetSetting("ShortestPathForever_arrowMove")
            if s and s.SetValue then s:SetValue(v and true or false) end
        end,
    },
    {
        kind = "choice", label = "Quest and recipe waypoints", rec = "Shortest Path journey", since = 32,
        needs = "ShortestPathForever", choices = { "Shortest Path journey", "Game's waypoint" },
        tip = "Questie (its tracker's Set TomTom target) and WhatsTraining send their waypoints to TomTom. Without TomTom installed, ShortestPathForever stands in for it. Shortest Path journey: each becomes a journey with a route (one at a time: a new one replaces the last). Game's waypoint: the game's own map pin and marker, no route. The same as Shortest Path's own \"Let guides set TomTom waypoints\"; takes effect at once.",
        get = MO.TargetsGet, set = MO.TargetsSet,
    },
    {
        -- (MasterOptionsDB.magePortals; AddonSettings.lua switches Shortest Path's partyMagePortals with your group)
        kind = "toggle", label = "Portals from a mage in your group", rec = true, since = 66, needs = "ShortestPathForever",
        tip = "Shortest Path's journeys may have you ask a mage in your group for a portal to one of your faction's capitals, when that's faster. Master Options turns its \"Ask a mage in my group for portals\" on only while that mage is level 40 or higher, when mages get their first portals. Which ones they've learned can't be seen: if they don't have the one asked for, untick that city in Shortest Path's settings (Party mage portals).",
        get = MO.MagePortalsGet, set = MO.MagePortalsSet,
    },
    {
        -- (no recommendation: on, a character without a profession finds no trainer to learn it from)
        kind = "toggle", label = "Nearby services: only my professions", needs = "ShortestPathForever",
        tip = "Shortest Path's Nearby services (and its town icons on the world map) leave out the trainers and supply vendors of professions this character hasn't learned. For all your characters: one that still has to learn a profession won't find its trainer there. The same as Shortest Path's \"Only my professions\".",
        get = MO.MyProfessionsGet, set = MO.MyProfessionsSet,
    },

    { header = "Nameplates" },
    {
        kind = "choice", label = "Quest icons on nameplates", rec = "BetterBlizzPlates", since = 13, reload = true,
        choices = { "BetterBlizzPlates", "Questie", "Off" },
        tip = "Questie and BetterBlizzPlates can both mark the mobs your quests need with an icon on their nameplate, so a mob gets two. BetterBlizzPlates reads the game's own quest data (Forever's own quests too, and in dungeons); Questie uses its quest database (and has no nameplate icons in Forever's dungeons).",
        get = function()
            local q = QuestieProfile()
            local b = Loaded("BetterBlizzPlates") and type(_G.BetterBlizzPlatesDB) == "table" and _G.BetterBlizzPlatesDB
            local qOn = q and q.nameplateEnabled ~= false
            local bOn = b and b.questIndicator == true
            if qOn and bOn then return "Both (conflict)" end
            return bOn and "BetterBlizzPlates" or qOn and "Questie" or "Off"
        end,
        set = function(v)
            local q = QuestieProfile()
            if q then q.nameplateEnabled = (v == "Questie") end
            local b = Loaded("BetterBlizzPlates") and type(_G.BetterBlizzPlatesDB) == "table" and _G.BetterBlizzPlatesDB
            if b then b.questIndicator = (v == "BetterBlizzPlates") end
        end,
    },

    {
        kind = "choice", label = "Quest icon on your target's frame", rec = "BetterBlizzFrames", since = 15, reload = true,
        conflictSince = 72, -- (until then Questie's was taken to need its nameplate icons: both on went unseen)
        choices = { "BetterBlizzFrames", "Questie", "Off" },
        tip = "BetterBlizzFrames and Questie can both put a quest icon on the target (and focus) frame of a mob your quests need, so it gets two.",
        get = function()
            local q = QuestieProfile()
            local b = Loaded("BetterBlizzFrames") and type(_G.BetterBlizzFramesDB) == "table" and _G.BetterBlizzFramesDB
            local qOn = q and q.nameplateTargetFrameEnabled ~= false -- (its own switch: also with Questie's nameplate icons off)
            local bOn = b and b.questIndicator == true
            if qOn and bOn then return "Both (conflict)" end
            return bOn and "BetterBlizzFrames" or qOn and "Questie" or "Off"
        end,
        set = function(v)
            local q = QuestieProfile()
            if q then q.nameplateTargetFrameEnabled = (v == "Questie") end
            local b = Loaded("BetterBlizzFrames") and type(_G.BetterBlizzFramesDB) == "table" and _G.BetterBlizzFramesDB
            if b then b.questIndicator = (v == "BetterBlizzFrames") end
        end,
    },

    { header = "Tooltips" },
    Multi("Auction price", "Auctionator", 4,
        "Auctionator and CheapUpgrades can each add an auction house price line.", {
        { "Auctionator",
          function() return AUC("auction_tooltips") end,
          function(on) AUC("auction_tooltips", on) end },
        { "CheapUpgrades",
          function() return PartOn(CU(), "tooltip", "tooltipPrice") end,
          -- (its master switch "Item tooltips" too: off, the line would never show)
          function(on) SetPart(CU(), "tooltip", "tooltipPrice", "tooltipUpgrades", on) end },
    }, "Off"),
    Multi("Vendor sell price", "Game's own line", 4,
        "The game already shows \"Sell Price\" on every item. Auctionator can add a second vendor line.", {
        { "Auctionator",
          function() return AUC("vendor_tooltips") end,
          function(on) AUC("vendor_tooltips", on) end },
    }, "Game's own line"),
    Multi("Upgrade % per spec", PawnElseGearMatic, 4,
        "Pawn, GearMatic and CheapUpgrades can each list an upgrade size for every spec. With \"Stat weights\" below set to Pawn they all value items with Pawn's scales; Pawn's own line is the most compact and matches Baganator's bag arrows.", {
        { "Pawn",
          function() local pw = PAWN(); return pw and pw.ShowUpgradesOnTooltips and true or false end,
          function(on) local pw = PAWN(); if pw then pw.ShowUpgradesOnTooltips = on end end },
        { "GearMatic",
          -- (its item tooltip line: autoDetectTooltip, shown while autoDetect is on too - ItemTooltipHook.lua.
          -- showInTooltip, used here before 2.3.2, is only its summary on a character's mouseover tooltip)
          function() return PartOn(GM(), "autoDetect", "autoDetectTooltip") end,
          function(on) SetPart(GM(), "autoDetect", "autoDetectTooltip", "autoDetectQuestReward", on) end },
        { "CheapUpgrades",
          function() return PartOn(CU(), "tooltip", "tooltipUpgrades") end,
          function(on) SetPart(CU(), "tooltip", "tooltipUpgrades", "tooltipPrice", on) end },
    }, "Off"),
    {
        -- Two addons can say where an item comes from, each with its own reach: GearMatic (ItemTooltipHook.lua:
        -- profile.dropRateTooltip, WoW Forever: the creature or chest and the chance), Dungeon Journal
        -- (ItemSource.lua: ForeverDungeonJournalDB.itemSourceStrip, on unless false: the boss, or the quest). Not a conflict -
        -- "All" is a choice of its own, and two on shows as "A + B".
        kind = "choice", label = "Where an item drops (tooltip)", rec = "GearMatic", since = 29,
        needs_any = { "GearMatic", "ForeverDungeonJournal" },
        choices = { "GearMatic", "Dungeon Journal", "All", "Off" }, off = "Off",
        choiceNeeds = { ["Dungeon Journal"] = "ForeverDungeonJournal", All = { "GearMatic", "ForeverDungeonJournal" } },
        tip = "GearMatic and Dungeon Journal can each add lines to item tooltips saying where an item comes from. GearMatic: the creature or chest and how often it drops (from what GearMatic players looted; a Classic estimate until enough is known). Dungeon Journal: the boss, or the quest it's a reward of. All: both lines.",
        get = function()
            local on, n = {}, 0
            for _, src in ipairs(DROP_SOURCES) do
                if src.loaded() then n = n + 1; if src.get() then on[#on + 1] = src.name end end
            end
            if #on == 0 then return "Off" end
            if #on == n and n > 1 then return "All" end
            return table.concat(on, " + ")
        end,
        set = function(v)
            for _, src in ipairs(DROP_SOURCES) do
                if src.loaded() then src.set(v == src.name or v == "All") end
            end
        end,
    },
    {
        kind = "choice", label = "Counts on your characters", since = 3, rec = "Syndicator",
        needs = "Syndicator", choices = { "Syndicator", "Off" },
        tip = "Syndicator (used by Baganator) lists how many each of your characters has.",
        get = function() return SYN() and SYN().show_inventory_tooltips ~= false and "Syndicator" or "Off" end,
        set = function(v) local sy = SYN(); if sy then sy.show_inventory_tooltips = (v == "Syndicator") end end,
    },

    { header = "Stat weights" },
    {
        -- (since 16: applied again - before, it switched with /pff, which left a stock scale with no spec,
        -- "Rogue: Off Hand", shown next to Pawn Forever's)
        kind = "choice", label = "Pawn scales", rec = "Pawn Forever", since = 16, scope = "character",
        needs = { "Pawn", "Pawn_Forever" }, choices = { "Pawn Forever", "Pawn stock" },
        tip = "Which Pawn scales this character shows: Pawn Forever's (weights for WoW Forever, leveling and level 60) or Pawn's stock Classic ones. Pawn keeps this per character. GearMatic, CheapUpgrades and the quest reward pick follow whatever Pawn shows.",
        get = function()
            local pw = PAWN(); if not (pw and type(pw.Scales) == "table") then return "Pawn Forever" end
            local _, _, classID = UnitClass("player")
            local forever, stock = false, false
            for _, s in pairs(pw.Scales) do
                if type(s) == "table" and s.ClassID == classID and PawnShows(s) then
                    if s.Provider == "PawnForever" then forever = true elseif s.Provider == "Classic" then stock = true end
                end
            end
            if forever and stock then return "Both (conflict)" end
            return stock and "Pawn stock" or "Pawn Forever"
        end,
        set = function(v) SetPawnScales(v ~= "Pawn stock"); pcall(FollowSpec) end,
    },
    {
        kind = "choice", label = "Spec for Pawn and CheapUpgrades", rec = "Follow GearMatic", since = 26,
        needs = "GearMatic", choices = { "Follow GearMatic", "Your own choice" },
        tip = "GearMatic works out your spec from your talents (and its own Cat / Bear choice for Feral). Follow GearMatic: Pawn shows only that spec's scale (of the set you use - Pawn Forever's or stock; scales for no particular spec stay as they are), and CheapUpgrades' spec and ticked specs are that spec (unless CheapUpgrades follows GearMatic's spec, below, is off) - so upgrade arrows, tooltips, quest rewards and the auction house all judge by one spec, and follow a talent change. Your own choice: Pawn shows the scales you tick (upgrades for any of them, off-spec too), and CheapUpgrades keeps a spec you pick there. Either way, selling and deleting (vendor selling, GearMatic's sell guard, DeleteCheapestItem) keep Pawn's upgrades and best items for every spec of the set you use - following, the other specs are counted for that check only.",
        get = function() return FollowSpecOn() and "Follow GearMatic" or "Your own choice" end,
        set = function(v)
            -- (not `(v ~= ...) and false or nil`: that is always nil)
            if v == "Follow GearMatic" then MasterOptionsDB.specFollow = nil else MasterOptionsDB.specFollow = false end
            pcall(FollowSpec)
        end,
    },
    {
        kind = "choice", label = "GearMatic stat weights", since = 5, scope = "character",
        rec = function() return Judge() == "Pawn" and "Pawn" or "GearMatic's own" end,
        needs = { "GearMatic", "Pawn" }, off = "GearMatic's own",
        tip = "Pawn: GearMatic scores, marks and auto-equips with the Pawn scale this character shows in Pawn (Pawn Forever's, once it has swapped them in), and Pawn itself works out each item's value, so GearMatic agrees with Pawn. Show or hide scales in Pawn to change it. GearMatic's own: its Icy Veins guide weights.",
        choices = { "Pawn", "GearMatic's own" },
        get = function()
            local g = GM()
            if not (g and g.usePawnWeights) or GMBuiltinChosen() then return "GearMatic's own" end
            return "Pawn"
        end,
        set = function(v)
            local g = GM(); if not g then return end
            local si = _G.GearMatic and _G.GearMatic.ScaleImport
            local pawn = (v == "Pawn")
            g.usePawnWeights = pawn
            g.pawnAutoImport = pawn -- copies of Pawn's scales are refreshed at every login
            SyncPawnHidden()
            if pawn then
                -- back off GearMatic's built-in guide and any pinned scale, so Pawn's is picked
                if si and si.UsePawnScale then pcall(si.UsePawnScale) end
            elseif si and si.UseBuiltinScale then
                pcall(si.UseBuiltinScale)
            end
            RefreshGearMatic()
        end,
    },
    {
        kind = "toggle", label = "CheapUpgrades: use Pawn's weights", since = 5,
        rec = function() return Judge() == "Pawn" end,
        needs = { "CheapUpgrades", "Pawn" },
        tip = "CheapUpgrades asks Pawn what each item is worth, with the Pawn scale shown for your spec. A weights profile in CheapUpgrades still comes first (also the \"GearMatic\" one CheapUpgrades / GearMatic gives it), and a Pawn scale picked for a spec in CheapUpgrades' Stat weights is used instead of the one Pawn shows.",
        get = function() local c = CU(); return c ~= nil and c.usePawn == true end,
        set = function(v)
            local c = CU(); if not c then return end
            c.usePawn = v
            local cu = _G.CheapUpgrades
            if type(cu) == "table" then
                if v and cu.Engine and cu.Engine.NotePawnLinks then pcall(cu.Engine.NotePawnLinks) end
                if cu.Refresh and cu.SafeCall then pcall(cu.SafeCall, cu, cu.Refresh, cu) end
            end
        end,
    },
    {
        -- (MasterOptionsDB.cuFollowSpec: false = off; Modules\Gear\CheapUpgrades_GearMatic.lua)
        kind = "toggle", label = "CheapUpgrades follows GearMatic's spec", rec = true, since = 56,
        needs = { "CheapUpgrades", "GearMatic", "MasterOptions_CheapUpgrades_GearMatic" },
        tip = "CheapUpgrades' \"Which spec do you play?\" box on every new character isn't shown: its spec is the one GearMatic scores you as - your Main spec pick in GearMatic, else the talent tree you put points in (cat or bear for a Feral druid as GearMatic has it). It follows GearMatic's changes; with Spec for Pawn and CheapUpgrades on Your own choice, a spec you then pick in CheapUpgrades yourself stays. Off: Master Options leaves CheapUpgrades' spec alone. Until GearMatic knows (no talent points yet) CheapUpgrades uses its first spec. /cu welcome still asks.",
        get = function() return not (MasterOptionsDB and MasterOptionsDB.cuFollowSpec == false) end,
        set = function(v)
            MasterOptionsDB = MasterOptionsDB or {}
            MasterOptionsDB.cuFollowSpec = v and true or false
            local m = _G.MasterOptions_CheapUpgradesGearMatic
            if v and m and m.FollowSpec then m.FollowSpec() end
        end,
    },
    (function()
        -- (MasterOptionsDB.offSpec[character]: CheapUpgrades' spec key; MasterOptions_Shared.OffSpec)
        local cu = _G.CheapUpgrades
        local _, class = UnitClass("player")
        local list = Loaded("CheapUpgrades") and type(cu) == "table" and type(cu.Scoring) == "table"
            and type(cu.Scoring.SPECS) == "table" and cu.Scoring.SPECS[class]
        list = type(list) == "table" and list or {}
        local AUTO = "Your other talent set's"
        local choices = { AUTO, "None" }
        for _, s in ipairs(list) do if type(s.name) == "string" then choices[#choices + 1] = s.name end end
        return {
            kind = "choice", label = "Your off-spec", rec = AUTO, since = 62, -- (no scope: a spec is this class's, never copied to your other characters)
            needs = { "CheapUpgrades", "GearMatic" }, choices = choices, off = "None",
            tip = "The other spec you gear for, besides the one GearMatic says you play. CheapUpgrades then watches exactly those two specs - upgrades in drops, quest rewards, bags and tooltips for your spec and your off-spec, a third spec unticked - when it follows GearMatic's spec (CheapUpgrades follows GearMatic's spec, or Spec for Pawn and CheapUpgrades: Follow GearMatic). Loot rolls say \"Upgrade for your <off-spec> spec\" only for this one, and Dungeon Journal's loot and dungeons, LFG Forever's groups and Pattern Market mark its upgrades in blue.\n\nYour other talent set's (dual spec): the spec GearMatic found in your other talent set the last time you used it - so switching sets swaps the two. Until you have used both sets, or without dual spec, there's none. None: CheapUpgrades watches your spec (and what you tick there), loot rolls name any other spec. Per character.",
            get = function()
                local pick = MasterOptions_Shared.OffSpecPick()
                if pick == nil then return AUTO end
                for _, s in ipairs(list) do if s.key == pick then return s.name end end
                return "None"
            end,
            set = function(v)
                local key = (v == "None") and "none" or nil
                for _, s in ipairs(list) do if s.name == v then key = s.key end end
                MasterOptions_Shared.SetOffSpec(key)
                pcall(FollowSpec)
                local m = _G.MasterOptions_CheapUpgradesGearMatic
                if m and m.FollowSpec then m.FollowSpec() end
            end,
        }
    end)(),

    { header = "Upgrade markers" },
    {
        kind = "toggle", label = "CheapUpgrades: \"+23%\" badges in bags", needs = "CheapUpgrades", rec = true,
        get = function() local c = CU(); return c and c.bagBadges ~= false end,
        set = function(v)
            local c = CU(); if c then c.bagBadges = v end
            local cu = _G.CheapUpgrades
            if cu and cu.Bags and cu.Bags.Refresh then pcall(cu.Bags.Refresh, cu.Bags) end
            if _G.Baganator and Baganator.API and Baganator.API.RequestItemButtonsRefresh then
                Baganator.API.RequestItemButtonsRefresh()
            end
        end,
    },
    {
        kind = "toggle", label = "GearMatic: auto-equip upgrades", needs = "GearMatic", rec = false,
        tip = "GearMatic equips gear it scores as better on its own. Turn off if you'd rather decide with Pawn or CheapUpgrades.",
        get = function() return gmOn("autoEquipUpgrades") and GM() ~= nil end,
        set = function(v) local g = GM(); if g then g.autoEquipUpgrades = v end end,
    },
    {
        -- (MasterOptionsDB.lootRollAutoGreed: true = on; Modules\Gear\GearMatic_LootRolls.lua)
        kind = "toggle", label = "Greed on gear none of your characters wants", rec = false, since = 62,
        needs = "MasterOptions_GearMatic_LootRolls",
        tip = "Rolls Greed for you on a group loot roll for gear that is no upgrade for you or your alts (GearMatic; Pawn with Pawn Forever), isn't best in slot, isn't a recipe or something your Crafter's Journal plans need, and doesn't bind on pickup. Chat says what it rolled on. GearMatic only asks the characters you set as alts (its Settings > Ignore Characters > Set as alt): with other characters and none set, nothing is rolled for you. Everything else waits for your click. Off by default.",
        get = function() return MasterOptionsDB and MasterOptionsDB.lootRollAutoGreed == true or false end,
        set = function(v) MasterOptionsDB = MasterOptionsDB or {}; MasterOptionsDB.lootRollAutoGreed = v and true or nil end,
    },
    {
        -- (GearMatic 6.15's charPaneExtras: on unless false; its Paperdoll redraws the character pane's marks)
        kind = "toggle", label = "GearMatic: missing enchants and gems", needs = "GearMatic", rec = true, since = 53,
        tip = "GearMatic marks each slot of your character pane whose item is missing an enchant or a gem (a small icon in the slot's top-left corner; its tooltip names Icy Veins' picks for your spec), and a worn item's tooltip names the enchant Icy Veins recommends for it. The same as GearMatic's own \"Show missing enchants and gems\".",
        get = function() return gmOn("charPaneExtras") and GM() ~= nil end,
        set = function(v)
            local g = GM(); if g then g.charPaneExtras = v and true or false end
            local pd = type(_G.GearMatic) == "table" and _G.GearMatic.Paperdoll
            if pd and type(pd.ApplyCharPaneSettings) == "function" then pcall(pd.ApplyCharPaneSettings) end
        end,
    },

    {
        -- (MasterOptionsDB.levelUpGear: false = off; Modules\Gear\LevelUpGear.lua)
        kind = "toggle", label = "Tell me which gear a new level unlocks", rec = true, since = 66,
        needs = "MasterOptions_LevelUpGear",
        tip = "A chat line when you level up, if gear in your bags that needed this level is an upgrade: its link and how big (+12%), or in blue how big for your off-spec. Judged as everywhere in Master Options: Pawn with Pawn Forever, else GearMatic with CheapUpgrades' size. After a fight when you level up in one. Nothing is put on for you.",
        get = function() return not (MasterOptionsDB and MasterOptionsDB.levelUpGear == false) end,
        set = function(v) MasterOptionsDB = MasterOptionsDB or {}; MasterOptionsDB.levelUpGear = v and true or false end,
    },
    {
        -- (MasterOptionsDB.gearSlots: nil = both; Modules\Gear\GearSlots.lua)
        kind = "choice", label = "Gear slots show", rec = "Item level and durability", since = 73,
        needs = "MasterOptions_GearSlots", choices = { "Item level and durability", "Item level", "Durability", "Nothing" }, off = "Nothing",
        tip = "On the gear slots of your character window: each item's level at the bottom of its slot, in its quality colour, and a bar up the slot's left edge once it's worn below full (green, yellow below half, red below a quarter). With the item levels, your average item level after your level at the top of the window. An inspected player's slots show the item levels. GearMatic's best-in-slot skull keeps its corner. Changes at once.",
        get = function()
            local m = MasterOptionsDB and MasterOptionsDB.gearSlots
            return (m == "ilvl" and "Item level") or (m == "durability" and "Durability") or (m == "off" and "Nothing") or "Item level and durability"
        end,
        set = function(v)
            MasterOptionsDB = MasterOptionsDB or {}
            MasterOptionsDB.gearSlots = (v == "Item level" and "ilvl") or (v == "Durability" and "durability") or (v == "Nothing" and "off") or nil
            local g = _G.MasterOptions_GearSlots
            if g then g.Refresh() end
        end,
    },
    {
        -- (Dungeon Journal 3.0.4's Track Reals: ForeverDungeonJournalDB.trackReals, through its FDJ.SetRealTrack)
        kind = "toggle", label = "Dungeon Journal: track Reals", rec = true, since = 66, needs = "ForeverDungeonJournal",
        tip = "Dungeon Journal shows on its dungeon cards how many Tarnished Undermine Reals you've looted there today, and in each boss list which bosses still have one for you (faded: looted). It starts over at the daily reset. The same as Track Reals on its Tarnished Undermine Real page.",
        get = function() local db = DJDB(); return db ~= nil and db.trackReals == true end,
        set = function(v)
            local fdj, db = _G.ForeverDungeonJournal_NS, DJDB()
            if type(fdj) == "table" and type(fdj.SetRealTrack) == "function" then pcall(fdj.SetRealTrack, v and true or false)
            elseif db then db.trackReals = v and true or nil end
        end,
    },

    { header = "Bags (Baganator)" },
    MatchedIconRow({
        -- (since 17: "Match stat weights" added, and recommended)
        kind = "choice", label = "Upgrade arrow in bags", rec = MATCH_ARROW, since = 17, reload = true,
        needs = "Baganator", choices = { MATCH_ARROW, "Pawn", "GearMatic", "Off" },
        choiceNeeds = { Pawn = "Pawn", GearMatic = "GearMatic" },
        tip = "Pawn's arrow and GearMatic's chevron both sit in the top-left corner of Baganator's bag slots. Match stat weights: the arrow of whoever judges upgrades under Stat weights - Pawn's while GearMatic uses Pawn's weights, GearMatic's chevron (which also marks upgrades for your alts) when it uses its own. Follows when you change that. Also sets Baganator's \"Upgrade\" plugin (its Upgrades category and search).",
        scope = "Baganator profile",
    }, "arrow", MATCH_ARROW, "Off", ArrowState, ApplyUpgradeArrow, MatchedArrow),
    MatchedIconRow({
        kind = "choice", label = "Junk coin in bags", rec = MATCH_JUNK, since = 17, reload = true,
        needs = "Baganator", choices = { MATCH_JUNK, "GearMatic", "Greys only" }, off = "Greys only",
        choiceNeeds = { GearMatic = { "GearMatic", "MasterOptions_GearMatic_Baganator" } },
        tip = "Which items Baganator marks with its junk coin (and sorts to the end). Match junk seller: exactly what the addon picked under Vendor > Sell junk automatically will sell - follows when you change that. GearMatic: greys, your GearMatic junk and marked items, outgrown gear and low-value items when turned on in GearMatic (needs MasterOptions_GearMatic_Baganator). Greys only: Baganator's own rule.",
        scope = "Baganator profile",
    }, "junk", MATCH_JUNK, "Greys only", JunkState, ApplyJunk, MatchedJunk),
    BaganatorToggle({
        label = "Grey out junk in bags", rec = true, since = 34, reload = true,
        tip = "Baganator shows every item with the junk coin in grey - so what will be sold at the next vendor stands out at a glance. Baganator's own \"Grey out junk\" setting.",
    }, "icon_grey_junk"),
    BaganatorToggle({
        label = "Mark what you can't use in red", rec = true, since = 66, reload = true,
        tip = "Baganator shows the items this character can't use in red: the wrong armor or weapon type, a level or a profession skill you don't have yet. Baganator's own \"Mark unusable items in red\" setting.",
    }, "icon_mark_unusable"),
    {
        -- (GearMatic's skull is Baganator's corner widget "gearmatic_bis", top right; Baganator auto-inserts a
        -- widget once only, so taking it out sticks)
        kind = "toggle", label = "Best-in-slot skull in bags", reload = true,
        needs = { "Baganator", "GearMatic" },
        tip = "GearMatic's skull in the top-right corner of Baganator's bag slots, on items that are best in slot for you. GearMatic has no switch for it in the bags (only for the character sheet).",
        get = function() local p = BAG(); return p ~= nil and CornerHas(p, "gearmatic_bis") end,
        set = function(v)
            local p = BAG(); if not p then return end
            if v then CornerAdd(p, "gearmatic_bis", CORNERS[2]) else CornerRemove(p, "gearmatic_bis") end
        end,
        scope = "Baganator profile",
    },
    {
        -- (Baganator corner widget "masteroptions_never_sell", Modules\Vendor\NeverSell.lua; first in the top right)
        kind = "toggle", label = "Never-sell lock in bags", rec = true, reload = true, needs = "Baganator",
        tip = "A lock in the top-right corner of every bag slot whose item is on the never-sell list (/mo > Never sell): no addon sells or deletes it.",
        get = function() local p = BAG(); return p ~= nil and CornerHas(p, "masteroptions_never_sell") end,
        set = function(v)
            local p = BAG(); if not p then return end
            if v then CornerAdd(p, "masteroptions_never_sell", CORNERS[2]) else CornerRemove(p, "masteroptions_never_sell") end
        end,
        scope = "Baganator profile",
    },
    {
        -- (Baganator corner widget "masteroptions_cj_advice", Modules\CraftersJournal\CraftersJournal_Baganator.lua; last in the top
        -- right, so the lock and GearMatic's skull win the corner; turns GearMatic's best-gold badges off - one
        -- verdict per slot)
        kind = "toggle", label = "Crafter's Journal advice in bags", rec = true, since = 46, reload = true,
        needs = { "Baganator", "MasterOptions_CraftersJournal_Baganator" },
        tip = "What Crafter's Journal says to do with each item you carry, as an icon in the top-right corner of Baganator's bag slots: a green tick for kept for a route you started, the disenchant icon when disenchanting is worth more than selling, the auctioneer for the auction house, the vendor's bag for a vendor. No vendor's bag where the junk coin already shows it goes at the next vendor. Turns GearMatic's best-gold badges off - the vendor $, the auction price tag and the disenchant marker say the same (one verdict per slot). Turn one on again and it stays; turn this off and they come back.",
        get = function() local p = BAG(); return p ~= nil and CornerHas(p, "masteroptions_cj_advice") end,
        set = function(v)
            local p = BAG(); if not p then return end
            CornerRemove(p, "masteroptions_cj_advice")
            if v then
                p[CORNERS[2]] = type(p[CORNERS[2]]) == "table" and p[CORNERS[2]] or {}
                table.insert(p[CORNERS[2]], "masteroptions_cj_advice")
                MasterOptions_Shared.BestGoldOff(true)
            else
                MasterOptions_Shared.BestGoldBack()
            end
        end,
        scope = "Baganator profile",
    },
    {
        -- (Baganator corner widget "masteroptions_cj_recipe", Modules\CraftersJournal\CraftersJournal_Baganator.lua; last in
        -- the bottom right, after the stack count)
        kind = "toggle", label = "Missing-recipe scroll in bags", rec = true, since = 50, reload = true,
        needs = { "Baganator", "MasterOptions_CraftersJournal_Baganator" },
        tip = "A scroll in the bottom-right corner of Baganator's bag and bank slots on a recipe you don't know yet (Crafter's Journal's recipe data); greyed when only one of your other characters with that profession is missing it. The same mark as in Dungeon Journal's loot. A stack shows its count instead.",
        get = function() local p = BAG(); return p ~= nil and CornerHas(p, "masteroptions_cj_recipe") end,
        set = function(v)
            local p = BAG(); if not p then return end
            CornerRemove(p, "masteroptions_cj_recipe")
            if v then
                p[CORNERS[4]] = type(p[CORNERS[4]]) == "table" and p[CORNERS[4]] or {}
                table.insert(p[CORNERS[4]], "masteroptions_cj_recipe")
            end
        end,
        scope = "Baganator profile",
    },
    {
        -- (Baganator corner widget "masteroptions_library_book", Modules\Maps\OpenMap_LibraryBooks.lua; last in the bottom
        -- right: you carry one of each, so no stack count there)
        kind = "toggle", label = "Library book mark in bags", rec = true, since = 63, reload = true,
        needs = { "Baganator", "MasterOptions_OpenMap_LibraryBooks" },
        tip = "The yellow question mark of a quest to hand in, in the bottom-right corner of Baganator's bag and bank slots, on a library book you haven't handed in yet. The book's tooltip says who takes it and how many you've handed in, with this on or off.",
        get = function() local p = BAG(); return p ~= nil and CornerHas(p, "masteroptions_library_book") end,
        set = function(v)
            local p = BAG(); if not p then return end
            CornerRemove(p, "masteroptions_library_book")
            if v then
                p[CORNERS[4]] = type(p[CORNERS[4]]) == "table" and p[CORNERS[4]] or {}
                table.insert(p[CORNERS[4]], "masteroptions_library_book")
            end
        end,
        scope = "Baganator profile",
    },
    {
        kind = "choice", label = "GearMatic vendor badge", needs = "GearMatic",
        choices = { "Gold $", "Gold coin", "Off" }, off = "Off",
        tip = "GearMatic's badge in the bottom-left corner of gear you don't need, when a vendor pays the most for it. Gold coin looks like Baganator's junk coin, which means \"will be sold\" - Gold $ keeps the two apart.",
        get = function()
            local s = GM(); if not s then return "Off" end
            if s.bestGoldShowVendor == false then return "Off" end
            return s.vendorMarkerStyle == "coin" and "Gold coin" or "Gold $"
        end,
        set = function(v)
            local s = GM(); if not s then return end
            s.bestGoldShowVendor = v ~= "Off"
            MasterOptions_Shared.BestGoldPicked("bestGoldShowVendor", v ~= "Off")
            if v ~= "Off" then s.vendorMarkerStyle = (v == "Gold coin") and "coin" or "dollar" end
            GMRefreshBagIcons()
        end,
    },
    {
        kind = "choice", label = "Bag icon size", needs = "Baganator",
        choices = { "Large", "Medium", "Small" },
        tip = "One size for the icons on Baganator's bag slots, whichever addon adds them: Pawn's arrow, the junk coin, GearMatic's corner badge, and any other addon's corner icons. Text (item level, counts, CheapUpgrades' \"+23%\") keeps Baganator's font size. Large: each addon's own size. Also sets GearMatic's Bag icon size, which since GearMatic 6.16 sizes only its corner badge: its upgrade arrow and best-in-slot skull are always Medium.",
        get = function() return BagIconSize() end,
        set = function(v)
            MasterOptionsDB.bagIconSize = ICON_SCALE[v] and v or "Large"
            ApplyBagIconSize()
        end,
    },

    { header = "Chat" },
    {
        kind = "toggle", label = "Annoying mode", rec = false, since = 28, scope = "character",
        needs_any = { "GearMatic", "Questie" },
        tip = "Addons posting in chat as you, for other players to see. Off turns all of these off (and remembers how each was, so On puts it back): GearMatic's upgrade posts to /party, /raid, /guild and battlegrounds, its emotes on equipping and after selling or repairing, the travel steps of its Drop Map arrow (\"Fly to ...\"); Questie's quest progress to your group. Lines only you see in your own chat stay as they are.",
        get = function() return AnnoyingOn() end,
        set = function(v) SetAnnoying(v) end,
    },
    {
        kind = "toggle", label = "Chat lines only you see", since = 29, scope = "character",
        needs_any = { "GearMatic", "CheapUpgrades", "Questie", "Auctionator", "ForeverDungeonJournal" },
        tip = "Notices addons print in your own chat window - nobody else sees them. Off turns all of these off (and remembers how each was, so On puts it back): GearMatic's line for each item you equip, its auto-equip reminder at login and its reminder to share recorded drops; CheapUpgrades' line when new gear in your bags is an upgrade; Questie's lines for items that start a quest and for your own quest updates; Auctionator's line for each new auction; Dungeon Journal's notices.",
        get = function() return ChatLinesOn() end,
        set = function(v) SetChatLines(v) end,
    },

    { header = "Quests" },
    {
        kind = "choice", label = "Pre-select best quest reward", rec = PawnElseGearMatic, since = 7,
        needs = "MasterOptions_DialogKey_Pawn", choices = { "Pawn", "GearMatic", "Off" },
        choiceNeeds = { Pawn = "Pawn", GearMatic = "GearMatic" },
        tip = "On the quest reward screen the best choice is selected for you, so DialogKey's key (or Complete Quest) takes it. Pawn: the biggest upgrade by the Pawn scales you show. GearMatic: the choice GearMatic marks as an upgrade for this character. With no upgrade, the biggest one for your off-spec (Upgrades > Your off-spec; chat says so), else the one worth most at a vendor. Needs the MasterOptions_DialogKey_Pawn patch.",
        get = function()
            local d = _G.MasterOptions_DialogKeyPawnDB
            local m = type(d) == "table" and d.mode or "pawn"
            -- (what the patch does: Pawn's pick without Pawn installed is GearMatic's - DialogKey_Pawn.lua Mode)
            if m == "pawn" and not Loaded("Pawn") and Loaded("GearMatic") then m = "gearmatic" end
            return (m == "gearmatic" and "GearMatic") or (m == "off" and "Off") or "Pawn"
        end,
        set = function(v)
            MasterOptions_DialogKeyPawnDB = MasterOptions_DialogKeyPawnDB or {}
            MasterOptions_DialogKeyPawnDB.mode = (v == "GearMatic" and "gearmatic") or (v == "Off" and "off") or "pawn"
        end,
    },
    {
        -- Pawn (PawnUI.lua: its arrow, bottom-left of the reward icon) and GearMatic (QuestRewardHook.lua: its
        -- chevron top-right, or a gold $ on the best vendor choice) both mark rewards - on the same buttons, and with
        -- GearMatic's own weights not always the same one. Only the markers: the pre-select above stays as it is, and
        -- GearMatic's autoDetect (its main switch) too, unless it's off and GearMatic's marker is picked.
        kind = "choice", label = "Quest reward marker", rec = PawnElseGearMatic, since = 23,
        needs_any = { "Pawn", "GearMatic" }, choices = { "Pawn", "GearMatic", "Both", "Off" },
        choiceNeeds = { Both = { "Pawn", "GearMatic" } },
        tip = "Pawn and GearMatic both mark the best quest reward, so the same reward button can get two markers (and, with GearMatic's own weights, on different rewards). Pick one - the same as Pre-select best quest reward above, so the selected reward and its marker agree. Pawn's setting is its \"quest upgrade advisor\" (also its world quest upgrade marks); GearMatic's only its quest reward marks.",
        get = function()
            local pw, g = PAWN(), GM()
            local p = pw ~= nil and pw.ShowQuestUpgradeAdvisor ~= false
            local m = PartOn(g, "autoDetect", "autoDetectQuestReward")
            return (p and m and "Both") or (p and "Pawn") or (m and "GearMatic") or "Off"
        end,
        set = function(v)
            local pw, g = PAWN(), GM()
            if pw then pw.ShowQuestUpgradeAdvisor = (v == "Pawn" or v == "Both") end
            SetPart(g, "autoDetect", "autoDetectQuestReward", "autoDetectTooltip", v == "GearMatic" or v == "Both")
        end,
    },

    { header = "Style" },
    {
        kind = "choice", label = "UI style", rec = "Blizzard bronze", reload = true, scope = "character",
        needs = "MasterOptions", choices = { "Blizzard bronze", "WoW classic", "Dark" },
        renamed = { WoW = "WoW classic" }, -- (its name until 2.35.0: a kept choice or a shared code has it)
        tip = UIStyleTip, get = UIStyleGet, set = UIStyleSet,
    },
    -- each addon's own style (AddonSettings.lua STYLES), as the preset above sets them
    MO.StyleRow("Game windows"),
    MO.StyleRow("Addon windows"),
    MO.StyleRow("Master Options windows"),
    MO.StyleRow("Baganator windows"),
    MO.StyleRow("Chattynator windows"),
    MO.StyleRow("Details windows"),
    MO.StyleRow("DeleteCheapestItem windows"),
    MO.StyleRow("Dungeon Journal windows"),
    MO.StyleRow("Vendor window"),
    MO.StyleRow("Spoken window"),
    MO.StyleRow("Spoken colour"),
    MO.StyleRow("Spoken small window"),
    MO.StyleRow("Unit frames"),
    MO.StyleRow("Cast bars"),
    MO.StyleRow("Action bar colour"),
    MO.StyleRow("Cast bar colour"),
    MO.StyleRow("BetterBlizzFrames dark mode"),
    {
        -- BetterBlizzFrames' minimap options move, re-skin or hide the same Minimap / MinimapCluster pieces
        -- OpenMap_MiniMap does (its classic minimap is applied as it loads: forever\modules\classicMinimap.lua)
        -- (shown, and recommended, only while both are loaded - when they fight: picking BetterBlizzFrames disables
        -- OpenMap_MiniMap, and after the reload this row is gone; turn it on again in the AddOns list)
        kind = "choice", label = "Minimap", rec = "OpenMap_MiniMap", since = 23, reload = true,
        needs = { "BetterBlizzFrames", "OpenMap_MiniMap" }, choices = { "OpenMap_MiniMap", "BetterBlizzFrames classic" },
        tip = "OpenMap_MiniMap and BetterBlizzFrames' minimap options (Classic minimap, Minimap tweaks, Hide minimap buttons, Hide minimap, Hide minimap in arena) work on the same frames and fight. OpenMap_MiniMap: those BetterBlizzFrames options off. BetterBlizzFrames classic: its classic minimap on and the OpenMap_MiniMap addon disabled (turn it on again in the AddOns list). Takes a reload.",
        get = function()
            local b = type(_G.BetterBlizzFramesDB) == "table" and _G.BetterBlizzFramesDB or {}
            local AO = C_AddOns or {}
            local state = AO.GetAddOnEnableState and AO.GetAddOnEnableState("OpenMap_MiniMap", UnitName("player"))
            if state == 0 and b.classicMinimap == true then return "BetterBlizzFrames classic" end -- (after the reload)
            local bbfOn = b.classicMinimap == true or b.foreverMinimapTweaks == true or b.hideMinimapButtons == true or b.hideMinimap == true
                or b.hideMinimapAuto == true
            return bbfOn and "Both (conflict)" or "OpenMap_MiniMap"
        end,
        set = function(v)
            local b = _G.BetterBlizzFramesDB
            local AO = C_AddOns or {}
            local enable, disable = AO.EnableAddOn or EnableAddOn, AO.DisableAddOn or DisableAddOn
            if v == "BetterBlizzFrames classic" then
                if type(b) == "table" then b.classicMinimap = true; b.SkipMinimapForeverTint = nil end
                if disable then pcall(disable, "OpenMap_MiniMap") end
            else
                if type(b) == "table" then
                    b.classicMinimap, b.foreverMinimapTweaks, b.hideMinimapButtons, b.hideMinimap = false, false, false, false
                    -- (its arena hiding hides the whole MinimapCluster - OpenMap_MiniMap's map with it)
                    b.hideMinimapAuto, b.hideMinimapAutoQueueEye = false, false
                    -- (BBF.TintForeverMinimap, at every login whatever the options: the minimap buttons' rings
                    -- tinted bronze - on OpenMap_MiniMap's map, its own look instead. A BetterBlizzFrames key with no
                    -- checkbox of its own.)
                    b.SkipMinimapForeverTint = true
                end
                if enable then pcall(enable, "OpenMap_MiniMap") end
            end
        end,
    },
    {
        kind = "choice", label = "Minimap buttons", rec = "On mouse-over", since = 32, reload = true,
        needs = "OpenMap_MiniMap", choices = { "On mouse-over", "Round the edge", "In a tray" },
        tip = "Other addons' minimap buttons (Questie, GearMatic, WhatsTraining...) on OpenMap_MiniMap's map: laid round its edge and shown only while the mouse is over the map, always round the edge, or gathered in a tray (one button that opens them). Takes a reload.",
        get = MO.ButtonsGet, set = MO.ButtonsSet,
    },
    {
        -- (MasterOptionsDB.buttonStyle: "own" = left alone; Modules\Maps\MinimapButtons.lua)
        kind = "choice", label = "Minimap button style", rec = "Matching", since = 73,
        needs = "MasterOptions_MinimapButtons", choices = { "Matching", "Each addon's own" }, off = "Each addon's own",
        tip = "Addons draw their minimap buttons in different sizes, some with a square icon in the round ring. Matching: the same ring on every button, with the icon centred and cut round. Each addon keeps its own picture, clicks and tooltip. Each addon's own: as the addons draw them. Changes at once.",
        get = function() return (MasterOptionsDB and MasterOptionsDB.buttonStyle == "own") and "Each addon's own" or "Matching" end,
        set = function(v)
            MasterOptionsDB = MasterOptionsDB or {}
            MasterOptionsDB.buttonStyle = (v == "Each addon's own") and "own" or nil
            local b = _G.MasterOptions_MinimapButtons
            if b and b.Apply then b.Apply() end
        end,
    },
    {
        -- (since 51: WoW classic, OpenMap_MiniMap's own "WoW Classic" border - the classic round minimap - is the
        -- default; Master Options' action-bar frame round the square map stays a choice)
        kind = "choice", label = "Minimap look", rec = "WoW classic", since = 51, reload = true,
        needs = "OpenMap_MiniMap", choices = { "WoW classic", "WoW Forever", "Action bar", "OpenMap's own" }, off = "OpenMap's own",
        tip = "WoW classic: OpenMap_MiniMap's classic round minimap (its WoW Classic border) - the ring, the zone's name on a plate above it, the clock below, and the tracking button, calendar and mail round the ring. WoW Forever: the game's own round minimap (its WoW Forever border) - the bronze ring, and the zone bar above it with the tracking button, clock and calendar. Action bar: OpenMap's square minimap and its zone bar framed with the same border as your action bar buttons, with Master Options' coordinates (Minimap coordinates). OpenMap's own: its square map with its thin dark border or gold frame (UI style picks which). Takes a reload.",
        get = function()
            local p = OMM()
            local look = p and p.shape == "round" and GAME_LOOKS[p.border]
            if look then return look end
            local d = _G.MasterOptions_MinimapBorderDB
            local square = not p or (p.shape or "square") == "square"
            return (square and not (type(d) == "table" and d.on == false)) and "Action bar" or "OpenMap's own"
        end,
        set = function(v)
            local p = OMM()
            MasterOptions_MinimapBorderDB = MasterOptions_MinimapBorderDB or {}
            MasterOptions_MinimapBorderDB.on = (v == "Action bar")
            if p then
                if v == "WoW classic" or v == "WoW Forever" then
                    p.shape, p.border = "round", v == "WoW Forever" and "forever" or "wow"
                else
                    -- (square; the game's own looks are a round map's: the dark border instead, or the gold one)
                    p.shape = "square"
                    if GAME_LOOKS[p.border] or p.border == nil then p.border = (v == "OpenMap's own") and "gold" or "dark" end
                end
            end
            local b = _G.MasterOptions_MinimapBorder
            if b and b.Apply then pcall(b.Apply) end
        end,
    },
    {
        kind = "choice", label = "Minimap border thickness", rec = "Thick", since = 20,
        needs = "MasterOptions_OpenMapMiniMap_Border", choices = { "As on buttons", "Thick", "Thicker" },
        tip = "How thick the action-bar border round the minimap is (Minimap look: Action bar): as on the action buttons themselves, or thicker (it's a much bigger frame). Changes at once.",
        get = function()
            local d = _G.MasterOptions_MinimapBorderDB
            local s = type(d) == "table" and d.scale or 1.6
            return (s <= 1.1 and "As on buttons") or (s >= 2 and "Thicker") or "Thick"
        end,
        set = function(v)
            MasterOptions_MinimapBorderDB = MasterOptions_MinimapBorderDB or {}
            MasterOptions_MinimapBorderDB.scale = (v == "As on buttons" and 1) or (v == "Thicker" and 2.2) or 1.6
            local b = _G.MasterOptions_MinimapBorder
            if b and b.Apply then pcall(b.Apply) end
        end,
    },
    {
        -- (since 39: "Inside, top right" recommended - simpler, and clear of the addon buttons round the edge)
        kind = "choice", label = "Minimap coordinates", rec = "Inside, top right", since = 39,
        needs = "MasterOptions_OpenMapMiniMap_Border",
        choices = { "Inside, top right", "Top left", "Top center", "Top right", "Bottom left", "Bottom center", "Bottom right", "Game's place" },
        tip = "Inside, top right: just the numbers, in the minimap's top-right corner - no tab, no background. Or the coordinates in a small tab sticking out of the minimap's frame, like the zone bar (same background and border): on its top or bottom edge, at the left, centre or right. When the minimap is so close to the top (or bottom) of the screen that the tab would stick off it, the tab goes on the other edge, and this row says so - move the minimap away from the screen's edge to have it where you picked. Shown while the game's coordinates setting is on (Edit Mode's minimap \"show coordinates\", or OpenMap's \"Coordinates under the map\"). Game's place: the game's own line on the map's bottom edge, where OpenMap's bottom row of addon buttons covers it. With the WoW classic or WoW Forever minimap (Minimap look) the game's own line is used. Changes at once.",
        -- (the row's short text: says so when the tab had to go on the other edge)
        desc = function()
            local b = _G.MasterOptions_MinimapBorder
            local wanted, used
            if b and b.CoordsSide then wanted, used = b.CoordsSide() end
            if wanted and used and wanted ~= used then
                return ("|cffffd200On the %s edge now:|r no room %s your minimap - it's at the %s of the screen. Move it away from the edge to have it %s."):format(
                    used, wanted == "top" and "above" or "below", wanted, wanted == "top" and "on top" or "at the bottom")
            end
            return "Inside the minimap's top-right corner, or in a small tab on its top or bottom edge."
        end,
        get = function()
            local d = _G.MasterOptions_MinimapBorderDB
            local m = type(d) == "table" and d.coords or nil
            if m == "game" then return "Game's place" end
            if m == "inside" then return "Inside, top right" end
            if m == nil or m == "top" then return "Top center" end
            local side, align = m:match("^(%a+)%-(%a+)$")
            if not side then return "Top center" end
            return side:sub(1, 1):upper() .. side:sub(2) .. " " .. align
        end,
        set = function(v)
            MasterOptions_MinimapBorderDB = MasterOptions_MinimapBorderDB or {}
            MasterOptions_MinimapBorderDB.coords = (v == "Game's place") and "game" or (v == "Inside, top right") and "inside"
                or v:lower():gsub(" ", "-")
            local b = _G.MasterOptions_MinimapBorder
            if b and b.PlaceCoords then pcall(b.PlaceCoords) end
        end,
    },

}
-- the modules (Modules\*.lua, once separate addons): on / off for the next load, and what each is doing now
local MODULE_STATE_TEXT = { on = "|cff66dd66running|r", off = "|cff9d9d9doff|r", error = "|cffff5555stopped by an error (Problems)|r",
    ["old folder"] = "|cffffd200standing aside: the old separate addon of the same name is still installed (Problems)|r" }
-- Every module (Modules\*.lua): its name, a title, the addons it needs (as its MasterOptions_Module line declares
-- them - the registry is empty while this file loads; tests\test_moduleslist.py checks the two agree, and that none
-- is missing), the defaults version it came with (since: turned on by Recommended on upgrading past it) and what it
-- does (tip), under the section it belongs in. Its row: the title, the tip's first sentence and what it needs under
-- it, the tick box greyed when a needed addon isn't loaded; the whole tip and what it's doing now in the tooltip.
local MODULES = {
    { header = "Modules: maps (on / off after a reload)" },
    { "DungeonJournal_OpenMap", "Dungeon Journal's map inside dungeons", { "ForeverDungeonJournal", "OpenMap" }, since = 11,
      tip = "Dungeon Journal's map of the dungeon inside dungeons instead of OpenMap's (Maps > Map inside dungeons), and OpenMap's dungeon entrance icons opening it (Dungeon entrance click) - a list to pick from where several dungeons share an entrance. Replaces OpenMap_NoDungeonMap." },
    { "DungeonJournal_ShowOnMap", "Dungeon Journal's Show on Map as an OpenMap pin", { "ForeverDungeonJournal", "OpenMap" }, since = 37,
      tip = "Dungeon Journal's Show on Map also puts a blue OpenMap pin there (named, followed like a pin you drop), gone again when Dungeon Journal clears its mark. A pin you wrote your own note on stays." },
    { "DungeonJournal_SpokenBosses", "Spoken's stories on Dungeon Journal's map", { "ForeverDungeonJournal", "Spoken_Bosses" }, since = 32,
      tip = "Spoken_Bosses tells the dungeon's story beside the world map when Dungeon Journal's map of it is shown there (Map inside dungeons, Dungeon entrance click), and a boss's story when you click the boss on that map." },
    { "ShortestPathForever_OpenMapPins", "One trip, one OpenMap pin", { "ShortestPathForever", "OpenMap" }, since = 32,
      tip = "One trip, one pin: every ShortestPathForever journey (Shift-click, a pin you follow in OpenMap, Dungeon Journal's Show on Map, a quest or recipe waypoint) has an OpenMap pin at its destination, and ShortestPathForever's own goal marker is hidden meanwhile (at the minimap's rim it stays, pointing the way). Any end - arriving, clearing, stopping, a new journey - clears the pin and OpenMap's following. A pin you wrote a note on, or one someone shared with you, stays. Shift-click on an OpenMap pin (yours, Dungeon Journal's, a shared one) journeys there; with a chat box open it still shares the pin." },
    { "ShortestPathForever_OpenMapMiniMap", "Journey shown on OpenMap's minimap at any zoom", { "ShortestPathForever", "OpenMap_MiniMap" }, since = 23,
      tip = "Shortest Path's journey goal on the minimap stays visible over OpenMap's painted minimap (it could fade away with the game's terrain). Zoomed out past the game's widest zoom, the route line and the goal use the whole minimap, at its scale (they were squeezed into a small circle round you)." },
    { "ShortestPathForever_OpenMapFlightmap", "Your journey's flight shown on OpenMap Flightmap", { "ShortestPathForever", "STBU_OpenMapFlightmap" }, since = 66,
      tip = "At a flight master, OpenMap Flightmap's map shows the flight your Shortest Path journey wants next: the destination lit and named, the route to it drawn with its stops, and both ends in view when the map opens. Point at another flight point to see that one instead. You still click the flight yourself. Shortest Path does this on the game's own flight map; its setting for that switches this off too." },
    { "ShortestPathForever_NpcMark", "The NPC your journey goes to is marked", { "ShortestPathForever" }, since = 67,
      tip = "Shortest Path puts two arrows at the nameplate of the NPC a journey goes to, but friendly NPCs usually have no nameplate. Within 60 yards of that NPC, the nameplates of friendly NPCs are turned on, and off again when the journey ends or you walk away. If you have them on anyway, they're left alone; BetterBlizzPlates doesn't save the change. With Questie, its waypoints to an NPC (a quest giver, say) are marked too, not only Nearby services. Not in dungeons. Shortest Path's \"Arrows on the NPC's nameplate\" switches it off too." },
    { "ShortestPathForever_Questie", "Shift-click on a Questie icon starts a journey there", { "ShortestPathForever", "Questie" }, since = 71,
      tip = "Shift-click on the map is Shortest Path's journey, but on a Questie quest giver it asked whether to hide the quest. Now it's a journey there too, on the world map and the minimap. To hide the quest in Questie: Alt-Shift-click. With a chat box open, the quest is still linked. Nothing changes if Alt is your journey key in Shortest Path." },
    { header = "Modules: gear (on / off after a reload)" },
    { "DungeonJournal_Upgrades", "Upgrade marks in Dungeon Journal's loot", { "ForeverDungeonJournal" }, since = 29,
      tip = "Dungeon Journal's loot marked: an upgrade arrow and how big (+23%) by whoever judges upgrades - Pawn with Pawn Forever, else GearMatic with CheapUpgrades' size - GearMatic's skull on what's best in slot for you, a cog on what your Crafter's Journal routes and shopping lists need, and a scroll on a recipe you don't know yet (greyed when only one of your other characters is missing it). Its dungeon cards and boss list show the arrow and how many upgrades for you their loot holds (with the skull when one is best in slot) - which runs and rolls are worth it. What's an upgrade for your off-spec only (Upgrades > Your off-spec) is in blue. No more hovering every item." },
    { "WhatsTraining_SpecIgnore", "What's Training keeps an ignore list for each spec", { "WhatsTraining", "GearMatic" }, since = 62,
      tip = "The spells you ignore in What's Training (right-click a spell: Ignore) are kept per spec: when your spec changes (GearMatic's, from your talents - the one Pawn and CheapUpgrades follow), the ignored class spells are saved for the spec you left and the new spec's list comes back. What's Training's lists, its Available total, Everything left and the something-to-train chat line then follow your spec. The first time in a spec it starts from what you have. Ignored recipes aren't switched." },
    { "LFGForever_Upgrades", "LFG Forever's groups say how many upgrades their dungeon drops", { "LFGForever", "ForeverDungeonJournal" }, since = 62,
      tip = "Each group in LFG Forever's list gets \"3 upgrades\" (\", best in slot\" when one is) after its dungeon: the upgrades for you in that dungeon's loot, counted as on Dungeon Journal's dungeon cards (with DungeonJournal_Upgrades on). With an off-spec, \"2 for Resto\" in blue too. A group for several dungeons counts them together. Raids aren't counted." },
    { "LFGForever_FindGroup", "Shift-click Dungeon Journal's eye to find a group in LFG Forever", { "LFGForever", "ForeverDungeonJournal" }, since = 62,
      tip = "The eye on a Dungeon Journal dungeon page opens Blizzard's group finder; shift-click it and LFG Forever opens instead, with that dungeon picked and searched. A plain click is Dungeon Journal's as before. Not in combat (Dungeon Journal's eye isn't either)." },
    { "CheapUpgrades_GearMatic", "CheapUpgrades uses GearMatic's stat weights", { "CheapUpgrades", "GearMatic" }, since = 27,
      tip = "CheapUpgrades values items with GearMatic's stat weights: a \"GearMatic\" weights profile for every spec, kept up to date (level, talents) and used unless you picked a profile of your own in CheapUpgrades. Off: CheapUpgrades' own weights again." },
    { "GearMatic_SpecKeep", "Keep your best gear for every spec", { "GearMatic" }, since = 27,
      tip = "Gear that is your best or 2nd best for any of your specs in GearMatic is kept from selling (Master Options' and GearMatic's own) and from DeleteCheapestItem - off-spec pieces too. GearMatic itself only looks at the spec you play now. Works with or without Pawn." },
    { "GearMatic_Forever", "Separate GearMatic data per character", { "GearMatic" }, since = 7,
      tip = "Keeps GearMatic's data apart for characters that share a first name (Forever reports no realm, so GearMatic saved them as one). Turning it off later makes GearMatic go back to the shared record." },
    { "GearMatic_LootRolls", "Loot rolls say what the item is to you", { "GearMatic" }, since = 62,
      tip = "A line under the item's name on every Need / Greed roll: \"Upgrade +12%\" (and best in slot) for you - Pawn with Pawn Forever, else GearMatic with CheapUpgrades' size - \"Upgrade for an alt\" (greyed when it binds on pickup), a recipe you or an alt don't know, what your Crafter's Journal plans need, else \"Not an upgrade - sells for X\". No more hovering while the timer runs. Works wherever ForeverLootRollMover puts the rolls. Opt-in: Upgrade markers > Greed on gear none of your characters wants." },
    { "GearMatic_FishingQuiet", "No GearMatic alerts when your fishing gear goes on and off", { "GearMatic" }, since = 68,
      tip = "GearMatic says nothing when a fishing pole goes on, nor when the weapons you wore before go back on: no banner, chat line, sound or guild post. The same for the hat, boots and the rest Forever Fishing swaps for you. Any other piece you put on is announced as always." },
    { "LevelUpGear", "A level up says which gear in your bags you can wear now", {}, since = 66,
      tip = "When you level up, a chat line names the gear in your bags that needed this level and is an upgrade for you, or for your off-spec, and how big. Needs GearMatic, or Pawn with Pawn Forever, to judge it. Switch: Upgrade markers > Tell me which gear a new level unlocks." },
    { "DialogKey_Pawn", "Best quest reward pre-selected", { "DialogKey_Numy" }, since = 7,
      tip = "Pre-selects the best quest reward so DialogKey's key takes it (pick whose choice under Quests)." },
    { "GearSlots", "Item level and durability on your gear slots", {}, since = 73,
      tip = "Each item's level on the gear slots of your character window and of an inspected player's, and a durability bar on yours once an item is worn. What shows: Upgrade markers > Gear slots show." },
    { header = "Modules: selling (on / off after a reload)" },
    { "NeverSell", "One never-sell list for every addon", {}, since = 24,
      tip = "One never-sell list, kept the same in GearMatic (never auto-sold), Crafter's Journal (never offered for selling) and DeleteCheapestItem (never offered for deletion): add or remove an item in any of them, or with /mo never <item>, and it changes in all. /mo never lists it." },
    { "KeepFood", "Your best food, drink, ammo, potions, bandages and class consumables are kept from selling and deleting", {}, since = 48,
      tip = "Your best food (how much: Vendor and bank > Keep your best food) isn't sold by GearMatic (with GearMatic_SellGuard) or by Crafter's Journal's vendor selling, isn't offered for deletion by DeleteCheapestItem (with DeleteCheapestItem_Protect), and shows as kept in Crafter's Journal's bag icons and tooltips. A worse food you carry more of than of every better one is kept too. The same for drinks, buff food, potions, ammo, bandages and cures, and what's made for your class (Thistle Tea), each with its own number." },
    { "RunningLow", "A chat line when you're running low on what you normally carry", {}, since = 70,
      tip = "In a city, or at the auction house: which of your food, drink, potions, bandages, class consumables (Thistle Tea) and ammo are nearly used up, against how many you keep, and how many are in your bank. Switch: Vendor and bank > Tell me when I'm running low." },
    { "BestMacros", "Macros that always use your best potion, food, drink and bandage (and a lockbox for a rogue)", {}, since = 76,
      tip = "This character's macros MO Potion, MO Mana, MO Food, MO Drink, MO Bandage (on yourself) and MO Lockbox (Pick Lock on a locked box in your bags), written again after every bag change with what's best in your bags, as the KeepFood module ranks it. Each is made once there's something to put in it; drag them onto your bars from /macro. With none left a macro keeps the last one, so its count shows 0. A macro you delete isn't made again until /mo macros." },
    { "ExtendedVendor_AmmoRestock", "Your best ammo and class reagents on Extended Vendor's Restock list", { "ExtendedVendorForever" }, since = 58,
      tip = "Extended Vendor Forever's Restock list keeps an entry for your ammo (Vendor and bank > Restock your best ammo): the best ammo the vendor you're at sells for your ranged weapon and level, up to Keep your best ammo's number. And one for each reagent your spells use (Restock your class reagents): Flash Powder for Vanish, Blinding Powder for Blind, Arcane Powder, runes, candles, symbols, seeds, an Ankh. Its Restock button buys them; nothing is bought without that click." },
    { "TrainerSpells", "Spells for your spec marked at the class trainer", {}, since = 71,
      tip = "Stars in the class trainer's window. Gold: especially for you - your spec's spells, and the ones your talents use (a talent with points in it that is the spell, or names it: Improved Eviscerate, Dirty Deeds). Silver: what the whole class wants (armour, resurrection, cures). Blue: only your off-spec uses it. Their tooltips say which. For every class and spec, from Method's and Warcraft Tavern's WoW Forever guides. No star doesn't mean a spell is useless. Nothing on spells you ignore in What's Training. Needs GearMatic or CheapUpgrades to know your spec." },
    { "ForeverFishing_Training", "Tells you when the next Fishing rank can be learned, and takes you there", { "ForeverFishing" }, since = 71,
      tip = "A chat line when your skill and level are enough for the next Fishing rank, and again when you're at your cap: the trainer, the Expert book in Booty Bay, or Nat Pagle's quest and the fish still to catch. Its [Take me there] link starts a Shortest Path journey, for Journeyman to the trainer you reach soonest. Each is said once. /mo fishing: where you are and what the next rank needs." },
    { "WhatsTraining_TotalCost", "What's Training shows what everything left to train costs", { "WhatsTraining" }, since = 61,
      tip = "Beside What's Training's \"Available total\" on its What can I train? page: \"Everything left: X\" - every spell still to learn, now and at the levels to come, at What's Training's prices with its reputation discount. Hover it: now, next level, later levels, and the ranks of talents you don't have (not counted). Ignored spells and weapon skills aren't counted. And a chat line when there's something to train (Vendor and bank > Tell me when there's something to train)." },
    { "ExtendedVendor_SellGuard","Extended Vendor's selling keeps what's protected", { "ExtendedVendorForever" }, since = 52,
      tip = "Extended Vendor Forever's sell buttons (Sell Poor ... Epic+) and its auto-sell keep what Master Options protects, as GearMatic's selling does: the never-sell list, what your Crafter's Journal plans need, your best food and drink, a recipe one of your characters doesn't know, gear Pawn or GearMatic says to keep, GearMatic's set and loadout pieces. Its preview counts them as skipped (\"kept by Master Options\"). Its blacklist is one of the never-sell lists kept in sync." },
    { "KeepCooking", "What your Cooking still levels from is kept", { "CraftersJournal" }, since = 62,
      tip = "The raw fish, meat and other materials the Cooking recipes you know still give skill-ups from (orange or yellow, Crafter's Journal's recipe data) aren't sold by GearMatic (with GearMatic_SellGuard), Extended Vendor (with ExtendedVendor_SellGuard) or Crafter's Journal's vendor selling, aren't offered for deletion by DeleteCheapestItem (with DeleteCheapestItem_Protect), and show as kept in Crafter's Journal's bag icons and tooltips. Switch: Vendor and bank > Keep what your Cooking still levels from." },
    { "KeepRecipes", "A recipe your characters don't know is kept", { "CraftersJournal" }, since = 50,
      tip = "One copy of a recipe you or one of your other characters doesn't know yet (Crafter's Journal's recipe data) isn't sold by GearMatic (with GearMatic_SellGuard) or by Crafter's Journal's vendor selling, isn't offered for deletion by DeleteCheapestItem (with DeleteCheapestItem_Protect), and shows as kept in Crafter's Journal's bag icons and tooltips. Switch: Vendor and bank > Keep recipes your characters don't know." },
    { "CraftersJournal_Keep", "Materials your Crafter's Journal plans need are kept", { "CraftersJournal" }, since = 45,
      tip = "What the routes you started in Crafter's Journal and your shopping lists there still need isn't sold by GearMatic (with GearMatic_SellGuard), isn't offered for deletion by DeleteCheapestItem (with DeleteCheapestItem_Protect), and gets a cog in Dungeon Journal's loot. Crafter's Journal's own Inventory already keeps them from its sell list." },
    { "GearMatic_RepairGuard", "GearMatic's repair waits for upgrades in your bags", { "GearMatic" }, since = 46,
      tip = "GearMatic's automatic repair is held back while an upgrade in your bags would replace a damaged piece you wear (Pawn's or GearMatic's verdict); equip it at the vendor and GearMatic repairs the rest. Switch: Vendor and bank > Repair waits for upgrades in your bags." },
    { "GearMatic_SellGuard", "GearMatic's selling keeps what's protected", { "GearMatic" }, since = 25,
      tip = "GearMatic's gear and low-value selling keeps what Master Options protects: the never-sell list, materials your Crafter's Journal routes and shopping lists need, and gear Pawn calls an upgrade or your best for a spec, or GearMatic rates your best or 2nd best for any spec (with GearMatic_SpecKeep) - through GearMatic's own sell guard." },
    { "DeleteCheapestItem_Protect", "Keep gear and materials from being deleted", { "DeleteCheapestItem" }, since = 10,
      tip = "DeleteCheapestItem never offers upgrades (Pawn, GearMatic), best-in-slot items, set or loadout pieces, profession tools or materials your Crafter's Journal plans need. Kept as entries in its ignore list; only those it added are removed again." },
    { "CraftersJournal_BankMats", "Take Crafter's Journal materials out of the bank", { "CraftersJournal" }, since = 46,
      tip = "A Take mats button while the bank is open - beside Baganator's Deposit Reagents, else under the bank window: what your Crafter's Journal plans still need (the routes you started or have open, your shopping lists) and you don't carry comes out of the bank. A stack is split when only part of it goes. Putting materials away is Deposit Reagents' job. Reads the plans through CraftersJournal_Keep. With Syndicator (Baganator's), Crafter's Journal also counts what's in your bank before it has you buy (Vendor and bank > Crafter's Journal counts your bank)." },
    { "CraftersJournal_Baganator", "Crafter's Journal's advice icons in bags", { "Baganator", "CraftersJournal" }, since = 46,
      tip = "What Crafter's Journal's Inventory tab says to do with each item you carry, as an icon in the top-right corner of Baganator's bag slots: a green tick for kept for a route, the disenchant icon when disenchanting is worth more than selling, the auctioneer for the auction house, the vendor's bag for a vendor. Crafter's Journal marks nothing in the bags itself. Shown with Bags > Crafter's Journal advice in bags." },
    { "CraftersJournal_Tooltip", "Crafter's Journal's advice in item tooltips", { "CraftersJournal" }, since = 46,
      tip = "Item tooltips get a Crafter's Journal part: how many the routes you started and your shopping lists need (and how many you carry), what its Inventory tab says to do with what you carry (auction house and for how much, vendor, disenchant, kept), whether a recipe item is one you (or which of your other characters) don't know yet, and what it disenchants into at its last scan's prices. Crafter's Journal shows these only in its own window. Nothing is added in a fight." },
    { "CraftersJournal_VendorSell", "Sell what Crafter's Journal says to vendor (opt-in)", { "CraftersJournal", "GearMatic" }, since = 46,
      tip = "Lets GearMatic's junk selling also sell what Crafter's Journal's Inventory tab sends to a vendor - only when you pick Goods or Goods and gear under Vendor and bank > Also sell what Crafter's Journal says to vendor (Off by default). Never what it keeps some of, puts on the auction house or hasn't priced, nor anything protected. /mo cjvendor explains each item." },
    { "CraftersJournal_Auctionator", "Crafter's Journal's shopping list into Auctionator", { "CraftersJournal", "Auctionator" }, since = 46,
      tip = "A To Auctionator button on Auctionator's page (its Auctionator tab) - with Crafter's Journal's Scan and Shopping list buttons, moved there from over the auction house window - and /mo cjlist: what's still to buy on the auction house in Crafter's Journal's shopping list - its started routes' and the lists you saved, how many each, its max price where it has one - becomes Auctionator's shopping list \"Crafter's Journal\" (replaced each time), so Auctionator's Shopping tab searches them all at once. What you buy at a vendor isn't in it." },
    { "CraftersJournal_CheapDisenchants", "Cheap Disenchants at the auction house", { "CraftersJournal" }, since = 45,
      tip = "A Cheap Disenchants tab in the auction house (next to Auctionator's and CheapUpgrades', in the auction house's own look): a scan reads the auction house and lists the green gear (blues too if you tick it) that disenchants into more than its buyout - by Crafter's Journal's disenchant value (Classic's disenchant table, the materials at its last scan's prices after the cut; Auctionator's for a material it hasn't priced) - the biggest profit first, or as the Cheapest list everything that can be disenchanted, the cheapest first. Click a row to open it in Buy and buy it there; Shift-click links it in chat. With Auctionator its quick and full scans are used." },
    { "CraftersJournal_CheapConsumables", "Cheap Consumables at the auction house", { "CraftersJournal" }, since = 59,
      tip = "A Cheap Consumables tab in the auction house. For you: one of each kind for your class, spec and weapon (the buff food, elixir, flask and scroll worth the most to your spec, a stone or oil for your weapon, a rogue's poisons to make, what's made for your class, ammo, potions, food, a bandage), and how many you have. Then every kind on its own: the food, drink, buff food, potions (health, mana and the rest), elixirs, flasks and scrolls (by what they're worth to your spec), bandages and cures, consumables for your class (Thistle Tea) and ammo you can use (ammo: what your ranged weapon fires), as two lists - Best (the strongest, the cheapest listing of each) and Best value (what you get per gold among what's at least half as good as the best). Where you know the recipe, whatever the profession: what its reagents cost beside the price, and it's listed even when nobody sells it; Ctrl-click puts the reagents on Crafter's Journal's shopping list. With Cooking, a Cooking section: the recipes you know or can learn now, where to learn them, and what the reagents cost (vendor or auction house, whichever is cheaper) against buying the food. No scan of its own: the prices are Crafter's Journal's last scan and Auctionator's quick scan - the same scans Cheap Disenchants reads. Click a row to open it in Buy. Restock (also /mo restock): what you're short of, up to how many you keep, as Auctionator's shopping list - less what's in your bank, and the reagents instead where making it yourself is cheaper." },
    { "CraftersJournal_PatternMarket", "Pattern Market at the auction house", { "CraftersJournal" }, since = 59,
      tip = "A Pattern Market tab in the auction house: the recipes, patterns and plans on it that you, or another of your characters with the profession, don't know yet - Crafter's Journal's word, as in its tooltip line. Best: yours to learn now first, then yours that need more skill, then your alts'; Best value: the cheapest first. Each row says who's missing it and where else it comes from (a vendor of your faction and its price, a quest, a drop); one a vendor sells for less goes last, marked. Alts too off: only yours. No scan of its own: Crafter's Journal's last scan and Auctionator's quick scan. Click a row to open it in Buy; Ctrl-click puts the recipe's materials on Crafter's Journal's shopping list." },
    { "CheapUpgrades_Baganator", "Upgrade badges on bag slots", { "CheapUpgrades", "Baganator" }, since = 1,
      tip = "CheapUpgrades' \"+23%\" badges on Baganator's bag slots." },
    { "GearMatic_Baganator", "GearMatic's junk coins and loadouts in bags", { "GearMatic", "Baganator" }, since = 6,
      tip = "Baganator junk coins from GearMatic's vendor rules, and GearMatic loadouts shown as equipment sets on bag slots (GearMatic has loadouts on Vanilla / TBC clients only - not on Forever)." },
    { header = "Modules: style (on / off after a reload)" },
    { "GameWindows", "The game's windows in classic grey", {}, since = 73,
      tip = "Takes the bronze off the metal border of the game's own windows, and of addons that use the game's frame. Only while Style > Game windows says Classic grey." },
    { "AddonWindows", "Classic grey for addons' own windows", {}, since = 73,
      tip = "Dungeon Journal, Crafter's Journal, the flight map, Forever Fishing and Sparkles paint their windows gold, bronze and brown themselves: each of those colours as the grey of the same brightness. FarmLog's folded bar loses its gold border too. Only while Style > Addon windows says Classic grey." },
    { "ForeverFishing_Icons", "Forever Fishing's bar in the game's own look", { "ForeverFishing" }, since = 75,
      tip = "Forever Fishing's own pictures on its fishing bar and its row of tools (the tackle bag, gems, sack, chef's hat, book, cog and gold fish) shown as the game's icons for the same things: a fishing pole, a Shiny Bauble, a bag, Cooking, a book, a gear and Fishing. The icon of the lure you carry stays. The bar looks like a loot roll: the game's dark dialog background inside its gold border (in place of its navy and teal), the icon in a slot, the key in a red game button. Its size: Ctrl-drag the bar or the tools. Off: its own look after a reload." },
    { "MinimapButtons", "Matching minimap buttons", {}, since = 73,
      tip = "Every addon's minimap button gets the same ring, with its icon centred and cut round. Switch: Style > Minimap button style." },
    { "OpenMapMiniMap_Border", "Action bar border round the minimap", { "OpenMap_MiniMap" }, since = 19,
      tip = "OpenMap's square minimap framed with the action bar buttons' border (Style > Minimap look: Action bar)." },
    { header = "Modules: more (on / off after a reload)" },
    { "Questie_Chattynator", "Questie quest links re-linked in Chattynator", { "Questie", "Chattynator" }, since = 38,
      tip = "Shift-clicking a Questie quest link in Chattynator's chat puts Questie's fresh link in the chat box (its current title and level), as Questie does in the game's own chat - and keeps what you typed around it." },
    { "OpenMap_QuestieTownsfolk", "One townsfolk menu: Questie's kinds out of OpenMap's", { "OpenMap", "Questie" }, since = 43,
      tip = "Repair, innkeepers, bankers, mailboxes, auctioneers, stable masters, class trainers and spirit healers are in Questie's townsfolk menu and in OpenMap's Townsfolk menu, so a kind ticked in both showed twice on the world map. They're taken out of OpenMap's menu (and its Find a place search): pick them in Questie's, which draws them on the world map and the minimap. OpenMap keeps its vendors, profession trainers and rare mobs. A kind you had on in OpenMap is turned on in Questie's menu instead. With Town NPC icons on OpenMap + game's tracking, OpenMap's are all there again." },
    { "OpenMap_LibraryBooks", "Library books on OpenMap's map, and the shortest way through them", { "OpenMap" }, since = 61,
      tip = "The 39 library books as book icons on OpenMap's world map: where each lies, how to get it, what it looks like, the zone's levels and who takes it. One you carry or have handed in is gone from the map; one above your level or in an enemy city is red. Click one for Shortest Path's journey there. /mo books route (or a right-click on the Library books button starred onto OpenMap's map) works out the shortest way through the ones you're missing with Shortest Path's travel times, and starts it as one journey that ends at your librarian. Shift-click a book on the route (or /mo books skip for the next one) to have it later, before the higher-level ones. Near one, its icon is on the minimap too (with GearMatic or Questie), and so is a librarian you carry a book for. The icons' switches: OpenMap's menu > Show > Library books, and Library books on the minimap. A book you carry has a question mark on its slot in Baganator's bags (Bags > Library book mark in bags) and who takes it in its tooltip. Coming into a zone with books you're missing, a chat line names them (Maps > Tell me about library books in a zone). Thanks to the guides of Wowhead, Method, Warcraft Tavern, ForeverChanges, ForeverSpec, WarcraftMaps and SPACE4GAMES for the places and how to get them." },
    { "DungeonJournal_QuestRoute", "The shortest way to pick up the quests of the dungeons you track", { "ForeverDungeonJournal", "ShortestPathForever" }, since = 74,
      tip = "Pick up all, beside Dungeon Journal's Track button on a dungeon's Quests page (or /mo djquests): one Shortest Path journey through the quest givers of every dungeon you track, in the shortest order by its travel times. The quests are the ones Dungeon Journal's tracker lists, less what you've done or have in your log. A quest an earlier one has to come before sends you to that one first. Givers standing together are one stop, and a stop is off the journey once you have its quests. Left out, and said: quests picked up inside the dungeon, started by an item, above your level, or waiting on a quest in your log. Where: Dungeon Journal's own spot for the giver, else Questie's. /mo djquests stop ends it." },
    { "OpenMap_ExploreRoute", "The shortest way through what you haven't explored in a zone", { "OpenMap", "ShortestPathForever" }, since = 65,
      tip = "/mo explore, or Explore this zone in OpenMap's menu (Show): the places the zone's Explore achievement still wants from you, in the shortest order by Shortest Path's travel times, as one journey with numbered stops. A place is off the journey as soon as the game counts it as explored, often at its edge. OpenMap's Show places to explore draws them on the map, but plans no way through them. It takes the place of the journey under way. /mo explore stop ends it." },
    { "LegacyForever_Route", "The shortest way through the Legacy objectives you haven't done in a zone", { "LegacyForever", "ShortestPathForever" }, since = 77,
      tip = "/mo legacy, or Legacy route through this zone in OpenMap's menu (Show): the zone's unfinished Legacy objectives that have a place, in the shortest order by Shortest Path's travel times, as one journey. Legacy Forever goes to one at a time when you click its pin. It hands out five of a zone's objectives at a time: one done comes off the journey and the next ones join it. Objectives with no place (a level, a skill) are only counted. /mo legacy stop ends it." },
    { "FarmLog_Spots", "Your best farming spots, and the way back to them", { "FarmLog" }, since = 77,
      tip = "/mo farm: FarmLog's zones, most gold an hour first (money, and items at the higher of vendor and Auctionator price), with [Go]: a Shortest Path journey back to where you farmed there. FarmLog keeps only the zone's name, so while a FarmLog session runs Master Options notes where you are every 20 seconds and keeps those places when you stop it (a reset: not). /mo farm go: the best one." },
    { "AuctionHouse_TabOverflow", "Auction house tabs fit the window: a More tab", {}, since = 44,
      tip = "The auction house's tab row - the game's Buy, Sell and Auctions and every addon's (Auctionator, CheapUpgrades, Cheap Disenchants) - kept to the window's width: the tabs that would reach past its right edge go into a last tab, More, which lists them. Click one there to open it; while it's open, the More tab bears its name." },
    { "Chat_AddonWhispers","Hide not-online lines from addons' whispers", {}, since = 33,
      tip = "Hides \"No player named ... is currently playing\" when an addon's hidden whisper (OpenMap's map sharing, Questie's sync ...) went to someone who just logged off - you sent nothing. Your own whispers' answers always show. /mo whispers lists which addon whispered whom." },
}
-- addon folder names as the AddOns list shows them
local NICE = { ForeverDungeonJournal = "Dungeon Journal", DialogKey_Numy = "DialogKey", Spoken_Bosses = "Spoken Bosses",
    ShortestPathForever = "Shortest Path Forever", OpenMap_MiniMap = "OpenMap MiniMap", OpenMap_Tweaks = "OpenMap Tweaks",
    DeleteCheapestItem = "DeleteCheapestItem", CraftersJournal = "Crafter's Journal",
    ExtendedVendorForever = "Extended Vendor Forever" }
local function NeedsLine(needs)
    if #needs == 0 then return "Needs: nothing else" end
    local out = {}
    for _, a in ipairs(needs) do
        local n = NICE[a] or a
        out[#out + 1] = Loaded(a) and n or ("|cffff5555" .. n .. " (not loaded)|r")
    end
    return "Needs: " .. table.concat(out, ", ")
end
local function FirstSentence(text)
    local s = (text or ""):match("^(.-[%.!?])%s") or text or ""
    if #s > 170 then s = s:sub(1, 167):gsub("%s+%S*$", "") .. "..." end
    return s
end
for _, entry in ipairs(MODULES) do
    if entry.header then
        OPTIONS[#OPTIONS + 1] = { header = entry.header }
    else
        local short, title, needs = entry[1], entry[2], entry[3]
        local function M() return _G.MasterOptions_Modules end
        OPTIONS[#OPTIONS + 1] = {
            kind = "toggle", label = title, reload = true, rec = true, since = entry.since or 1,
            module = short, needs = #needs > 0 and needs or nil,
            desc = function() return FirstSentence(entry.tip) .. "\n" .. NeedsLine(needs) end,
            tip = function()
                local m = M()
                local state = m and m.State(short)
                local now = state and (MODULE_STATE_TEXT[state] or ("|cff9d9d9dnot running: " .. state .. "|r")) or "?"
                return (entry.tip or "") .. "\n\n" .. NeedsLine(needs) .. "\nModule: " .. short .. "\nNow: " .. now
            end,
            get = function() local m = M(); return m == nil or m.IsEnabled(short) end,
            set = function(v) local m = M(); if m then m.SetEnabled(short, v) end end,
        }
    end
end

-- for the files after this one
MO.OPTIONS = OPTIONS
