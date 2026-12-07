# CraftersJournal_Baganator + CraftersJournal_Tooltip: what Crafter's Journal's Inventory tab says to do with each
# item you carry (Inventory:List, read through Shared's CraftersJournalBags - kept until your bags change or its scan
# completes) as a corner icon on Baganator's bag slots and as tooltip lines, with what its plans need and what an item
# disenchants into.
import os as _os, sys as _sys; _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))  # (run with -I)
from shared_lua import module_test, module_source, fake_frames, Checks
lua = module_test(_sys.argv[1]); check = Checks()
fake_frames(lua, timers_now=True)
lua.execute(r'''
  -- (only the table form is used here: Crafter's Journal's OnScanComplete)
  hooksecurefunc = function(tbl, key, after) local was = tbl[key]; tbl[key] = function(...) was(...); after(...) end end
  function GetMoneyString(c) return c .. "c" end
  -- Crafter's Journal: its Inventory's verdicts, its disenchant values, its scan
  LISTS = 0
  ENTRIES = {
    { itemID = 2589, count = 20, keep = 20 },                                  -- linen: kept for a route
    { itemID = 2321, count = 30, keep = 12, vendorN = 18, vendorUnit = 2 },    -- thread: keep some
    { itemID = 2592, count = 8, keep = 0, ahN = 5, ahLater = 3, ahUnit = 450 }, -- wool: auction house
    { itemID = 4306, count = 4, keep = 0, vendorN = 4, vendorUnit = 150 },     -- vendor
    { itemID = 7000, count = 1, keep = 0, vendorN = 1, vendorUnit = 300, de = { value = 2500 }, deCan = true }, -- disenchant
    { itemID = 7001, count = 1, keep = 0, vendorN = 1, vendorUnit = 300, de = { value = 2500 }, deCan = false }, -- can't DE
    { itemID = 6256, count = 1, keep = 1, never = true },                      -- never sell
    { itemID = 2319, count = 10, keep = 0, ahN = 10, ahUnit = 90 },            -- auction, but a route not started needs 6
  }
  CraftersJournal = {
    db = { scans = { ["gm1-Alliance"] = { items = {} } } },
    RealmKey = function() return "gm1-Alliance" end,
    Inventory = { List = function(self) LISTS = LISTS + 1; return ENTRIES end },
    Disenchant = {
      Value = function(self, id, scan) if id == 7000 or id == 7001 then return { value = 2500, skill = 150 } end end,
      CanDisenchant = function(self, skill) return CAN_DE ~= false end },
    OnScanComplete = function() end,
  }
  MasterOptions_CraftersJournalKeep = {
    Need = function(id) return (id == 2589 or id == 4234) and 40 or id == 2319 and 6 or 0 end,
    IsNeeded = function(id) return id == 2589 or id == 4234 or id == 2319 end,
    Why = function(id) return "your Tailoring route in Crafter's Journal" end,
  }
  C_Item = { GetItemCount = function(id) return id == 2589 and 20 or 0 end }
  -- Baganator
  WIDGETS, REFRESHES = {}, 0
  Baganator = { API = {
    RegisterCornerWidget = function(label, id, onUpdate, onInit) WIDGETS[id] = { update = onUpdate, init = onInit } end,
    IsCornerWidgetActive = function(id) return ACTIVE == true end,
    RequestItemButtonsRefresh = function() REFRESHES = REFRESHES + 1 end,
  } }
  GMPROFILE = { bestGoldShowVendor = true }
  GearMatic = { db = { profile = GMPROFILE } }
  -- a corner icon, its texture what the widget set
  function Icon(id, junk) local w = WIDGETS.masteroptions_cj_advice
    local icon = { tex = { SetTexture = function(self, p) self.path = p end } }
    if not w.update(icon, { itemID = id, isJunk = junk }) then return nil end
    return (icon.tex.path:match("([^\\]+)$")) end
  -- tooltips: the post call, the lines it adds
  POST = {}
  TooltipDataProcessor = { AddTooltipPostCall = function(kind, fn) POST[#POST + 1] = fn end }
  Enum = { TooltipDataType = { Item = 0 } }
  TT = { lines = {} }
  function TT:AddLine(t) self.lines[#self.lines + 1] = t end
  function TT:Show() end
  GameTooltip = TT
  function Hover(id) TT.lines = {}; for _, fn in ipairs(POST) do fn(TT, { id = id }) end; return table.concat(TT.lines, " | ") end
''')
src = module_source
base = _os.path.dirname(_sys.argv[1])
for name in ("CraftersJournal_Baganator", "CraftersJournal_Tooltip"):
    lua.eval("function(s, n) local f, e = load(s, '=' .. n); if not f then error(e) end; return f end")(
        src(_os.path.join(base, name + ".lua")), name)("MasterOptions_" + name)
E, L = lua.eval, lua.execute

check("kept for a route: the green tick", E("Icon(2589)"), "ReadyCheck-Ready")
check("keep some, the rest to sell: still the tick (keep wins)", E("Icon(2321)"), "ReadyCheck-Ready")
check("Crafter's Journal says auction, but your plans (a route not started) need 6 of the 10: the tick, 6 kept, 4 left to auction",
      (E("Icon(2319)"), E("(function() local e = MasterOptions_Shared.CraftersJournalBags()[2319]; return e.keep .. \"/\" .. e.ahN end)()")), ("ReadyCheck-Ready", "6/4"))
check("auction house: the auctioneer", E("Icon(2592)"), "Auctioneer")
check("disenchant worth more, and you can: the disenchant icon", E("Icon(7000)"), "INV_Enchant_Disenchant")
check("...you can't disenchant it: its sale instead (vendor's bag)", E("Icon(7001)"), "VendorGossipIcon")
check("vendor: the vendor's bag - not where the junk coin shows already", (E("Icon(4306)"), E("Icon(4306, true)")), ("VendorGossipIcon", None))
check("in the bank only (Crafter's Journal's list is the bags): the tick when your plans need it", E("Icon(4234)"), "ReadyCheck-Ready")
check("never sell (the lock says it) and items it doesn't list: no icon", (E("Icon(6256)"), E("Icon(9999)")), (None, None))
check("Crafter's Journal's list worked out once for all those slots", E("LISTS"), 1)
L('Fire("BAG_UPDATE_DELAYED"); Icon(2589)')
check("bags changed: worked out again on the next slot, and the bag icons redrawn", (E("REFRESHES"), E("LISTS")), (1, 2))
L('CraftersJournal:OnScanComplete({}); Icon(2589)')
check("Crafter's Journal's scan done: worked out again", E("LISTS"), 3)
L('Fire("PLAYER_LOGIN")')
check("one verdict per slot: GearMatic's best-gold badges stay on while the icons aren't shown", E("GMPROFILE.bestGoldShowVendor"), True)
L('ACTIVE = true; Fire("PLAYER_LOGIN")')
check("...shown: off", (E("GMPROFILE.bestGoldShowVendor"), E("GMPROFILE.bestGoldShowAuction")), (False, False))

# tooltips
check("a route material: what it needs, how many you carry; kept",
      E("Hover(2589)"), "|cffd9a066Crafter's Journal|r | Your Tailoring route needs 40 (you carry 20) | Kept for your routes")
L(r'''Syndicator = { API = {
  GetCurrentCharacter = function() return "Anathar" end,
  GetInventoryInfoByItemID = function(id) return { warband = { 3 }, characters = {
    { character = "Anathar", realmNormalized = "", bags = 20, bank = 15 },
    { character = "Alt", realmNormalized = "", bank = 99 } } } end } }''')
check("...with the bank: this character's bank and the account bank as Syndicator saw them (not an alt's)",
      "Your Tailoring route needs 40 (you carry 20, 18 in the bank)" in E("Hover(2589)"), True)
L('Syndicator = nil; C_Item.GetItemCount = function(id, withBank) return id == 2589 and (withBank and 26 or 20) or 0 end')
check("...without Syndicator: the game's count with the bank", "(you carry 20, 6 in the bank)" in E("Hover(2589)"), True)
L('C_Item.GetItemCount = function(id) return id == 2589 and 20 or 0 end')
check("...its tooltip: keep 6, the other 4 can go", "Keep 6 for your routes - the other 4 can go" in E("Hover(2319)"), True)
check("keep some: how many go", "Keep 12 for your routes - the other 18 can go" in E("Hover(2321)"), True)
check("auction house: how many, net each", "Sell on the auction house: 8 at 450c each after the cut" in E("Hover(2592)"), True)
check("vendor: how many for how much", "Sell to a vendor: 4 for 600c" in E("Hover(4306)"), True)
check("disenchant: worth it, once (not its value again)", (lambda t: ("Disenchant it: about 2500c" in t, "Disenchants into" in t))(E("Hover(7000)")), (True, False))
L('CAN_DE = false'); t = E("Hover(7001)"); L('CAN_DE = nil')
check("can't disenchant it: sold, and what it would disenchant into with the skill it takes",
      ("Sell to a vendor: 1 for 300c" in t, "Disenchants into about 2500c - needs Enchanting 150" in t), (True, True))
check("never sell", "Never sold" in E("Hover(6256)"), True)
check("nothing to say: nothing added", E("Hover(9999)"), "")
# recipe items: one of your characters doesn't know it yet
from shared_lua import fake_cj_recipes; fake_cj_recipes(lua)
check("a recipe you don't know, your skill high enough", E("Hover(300)"), "|cffd9a066Crafter's Journal|r | A Tailoring recipe you don't know yet")
check("...your skill too low; your alt doesn't know it either",
      E("Hover(301)"), "|cffd9a066Crafter's Journal|r | A Tailoring recipe you don't know yet - your skill is too low for it | Not known by Alt (Tailoring)")
check("...one you know, your alt doesn't", E("Hover(302)"), "|cffd9a066Crafter's Journal|r | Not known by Alt (Tailoring)")
check("...another faction's: nothing", E("Hover(303)"), "")
L(r'''function Scroll(id) local w = WIDGETS.masteroptions_cj_recipe
    local tex = { SetTexture = function(self, p) self.path = p end, SetTexCoord = function() end,
      SetDesaturated = function(self, d) self.grey = d end, SetAlpha = function() end }
    if not w.update({ tex = tex }, { itemID = id }) then return "-" end
    return tex.grey and "grey" or "scroll" end''')
check("bags: the scroll on a recipe you don't know, greyed on one only your alt doesn't, none otherwise",
      (E("Scroll(300)"), E("Scroll(302)"), E("Scroll(303)"), E("Scroll(2589)")), ("scroll", "grey", "-", "-"))
# the tooltip filled again five times a second: the lines worked out once a second, or when the bags change
L(r'''NOW, ASKED = 100, 0
  local old, value = GetTime, CraftersJournal.Disenchant.Value
  function GetTime() return NOW end
  CraftersJournal.Disenchant.Value = function(...) ASKED = ASKED + 1; return value(...) end
  Fire("BAG_UPDATE_DELAYED"); H1 = Hover(2589); H2 = Hover(2589); A1 = ASKED
  NOW = 101.5; Hover(2589); A2 = ASKED
  Fire("BAG_UPDATE_DELAYED"); Hover(2589); A3 = ASKED
  LISTED = LISTS; Fire("PLAYER_MONEY"); Hover(2589); Icon(2589); L1 = LISTS
  GetTime, CraftersJournal.Disenchant.Value = old, value''')
check("a tooltip filled again: the same lines, worked out once", E("H1 == H2 and H1 ~= '' and A1"), 1)
check("...again after a second, and at once when the bags change", (E("A2"), E("A3")), (2, 3))
check("coins looted: Crafter's Journal's list not worked out again", E("L1 == LISTED"), True)
L('function InCombatLockdown() return true end')
check("in a fight: nothing added", E("Hover(2589)"), "")
L('function InCombatLockdown() return false end; CraftersJournal.Inventory.List = function() error("boom") end; Fire("BAG_UPDATE_DELAYED")')
check("Crafter's Journal failing: no icon, the plans' line still shown, no error", (E("Icon(2592)"), "needs 40" in E("Hover(2589)"), E("ERRS")), (None, True, 0))
check.done()
